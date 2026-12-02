import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    signal aboutRequested()
    signal switchRequested()
    signal pageSelected(int index)

    property int currentIndex: -1

    height: 40
    color: Theme.surface1

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -1
        height: 1
        color: Theme.outline
    }

    MouseArea {
        anchors.fill: parent
        onPressed: Window.window.startSystemMove()
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("Atlasvex")
        font.pixelSize: 14
        font.bold: true
        color: Theme.text
    }
        IconButton {
            icon.source: "assets/icons/node-editor.svg"
            checked: bar.currentIndex === 0
            onClicked: bar.pageSelected(0)
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: middle.left
        }

        IconButton {
            id: middle
            icon.source: "assets/icons/grid.svg"
            checked: bar.currentIndex === 1
            onClicked: bar.pageSelected(1)
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: right.left
        }

        IconButton {
            id: right
            icon.name: "preferences-system-symbolic"
            checked: bar.currentIndex === 2
            onClicked: bar.pageSelected(2)
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: optionsButton.left
        }


    StyledButton {
        id: optionsButton

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        text: qsTr("Options")

        onClicked: optionsMenu.popup(optionsButton.x, optionsButton.y + optionsButton.height)
    }

    Menu {
        id: optionsMenu

        padding: 4

        background: Rectangle {
            implicitWidth: 200
            radius: 6
            color: Theme.surface1
            border.width: 1
            border.color: Theme.outline
        }

        delegate: MenuItem {
            id: menuItem

            leftPadding: 12
            rightPadding: 12

            contentItem: Label {
                text: menuItem.text
                color: menuItem.highlighted ? Theme.text : Theme.textMuted
                verticalAlignment: Text.AlignVCenter

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }

            background: Rectangle {
                radius: 4
                color: menuItem.highlighted ? Theme.surface2 : "transparent"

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
