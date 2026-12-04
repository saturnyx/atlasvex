//! Display frame streaming: receives the robot program's display frames and
//! publishes them to the UI as a BMP file that QML polls.

use std::collections::VecDeque;
use std::io::Write as _;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, PoisonError};

use qtbridge::qobject;
use roboscope_ipc::{
    Config, SimServices,
    display::{
        DISPLAY_HEIGHT, DISPLAY_WIDTH, DISPLAY_UPDATE_PERIOD, DisplayFrame, DisplayInput,
        DisplayInputKind,
    },
};

/// Incremented every time a new frame is written; 0 = nothing received yet.
static FRAME_SEQ: AtomicU64 = AtomicU64::new(0);

/// Touch/click inputs queued by the UI thread, drained by the display
/// thread each tick.
static PENDING_INPUT: Mutex<VecDeque<DisplayInput>> = Mutex::new(VecDeque::new());

fn lock_pending_input() -> std::sync::MutexGuard<'static, VecDeque<DisplayInput>> {
    PENDING_INPUT.lock().unwrap_or_else(PoisonError::into_inner)
}

const BMP_HEADER_SIZE: u32 = 54;

fn frame_path() -> std::path::PathBuf {
    std::env::temp_dir().join("atlasvex-display.bmp")
}

/// Encodes a frame as a 32bpp top-down BMP and swaps it into place
/// atomically (write to a temp name, then rename) so readers never see a
/// torn file.
fn write_bmp(frame: &DisplayFrame) -> std::io::Result<()> {
    let row_size = DISPLAY_WIDTH as usize * 4;
    let pixel_size = row_size * DISPLAY_HEIGHT as usize;
    let file_size = BMP_HEADER_SIZE + pixel_size as u32;

    let mut bmp = Vec::with_capacity(file_size as usize);
    bmp.extend_from_slice(b"BM");
    bmp.extend_from_slice(&file_size.to_le_bytes());
    bmp.extend_from_slice(&[0; 4]);
    bmp.extend_from_slice(&BMP_HEADER_SIZE.to_le_bytes());
    bmp.extend_from_slice(&40u32.to_le_bytes());
    bmp.extend_from_slice(&(DISPLAY_WIDTH as i32).to_le_bytes());
    // Negative height: rows are stored top-down, no vertical flip needed.
    bmp.extend_from_slice(&(-(DISPLAY_HEIGHT as i32)).to_le_bytes());
    bmp.extend_from_slice(&1u16.to_le_bytes());
    bmp.extend_from_slice(&32u16.to_le_bytes());
    bmp.extend_from_slice(&0u32.to_le_bytes());
    bmp.extend_from_slice(&(pixel_size as u32).to_le_bytes());
    bmp.extend_from_slice(&[0; 16]);

    // Frame pixels are 0x00RRGGBB; BMP wants B,G,R,X per pixel.
    for pixel in &frame.buffer {
        bmp.push((pixel & 0xFF) as u8);
        bmp.push(((pixel >> 8) & 0xFF) as u8);
        bmp.push(((pixel >> 16) & 0xFF) as u8);
        bmp.push(0);
    }

    let path = frame_path();
    let tmp = path.with_extension("bmp.tmp");
    let mut file = std::fs::File::create(&tmp)?;
    file.write_all(&bmp)?;
    drop(file);
    std::fs::rename(&tmp, &path)
}

/// Joins the display_frames service and streams frames to disk. Blocks; run
/// on its own thread.
pub fn run() -> anyhow::Result<()> {
    let sim = SimServices::join(Some("AtlasvexDisplay"), &Config::default())?;
    let subscriber = sim.display_frames()?.subscriber_builder().create()?;
    let input_publisher = sim.display_input()?.publisher_builder().create()?;

    while sim.node.wait(*DISPLAY_UPDATE_PERIOD).is_ok() {
        for input in lock_pending_input().drain(..) {
            // Delivery errors (e.g. no robot listening) are not fatal.
            let _ = input_publisher.send_copy(input);
        }

        if let Some(sample) = subscriber.receive()? {
            if let Err(error) = write_bmp(sample.payload()) {
                eprintln!("display frame write failed: {error}");
                continue;
            }
            FRAME_SEQ.fetch_add(1, Ordering::AcqRel);
        }
    }

    Ok(())
}

#[derive(Default)]
pub struct DisplayEngine {
    num_clicks: u32,
}

#[qobject(Singleton, ConvertToCamelCase)]
impl DisplayEngine {
    /// Monotonic sequence of streamed frames; 0 = nothing received yet.
    #[qslot]
    fn frame_seq(&self) -> u64 {
        FRAME_SEQ.load(Ordering::Acquire)
    }

    /// Path of the current frame's BMP file, for a QML Image source.
    #[qslot]
    fn frame_path(&self) -> String {
        frame_path().to_string_lossy().into_owned()
    }

    /// Queues a touch or click event for the robot program, in display
    /// coordinates (0-480 x 0-272). kind: 0 = press, 1 = hold, 2 = release.
    #[qslot]
    fn send_input(&mut self, kind: i32, x: i32, y: i32) {
        let kind = match kind {
            0 => DisplayInputKind::Press,
            1 => DisplayInputKind::Hold,
            _ => DisplayInputKind::Release,
        };

        // Mirrors the reference viewer's counters: each press bumps the
        // click count, and the event carries (presses, releases) so the
        // robot can detect missed events.
        if kind == DisplayInputKind::Press {
            self.num_clicks = self.num_clicks.wrapping_add(1);
        }
        let release_count = match kind {
            DisplayInputKind::Press => self.num_clicks.wrapping_sub(1),
            _ => self.num_clicks,
        };

        lock_pending_input().push_back(DisplayInput {
            kind,
            press_count: self.num_clicks,
            release_count,
            x: x as i16,
            y: y as i16,
        });
    }
}
