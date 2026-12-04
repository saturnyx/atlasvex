//! QML bridge exposing the sim engine to the UI.

use std::sync::PoisonError;

use qtbridge::qobject;
use roboscope_ipc::SMART_DEVICES_COUNT;

use crate::{devices::Devices, sim::PORT_DEVICES};

#[derive(Default)]
pub struct SimEngine;

#[qobject(Singleton, ConvertToCamelCase)]
impl SimEngine {
    /// Names of the devices offered in the port dropdown, in display order.
    #[qslot]
    fn device_names(&self) -> Vec<String> {
        Devices::ALL
            .iter()
            .map(|device| device.name().to_owned())
            .collect()
    }

    /// Replaces the whole port configuration from the UI: parallel arrays of
    /// checked port numbers (1-21) and each port's selected device index.
    /// Ports left out become empty.
    #[qslot]
    fn set_ports(&mut self, ports: Vec<i32>, devices: Vec<i32>) {
        let mut config = PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner);
        *config = [const { None }; SMART_DEVICES_COUNT];

        for (port, device) in ports.into_iter().zip(devices) {
            let Some(slot) = port.checked_sub(1) else { continue };
            let slot = slot as usize;
            if slot >= SMART_DEVICES_COUNT {
                continue;
            }
            let Ok(device) = usize::try_from(device) else { continue };
            let Some(device) = Devices::ALL.get(device) else { continue };
            config[slot] = Some(*device);
        }
    }
}
