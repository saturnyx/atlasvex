//! The sim engine: publishes device readings to connected robot programs.

use std::sync::{Mutex, PoisonError};
use std::time::{SystemTime, UNIX_EPOCH};

use roboscope_ipc::{
    SMART_DEVICES_COUNT,
    Config, SimServices,
    snapshot::DeviceReadings,
};

use crate::devices::Devices;

/// Devices plugged into each smart port, shared between the UI thread
/// (writer, via SimEngine) and the sim engine thread (reader). Index is
/// port number - 1.
pub static PORT_DEVICES: Mutex<[Option<Devices>; SMART_DEVICES_COUNT]> =
    Mutex::new([const { None }; SMART_DEVICES_COUNT]);

fn lock_ports() -> std::sync::MutexGuard<'static, [Option<Devices>; SMART_DEVICES_COUNT]> {
    PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Joins the RoboScope services and publishes readings until the node shuts
/// down. Blocks; run on its own thread.
pub fn run() -> anyhow::Result<()> {
    let sim = SimServices::join(Some("Atlasvex"), &Config::default())?;
    let mut readings = DeviceReadings::default();

    sim.publish_device_readings(|_cmds| {
        readings.timestamp = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_millis() as u64;

        let ports = lock_ports();
        for (slot, device) in ports.iter().enumerate() {
            readings.snapshots[slot] = device.and_then(|d| d.snapshot()).unwrap_or_default();
        }

        readings
    })?;

    Ok(())
}
