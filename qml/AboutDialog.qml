import QtQuick
import QtQuick.Controls
import atlasvex

TextDialog {
    id: aboutDialog

    title: qsTr("Atlasvex")

    Text {
        id: versionText

        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.top: parent.top
        color: Theme.textMuted
        font.pixelSize: 13
        text: qsTr("Version %1").arg(AppInfo.version())
        width: parent.width - 40
        wrapMode: Text.WordWrap
    }
    Flickable {
        id: aboutContent

        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.top: versionText.bottom
        anchors.topMargin: 8
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        contentHeight: aboutText.implicitHeight
        contentWidth: width
        height: 260
        width: parent.width - 40

        ScrollBar.vertical: ScrollBar {
        }

        Text {
            id: aboutText

            color: Theme.textMuted
            font.pixelSize: 13
            text: qsTr("Licensed under GPL-v3\n\nSpecial thanks to Vexide and its contributors for developing the roboscope-ipc project which Atlasvex is based on.")
            width: aboutContent.width
            wrapMode: Text.WordWrap
        }
    }
}
