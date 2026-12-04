use roboscope_ipc::{
    cmd::DeviceCommand,
    snapshot::{DeviceSnapshot, distance::DistanceSnapshot},
};

#[derive(Clone, Copy)]
pub enum Devices {
    DistanceSensor,
}

impl Devices {
    /// Every device the UI offers in the port dropdown, in display order.
    pub const ALL: &'static [Devices] = &[Self::DistanceSensor];

    pub fn name(&self) -> &str {
        match self {
            Self::DistanceSensor => "Distance Sensor",
        }
    }

    pub fn snapshot(&self) -> Option<DeviceSnapshot> {
        match self {
            Self::DistanceSensor => Some(DeviceSnapshot::Distance(DistanceSnapshot::default())),
        }
    }

    pub fn cmd(&self) -> Option<DeviceCommand> {
        match self {
            Self::DistanceSensor => None,
        }
    }
}
