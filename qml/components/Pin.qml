import QtQuick

Image {
    id: pin

    property bool checked: false
    property bool flipped: false

    signal toggled

    mipmap: false
    smooth: false
    source: checked ? "qrc:/atlasvex/assets/illustrations/pin-pressed.png" : "qrc:/atlasvex/assets/illustrations/pin.png"
    sourceSize: Qt.size(10, 10)

    // Vertical mirror about the item's center; the bounding rect is
    // unchanged, so the pixel-grid alignment is preserved.
    transform: Scale {
        origin.x: pin.width / 2
        origin.y: pin.height / 2
        xScale: 1
        yScale: pin.flipped ? -1 : 1
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        onClicked: pin.toggled()
    }
}
