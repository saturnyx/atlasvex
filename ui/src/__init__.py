"""Atlasvex desktop UI entry point."""

import sys
from pathlib import Path

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

_MAIN_QML: Path = Path(__file__).parent / "qml" / "Main.qml"


def run() -> None:
    app = QGuiApplication(sys.argv)

    engine = QQmlApplicationEngine()
    engine.load(_MAIN_QML)
    if not engine.rootObjects():
        sys.exit("Failed to load " + str(_MAIN_QML))

    sys.exit(app.exec())


__all__ = ["run"]
