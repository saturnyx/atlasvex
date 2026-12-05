import QtQuick
import QtQuick.Controls

SwipeView {
    id: view

    anchors.fill: parent
    interactive: false

    NodeEditorPanel {
    }
    BrainPanel {
    }
    Rectangle {
        color: "#000011"
    }
}
