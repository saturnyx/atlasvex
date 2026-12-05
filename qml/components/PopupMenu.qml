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
    // site. Submenus leave placement to their parent menu.
    property Item anchorItem: null
    property bool isSubmenu: false

    // Resting position, below the anchor item.
    readonly property real restX: anchorItem ? anchorItem.x : 0
    readonly property real restY: anchorItem ? anchorItem.y + anchorItem.height : 0

    padding: 4

    onAboutToShow: {
        if (!isSubmenu) {
            x = restX;
            y = restY;
        }
    }

    // Fade while sliding straight down into place. Only opacity and y are
    // animated — never height — so the popup keeps its natural size from
    // the first open on and no animation can leave it truncated.
    property Transition anchoredEnter: Transition {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
            from: 0
            property: "opacity"
            to: 1
        }
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
            from: menu.restY - 10
            property: "y"
            to: menu.restY
        }
    }
    property Transition anchoredExit: Transition {
        NumberAnimation {
            duration: 140
            easing.type: Easing.InQuad
            property: "opacity"
            to: 0
        }
        NumberAnimation {
            duration: 140
            easing.type: Easing.InQuad
            property: "y"
            to: menu.restY - 10
        }
    }
    enter: isSubmenu ? null : anchoredEnter
    exit: isSubmenu ? null : anchoredExit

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
            color: item.highlighted ? Theme.surface2 : Theme.surface1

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
