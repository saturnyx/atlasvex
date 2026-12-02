import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

ToolButton {
    id: control

    anchors.margins: -1
    icon.color: control.hovered ? Theme.surface1 : Theme.textMuted
    width: control.height

    background: Rectangle {
        border.color: Theme.outline
        border.width: 1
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
