import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import atlasvex

ApplicationWindow {
    id: root

    function showFileError(error) {
        fileError.text = error;
        fileError.open();
    }

    color: Theme.bg
    flags: Qt.Window | Qt.FramelessWindowHint
    font.family: manrope.name
    font.pixelSize: 13
    height: 700
    title: qsTr("Atlasvex")
    visible: true
    width: 1100

    footer: StatusBar {
    }
    header: TitleBar {
        id: titleBar

        currentIndex: view.currentIndex

        onAboutRequested: aboutDialog.open()
        onFileOpenRequested: {
            const error = GraphEngine.openDocument();
            if (!error)
                view.restorePorts(JSON.parse(SimEngine.portConfigurationJson()).ports);
            else
                root.showFileError(error);
        }
        onFileSaveAsRequested: {
            const error = GraphEngine.saveDocument();
            if (error)
                root.showFileError(error);
        }
        onPageSelected: index => view.currentIndex = index
        onReadmeRequested: readmeDialog.open()
    }

    FontLoader {
        id: manrope

        source: "qrc:/atlasvex/assets/fonts/manrope/Manrope-VariableFont_wght.ttf"
    }
    // ToolTip attached properties cannot attach to a Window, only to an Item,
    // so the shared tooltip's appearance is restyled from this Item. Timing is
    // not set here: the attached show path ignores the shared tooltip's
    // delay/timeout, so each control sets ToolTip.delay/timeout itself.
    Item {
        Component.onCompleted: {
            const tip = ToolTip.toolTip;
            tip.padding = 4;
            // qmllint disable missing-property
            tip.background.color = Theme.surface1;
            tip.background.border.width = 1;
            tip.background.border.color = Theme.outline;
            tip.background.radius = 6;
            tip.contentItem.color = Theme.text;
            tip.contentItem.font.pixelSize = 12;
            tip.contentItem.leftPadding = 6;
            tip.contentItem.rightPadding = 6;
            // qmllint enable missing-property
        }
    }
    View {
        id: view
    }
    AboutDialog {
        id: aboutDialog
    }
    ReadmeDialog {
        id: readmeDialog
    }
    MessageDialog {
        id: fileError

        buttons: MessageDialog.Ok
        title: qsTr("File Error")
    }
}
