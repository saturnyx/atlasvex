import QtQuick
import QtQuick.Controls
import atlasvex

Item {
    id: view

    property int currentIndex: 1
    property real pagePosition: currentIndex

    function restorePorts(ports) {
        brainPanel.restorePorts(ports);
    }

    anchors.fill: parent
    clip: true

    Behavior on pagePosition {
        NumberAnimation {
            duration: 400
            easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
            easing.type: Easing.Bezier
        }
    }

    Row {
        id: pages

        height: view.height
        width: view.width * 3
        x: -view.pagePosition * view.width

        NodeEditorPanel {
            height: view.height
            width: view.width
        }
        BrainPanel {
            id: brainPanel

            height: view.height
            width: view.width
        }
        Rectangle {
            color: "#000011"
            height: view.height
            width: view.width
        }
    }
}
