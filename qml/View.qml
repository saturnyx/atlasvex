import QtQuick
import QtQuick.Controls

SwipeView {
    id: view

    anchors.fill: parent
    interactive: false

    Rectangle {
        color: "#000000"
    }

    BrainPanel {
    }

    Rectangle {
        color: "#000011"
    }
}
