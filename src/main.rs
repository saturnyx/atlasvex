use qtbridge::QApp;

fn main() -> std::io::Result<()> {
    // The QML files are embedded in the binary as a Qt resource (see
    // qml/qml.qrc and build.rs). The qmldir ships alongside them, so the
    // Theme singleton and sibling components resolve from the resource
    // filesystem without extracting anything to disk.
    let code = {
        let mut app = QApp::new();
        app.application_name("Atlasvex")
            .load_qml_from_file("qrc:/atlasvex/Main.qml")
            .run()
    };

    if code != 0 {
        std::process::exit(code);
    }
    Ok(())
}
