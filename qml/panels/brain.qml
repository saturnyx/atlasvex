pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Window
import ".."

Rectangle {
    id: panel

    // Entries for the side list: { side, number } of every checked pin.
    // Recomputed on model changes; bindings cannot track ListModel reads,
    // so this is updated imperatively via the Connections below.
    property var checkedEntries: []

    // Indexes of checked pins per side: "top" are indexes into the
    // right-side-up list, "bottom" into the upside-down list.
    function checkedPinIndexes() {
        const top = [];
        const bottom = [];
        for (let i = 0; i < uprightPins.count; ++i) {
            if (uprightPins.get(i).checked)
                top.push(i);
        }
        for (let i = 0; i < flippedPins.count; ++i) {
            if (flippedPins.get(i).checked)
                bottom.push(i);
        }
        return {
            top: top,
            bottom: bottom
        };
    }

    function updateCheckedEntries() {
        const idx = checkedPinIndexes();
        const entries = [];
        // Pin numbering: bottom pins are 1-10, top pins continue at 11-21.
        // Bottom is pushed first so the list reads in ascending port order.
        for (const i of idx.bottom) {
            entries.push({
                number: i + 1
            });
        }
        for (const i of idx.top) {
            entries.push({
                number: i + 11
            });
        }
        checkedEntries = entries;
    }

    Component.onCompleted: updateCheckedEntries()

    Connections {
        target: uprightPins

        function onDataChanged() {
            panel.updateCheckedEntries();
        }
    }

    Connections {
        target: flippedPins

        function onDataChanged() {
            panel.updateCheckedEntries();
        }
    }

    color: Theme.bg

    // 30%: list of selected pins.
    Rectangle {
        id: sidebar

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.top: parent.top
        color: "transparent"
        width: parent.width * 0.3

        // Scrollable without a scrollbar: drag, wheel and touch all work
        // through the Flickable; clip keeps cards inside while scrolling.
        Flickable {
            id: sidebarScroll

            anchors.fill: parent
            anchors.margins: 12
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            contentHeight: selectedList.height
            flickDeceleration: 3000

            Column {
                id: selectedList

                spacing: 8
                width: sidebarScroll.width

                Label {
                    color: Theme.text
                    font.bold: true
                    text: qsTr("Selected Ports")
                }

                Label {
                    color: Theme.textMuted
                    text: qsTr("None")
                    visible: panel.checkedEntries.length === 0
                }

                Repeater {
                    model: panel.checkedEntries

                    delegate: SideCard {
                        required property var modelData

                        icon: "qrc:/atlasvex/assets/illustrations/pin-pressed.png"
                        text: qsTr("Port") + " " + modelData.number
                    }
                }
            }
        }
    }

    // Separator between the side panel and the brain view.
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: parent.width * 0.3
        anchors.top: parent.top
        color: Theme.outline
        width: 1
    }

    // 70%: the brain view.
    Rectangle {
        id: view

        // The brain and the pins were drawn together on one 96x64 Aseprite
        // canvas. Everything is composed into a single 96x64 texture (their
        // native resolution) which is then upscaled by one shared integer
        // zoom, so the pixel grids can never drift apart.
        readonly property int designHeight: 64
        readonly property int designWidth: 96
        readonly property real dpr: Screen.devicePixelRatio
        readonly property int padding: 12
        readonly property int zoom: Math.max(1, Math.min(
            Math.floor((width - 2 * padding) / designWidth),
            Math.floor((height - 2 * padding) / designHeight)))

        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.top: parent.top
        color: "transparent"
        width: parent.width * 0.7

        Item {
            id: scene

            height: view.designHeight * view.zoom
            layer.enabled: true
            layer.mipmap: false
            layer.smooth: false
            layer.textureSize: Qt.size(view.designWidth, view.designHeight)
            width: view.designWidth * view.zoom

            // Snap the upscaled quad to whole device pixels, centered in the
            // padded area.
            x: view.padding
               + Math.round((view.width - 2 * view.padding - width) / 2 * view.dpr) / view.dpr
            y: view.padding
               + Math.round((view.height - 2 * view.padding - height) / 2 * view.dpr) / view.dpr

            Image {
                anchors.fill: parent
                mipmap: false
                smooth: false
                source: "qrc:/atlasvex/assets/illustrations/brain.png"
                sourceSize: Qt.size(view.designWidth, view.designHeight)
            }

            // Right-side-up pins.
            Repeater {
                delegate: PinSlot {
                }
                model: ListModel {
                    id: uprightPins

                    ListElement {
                        checked: false
                        px: 14
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 20
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 26
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 32
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 38
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 45
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 51
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 57
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 63
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 69
                        py: 58
                    }
                    ListElement {
                        checked: false
                        px: 92
                        py: 20
                    }
                }
            }

            // Upside-down pins.
            Repeater {
                delegate: PinSlot {
                    flipped: true
                }
                model: ListModel {
                    id: flippedPins

                    ListElement {
                        checked: false
                        px: 14
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 20
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 26
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 32
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 38
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 45
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 51
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 57
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 63
                        py: 6
                    }
                    ListElement {
                        checked: false
                        px: 69
                        py: 6
                    }
                }
            }
        }
    }

    // Sidebar building block: a card with a small icon above a label, so new
    // widgets can add entries without own layout work.
    component SideCard: Rectangle {
        id: card

        property alias icon: cardIcon.source
        property alias text: cardLabel.text

        border.color: Theme.outline
        border.width: 1
        color: Theme.surface1
        height: cardBody.implicitHeight + 2 * 14
        width: parent.width

        Column {
            id: cardBody

            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Image {
                id: cardIcon

                height: 20
                mipmap: false
                smooth: false
                sourceSize: Qt.size(5, 5)
                width: 20
            }

            Label {
                id: cardLabel

                color: Theme.text
                elide: Label.ElideRight
                font.pixelSize: 14
                width: parent.width
            }
        }
    }

    // Shared delegate: 5px pin centered on (px, py) in design pixels;
    // the left/top edges land on whole texels of the 96x64 layer texture.
    // checked state lives in the model roles, not in the delegate.
    component PinSlot: Pin {
        required property var model
        required property real px
        required property real py

        checked: model.checked
        height: width
        width: 5 * view.zoom
        x: (px - 2) * view.zoom
        y: (py - 2) * view.zoom

        onToggled: model.checked = !model.checked
    }
}
