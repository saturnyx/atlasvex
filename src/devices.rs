use roboscope_ipc::{
    cmd::{DeviceCommand, motor::MotorCommand},
    snapshot::{DeviceSnapshot, distance::DistanceSnapshot, motor::MotorSnapshot},
};

#[derive(Clone, Copy)]
pub enum Devices {
    DistanceSensor,
    Motor,
}

impl Devices {
    pub const ALL: &'static [Devices] = &[Self::DistanceSensor, Self::Motor];

    pub fn name(&self) -> &str {
        match self {
            Self::DistanceSensor => "Distance Sensor",
            Self::Motor => "Motor",
        }
    }

    pub fn snapshot(&self) -> Option<DeviceSnapshot> {
        match self {
            Self::DistanceSensor => Some(DeviceSnapshot::Distance(DistanceSnapshot::default())),
            Self::Motor => Some(DeviceSnapshot::Motor(MotorSnapshot::default())),
        }
    }

    pub fn cmd(&self) -> Option<DeviceCommand> {
        match self {
            Self::DistanceSensor => None,
            Self::Motor => Some(DeviceCommand::Motor(MotorCommand::default())),
        }
    }
}
