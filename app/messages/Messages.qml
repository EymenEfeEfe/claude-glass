import QtQuick
import QtQuick.Effects
import "../../common"
import "../../glass"
import ".."
import "../composer"

// The conversation: every message is its own piece of glass over the painting.
Item {
    id: root
    required property var chat
    required property Item backdrop
    property rect area
    property bool compact
    property real topInset
    property real bottomInset
    property point sendFrom
    property bool open: false
    readonly property bool atTop: list.contentY <= list.originY + 4
    property bool follow: true
    // Rows that arrive while this is true are new and may make an entrance.
    readonly property bool lively: open && !!chat && !chat.loading && !quiet.running
    readonly property real column: Math.min(860, area.width - (compact ? 16 : 48))
    readonly property real side: (area.width - column) / 2
    visible: open || list.opacity > 0

    onChatChanged: { follow = true; quiet.restart(); settle.restart() }
    Connections { target: root.chat; function onLoadingChanged() { quiet.restart(); settle.restart() } }
    Timer { id: quiet; interval: 250 }
    Timer { id: settle; interval: 0; onTriggered: if (root.follow) list.positionViewAtEnd() }

    Rectangle {
        id: fade
        x: list.x; y: list.y; width: list.width; height: list.height
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: Math.min(0.4, Math.max(0, root.topInset - 6) / Math.max(1, root.height)); color: "transparent" }
            GradientStop { position: Math.min(0.45, (root.topInset + 22) / Math.max(1, root.height)); color: "white" }
            GradientStop { position: Math.max(0.5, 1 - (root.bottomInset + 26) / Math.max(1, list.height)); color: "white" }
            GradientStop { position: Math.max(0.55, 1 - root.bottomInset / Math.max(1, list.height)); color: "transparent" }
        }
    }
    ListView {
        id: list
        x: root.area.x
        y: root.area.y
        width: root.area.width
        height: root.area.height
        clip: true
        opacity: root.open && !root.chat?.loading ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: fade; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
        model: root.chat?.items ?? null
        cacheBuffer: 300
        header: Item { height: root.topInset + 26 }
        footer: Item { height: root.bottomInset + 30 }
        onContentHeightChanged: if (root.follow) settle.restart()
        onMovementStarted: root.follow = false
        onMovementEnded: root.follow = atYEnd

        // The wheel glides instead of jumping.
        readonly property real last: originY + Math.max(0, contentHeight - height)
        property real goal: 0
        NumberAnimation { id: roll; target: list; property: "contentY"; duration: 280; easing.type: Easing.OutCubic; onFinished: root.follow = list.contentY >= list.last - 4 }
        WheelHandler {
            onWheel: e => {
                const from = roll.running ? list.goal : list.contentY;
                list.goal = Math.max(list.originY, Math.min(list.last, from - e.angleDelta.y * 0.95));
                root.follow = false;
                roll.stop();
                roll.to = list.goal;
                roll.start();
            }
        }

        delegate: Item {
            id: row
            required property var model
            required property int index
            readonly property string kind: model.kind
            readonly property point spot: Qt.point(list.x, list.y + y - list.contentY)
            property bool expanded: false
            property real born: 1
            property real fly: 1
            width: list.width
            height: body.height + (kind === "tool" ? 6 : 16)
            ListView.onAdd: {
                if (!root.lively)
                    return;
                if (kind === "user") {
                    fly = 0;
                    flight.restart();
                } else {
                    born = 0;
                    birth.restart();
                }
            }
            Gel { id: birth; target: row; property: "born"; to: 1; epsilon: 0.002 }
            Gel { id: flight; target: row; property: "fly"; to: 1; spring: 2.6; damping: 0.3; epsilon: 0.002 }
            Loader {
                id: body
                x: root.side
                width: root.column
                sourceComponent: ({ user: mine, text: answer, tool: step })[row.kind] || notice
            }

            Component {
                id: mine
                Item {
                    id: sent
                    readonly property var files: JSON.parse(row.model.files || "[]")
                    readonly property real rest: Math.min(root.column * 0.78, Math.max(words.implicitWidth, 24) + 36)
                    height: pictures.height + (row.model.text ? bubble.height : 0) + (pictures.height && row.model.text ? 8 : 0)
                    Row {
                        id: pictures
                        anchors.right: parent.right
                        spacing: 8
                        height: sent.files.length ? 132 : 0
                        Repeater {
                            model: sent.files
                            Item {
                                id: file
                                required property string modelData
                                readonly property bool picture: /\.(png|jpe?g|webp|gif)$/i.test(modelData)
                                width: picture ? 132 : label.implicitWidth + 56
                                height: 132
                                Rectangle { visible: !file.picture; width: parent.width; height: 44; anchors.bottom: parent.bottom; radius: 16; color: "#b3202024"; border.color: Look.line }
                                Icon { visible: !file.picture; x: 14; y: 100; text: "draft"; size: 20 }
                                Text { id: label; visible: !file.picture; x: 42; y: 102; text: App.baseName(file.modelData); textFormat: Text.PlainText; color: "white"; font.family: Theme.ui; font.pixelSize: 13 }
                                Image {
                                    anchors.fill: parent
                                    visible: file.picture
                                    source: file.picture ? App.fileUrl(file.modelData) : ""
                                    sourceSize.width: 320
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    layer.enabled: visible
                                    layer.effect: MultiEffect { maskEnabled: true; maskSource: round }
                                }
                                Rectangle { id: round; anchors.fill: parent; radius: 20; visible: false; layer.enabled: true }
                            }
                        }
                    }
                    GlassCard {
                        id: bubble
                        visible: !!row.model.text
                        // Sent live it leaves the composer at its full width and shrinks into place.
                        readonly property real t: Math.max(0, row.fly)
                        width: sent.rest + (root.column * 0.9 - sent.rest) * Math.max(0, 1 - t * 1.25)
                        height: words.height + 24
                        x: (sent.width - width) * Math.min(1, t * 1.25)
                        y: (pictures.height ? pictures.height + 8 : 0) + (1 - t) * Math.max(0, root.sendFrom.y - row.spot.y)
                        backdrop: root.backdrop
                        spot: Qt.point(row.spot.x + body.x + x, row.spot.y + y)
                        corner: 22
                        clear: true
                        tint: Qt.alpha(Look.blue, 0.72)
                        EditText { id: words; x: 18; y: 12; width: sent.rest - 36; text: row.model.text; selectionColor: "#66ffffff" }
                    }
                }
            }
            Component {
                id: answer
                GlassCard {
                    id: card
                    readonly property real wanted: 48 + text.height + 20
                    height: wanted
                    Behavior on height { enabled: row.model.live; SmoothedAnimation { velocity: 900; duration: 220 } }
                    backdrop: root.backdrop
                    spot: Qt.point(row.spot.x + body.x, row.spot.y)
                    born: row.born
                    HoverHandler { id: over }
                    Spark { x: 20; y: 16; width: 20; height: 20; live: row.model.live }
                    Text { x: 48; y: 17; text: "Claude"; color: "white"; font.family: Theme.ui; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Action {
                        anchors { right: parent.right; rightMargin: 14 }
                        y: 11
                        size: 30
                        symbol: copied.running ? "check" : "content_copy"
                        opacity: over.hovered && !row.model.live ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        onClicked: { clipboard.selectAll(); clipboard.copy(); clipboard.deselect(); copied.restart() }
                        Timer { id: copied; interval: 1500 }
                    }
                    EditText { id: clipboard; visible: false; text: row.model.text }
                    Markdown { id: text; x: 20; y: 48; width: parent.width - 40; source: row.model.text }
                }
            }
            Component {
                id: step
                // The loader stretches its item, so the pill needs one around it.
                Item {
                height: pill.height
                GlassCard {
                    id: pill
                    readonly property string state: row.model.state
                    readonly property real inner: Math.min(root.column - 96, title.implicitWidth)
                    width: row.expanded ? root.column : inner + 88 + (hint.visible ? hint.width + 10 : 0)
                    height: 38 + (row.expanded ? details.height + 14 : 0)
                    Behavior on width { Gel {} }
                    Behavior on height { Gel {} }
                    backdrop: root.backdrop
                    spot: Qt.point(row.spot.x + body.x, row.spot.y)
                    corner: 19
                    clear: !row.expanded
                    born: row.born
                    Rectangle {
                        x: 5; y: 5; width: 28; height: 28; radius: 14
                        color: pill.state === "failed" ? "#59ff453a" : "#26ffffff"
                        Icon { anchors.centerIn: parent; text: row.model.icon; size: 16 }
                    }
                    Text { id: title; x: 42; width: pill.inner; height: 38; verticalAlignment: Text.AlignVCenter; text: I18n.format(row.model.titleKey, row.model.title); textFormat: Text.PlainText; color: "white"; font.family: Theme.ui; font.pixelSize: 13; font.weight: Font.Medium; elide: Text.ElideRight }
                    Text { id: hint; visible: !!text; x: 52 + pill.inner; width: Math.min(implicitWidth, Math.max(0, root.column - 110 - pill.inner)); height: 38; verticalAlignment: Text.AlignVCenter; text: I18n.format(row.model.noteKey, row.model.note); textFormat: Text.PlainText; color: Look.dim; font.family: Theme.ui; font.pixelSize: 12; elide: Text.ElideRight }
                    Icon {
                        id: mark
                        anchors { right: parent.right; rightMargin: 11 }
                        height: 38
                        size: 18
                        text: pill.state === "failed" ? "error" : pill.state === "done" ? "check_circle" : "progress_activity"
                        color: pill.state === "failed" ? "#ff6961" : pill.state === "done" ? "#5fe07f" : "white"
                        RotationAnimation on rotation { running: pill.state === "running"; onRunningChanged: if (!running) mark.rotation = 0; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
                    }
                    MouseArea { width: parent.width; height: 38; cursorShape: Qt.PointingHandCursor; onClicked: row.expanded = !row.expanded }
                    Rectangle {
                        id: details
                        x: 12; y: 40
                        width: root.column - 24
                        height: row.expanded ? Math.min(300, log.height + 20) : 0
                        visible: row.expanded
                        radius: 14
                        color: "#8c0b0c10"
                        Flickable {
                            anchors { fill: parent; margins: 10 }
                            contentHeight: log.height
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            Column {
                                id: log
                                width: parent.width
                                Repeater {
                                    // One text per line only for edits, which need colours.
                                    model: !row.expanded ? [] : row.model.name === "Edit" ? [row.model.detail, row.model.output].filter(Boolean).join("\n\n").split("\n") : [[row.model.detail, row.model.output].filter(Boolean).join("\n\n")]
                                    EditText {
                                        required property string modelData
                                        width: log.width
                                        text: modelData
                                        wrapMode: TextEdit.WrapAnywhere
                                        font.family: Look.mono
                                        font.pixelSize: 12
                                        color: row.model.name !== "Edit" ? "#e6ffffff" : text.startsWith("+ ") ? "#8ce99a" : text.startsWith("- ") ? "#ff8a80" : "#99ffffff"
                                    }
                                }
                            }
                        }
                    }
                }
                }
            }
            Component {
                id: notice
                Item {
                    readonly property bool bad: row.kind === "error"
                    height: chip.height
                    GlassCard {
                        id: chip
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(root.column, note.implicitWidth + (parent.bad ? 66 : 36))
                        height: note.height + 20
                        backdrop: root.backdrop
                        spot: Qt.point(row.spot.x + body.x + x, row.spot.y)
                        corner: 18
                        clear: !parent.bad
                        tint: parent.bad ? "#59ff453a" : "transparent"
                        born: row.born
                        Icon { visible: row.kind === "error"; x: 14; y: 9; text: "error"; size: 20; color: "#ff8a80" }
                        EditText { id: note; x: row.kind === "error" ? 44 : 18; y: 10; width: Math.min(implicitWidth, root.column - 66); text: row.model.textKey ? I18n.format(row.model.textKey, row.model.argument) : row.model.text; font.pixelSize: 13 }
                    }
                }
            }
        }
        Rectangle {
            parent: list
            anchors { right: parent.right; rightMargin: 3 }
            width: 4; radius: 2
            y: list.visibleArea.yPosition * list.height
            height: Math.max(30, list.visibleArea.heightRatio * list.height)
            color: "#8cffffff"
            opacity: list.moving || roll.running ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }

    // Back to the newest message.
    GlassCard {
        id: down
        property real shown: root.open && !root.follow && list.contentY < list.last - 40 ? 1 : 0
        Behavior on shown { Gel { epsilon: 0.002 } }
        visible: shown > 0.01
        width: 40; height: 40; corner: 20
        x: root.area.x + root.area.width / 2 - 20
        y: root.area.y + root.area.height - root.bottomInset - 54 + 30 * (1 - shown)
        scale: Math.max(0.01, shown)
        backdrop: root.backdrop
        spot: Qt.point(x, y)
        clear: true
        born: Math.min(1, shown)
        Icon { anchors.centerIn: parent; text: "arrow_downward"; size: 22 }
        MouseArea { anchors.fill: parent; onClicked: { root.follow = true; list.goal = list.last; roll.stop(); roll.to = list.last; roll.start() } }
    }
    Spark { x: root.area.x + root.area.width / 2 - 20; y: root.area.y + root.area.height / 2 - 20; width: 40; height: 40; visible: !!root.chat?.loading; live: visible }
}
