//! QML bridge exposing the node graph to the UI.

use std::{fs, path::Path};

use qtbridge::qobject;

use crate::{
    document::AtlasDocument,
    node_graph::{NodeGraph, lock_graph},
    sim_engine,
};

pub(crate) fn load_document(path: &Path) -> Result<(), String> {
    let contents = fs::read_to_string(path)
        .map_err(|error| format!("could not read {}: {error}", path.display()))?;
    let document: AtlasDocument =
        serde_json::from_str(&contents).map_err(|error| format!("invalid .atlas file: {error}"))?;
    let graph = NodeGraph::from_atlas_document(&document)?;

    sim_engine::set_port_configuration(&document.ports);
    *lock_graph() = graph;
    Ok(())
}

#[derive(Default)]
pub struct GraphEngine;

#[qobject(Singleton, ConvertToCamelCase)]
impl GraphEngine {
    /// Emitted after every graph mutation. The connection is direct, so QML
    /// handlers run synchronously on this thread and re-enter the graph
    /// through the JSON slots: never emit while holding the graph lock.
    /// Every slot therefore binds the guard to a `let` first.
    #[qsignal]
    fn graph_changed(&mut self) {}

    /// Syncs the device snapshot/command nodes with the brain view's port
    /// configuration (parallel arrays of port numbers and device indexes).
    #[qslot]
    fn set_devices(&mut self, ports: Vec<i32>, devices: Vec<i32>) {
        let changed = lock_graph().sync_devices(&ports, &devices);
        if changed {
            self.graph_changed();
        }
    }

    /// Adds a user-created node at the given content position. Returns the
    /// new node id or -1 for unknown kinds.
    #[qslot]
    fn add_node(&mut self, kind: String, x: f64, y: f64) -> i32 {
        let added = lock_graph().add_math_node(&kind, x, y);
        match added {
            Some(id) => {
                self.graph_changed();
                id
            }
            None => -1,
        }
    }

    /// Removes a user-created node by id. Device nodes are ignored.
    #[qslot]
    fn remove_node(&mut self, id: i32) {
        let removed = lock_graph().remove_node(id);
        if removed {
            self.graph_changed();
        }
    }

    #[qslot]
    fn set_node_position(&mut self, id: i32, x: f64, y: f64) {
        lock_graph().set_node_position(id, x, y);
    }

    /// Updates a number node's constant and re-evaluates the graph.
    #[qslot]
    fn set_node_number(&mut self, id: i32, value: f64) {
        let changed = lock_graph().set_node_number(id, value);
        if changed {
            self.graph_changed();
        }
    }

    #[qslot]
    fn set_slider_value(&mut self, id: i32, value: f64) {
        let changed = lock_graph().set_slider_value(id, value);
        if changed {
            self.graph_changed();
        }
    }

    #[qslot]
    fn set_percentage_value(&mut self, id: i32, value: f64) {
        let changed = lock_graph().set_percentage_value(id, value);
        if changed {
            self.graph_changed();
        }
    }

    #[qslot]
    fn set_gearset_value(&mut self, id: i32, value: i32) {
        let changed = lock_graph().set_gearset_value(id, value);
        if changed {
            self.graph_changed();
        }
    }

    #[qslot]
    fn set_brake_mode_value(&mut self, id: i32, value: i32) {
        let changed = lock_graph().set_brake_mode_value(id, value);
        if changed {
            self.graph_changed();
        }
    }

    /// Connects an output port to an input port. Returns false for invalid
    /// or cycle-creating connections.
    #[qslot]
    fn connect_ports(&mut self, from: i32, from_port: i32, to: i32, to_port: i32) -> bool {
        let (Some(from_port), Some(to_port)) = (port_index(from_port), port_index(to_port)) else {
            return false;
        };
        let connected = lock_graph().connect_ports(from, from_port, to, to_port);
        if connected {
            self.graph_changed();
        }
        connected
    }

    /// Removes the connection into the given input port, if any.
    #[qslot]
    fn disconnect_input(&mut self, id: i32, port: i32) {
        let Some(port) = port_index(port) else {
            return;
        };
        let removed = lock_graph().disconnect_input(id, port);
        if removed {
            self.graph_changed();
        }
    }

    /// All nodes as JSON, including typed input and output port metadata.
    #[qslot]
    fn nodes_json(&self) -> String {
        lock_graph().nodes_json()
    }

    /// All edges as JSON: {id, from, fromPort, to, toPort}.
    #[qslot]
    fn edges_json(&self) -> String {
        lock_graph().edges_json()
    }

    /// Writes the current graph and configured device ports to an .atlas file.
    /// An empty return value indicates success or cancellation; otherwise it
    /// contains the error.
    #[qslot]
    fn save_document(&self) -> String {
        let Some(path) = rfd::FileDialog::new()
            .set_title("Save Atlas File")
            .add_filter("Atlas files", &["atlas"])
            .set_file_name("untitled.atlas")
            .save_file()
        else {
            return String::new();
        };
        let path = if path
            .extension()
            .is_some_and(|extension| extension.eq_ignore_ascii_case("atlas"))
        {
            path
        } else {
            path.with_extension("atlas")
        };
        let document = lock_graph().to_atlas_document(sim_engine::port_configuration());
        match serde_json::to_string_pretty(&document)
            .map_err(|error| format!("could not serialize .atlas state: {error}"))
            .and_then(|contents| {
                fs::write(&path, contents)
                    .map_err(|error| format!("could not save {}: {error}", path.display()))
            }) {
            Ok(()) => String::new(),
            Err(error) => error,
        }
    }

    /// Loads a document and replaces the current graph and device configuration.
    /// An empty return value indicates success or cancellation; otherwise it
    /// contains the error.
    #[qslot]
    fn open_document(&mut self) -> String {
        let Some(path) = rfd::FileDialog::new()
            .set_title("Open Atlas File")
            .add_filter("Atlas files", &["atlas"])
            .pick_file()
        else {
            return String::new();
        };
        match load_document(Path::new(&path)) {
            Ok(()) => {
                self.graph_changed();
                String::new()
            }
            Err(error) => error,
        }
    }
}

fn port_index(port: i32) -> Option<usize> {
    usize::try_from(port).ok()
}
