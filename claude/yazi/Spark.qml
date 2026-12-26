import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// Claude's spark. The real one is read from the installed Claude desktop app, so the logo is not
// copied into this project; without it twelve plain rays are drawn. Turns and breathes while live.
Item {
    id: root
    property bool live: false
    property color ink: "#d97757"
    implicitWidth: 18
    implicitHeight: 18
    Item {
        id: glyph
        anchors.fill: parent
        Image {
            id: logo
            anchors.fill: parent
            source: "file:///usr/lib/claude-desktop/resources/TrayIconLinux-Dark.png"
            mipmap: true
            // The file is white; paint it in the ink colour.
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect { colorization: 1; colorizationColor: root.ink }
        }
        Shape {
            anchors.fill: parent
            visible: logo.status === Image.Error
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
        }
        RotationAnimation on rotation { running: root.live && root.visible; from: 0; to: 360; duration: 6000; loops: Animation.Infinite }
        SequentialAnimation on scale {
            running: root.live && root.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) glyph.scale = 1
            NumberAnimation { to: 0.72; duration: 620; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 620; easing.type: Easing.InOutSine }
        }
    }
}
