import QtQuick
import ".."
import QtQuick.Controls

Button {
    id: control

    anchors.margins: -1
    leftPadding: 16
    rightPadding: 16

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
    contentItem: Label {
        bottomPadding: 5
        color: control.hovered ? Theme.surface1 : Theme.textMuted
        font.weight: 600
        horizontalAlignment: Text.AlignHCenter
        text: control.text
        topPadding: 5
        verticalAlignment: Text.AlignVCenter

        Behavior on color {
            ColorAnimation {
                duration: 200
            }
        }
    }
}
