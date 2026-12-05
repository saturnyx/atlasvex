pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

// Basic themed dialog shell. Usage sites provide and size their own body
// content; layout and scrolling belong to the caller.
Dialog {
    id: dialog

    default property alias bodyContent: body.data

    property real yTarget: parent.height

    modal: true
    padding: 0
    width: 380
    x: Math.round((parent.width - width) / 2)
    y: yTarget

    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.6)

        Behavior on opacity {
            NumberAnimation {
                duration: 280
                easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
                easing.type: Easing.Bezier
            }
        }
    }
    background: Rectangle {
        border.color: Theme.outline
        border.width: 1
        color: Theme.surface1
    }
    contentItem: Item {
        id: body

        implicitHeight: childrenRect.height
        implicitWidth: childrenRect.width
    }
    enter: Transition {
        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
            from: 0
            property: "opacity"
            to: 1
        }
    }
    exit: Transition {
        NumberAnimation {
            duration: 280
            easing.type: Easing.InQuad
            property: "opacity"
            to: 0
        }
    }
    footer: TextButton {
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTr("Close")

        onClicked: dialog.close()
    }
    header: Label {
        bottomPadding: 4
        color: Theme.text
        elide: Label.ElideRight
        font.bold: true
        font.pixelSize: 18
        leftPadding: 20
        rightPadding: 20
        text: dialog.title
        topPadding: 20
    }
    Behavior on y {
        NumberAnimation {
            duration: 580
            easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
            easing.type: Easing.Bezier
        }
    }

    onAboutToHide: yTarget = parent.height
    onAboutToShow: yTarget = Math.round((parent.height - height) / 2)
}
