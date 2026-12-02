import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    property int currentIndex: -1

    signal aboutRequested
    signal pageSelected(int index)
    signal switchRequested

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
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text
        font.bold: true
        font.pixelSize: 14
        text: qsTr("Atlasvex")
    }
    IconButton {
        ToolTip.delay: 600
        ToolTip.text: "Node Editor"
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.right: middle.left
        anchors.top: parent.top
        checked: bar.currentIndex === 0
        icon.source: "assets/icons/node-editor.svg"

        onClicked: bar.pageSelected(0)
    }
    IconButton {
        id: middle

        ToolTip.delay: 600
        ToolTip.text: "Field Plotter"
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.right: right.left
        anchors.top: parent.top
        checked: bar.currentIndex === 1
        icon.source: "assets/icons/grid.svg"

        onClicked: bar.pageSelected(1)
    }
    IconButton {
        id: right

        ToolTip.delay: 600
        ToolTip.text: "3D Viewport"
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.right: optionsButton.left
        anchors.top: parent.top
        checked: bar.currentIndex === 2
        icon.source: "assets/icons/3d.svg"

        onClicked: bar.pageSelected(2)
    }
    IconButton {
        id: optionsButton

        ToolTip.delay: 600
        ToolTip.text: "Options Menu"
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.top: parent.top
        icon.source: "assets/icons/options.svg"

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
            text: qsTr("Switch")

            onTriggered: bar.switchRequested()
        }
        Action {
            text: qsTr("Quit")

            onTriggered: Qt.quit()
        }
    }
}
