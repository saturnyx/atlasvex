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

    // ---- Position and size constants -------------------------------------
    // Position is given in the brain image's 96x64 canvas coordinates,
    // relative to the image's center, and is multiplied by the canvas zoom
    // for on-screen placement. The overlay's center sits at that point;
    // size is in on-screen pixels, independent of the zoom.

    // Center of the overlay relative to the brain image's center, in
    // canvas px.
    readonly property real brainX: -6.5
    readonly property real brainY: 0.5

    // Bezel thickness around the screen and its corner rounding.
    readonly property int bezelPadding: 0
    readonly property int bezelRadius: 0

    // On-screen width of the screen. Height follows the real V5 display
    // aspect ratio (480x272; see roboscope-ipc's display module).
    readonly property int screenWidth: 425
    readonly property real displayAspectRatio: 480 / 272
    readonly property int screenHeight: Math.round(screenWidth / displayAspectRatio)

    // -----------------------------------------------------------------------

    // Center of the brain image on the panel and the zoom factor of its
    // canvas; set by the brain panel.
    property point brainCenter
    property real brainZoom: 1

    x: brainCenter.x + brainX * brainZoom - width / 2
    y: brainCenter.y + brainY * brainZoom - height / 2

    width: screenWidth + 2 * bezelPadding
    height: screenHeight + 2 * bezelPadding
    color: Theme.surface1
    border.color: Theme.outline
    border.width: 1
    radius: bezelRadius

    // The screen itself, already at the display's aspect ratio. The display
    // engine streams the robot's frames to a BMP file on disk; a timer polls
    // the frame sequence and swaps the Image source whenever a new frame
    // lands (cache: false, so every URL change is a real reload).
    Rectangle {
        id: screen

        property int lastSeq: 0
        readonly property string frameUrl: "file://" + DisplayEngine.framePath()

        anchors.centerIn: parent
        color: Theme.bg
        radius: 2
        height: overlay.screenHeight
        width: overlay.screenWidth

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

            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            hoverEnabled: true

            onPressed: mouse => DisplayEngine.sendInput(
                0, mouse.x * 480 / width, mouse.y * 272 / height)
            onPositionChanged: mouse => {
                if (pressed)
                    DisplayEngine.sendInput(
                        1, mouse.x * 480 / width, mouse.y * 272 / height)
            }
            onReleased: mouse => DisplayEngine.sendInput(
                2, mouse.x * 480 / width, mouse.y * 272 / height)
        }

        Label {
            anchors.centerIn: parent
            color: Theme.textMuted
            font.pixelSize: 11
            text: qsTr("no signal")
            visible: screen.lastSeq === 0
        }

        Timer {
            interval: 16
            repeat: true
            running: true

            onTriggered: {
                const seq = DisplayEngine.frameSeq();
                if (seq !== screen.lastSeq) {
                    screen.lastSeq = seq;
                    frameImage.source = screen.frameUrl + "?" + seq;
                }
            }
        }
    }
}
