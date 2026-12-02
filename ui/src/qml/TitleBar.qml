import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    height: 40
    color: Theme.surface1

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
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

    ToolButton {
        id: optionsButton

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        leftPadding: 16
        rightPadding: 16
        text: qsTr("Options")

        contentItem: Label {
            text: optionsButton.text
            color: optionsButton.pressed ? Theme.surface1
                 : optionsButton.hovered ? Theme.text
                 : Theme.textMuted
            verticalAlignment: Text.AlignVCenter

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

        background: Rectangle {
            radius: 0
            border.width: 1
            border.color: Theme.outline
            color: optionsButton.pressed ? Theme.text : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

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
            text: qsTr("Quit")
            onTriggered: Qt.quit()
        }
    }
}
