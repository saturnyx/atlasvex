pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

// Themed dropdown template: the app's shared ComboBox styling — colors,
// paddings, indicator and popup. Model, selection state and handlers stay
// at the usage site.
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

        implicitHeight: contentItem.implicitHeight + 8
        // Clip so the height animation unfolds the list straight down and
        // folds it away again, instead of spilling items outside the frame.
        clip: true
        padding: 4
        width: control.width
        y: control.height + 4

        enter: Transition {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
                from: 0
                property: "height"
                to: popup.implicitHeight
            }
        }
        exit: Transition {
            NumberAnimation {
                duration: 140
                easing.type: Easing.InQuad
                from: popup.implicitHeight
                property: "height"
                to: 0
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
