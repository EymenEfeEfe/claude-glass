import QtQuick
import QtQuick.Effects
import "../../common"
import ".."
import "../../parts"

// Rows of a menu: {value, name, description, icon, tint, checked}. The highlight glides between them.
Item {
    id: root
    property var rows: []
    property alias index: list.currentIndex
    readonly property real wanted: Math.min(7, rows.length) * 50 + 12
    signal chosen(var row)
    function step(by: int): void { list.currentIndex = Math.max(0, Math.min(rows.length - 1, list.currentIndex + by)) }
    function accept(): void { if (rows[index]) chosen(rows[index]) }

    ListView {
        id: list
        anchors.fill: parent
        anchors.margins: 6
        clip: true
        model: root.rows
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: true
        highlightMoveDuration: 160
        highlightResizeDuration: 0
        highlight: Rectangle { radius: 14; color: "#2effffff" }
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            width: list.width
            height: 50
            Rectangle {
                id: badge
                x: 9
                anchors.verticalCenter: parent.verticalCenter
                width: 32; height: 32; radius: 10
                color: row.modelData.tint ?? "#26ffffff"
                Icon { anchors.centerIn: parent; text: row.modelData.icon ?? "chevron_right"; size: 18 }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                x: 52
                width: parent.width - 52 - 36
                spacing: 1
                Label { width: parent.width; text: row.modelData.name; font.pixelSize: 14; font.weight: Font.Medium }
                Label { width: parent.width; visible: !!text; text: row.modelData.description ?? ""; font.pixelSize: 11; color: Look.dim }
            }
            Icon {
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                visible: !!row.modelData.checked
                text: "check"
                size: 18
                color: Theme.accent
            }
            HoverHandler { onHoveredChanged: if (hovered) list.currentIndex = row.index }
            TapHandler { onTapped: root.chosen(row.modelData) }
        }
    }
}
