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
    property bool suppressPortSync: false

    // Dropdown options for the device selection.
    readonly property var deviceNames: SimEngine.deviceNames()

    // Selected device per port number, as an index into SimEngine's device
    // list. Written through setPortDevice(); read when cards are created.
    property var portDevices: ({})

    // Changes a port's selected device and republishes the configuration.
    // Deliberately does not rebuild checkedEntries: a model reassignment
    // would recreate the cards and tear down the open dropdown.
    function setPortDevice(port, index) {
        portDevices[port] = index;
        syncSimEngine();
    }
    function restorePorts(ports) {
        suppressPortSync = true;
        for (let i = 0; i < flippedPins.count; ++i)
            flippedPins.setProperty(i, "checked", false);
        for (let i = 0; i < uprightPins.count; ++i)
            uprightPins.setProperty(i, "checked", false);
        portDevices = ({});

        for (const entry of ports) {
            const number = Number(entry.number);
            const device = Number(entry.device);
            if (!Number.isInteger(number) || !Number.isInteger(device) || device < 0 || device >= deviceNames.length)
                continue;
            let model;
            let index;
            if (number >= 1 && number <= flippedPins.count) {
                model = flippedPins;
                index = number - 1;
            } else if (number >= 11 && number <= 10 + uprightPins.count) {
                model = uprightPins;
                index = number - 11;
            } else {
                continue;
            }
            model.setProperty(index, "checked", true);
            portDevices[number] = device;
        }

        suppressPortSync = false;
        updateCheckedEntries();
    }

    // Publishes the full port-to-device mapping to the sim and graph engines
    // as parallel arrays of checked port numbers and device indexes.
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
        GraphEngine.setDevices(ports, devices);
    }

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
        if (!suppressPortSync)
            syncSimEngine();
    }

    color: Theme.bg

    Component.onCompleted: restorePorts(JSON.parse(SimEngine.portConfigurationJson()).ports)

    Connections {
        function onDataChanged() {
            panel.updateCheckedEntries();
        }

        target: uprightPins
    }
    Connections {
        function onDataChanged() {
            panel.updateCheckedEntries();
        }

        target: flippedPins
    }

    // 30%: list of selected pins.
    Rectangle {
        id: sidebar

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.top: parent.top
        color: "transparent"
        width: parent.width * 0.3

        Flickable {
            id: sidebarScroll

            anchors.fill: parent
            anchors.margins: 12
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            contentHeight: selectedList.height
            flickDeceleration: 1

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

    // Separator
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

        readonly property int designHeight: 128
        readonly property int designWidth: 192
        readonly property real dpr: Screen.devicePixelRatio
        readonly property int padding: 12
        readonly property int zoom: 3

        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.top: parent.top
        clip: true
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
            x: view.padding + Math.round((view.width - 2 * view.padding - width) / 2 * view.dpr) / view.dpr
            y: view.padding + Math.round((view.height - 2 * view.padding - height) / 2 * view.dpr) / view.dpr

            Image {
                anchors.fill: parent
                mipmap: false
                smooth: false
                source: "qrc:/atlasvex/assets/illustrations/brain.png"
                sourceSize: Qt.size(view.designWidth, view.designHeight)
            }
            Repeater {
                delegate: PinSlot {
                }
                model: ListModel {
                    id: uprightPins

                    ListElement {
                        checked: false
                        px: 26
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 38
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 50
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 62
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 74
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 89
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 101
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 113
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 125
                        py: 113
                    }
                    ListElement {
                        checked: false
                        px: 137
                        py: 113
                    }
                }
            }
            Repeater {
                delegate: PinSlot {
                    flipped: true
                }
                model: ListModel {
                    id: flippedPins

                    ListElement {
                        checked: false
                        px: 26
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 38
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 50
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 62
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 74
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 89
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 101
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 113
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 125
                        py: 9
                    }
                    ListElement {
                        checked: false
                        px: 137
                        py: 9
                    }
                }
            }
        }
        DisplayOverlay {
            brainCenter: Qt.point(scene.x + scene.width / 2, scene.y + scene.height / 2)
            brainZoom: view.zoom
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
        width: 10 * view.zoom
        x: (px - 2) * view.zoom
        y: (py - 2) * view.zoom

        onToggled: model.checked = !model.checked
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
                sourceSize: Qt.size(10, 10)
                width: 20
            }
            Label {
                id: cardLabel

                color: Theme.text
                elide: Label.ElideRight
                font.pixelSize: 14
                width: parent.width
            }
            Dropdown {
                currentIndex: panel.portDevices[card.port] ?? 0
                model: panel.deviceNames
                width: parent.width

                onActivated: index => panel.setPortDevice(card.port, index)
            }
        }
    }
}
