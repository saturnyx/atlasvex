use std::collections::HashMap;

use roboscope_ipc::{
    cmd::{self, RobotOutputs},
    snapshot::DeviceSnapshot,
};

use crate::devices::Devices;

use super::{DeviceNodes, NodeGraph, NodeKind};

impl NodeGraph {
    /// Syncs the device nodes with the given (port number, device index)
    /// pairs from the brain view: nodes are created for newly configured
    /// ports and removed for ports that are gone or changed device.
    /// Returns true if the graph changed.
    pub fn sync_devices(&mut self, ports: &[i32], devices: &[i32]) -> bool {
        let mut desired: HashMap<u32, usize> = HashMap::new();
        for (port, device) in ports.iter().zip(devices) {
            let Ok(port) = u32::try_from(*port) else {
                continue;
            };
            let Ok(device) = usize::try_from(*device) else {
                continue;
            };
            if device >= Devices::ALL.len() {
                continue;
            }
            desired.insert(port, device);
        }

        let mut changed = false;
        let stale: Vec<u32> = self
            .device_nodes
            .iter()
            .filter(|(port, refs)| desired.get(*port) != Some(&refs.device))
            .map(|(port, _)| *port)
            .collect();
        for port in stale {
            if let Some(refs) = self.device_nodes.remove(&port) {
                self.graph.remove_node(refs.snapshot);
                if let Some(index) = refs.command {
                    self.graph.remove_node(index);
                }
                changed = true;
            }
        }

        for (port, device) in &desired {
            if self.device_nodes.contains_key(port) {
                continue;
            }
            let y = 60.0 + (self.device_nodes.len() % 12) as f64 * 160.0;
            let device_kind = Devices::ALL[*device];
            let snapshot = self.add_node(
                NodeKind::DeviceSnapshot {
                    device: *device,
                    port: *port,
                },
                120.0,
                y,
            );
            let command = if device_kind.cmd().is_some() {
                Some(self.add_node(
                    NodeKind::DeviceCommand {
                        device: *device,
                        port: *port,
                    },
                    520.0,
                    y,
                ))
            } else {
                None
            };
            self.device_nodes.insert(
                *port,
                DeviceNodes {
                    device: *device,
                    snapshot,
                    command,
                },
            );
            changed = true;
        }

        if changed {
            self.evaluate();
        }
        changed
    }

    /// Feeds the robot's command values into the command nodes, in
    /// `Devices::command_ports` order. `outputs` is slot-indexed (slot 0 is
    /// port 1); ports without a command node are skipped, and command nodes
    /// keep their last values while the robot publishes nothing.
    pub fn push_commands(&mut self, outputs: &RobotOutputs) {
        for (slot, command) in outputs.0.iter().enumerate() {
            let cmd::DeviceCommand::Motor(command) = command else {
                continue;
            };
            let Some(node_index) = self
                .device_nodes
                .get(&(slot as u32 + 1))
                .and_then(|refs| refs.command)
            else {
                continue;
            };
            let Some(node) = self.graph.node_weight_mut(node_index) else {
                continue;
            };
            let values = [
                command.pwm as f64,
                command.target_velocity as f64,
                command.target_position as f64,
                command.gearset as u8 as f64,
                command.voltage_limit as f64,
                command.current_limit as f64,
                command.brake_mode as u8 as f64,
            ];
            for (port, value) in values.into_iter().enumerate() {
                if let Some(slot) = node.output_values.get_mut(port) {
                    *slot = value;
                }
            }
        }
    }

    /// The evaluated reading values of a port's snapshot node, in
    /// `Devices::snapshot_ports` order. Port numbers are 1-based, as in the
    /// brain view.
    pub fn snapshot_readings(&self, port: u32) -> Option<&[f64]> {
        let index = self.device_nodes.get(&port)?.snapshot;
        Some(&self.graph.node_weight(index)?.input_values)
    }

    /// A device's default reading values, in the order of
    /// [`Devices::snapshot_ports`]. Unconnected snapshot inputs keep
    /// publishing them.
    fn snapshot_values(device: Devices) -> Vec<f64> {
        match device.snapshot() {
            DeviceSnapshot::Distance(snapshot) => vec![
                snapshot.distance as f64,
                snapshot.confidence as f64,
                snapshot.object_velocity,
                snapshot.object_size as f64,
            ],
            DeviceSnapshot::Motor(snapshot) => vec![
                snapshot.raw_position as f64,
                snapshot.raw_velocity as f64,
                snapshot.torque,
                snapshot.current as f64,
                snapshot.temperature as f64,
                snapshot.efficiency,
                snapshot.power,
                snapshot.applied_voltage as f64,
            ],
            DeviceSnapshot::Empty | DeviceSnapshot::Generic(_) => Vec::new(),
        }
    }

    /// A device's default command output values, in the order of
    /// [`Devices::command_ports`].
    fn command_values(device: Devices) -> Vec<f64> {
        match device.cmd() {
            Some(cmd::DeviceCommand::Motor(command)) => vec![
                command.pwm as f64,
                command.target_velocity as f64,
                command.target_position as f64,
                command.gearset as u8 as f64,
                command.voltage_limit as f64,
                command.current_limit as f64,
                command.brake_mode as u8 as f64,
            ],
            _ => Vec::new(),
        }
    }

    #[cfg(test)]
    pub(super) fn test_device_node(&self, port: u32, command: bool) -> Option<i32> {
        let refs = self.device_nodes.get(&port)?;
        let index = if command {
            refs.command?
        } else {
            refs.snapshot
        };
        Some(index.index() as i32)
    }
}

pub(super) fn snapshot_values(device: Devices) -> Vec<f64> {
    NodeGraph::snapshot_values(device)
}

pub(super) fn command_values(device: Devices) -> Vec<f64> {
    NodeGraph::command_values(device)
}
