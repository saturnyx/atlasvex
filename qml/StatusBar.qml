import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    height: 28
    color: Theme.surface1

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.outline
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("Ready")
        color: Theme.textMuted
    }
}
