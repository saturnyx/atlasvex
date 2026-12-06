use petgraph::Direction;
use petgraph::algo::has_path_connecting;
use petgraph::graph::EdgeIndex;
use petgraph::stable_graph::NodeIndex;
use petgraph::visit::EdgeRef;

use crate::devices::Devices;

use super::{EdgeData, NodeData, NodeGraph, NodeKind, device_nodes};

impl NodeGraph {
    /// Adds a user-created node by kind name and returns its id, or None for
    /// unknown kinds.
    pub fn add_math_node(&mut self, kind: &str, x: f64, y: f64) -> Option<i32> {
        let kind = match kind {
            "number" => NodeKind::Number { value: 0.0 },
            "percentage" => NodeKind::Percentage,
            "gearset" => NodeKind::Gearset,
            "brake_mode" => NodeKind::BrakeMode,
            "add" => NodeKind::Add,
            "subtract" => NodeKind::Subtract,
            "multiply" => NodeKind::Multiply,
            "divide" => NodeKind::Divide,
            "clamp" => NodeKind::Clamp,
            "slider" => NodeKind::Slider,
            "display" => NodeKind::Display,
            "number_to_percentage" => NodeKind::NumberToPercentage,
            "percentage_to_number" => NodeKind::PercentageToNumber,
            "number_to_gearset" => NodeKind::NumberToGearset,
            "gearset_to_number" => NodeKind::GearsetToNumber,
            "number_to_brake_mode" => NodeKind::NumberToBrakeMode,
            "brake_mode_to_number" => NodeKind::BrakeModeToNumber,
            _ => return None,
        };
        let id = self.add_node(kind, x, y);
        self.evaluate();
        Some(id.index() as i32)
    }

    /// Removes a user-created node. Device nodes are managed by
    /// [`NodeGraph::sync_devices`] and cannot be removed here.
    pub fn remove_node(&mut self, id: i32) -> bool {
        let Some(index) = self.node_index(id) else {
            return false;
        };
        if self.is_device_node(index) {
            return false;
        }
        self.graph.remove_node(index);
        self.evaluate();
        true
    }

    pub fn set_node_position(&mut self, id: i32, x: f64, y: f64) -> bool {
        let Some(node) = self
            .node_index(id)
            .and_then(|index| self.graph.node_weight_mut(index))
        else {
            return false;
        };
        node.x = x;
        node.y = y;
        true
    }

    pub fn set_node_number(&mut self, id: i32, value: f64) -> bool {
        let Some(node) = self
            .node_index(id)
            .and_then(|index| self.graph.node_weight_mut(index))
        else {
            return false;
        };
        let NodeKind::Number { value: slot } = &mut node.kind else {
            return false;
        };
        *slot = value;
        self.evaluate();
        true
    }

    pub fn set_percentage_value(&mut self, id: i32, value: f64) -> bool {
        if !value.is_finite() {
            return false;
        }
        let Some(node) = self
            .node_index(id)
            .and_then(|index| self.graph.node_weight_mut(index))
        else {
            return false;
        };
        if node.kind != NodeKind::Percentage {
            return false;
        }
        let Some(output) = node.output_values.first_mut() else {
            return false;
        };
        *output = value.clamp(-100.0, 100.0);
        self.evaluate();
        true
    }

    pub fn set_gearset_value(&mut self, id: i32, value: i32) -> bool {
        if !(0..=2).contains(&value) {
            return false;
        }
        let Some(node) = self
            .node_index(id)
            .and_then(|index| self.graph.node_weight_mut(index))
        else {
            return false;
        };
        if node.kind != NodeKind::Gearset {
            return false;
        }
        let Some(output) = node.output_values.first_mut() else {
            return false;
        };
        *output = f64::from(value);
        self.evaluate();
        true
    }

    pub fn set_brake_mode_value(&mut self, id: i32, value: i32) -> bool {
        if !(0..=2).contains(&value) {
            return false;
        }
        let Some(node) = self
            .node_index(id)
            .and_then(|index| self.graph.node_weight_mut(index))
        else {
            return false;
        };
        if node.kind != NodeKind::BrakeMode {
            return false;
        }
        let Some(output) = node.output_values.first_mut() else {
            return false;
        };
        *output = f64::from(value);
        self.evaluate();
        true
    }

    pub fn set_slider_value(&mut self, id: i32, value: f64) -> bool {
        let Some(node) = self
            .node_index(id)
            .and_then(|index| self.graph.node_weight_mut(index))
        else {
            return false;
        };
        if node.kind != NodeKind::Slider {
            return false;
        }
        let Some(output) = node.output_values.first_mut() else {
            return false;
        };
        *output = value;
        self.evaluate();
        true
    }

    /// Connects an output port to an input port. Rejects self-connections,
    /// cycles and out-of-range ports. Each input holds at most one
    /// connection: connecting again replaces the previous edge. Returns
    /// true if the edge was added.
    pub fn connect_ports(
        &mut self,
        from_id: i32,
        from_port: usize,
        to_id: i32,
        to_port: usize,
    ) -> bool {
        let Some(from) = self.node_index(from_id) else {
            return false;
        };
        let Some(to) = self.node_index(to_id) else {
            return false;
        };
        if from == to {
            return false;
        }
        let (Some(from_node), Some(to_node)) =
            (self.graph.node_weight(from), self.graph.node_weight(to))
        else {
            return false;
        };
        if from_port >= from_node.output_values.len() || to_port >= to_node.input_values.len() {
            return false;
        }
        let (Some(output_type), Some(input_type)) = (
            from_node.kind.output_port_type(from_port),
            to_node.kind.input_port_type(to_port),
        ) else {
            return false;
        };
        if output_type != input_type {
            return false;
        }
        if has_path_connecting(&self.graph, to, from, None) {
            return false;
        }

        let replaced: Vec<EdgeIndex> = self
            .graph
            .edges_directed(to, Direction::Incoming)
            .filter(|edge| edge.weight().to_port == to_port)
            .map(|edge| edge.id())
            .collect();
        for edge in replaced {
            self.graph.remove_edge(edge);
        }

        self.graph
            .add_edge(from, to, EdgeData { from_port, to_port });
        self.evaluate();
        true
    }

    /// Removes the connection into the given input port, if any.
    pub fn disconnect_input(&mut self, id: i32, port: usize) -> bool {
        let Some(index) = self.node_index(id) else {
            return false;
        };
        let removed: Vec<EdgeIndex> = self
            .graph
            .edges_directed(index, Direction::Incoming)
            .filter(|edge| edge.weight().to_port == port)
            .map(|edge| edge.id())
            .collect();
        if removed.is_empty() {
            return false;
        }
        for edge in removed {
            self.graph.remove_edge(edge);
        }
        self.evaluate();
        true
    }

    pub(super) fn add_node(&mut self, kind: NodeKind, x: f64, y: f64) -> NodeIndex {
        // Device nodes start from the device's defaults: unconnected reading
        // inputs keep publishing them, and command outputs source them until
        // the robot sends real commands.
        let mut input_values = match &kind {
            NodeKind::DeviceSnapshot { device, .. } => {
                device_nodes::snapshot_values(Devices::ALL[*device])
            }
            NodeKind::Slider => vec![0.0, 1.0],
            _ => Vec::new(),
        };
        let input_count = kind.input_names().len();
        input_values.resize(input_count, 0.0);
        input_values.truncate(input_count);

        let mut output_values = match &kind {
            NodeKind::DeviceCommand { device, .. } => {
                device_nodes::command_values(Devices::ALL[*device])
            }
            NodeKind::Slider => vec![0.5],
            NodeKind::Percentage => vec![0.0],
            NodeKind::Gearset => vec![1.0],
            NodeKind::BrakeMode => vec![0.0],
            _ => Vec::new(),
        };
        let output_count = kind.output_names().len();
        output_values.resize(output_count, 0.0);
        output_values.truncate(output_count);

        self.graph.add_node(NodeData {
            input_values,
            kind,
            output_values,
            x,
            y,
        })
    }

    fn node_index(&self, id: i32) -> Option<NodeIndex> {
        let id = usize::try_from(id).ok()?;
        let index = NodeIndex::new(id);
        self.graph.contains_node(index).then_some(index)
    }

    fn is_device_node(&self, index: NodeIndex) -> bool {
        matches!(
            self.graph.node_weight(index).map(|node| node.kind),
            Some(NodeKind::DeviceSnapshot { .. } | NodeKind::DeviceCommand { .. })
        )
    }
}
