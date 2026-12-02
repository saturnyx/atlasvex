import QtQuick
import QtQuick.Controls

Dialog {
    id: aboutDialog

    modal: true
    width: 380
    padding: 0

    x: Math.round((parent.width - width) / 2)
    y: yTarget

    property real yTarget: parent.height

    onAboutToShow: yTarget = Math.round((parent.height - height) / 2)
    onAboutToHide: yTarget = parent.height

    Behavior on y {
        NumberAnimation { duration: 580; easing.type: Easing.Bezier; easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0] }
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
    }

    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: 280; easing.type: Easing.InQuad }
    }

    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.6)

        Behavior on opacity {
            NumberAnimation { duration: 280; easing.type: Easing.Bezier; easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0] }
        }
    }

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
