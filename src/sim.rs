//! The sim engine: turns the robot program's commands into device readings.

use std::sync::{Mutex, MutexGuard, PoisonError};
use std::time::{SystemTime, UNIX_EPOCH};

use roboscope_ipc::{
    Config, SMART_DEVICES_COUNT, SimServices,
    snapshot::{DeviceReadings, DeviceSnapshot, distance::DistanceSnapshot, motor::MotorSnapshot},
};

use crate::{devices::Devices, node_graph::lock_graph};

pub static PORT_DEVICES: Mutex<[Option<Devices>; SMART_DEVICES_COUNT]> =
    Mutex::new([const { None }; SMART_DEVICES_COUNT]);

fn lock_ports() -> MutexGuard<'static, [Option<Devices>; SMART_DEVICES_COUNT]> {
    PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Builds a device snapshot from the node graph's evaluated reading values,
/// which are in [`Devices::snapshot_ports`] order. Fields the graph doesn't
/// expose keep the device's defaults.
fn snapshot_from_values(device: Devices, values: &[f64]) -> DeviceSnapshot {
    let value = |index: usize| values.get(index).copied().unwrap_or(0.0);
    match device {
        Devices::DistanceSensor => DeviceSnapshot::Distance(DistanceSnapshot {
            confidence: value(1) as u32,
            distance: value(0) as u32,
            object_velocity: value(2),
            ..Default::default()
        }),
        Devices::Motor => DeviceSnapshot::Motor(MotorSnapshot {
            current: value(3) as i32,
            raw_position: value(0) as i32,
            raw_velocity: value(1) as i32,
            torque: value(2),
            ..Default::default()
        }),
    }
}

pub fn run() -> anyhow::Result<()> {
    let sim = SimServices::join(Some("Atlasvex"), &Config::default())?;
    let mut readings = DeviceReadings::default();

    sim.publish_device_readings(|cmds| {
        readings.timestamp = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_millis() as u64;

        // Commands from the robot flow into the graph; the values wired into
        // the snapshot nodes come back out as this tick's readings.
        let mut graph = lock_graph();
        if let Some(outputs) = cmds {
            graph.push_commands(outputs);
        }
        graph.evaluate();

        let ports = lock_ports();
        for (slot, device) in ports.iter().enumerate() {
            readings.snapshots[slot] = match device {
                Some(device) => graph
                    .snapshot_readings(slot as u32 + 1)
                    .map(|values| snapshot_from_values(*device, values))
                    .unwrap_or_else(|| device.snapshot()),
                None => DeviceSnapshot::default(),
            };
        }

        readings
    })?;

    Ok(())
}
