pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

Slider {
    id: control

    implicitHeight: 20

    background: Rectangle {
        color: Theme.outline
        height: implicitHeight
        implicitHeight: 4
        radius: 2
        width: control.availableWidth
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2

        Rectangle {
            color: control.enabled ? Theme.textMuted : Theme.outline
            height: parent.height
            radius: parent.radius
            width: control.visualPosition * parent.width
        }
    }
    handle: Rectangle {
        border.color: control.hovered || control.pressed ? Theme.textMuted : Theme.outline
        border.width: 1
        color: control.pressed ? Theme.textMuted : Theme.surface2
        height: implicitHeight
        implicitHeight: 14
        implicitWidth: 14
        radius: 2
        width: implicitWidth
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
    }
}
