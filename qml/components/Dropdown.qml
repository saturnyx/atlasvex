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
    rightPadding: 26
    topPadding: 6

    background: Rectangle {
        border.color: Theme.outline
        border.width: 1
        color: control.hovered ? Theme.surface2 : Theme.surface1
        radius: 6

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
        leftPadding: 6
        rightPadding: 6
        width: control.width - 16

        background: Rectangle {
            color: item.highlighted ? Theme.surface2 : "transparent"
            radius: 4
        }
        contentItem: Label {
            color: item.highlighted ? Theme.text : Theme.textMuted
            text: item.modelData
            verticalAlignment: Text.AlignVCenter
        }
    }
    indicator: Label {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.textMuted
        text: "\u25BE"
    }
    popup: Popup {
        implicitHeight: contentItem.implicitHeight + 8
        padding: 4
        width: control.width
        y: control.height + 4

        background: Rectangle {
            border.color: Theme.outline
            border.width: 1
            color: Theme.surface1
            radius: 6
        }
        contentItem: ListView {
            clip: true
            currentIndex: control.highlightedIndex
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
        }
    }
}
