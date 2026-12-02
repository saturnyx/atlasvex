"""Atlasvex desktop UI entry point."""

import os
import sys
from pathlib import Path

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

# When running from the bundled executable, the QML files are extracted to a
# temporary directory and its path is passed through this environment variable.
_QML_DIR_ENV = "ATLASVEX_QML_DIR"


def _qml_dir() -> Path:
    embedded = os.environ.get(_QML_DIR_ENV)
    if embedded:
        return Path(embedded)
    return Path(__file__).parent / "qml"


def run() -> None:
    main_qml = _qml_dir() / "Main.qml"
    app = QGuiApplication(sys.argv)

    engine = QQmlApplicationEngine()
    engine.load(main_qml)
    if not engine.rootObjects():
        sys.exit("Failed to load " + str(main_qml))

    sys.exit(app.exec())


__all__ = ["run"]
