import QtQuick
import QtQuick.Controls
import ".."
import atlasvex

Rectangle {
    id: overlay

    property point brainCenter
    readonly property real brainX: -12
    readonly property real brainY: -0.7
    property real brainZoom: 1
    readonly property real displayAspectRatio: 480 / 272

    readonly property string frameUrl: "file://" + DisplayEngine.framePath()
    property int lastSeq: 0
    readonly property int screenHeight: Math.round(screenWidth / displayAspectRatio)
    readonly property int screenWidth: 372

    color: Theme.bg
    height: screenHeight
    radius: 2
    width: screenWidth
    x: brainCenter.x + brainX * brainZoom - width / 2
    y: brainCenter.y + brainY * brainZoom - height / 2

    Image {
        id: frameImage

        anchors.fill: parent
        cache: false
        fillMode: Image.Stretch
        source: ""
    }

    MouseArea {
        id: touchArea

        acceptedButtons: Qt.LeftButton
        anchors.fill: parent
        hoverEnabled: true

        onPositionChanged: mouse => {
            if (pressed)
                DisplayEngine.sendInput(1, mouse.x * 480 / width, mouse.y * 272 / height);
        }
        onPressed: mouse => DisplayEngine.sendInput(0, mouse.x * 480 / width, mouse.y * 272 / height)
        onReleased: mouse => DisplayEngine.sendInput(2, mouse.x * 480 / width, mouse.y * 272 / height)
    }
    Label {
        anchors.centerIn: parent
        color: Theme.textMuted
        font.pixelSize: 11
        text: qsTr("no signal")
        visible: overlay.lastSeq === 0
    }
    Timer {
        interval: 16
        repeat: true
        running: true

        onTriggered: {
            const seq = DisplayEngine.frameSeq();
            if (seq !== overlay.lastSeq) {
                overlay.lastSeq = seq;
                frameImage.source = overlay.frameUrl + "?" + seq;
            }
        }
    }
}
