import QtQuick
import QtQuick.Controls

Rectangle {
    id: bar

    property int currentIndex: -1

    signal aboutRequested
    signal fileOpenRequested
    signal fileSaveAsRequested
    signal pageSelected(int index)
    signal readmeRequested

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
        anchors.leftMargin: 12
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
        anchors.right: brain_panel_button.left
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
        anchors.right: parent.right
        anchors.top: parent.top
        checked: bar.currentIndex === 1
        icon.source: Qt.resolvedUrl("assets/icons/brain.svg")

        onClicked: bar.pageSelected(1)
    }

// TODO: Will later be implemented
//     IconButton {
//         id: field_panel_button
//
//         ToolTip.delay: 600
//         ToolTip.text: "Field View"
//         ToolTip.timeout: 3000
//         ToolTip.visible: hovered
//         anchors.bottom: parent.bottom
//         anchors.left: brain_panel_button.right
//         anchors.top: parent.top
//         checked: bar.currentIndex === 2
//         icon.source: Qt.resolvedUrl("assets/icons/field.svg")
//
//         onClicked: bar.pageSelected(2)
//     }
    TextButton {
        id: fileButton

        ToolTip.delay: 600
        ToolTip.text: "File Menu"
        ToolTip.timeout: 3000
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.left: title.right
        anchors.leftMargin: 12
        anchors.top: parent.top
        text: qsTr("File")

        onClicked: fileMenu.open()
    }
    PopupMenu {
        id: fileMenu

        anchorItem: fileButton

        Action {
            text: qsTr("Save As…")

            onTriggered: bar.fileSaveAsRequested()
        }
        Action {
            text: qsTr("Open…")

            onTriggered: bar.fileOpenRequested()
        }
    }
    TextButton {
        id: optionsButton

        ToolTip.delay: 600
        ToolTip.text: "Options Menu"
        ToolTip.timeout: 3000
        ToolTip.visible: hovered
        anchors.bottom: parent.bottom
        anchors.left: fileButton.right
        anchors.top: parent.top
        text: qsTr("Options")

        onClicked: optionsMenu.open()
    }
    PopupMenu {
        id: optionsMenu

        anchorItem: optionsButton

        Action {
            icon.source: Qt.resolvedUrl("assets/icons/question.svg")
            text: qsTr("About")

            onTriggered: bar.aboutRequested()
        }
        Action {
            icon.source: Qt.resolvedUrl("assets/icons/readme.svg")
            text: qsTr("Readme")

            onTriggered: bar.readmeRequested()
        }
        Action {
            icon.source: Qt.resolvedUrl("assets/icons/cross.svg")
            text: qsTr("Quit")

            onTriggered: Qt.quit()
        }
    }
}
