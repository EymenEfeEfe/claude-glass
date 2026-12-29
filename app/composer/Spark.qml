import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import ".."

// The app's own spark: an uneven burst of twelve rays in Claude's colour, drawn here. It is not
// Anthropic's logo. Turns and breathes while live.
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
            source: App.hasLogo ? App.fileUrl(App.logoPath) : ""
            fillMode: Image.PreserveAspectFit
            layer.enabled: true
            visible: false
        }
        Rectangle {
            anchors.fill: parent
            color: root.ink
            visible: logo.status === Image.Ready
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: logo }
        }
        Shape {
            visible: logo.status !== Image.Ready
            // Drawn 100 wide and scaled down to the size of the item.
            anchors.centerIn: parent
            width: 100
            height: 100
            scale: root.width / 100
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillColor: root.ink
                fillRule: ShapePath.WindingFill
                PathSvg { path: "M45.2 48.6 L40.8 10.3 Q40.3 5.9 44.5 5.3 Q48.7 4.8 49.3 9.3 L54.3 47.5 Z M46.9 46.0 L65.8 10.2 Q68.0 6.2 72.8 8.9 Q77.6 11.6 75.4 15.5 L55.0 50.5 Z M49.4 45.0 L77.1 30.0 Q81.0 27.8 82.9 31.0 Q84.8 34.2 80.9 36.5 L54.0 53.0 Z M51.8 45.3 L92.3 44.3 Q96.8 44.1 97.0 48.4 Q97.1 52.6 92.6 52.8 L52.2 54.5 Z M53.8 46.7 L85.9 61.8 Q90.0 63.7 88.1 67.7 Q86.2 71.8 82.1 69.9 L49.9 55.0 Z M54.9 49.1 L75.0 80.8 Q77.5 84.5 74.6 86.5 Q71.7 88.4 69.2 84.7 L47.3 54.2 Z M54.6 51.9 L55.0 91.4 Q55.1 95.9 50.8 96.0 Q46.6 96.1 46.5 91.6 L45.4 52.1 Z M52.8 54.1 L34.6 82.2 Q32.2 86.0 28.8 83.9 Q25.4 81.8 27.8 78.0 L45.0 49.3 Z M50.5 55.0 L15.6 73.6 Q11.7 75.8 9.8 72.3 Q7.8 68.8 11.8 66.6 L46.0 46.9 Z M47.8 54.5 L9.4 51.4 Q4.9 51.1 5.1 47.6 Q5.2 44.1 9.7 44.4 L48.2 45.3 Z M45.7 52.5 L16.1 31.2 Q12.4 28.6 15.2 24.7 Q18.0 20.9 21.6 23.5 L51.1 45.1 Z M45.0 50.2 L26.4 13.1 Q24.5 9.0 29.0 6.9 Q33.5 4.7 35.4 8.7 L53.3 46.2 Z M34 50 A16 16 0 1 1 66 50 A16 16 0 1 1 34 50 Z" }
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
