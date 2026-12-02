import QtQuick
import QtQuick.Controls

ApplicationWindow {
    id: root

    width: 1100
    height: 700
    visible: true
    title: qsTr("Atlasvex")
    color: Theme.bg
    flags: Qt.Window | Qt.FramelessWindowHint

    header: TitleBar {
        onAboutRequested: aboutDialog.open()
    }

    footer: StatusBar {}

    AboutDialog {
        id: aboutDialog
    }
}
