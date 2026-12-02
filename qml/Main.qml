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

    FontLoader {
        id: manrope
        source: "qrc:/atlasvex/assets/fonts/manrope/Manrope-VariableFont_wght.ttf"
    }

    font.family: manrope.name
    font.pixelSize: 13

    header: TitleBar {
        id: titleBar
        currentIndex: view.currentIndex
        onAboutRequested: aboutDialog.open()
        onSwitchRequested: view.currentIndex = (view.currentIndex + 1) % view.count
        onPageSelected: (index) => view.currentIndex = index
    }

    View { id: view }

    footer: StatusBar {}

    AboutDialog {
        id: aboutDialog
    }
}
