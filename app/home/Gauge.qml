import QtQuick
import QtQuick.Shapes
import "../../common"
import ".."
import "../../parts"

// Ring gauge for a share of the plan, 0..1; below 0 it is unknown.
Item {
    id: root
    property real value: -1
    property string caption
    property string hint
    property bool shown: false
    property real drawn: shown && value >= 0 ? value : 0
    Behavior on drawn { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    readonly property color ink: value > 0.9 ? Look.red : value > 0.75 ? Look.orange : Look.green
    implicitWidth: 104
    implicitHeight: 136
    Shape {
        id: ring
        anchors.horizontalCenter: parent.horizontalCenter
        width: 84; height: 84
        preferredRendererType: Shape.CurveRenderer
        component Arc: ShapePath {
            id: arc
            property real sweep: 360
            fillColor: "transparent"
            strokeWidth: 9
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: 42; centerY: 42; radiusX: 36; radiusY: 36; startAngle: -90; sweepAngle: arc.sweep }
        }
        Arc { strokeColor: "#26ffffff" }
        Arc { strokeColor: root.drawn > 0.004 ? root.ink : "transparent"; sweep: 360 * Math.min(1, root.drawn) }
    }
    Label {
        anchors.centerIn: ring
        text: root.value < 0 ? "–" : I18n.t("%1%").arg(Math.round(root.drawn * 100))
        font.family: Theme.display
        font.pixelSize: 21
        font.weight: Font.Bold
        font.features: ({ "tnum": 1 })
    }
    Label { width: parent.width + 10; horizontalAlignment: Text.AlignHCenter; anchors.horizontalCenter: parent.horizontalCenter; y: 92; text: root.caption; font.pixelSize: 13; font.weight: Font.DemiBold }
    Label { width: parent.width + 10; horizontalAlignment: Text.AlignHCenter; anchors.horizontalCenter: parent.horizontalCenter; y: 111; text: root.hint; font.pixelSize: 11; color: Look.dim }
}
