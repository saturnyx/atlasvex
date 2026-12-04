mod devices;
mod sim;
mod sim_engine;

use qtbridge::QApp;

use crate::sim_engine::SimEngine;

fn main() -> std::io::Result<()> {
    // The QML files are embedded in the binary as a Qt resource (see
    // qml/qml.qrc and build.rs). The qmldir ships alongside them, so the
    // Theme singleton and sibling components resolve from the resource
    // filesystem without extracting anything to disk.
    let code = {
        // The sim engine publishes device readings on its own thread. It
        // only touches the shared port config, never Qt, so it can run
        // beside the UI event loop.
        std::thread::Builder::new()
            .name("simengine".to_owned())
            .spawn(|| {
                if let Err(error) = sim::run() {
                    eprintln!("sim engine stopped: {error:#}");
                }
            })?;

        let mut app = QApp::new();
        app.application_name("Atlasvex")
            .register::<SimEngine>()
            .load_qml_from_file("qrc:/atlasvex/Main.qml")
            .run()
    };

    if code != 0 {
        std::process::exit(code);
    }
    Ok(())
}
