import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

ToolButton {
    id: control

    width: 42

    icon.color: control.hovered ? Theme.surface1
              : Theme.textMuted
    anchors.margins: -1


    contentItem: Item {
        IconImage {
            name: control.icon.name
            source: control.icon.source
            color: control.icon.color
            anchors.fill: parent
            anchors.margins: 6
            fillMode: IconImage.PreserveAspectFit
            smooth: true
        }
    }

    background: Rectangle {
        border.width: 1
        border.color: Theme.outline
        color: control.pressed ? Theme.textMuted
             : control.hovered ? Theme.text
             : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: 200
            }
        }
    }
}
