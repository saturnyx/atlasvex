pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import ".."

Rectangle {
    id: panel

    readonly property int designHeight: 64

    // The brain and the pins were drawn together on one 96x64 Aseprite
    // canvas. Everything is composed into a single 96x64 texture (their
    // native resolution) which is then upscaled by one shared integer zoom,
    // so the pixel grids can never drift apart.
    readonly property int designWidth: 96
    readonly property real dpr: Screen.devicePixelRatio
    readonly property int zoom: Math.max(1, Math.min(Math.floor(width / designWidth), Math.floor(height / designHeight)))

    // All pins that currently have checked === true, across both lists.
    function checkedPins() {
        const out = [];
        for (let i = 0; i < uprightPins.count; ++i) {
            const p = uprightPins.get(i);
            if (p.checked)
                out.push({
                    list: "upright",
                    px: p.px,
                    py: p.py
                });
        }
        for (let i = 0; i < flippedPins.count; ++i) {
            const p = flippedPins.get(i);
            if (p.checked)
                out.push({
                    list: "flipped",
                    px: p.px,
                    py: p.py
                });
        }
        return out;
    }

    color: Theme.bg

    Item {
        id: scene

        height: panel.designHeight * panel.zoom
        layer.enabled: true
        layer.mipmap: false
        layer.smooth: false
        layer.textureSize: Qt.size(panel.designWidth, panel.designHeight)
        width: panel.designWidth * panel.zoom

        // Snap the upscaled quad to whole device pixels, centered.
        x: Math.round((panel.width - width) / 2 * panel.dpr) / panel.dpr
        y: Math.round((panel.height - height) / 2 * panel.dpr) / panel.dpr

        Image {
            anchors.fill: parent
            mipmap: false
            smooth: false
            source: "qrc:/atlasvex/assets/illustrations/brain.png"
            sourceSize: Qt.size(panel.designWidth, panel.designHeight)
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

    // Shared delegate: 5px pin centered on (px, py) in design pixels;
    // the left/top edges land on whole texels of the 96x64 layer texture.
    // checked state lives in the model roles, not in the delegate.
    component PinSlot: Pin {
        required property var model
        required property real px
        required property real py

        checked: model.checked
        height: width
        width: 5 * panel.zoom
        x: (px - 2) * panel.zoom
        y: (py - 2) * panel.zoom

        onToggled: model.checked = !model.checked
    }
}
