pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."
import "../components"
import atlasvex

Rectangle {
    id: panel

    // Content item for mapping mouse positions into canvas coordinates, and
    // the edge canvas node cards repaint while dragged.
    readonly property alias canvas: canvasArea
    readonly property alias edgeLayer: edgesCanvas
    property var edgesData: []

    // Geometry shared between the node cards, the edge canvas and port hit
    // testing, in content pixels.
    readonly property int grid: 20
    // Input port currently under a dragged connection, for highlighting.
    property var hoverTarget: null
    readonly property int nodeBodyTop: 8
    readonly property int nodeHeaderHeight: 32

    // Live node items by id, so edge endpoints track drags.
    property var nodeItems: ({})
    readonly property int nodeWidth: 180
    property var nodesData: []
    property var portValues: ({})
    // Connection being dragged: { fromNode, fromPort, from, pos }.
    property var pending: null
    readonly property int portRadius: 5
    readonly property int portRowHeight: 22
    property bool snapEnabled: true
    property point spawnPosition: Qt.point(0, 0)

    function addNodeAt(kind) {
        GraphEngine.addNode(kind, snap(spawnPosition.x), snap(spawnPosition.y));
    }
    function centerNodes() {
        if (nodesData.length === 0) {
            flick.contentX = 0;
            flick.contentY = 0;
            return;
        }

        let left = Infinity;
        let top = Infinity;
        let right = -Infinity;
        let bottom = -Infinity;
        for (const data of nodesData) {
            const item = nodeItems[data.id];
            const x = item ? item.x : data.x;
            const y = item ? item.y : data.y;
            const width = item ? item.width : data.kind === "display" ? 320 : nodeWidth;
            const height = item ? item.height : data.kind === "display" ? 320 : Math.ceil(((data.kind === "snapshot" || data.kind === "command" ? 42 : nodeHeaderHeight) + nodeBodyTop + Math.max(data.inputs.length, data.outputs.length, data.kind === "slider" ? 3 : 1) * portRowHeight + 8) / grid) * grid;
            left = Math.min(left, x);
            top = Math.min(top, y);
            right = Math.max(right, x + width);
            bottom = Math.max(bottom, y + height);
        }

        flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, (left + right - flick.width) / 2));
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, (top + bottom - flick.height) / 2));
    }
    function drawEdge(ctx, a, b) {
        const dx = Math.max(40, Math.abs(b.x - a.x) / 2);
        ctx.beginPath();
        ctx.moveTo(a.x, a.y);
        ctx.bezierCurveTo(a.x + dx, a.y, b.x - dx, b.y, b.x, b.y);
        ctx.stroke();
    }
    function endConnection(pos) {
        if (!pending)
            return;
        const target = hoverTarget || findInputPort(pos, pending.fromNode, pending.fromPort);
        const fromNode = pending.fromNode;
        const fromPort = pending.fromPort;
        pending = null;
        hoverTarget = null;
        edgesCanvas.requestPaint();
        if (target && target.node !== fromNode)
            GraphEngine.connectPorts(fromNode, fromPort, target.node, target.port);
    }

    // Nearest type-compatible input port within snap distance of pos.
    function findInputPort(pos, fromNodeId, fromPortIndex) {
        const source = nodesData.find(node => node.id === fromNodeId);
        const sourcePort = source && source.outputs[fromPortIndex];
        if (!sourcePort)
            return null;

        let best = null;
        let bestDist = 14;
        for (const node of nodesData) {
            if (node.id === fromNodeId)
                continue;
            for (let i = 0; i < node.inputs.length; ++i) {
                if (node.inputs[i].type !== sourcePort.type)
                    continue;
                const p = inputPortPos(node.id, i);
                if (!p)
                    continue;
                const dist = Math.hypot(p.x - pos.x, p.y - pos.y);
                if (dist <= bestDist) {
                    bestDist = dist;
                    best = {
                        node: node.id,
                        port: i
                    };
                }
            }
        }
        return best;
    }
    function fmt(value) {
        return (Math.round(value * 100) / 100).toString();
    }
    function inputPortPos(nodeId, port) {
        const item = nodeItems[nodeId];
        if (!item)
            return null;
        return Qt.point(item.x, item.y + item.headerHeight + nodeBodyTop + port * portRowHeight + portRowHeight / 2);
    }
    function isConnected(nodeId, inputPort) {
        return edgesData.some(edge => edge.to === nodeId && edge.toPort === inputPort);
    }
    function moveConnection(pos) {
        if (!pending)
            return;
        pending.pos = pos;
        hoverTarget = findInputPort(pos, pending.fromNode, pending.fromPort);
        edgesCanvas.requestPaint();
    }
    function outputPortPos(nodeId, port) {
        const item = nodeItems[nodeId];
        if (!item)
            return null;
        return Qt.point(item.x + nodeWidth, item.y + item.headerHeight + nodeBodyTop + port * portRowHeight + portRowHeight / 2);
    }
    function outputPortType(nodeId, port) {
        const source = nodesData.find(node => node.id === nodeId);
        const output = source && source.outputs[port];
        return output ? output.type : null;
    }
    function portColor(type) {
        switch (type) {
        case "Number":
            return Theme.typeNumber;
        case "Percentage":
            return Theme.typePercentage;
        case "MotorGearset":
            return Theme.typeGearset;
        case "MotorBrakeMode":
            return Theme.typeBrakeMode;
        default:
            return Theme.textMuted;
        }
    }
    function reload() {
        const nodes = JSON.parse(GraphEngine.nodesJson()).nodes;
        nodesData = nodes;
        edgesData = JSON.parse(GraphEngine.edgesJson()).edges;
        updatePortValues(nodes);
        edgesCanvas.requestPaint();
    }
    function updatePortValues(nodes) {
        const updated = ({});
        for (const data of nodes) {
            const previous = portValues[data.id];
            const item = nodeItems[data.id];
            const outputs = item && item.valueControlActive && previous ? previous.outputs : data.outputs.map(port => ({
                value: port.value,
                displayValue: port.displayValue
            }));
            updated[data.id] = {
                inputs: data.inputs.map(port => port.value),
                outputs: outputs
            };
        }
        portValues = updated;
    }
    function refreshPortValues() {
        updatePortValues(JSON.parse(GraphEngine.nodesJson()).nodes);
    }
    function inputPortValue(nodeId, port, fallback) {
        const values = portValues[nodeId];
        return values && values.inputs[port] !== undefined ? values.inputs[port] : fallback;
    }
    function outputPortValue(nodeId, port, fallback) {
        const values = portValues[nodeId];
        return values && values.outputs[port] ? values.outputs[port].value : fallback;
    }
    function outputPortDisplayValue(nodeId, port, fallback) {
        const values = portValues[nodeId];
        const output = values && values.outputs[port];
        return output && output.displayValue !== undefined ? output.displayValue : fallback;
    }
    function snap(value) {
        return snapEnabled ? Math.round(value / grid) * grid : value;
    }

    // Snaps a dropped node to the grid and commits its position.
    function snapNode(item) {
        item.x = snap(item.x);
        item.y = snap(item.y);
        GraphEngine.setNodePosition(item.nodeData.id, item.x, item.y);
        edgesCanvas.requestPaint();
    }
    function startConnection(fromNode, fromPort) {
        const from = outputPortPos(fromNode, fromPort);
        if (!from)
            return;
        pending = {
            fromNode: fromNode,
            fromPort: fromPort,
            from: from,
            pos: from
        };
        hoverTarget = null;
        edgesCanvas.requestPaint();
    }

    color: Theme.bg

    Component.onCompleted: reload()

    Timer {
        interval: 100
        repeat: true
        running: true

        onTriggered: panel.refreshPortValues()
    }
    Connections {
        function onGraphChanged() {
            panel.reload();
        }

        target: GraphEngine
    }
    Item {
        id: contextAnchor

        height: 0
        visible: false
        width: 0
    }
    PopupMenu {
        id: canvasMenu

        anchorItem: contextAnchor

        PopupMenu {
            isSubmenu: true
            title: qsTr("Add")

            PopupMenu {
                isSubmenu: true
                title: qsTr("Values")

                Action {
                    text: qsTr("Number")

                    onTriggered: panel.addNodeAt("number")
                }
                Action {
                    text: qsTr("Percentage")

                    onTriggered: panel.addNodeAt("percentage")
                }
                Action {
                    text: qsTr("Gearset")

                    onTriggered: panel.addNodeAt("gearset")
                }
                Action {
                    text: qsTr("Brake Mode")

                    onTriggered: panel.addNodeAt("brake_mode")
                }
            }
            PopupMenu {
                isSubmenu: true
                title: qsTr("Math")

                Action {
                    text: qsTr("Add")

                    onTriggered: panel.addNodeAt("add")
                }
                Action {
                    text: qsTr("Subtract")

                    onTriggered: panel.addNodeAt("subtract")
                }
                Action {
                    text: qsTr("Multiply")

                    onTriggered: panel.addNodeAt("multiply")
                }
                Action {
                    text: qsTr("Divide")

                    onTriggered: panel.addNodeAt("divide")
                }
                Action {
                    text: qsTr("Clamp")

                    onTriggered: panel.addNodeAt("clamp")
                }
            }
            PopupMenu {
                isSubmenu: true
                title: qsTr("Convert")

                Action {
                    text: qsTr("Number to Percentage")

                    onTriggered: panel.addNodeAt("number_to_percentage")
                }
                Action {
                    text: qsTr("Percentage to Number")

                    onTriggered: panel.addNodeAt("percentage_to_number")
                }
                Action {
                    text: qsTr("Number to Gearset")

                    onTriggered: panel.addNodeAt("number_to_gearset")
                }
                Action {
                    text: qsTr("Gearset to Number")

                    onTriggered: panel.addNodeAt("gearset_to_number")
                }
                Action {
                    text: qsTr("Number to Brake Mode")

                    onTriggered: panel.addNodeAt("number_to_brake_mode")
                }
                Action {
                    text: qsTr("Brake Mode to Number")

                    onTriggered: panel.addNodeAt("brake_mode_to_number")
                }
            }
            PopupMenu {
                isSubmenu: true
                title: qsTr("Misc")

                Action {
                    text: qsTr("Slider")

                    onTriggered: panel.addNodeAt("slider")
                }
                Action {
                    text: qsTr("Display")

                    onTriggered: panel.addNodeAt("display")
                }
            }
        }
    }
    Flickable {
        id: flick

        anchors.fill: parent
        clip: true
        contentHeight: 2000
        contentWidth: 2600
        // Left-drag must never move the view: panning is handled by panArea
        // below on the middle mouse button only.
        interactive: false

        Item {
            id: canvasArea

            height: flick.contentHeight
            width: flick.contentWidth

            Canvas {
                id: gridCanvas

                anchors.fill: parent

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.lineWidth = 1;
                    ctx.strokeStyle = Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.55);
                    ctx.beginPath();
                    for (let x = 0.5; x < width; x += panel.grid) {
                        ctx.moveTo(x, 0);
                        ctx.lineTo(x, height);
                    }
                    for (let y = 0.5; y < height; y += panel.grid) {
                        ctx.moveTo(0, y);
                        ctx.lineTo(width, y);
                    }
                    ctx.stroke();
                }
            }
            Canvas {
                id: edgesCanvas

                anchors.fill: parent

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.lineWidth = 2;
                    ctx.lineCap = "round";
                    for (const edge of panel.edgesData) {
                        const a = panel.outputPortPos(edge.from, edge.fromPort);
                        const b = panel.inputPortPos(edge.to, edge.toPort);
                        const type = panel.outputPortType(edge.from, edge.fromPort);
                        if (a && b && type) {
                            ctx.strokeStyle = panel.portColor(type);
                            panel.drawEdge(ctx, a, b);
                        }
                    }
                    if (panel.pending) {
                        // While a type-compatible input port is in range, the line
                        // snaps to it.
                        const target = panel.hoverTarget && panel.inputPortPos(panel.hoverTarget.node, panel.hoverTarget.port);
                        const type = panel.outputPortType(panel.pending.fromNode, panel.pending.fromPort);
                        ctx.strokeStyle = type ? panel.portColor(type) : Theme.textMuted;
                        if (target) {
                            panel.drawEdge(ctx, panel.pending.from, target);
                        } else {
                            ctx.setLineDash([4, 4]);
                            panel.drawEdge(ctx, panel.pending.from, panel.pending.pos);
                            ctx.setLineDash([]);
                        }
                    }
                }
            }
            MouseArea {
                id: contextArea

                acceptedButtons: Qt.RightButton
                anchors.fill: parent

                onPressed: mouse => {
                    panel.spawnPosition = contextArea.mapToItem(canvasArea, mouse.x, mouse.y);
                    const menuPosition = contextArea.mapToItem(panel, mouse.x, mouse.y);
                    contextAnchor.x = menuPosition.x;
                    contextAnchor.y = menuPosition.y;
                    canvasMenu.open();
                }
            }

            // Middle-drag panning of the canvas. The pointer is tracked in
            // viewport coordinates: panning moves the content (and this
            // MouseArea with it) under the cursor, so raw content
            // coordinates would feed every pan step back into the next one.
            MouseArea {
                id: panArea

                property point lastPos

                acceptedButtons: Qt.MiddleButton
                anchors.fill: parent

                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const pos = Qt.point(mouse.x - flick.contentX, mouse.y - flick.contentY);
                    flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - (pos.x - lastPos.x)));
                    flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY - (pos.y - lastPos.y)));
                    lastPos = pos;
                }
                onPressed: mouse => lastPos = Qt.point(mouse.x - flick.contentX, mouse.y - flick.contentY)
            }
            Repeater {
                model: panel.nodesData

                delegate: GraphNode {
                    required property var modelData

                    editor: panel
                    nodeData: modelData
                    x: modelData.x
                    y: modelData.y
                }
            }
        }
    }
    Label {
        anchors.centerIn: parent
        color: Theme.textMuted
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("No nodes yet.\nCheck pins in the Brain view or right-click to add nodes.")
        visible: panel.nodesData.length === 0
    }
    CheckBox {
        id: snapCheck

        anchors.bottom: parent.bottom
        anchors.margins: 12
        anchors.right: parent.right
        checked: true
        text: qsTr("Snap to grid")

        contentItem: Label {
            color: Theme.textMuted
            font.pixelSize: 12
            leftPadding: snapCheck.indicator.width + snapCheck.spacing
            text: snapCheck.text
            verticalAlignment: Text.AlignVCenter
        }
        indicator: Image {
            height: 16
            smooth: false
            source: snapCheck.checked ? "qrc:/atlasvex/assets/icons/checkbox-true.svg" : "qrc:/atlasvex/assets/icons/checkbox-false.svg"
            sourceSize: Qt.size(32, 32)
            width: 16
            x: snapCheck.leftPadding
            y: parent.height / 2 - height / 2
        }

        onToggled: panel.snapEnabled = checked
    }
    TextButton {
        anchors.bottom: snapCheck.top
        anchors.bottomMargin: 8
        anchors.right: snapCheck.right
        text: qsTr("Center")

        onClicked: panel.centerNodes()
    }
}
