//! Node graph types and shared state.

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex, MutexGuard, PoisonError};

use petgraph::stable_graph::{NodeIndex, StableDiGraph};

use crate::devices::Devices;

mod device_nodes;
mod evaluation;
mod operations;
mod serialization;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub(crate) enum PortType {
    Number,
    Percentage,
    MotorGearset,
    MotorBrakeMode,
}

impl PortType {
    pub(crate) fn name(self) -> &'static str {
        match self {
            Self::Number => "Number",
            Self::Percentage => "Percentage",
            Self::MotorGearset => "MotorGearset",
            Self::MotorBrakeMode => "MotorBrakeMode",
        }
    }

    fn display_value(self, value: f64) -> Option<&'static str> {
        if !value.is_finite() || value.fract() != 0.0 {
            return None;
        }
        match (self, value as i32) {
            (Self::MotorGearset, 0) => Some("36:1"),
            (Self::MotorGearset, 1) => Some("18:1"),
            (Self::MotorGearset, 2) => Some("6:1"),
            (Self::MotorBrakeMode, 0) => Some("Coast"),
            (Self::MotorBrakeMode, 1) => Some("Brake"),
            (Self::MotorBrakeMode, 2) => Some("Hold"),
            _ => None,
        }
    }
}

/// The shared node graph used by the UI and simulation threads.
pub static NODE_GRAPH: LazyLock<Mutex<NodeGraph>> =
    LazyLock::new(|| Mutex::new(NodeGraph::default()));

/// Locks [`NODE_GRAPH`], recovering from a poisoned mutex.
pub fn lock_graph() -> MutexGuard<'static, NodeGraph> {
    NODE_GRAPH.lock().unwrap_or_else(PoisonError::into_inner)
}

/// What a node represents.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum NodeKind {
    /// Collects the values the simulation publishes as a device's readings.
    /// One input port per reading, in `Devices::snapshot_ports` order.
    DeviceSnapshot {
        device: usize,
        port: u32,
    },
    /// Sources the robot program's current command for a device. One output
    /// port per command field, in `Devices::command_ports` order.
    DeviceCommand {
        device: usize,
        port: u32,
    },
    /// Editable constant.
    Number {
        value: f64,
    },
    Percentage,
    Gearset,
    BrakeMode,
    Add,
    Subtract,
    Multiply,
    Divide,
    Slider,
    Display,
    NumberToPercentage,
    PercentageToNumber,
    NumberToGearset,
    GearsetToNumber,
    NumberToBrakeMode,
    BrakeModeToNumber,
    Clamp,
}

impl NodeKind {
    fn kind_name(&self) -> &'static str {
        match self {
            Self::DeviceSnapshot { .. } => "snapshot",
            Self::DeviceCommand { .. } => "command",
            Self::Number { .. } => "number",
            Self::Percentage => "percentage",
            Self::Gearset => "gearset",
            Self::BrakeMode => "brake_mode",
            Self::Add => "add",
            Self::Subtract => "subtract",
            Self::Multiply => "multiply",
            Self::Divide => "divide",
            Self::Slider => "slider",
            Self::Display => "display",
            Self::NumberToPercentage => "number_to_percentage",
            Self::PercentageToNumber => "percentage_to_number",
            Self::NumberToGearset => "number_to_gearset",
            Self::GearsetToNumber => "gearset_to_number",
            Self::NumberToBrakeMode => "number_to_brake_mode",
            Self::BrakeModeToNumber => "brake_mode_to_number",
            Self::Clamp => "clamp",
        }
    }

    fn title(&self) -> &'static str {
        match self {
            Self::DeviceSnapshot { device, .. } | Self::DeviceCommand { device, .. } => {
                Devices::ALL[*device].name()
            }
            Self::Number { .. } => "Number",
            Self::Percentage => "Percentage",
            Self::Gearset => "Gearset",
            Self::BrakeMode => "Brake Mode",
            Self::Add => "Add",
            Self::Subtract => "Subtract",
            Self::Multiply => "Multiply",
            Self::Divide => "Divide",
            Self::Slider => "Slider",
            Self::Display => "Display",
            Self::NumberToPercentage => "Number to Percentage",
            Self::PercentageToNumber => "Percentage to Number",
            Self::NumberToGearset => "Number to Gearset",
            Self::GearsetToNumber => "Gearset to Number",
            Self::NumberToBrakeMode => "Number to Brake Mode",
            Self::BrakeModeToNumber => "Brake Mode to Number",
            Self::Clamp => "Clamp",
        }
    }

    fn subtitle(&self) -> String {
        match self {
            Self::DeviceSnapshot { port, .. } => format!("Port {port} · Readings"),
            Self::DeviceCommand { port, .. } => format!("Port {port} · Commands"),
            Self::Number { .. } => "constant".to_owned(),
            Self::Percentage
            | Self::Gearset
            | Self::BrakeMode
            | Self::Add
            | Self::Subtract
            | Self::Multiply
            | Self::Divide
            | Self::Slider
            | Self::Display
            | Self::NumberToPercentage
            | Self::PercentageToNumber
            | Self::NumberToGearset
            | Self::GearsetToNumber
            | Self::NumberToBrakeMode
            | Self::BrakeModeToNumber
            | Self::Clamp => String::new(),
        }
    }

    fn input_names(&self) -> &'static [&'static str] {
        match self {
            Self::DeviceSnapshot { device, .. } => Devices::ALL[*device].snapshot_ports(),
            Self::Add | Self::Subtract | Self::Multiply | Self::Divide => &["a", "b"],
            Self::Clamp => &["min", "value", "max"],
            Self::Slider => &["min", "max"],
            Self::Display => &["value"],
            Self::Percentage | Self::Gearset | Self::BrakeMode => &[],
            Self::NumberToPercentage
            | Self::PercentageToNumber
            | Self::NumberToGearset
            | Self::GearsetToNumber
            | Self::NumberToBrakeMode
            | Self::BrakeModeToNumber => &["value"],
            Self::DeviceCommand { .. } | Self::Number { .. } => &[],
        }
    }

    fn input_descriptions(&self) -> &'static [&'static str] {
        match self {
            Self::DeviceSnapshot { device, .. } => {
                Devices::ALL[*device].snapshot_port_descriptions()
            }
            Self::Add | Self::Subtract | Self::Multiply | Self::Divide => {
                &["First operand.", "Second operand."]
            }
            Self::Clamp => &[
                "Minimum clamp value",
                "Value to be clamped",
                "Maximum clamp value",
            ],
            Self::Slider => &["Minimum slider value.", "Maximum slider value."],
            Self::Display => &["Numeric value shown on the display."],
            Self::NumberToPercentage => {
                &["Numeric value to treat as a percentage; the value is unchanged."]
            }
            Self::PercentageToNumber => {
                &["Percentage value to treat as a generic number; the value is unchanged."]
            }
            Self::NumberToGearset => &[
                "Numeric gearset code. It is rounded to the nearest integer and clamped from 0 to 2.",
            ],
            Self::GearsetToNumber => &["Typed gearset value to convert to its numeric code."],
            Self::NumberToBrakeMode => &[
                "Numeric brake-mode code. It is rounded to the nearest integer and clamped from 0 to 2.",
            ],
            Self::BrakeModeToNumber => &["Typed brake mode to convert to its numeric code."],
            Self::Percentage | Self::Gearset | Self::BrakeMode => &[],
            Self::DeviceCommand { .. } | Self::Number { .. } => &[],
        }
    }

    fn input_port_types(&self) -> &'static [PortType] {
        match self {
            Self::DeviceSnapshot { device, .. } => Devices::ALL[*device].snapshot_port_types(),
            Self::Add | Self::Subtract | Self::Multiply | Self::Divide => {
                &[PortType::Number, PortType::Number]
            }
            Self::Clamp => &[PortType::Number, PortType::Number, PortType::Number],
            Self::Slider => &[PortType::Number, PortType::Number],
            Self::Display => &[PortType::Number],
            Self::Percentage | Self::Gearset | Self::BrakeMode => &[],
            Self::NumberToPercentage | Self::NumberToGearset | Self::NumberToBrakeMode => {
                &[PortType::Number]
            }
            Self::PercentageToNumber => &[PortType::Percentage],
            Self::GearsetToNumber => &[PortType::MotorGearset],
            Self::BrakeModeToNumber => &[PortType::MotorBrakeMode],
            Self::DeviceCommand { .. } | Self::Number { .. } => &[],
        }
    }

    fn input_port_type(&self, port: usize) -> Option<PortType> {
        self.input_port_types().get(port).copied()
    }

    fn output_names(&self) -> &'static [&'static str] {
        match self {
            Self::DeviceCommand { device, .. } => Devices::ALL[*device].command_ports(),
            Self::Number { .. } => &["value"],
            Self::Percentage | Self::Gearset | Self::BrakeMode => &["value"],
            Self::Add | Self::Subtract | Self::Multiply | Self::Divide | Self::Clamp => &["result"],
            Self::Slider => &["value"],
            Self::NumberToPercentage
            | Self::PercentageToNumber
            | Self::NumberToGearset
            | Self::GearsetToNumber
            | Self::NumberToBrakeMode
            | Self::BrakeModeToNumber => &["value"],
            Self::DeviceSnapshot { .. } | Self::Display => &[],
        }
    }

    fn output_descriptions(&self) -> &'static [&'static str] {
        match self {
            Self::DeviceCommand { device, .. } => Devices::ALL[*device].command_port_descriptions(),
            Self::Number { .. } => &["Constant numeric value."],
            Self::Percentage => &["Selected percentage value, in the range -100 to 100."],
            Self::Gearset => &["Selected motor gearset."],
            Self::BrakeMode => &["Selected motor brake mode."],
            Self::Add => &["Sum of the inputs."],
            Self::Subtract => &["First input minus second input."],
            Self::Multiply => &["Product of the inputs."],
            Self::Divide => &["First input divided by second input."],
            Self::Clamp => &["Clamped value."],
            Self::Slider => &["Current slider value, clamped to the minimum and maximum inputs."],
            Self::NumberToPercentage => {
                &["Same numeric value with Percentage type; no scaling is applied."]
            }
            Self::PercentageToNumber => {
                &["Same numeric value with Number type; no scaling is applied."]
            }
            Self::NumberToGearset => {
                &["Motor gearset selected by code: 0 = 36:1, 1 = 18:1, 2 = 6:1."]
            }
            Self::GearsetToNumber => &["Gearset code: 0 = 36:1, 1 = 18:1, 2 = 6:1."],
            Self::NumberToBrakeMode => {
                &["Motor brake mode selected by code: 0 = Coast, 1 = Brake, 2 = Hold."]
            }
            Self::BrakeModeToNumber => &["Brake-mode code: 0 = Coast, 1 = Brake, 2 = Hold."],
            Self::DeviceSnapshot { .. } | Self::Display => &[],
        }
    }

    fn output_port_types(&self) -> &'static [PortType] {
        match self {
            Self::DeviceCommand { device, .. } => Devices::ALL[*device].command_port_types(),
            Self::Number { .. }
            | Self::Add
            | Self::Subtract
            | Self::Multiply
            | Self::Divide
            | Self::Clamp => &[PortType::Number],
            Self::Slider => &[PortType::Number],
            Self::Percentage => &[PortType::Percentage],
            Self::Gearset => &[PortType::MotorGearset],
            Self::BrakeMode => &[PortType::MotorBrakeMode],
            Self::PercentageToNumber | Self::BrakeModeToNumber | Self::GearsetToNumber => {
                &[PortType::Number]
            }
            Self::NumberToPercentage => &[PortType::Percentage],
            Self::NumberToGearset => &[PortType::MotorGearset],
            Self::NumberToBrakeMode => &[PortType::MotorBrakeMode],
            Self::DeviceSnapshot { .. } | Self::Display => &[],
        }
    }

    fn output_port_type(&self, port: usize) -> Option<PortType> {
        self.output_port_types().get(port).copied()
    }

    fn output_display_value(&self, port: usize, value: f64) -> Option<&'static str> {
        self.output_port_type(port)?.display_value(value)
    }
}

#[derive(Clone)]
struct NodeData {
    kind: NodeKind,
    x: f64,
    y: f64,
    input_values: Vec<f64>,
    output_values: Vec<f64>,
}

#[derive(Clone, Copy)]
struct EdgeData {
    from_port: usize,
    to_port: usize,
}

/// The snapshot and command nodes belonging to one configured port.
#[derive(Clone, Copy)]
struct DeviceNodes {
    device: usize,
    snapshot: NodeIndex,
    command: Option<NodeIndex>,
}

#[derive(Default)]
pub struct NodeGraph {
    graph: StableDiGraph<NodeData, EdgeData>,
    device_nodes: HashMap<u32, DeviceNodes>,
}

#[cfg(test)]
mod tests {
    use super::*;
    use roboscope_ipc::{
        SMART_DEVICES_COUNT,
        cmd::{
            DeviceCommand, RobotOutputs,
            motor::{MotorBrakeMode, MotorCommand, MotorGearset},
        },
    };

    #[test]
    fn commands_flow_through_math_into_readings() {
        let mut graph = NodeGraph::default();
        assert!(graph.sync_devices(&[1], &[1]));

        let add = graph.add_math_node("add", 0.0, 0.0).expect("add node");
        let number = graph
            .add_math_node("number", 0.0, 0.0)
            .expect("number node");
        let command = graph.test_device_node(1, true).expect("command node");
        let snapshot = graph.test_device_node(1, false).expect("snapshot node");

        assert!(graph.connect_ports(command, 2, add, 0));
        assert!(graph.connect_ports(number, 0, add, 1));
        assert!(graph.connect_ports(add, 0, snapshot, 0));
        assert!(graph.set_node_number(number, 100.0), "set number");

        let mut outputs = RobotOutputs([DeviceCommand::default(); SMART_DEVICES_COUNT]);
        outputs.0[0] = DeviceCommand::Motor(MotorCommand {
            target_position: 50,
            ..Default::default()
        });
        graph.push_commands(&outputs);
        graph.evaluate();

        assert_eq!(graph.snapshot_readings(1).expect("readings")[0], 150.0);
    }

    #[test]
    fn connections_reject_incompatible_port_types() {
        let mut graph = NodeGraph::default();
        assert!(graph.sync_devices(&[1], &[1]));
        let command = graph.test_device_node(1, true).expect("command node");
        let snapshot = graph.test_device_node(1, false).expect("snapshot node");
        let add = graph.add_math_node("add", 0.0, 0.0).expect("add node");

        assert!(!graph.connect_ports(command, 0, add, 0));
        assert!(!graph.connect_ports(command, 3, add, 0));
        assert!(!graph.connect_ports(command, 6, add, 0));
        assert!(graph.connect_ports(command, 0, snapshot, 5));
    }

    #[test]
    fn command_nodes_serialize_typed_enum_values() {
        let mut graph = NodeGraph::default();
        assert!(graph.sync_devices(&[1], &[1]));
        let mut outputs = RobotOutputs([DeviceCommand::default(); SMART_DEVICES_COUNT]);
        outputs.0[0] = DeviceCommand::Motor(MotorCommand {
            gearset: MotorGearset::Ratio06To1,
            brake_mode: MotorBrakeMode::Hold,
            ..Default::default()
        });
        graph.push_commands(&outputs);

        let json = graph.nodes_json();
        assert!(json.contains(
            "\"name\":\"gearset\",\"description\":\"Motor gearset: 0 = 36:1 (red), 1 = 18:1 (green), 2 = 6:1 (blue).\",\"value\":2,\"type\":\"MotorGearset\",\"displayValue\":\"6:1\""
        ));
        assert!(json.contains(
            "\"name\":\"brake mode\",\"description\":\"Brake mode used when targeting zero velocity: 0 = Coast, 1 = Brake, 2 = Hold.\",\"value\":2,\"type\":\"MotorBrakeMode\",\"displayValue\":\"Hold\""
        ));
    }

    #[test]
    fn percentage_converters_preserve_the_numeric_value() {
        let mut graph = NodeGraph::default();
        let number = graph
            .add_math_node("number", 0.0, 0.0)
            .expect("number node");
        let to_percentage = graph
            .add_math_node("number_to_percentage", 0.0, 0.0)
            .expect("number to percentage");
        let to_number = graph
            .add_math_node("percentage_to_number", 0.0, 0.0)
            .expect("percentage to number");

        assert!(graph.set_node_number(number, 37.5));
        assert!(graph.connect_ports(number, 0, to_percentage, 0));
        assert!(graph.connect_ports(to_percentage, 0, to_number, 0));

        assert_eq!(
            graph.graph[NodeIndex::new(to_percentage as usize)].output_values[0],
            37.5
        );
        assert_eq!(
            graph.graph[NodeIndex::new(to_number as usize)].output_values[0],
            37.5
        );
    }

    #[test]
    fn enum_converters_round_clamp_and_retype_codes() {
        let mut graph = NodeGraph::default();
        let number = graph
            .add_math_node("number", 0.0, 0.0)
            .expect("number node");
        let to_gearset = graph
            .add_math_node("number_to_gearset", 0.0, 0.0)
            .expect("number to gearset");
        let gearset_to_number = graph
            .add_math_node("gearset_to_number", 0.0, 0.0)
            .expect("gearset to number");
        let to_brake_mode = graph
            .add_math_node("number_to_brake_mode", 0.0, 0.0)
            .expect("number to brake mode");
        let brake_mode_to_number = graph
            .add_math_node("brake_mode_to_number", 0.0, 0.0)
            .expect("brake mode to number");

        assert!(graph.set_node_number(number, 1.7));
        assert!(graph.connect_ports(number, 0, to_gearset, 0));
        assert!(graph.connect_ports(to_gearset, 0, gearset_to_number, 0));
        assert!(graph.connect_ports(number, 0, to_brake_mode, 0));
        assert!(graph.connect_ports(to_brake_mode, 0, brake_mode_to_number, 0));

        assert_eq!(
            graph.graph[NodeIndex::new(gearset_to_number as usize)].output_values[0],
            2.0
        );
        assert_eq!(
            graph.graph[NodeIndex::new(brake_mode_to_number as usize)].output_values[0],
            2.0
        );
        let json = graph.nodes_json();
        assert!(json.contains("\"displayValue\":\"6:1\""));
        assert!(json.contains("\"displayValue\":\"Hold\""));

        assert!(graph.set_node_number(number, -5.0));
        assert_eq!(
            graph.graph[NodeIndex::new(to_gearset as usize)].output_values[0],
            0.0
        );
        assert_eq!(
            graph.graph[NodeIndex::new(to_brake_mode as usize)].output_values[0],
            0.0
        );
    }

    #[test]
    fn typed_value_nodes_update_and_serialize_values() {
        let mut graph = NodeGraph::default();
        let percentage = graph
            .add_math_node("percentage", 0.0, 0.0)
            .expect("percentage node");
        let gearset = graph
            .add_math_node("gearset", 0.0, 0.0)
            .expect("gearset node");
        let brake_mode = graph
            .add_math_node("brake_mode", 0.0, 0.0)
            .expect("brake mode node");

        assert!(graph.set_percentage_value(percentage, 125.0));
        assert_eq!(
            graph.graph[NodeIndex::new(percentage as usize)].output_values[0],
            100.0
        );
        assert!(!graph.set_percentage_value(percentage, f64::NAN));
        assert!(graph.set_gearset_value(gearset, 2));
        assert!(!graph.set_gearset_value(gearset, 3));
        assert!(graph.set_brake_mode_value(brake_mode, 1));
        assert!(!graph.set_brake_mode_value(brake_mode, -1));

        let json = graph.nodes_json();
        assert!(json.contains("\"value\":100,\"type\":\"Percentage\""));
        assert!(json.contains("\"value\":2,\"type\":\"MotorGearset\""));
        assert!(json.contains("\"displayValue\":\"6:1\""));
        assert!(json.contains("\"value\":1,\"type\":\"MotorBrakeMode\""));
        assert!(json.contains("\"displayValue\":\"Brake\""));
    }

    #[test]
    fn unconnected_readings_keep_device_defaults() {
        let mut graph = NodeGraph::default();
        assert!(graph.sync_devices(&[2], &[0]));
        assert_eq!(graph.snapshot_readings(2).expect("readings")[0], 9999.0);
    }

    #[test]
    fn cycles_are_rejected() {
        let mut graph = NodeGraph::default();
        let first = graph.add_math_node("add", 0.0, 0.0).expect("first");
        let second = graph.add_math_node("add", 0.0, 0.0).expect("second");
        assert!(graph.connect_ports(first, 0, second, 0));
        assert!(!graph.connect_ports(second, 0, first, 0));
    }

    #[test]
    fn slider_outputs_clamped_value_from_min_max_inputs() {
        let mut graph = NodeGraph::default();
        let min = graph.add_math_node("number", 0.0, 0.0).expect("min node");
        let max = graph.add_math_node("number", 0.0, 0.0).expect("max node");
        let slider = graph
            .add_math_node("slider", 0.0, 0.0)
            .expect("slider node");
        assert!(graph.set_node_number(min, 2.0));
        assert!(graph.set_node_number(max, 8.0));
        assert!(graph.connect_ports(min, 0, slider, 0));
        assert!(graph.connect_ports(max, 0, slider, 1));

        assert!(graph.set_slider_value(slider, 6.0));
        let index = NodeIndex::new(slider as usize);
        assert_eq!(graph.graph[index].output_values[0], 6.0);

        assert!(graph.set_slider_value(slider, 10.0));
        assert_eq!(graph.graph[index].output_values[0], 8.0);
    }

    #[test]
    fn display_node_receives_connected_number_input() {
        let mut graph = NodeGraph::default();
        let number = graph
            .add_math_node("number", 0.0, 0.0)
            .expect("number node");
        let display = graph
            .add_math_node("display", 0.0, 0.0)
            .expect("display node");
        assert!(graph.set_node_number(number, 42.0));
        assert!(graph.connect_ports(number, 0, display, 0));

        let index = NodeIndex::new(display as usize);
        assert_eq!(graph.graph[index].input_values[0], 42.0);
    }

    #[test]
    fn node_json_includes_port_descriptions() {
        let mut graph = NodeGraph::default();
        assert!(graph.sync_devices(&[1, 2], &[0, 1]));
        graph
            .add_math_node("number", 0.0, 0.0)
            .expect("number node");

        let json = graph.nodes_json();
        assert!(json.contains(
            "\"description\":\"Distance to the object in millimeters. Values are usually 20–2000; 9999 means no object was found.\""
        ));
        assert!(json.contains("\"name\":\"object size\""));
        assert!(json.contains(
            "\"description\":\"Estimated object size from 0 to 400. A value of -1 means unavailable; an 18 × 30 inch grey card is approximately 75 in typical room lighting.\""
        ));
        assert!(json.contains(
            "\"description\":\"Measured motor encoder position in ticks; 4096 ticks equal one rotation. Gearset is not accounted for.\""
        ));
        assert!(json.contains("\"name\":\"temperature\""));
        assert!(json.contains("\"name\":\"efficiency\""));
        assert!(json.contains("\"name\":\"power\""));
        assert!(json.contains("\"name\":\"applied voltage\""));
        assert!(json.contains(
            "\"description\":\"Motor temperature in degrees Celsius, with a resolution of 5°C.\""
        ));
        assert!(json.contains("\"description\":\"Motor efficiency from 0 to 100.\""));
        assert!(json.contains("\"description\":\"Motor power draw in watts.\""));
        assert!(
            json.contains(
                "\"description\":\"Voltage currently applied to the motor in millivolts.\""
            )
        );
        assert!(json.contains(
            "\"description\":\"PWM command as a percentage from -100 to 100 of the voltage limit. Output voltage is pwm × voltage limit / 100 millivolts.\""
        ));
        assert!(json.contains("\"type\":\"Percentage\""));
        assert!(json.contains("\"type\":\"MotorGearset\""));
        assert!(json.contains("\"displayValue\":\"18:1\""));
        assert!(json.contains("\"type\":\"MotorBrakeMode\""));
        assert!(json.contains("\"displayValue\":\"Coast\""));
        assert!(json.contains("\"description\":\"Constant numeric value.\""));
    }
}
