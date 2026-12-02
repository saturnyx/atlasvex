import QtQuick
import QtQuick.Controls

ApplicationWindow {
    id: root

    color: Theme.bg
    flags: Qt.Window | Qt.FramelessWindowHint
    font.family: manrope.name
    font.pixelSize: 13
    height: 700
    title: qsTr("Atlasvex")
    visible: true
    width: 1100

    footer: StatusBar {
    }
    header: TitleBar {
        id: titleBar

        currentIndex: view.currentIndex

        onAboutRequested: aboutDialog.open()
        onPageSelected: index => view.currentIndex = index
        onSwitchRequested: view.currentIndex = (view.currentIndex + 1) % view.count
    }

    Component.onCompleted: {
        // Restyle the shared default ToolTip used by all attached ToolTip.* usage
        const tip = ToolTip.toolTip;
        tip.delay = 600;
        tip.timeout = 3000;
        tip.padding = 4;
        tip.background.color = Theme.surface1;
        tip.background.border.width = 1;
        tip.background.border.color = Theme.outline;
        tip.background.radius = 6;
        tip.contentItem.color = Theme.text;
        tip.contentItem.font.pixelSize = 12;
        tip.contentItem.leftPadding = 6;
        tip.contentItem.rightPadding = 6;
    }

    FontLoader {
        id: manrope

        source: "qrc:/atlasvex/assets/fonts/manrope/Manrope-VariableFont_wght.ttf"
    }
    View {
        id: view
    }
    AboutDialog {
        id: aboutDialog
    }
}
