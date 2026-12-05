import QtQuick
import QtQuick.Controls
import atlasvex

Rectangle {
    id: bar

    property bool ipcConnected: false

    function refreshConnectionStatus() {
        ipcConnected = SimEngine.ipcConnected();
    }

    color: Theme.surface1
    height: 28

    Component.onCompleted: refreshConnectionStatus()

    Timer {
        interval: 500
        repeat: true
        running: true

        onTriggered: bar.refreshConnectionStatus()
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        color: Theme.outline
        height: 1
    }
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Image {
            anchors.verticalCenter: parent.verticalCenter
            height: 28
            smooth: false
            source: bar.ipcConnected ? "qrc:/atlasvex/assets/icons/connected.svg" : "qrc:/atlasvex/assets/icons/disconnected.svg"
            sourceSize: Qt.size(32, 32)
            width: 28
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.textMuted
            text: bar.ipcConnected ? qsTr("Connected") : qsTr("Disconnected")
        }
    }
}
