pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import ".."

// Themed popup menu template: the app's shared Menu styling — padding,
// background and item delegate. Actions and open/close handling stay at
// the usage site. Menu items gain an icon when their Action sets
// icon.source or icon.name; iconless items render text only.
Menu {
    id: menu

    // Item to rest against: the menu opens below its bottom edge, left-aligned
    // with it. The usage site sets it; open/close handling stay at the usage
    // site.
    property Item anchorItem: null

    // Resting position, below the anchor item.
    readonly property real restX: anchorItem ? anchorItem.x : 0
    readonly property real restY: anchorItem ? anchorItem.y + anchorItem.height : 0

    // Clip so the height animation unfolds the menu straight down and
    // folds it away again, instead of spilling items outside the frame.
    padding: 4
    clip: true
    x: restX
    y: restY

    enter: Transition {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
            from: 0
            property: "height"
            to: menu.implicitHeight
        }
    }
    exit: Transition {
        NumberAnimation {
            duration: 140
            easing.type: Easing.InQuad
            from: menu.implicitHeight
            property: "height"
            to: 0
        }
    }

    background: Rectangle {
        border.color: Theme.outline
        border.width: 1
        color: Theme.surface1
        implicitWidth: 200
    }
    delegate: MenuItem {
        id: item

        leftPadding: 12
        rightPadding: 12

        background: Rectangle {
            color: item.highlighted ? Theme.surface2 : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }
        contentItem: Row {
            spacing: 8

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                color: item.highlighted ? Theme.text : Theme.textMuted
                fillMode: IconImage.PreserveAspectFit
                height: 18
                name: item.icon.name
                smooth: false
                source: item.icon.source
                visible: item.icon.name !== "" || item.icon.source.toString() !== ""
                width: 18
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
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
}
