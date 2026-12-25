import QtQuick
import "../../common"
import ".."
import "../../parts"

// Small control on a glass piece: icon, text or both.
Rectangle {
    id: root
    property string symbol
    property string caption
    property color ink: "white"
    property bool chevron: false
    property bool active: false
    property real size: 34
    signal clicked()
    implicitWidth: Math.max(size, row.width + (caption ? 24 : 0))
    implicitHeight: size
    radius: height / 2
    color: active ? "#3dffffff" : hover.hovered ? Look.fillHover : Look.fill
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: tap.pressed ? 0.94 : 1
    Behavior on scale { Gel { epsilon: 0.002 } }
    HoverHandler { id: hover }
    TapHandler { id: tap; onTapped: root.clicked() }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon { visible: !!root.symbol; anchors.verticalCenter: parent.verticalCenter; text: root.symbol; size: root.size * 0.55; color: root.ink }
        Label { visible: !!root.caption; anchors.verticalCenter: parent.verticalCenter; text: root.caption; font.pixelSize: 13; font.weight: Font.Medium }
        Icon { visible: root.chevron; anchors.verticalCenter: parent.verticalCenter; text: "expand_more"; size: 15; color: Look.dim; rotation: root.active ? 180 : 0; Behavior on rotation { Gel {} } }
    }
}
