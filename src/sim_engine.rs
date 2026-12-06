//! QML bridge exposing the sim engine to the UI.

use std::sync::PoisonError;

use qtbridge::qobject;
use roboscope_ipc::SMART_DEVICES_COUNT;

use crate::{devices::Devices, sim::PORT_DEVICES};

#[derive(Default)]
pub struct SimEngine;

#[qobject(Singleton, ConvertToCamelCase)]
impl SimEngine {
    #[qslot]
    fn ipc_connected(&self) -> bool {
        crate::sim::ipc_connected()
    }

    #[qslot]
    fn device_names(&self) -> Vec<String> {
        Devices::ALL
            .iter()
            .map(|device| device.name().to_owned())
            .collect()
    }

    #[qslot]
    fn port_configuration_json(&self) -> String {
        let config = PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner);
        let ports = config
            .iter()
            .enumerate()
            .filter_map(|(slot, device)| {
                let device = device.as_ref()?;
                let index = Devices::ALL.iter().position(|known| known == device)?;
                Some(format!("{{\"number\":{},\"device\":{index}}}", slot + 1))
            })
            .collect::<Vec<_>>()
            .join(",");
        format!("{{\"ports\":[{ports}]}}")
    }

    #[qslot]
    fn set_ports(&mut self, ports: Vec<i32>, devices: Vec<i32>) {
        let mut config = PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner);
        *config = [const { None }; SMART_DEVICES_COUNT];

        for (port, device) in ports.into_iter().zip(devices) {
            let Some(slot) = port.checked_sub(1) else {
                continue;
            };
            let slot = slot as usize;
            if slot >= SMART_DEVICES_COUNT {
                continue;
            }
            let Ok(device) = usize::try_from(device) else {
                continue;
            };
            let Some(device) = Devices::ALL.get(device) else {
                continue;
            };
            config[slot] = Some(*device);
        }
    }
}

pub(crate) fn set_port_configuration(ports: &[crate::document::SavedPort]) {
    let mut config = PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner);
    *config = [const { None }; SMART_DEVICES_COUNT];
    for port in ports {
        let slot = (port.number - 1) as usize;
        config[slot] = Some(Devices::ALL[port.device as usize]);
    }
}

pub(crate) fn port_configuration() -> Vec<crate::document::SavedPort> {
    let config = PORT_DEVICES.lock().unwrap_or_else(PoisonError::into_inner);
    config
        .iter()
        .enumerate()
        .filter_map(|(slot, device)| {
            let device = device.as_ref()?;
            let index = Devices::ALL.iter().position(|known| known == device)?;
            Some(crate::document::SavedPort {
                number: slot as i32 + 1,
                device: index as i32,
            })
        })
        .collect()
}
