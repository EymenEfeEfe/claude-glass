import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "../common"
import "../glass"
import "frame"
import "messages"
import "home"
import "composer"
import "tools"

// The window: the painting, and the glass pieces that float over it. Every piece fills the window
// and places itself in window coordinates inside `area`, so glass and painting always line up.
FloatingWindow {
    id: win
    title: "Fresco"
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
        function language(code: string): void { if (I18n.languages.includes(code)) App.language = code }
        // For key bindings: new, folder, gallery, stop, sidebar, search
        function act(name: string): void { scene.act(name) }
    }
    Connections {
        target: App
        function onFolderWanted() { desk.item?.pickFolder(App.folder) }
        function onAnyBusyChanged() {
            if (!win.visible && !App.anyBusy)
                Qt.quit();
        }
        function onAttention(title, text) {
            if (!scene.Window.active)
                desk.item?.message(title, text);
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

    // Dialogs, clipboard and messages come from the system the app runs on.
    Loader {
        id: desk
        source: Quickshell.env("FRESCO_HOST") ? "system/Host.qml" : "system/Linux.qml"
    }
    Connections {
        target: desk.item
        function onFilesPicked(paths) { composer.attach(paths) }
        function onFolderPicked(path) { App.folderPicked(path) }
        function onNoPicture() { composer.paste() }
    }

    Item {
        id: scene
        anchors.fill: parent
        readonly property bool narrow: width < 900
        readonly property bool empty: !App.current?.count && !App.current?.loading
        property bool sidebar: !narrow
        property bool inspector: false
        property bool paletteOpen: false
        property bool gallery: false
        onNarrowChanged: sidebar = !narrow
        Window.onActiveChanged: if (Window.active && !paletteOpen && !gallery) composer.focusEditor()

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
            case "new": App.newChat(); composer.focusEditor(); break;
            case "folder": App.pickFolder(); break;
            case "gallery": paletteOpen = false; gallery = true; break;
            case "changes": if (inspectorPane.ready) inspector = !inspector; break;
            case "stop": App.current?.stop(); break;
            case "sidebar": sidebar = !sidebar; break;
            case "search":
                gallery = false;
                if (palettePane.ready) {
                    paletteOpen = true;
                } else {
                    sidebar = true;
                    sidebarPane.search();
                }
                break;
            }
        }
        function leaveOverlay(): void {
            paletteOpen = false;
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
            source: App.fileUrl(App.paintingPath)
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
            onPaletteAsked: scene.act("search")
            onGalleryAsked: scene.act("gallery")
            onInspectorAsked: scene.act("changes")
            onNewAsked: scene.act("new")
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
            onAttachAsked: desk.item?.pickFiles()
            onPasteAsked: desk.item?.takePicture(App.home + "/.cache/fresco/" + Date.now() + ".png")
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
            onGalleryAsked: scene.act("gallery")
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
            open: scene.paletteOpen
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
                composer.attach(files.map(App.localPath));
                d.acceptProposedAction();
            }
        }
        Shortcut { sequence: "Ctrl+N"; onActivated: scene.act("new") }
        Shortcut { sequence: "Ctrl+K"; onActivated: scene.paletteOpen ? scene.leaveOverlay() : scene.act("search") }
        Shortcut { sequence: "Ctrl+B"; onActivated: scene.act("sidebar") }
        Shortcut { sequence: "Ctrl+G"; onActivated: scene.gallery ? scene.leaveOverlay() : scene.act("gallery") }
        Shortcut { sequence: "Ctrl+I"; onActivated: scene.act("changes") }
        Shortcut {
            sequence: "Escape"
            onActivated: {
                if (scene.paletteOpen || scene.gallery)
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
