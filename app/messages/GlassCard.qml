import QtQuick
import "../../common"
import "../../glass"
import ".."

// One message as a piece of glass on the painting. `spot` is its place in the window, which the
// list keeps up to date while it scrolls.
Item {
    id: root
    required property Item backdrop
    property point spot
    property real corner: 26
    property color tint: "transparent"
    property bool clear: false
    property real born: 1
    default property alias content: inside.data
    LiquidGlass {
        x: -36
        y: -36
        width: root.width + 72
        height: root.height + 72
        origin: Qt.point(root.spot.x + x, root.spot.y + y)
        backdrop: root.backdrop
        frost: root.clear ? 0.7 : Look.panelFrost
        dim: Look.panelDim
        veil: root.clear ? 0.22 : Look.panelVeil
        tintColor: root.tint
        bevel: Math.min(18, root.height * 0.36)
        bend: 44
        lens: Math.max(0, Math.min(1, root.born))
        radA: Qt.vector4d(root.corner, 0, 0, 0)
        shape0: Qt.rect(36 + root.width * 0.04 * (1 - root.born), 36, root.width * (0.92 + 0.08 * root.born), root.height)
    }
    Item {
        id: inside
        anchors.fill: parent
        clip: true
        opacity: Math.max(0, Math.min(1, (root.born - 0.45) / 0.5))
    }
}
