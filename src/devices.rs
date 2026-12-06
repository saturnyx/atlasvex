use roboscope_ipc::{
    cmd::{DeviceCommand, motor::MotorCommand},
    snapshot::{DeviceSnapshot, distance::DistanceSnapshot, motor::MotorSnapshot},
};

use crate::node_graph::PortType;

#[derive(Clone, Copy, PartialEq, Eq)]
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
            Self::DistanceSensor => &["distance", "confidence", "object velocity", "object size"],
            Self::Motor => &[
                "position",
                "velocity",
                "torque",
                "current",
                "temperature",
                "efficiency",
                "power",
                "applied voltage",
            ],
        }
    }

    pub fn snapshot_port_descriptions(&self) -> &'static [&'static str] {
        match self {
            Self::DistanceSensor => &[
                "Distance to the object in millimeters. Values are usually 20–2000; 9999 means no object was found.",
                "Reading confidence from 0 to 63 (63 is very high). If unavailable, which occurs when distance is over 200 mm, the value is 10.",
                "Low-pass-filtered approach velocity of the object in meters per second.",
                "Estimated object size from 0 to 400. A value of -1 means unavailable; an 18 × 30 inch grey card is approximately 75 in typical room lighting.",
            ],
            Self::Motor => &[
                "Measured motor encoder position in ticks; 4096 ticks equal one rotation. Gearset is not accounted for.",
                "Measured motor encoder velocity in ticks per second; 4096 ticks equal one rotation. Gearset is not accounted for.",
                "Motor torque output in newton-meters (Nm).",
                "Motor current draw in milliamperes (mA).",
                "Motor temperature in degrees Celsius, with a resolution of 5°C.",
                "Motor efficiency from 0 to 100.",
                "Motor power draw in watts.",
                "Voltage currently applied to the motor in millivolts.",
            ],
        }
    }

    pub(crate) fn snapshot_port_types(&self) -> &'static [PortType] {
        match self {
            Self::DistanceSensor => &[
                PortType::Number,
                PortType::Number,
                PortType::Number,
                PortType::Number,
            ],
            Self::Motor => &[
                PortType::Number,
                PortType::Number,
                PortType::Number,
                PortType::Number,
                PortType::Number,
                PortType::Percentage,
                PortType::Number,
                PortType::Number,
            ],
        }
    }

    /// Output port names of the device's command node, sourcing the robot
    /// program's commands. Keep in sync with `NodeGraph::command_values`
    /// (the defaults) and `NodeGraph::push_commands`.
    pub fn command_ports(&self) -> &'static [&'static str] {
        match self {
            Self::DistanceSensor => &[],
            Self::Motor => &[
                "pwm",
                "target velocity",
                "target position",
                "gearset",
                "voltage limit",
                "current limit",
                "brake mode",
            ],
        }
    }

    pub fn command_port_descriptions(&self) -> &'static [&'static str] {
        match self {
            Self::DistanceSensor => &[],
            Self::Motor => &[
                "PWM command as a percentage from -100 to 100 of the voltage limit. Output voltage is pwm × voltage limit / 100 millivolts.",
                "Target motor velocity in encoder ticks per second.",
                "Target motor position in encoder ticks.",
                "Motor gearset: 0 = 36:1 (red), 1 = 18:1 (green), 2 = 6:1 (blue).",
                "Maximum output voltage in millivolts, from 1000 to 12000.",
                "Requested current limit in milliamperes (mA).",
                "Brake mode used when targeting zero velocity: 0 = Coast, 1 = Brake, 2 = Hold.",
            ],
        }
    }

    pub(crate) fn command_port_types(&self) -> &'static [PortType] {
        match self {
            Self::DistanceSensor => &[],
            Self::Motor => &[
                PortType::Percentage,
                PortType::Number,
                PortType::Number,
                PortType::MotorGearset,
                PortType::Number,
                PortType::Number,
                PortType::MotorBrakeMode,
            ],
        }
    }
}
