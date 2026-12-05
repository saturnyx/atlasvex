use petgraph::visit::{EdgeRef, IntoEdgeReferences};

use super::{NodeGraph, NodeKind};

impl NodeGraph {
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
            push_ports(&mut out, node.kind.input_names(), &node.input_values);
            out.push_str(",\"outputs\":");
            push_ports(&mut out, node.kind.output_names(), &node.output_values);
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

fn push_ports(out: &mut String, names: &[&str], values: &[f64]) {
    out.push('[');
    for (index, name) in names.iter().enumerate() {
        if index > 0 {
            out.push(',');
        }
        out.push_str("{\"name\":\"");
        out.push_str(name);
        out.push_str("\",\"value\":");
        out.push_str(&json_number(values.get(index).copied().unwrap_or(0.0)));
        out.push('}');
    }
    out.push(']');
}
