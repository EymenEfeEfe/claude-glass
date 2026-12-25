import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.common
import qs.glass
import "cerceve"
import "mesaj"
import "ana"
import "yazi"
import "arac"

// The window: the painting, and the glass pieces that float over it. Every piece fills the window
// and places itself in window coordinates inside `area`, so glass and painting always line up.
FloatingWindow {
    id: win
    title: "Claude"
    implicitWidth: 1240
    implicitHeight: 820
    minimumSize: Qt.size(720, 520)
    color: "black"

    // Work goes on without the window and the app quits when it is done. Whatever waits for an
    // answer is stopped, nobody could answer it.
    function closeAsked(): void {
        App.open.forEach(c => { if (c.waiting.length) c.stop() });
        if (App.anyBusy)
            visible = false;
        else
            Qt.quit();
    }
    function showWindow(): void {
        visible = true;
        composer.focusEditor();
    }
    onClosed: closeAsked()
    IpcHandler {
        target: "app"
        function front(): void { win.showWindow() }
        // For key bindings: yeni, klasor, tablo, durdur, kenar, ara
        function act(name: string): void { scene.act(name) }
    }
    Connections {
        target: App
        function onAnyBusyChanged() {
            if (!win.visible && !App.anyBusy)
                Qt.quit();
        }
        function onAttention(title, text) {
            if (!scene.Window.active)
                Quickshell.execDetached(["notify-send", "-a", "Claude", "-i", "claude", title, text]);
            if (!win.visible && App.open.some(c => c.waiting.length))
                win.showWindow();
        }
    }
    Instantiator {
        model: App.open
        delegate: Connections {
            required property var modelData
            target: modelData
            function onWaitingChanged() {
                if (!win.visible && modelData.waiting.length)
                    win.showWindow();
            }
        }
    }

    Process {
        id: dialog
        command: ["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=Dosya ekle"]
        stdout: StdioCollector { onStreamFinished: composer.attach(text.split("\n").filter(Boolean)) }
    }
    // Paste: a picture in the clipboard becomes a file to attach, anything else is text.
    Process {
        id: types
        command: ["wl-paste", "--list-types"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.split("\n").includes("image/png")) {
                    composer.paste();
                    return;
                }
                picture.path = App.home + "/.cache/claude-glass/" + Date.now() + ".png";
                picture.running = true;
            }
        }
    }
    Process {
        id: picture
        property string path
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && wl-paste -t image/png > \"$1\"", "sh", path]
        onExited: code => { if (!code) composer.attach([path]) }
    }

    Item {
        id: scene
        anchors.fill: parent
        readonly property bool narrow: width < 900
        readonly property bool empty: !App.current?.count && !App.current?.loading
        property bool sidebar: !narrow
        property bool inspector: false
        property bool palette: false
        property bool gallery: false
        onNarrowChanged: sidebar = !narrow
        Window.onActiveChanged: if (Window.active && !palette && !gallery) composer.focusEditor()

        property real side: sidebar ? 1 : 0
        Behavior on side { Gel { epsilon: 0.002 } }
        // What the sidebar leaves free. In a narrow window it lies over the rest instead.
        readonly property real start: narrow ? 12 : 12 + 284 * Math.max(0, side)
        readonly property rect area: Qt.rect(start, 12, width - start - 12, height - 24)

        // 0 start screen, 1 conversation
        property real phase: empty ? 0 : 1
        Behavior on phase { NumberAnimation { duration: 520; easing.type: Easing.OutQuint } }

        function act(name: string): void {
            switch (name) {
            case "yeni": App.newChat(); composer.focusEditor(); break;
            case "klasor": App.pickFolder(); break;
            case "tablo": palette = false; gallery = true; break;
            case "degisiklik": if (inspectorPane.ready) inspector = !inspector; break;
            case "durdur": App.current?.stop(); break;
            case "kenar": sidebar = !sidebar; break;
            case "ara":
                gallery = false;
                if (palettePane.ready) {
                    palette = true;
                } else {
                    sidebar = true;
                    sidebarPane.search();
                }
                break;
            }
        }
        function leaveOverlay(): void {
            palette = false;
            gallery = false;
            composer.focusEditor();
        }

        // The painting drifts a little against the pointer, which gives the glass its depth.
        HoverHandler { id: look }
        readonly property bool drifting: look.hovered && Window.active && !gallery
        StillBackdrop {
            id: art
            anchors.fill: parent
            path: ""
            decodeWidth: 2720
            softness: 64
            margin: 22
            shiftX: scene.drifting ? (0.5 - look.point.position.x / scene.width) * 30 : 0
            shiftY: scene.drifting ? (0.5 - look.point.position.y / scene.height) * 22 : 0
            Behavior on shiftX { SmoothedAnimation { velocity: -1; duration: 900 } }
            Behavior on shiftY { SmoothedAnimation { velocity: -1; duration: 900 } }
        }
        // Changing the painting: load the new one aside, then fade the old view out over it.
        Image {
            id: next
            visible: false
            asynchronous: true
            sourceSize.width: art.decodeWidth
            source: "file://" + App.paintingPath
            onStatusChanged: {
                if (status !== Image.Ready)
                    return;
                if (art.path) {
                    before.scheduleUpdate();
                    swap.restart();
                } else {
                    art.path = App.paintingPath;
                }
            }
        }
        ShaderEffectSource {
            id: before
            anchors.fill: parent
            sourceItem: art.sharp.sourceItem
            live: false
            opacity: 0
            visible: opacity > 0
        }
        SequentialAnimation {
            id: swap
            PropertyAction { target: before; property: "opacity"; value: 1 }
            PauseAnimation { duration: 60 }
            ScriptAction { script: art.path = App.paintingPath }
            PauseAnimation { duration: 60 }
            NumberAnimation { target: before; property: "opacity"; to: 0; duration: 900; easing.type: Easing.InOutQuad }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#26000000" }
                GradientStop { position: 0.2; color: "transparent" }
                GradientStop { position: 0.6; color: "transparent" }
                GradientStop { position: 1; color: "#40000000" }
            }
        }
        // Behind a conversation the painting steps back a little.
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.16 * scene.phase; visible: opacity > 0 }

        Home {
            id: home
            anchors.fill: parent
            backdrop: art
            area: scene.area
            compact: scene.narrow
            open: scene.empty && !scene.gallery
            composerRect: composer.box
            onSuggested: text => { composer.insert(text); composer.focusEditor() }
            onFolderAsked: App.pickFolder()
        }
        Messages {
            id: messages
            anchors.fill: parent
            backdrop: art
            chat: App.current
            area: Qt.rect(scene.area.x, scene.area.y, scene.area.width - (scene.inspector && !scene.narrow ? 392 : 0), scene.area.height)
            compact: scene.narrow
            open: !scene.empty
            topInset: toolbar.lowerEdge - scene.area.y + 8
            bottomInset: composer.occupied + 8
            sendFrom: composer.textPoint
        }
        Toolbar {
            id: toolbar
            anchors.fill: parent
            backdrop: art
            area: scene.area
            compact: scene.narrow
            chat: App.current
            home: scene.empty
            sidebarOpen: scene.sidebar
            inspectorOpen: scene.inspector
            inspectorReady: inspectorPane.ready
            onSidebarAsked: scene.sidebar = !scene.sidebar
            onFolderAsked: App.pickFolder()
            onPaletteAsked: scene.act("ara")
            onGalleryAsked: scene.act("tablo")
            onInspectorAsked: scene.act("degisiklik")
            onNewAsked: scene.act("yeni")
            onMoveAsked: win.startSystemMove()
            onZoomAsked: win.maximized = !win.maximized
        }
        Inspector {
            id: inspectorPane
            anchors.fill: parent
            backdrop: art
            area: Qt.rect(scene.area.x, toolbar.lowerEdge + 10, scene.area.width, scene.area.y + scene.area.height - toolbar.lowerEdge - 10)
            chat: App.current
            open: scene.inspector
            onDone: scene.inspector = false
        }
        Composer {
            id: composer
            anchors.fill: parent
            backdrop: art
            area: messages.area
            compact: scene.narrow
            phase: scene.phase
            centreY: scene.area.y + scene.area.height * 0.42
            dropping: drop.containsDrag
            onAttachAsked: dialog.running = true
            onPasteAsked: if (!picture.running) types.running = true
        }
        // A click beside the sidebar closes it when it lies over the conversation.
        MouseArea {
            anchors.fill: parent
            enabled: scene.narrow && scene.sidebar
            onClicked: scene.sidebar = false
        }
        Sidebar {
            id: sidebarPane
            x: 12 - 296 * (1 - scene.side)
            y: 12
            width: 272
            height: parent.height - 24
            visible: scene.side > 0.001
            enabled: scene.sidebar
            backdrop: art
            openness: scene.side
            windowActive: scene.Window.active
            onCloseAsked: win.closeAsked()
            onMinimizeAsked: win.minimized = true
            onZoomAsked: win.maximized = !win.maximized
            onMoveAsked: win.startSystemMove()
            onToggleAsked: scene.sidebar = false
            onGalleryAsked: scene.act("tablo")
            onSelected: {
                if (scene.narrow)
                    scene.sidebar = false;
                composer.focusEditor();
            }
        }
        Palette {
            id: palettePane
            anchors.fill: parent
            backdrop: art
            area: scene.area
            open: scene.palette
            onDone: scene.leaveOverlay()
            onAction: name => { scene.leaveOverlay(); scene.act(name) }
            onCommand: text => { scene.leaveOverlay(); composer.insert(text) }
        }
        Gallery {
            anchors.fill: parent
            backdrop: art
            area: scene.area
            open: scene.gallery
            onDone: scene.leaveOverlay()
        }
        DropArea {
            id: drop
            anchors.fill: parent
            onDropped: d => {
                const files = d.urls.map(String).filter(u => u.startsWith("file:///"));
                if (!files.length)
                    return;
                composer.attach(files.map(u => decodeURIComponent(u.slice(7))));
                d.acceptProposedAction();
            }
        }
        Shortcut { sequence: "Ctrl+N"; onActivated: scene.act("yeni") }
        Shortcut { sequence: "Ctrl+K"; onActivated: scene.palette ? scene.leaveOverlay() : scene.act("ara") }
        Shortcut { sequence: "Ctrl+B"; onActivated: scene.act("kenar") }
        Shortcut { sequence: "Ctrl+G"; onActivated: scene.gallery ? scene.leaveOverlay() : scene.act("tablo") }
        Shortcut { sequence: "Ctrl+I"; onActivated: scene.act("degisiklik") }
        Shortcut {
            sequence: "Escape"
            onActivated: {
                if (scene.palette || scene.gallery)
                    scene.leaveOverlay();
                else if (composer.menu)
                    composer.menu = "";
                else if (scene.inspector)
                    scene.inspector = false;
                else if (App.current?.busy)
                    App.current.stop();
            }
        }
    }
}
