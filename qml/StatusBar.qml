import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    color: Theme.surface1
    height: 28

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        color: Theme.outline
        height: 1
    }
    Label {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.textMuted
        text: qsTr("Ready")
    }
}
