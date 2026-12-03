import QtQuick
import QtQuick.Controls

SwipeView {
    id: view

    anchors.fill: parent
    interactive: false

    BrainPanel {
    }
    Rectangle {
        color: "#000000"
    }
    Rectangle {
        color: "#000011"
    }
}
