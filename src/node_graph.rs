//! Node graph types and shared state.

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex, MutexGuard, PoisonError};

use petgraph::stable_graph::{NodeIndex, StableDiGraph};

use crate::devices::Devices;

mod device_nodes;
mod evaluation;
mod operations;
mod serialization;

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
    Add,
    Subtract,
    Multiply,
    Divide,
    Slider,
    Display,
}

impl NodeKind {
    fn kind_name(&self) -> &'static str {
        match self {
            Self::DeviceSnapshot { .. } => "snapshot",
            Self::DeviceCommand { .. } => "command",
            Self::Number { .. } => "number",
            Self::Add => "add",
            Self::Subtract => "subtract",
            Self::Multiply => "multiply",
            Self::Divide => "divide",
            Self::Slider => "slider",
            Self::Display => "display",
        }
    }

    fn title(&self) -> &'static str {
        match self {
            Self::DeviceSnapshot { device, .. } | Self::DeviceCommand { device, .. } => {
                Devices::ALL[*device].name()
            }
            Self::Number { .. } => "Number",
            Self::Add => "Add",
            Self::Subtract => "Subtract",
            Self::Multiply => "Multiply",
            Self::Divide => "Divide",
            Self::Slider => "Slider",
            Self::Display => "Display",
        }
    }

    fn subtitle(&self) -> String {
        match self {
            Self::DeviceSnapshot { port, .. } => format!("Port {port} · Readings"),
            Self::DeviceCommand { port, .. } => format!("Port {port} · Commands"),
            Self::Number { .. } => "constant".to_owned(),
            Self::Add
            | Self::Subtract
            | Self::Multiply
            | Self::Divide
            | Self::Slider
            | Self::Display => String::new(),
        }
    }

    fn input_names(&self) -> &'static [&'static str] {
        match self {
            Self::DeviceSnapshot { device, .. } => Devices::ALL[*device].snapshot_ports(),
            Self::Add | Self::Subtract | Self::Multiply | Self::Divide => &["a", "b"],
            Self::Slider => &["min", "max"],
            Self::Display => &["value"],
            Self::DeviceCommand { .. } | Self::Number { .. } => &[],
        }
    }

    fn output_names(&self) -> &'static [&'static str] {
        match self {
            Self::DeviceCommand { device, .. } => Devices::ALL[*device].command_ports(),
            Self::Number { .. } => &["value"],
            Self::Add | Self::Subtract | Self::Multiply | Self::Divide => &["result"],
            Self::Slider => &["value"],
            Self::DeviceSnapshot { .. } | Self::Display => &[],
        }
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
        cmd::{DeviceCommand, RobotOutputs, motor::MotorCommand},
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

        assert!(graph.connect_ports(command, 0, add, 0));
        assert!(graph.connect_ports(number, 0, add, 1));
        assert!(graph.connect_ports(add, 0, snapshot, 0));
        assert!(graph.set_node_number(number, 100.0), "set number");

        let mut outputs = RobotOutputs([DeviceCommand::default(); SMART_DEVICES_COUNT]);
        outputs.0[0] = DeviceCommand::Motor(MotorCommand {
            pwm: 50,
            ..Default::default()
        });
        graph.push_commands(&outputs);
        graph.evaluate();

        assert_eq!(graph.snapshot_readings(1).expect("readings")[0], 150.0);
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
}
