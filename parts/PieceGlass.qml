import QtQuick
import "../glass"
LiquidGlass {
    id: glass
    required property var pieces
    function member(i) { return pieces[i] }
    function rectAt(i) { return member(i)?.shape ?? Qt.rect(0,0,0,0) }
    shape0: rectAt(0)
    shape1: rectAt(1)
    shape2: rectAt(2)
    shape3: rectAt(3)
    shape4: rectAt(4)
    shape5: rectAt(5)
    radA: Qt.vector4d(member(0)?.corner ?? 0,member(1)?.corner ?? 0,member(2)?.corner ?? 0,member(3)?.corner ?? 0)
    radB: Qt.vector4d(member(4)?.corner ?? 0,member(5)?.corner ?? 0,0,0)
    // While pieces travel they are bound by thick liquid necks, which thin out and snap at rest.
    readonly property real settled: Math.max(0, Math.min(1, ...pieces.map(p => p?.travel ?? 1)))
    fuse: 18 + 84 * Math.pow(1 - settled, 0.8)
    lens: Math.min(1,Math.max(0,...pieces.map(p => p?.progress ?? 0)))
    readonly property var pressedPiece: pieces.find(p => p?.lit)
    pointer: pressedPiece?.pointerPosition ?? Qt.point(-1000,-1000)
    glow: pressedPiece ? 1 : 0
    Behavior on glow { NumberAnimation { duration: 100 } }
}
