import QtQuick
import QtQuick.Controls

SwipeView {
    id: view
    anchors.fill: parent
    interactive: false

    Rectangle {
        color: "#ff0000"
    }
    Rectangle {
        color: "#000000"
    }
    Rectangle {
        color: "#0000ff"
    }
}
