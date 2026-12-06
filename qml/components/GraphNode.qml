pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import ".."
import atlasvex

// A node card in the node editor: title header, input ports on the left
// edge, output ports on the right edge, and evaluated port values. The
// parent editor provides the shared geometry via the editor property and
// owns all graph operations.
Rectangle {
    id: node

    readonly property bool deviceNode: nodeData.kind === "snapshot" || nodeData.kind === "command"
    readonly property bool displayNode: nodeData.kind === "display"
    property var editor
    readonly property int headerHeight: deviceNode ? 42 : editor.nodeHeaderHeight
    required property var nodeData
    readonly property int nodeWidth: displayNode ? 320 : editor.nodeWidth
    readonly property bool numberNode: nodeData.kind === "number"
    readonly property bool percentageNode: nodeData.kind === "percentage"
    readonly property bool gearsetNode: nodeData.kind === "gearset"
    readonly property bool brakeModeNode: nodeData.kind === "brake_mode"
    readonly property bool valueControlActive: (node.sliderNode && sliderControl.pressed) || (node.percentageNode && percentageControl.pressed)
    readonly property bool sliderNode: nodeData.kind === "slider"

    function portY(index) {
        return node.headerHeight + node.editor.nodeBodyTop + index * node.editor.portRowHeight + node.editor.portRowHeight / 2;
    }

    color: Theme.surface1
    height: node.displayNode ? 320 : Math.ceil((node.headerHeight + node.editor.nodeBodyTop + Math.max(nodeData.inputs.length, nodeData.outputs.length, node.sliderNode ? 3 : 1) * node.editor.portRowHeight + 8) / node.editor.grid) * node.editor.grid
    width: node.nodeWidth

    Component.onCompleted: node.editor.nodeItems[nodeData.id] = node
    Component.onDestruction: delete node.editor.nodeItems[nodeData.id]

    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        border.color: Theme.outline
        border.width: 1
        color: "transparent"
    }
    MouseArea {
        id: dragArea

        anchors.fill: parent
        cursorShape: Qt.SizeAllCursor
        drag.target: node
        drag.threshold: 1

        onPositionChanged: node.editor.edgeLayer.requestPaint()
        onReleased: node.editor.snapNode(node)
    }
    Label {
        id: title

        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.top: parent.top
        anchors.topMargin: node.deviceNode ? 5 : 8
        color: Theme.text
        elide: Text.ElideRight
        font.bold: true
        font.pixelSize: 12
        text: node.nodeData.title
        width: parent.width - 20
    }
    Label {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.top: title.bottom
        anchors.topMargin: 1
        color: Theme.textMuted
        font.pixelSize: 9
        text: node.nodeData.subtitle
        visible: node.deviceNode && node.nodeData.subtitle !== ""
    }
    IconImage {
        id: deleteButton

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.top: parent.top
        anchors.topMargin: 8
        color: deleteHover.containsMouse ? Theme.text : Theme.textMuted
        fillMode: IconImage.PreserveAspectFit
        height: 12
        source: "qrc:/atlasvex/assets/icons/cross.svg"
        visible: !node.deviceNode
        width: 12

        MouseArea {
            id: deleteHover

            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true

            onClicked: GraphEngine.removeNode(node.nodeData.id)
        }
    }

    // A number node's first row is an editable constant instead of an
    // output label; the value commits on Enter or focus loss.
    Rectangle {
        id: numberBox

        border.color: Theme.outline
        border.width: 1
        color: Theme.bg
        height: 28
        visible: node.numberNode
        width: parent.width - 42
        x: 10
        y: node.portY(0) - height / 2

        TextInput {
            id: numberInput

            anchors.fill: parent
            anchors.margins: 8
            color: Theme.text
            font.pixelSize: 12
            selectByMouse: true
            selectedTextColor: Theme.bg
            selectionColor: Theme.text
            text: node.editor.fmt(node.nodeData.value)
            verticalAlignment: TextInput.AlignVCenter

            validator: DoubleValidator {
                locale: "C"
            }

            onEditingFinished: {
                const value = parseFloat(numberInput.text);
                if (!isNaN(value))
                    GraphEngine.setNodeNumber(node.nodeData.id, value);
            }
        }
    }
    Dropdown {
        id: gearsetPicker

        currentIndex: node.nodeData.outputs.length > 0 ? node.nodeData.outputs[0].value : 1
        model: ["36:1", "18:1", "6:1"]
        visible: node.gearsetNode
        width: node.width - 42
        x: 10
        y: node.portY(0) - height / 2

        onActivated: index => GraphEngine.setGearsetValue(node.nodeData.id, index)
    }
    Dropdown {
        id: brakeModePicker

        currentIndex: node.nodeData.outputs.length > 0 ? node.nodeData.outputs[0].value : 0
        model: ["Coast", "Brake", "Hold"]
        visible: node.brakeModeNode
        width: node.width - 42
        x: 10
        y: node.portY(0) - height / 2

        onActivated: index => GraphEngine.setBrakeModeValue(node.nodeData.id, index)
    }
    ThemeSlider {
        id: percentageControl

        property bool changedWhilePressed: false

        from: -100
        height: node.editor.portRowHeight
        to: 100
        value: node.nodeData.outputs.length > 0 ? node.nodeData.outputs[0].value : 0
        visible: node.percentageNode
        width: node.width - 78
        x: 12
        y: node.portY(0) - height / 2

        onMoved: changedWhilePressed = true
        onPressedChanged: {
            if (!pressed && changedWhilePressed) {
                changedWhilePressed = false;
                GraphEngine.setPercentageValue(node.nodeData.id, value);
            }
        }
    }
    Label {
        anchors.left: percentageControl.right
        anchors.leftMargin: 8
        anchors.verticalCenter: percentageControl.verticalCenter
        color: Theme.textMuted
        font.pixelSize: 10
        text: node.editor.fmt(percentageControl.value) + "%"
        visible: node.percentageNode
    }
    ThemeSlider {
        id: sliderControl

        property bool changedWhilePressed: false
        property real draftValue: node.editor.outputPortValue(node.nodeData.id, 0, 0.5)

        from: node.nodeData.inputs.length > 0 ? node.editor.inputPortValue(node.nodeData.id, 0, node.nodeData.inputs[0].value) : 0
        height: node.editor.portRowHeight
        to: node.nodeData.inputs.length > 1 ? node.editor.inputPortValue(node.nodeData.id, 1, node.nodeData.inputs[1].value) : 1
        value: changedWhilePressed ? draftValue : node.nodeData.outputs.length > 0 ? node.editor.outputPortValue(node.nodeData.id, 0, node.nodeData.outputs[0].value) : 0.5
        visible: node.sliderNode
        width: node.width - 24
        x: 12
        y: node.portY(2) - height / 2

        onMoved: {
            draftValue = value;
            changedWhilePressed = true;
        }
        onPressedChanged: {
            if (!pressed && changedWhilePressed) {
                const nextValue = draftValue;
                changedWhilePressed = false;
                GraphEngine.setSliderValue(node.nodeData.id, nextValue);
            }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        color: Theme.text
        elide: Text.ElideRight
        font.pixelSize: 64
        horizontalAlignment: Text.AlignHCenter
        text: node.nodeData.inputs.length > 0 ? node.editor.fmt(node.editor.inputPortValue(node.nodeData.id, 0, node.nodeData.inputs[0].value)) : ""
        visible: node.displayNode
        width: node.width - 32
        y: node.headerHeight + (node.height - node.headerHeight - height) / 2
    }
    Repeater {
        model: node.nodeData.inputs

        delegate: InputRow {
        }
    }
    Repeater {
        model: node.nodeData.outputs

        delegate: OutputRow {
        }
    }

    // Input port: circle centered on the node's left edge, label inside.
    // Right-click clears the port's connection; the circle lights up while
    // a dragged connection hovers it.
    component InputRow: Item {
        id: input

        readonly property bool connected: node.editor.isConnected(node.nodeData.id, index)
        readonly property bool dropTarget: node.editor.hoverTarget !== null && node.editor.hoverTarget.node === node.nodeData.id && node.editor.hoverTarget.port === index
        required property int index
        required property var modelData

        height: node.editor.portRowHeight
        width: node.width
        y: node.portY(index) - height / 2

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            border.color: input.dropTarget ? Theme.text : node.editor.portColor(input.modelData.type)
            border.width: input.dropTarget ? 2 : 1
            color: input.dropTarget ? Theme.text : input.connected ? node.editor.portColor(input.modelData.type) : Theme.bg
            height: 10
            width: 10
            x: -5
        }
        Label {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.textMuted
            font.pixelSize: 10
            text: input.connected ? input.modelData.name + " = " + node.editor.fmt(node.editor.inputPortValue(node.nodeData.id, input.index, input.modelData.value)) : input.modelData.name
        }
        Item {
            height: parent.height
            width: node.width - 10
            x: -10

            HoverHandler {
                id: inputTooltipHover
            }
        }
        MouseArea {
            acceptedButtons: Qt.RightButton
            anchors.verticalCenter: parent.verticalCenter
            cursorShape: Qt.CrossCursor
            height: 20
            width: 20
            x: -10

            ToolTip.delay: 600
            ToolTip.text: input.modelData.description + "\nType: " + input.modelData.type
            ToolTip.timeout: 5000
            ToolTip.visible: inputTooltipHover.hovered

            onClicked: GraphEngine.disconnectInput(node.nodeData.id, input.index)
        }
    }

    // Output port: label inside, filled circle centered on the right edge.
    // Dragging from the circle starts a connection.
    component OutputRow: Item {
        id: output

        required property int index
        required property var modelData

        function displayedValue() {
            const liveDisplay = node.editor.outputPortDisplayValue(node.nodeData.id, index, modelData.displayValue);
            if (liveDisplay !== undefined)
                return liveDisplay;
            if (node.sliderNode && index === 0)
                return node.editor.fmt(sliderControl.value);
            const fallback = modelData.value;
            return node.editor.fmt(node.editor.outputPortValue(node.nodeData.id, index, fallback));
        }

        height: node.editor.portRowHeight
        width: node.width
        y: node.portY(index) - height / 2

        Label {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.textMuted
            font.pixelSize: 10
            text: output.modelData.name + " = " + output.displayedValue()
            visible: !node.numberNode && !node.percentageNode && !node.gearsetNode && !node.brakeModeNode
        }
        Item {
            height: parent.height
            width: node.width * 2 / 3 + 10
            x: node.width / 3

            HoverHandler {
                id: outputTooltipHover
            }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            color: node.editor.portColor(output.modelData.type)
            height: 10
            width: 10
            x: node.width - 5
        }
        MouseArea {
            anchors.verticalCenter: parent.verticalCenter
            cursorShape: Qt.CrossCursor
            height: 20
            width: 20
            x: node.width - 10

            ToolTip.delay: 600
            ToolTip.text: output.modelData.description + "\nType: " + output.modelData.type
            ToolTip.timeout: 5000
            ToolTip.visible: outputTooltipHover.hovered

            onPositionChanged: mouse => node.editor.moveConnection(mapToItem(node.editor.canvas, mouse.x, mouse.y))
            onPressed: node.editor.startConnection(node.nodeData.id, output.index)
            onReleased: mouse => node.editor.endConnection(mapToItem(node.editor.canvas, mouse.x, mouse.y))
        }
    }
}
