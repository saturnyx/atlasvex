use pyo3::prelude::*;
use std::path::PathBuf;

fn main() -> PyResult<()> {
    let src: PathBuf = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("ui");

    Python::attach(|py| {
        let result: PyResult<()> = (|| {
            let sys = py.import("sys")?;
            let python_version = sys.getattr("version_info")?;
            let major: u8 = python_version.get_item(0)?.extract()?;
            let minor: u8 = python_version.get_item(1)?.extract()?;
            let venv = src.join(".venv");
            let site_packages = [
                venv.join("Lib").join("site-packages"),
                venv.join("lib")
                    .join(format!("python{major}.{minor}"))
                    .join("site-packages"),
            ]
            .into_iter()
            .find(|path| path.is_dir());

            let python_path = sys.getattr("path")?;
            // Embedded Python does not activate the UI's virtual environment.
            if let Some(site_packages) = site_packages {
                python_path
                    .call_method1("insert", (0, site_packages.to_string_lossy().as_ref()))?;
            }
            python_path.call_method1("insert", (0, src.to_string_lossy().as_ref()))?;

            // Execute ui/src/__init__.py
            let ui = py.import("src")?;
            println!("Loaded ui from: {}", ui.getattr("__file__")?);

            if ui.hasattr("run")? {
                ui.getattr("run")?.call0()?;
            }
            Ok(())
        })();

        if let Err(e) = &result {
            e.print(py);
        }
        result
    })
}
