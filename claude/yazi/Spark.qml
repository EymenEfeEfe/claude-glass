import QtQuick
import QtQuick.Shapes

// Claude's spark: twelve rounded rays. Turns and breathes while live.
Item {
    id: root
    property bool live: false
    property color ink: "#d97757"
    implicitWidth: 18
    implicitHeight: 18
    Shape {
        id: rays
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.ink
            strokeWidth: root.width * 0.1
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            PathSvg {
                path: {
                    const c = root.width / 2;
                    let p = "";
                    for (let i = 0; i < 12; ++i) {
                        const a = i * Math.PI / 6, r = c * (i % 2 ? 0.78 : 0.95), s = c * 0.16;
                        p += "M" + (c + Math.cos(a) * s) + " " + (c + Math.sin(a) * s) + "L" + (c + Math.cos(a) * r) + " " + (c + Math.sin(a) * r);
                    }
                    return p;
                }
            }
        }
        RotationAnimation on rotation { running: root.live && root.visible; from: 0; to: 360; duration: 6000; loops: Animation.Infinite }
        SequentialAnimation on scale {
            running: root.live && root.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) rays.scale = 1
            NumberAnimation { to: 0.72; duration: 620; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 620; easing.type: Easing.InOutSine }
        }
    }
}
