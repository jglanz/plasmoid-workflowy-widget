#!/usr/bin/env python3
import sys
import os

try:
    from PySide6.QtGui import QGuiApplication, QIcon, QSurfaceFormat
    from PySide6.QtQml import QQmlApplicationEngine
except ImportError:
    from PyQt6.QtGui import QGuiApplication, QIcon, QSurfaceFormat
    from PyQt6.QtQml import QQmlApplicationEngine


def main():
    fmt = QSurfaceFormat()
    fmt.setAlphaBufferSize(8)
    QSurfaceFormat.setDefaultFormat(fmt)

    app = QGuiApplication(sys.argv)
    app.setApplicationName("workflowy-widget")
    app.setOrganizationName("workflowy-widget")
    app.setWindowIcon(QIcon.fromTheme("view-list-tree"))

    engine = QQmlApplicationEngine()
    qml_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), "qml", "main.qml")
    engine.load(qml_file)

    if not engine.rootObjects():
        sys.exit(-1)

    sys.exit(app.exec())


if __name__ == "__main__":
    main()
