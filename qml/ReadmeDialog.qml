import QtQuick
import QtQuick.Controls
import atlasvex

TextDialog {
    id: readmeDialog

    readonly property string readmeText: ReadmeEngine.content()

    title: qsTr("Readme")

    Flickable {
        id: readmeContent

        anchors.left: parent.left
        anchors.leftMargin: 20
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        contentHeight: readmeBody.implicitHeight
        contentWidth: width
        height: 480
        width: parent.width - 40

        ScrollBar.vertical: ScrollBar {
        }

        Text {
            id: readmeBody

            color: Theme.textMuted
            font.pixelSize: 13
            text: readmeDialog.readmeText
            textFormat: Text.MarkdownText
            width: readmeContent.width
            wrapMode: Text.WordWrap
        }
    }
}
