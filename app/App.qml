pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The app's state: the open conversation, the saved ones, usage and settings.
Singleton {
    id: root
    readonly property string home: slashes(Quickshell.env("HOME"))
    readonly property string here: Quickshell.shellPath("app")
    readonly property string user: { const u = Quickshell.env("USER") || ""; return u.charAt(0).toUpperCase() + u.slice(1) }

    readonly property string logoPath: home + "/.config/fresco/logo.png"
    property bool hasLogo: false
    Process {
        command: ["python3", "-I", "-c", "import os, sys; sys.exit(0 if os.path.isfile(sys.argv[1]) else 1)", root.logoPath]
        running: true
        onExited: code => root.hasLogo = code === 0
    }
    property var current: null            // the Chat on screen, never null once the app is up
    property var open: []                 // every living Chat; the ones working in the background too
    property var saved: []                // [{id, title, folder, time, live}], newest first
    readonly property bool anyBusy: open.some(c => c.busy || c.tasks.length > 0)

    // Used share of the plan, 0..1, or -1 while unknown; resets are in ms.
    property real fiveHour: -1
    property real sevenDay: -1
    property real fiveHourReset: 0
    property real sevenDayReset: 0
    property string plan: ""
    property var commands: []             // [{name, description, hint}] slash commands, from Claude

    property var reportedModels: []
    readonly property var models: reportedModels.length ? reportedModels.map(m => ({
        value: m.value, name: m.value === "default" ? I18n.t("Default") : m.displayName, description: m.description
    })) : [
        { value: "default", name: I18n.t("Default"), description: I18n.t("Recommended model") },
        { value: "opus", name: "Opus", description: I18n.t("For complex tasks") },
        { value: "sonnet", name: "Sonnet", description: I18n.t("For everyday tasks") },
        { value: "haiku", name: "Haiku", description: I18n.t("Fastest") }]
    readonly property var modes: [
        { value: "default", name: I18n.t("Ask"), icon: "back_hand", description: I18n.t("Ask before writing files or running commands") },
        { value: "acceptEdits", name: I18n.t("Accept edits"), icon: "edit", description: I18n.t("Edit files without asking, ask before commands") },
        { value: "plan", name: I18n.t("Plan"), icon: "checklist", description: I18n.t("Read and plan only") },
        { value: "auto", name: I18n.t("Auto"), icon: "bolt", description: I18n.t("Do what looks safe without asking") }]
    readonly property var paintings: [
        { file: "school-of-athens.jpg", name: I18n.t("The School of Athens"), artist: "Raffaello, 1511" },
        { file: "wedding-at-cana.jpg", name: I18n.t("The Wedding at Cana"), artist: "Veronese, 1563" },
        { file: "tower-of-babel.jpg", name: I18n.t("The Tower of Babel"), artist: "Bruegel, 1563" },
        { file: "hunters-in-the-snow.jpg", name: I18n.t("Hunters in the Snow"), artist: "Bruegel, 1565" }]

    property alias language: memory.language
    property alias model: memory.model
    property alias mode: memory.mode
    property alias folder: memory.folder
    property alias paintingIndex: memory.painting
    readonly property var painting: paintings[Math.max(0, Math.min(paintings.length - 1, paintingIndex))]
    readonly property string paintingPath: here + "/paintings/" + painting.file
    FileView {
        path: Quickshell.statePath("settings.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        // The first conversation is made before the settings are read.
        onLoaded: {
            if (root.current && !root.current.count)
                root.current.folder = memory.folder;
            const [five, fiveEnd, seven, sevenEnd] = memory.usage;
            if (sevenEnd === undefined || root.sevenDayReset)
                return;
            root.fiveHour = fiveEnd > Date.now() ? five : 0;
            root.fiveHourReset = fiveEnd;
            root.sevenDay = sevenEnd > Date.now() ? seven : 0;
            root.sevenDayReset = sevenEnd;
        }
        JsonAdapter {
            id: memory
            property string language: ""
            property string model: "default"
            property string mode: "default"
            property string folder: root.home
            property int painting: 0
            // Last known usage, so the gauges are not empty after a start.
            property var usage: []
        }
    }

    // Shown to the user when the window is not in front.
    signal attention(string title, string text)

    Component { id: maker; Chat {} }
    function leave(chat: var): void {
        if (!chat || chat.busy || chat.tasks.length)
            return;
        open = open.filter(c => c !== chat);
        chat.destroy();
    }
    function show(chat: var): void {
        const before = current;
        current = chat;
        if (before !== chat)
            leave(before);
    }
    function newChat(): void {
        if (current && !current.count && !current.busy) {
            current.folder = folder;
            return;
        }
        const chat = maker.createObject(root, { folder });
        open = [...open, chat];
        show(chat);
    }
    function openSaved(entry: var): void {
        const there = open.find(c => c.sessionId === entry.id);
        if (there) {
            show(there);
            return;
        }
        const chat = maker.createObject(root, { folder: entry.folder, customTitle: entry.title, sessionId: entry.id, resumed: true, copy: entry.live });
        open = [...open, chat];
        show(chat);
        chat.loadPast();
    }
    signal folderWanted()                 // Main opens the dialog of the system
    function pickFolder(): void { folderWanted() }
    function folderPicked(path: string): void {
        if (!path)
            return;
        folder = slashes(path);
        newChat();
    }
    // Paths are kept with forward slashes on every system.
    function slashes(path: var): string { return String(path ?? "").replace(/\\/g, "/") }
    function baseName(path: var): string { return slashes(path).split("/").pop() }
    function fileUrl(path: var): string {
        const p = slashes(path);
        if (!p)
            return "";
        // "C:" has to stay as it is, everything else is encoded.
        return (p.startsWith("/") ? "file://" : "file:///") + p.split("/").map((part, i) => i === 0 && /^[A-Za-z]:$/.test(part) ? part : encodeURIComponent(part)).join("/");
    }
    function localPath(url: string): string { return decodeURIComponent(url.slice(7)).replace(/^\/([A-Za-z]:)/, "$1") }
    function shortPath(path: string): string { return path === home ? I18n.t("Home") : path.startsWith(home + "/") ? "~" + path.slice(home.length) : path }

    function refresh(): void { lister.running = true }
    Process {
        id: lister
        command: ["python3", "-I", root.here + "/sessions.py"]
        stdout: StdioCollector { onStreamFinished: { try { root.saved = JSON.parse(text) } catch (e) {} } }
    }
    function learn(info: var): void {
        if (info.commands?.length)
            commands = info.commands.map(c => ({ name: c.name, description: c.description ?? "", hint: c.argumentHint ?? "" }));
        plan = (info.account?.subscriptionType ?? "").replace(/^Claude /, "");
        if (info.models?.length)
            reportedModels = info.models;
    }
    function limits(info: var): void {
        const w = info.unifiedWindows ?? {};
        if (w.five_hour) { fiveHour = w.five_hour.utilization ?? -1; fiveHourReset = (w.five_hour.resetsAt ?? 0) * 1000 }
        if (w.seven_day) { sevenDay = w.seven_day.utilization ?? -1; sevenDayReset = (w.seven_day.resetsAt ?? 0) * 1000 }
        memory.usage = [fiveHour, fiveHourReset, sevenDay, sevenDayReset];
    }
    Component.onCompleted: { refresh(); newChat() }
}
