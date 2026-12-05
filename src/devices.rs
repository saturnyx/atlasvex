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

    pub fn snapshot(&self) -> DeviceSnapshot {
        match self {
            Self::DistanceSensor => DeviceSnapshot::Distance(DistanceSnapshot::default()),
            Self::Motor => DeviceSnapshot::Motor(MotorSnapshot::default()),
        }
    }

    pub fn cmd(&self) -> Option<DeviceCommand> {
        match self {
            Self::DistanceSensor => None,
            Self::Motor => Some(DeviceCommand::Motor(MotorCommand::default())),
        }
    }

    /// Input port names of the device's snapshot node, in evaluation order:
    /// the values wired into them become the device's readings. Keep in sync
    /// with `NodeGraph::snapshot_values` (the defaults unconnected inputs
    /// start from) and `sim::snapshot_from_values`.
    pub fn snapshot_ports(&self) -> &'static [&'static str] {
        match self {
            Self::DistanceSensor => &["distance", "confidence", "object velocity"],
            Self::Motor => &["position", "velocity", "torque", "current"],
        }
    }

    /// Output port names of the device's command node, sourcing the robot
    /// program's commands. Keep in sync with `NodeGraph::command_values`
    /// (the defaults) and `NodeGraph::push_commands`.
    pub fn command_ports(&self) -> &'static [&'static str] {
        match self {
            Self::DistanceSensor => &[],
            Self::Motor => &["pwm", "target velocity", "target position"],
        }
    }
}
