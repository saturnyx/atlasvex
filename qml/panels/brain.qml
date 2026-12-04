pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Window
import ".."
import atlasvex

Rectangle {
    id: panel

    // Entries for the side list: { number } of every checked pin.
    // Recomputed on model changes; bindings cannot track ListModel reads,
    // so this is updated imperatively via the Connections below.
    property var checkedEntries: []

    // Selected device per port number, as an index into SimEngine's device
    // list. Written through setPortDevice(); read when cards are created.
    property var portDevices: ({})

    // Dropdown options for the device selection.
    readonly property var deviceNames: SimEngine.deviceNames()

    // Rebuilds checkedEntries from the pin models: top pins (upside-down
    // list) are numbered 1-10, bottom pins (right-side-up list) continue at
    // 11-21. Top is pushed first so the list reads in ascending port order.
    function updateCheckedEntries() {
        const entries = [];
        for (let i = 0; i < flippedPins.count; ++i) {
            if (flippedPins.get(i).checked)
                entries.push({
                    number: i + 1
                });
        }
        for (let i = 0; i < uprightPins.count; ++i) {
            if (uprightPins.get(i).checked)
                entries.push({
                    number: i + 11
                });
        }
        checkedEntries = entries;
        syncSimEngine();
    }

    // Changes a port's selected device and republishes the configuration.
    // Deliberately does not rebuild checkedEntries: a model reassignment
    // would recreate the cards and tear down the open dropdown.
    function setPortDevice(port, index) {
        portDevices[port] = index;
        syncSimEngine();
    }

    // Publishes the full port-to-device mapping to the sim engine as
    // parallel arrays of checked port numbers and device indexes.
    function syncSimEngine() {
        const ports = [];
        const devices = [];
        for (const entry of checkedEntries) {
            if (!(entry.number in portDevices))
                portDevices[entry.number] = 0;
            ports.push(entry.number);
            devices.push(portDevices[entry.number]);
        }
        SimEngine.setPorts(ports, devices);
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
                        port: modelData.number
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

        // Floating V5 display screen: a sibling of the pixel-art scene
        // above, so it never inherits the scene's 96x64 layer texture or
        // its integer zoom. Its position constants are in brain-canvas
        // coordinates, resolved against the zoomed scene; see
        // DisplayOverlay.qml.
        DisplayOverlay {
            brainCenter: Qt.point(scene.x + scene.width / 2, scene.y + scene.height / 2)
            brainZoom: view.zoom
        }
    }

    // Sidebar building block: a card with a small icon above a label, so new
    // widgets can add entries without own layout work.
    component SideCard: Rectangle {
        id: card

        property alias icon: cardIcon.source
        property int port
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

            DeviceSelect {
                width: parent.width

                currentIndex: panel.portDevices[card.port] ?? 0
                model: panel.deviceNames

                onActivated: index => panel.setPortDevice(card.port, index)
            }
        }
    }

    // Themed dropdown for picking the device type of a port.
    component DeviceSelect: ComboBox {
        id: select

        bottomPadding: 6
        leftPadding: 10
        rightPadding: 26
        topPadding: 6

        background: Rectangle {
            border.color: Theme.outline
            border.width: 1
            color: select.hovered ? Theme.surface2 : Theme.surface1
            radius: 6

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }
        contentItem: Label {
            color: Theme.text
            elide: Label.ElideRight
            text: select.displayText
            verticalAlignment: Text.AlignVCenter
        }
        delegate: ItemDelegate {
            id: item

            required property int index
            required property string modelData

            background: Rectangle {
                color: item.highlighted ? Theme.surface2 : "transparent"
                radius: 4
            }
            contentItem: Label {
                color: item.highlighted ? Theme.text : Theme.textMuted
                text: item.modelData
                verticalAlignment: Text.AlignVCenter
            }
            highlighted: select.highlightedIndex === index
            leftPadding: 6
            rightPadding: 6
            width: select.width - 16
        }
        indicator: Label {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.textMuted
            text: "\u25BE"
        }
        popup: Popup {
            background: Rectangle {
                border.color: Theme.outline
                border.width: 1
                color: Theme.surface1
                radius: 6
            }
            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: select.popup.visible ? select.delegateModel : null
                currentIndex: select.highlightedIndex
            }
            implicitHeight: contentItem.implicitHeight + 8
            padding: 4
            width: select.width
            y: select.height + 4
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
