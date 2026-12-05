pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

ComboBox {
    id: control

    bottomPadding: 6
    leftPadding: 10
    rightPadding: 10
    topPadding: 6

    background: Rectangle {
        border.color: Theme.outline
        border.width: 1
        color: control.hovered ? Theme.surface2 : Theme.surface1

        Behavior on color {
            ColorAnimation {
                duration: 200
            }
        }
    }
    contentItem: Label {
        color: Theme.text
        elide: Label.ElideRight
        text: control.displayText
        verticalAlignment: Text.AlignVCenter
    }
    delegate: ItemDelegate {
        id: item

        required property int index
        required property string modelData

        highlighted: control.highlightedIndex === index
        width: control.width

        background: Rectangle {
            color: item.highlighted ? Theme.surface2 : "transparent"
        }
        contentItem: Label {
            color: item.highlighted ? Theme.text : Theme.textMuted
            text: item.modelData
            verticalAlignment: Text.AlignVCenter
        }
    }
    popup: Popup {
        id: popup

        // Resting position, just below the combobox.
        readonly property real restY: control.height + 4

        implicitHeight: contentItem.implicitHeight + 8
        padding: 4
        width: control.width
        y: popup.restY

        // Fade while sliding straight down into place. Only opacity and y
        // are animated — never height — so the popup keeps its natural
        // size from the first open on and no animation can leave it
        // truncated.
        enter: Transition {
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
                from: popup.restY - 10
                property: "y"
                to: popup.restY
            }
        }
        exit: Transition {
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
                to: popup.restY - 10
            }
        }

        background: Rectangle {
            border.color: Theme.outline
            border.width: 1
            color: Theme.surface1
        }
        contentItem: ListView {
            clip: true
            currentIndex: control.highlightedIndex
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
        }
    }
}
