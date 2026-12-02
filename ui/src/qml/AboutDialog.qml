import QtQuick
import QtQuick.Controls

Dialog {
    id: aboutDialog

    modal: true
    anchors.centerIn: parent
    width: 380
    padding: 0

    background: Rectangle {
        color: Theme.surface1
        border.width: 1
        border.color: Theme.outline
    }

    header: Label {
        text: qsTr("Atlasvex")
        font.pixelSize: 18
        font.bold: true
        color: Theme.text
        leftPadding: 20
        topPadding: 20
        bottomPadding: 4
    }

    contentItem: Label {
        text: qsTr("Version 0.1.0\n\nAtlasvex node-based application.")
        font.pixelSize: 13
        color: Theme.textMuted
        wrapMode: Text.WordWrap
        leftPadding: 20
        rightPadding: 20
        topPadding: 0
        bottomPadding: 20
    }

    footer: StyledButton {
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTr("Close")

        onClicked: aboutDialog.close()
    }
}
