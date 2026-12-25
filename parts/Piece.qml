import QtQuick
import "../common"

Item {
    id: tile
    required property rect destination
    required property point sourcePoint
    required property bool expanded
    property int order: 0
    property int last: order
    property real progress: 0
    // Pieces with bloom swell into one drop first, then pull apart.
    property bool bloom: false
    property real travel: 0
    property real corner: 26
    readonly property bool pressed: press.pressed
    property bool lit: pressed
    readonly property point pointerPosition: Qt.point(x + press.point.position.x, y + press.point.position.y)
    readonly property rect shape: visible ? Qt.rect(x,y,width,height) : Qt.rect(0,0,0,0)
    default property alias content: body.data
    // The animation reads goal, never expanded: bindings on expanded may update after this handler,
    // and the piece would then move the wrong way.
    property real goal: 0
    function go(): void { goal = expanded ? 1 : 0; motion.restart() }
    onExpandedChanged: go()
    Component.onCompleted: if (expanded) go()
    property SequentialAnimation animation: SequentialAnimation {
        id: motion
        PauseAnimation { duration: tile.goal ? tile.order * 25 : (tile.last - tile.order) * 12 }
        ParallelAnimation {
            Gel { target: tile; property: "progress"; to: tile.goal; velocity: 0; spring: tile.goal ? 4.4 : 7; epsilon: 0.002 }
            SequentialAnimation {
                PauseAnimation { duration: tile.bloom && tile.goal ? 70 : 0 }
                Gel { target: tile; property: "travel"; to: tile.goal; velocity: 0; spring: tile.goal ? (tile.bloom ? 3.4 : 5) : 7; damping: 0.38; epsilon: 0.002 }
            }
        }
    }
    property real contraction: press.pressed ? 0.96 : 1
    Behavior on contraction { Gel { epsilon: 0.002 } }
    width: Math.max(0,destination.width * progress * contraction)
    height: Math.max(0,destination.height * progress * contraction)
    x: sourcePoint.x + (destination.x + destination.width/2 - sourcePoint.x)*travel - width/2
    y: sourcePoint.y + (destination.y + destination.height/2 - sourcePoint.y)*travel - height/2
    enabled: expanded
    containmentMask: QtObject {
        function contains(p: point): bool {
            const r = Math.min(tile.corner,tile.width/2,tile.height/2)
            const dx = p.x - Math.max(r,Math.min(tile.width-r,p.x))
            const dy = p.y - Math.max(r,Math.min(tile.height-r,p.y))
            return dx*dx + dy*dy <= r*r
        }
    }
    data: [
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons },
        TapHandler { id: press },
        Item {
            id: body
            anchors.centerIn: parent
            width: tile.destination.width
            height: tile.destination.height
            opacity: Math.max(0,Math.min(1,(Math.min(tile.progress,tile.travel)-0.72)/0.28))
            scale: (0.92 + opacity*0.08)*tile.contraction
            visible: opacity > 0
        }
    ]
}
