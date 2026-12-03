import QtQuick
import QtQuick.Controls
import ".."
import QtQuick.Controls.impl

ToolButton {
    id: control

    icon.color: control.hovered ? Theme.surface1 : control.checked ? Theme.text : Theme.textMuted
    width: control.height

    background: Rectangle {
        color: control.pressed ? Theme.textMuted : control.hovered ? Theme.text : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: 200
            }
        }
    }
    contentItem: Item {
        IconImage {
            anchors.fill: parent
            anchors.margins: 6
            color: control.icon.color
            fillMode: IconImage.PreserveAspectFit
            name: control.icon.name
            smooth: true
            source: control.icon.source
        }
    }
}
