use pyo3::prelude::*;
use std::path::PathBuf;

fn main() -> PyResult<()> {
    let src: PathBuf = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("ui");

    Python::attach(|py| {
        let result: PyResult<()> = (|| {
            py.import("sys")?
                .getattr("path")?
                .call_method1("insert", (0, src.to_string_lossy().as_ref()))?;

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
