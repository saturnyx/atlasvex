pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

// Themed dialog template for showing text: title header, scrollable body
// and a Close button. Set title and text at the usage site; long text
// scrolls once the body exceeds maxBodyHeight. The dialog slides up from
// the bottom edge when opened.
Dialog {
    id: dialog

    // Body text.
    property alias text: body.text

    // Largest height of the body before it starts scrolling.
    property int maxBodyHeight: 260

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
    contentItem: TextArea {
        id: body

        bottomPadding: 20
        color: Theme.textMuted
        font.pixelSize: 13
        // Clamp the body height so long text scrolls instead of growing
        // the dialog; short text keeps the dialog content-sized.
        implicitHeight: Math.min(contentHeight + topPadding + bottomPadding, dialog.maxBodyHeight)
        leftPadding: 20
        readOnly: true
        rightPadding: 20
        topPadding: 0
        wrapMode: TextArea.Wrap

        background: Rectangle {
            color: Theme.surface1
        }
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
