#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
// IMPORTANT: This line ensures that terminal does not run in windows.

mod app_info;
mod devices;
mod display;
mod document;
mod graph_engine;
mod node_graph;
mod readme;
mod sim;
mod sim_engine;

use qtbridge::QApp;
use std::path::Path;

use crate::sim_engine::SimEngine;

fn main() -> std::io::Result<()> {
    if let Some(path) = std::env::args_os().skip(1).find(|argument| {
        Path::new(argument)
            .extension()
            .is_some_and(|extension| extension.eq_ignore_ascii_case("atlas"))
    }) {
        if let Err(error) = graph_engine::load_document(Path::new(&path)) {
            eprintln!("could not open {}: {error}", Path::new(&path).display());
        }
    }

    // The QML files are embedded in the binary as a Qt resource (see
    // qml/qml.qrc and build.rs). The qmldir ships alongside them, so the
    // Theme singleton and sibling components resolve from the resource
    // filesystem without extracting anything to disk.
    let code = {
        std::thread::Builder::new()
            .name("simengine".to_owned())
            .spawn(|| {
                if let Err(error) = sim::run() {
                    eprintln!("sim engine stopped: {error:#}");
                }
            })?;
        std::thread::Builder::new()
            .name("displayengine".to_owned())
            .spawn(|| {
                if let Err(error) = display::run() {
                    eprintln!("display engine stopped: {error:#}");
                }
            })?;

        let mut app = QApp::new();
        app.application_name("Atlasvex")
            .register::<app_info::AppInfo>()
            .register::<SimEngine>()
            .register::<display::DisplayEngine>()
            .register::<graph_engine::GraphEngine>()
            .register::<readme::ReadmeEngine>()
            .load_qml_from_file("qrc:/atlasvex/Main.qml")
            .run()
    };

    if code != 0 {
        std::process::exit(code);
    }
    Ok(())
}
