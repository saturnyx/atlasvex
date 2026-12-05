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

    required property var nodeData

    property var editor

    readonly property bool deviceNode: nodeData.kind === "snapshot" || nodeData.kind === "command"
    readonly property bool numberNode: nodeData.kind === "number"
    readonly property bool sliderNode: nodeData.kind === "slider"
    readonly property bool displayNode: nodeData.kind === "display"
    readonly property int headerHeight: deviceNode ? 42 : editor.nodeHeaderHeight
    readonly property int nodeWidth: displayNode ? 320 : editor.nodeWidth

    function portY(index) {
        return node.headerHeight + node.editor.nodeBodyTop
            + index * node.editor.portRowHeight + node.editor.portRowHeight / 2;
    }

    color: Theme.surface1
    height: node.displayNode ? 320 : Math.ceil((node.headerHeight
            + node.editor.nodeBodyTop
            + Math.max(nodeData.inputs.length, nodeData.outputs.length, node.sliderNode ? 3 : 1) * node.editor.portRowHeight
            + 8) / node.editor.grid) * node.editor.grid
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
        drag.threshold: 1

        drag.target: node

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
            selectionColor:Theme.text
            selectedTextColor: Theme.bg
            selectByMouse: true
            text: node.editor.fmt(node.nodeData.value)
            validator: DoubleValidator {
                locale: "C"
            }
            verticalAlignment: TextInput.AlignVCenter

            onEditingFinished: {
                const value = parseFloat(numberInput.text);
                if (!isNaN(value))
                    GraphEngine.setNodeNumber(node.nodeData.id, value);
            }
        }
    }

    ThemeSlider {
        id: sliderControl

        property bool changedWhilePressed: false

        from: node.nodeData.inputs.length > 0 ? node.nodeData.inputs[0].value : 0
        height: node.editor.portRowHeight
        to: node.nodeData.inputs.length > 1 ? node.nodeData.inputs[1].value : 1
        value: node.nodeData.outputs.length > 0 ? node.nodeData.outputs[0].value : 0.5
        visible: node.sliderNode
        width: node.width - 24
        x: 12
        y: node.portY(2) - height / 2

        onMoved: changedWhilePressed = true
        onPressedChanged: {
            if (!pressed && changedWhilePressed) {
                changedWhilePressed = false;
                GraphEngine.setSliderValue(node.nodeData.id, value);
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        color: Theme.text
        elide: Text.ElideRight
        font.pixelSize: 48
        horizontalAlignment: Text.AlignHCenter
        text: node.nodeData.inputs.length > 0
              ? node.editor.fmt(node.nodeData.inputs[0].value)
              : ""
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

        required property int index
        required property var modelData

        readonly property bool connected: node.editor.isConnected(node.nodeData.id, index)
        readonly property bool dropTarget: node.editor.hoverTarget !== null
            && node.editor.hoverTarget.node === node.nodeData.id
            && node.editor.hoverTarget.port === index

        height: node.editor.portRowHeight
        width: node.width
        y: node.portY(index) - height / 2

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            border.color: input.dropTarget || input.connected ? Theme.text : Theme.textMuted
            border.width: input.dropTarget ? 2 : 1
            color: input.dropTarget ? Theme.text : input.connected ? Theme.textMuted : Theme.bg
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
            text: input.connected
                  ? input.modelData.name + " = " + node.editor.fmt(input.modelData.value)
                  : input.modelData.name
        }
        MouseArea {
            acceptedButtons: Qt.RightButton
            anchors.verticalCenter: parent.verticalCenter
            cursorShape: Qt.CrossCursor
            height: 20
            width: 20
            x: -10

            onClicked: GraphEngine.disconnectInput(node.nodeData.id, input.index)
        }
    }

    // Output port: label inside, filled circle centered on the right edge.
    // Dragging from the circle starts a connection.
    component OutputRow: Item {
        id: output

        required property int index
        required property var modelData

        height: node.editor.portRowHeight
        width: node.width
        y: node.portY(index) - height / 2

        Label {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.textMuted
            font.pixelSize: 10
            text: output.modelData.name + " = "
                  + node.editor.fmt(node.sliderNode && output.index === 0
                                    ? sliderControl.value
                                    : output.modelData.value)
            visible: !node.numberNode
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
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

            onPressed: node.editor.startConnection(node.nodeData.id, output.index)
            onPositionChanged: mouse => node.editor.moveConnection(mapToItem(node.editor.canvas, mouse.x, mouse.y))
            onReleased: mouse => node.editor.endConnection(mapToItem(node.editor.canvas, mouse.x, mouse.y))
        }
    }
}
