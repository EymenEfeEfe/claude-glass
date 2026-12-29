import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../../common"
import "../../glass"
import ".."
import "../composer"
import "../../parts"

// Conversations, on their own piece of glass.
Item {
    id: root
    required property Item backdrop
    property real openness: 1
    property bool windowActive
    signal closeAsked()
    signal minimizeAsked()
    signal zoomAsked()
    signal moveAsked()
    signal toggleAsked()
    signal selected()
    signal galleryAsked()
    function search(): void { query.forceActiveFocus(); query.selectAll() }
    function fold(s: string): string { return I18n.language === "tr" ? s.replace(/I/g, "ı").replace(/İ/g, "i").toLowerCase() : s.toLowerCase() }
    function ago(ms: real): string {
        const m = Math.max(0, Math.round((clock.date.getTime() - ms) / 60000));
        return I18n.ago(m);
    }
    SystemMinute { id: clock }

    LiquidGlass {
        x: -40
        y: -40
        width: parent.width + 80
        height: parent.height + 80
        origin: Qt.point(root.x + x, root.y + y)
        backdrop: root.backdrop
        frost: Look.panelFrost
        dim: Look.panelDim
        veil: Look.panelVeil
        lens: Math.max(0, Math.min(1, root.openness))
        shape0: Qt.rect(40, 40, root.width, root.height)
        radA: Qt.vector4d(28, 0, 0, 0)
    }
    MouseArea { anchors.fill: parent }

    Item {
        width: parent.width
        height: 56
        DragHandler { target: null; onActiveChanged: if (active) root.moveAsked() }
        TapHandler { onDoubleTapped: root.zoomAsked() }
        Row {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            HoverHandler { id: lights }
            Repeater {
                model: [{ ink: "#ff5f57", icon: "close" }, { ink: "#febc2e", icon: "remove" }, { ink: "#28c840", icon: "add" }]
                Rectangle {
                    required property int index
                    required property var modelData
                    width: 14; height: 14; radius: 7
                    color: root.windowActive || lights.hovered ? modelData.ink : "#59ffffff"
                    border.color: "#1f000000"
                    Icon { anchors.centerIn: parent; text: parent.modelData.icon; size: 11; color: "#99000000"; font.weight: Font.Black; visible: lights.hovered }
                    TapHandler { onTapped: [root.closeAsked, root.minimizeAsked, root.zoomAsked][parent.index]() }
                }
            }
        }
        Pill { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } symbol: "view_sidebar"; onClicked: root.toggleAsked() }
    }

    Rectangle {
        id: fresh
        x: 12; y: 60
        width: parent.width - 24; height: 42; radius: 21
        color: newOver.hovered ? "#4dffffff" : "#2effffff"
        Behavior on color { ColorAnimation { duration: 120 } }
        scale: newTap.pressed ? 0.97 : 1
        Behavior on scale { Gel { epsilon: 0.002 } }
        Spark { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; live: newOver.hovered }
        Label { x: 44; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("New chat"); font.pixelSize: 14; font.weight: Font.DemiBold }
        Icon { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: "edit_square"; size: 18; color: Look.dim }
        HoverHandler { id: newOver }
        TapHandler { id: newTap; onTapped: { App.newChat(); root.selected() } }
    }
    Rectangle {
        id: finder
        x: 12; y: 110
        width: parent.width - 24; height: 36; radius: 18
        color: query.activeFocus ? "#33000000" : "#1f000000"
        border.color: query.activeFocus ? "#66ffffff" : Look.line
        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 18; color: Look.dim }
        Label { x: 38; anchors.verticalCenter: parent.verticalCenter; visible: !query.text; text: I18n.t("Search chats"); font.pixelSize: 13; color: Look.faint }
        TextInput { id: query; x: 38; width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter; clip: true; color: "white"; font.family: Theme.ui; font.pixelSize: 13; Keys.onEscapePressed: { text = ""; root.selected() } }
        Icon { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } visible: !!query.text; text: "cancel"; size: 17; color: Look.dim; TapHandler { onTapped: query.text = "" } }
    }

    readonly property var rows: {
        const out = App.open.filter(c => c.count && !App.saved.some(e => e.id === c.sessionId)).map(c => ({ chat: c, id: c.sessionId, title: c.title || I18n.t("New chat"), folder: c.folder, time: Date.now(), group: I18n.t("Today") }));
        const today = new Date(clock.date);
        today.setHours(0, 0, 0, 0);
        for (const e of App.saved)
            out.push(Object.assign({ group: e.time >= today ? I18n.t("Today") : e.time >= today - 86400000 ? I18n.t("Yesterday") : e.time >= today - 6 * 86400000 ? I18n.t("This week") : I18n.t("Older") }, e));
        const q = fold(query.text);
        return out.filter(e => fold(e.title).includes(q));
    }
    readonly property int current: rows.findIndex(e => e.chat ? e.chat === App.current : !!App.current?.sessionId && e.id === App.current.sessionId)

    Rectangle {
        id: listFade
        x: list.x; y: list.y; width: list.width; height: list.height
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0; color: list.atYBeginning ? "white" : "transparent" }
            GradientStop { position: 0.05; color: "white" }
            GradientStop { position: 0.94; color: "white" }
            GradientStop { position: 1; color: list.atYEnd ? "white" : "transparent" }
        }
    }
    ListView {
        id: list
        x: 8
        y: 154
        width: parent.width - 16
        height: footer.y - y - 6
        clip: true
        model: root.rows
        currentIndex: root.current
        boundsBehavior: Flickable.StopAtBounds
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: listFade; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
        property int over: -1
        // Pills that glide: one for the open conversation, a fainter one under the pointer.
        component Glide: Rectangle {
            property Item on: null
            parent: list.contentItem
            z: -1
            x: 2
            width: list.width - 4
            height: 52
            radius: 17
            y: on ? on.y + on.height - 53 : y
            opacity: on ? 1 : 0
            Behavior on y { Gel {} }
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        Glide { color: "#1fffffff"; on: list.over >= 0 && list.over !== root.current ? list.itemAtIndex(list.over) : null }
        Glide { color: "#38ffffff"; on: root.current >= 0 && list.count ? list.currentItem : null }
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool head: index === 0 || root.rows[index - 1]?.group !== modelData.group
            readonly property var alive: modelData.chat ?? App.open.find(c => c.sessionId && c.sessionId === modelData.id)
            width: list.width
            height: (head ? 30 : 0) + 54
            Label { visible: row.head; x: 12; y: 11; text: row.modelData.group; font.pixelSize: 11; font.weight: Font.Bold; color: Look.faint }
            Item {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 54
                // No picture per chat: a spark only while Claude works on it.
                Spark { id: working; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 16; height: 16; visible: !!row.alive?.busy; live: visible }
                Label { x: 14; y: 9; width: parent.width - 28 - (dot.visible || working.visible ? 24 : 0); text: row.modelData.title; font.pixelSize: 14; font.weight: Font.Medium }
                Label { x: 14; y: 29; width: parent.width - 28; text: root.ago(row.modelData.time) + "  ·  " + App.shortPath(row.modelData.folder); font.pixelSize: 11; color: Look.dim }
                Rectangle { id: dot; anchors { right: parent.right; rightMargin: working.visible ? 34 : 12; verticalCenter: parent.verticalCenter } width: 9; height: 9; radius: 5; color: Look.orange; visible: (row.alive?.waiting.length ?? 0) > 0 }
                HoverHandler { onHoveredChanged: list.over = hovered ? row.index : list.over === row.index ? -1 : list.over }
                TapHandler {
                    // Opening remakes the list and this row with it, so hold on to root first.
                    onTapped: {
                        const r = root, e = row.modelData;
                        if (e.chat)
                            App.show(e.chat);
                        else
                            App.openSaved(e);
                        r.selected();
                    }
                }
            }
        }
    }

    Item {
        id: footer
        x: 12
        y: parent.height - 64
        width: parent.width - 24
        height: 52
        Shape {
            id: ring
            anchors.verticalCenter: parent.verticalCenter
            width: 46; height: 46
            preferredRendererType: Shape.CurveRenderer
            readonly property real used: Math.max(0, App.fiveHour)
            ShapePath { strokeColor: "#26ffffff"; strokeWidth: 3; fillColor: "transparent"; PathAngleArc { centerX: 23; centerY: 23; radiusX: 21; radiusY: 21; startAngle: 0; sweepAngle: 360 } }
            ShapePath { strokeColor: ring.used > 0.9 ? Look.red : ring.used > 0.75 ? Look.orange : ring.used > 0 ? Look.green : "transparent"; strokeWidth: 3; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 23; centerY: 23; radiusX: 21; radiusY: 21; startAngle: -90; sweepAngle: 360 * Math.min(1, ring.used) } }
        }
        Rectangle { visible: photo.status !== Image.Ready; x: 5; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; radius: 18; color: Look.fill; Icon { anchors.centerIn: parent; text: "person"; size: 22 } }
        Image { id: photo; x: 5; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; source: App.fileUrl(App.home + "/.face"); sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: disc } }
        Rectangle { id: disc; width: 36; height: 36; radius: 18; visible: false; layer.enabled: true }
        Label { x: 58; width: parent.width - 152; y: 8; text: App.user; font.pixelSize: 14; font.weight: Font.DemiBold }
        Label { x: 58; width: parent.width - 152; y: 28; text: App.fiveHour >= 0 ? I18n.t("%1% used").arg(Math.round(App.fiveHour * 100)) : "Claude " + App.plan; font.pixelSize: 11; color: Look.dim }
        Pill { anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter } caption: I18n.language.toUpperCase(); onClicked: App.language = I18n.languages[(I18n.languages.indexOf(I18n.language) + 1) % 4] }
        Pill { anchors { right: parent.right; verticalCenter: parent.verticalCenter } symbol: "palette"; onClicked: root.galleryAsked() }
    }
}
