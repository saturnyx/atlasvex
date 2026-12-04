import QtQuick
import QtQuick.Controls
import ".."
import atlasvex

// Floating V5 display screen over the brain panel.
//
// This overlay is a sibling of the pixel-art scene, never a child of it: the
// scene renders into a 96x64 layer texture that is upscaled by an integer
// zoom, and anything placed inside it inherits that grid. It is positioned
// in the brain image's own canvas coordinates instead, and stays crisp at
// every window size.
Rectangle {
    id: overlay

    property point brainCenter
    readonly property real brainX: -12
    readonly property real brainY: -0.7
    property real brainZoom: 1
    readonly property real displayAspectRatio: 480 / 272

    // The display engine streams the robot's frames to a BMP file on disk; a
    // timer polls the frame sequence and swaps the Image source whenever a
    // new frame lands (cache: false, so every URL change is a real reload).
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

    // Forwards clicks and drags to the robot program as display input.
    // Coordinates are mapped from the (stretched) image into the
    // display's native 480x272 space.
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
