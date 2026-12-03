import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    property int currentIndex: -1

    signal aboutRequested
    signal pageSelected(int index)

    color: Theme.surface1
    height: 40

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -1
        anchors.left: parent.left
        anchors.right: parent.right
        color: Theme.outline
        height: 1
    }
    MouseArea {
        anchors.fill: parent

        onPressed: Window.window.startSystemMove()
    }
    Label {
        id: title

        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text
        font.bold: true
        font.pixelSize: 16
        text: qsTr("Atlasvex")
    }
    IconButton {
        id: node_editor_panel_button

        ToolTip.delay: 600
        ToolTip.text: "Node Editor"
        ToolTip.timeout: 3000
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.left: title.right
        anchors.leftMargin: 12
        anchors.top: parent.top
        checked: bar.currentIndex === 0
        icon.source: Qt.resolvedUrl("assets/icons/node-editor.svg")

        onClicked: bar.pageSelected(0)
    }
    IconButton {
        id: brain_panel_button

        ToolTip.delay: 600
        ToolTip.text: "Brain View"
        ToolTip.timeout: 3000
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.left: node_editor_panel_button.right
        anchors.top: parent.top
        checked: bar.currentIndex === 1
        icon.source: Qt.resolvedUrl("assets/icons/brain.svg")

        onClicked: bar.pageSelected(1)
    }
    IconButton {
        id: field_panel_button

        ToolTip.delay: 600
        ToolTip.text: "Field View"
        ToolTip.timeout: 3000
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.left: brain_panel_button.right
        anchors.top: parent.top
        checked: bar.currentIndex === 2
        icon.source: Qt.resolvedUrl("assets/icons/field.svg")

        onClicked: bar.pageSelected(2)
    }
    TextButton {
        id: optionsButton

        ToolTip.delay: 600
        ToolTip.text: "Options Menu"
        ToolTip.timeout: 3000
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.top: parent.top
        text: qsTr("Options")

        onClicked: optionsMenu.popup(optionsButton.x, optionsButton.y + optionsButton.height)
    }
    Menu {
        id: optionsMenu

        padding: 4

        background: Rectangle {
            border.color: Theme.outline
            border.width: 1
            color: Theme.surface1
            implicitWidth: 200
            radius: 6
        }
        delegate: MenuItem {
            id: menuItem

            leftPadding: 12
            rightPadding: 12

            background: Rectangle {
                color: menuItem.highlighted ? Theme.surface2 : "transparent"
                radius: 4

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }
            contentItem: Label {
                color: menuItem.highlighted ? Theme.text : Theme.textMuted
                text: menuItem.text
                verticalAlignment: Text.AlignVCenter

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }
        }

        Action {
            text: qsTr("About")

            onTriggered: bar.aboutRequested()
        }
        Action {
            text: qsTr("Quit")

            onTriggered: Qt.quit()
        }
    }
}
