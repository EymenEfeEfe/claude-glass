import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "../../common"
import "../../glass"
import ".."
import "../messages"
import "../../parts"

// The place to write. Menus, attachments and Claude's questions are drops that grow out of the
// capsule: they share one glass, so they stay joined by a liquid neck until they pull free.
Item {
    id: root
    required property Item backdrop
    property rect area
    property bool compact
    property real phase: 0          // 0 middle of the start screen, 1 bottom of the conversation
    property real centreY: 0
    property bool dropping: false
    property string menu: ""        // "", "model", "mode" or "command"
    signal attachAsked()
    signal pasteAsked()

    readonly property var chat: App.current
    readonly property bool busy: !!chat?.busy
    readonly property var request: chat?.ask ?? chat?.question ?? null
    property var files: []

    // ---- places, in window coordinates
    readonly property real capWidth: Math.min(760, area.width - 40 * (1 - phase))
    readonly property real capX: area.x + (area.width - capWidth) / 2
    readonly property real wantedHeight: 14 + status.height + jobs.height + Math.max(26, Math.min(190, edit.contentHeight)) + 10 + 34 + 12
    property real capHeight: wantedHeight
    Behavior on capHeight { Gel {} }
    readonly property real capY: (centreY - capHeight / 2) * (1 - phase) + (area.y + area.height - capHeight) * phase
    readonly property rect box: Qt.rect(capX, capY, capWidth, capHeight)
    readonly property point textPoint: Qt.point(capX + 22, capY + 14 + status.height + jobs.height)
    readonly property real occupied: area.y + area.height - Math.min(capY, drop1.top, drop2.top)

    // One drop: born inside the capsule, then stretches up to its place.
    component Drop: QtObject {
        property bool out: false
        property real wide: 0
        property real high: 0
        property real centre: root.capX + root.capWidth / 2   // x of its middle at rest
        property real birth: centre                            // x where it leaves the capsule
        property real floor: root.capY                         // what it rests above
        property real grown: out ? 1 : 0
        Behavior on grown { Gel { spring: 3.6; damping: 0.36; epsilon: 0.002 } }
        readonly property bool there: grown > 0.004
        readonly property real w: Math.max(0, 40 + (wide - 40) * grown)
        readonly property real h: Math.max(0, 24 + (high - 24) * grown)
        readonly property real cx: birth + (centre - birth) * Math.min(1, grown * 1.15)
        // Bottom edge: from inside the capsule to 10 px above it.
        readonly property real bottom: root.capY + 26 + (floor - 10 - root.capY - 26) * grown
        readonly property rect place: there ? Qt.rect(cx - w / 2, bottom - h, w, h) : Qt.rect(0, 0, 0, 0)
        readonly property real top: there ? bottom - h : root.capY
        readonly property real content: Math.max(0, Math.min(1, (grown - 0.62) / 0.36))
    }
    property real cardHeight: 0
    Binding { root.cardHeight: cards.implicitHeight; when: !!root.request && cards.implicitHeight > 0; restoreMode: Binding.RestoreNone }
    Drop { id: drop1; out: !!root.request; wide: root.capWidth; high: root.cardHeight }
    Drop { id: drop2; out: root.files.length > 0; wide: Math.min(root.capWidth, chips.width + 24); high: 88; floor: drop1.there ? drop1.top : root.capY; centre: root.capX + wide / 2 + 4; birth: root.capX + 40 }
    Drop {
        id: drop3
        readonly property Item from: root.menu === "model" ? modelPill : modePill
        property real mid: root.capX + root.capWidth / 2
        out: !!root.menu && choices.rows.length > 0
        wide: slash ? root.capWidth : 330
        high: choices.wanted
        floor: Math.min(drop1.top, drop2.top)
        centre: slash ? root.capX + root.capWidth / 2 : Math.min(root.capX + root.capWidth - 165, mid)
        birth: slash ? root.capX + 40 : mid
        property bool slash: false
    }
    Connections { target: I18n; function onLanguageChanged() { if (root.menu) Qt.callLater(() => choices.rows = root.menuRows()) } }
    onMenuChanged: {
        if (!menu)
            return;
        drop3.slash = menu === "command";
        if (menu !== "command")
            drop3.mid = drop3.from.mapToItem(root, drop3.from.width / 2, 0).x;
        choices.rows = menuRows();
        choices.index = Math.max(0, choices.rows.findIndex(r => r.checked));
    }
    readonly property real settled: Math.min(...[drop1, drop2, drop3].map(d => d.out ? Math.min(1, d.grown) : 1 - Math.min(1, d.grown)))

    // ---- drafts, one per conversation
    property bool restoring: false
    function remember(): void {
        if (!chat || restoring)
            return;
        chat.draftText = edit.text;
        chat.draftFiles = files;
    }
    onChatChanged: {
        restoring = true;
        edit.text = chat?.draftText ?? "";
        files = chat?.draftFiles ?? [];
        edit.cursorPosition = edit.length;
        restoring = false;
        menu = "";
        focusEditor();
    }
    onFilesChanged: remember()
    function focusEditor(): void { edit.forceActiveFocus() }
    function paste(): void { edit.paste() }
    function attach(paths: var): void { files = [...new Set([...files, ...paths])]; focusEditor() }
    function insert(text: string): void { edit.text = text; edit.cursorPosition = edit.length; focusEditor() }
    function submit(): void {
        if (!edit.text.trim() && !files.length) {
            if (busy)
                chat.stop();
            return;
        }
        const text = edit.text, list = files;
        menu = "";
        chat.send(text, list);
        edit.clear();
        files = [];
        focusEditor();
    }

    // ---- menus
    readonly property var modeTints: ({ default: "#40ffffff", plan: Look.purple })
    function menuRows(): var {
        if (menu === "model")
            return App.models.map(m => ({ value: m.value, name: m.name, description: m.description, icon: /haiku/i.test(m.value) ? "bolt" : /opus|fable/i.test(m.value) ? "psychology" : "auto_awesome", tint: /haiku/i.test(m.value) ? Look.green : /opus|fable/i.test(m.value) ? Look.purple : Look.blue, checked: m.value === App.model }));
        if (menu === "mode")
            return App.modes.map(m => ({ value: m.value, name: m.name, description: m.description, icon: m.icon, tint: modeTints[m.value], checked: m.value === App.mode }));
        const q = edit.text.slice(1).toLowerCase();
        return App.commands.filter(c => c.name.toLowerCase().includes(q)).sort((a, b) => a.name.toLowerCase().indexOf(q) - b.name.toLowerCase().indexOf(q)).slice(0, 40)
            .map(c => ({ value: c.name, name: "/" + c.name, description: c.description.split("\n")[0], icon: "terminal", tint: "#26ffffff" }));
    }
    function choose(row: var): void {
        const kind = menu;
        menu = "";
        if (kind === "model")
            chat.setModel(row.value);
        else if (kind === "mode")
            chat.setMode(row.value);
        else
            insert("/" + row.value + " ");
        focusEditor();
    }
    function slash(): void {
        const on = /^\/[^\s]*$/.test(edit.text);
        if (on) {
            if (!App.commands.length)
                chat?.warm();
            if (menu !== "command")
                menu = "command";
            else
                choices.rows = menuRows();
            choices.index = 0;
        } else if (menu === "command") {
            menu = "";
        }
    }
    Connections { target: App; function onCommandsChanged() { if (root.menu === "command") choices.rows = root.menuRows() } }

    // A click anywhere else closes the menu.
    MouseArea { anchors.fill: parent; enabled: !!root.menu; onPressed: root.menu = "" }

    // ---- light and glass
    property real shine: busy || request ? 1 : 0
    Behavior on shine { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
    property real warmth: request ? 1 : 0
    Behavior on warmth { NumberAnimation { duration: 400 } }
    LiquidGlass {
        id: glass
        readonly property real leftmost: root.capX - 60
        readonly property real upper: Math.min(root.capY, drop1.top, drop2.top, drop3.top) - 60
        x: leftmost
        y: upper
        width: root.capWidth + 120
        height: root.capY + root.capHeight + 40 - upper
        origin: Qt.point(x, y)
        backdrop: root.backdrop
        frost: Look.panelFrost
        dim: Look.panelDim
        veil: Look.panelVeil + 0.08
        bevel: 18
        fuse: 14 + 76 * Math.pow(1 - Math.max(0, root.settled), 0.7)
        function local(r: rect): rect { return r.width > 0 ? Qt.rect(r.x - x, r.y - y, r.width, r.height) : r }
        shape0: Qt.rect(root.capX - x - swell, root.capY - y - swell, root.capWidth + 2 * swell, root.capHeight + 2 * swell)
        shape1: local(drop1.place)
        shape2: local(drop2.place)
        shape3: local(drop3.place)
        radA: Qt.vector4d(28, 26, 24, 24)
        property real swell: root.dropping ? 8 : 0
        Behavior on swell { Gel {} }
        pointer: Qt.point(press.point.position.x + root.capX - x, press.point.position.y + root.capY - y)
        glow: press.pressed ? 0.7 : 0
        Behavior on glow { NumberAnimation { duration: 160 } }
    }
    ShaderEffect {
        x: root.capX - margin
        y: root.capY - margin
        width: root.capWidth + 2 * margin
        height: root.capHeight + 2 * margin
        visible: amount > 0.002
        property real margin: 44
        property real radius: 28
        property real amount: root.shine
        property real warm: root.warmth
        property real time: 0
        property size size: Qt.size(width, height)
        fragmentShader: Qt.resolvedUrl("shimmer.frag.qsb")
        NumberAnimation on time { running: root.shine > 0.002 && root.Window.visibility !== Window.Hidden; from: 0; to: 3600; duration: 3600000; loops: Animation.Infinite }
    }

    // ---- the drops' contents
    Cards {
        id: cards
        chat: root.chat
        x: drop1.place.x
        y: drop1.place.y
        width: root.capWidth
        opacity: drop1.content
        enabled: drop1.out
    }
    Flickable {
        x: drop2.place.x + 12
        y: drop2.place.y + 12
        width: Math.max(0, drop2.place.width - 24)
        height: 64
        opacity: drop2.content
        visible: drop2.there
        contentWidth: chips.width
        clip: true
        Row {
            id: chips
            spacing: 8
            add: Transition { Gel { property: "scale"; from: 0.5; to: 1; epsilon: 0.002 } }
            Repeater {
                model: root.files
                Item {
                    id: chip
                    required property string modelData
                    required property int index
                    readonly property bool picture: /\.(png|jpe?g|webp|gif)$/i.test(modelData)
                    width: picture ? 64 : name.width + 52
                    height: 64
                    Rectangle { anchors.fill: parent; radius: 16; color: Look.fill }
                    Image {
                        id: thumb
                        anchors.fill: parent
                        visible: chip.picture
                        source: chip.picture ? App.fileUrl(chip.modelData) : ""
                        sourceSize.width: 160
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        layer.enabled: visible
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: round }
                    }
                    Rectangle { id: round; anchors.fill: parent; radius: 16; visible: false; layer.enabled: true }
                    Icon { visible: !chip.picture; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "draft"; size: 22 }
                    Label { id: name; visible: !chip.picture; x: 42; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 160); text: App.baseName(chip.modelData); font.pixelSize: 13 }
                    HoverHandler { id: over }
                    Rectangle {
                        anchors { top: parent.top; right: parent.right; margins: 4 }
                        width: 20; height: 20; radius: 10
                        color: "#cc1c1c1e"
                        opacity: over.hovered ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Icon { anchors.centerIn: parent; text: "close"; size: 13 }
                        TapHandler { onTapped: root.files = root.files.filter((_, i) => i !== chip.index) }
                    }
                }
            }
        }
    }
    Choices {
        id: choices
        x: drop3.place.x
        y: drop3.place.y
        width: drop3.place.width
        height: drop3.place.height
        opacity: drop3.content
        visible: drop3.there
        enabled: drop3.out
        onChosen: row => root.choose(row)
    }

    // ---- the capsule's contents
    Item {
        x: root.capX
        y: root.capY
        width: root.capWidth
        height: root.capHeight
        TapHandler { id: press; onTapped: root.focusEditor() }
        Item {
            id: status
            x: 22
            y: 12
            width: parent.width - 44
            height: root.busy ? 26 : 0
            Behavior on height { Gel {} }
            opacity: height / 26
            visible: height > 1
            clip: true
            Row {
                spacing: 8
                Spark { width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter; live: status.visible && root.busy }
                Label { id: doing; width: Math.min(implicitWidth, status.width - 120); text: root.request ? I18n.t("Waiting for you") : root.chat?.activity || I18n.t("Thinking"); font.pixelSize: 13; font.weight: Font.Medium; color: root.request ? Look.orange : "white" }
                Label {
                    text: seconds.value < 60 ? I18n.t("%1 s").arg(seconds.value) : I18n.t("%1 min %2 s").arg(Math.floor(seconds.value / 60)).arg(String(seconds.value % 60).padStart(2, "0"))
                    font.pixelSize: 13
                    font.features: ({ "tnum": 1 })
                    color: Look.faint
                }
            }
            Timer {
                id: seconds
                property int value: 0
                interval: 1000
                repeat: true
                triggeredOnStart: true
                running: root.busy && root.Window.visibility !== Window.Hidden
                onTriggered: value = Math.max(0, Math.floor((Date.now() - (root.chat?.busySince ?? Date.now())) / 1000))
            }
        }
        // What still runs behind the answer: one line each, with a button that stops it.
        Column {
            id: jobs
            x: 22
            y: 12 + status.height
            width: parent.width - 44
            Repeater {
                model: root.chat?.tasks ?? []
                Item {
                    id: job
                    required property var modelData
                    width: jobs.width
                    height: 24
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: job.modelData.task_type === "local_bash" ? "terminal" : "smart_toy"; size: 15; color: Look.orange }
                    Label { x: 23; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 52; elide: Text.ElideRight; text: I18n.t(job.modelData.task_type === "local_bash" ? "Shell running" : "Running in background") + " · " + (job.modelData.description ?? ""); font.pixelSize: 12; color: Look.dim }
                    Icon {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: "stop_circle"; size: 17; color: Look.dim
                        TapHandler { margin: 6; onTapped: root.chat.stopTask(job.modelData.task_id) }
                    }
                }
            }
        }
        Flickable {
            id: scroll
            x: 22
            y: 14 + status.height + jobs.height
            width: parent.width - 44
            height: Math.max(26, Math.min(190, edit.contentHeight))
            contentHeight: edit.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Label {
                visible: !edit.length && !edit.preeditText
                text: root.dropping ? I18n.t("Drop to attach") : root.busy ? I18n.t("Queue a message") : root.chat?.count ? I18n.t("Ask something else") : I18n.t("Message Claude")
                font.pixelSize: 16
                color: Look.faint
            }
            TextEdit {
                id: edit
                width: scroll.width
                height: Math.max(26, contentHeight)
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                color: "white"
                selectionColor: "#665ea9ff"
                font.family: Theme.ui
                font.pixelSize: 16
                onCursorRectangleChanged: scroll.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(scroll.contentY, cursorRectangle.y + cursorRectangle.height - scroll.height)))
                onTextChanged: {
                    if (!root.restoring && length === 1)
                        root.chat?.warm();
                    root.remember();
                    if (!root.restoring)
                        root.slash();
                }
                Keys.onPressed: e => {
                    e.accepted = true;
                    const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter;
                    if (e.matches(StandardKey.Paste))
                        root.pasteAsked();
                    else if (root.menu && e.key === Qt.Key_Down)
                        choices.step(1);
                    else if (root.menu && e.key === Qt.Key_Up)
                        choices.step(-1);
                    else if (root.menu && choices.rows.length && (enter || e.key === Qt.Key_Tab))
                        choices.accept();
                    else if (enter && !(e.modifiers & Qt.ShiftModifier))
                        root.submit();
                    else
                        e.accepted = false;
                }
            }
        }
        Item {
            x: 12
            y: parent.height - 46
            width: parent.width - 24
            height: 34
            Pill { symbol: "add"; onClicked: root.attachAsked() }
            Row {
                anchors.right: parent.right
                spacing: 8
                Pill {
                    id: modelPill
                    caption: App.models.find(m => m.value === App.model)?.name ?? App.model
                    chevron: true
                    active: root.menu === "model"
                    onClicked: root.menu = active ? "" : "model"
                }
                Pill {
                    id: modePill
                    readonly property var mode: App.modes.find(m => m.value === App.mode)
                    symbol: mode?.icon ?? ""
                    ink: App.mode === "default" ? "white" : Qt.lighter(root.modeTints[App.mode] ?? "white", 1.25)
                    caption: root.compact ? "" : mode?.name ?? ""
                    chevron: !root.compact
                    active: root.menu === "mode"
                    onClicked: root.menu = active ? "" : "mode"
                }
                Rectangle {
                    id: go
                    readonly property bool full: !!edit.text.trim() || root.files.length > 0
                    readonly property bool halt: root.busy && !full
                    width: 34; height: 34; radius: 17
                    color: full || halt ? "white" : "#40ffffff"
                    Behavior on color { ColorAnimation { duration: 180 } }
                    scale: tap.pressed ? 0.88 : full ? 1.06 : 1
                    Behavior on scale { Gel { epsilon: 0.002 } }
                    Icon { anchors.centerIn: parent; text: "arrow_upward"; size: 21; color: go.full ? "#101014" : "white"; opacity: go.halt ? 0 : 1; scale: go.halt ? 0.3 : 1; Behavior on scale { Gel { epsilon: 0.002 } } Behavior on opacity { NumberAnimation { duration: 120 } } }
                    Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 3; color: "#101014"; scale: go.halt ? 1 : 0; Behavior on scale { Gel { epsilon: 0.002 } } }
                    TapHandler { id: tap; onTapped: root.submit() }
                }
            }
        }
    }
}
