use petgraph::Direction;
use petgraph::algo::toposort;
use petgraph::visit::EdgeRef;

use super::{NodeGraph, NodeKind};

impl NodeGraph {
    /// Recomputes port values in topological order: command nodes source the
    /// values pushed by [`NodeGraph::push_commands`], math and converter nodes
    /// calculate outputs, slider nodes clamp their values to their input range,
    /// and snapshot nodes collect readings. Unconnected inputs keep their
    /// current value, which starts at the device's default.
    pub fn evaluate(&mut self) {
        let Ok(order) = toposort(&self.graph, None) else {
            return;
        };

        for index in order {
            let Some(node) = self.graph.node_weight(index).cloned() else {
                continue;
            };

            let mut inputs = node.input_values.clone();
            for edge in self.graph.edges_directed(index, Direction::Incoming) {
                if let Some(slot) = inputs.get_mut(edge.weight().to_port) {
                    *slot = self
                        .graph
                        .node_weight(edge.source())
                        .and_then(|source| source.output_values.get(edge.weight().from_port))
                        .copied()
                        .unwrap_or(0.0);
                }
            }

            let (a, b, c) = (
                inputs.first().copied().unwrap_or(0.0),
                inputs.get(1).copied().unwrap_or(0.0),
                inputs.get(2).copied().unwrap_or(0.0),
            );
            let outputs = match &node.kind {
                NodeKind::DeviceCommand { .. }
                | NodeKind::Percentage
                | NodeKind::Gearset
                | NodeKind::BrakeMode => None,
                NodeKind::DeviceSnapshot { .. } | NodeKind::Display => Some(Vec::new()),
                NodeKind::Number { value } => Some(vec![finite(*value)]),
                NodeKind::Add => Some(vec![finite(a + b)]),
                NodeKind::Subtract => Some(vec![finite(a - b)]),
                NodeKind::Multiply => Some(vec![finite(a * b)]),
                NodeKind::Divide => Some(vec![if b == 0.0 { 0.0 } else { finite(a / b) }]),
                NodeKind::Clamp => Some(vec![finite(safe_clamp(b, a, c))]),
                NodeKind::Slider => {
                    let value = node.output_values.first().copied().unwrap_or(a);
                    Some(vec![finite(value.clamp(a.min(b), a.max(b)))])
                }
                NodeKind::NumberToPercentage
                | NodeKind::PercentageToNumber
                | NodeKind::GearsetToNumber
                | NodeKind::BrakeModeToNumber => Some(vec![finite(a)]),
                NodeKind::NumberToGearset | NodeKind::NumberToBrakeMode => {
                    Some(vec![finite(a).round().clamp(0.0, 2.0)])
                }
            };

            if let Some(target) = self.graph.node_weight_mut(index) {
                target.input_values = inputs;
                if let Some(outputs) = outputs {
                    target.output_values = outputs;
                }
            }
        }
    }
}

fn finite(value: f64) -> f64 {
    if value.is_finite() { value } else { 0.0 }
}

fn safe_clamp(x: f64, lo: f64, hi: f64) -> f64 {
    // Treat NaN bounds as "unbounded" on that side
    let lo = if lo.is_nan() { f64::NEG_INFINITY } else { lo };
    let hi = if hi.is_nan() { f64::INFINITY } else { hi };
    // Guard against inverted bounds (e.g. from floating-point rounding)
    let (lo, hi) = if lo <= hi { (lo, hi) } else { (hi, lo) };
    x.clamp(lo, hi)
}
