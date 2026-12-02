use pyo3::prelude::*;
use std::fs;
use std::path::PathBuf;

const UI_INIT_PY: &str = include_str!("../ui/src/__init__.py");
const QML_FILES: &[(&str, &str)] = &[
    ("qmldir", include_str!("../ui/src/qml/qmldir")),
    ("Main.qml", include_str!("../ui/src/qml/Main.qml")),
    (
        "AboutDialog.qml",
        include_str!("../ui/src/qml/AboutDialog.qml"),
    ),
    ("StatusBar.qml", include_str!("../ui/src/qml/StatusBar.qml")),
    ("Theme.qml", include_str!("../ui/src/qml/Theme.qml")),
    ("TitleBar.qml", include_str!("../ui/src/qml/TitleBar.qml")),
];

/// Write the embedded QML files to a temporary directory so the QML engine can
/// resolve relative imports and the qmldir singletons.
fn extract_qml() -> std::io::Result<PathBuf> {
    let dir = std::env::temp_dir().join(format!("atlasvex-qml-{}", std::process::id()));
    fs::create_dir_all(&dir)?;
    for (name, contents) in QML_FILES {
        fs::write(dir.join(name), contents)?;
    }
    Ok(dir)
}

fn main() -> PyResult<()> {
    let qml_dir = extract_qml()?;
    // Set before the interpreter initializes so os.environ sees it.
    // Safe: single-threaded, before Python initializes or any threads spawn.
    unsafe {
        std::env::set_var("ATLASVEX_QML_DIR", &qml_dir);
    }

    let result: PyResult<()> = Python::attach(|py| {
        let result: PyResult<()> = (|| {
            let sys = py.import("sys")?;
            let python_version = sys.getattr("version_info")?;
            let major: u8 = python_version.get_item(0)?.extract()?;
            let minor: u8 = python_version.get_item(1)?.extract()?;
            let venv = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
                .join("ui")
                .join(".venv");
            let site_packages = [
                venv.join("Lib").join("site-packages"),
                venv.join("lib")
                    .join(format!("python{major}.{minor}"))
                    .join("site-packages"),
            ]
            .into_iter()
            .find(|path| path.is_dir());

            // Embedded Python does not activate the UI's virtual environment.
            if let Some(site_packages) = site_packages {
                let python_path = sys.getattr("path")?;
                python_path
                    .call_method1("insert", (0, site_packages.to_string_lossy().as_ref()))?;
            }

            // Execute the embedded ui/src/__init__.py as a module named "src".
            let ui = PyModule::new(py, "src")?;
            ui.setattr("__file__", "<embedded>/src/__init__.py")?;
            let code = std::ffi::CString::new(UI_INIT_PY)?;
            py.run(code.as_c_str(), Some(&ui.dict()), None)?;

            let modules = sys.getattr("modules")?;
            modules.set_item("src", &ui)?;

            println!("Loaded embedded ui module");
            if ui.hasattr("run")? {
                ui.getattr("run")?.call0()?;
            }
            Ok(())
        })();

        if let Err(e) = &result {
            e.print(py);
        }
        result
    });

    let _ = fs::remove_dir_all(&qml_dir);
    result
}
