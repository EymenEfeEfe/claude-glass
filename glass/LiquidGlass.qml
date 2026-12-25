import QtQuick

// Draws glass for up to six shapes in this item's coordinates. Shapes closer than `fuse` flow
// together like liquid. Leave about 40px around shapes for the shadow. Content goes on top as a
// sibling, never inside another LiquidGlass (glass cannot refract glass).
ShaderEffect {
    id: root
    required property Item backdrop // Backdrop, or StillBackdrop
    // Each shape: Qt.rect. Unused slots stay empty.
    property rect shape0: Qt.rect(0, 0, width, height)
    property rect shape1
    property rect shape2
    property rect shape3
    property rect shape4
    property rect shape5
    property vector4d radA: Qt.vector4d(22, 22, 22, 22)
    property vector4d radB: Qt.vector4d(22, 22, 0, 0)
    property real lens: 1
    property real frost: 0.7
    property real dim: 0.58
    // Above a dim of 0.44 bright and middle tones cross over and blurred pictures get dark rings.
    // For pictures keep dim at 0.44 and darken with this.
    property real veil: 0
    property real bend: 58
    property real bevel: 24
    property real fuse: 0
    property real glow: 0
    property color tintColor: "transparent"
    property point pointer: Qt.point(-1000, -1000)
    // Position in the snapshot. Bind it when the item moves inside the window.
    property point origin: Qt.point(x, y)

    readonly property vector4d r0: Qt.vector4d(shape0.x, shape0.y, shape0.width, shape0.height)
    readonly property vector4d r1: Qt.vector4d(shape1.x, shape1.y, shape1.width, shape1.height)
    readonly property vector4d r2: Qt.vector4d(shape2.x, shape2.y, shape2.width, shape2.height)
    readonly property vector4d r3: Qt.vector4d(shape3.x, shape3.y, shape3.width, shape3.height)
    readonly property vector4d r4: Qt.vector4d(shape4.x, shape4.y, shape4.width, shape4.height)
    readonly property vector4d r5: Qt.vector4d(shape5.x, shape5.y, shape5.width, shape5.height)
    readonly property vector4d tint: Qt.vector4d(tintColor.r, tintColor.g, tintColor.b, tintColor.a)
    readonly property real ready: backdrop.ready ? 1 : 0
    readonly property size size: Qt.size(width, height)
    readonly property size screen: backdrop.frame
    readonly property var sharp: backdrop.sharp
    readonly property var soft: backdrop.soft

    visible: lens > 0.001
    blending: true
    fragmentShader: Qt.resolvedUrl("glass.frag.qsb")
}
