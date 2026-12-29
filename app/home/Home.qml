import QtQuick
import QtQuick.Effects
import Quickshell
import "../../common"
import "../../glass"
import ".."
import "../composer"
import "../../parts"

// Start screen: the greeting in glass letters, ideas under the composer and a row of widgets.
Item {
    id: root
    required property Item backdrop
    property rect area
    property bool compact
    property bool open: false
    property rect composerRect
    signal suggested(string text)
    signal folderAsked()
    readonly property bool active: open || glass.lens > 0 || greeting.opacity > 0
    visible: active
    enabled: open

    // The backdrop has to be there before anything blooms out of it.
    property bool bloom: open && backdrop.ready
    readonly property real mid: area.x + area.width / 2
    readonly property point origin: Qt.point(composerRect.x + composerRect.width / 2, composerRect.y + composerRect.height / 2)
    readonly property date now: clock.date
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function ago(ms: real): string {
        const m = Math.max(0, Math.round((now.getTime() - ms) / 60000));
        return I18n.ago(m);
    }

    // ---- greeting
    // The painting itself gets darker and calmer behind the words and fades back to normal towards
    // the sides, so there is no box to see.
    Item {
        id: calm
        x: greeting.x + (greeting.width - width) / 2
        y: greeting.y + greeting.height / 2 - height / 2
        width: words.width + 420
        height: greeting.height + 190
        opacity: greeting.opacity
        visible: opacity > 0
        ShaderEffect {
            anchors.fill: parent
            property point origin: Qt.point(calm.x, calm.y)
            property size extent: Qt.size(width, height)
            property size frame: root.backdrop.frame
            property var soft: root.backdrop.soft
            fragmentShader: Qt.resolvedUrl("calm.frag.qsb")
        }
    }
    Item {
        id: greeting
        x: root.area.x
        y: root.composerRect.y - height - 22 - 24 * (1 - rise)
        width: root.area.width
        height: words.y + words.height
        opacity: root.bloom ? 1 : 0
        property real rise: root.bloom ? 1 : 0
        Behavior on rise { Gel { epsilon: 0.002 } }
        Behavior on opacity { NumberAnimation { duration: root.bloom ? 500 : 180 } }
        Label {
            id: day
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale(I18n.language).toString(root.now, I18n.t("dddd, MMMM d"))
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: "#e6ffffff"
        }
        Text {
            id: words
            readonly property int hour: root.now.getHours()
            readonly property real size: Math.min(58, root.area.width / 13)
            anchors.horizontalCenter: parent.horizontalCenter
            y: day.height + 2
            text: (hour < 5 ? I18n.t("Good night") : hour < 12 ? I18n.t("Good morning") : hour < 18 ? I18n.t("Good afternoon") : hour < 23 ? I18n.t("Good evening") : I18n.t("Good night")) + ", " + App.user
            font.family: Theme.display
            font.pixelSize: size
            font.weight: Font.Bold
            font.letterSpacing: -size * 0.022
            color: "white"
            textFormat: Text.PlainText
        }
    }

    // ---- ideas
    readonly property var allIdeas: [
        { icon: "folder_open", prompt: "Explain this folder" }, { icon: "history", prompt: "Summarize recent changes" },
        { icon: "bug_report", prompt: "Help me find a bug" }, { icon: "sports_esports", prompt: "Build a small game" },
        { icon: "school", prompt: "Teach me something" }, { icon: "palette", prompt: "Customize my desktop" },
        { icon: "travel_explore", prompt: "Research a topic" }, { icon: "cleaning_services", prompt: "Organize my downloads" },
        { icon: "language", prompt: "Build a website" }, { icon: "edit_note", prompt: "Edit a text" }]
    property int turn: 0
    onOpenChanged: if (open) turn = Math.floor(Math.random() * allIdeas.length)
    readonly property var ideas: Array.from({ length: compact ? 2 : 3 }, (_, i) => allIdeas[(turn + i * 3) % allIdeas.length])
    readonly property real ideasY: composerRect.y + composerRect.height + 16
    FontMetrics { id: ruler; font.family: Theme.ui; font.pixelSize: 13; font.weight: Font.Medium }
    readonly property var ideaWidths: ideas.map(i => Math.min(Math.ceil(ruler.advanceWidth(I18n.t(i.prompt))) + 60, (area.width - 32) / ideas.length - 10))
    readonly property real ideasWidth: ideaWidths.reduce((a, b) => a + b + 10, -10)

    PieceGlass {
        x: Math.max(0, root.mid - root.ideasWidth / 2 - 40)
        y: root.composerRect.y - 20
        width: root.ideasWidth + 80
        height: root.composerRect.height + 110
        backdrop: root.backdrop
        frost: Look.panelFrost
        dim: Look.panelDim
        veil: 0.3
        pieces: Array.from({ length: ideaPieces.count }, (_, i) => ideaPieces.itemAt(i))
        // PieceGlass takes window coordinates; this one is only as large as its pieces.
        function rectAt(i) { const r = member(i)?.shape ?? Qt.rect(0, 0, 0, 0); return r.width ? Qt.rect(r.x - x, r.y - y, r.width, r.height) : r }
    }
    Repeater {
        id: ideaPieces
        model: root.ideas
        Piece {
            id: idea
            required property var modelData
            required property int index
            expanded: root.bloom
            sourcePoint: root.origin
            order: index
            last: 2
            corner: 21
            destination: Qt.rect(root.mid - root.ideasWidth / 2 + root.ideaWidths.slice(0, index).reduce((a, b) => a + b + 10, 0), root.ideasY, root.ideaWidths[index], 42)
            Row {
                anchors.centerIn: parent
                spacing: 8
                Icon { text: idea.modelData.icon; size: 18; anchors.verticalCenter: parent.verticalCenter }
                Label { width: Math.min(implicitWidth, root.ideaWidths[idea.index] - 50); text: I18n.t(idea.modelData.prompt); font.pixelSize: 13; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
            }
            HoverHandler { id: ideaHover; cursorShape: Qt.PointingHandCursor }
            Rectangle { anchors.fill: parent; radius: 21; color: "white"; opacity: ideaHover.hovered ? 0.12 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
            TapHandler { onTapped: root.suggested(idea.modelData.prompt) }
        }
    }

    // ---- widgets
    readonly property real widgetsY: ideasY + 42 + 22
    readonly property real room: area.y + area.height - widgetsY
    readonly property bool tall: room >= 176
    readonly property real gap: 14
    readonly property var kinds: !tall ? [] : area.width >= 1180 ? ["usage", "recent", "folder", "art"] : area.width >= 940 ? ["usage", "recent", "folder"] : area.width >= 640 ? ["usage", "recent"] : ["usage"]
    readonly property var widths: ({ usage: 260, recent: 400, folder: 236, art: 236 })
    readonly property real row: kinds.reduce((a, k) => a + widths[k] + gap, -gap)
    PieceGlass {
        id: glass
        anchors.fill: parent
        backdrop: root.backdrop
        frost: Look.panelFrost
        dim: Look.panelDim
        veil: Look.panelVeil
        pieces: Array.from({ length: widgets.count }, (_, i) => widgets.itemAt(i))
    }
    Repeater {
        id: widgets
        model: root.kinds
        Piece {
            id: widget
            required property string modelData
            required property int index
            expanded: root.bloom
            sourcePoint: root.origin
            order: index + 2
            last: 5
            bloom: true
            corner: 28
            destination: Qt.rect(root.mid - root.row / 2 + root.kinds.slice(0, index).reduce((a, k) => a + root.widths[k] + root.gap, 0), root.widgetsY + Math.min(40, (root.room - 176) / 3), root.widths[modelData], 176)
            Loader {
                anchors.fill: parent
                sourceComponent: ({ usage: usage, recent: recent, folder: folder, art: painting })[widget.modelData]
            }
        }
    }
    Component {
        id: usage
        Item {
            Row {
                anchors.centerIn: parent
                spacing: 18
                Gauge {
                    shown: root.bloom
                    value: App.fiveHour
                    caption: I18n.t("5 hours")
                    hint: App.fiveHour < 0 ? I18n.t("After first message") : App.fiveHourReset < Date.now() ? I18n.t("Reset") : I18n.t("Resets at %1").arg(Qt.locale(I18n.language).toString(new Date(App.fiveHourReset), "HH:mm"))
                }
                Gauge {
                    shown: root.bloom
                    value: App.sevenDay
                    caption: I18n.t("Weekly")
                    hint: App.sevenDay < 0 ? I18n.t("After first message") : I18n.t("Resets on %1").arg(Qt.locale(I18n.language).toString(new Date(App.sevenDayReset), "dddd"))
                }
            }
        }
    }
    Component {
        id: recent
        Item {
            id: box
            property int over: -1
            Label { x: 18; y: 14; text: I18n.t("Resume"); font.pixelSize: 13; font.weight: Font.DemiBold; color: Look.dim }
            Rectangle {
                x: 8
                width: parent.width - 16
                height: 42
                radius: 14
                y: 38 + Math.max(0, box.over) * 43
                color: "#26ffffff"
                opacity: box.over >= 0 ? 1 : 0
                Behavior on y { Gel {} }
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            Label { visible: !App.saved.length; anchors.centerIn: parent; text: I18n.t("No chats yet"); color: Look.faint }
            Repeater {
                model: App.saved.slice(0, 3)
                Item {
                    id: line
                    required property var modelData
                    required property int index
                    x: 8
                    y: 38 + index * 43
                    width: box.width - 16
                    height: 42
                    Label { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 110; text: line.modelData.title; font.pixelSize: 14; font.weight: Font.Medium }
                    Label { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: root.ago(line.modelData.time); font.pixelSize: 12; color: Look.dim }
                    HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: box.over = hovered ? line.index : box.over === line.index ? -1 : box.over }
                    TapHandler { onTapped: App.openSaved(line.modelData) }
                }
            }
        }
    }
    Component {
        id: folder
        Item {
            Image { x: 16; y: 14; width: 60; height: 60; sourceSize: Qt.size(120, 120); source: Quickshell.iconPath("folder", true); visible: status === Image.Ready }
            Icon { visible: !Quickshell.iconPath("folder", true); x: 14; y: 12; text: "folder"; size: 62; color: "#6cb6ff" }
            Label { x: 20; y: 82; width: parent.width - 40; text: App.shortPath(App.folder) === I18n.t("Home") ? I18n.t("Home folder") : App.baseName(App.folder); font.pixelSize: 16; font.weight: Font.DemiBold }
            Label { x: 20; y: 104; width: parent.width - 40; text: I18n.t("Claude works here"); font.pixelSize: 12; color: Look.dim }
            Pill { anchors { left: parent.left; leftMargin: 16; bottom: parent.bottom; bottomMargin: 14 } size: 30; symbol: "folder_open"; caption: I18n.t("Change"); onClicked: root.folderAsked() }
        }
    }
    Component {
        id: painting
        Item {
            Image {
                id: picture
                anchors.fill: parent
                anchors.margins: 6
                source: App.fileUrl(App.paintingPath)
                sourceSize.width: 480
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: cut }
            }
            Rectangle { id: cut; anchors.fill: picture; radius: 22; visible: false; layer.enabled: true }
            Rectangle {
                anchors { left: picture.left; right: picture.right; bottom: picture.bottom }
                height: 72
                radius: 22
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: "#d9000000" }
                }
            }
            Label { anchors { left: parent.left; leftMargin: 20; bottom: parent.bottom; bottomMargin: 34 } text: App.painting.name; font.pixelSize: 15; font.weight: Font.DemiBold }
            Label { anchors { left: parent.left; leftMargin: 20; bottom: parent.bottom; bottomMargin: 17 } text: App.painting.artist; font.pixelSize: 12; color: Look.dim }
            Pill { anchors { right: parent.right; rightMargin: 16; bottom: parent.bottom; bottomMargin: 17 } size: 32; symbol: "skip_next"; onClicked: App.paintingIndex = (App.paintingIndex + 1) % App.paintings.length }
        }
    }
}
