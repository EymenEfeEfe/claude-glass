import QtQuick
import "../../common"
import "../../glass"
import ".."
import "../../parts"

// Floating toolbar: the title on the left, a fused group of round buttons on the right.
Item {
    id: root
    required property Item backdrop
    property rect area
    property bool compact
    required property var chat
    property bool home: true
    property bool sidebarOpen: true
    property bool inspectorOpen: false
    property bool inspectorReady: true
    signal sidebarAsked()
    signal folderAsked()
    signal paletteAsked()
    signal galleryAsked()
    signal inspectorAsked()
    signal newAsked()
    signal moveAsked()
    signal zoomAsked()
    readonly property real lowerEdge: area.y + 44

    readonly property var tools: [
        { icon: "view_sidebar", tip: I18n.t("Sidebar"), show: !sidebarOpen, run: () => sidebarAsked() },
        { icon: "search", tip: I18n.t("Search  Ctrl+K"), show: true, run: () => paletteAsked() },
        { icon: "palette", tip: I18n.t("Paintings  Ctrl+G"), show: true, run: () => galleryAsked() },
        { icon: "difference", tip: I18n.t("Changes  Ctrl+I"), show: inspectorReady && (chat?.touched.count ?? 0) > 0, badge: chat?.touched.count ?? 0, run: () => inspectorAsked() },
        { icon: "edit_square", tip: I18n.t("New chat  Ctrl+N"), show: !home, run: () => newAsked() }]
    readonly property int shown: tools.filter(t => t.show).length

    // Empty toolbar space moves the window.
    Item {
        x: root.area.x
        y: root.area.y
        width: root.area.width
        height: 44
        DragHandler { target: null; onActiveChanged: if (active) root.moveAsked() }
        TapHandler { onDoubleTapped: root.zoomAsked() }
    }

    property real groupWidth: shown * 40 + 4
    Behavior on groupWidth { Gel {} }
    readonly property real groupX: area.x + area.width - groupWidth
    property real titleShow: home ? 0 : 1
    Behavior on titleShow { Gel { epsilon: 0.002 } }
    readonly property real titleWidth: Math.min(Math.max(title.implicitWidth, path.implicitWidth) + 66, area.width - groupWidth - 24)
    LiquidGlass {
        id: glass
        x: root.area.x - 40
        y: root.area.y - 40
        width: root.area.width + 80
        height: 124
        origin: Qt.point(x, y)
        backdrop: root.backdrop
        frost: Look.panelFrost
        dim: Look.panelDim
        veil: 0.3
        bevel: 14
        shape0: Qt.rect(root.groupX - x, 40, root.groupWidth, 44)
        shape1: root.titleShow > 0.01 ? Qt.rect(40, 40 + 22 * (1 - Math.min(1, root.titleShow)), root.titleWidth * root.titleShow, 44 * Math.min(1, root.titleShow)) : Qt.rect(0, 0, 0, 0)
        radA: Qt.vector4d(22, 22, 0, 0)
        pointer: Qt.point(over.point.position.x + root.groupX - x, over.point.position.y + 40)
        glow: over.hovered ? 0.35 : 0
        Behavior on glow { NumberAnimation { duration: 160 } }
    }
    Item {
        x: root.area.x
        y: root.area.y
        width: root.titleWidth
        height: 44
        opacity: Math.max(0, (root.titleShow - 0.6) / 0.4)
        visible: opacity > 0
        Icon { x: 15; anchors.verticalCenter: parent.verticalCenter; text: "folder"; size: 20; color: Theme.accent }
        Label { id: title; x: 45; y: 5; width: parent.width - 62; text: root.chat?.title || I18n.t("New chat"); font.pixelSize: 14; font.weight: Font.DemiBold }
        Label { id: path; x: 45; y: 23; width: parent.width - 62; text: App.shortPath(root.chat?.folder ?? ""); font.pixelSize: 11; color: Look.dim }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.folderAsked() }
    }
    Item {
        x: root.groupX
        y: root.area.y
        width: root.groupWidth
        height: 44
        HoverHandler { id: over }
        Row {
            x: 2
            y: 2
            Repeater {
                model: root.tools
                Item {
                    id: tool
                    required property var modelData
                    width: modelData.show ? 40 : 0
                    height: 40
                    visible: width > 1
                    Rectangle { anchors { fill: parent; margins: 2 } radius: 18; color: "white"; opacity: tap.pressed ? 0.3 : hover.hovered ? 0.16 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
                    Icon { anchors.centerIn: parent; text: tool.modelData.icon; size: 20; scale: tap.pressed ? 0.88 : 1; Behavior on scale { Gel { epsilon: 0.002 } } }
                    Rectangle {
                        visible: (tool.modelData.badge ?? 0) > 0
                        x: 22; y: 3
                        width: Math.max(16, count.implicitWidth + 8); height: 16; radius: 8
                        color: Look.blue
                        Label { id: count; anchors.centerIn: parent; text: tool.modelData.badge ?? ""; font.pixelSize: 10; font.weight: Font.Bold }
                    }
                    HoverHandler { id: hover }
                    TapHandler { id: tap; onTapped: tool.modelData.run() }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 50
                        width: tip.implicitWidth + 20; height: 26; radius: 13
                        color: "#e6242428"
                        border.color: Look.line
                        opacity: wait.done && hover.hovered ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        Label { id: tip; anchors.centerIn: parent; text: tool.modelData.tip; font.pixelSize: 12 }
                        // Keep it inside the window at the right end.
                        transform: Translate { x: Math.min(0, root.area.x + root.area.width - (root.groupX + tool.x + 22 + tip.implicitWidth / 2 + 10)) }
                    }
                    Timer { id: wait; property bool done: false; interval: 500; running: hover.hovered; onRunningChanged: if (!running && !hover.hovered) done = false; onTriggered: done = true }
                }
            }
        }
    }
}
