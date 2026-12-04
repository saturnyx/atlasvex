pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

// Themed popup menu template: the app's shared Menu styling — padding,
// background and item delegate. Actions and open/close handling stay at
// the usage site.
Menu {
    id: menu

    padding: 4

    background: Rectangle {
        border.color: Theme.outline
        border.width: 1
        color: Theme.surface1
        implicitWidth: 200
        radius: 6
    }
    delegate: MenuItem {
        id: item

        leftPadding: 12
        rightPadding: 12

        background: Rectangle {
            color: item.highlighted ? Theme.surface2 : "transparent"
            radius: 4

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }
        contentItem: Label {
            color: item.highlighted ? Theme.text : Theme.textMuted
            text: item.text
            verticalAlignment: Text.AlignVCenter

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }
    }
}
