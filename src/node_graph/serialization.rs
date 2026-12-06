use std::collections::{HashMap, HashSet};

use petgraph::stable_graph::NodeIndex;
use petgraph::visit::{EdgeRef, IntoEdgeReferences};

use crate::{
    devices::Devices,
    document::{AtlasDocument, SavedEdge, SavedNode, SavedPort},
};

use super::{NodeGraph, NodeKind, PortType};

impl NodeGraph {
    pub fn to_atlas_document(&self, ports: Vec<SavedPort>) -> AtlasDocument {
        let nodes = self
            .graph
            .node_indices()
            .map(|index| {
                let node = &self.graph[index];
                let (device, port) = match node.kind {
                    NodeKind::DeviceSnapshot { device, port }
                    | NodeKind::DeviceCommand { device, port } => (Some(device), Some(port)),
                    _ => (None, None),
                };
                let value = match node.kind {
                    NodeKind::Number { value } => Some(value),
                    NodeKind::Percentage
                    | NodeKind::Gearset
                    | NodeKind::BrakeMode
                    | NodeKind::Slider => node.output_values.first().copied(),
                    _ => None,
                };
                SavedNode {
                    id: index.index() as i32,
                    kind: node.kind.kind_name().to_owned(),
                    device,
                    port,
                    x: node.x,
                    y: node.y,
                    value,
                }
            })
            .collect();
        let edges = self
            .graph
            .edge_references()
            .map(|edge| SavedEdge {
                from: edge.source().index() as i32,
                from_port: edge.weight().from_port,
                to: edge.target().index() as i32,
                to_port: edge.weight().to_port,
            })
            .collect();

        AtlasDocument {
            version: 1,
            ports,
            nodes,
            edges,
        }
    }

    pub fn from_atlas_document(document: &AtlasDocument) -> Result<Self, String> {
        if document.version != 1 {
            return Err(format!(
                "unsupported .atlas version {}; expected version 1",
                document.version
            ));
        }

        let max_port = roboscope_ipc::SMART_DEVICES_COUNT as i32;
        let mut configured_ports = HashSet::new();
        for port in &document.ports {
            if !(1..=max_port).contains(&port.number) {
                return Err(format!("invalid device port {}", port.number));
            }
            if usize::try_from(port.device).map_or(true, |index| index >= Devices::ALL.len()) {
                return Err(format!("invalid device type for port {}", port.number));
            }
            if !configured_ports.insert(port.number) {
                return Err(format!("duplicate device port {}", port.number));
            }
        }

        let ports = document
            .ports
            .iter()
            .map(|port| port.number)
            .collect::<Vec<_>>();
        let devices = document
            .ports
            .iter()
            .map(|port| port.device)
            .collect::<Vec<_>>();
        let mut graph = NodeGraph::default();
        graph.sync_devices(&ports, &devices);

        let mut saved_ids = HashSet::new();
        let mut id_map = HashMap::<i32, NodeIndex>::new();
        let mut restored_devices = HashSet::new();
        let mut slider_values = Vec::new();

        for saved in &document.nodes {
            if saved.id < 0 || !saved_ids.insert(saved.id) {
                return Err(format!("invalid or duplicate node id {}", saved.id));
            }
            if !saved.x.is_finite() || !saved.y.is_finite() {
                return Err(format!("node {} has an invalid position", saved.id));
            }

            let index = match saved.kind.as_str() {
                "snapshot" | "command" => {
                    let (Some(device), Some(port)) = (saved.device, saved.port) else {
                        return Err(format!("device node {} is missing its port data", saved.id));
                    };
                    let Some(refs) = graph.device_nodes.get(&port) else {
                        return Err(format!(
                            "device node {} refers to unconfigured port {port}",
                            saved.id
                        ));
                    };
                    if refs.device != device {
                        return Err(format!(
                            "device node {} does not match configured port {port}",
                            saved.id
                        ));
                    }
                    let is_command = saved.kind == "command";
                    let index = if is_command {
                        refs.command
                    } else {
                        Some(refs.snapshot)
                    }
                    .ok_or_else(|| format!("unexpected command node for port {port}"))?;
                    if !restored_devices.insert((port, is_command)) {
                        return Err(format!("duplicate device node for port {port}"));
                    }
                    let node = &mut graph.graph[index];
                    node.x = saved.x;
                    node.y = saved.y;
                    index
                }
                kind => {
                    if saved.device.is_some() || saved.port.is_some() {
                        return Err(format!("user node {} has unexpected device data", saved.id));
                    }
                    let Some(index) = graph.add_math_node(kind, saved.x, saved.y) else {
                        return Err(format!("unknown node kind `{kind}`"));
                    };
                    let index = NodeIndex::new(index as usize);
                    if let Some(value) = saved.value {
                        if !value.is_finite() {
                            return Err(format!("node {} has an invalid value", saved.id));
                        }
                        let node_id = index.index() as i32;
                        if kind == "slider" {
                            slider_values.push((node_id, value));
                            id_map.insert(saved.id, index);
                            continue;
                        }
                        let restored = match kind {
                            "number" => graph.set_node_number(node_id, value),
                            "percentage" => graph.set_percentage_value(node_id, value),
                            "gearset" if (0.0..=2.0).contains(&value) && value.fract() == 0.0 => {
                                graph.set_gearset_value(node_id, value as i32)
                            }
                            "brake_mode"
                                if (0.0..=2.0).contains(&value) && value.fract() == 0.0 =>
                            {
                                graph.set_brake_mode_value(node_id, value as i32)
                            }
                            "slider" => graph.set_slider_value(node_id, value),
                            _ => false,
                        };
                        if !restored {
                            return Err(format!(
                                "node {} has a value incompatible with `{kind}`",
                                saved.id
                            ));
                        }
                    }
                    index
                }
            };
            id_map.insert(saved.id, index);
        }

        for (port, refs) in &graph.device_nodes {
            if !restored_devices.contains(&(*port, false))
                || (refs.command.is_some() && !restored_devices.contains(&(*port, true)))
            {
                return Err(format!("missing saved device node for port {port}"));
            }
        }

        for edge in &document.edges {
            let from = id_map
                .get(&edge.from)
                .ok_or_else(|| format!("edge refers to missing source node {}", edge.from))?;
            let to = id_map
                .get(&edge.to)
                .ok_or_else(|| format!("edge refers to missing target node {}", edge.to))?;
            if !graph.connect_ports(
                from.index() as i32,
                edge.from_port,
                to.index() as i32,
                edge.to_port,
            ) {
                return Err(format!(
                    "invalid connection from node {} to node {}",
                    edge.from, edge.to
                ));
            }
        }

        for (id, value) in slider_values {
            if !graph.set_slider_value(id, value) {
                return Err(format!("slider node {id} has an invalid value"));
            }
        }

        Ok(graph)
    }

    pub fn nodes_json(&self) -> String {
        let mut out = String::from("{\"nodes\":[");
        let mut first = true;
        for index in self.graph.node_indices() {
            let node = &self.graph[index];
            if !first {
                out.push(',');
            }
            first = false;
            out.push_str("{\"id\":");
            out.push_str(&index.index().to_string());
            out.push_str(",\"kind\":\"");
            out.push_str(node.kind.kind_name());
            out.push_str("\",\"title\":\"");
            out.push_str(&json_escape(node.kind.title()));
            out.push_str("\",\"subtitle\":\"");
            out.push_str(&json_escape(&node.kind.subtitle()));
            out.push_str("\",\"x\":");
            out.push_str(&json_number(node.x));
            out.push_str(",\"y\":");
            out.push_str(&json_number(node.y));
            if let NodeKind::Number { value } = node.kind {
                out.push_str(",\"value\":");
                out.push_str(&json_number(value));
            }
            out.push_str(",\"inputs\":");
            push_ports(
                &mut out,
                node.kind.input_names(),
                node.kind.input_descriptions(),
                node.kind.input_port_types(),
                &node.input_values,
                None,
            );
            out.push_str(",\"outputs\":");
            push_ports(
                &mut out,
                node.kind.output_names(),
                node.kind.output_descriptions(),
                node.kind.output_port_types(),
                &node.output_values,
                Some(node.kind),
            );
            out.push('}');
        }
        out.push_str("]}");
        out
    }

    pub fn edges_json(&self) -> String {
        let mut out = String::from("{\"edges\":[");
        let mut first = true;
        for edge in self.graph.edge_references() {
            if !first {
                out.push(',');
            }
            first = false;
            out.push_str("{\"id\":");
            out.push_str(&edge.id().index().to_string());
            out.push_str(",\"from\":");
            out.push_str(&edge.source().index().to_string());
            out.push_str(",\"fromPort\":");
            out.push_str(&edge.weight().from_port.to_string());
            out.push_str(",\"to\":");
            out.push_str(&edge.target().index().to_string());
            out.push_str(",\"toPort\":");
            out.push_str(&edge.weight().to_port.to_string());
            out.push('}');
        }
        out.push_str("]}");
        out
    }
}

fn json_escape(value: &str) -> String {
    value.replace('\\', "\\\\").replace('"', "\\\"")
}

fn json_number(value: f64) -> String {
    if value.is_finite() {
        format!("{value}")
    } else {
        "0".to_owned()
    }
}

fn push_ports(
    out: &mut String,
    names: &[&str],
    descriptions: &[&str],
    types: &[PortType],
    values: &[f64],
    kind: Option<NodeKind>,
) {
    out.push('[');
    for (index, name) in names.iter().enumerate() {
        if index > 0 {
            out.push(',');
        }

        let value = values.get(index).copied().unwrap_or(0.0);
        out.push_str("{\"name\":\"");
        out.push_str(&json_escape(name));
        out.push_str("\",\"description\":\"");
        out.push_str(&json_escape(descriptions.get(index).copied().unwrap_or("")));
        out.push_str("\",\"value\":");
        out.push_str(&json_number(value));
        out.push_str(",\"type\":\"");
        out.push_str(
            types
                .get(index)
                .copied()
                .expect("each graph port must have a type")
                .name(),
        );
        out.push('"');
        if let Some(display_value) = kind.and_then(|kind| kind.output_display_value(index, value)) {
            out.push_str(",\"displayValue\":\"");
            out.push_str(display_value);
            out.push('"');
        }
        out.push('}');
    }
    out.push(']');
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn atlas_document_round_trips_nodes_ports_positions_values_and_edges() {
        let mut graph = NodeGraph::default();
        graph.sync_devices(&[1], &[1]);
        let number = graph.add_math_node("number", 80.0, 100.0).expect("number");
        let add = graph.add_math_node("add", 280.0, 100.0).expect("add");
        assert!(graph.set_node_number(number, 42.5));
        assert!(graph.connect_ports(number, 0, add, 0));

        let document = graph.to_atlas_document(vec![SavedPort {
            number: 1,
            device: 1,
        }]);
        let encoded = serde_json::to_string(&document).expect("serialize document");
        let decoded: AtlasDocument = serde_json::from_str(&encoded).expect("parse document");
        let restored = NodeGraph::from_atlas_document(&decoded).expect("restore graph");

        assert_eq!(restored.graph.node_count(), graph.graph.node_count());
        assert_eq!(restored.graph.edge_count(), graph.graph.edge_count());
        let saved_number = decoded
            .nodes
            .iter()
            .find(|node| node.kind == "number")
            .expect("saved number node");
        let restored_number = restored
            .graph
            .node_indices()
            .find(|index| matches!(restored.graph[*index].kind, NodeKind::Number { .. }))
            .expect("restored number node");
        assert_eq!(restored.graph[restored_number].x, 80.0);
        assert_eq!(restored.graph[restored_number].y, 100.0);
        assert_eq!(
            restored.graph[restored_number].kind,
            NodeKind::Number {
                value: saved_number.value.expect("saved value")
            }
        );
        assert_eq!(restored.device_nodes.len(), 1);
    }

    #[test]
    fn atlas_document_rejects_connections_to_missing_nodes() {
        let document = AtlasDocument {
            version: 1,
            ports: Vec::new(),
            nodes: Vec::new(),
            edges: vec![SavedEdge {
                from: 1,
                from_port: 0,
                to: 2,
                to_port: 0,
            }],
        };
        assert!(NodeGraph::from_atlas_document(&document).is_err());
    }

    #[test]
    fn atlas_document_restores_slider_value_after_connected_bounds() {
        let mut graph = NodeGraph::default();
        let min = graph.add_math_node("number", 0.0, 0.0).expect("minimum");
        let max = graph.add_math_node("number", 0.0, 0.0).expect("maximum");
        let slider = graph.add_math_node("slider", 0.0, 0.0).expect("slider");
        assert!(graph.set_node_number(min, 2.0));
        assert!(graph.set_node_number(max, 8.0));
        assert!(graph.set_slider_value(slider, 6.0));
        assert!(graph.connect_ports(min, 0, slider, 0));
        assert!(graph.connect_ports(max, 0, slider, 1));

        let document = graph.to_atlas_document(Vec::new());
        let restored = NodeGraph::from_atlas_document(&document).expect("restore graph");
        let restored_slider = document
            .nodes
            .iter()
            .find(|node| node.kind == "slider")
            .expect("saved slider");
        let slider_index = restored
            .graph
            .node_indices()
            .find(|index| matches!(restored.graph[*index].kind, NodeKind::Slider))
            .expect("restored slider");
        assert_eq!(
            restored.graph[slider_index].output_values[0],
            restored_slider.value.expect("saved slider value")
        );
    }
}
