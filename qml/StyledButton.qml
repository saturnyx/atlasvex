import QtQuick
import QtQuick.Controls

Button {
    id: control

    leftPadding: 16
    rightPadding: 16
    anchors.margins: -1

    contentItem: Label {
        text: control.text
        color: control.hovered ? Theme.surface1
             : Theme.textMuted
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        topPadding: 5
        bottomPadding: 5

        Behavior on color {
            ColorAnimation {
                duration: 200
            }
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
