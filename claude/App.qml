pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The app's state: the open conversation, the saved ones, usage and settings.
Singleton {
    id: root
    readonly property string home: slashes(Quickshell.env("HOME"))
    readonly property string here: Quickshell.shellPath("claude")
    readonly property string user: { const u = Quickshell.env("USER") || ""; return u.charAt(0).toUpperCase() + u.slice(1) }

    property var current: null            // the Chat on screen, never null once the app is up
    property var open: []                 // every living Chat; the ones working in the background too
    property var saved: []                // [{id, title, folder, time, live}], newest first
    readonly property bool anyBusy: open.some(c => c.busy)

    // Used share of the plan, 0..1, or -1 while unknown; resets are in ms.
    property real fiveHour: -1
    property real sevenDay: -1
    property real fiveHourReset: 0
    property real sevenDayReset: 0
    property string plan: ""
    property var commands: []             // [{name, description, hint}] slash commands, from Claude

    property var models: [
        { value: "default", name: "Varsayılan", description: "Önerilen model" },
        { value: "opus", name: "Opus", description: "Zor işler için" },
        { value: "sonnet", name: "Sonnet", description: "Günlük işler için" },
        { value: "haiku", name: "Haiku", description: "En hızlısı" }]
    readonly property var modes: [
        { value: "default", name: "Sor", icon: "back_hand", description: "Dosya yazmadan ve komut çalıştırmadan önce sorar" },
        { value: "acceptEdits", name: "Düzenlemeleri kabul et", icon: "edit", description: "Dosyaları sormadan düzenler, komutları sorar" },
        { value: "plan", name: "Plan", icon: "checklist", description: "Sadece okur ve plan çıkarır" },
        { value: "auto", name: "Otomatik", icon: "bolt", description: "Güvenli gördüğünü sormadan yapar" }]
    readonly property var paintings: [
        { file: "atina-okulu.jpg", name: "Atina Okulu", artist: "Raffaello, 1511" },
        { file: "kanada-dugun.jpg", name: "Kana'da Düğün", artist: "Veronese, 1563" },
        { file: "babil-kulesi.jpg", name: "Babil Kulesi", artist: "Bruegel, 1563" },
        { file: "karda-avcilar.jpg", name: "Karda Avcılar", artist: "Bruegel, 1565" }]

    property alias model: memory.model
    property alias mode: memory.mode
    property alias folder: memory.folder
    property alias paintingIndex: memory.painting
    readonly property var painting: paintings[Math.max(0, Math.min(paintings.length - 1, paintingIndex))]
    readonly property string paintingPath: here + "/tablolar/" + painting.file
    FileView {
        path: Quickshell.statePath("ayar.json")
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
        if (!chat || chat.busy)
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
        const chat = maker.createObject(root, { folder: entry.folder, title: entry.title, sessionId: entry.id, resumed: true, copy: entry.live });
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
    function shortPath(path: string): string { return path === home ? "Ev" : path.startsWith(home + "/") ? "~" + path.slice(home.length) : path }

    function refresh(): void { lister.running = true }
    Process {
        id: lister
        command: ["python3", "-I", root.here + "/oturumlar.py"]
        stdout: StdioCollector { onStreamFinished: { try { root.saved = JSON.parse(text) } catch (e) {} } }
    }
    function learn(info: var): void {
        if (info.commands?.length)
            commands = info.commands.map(c => ({ name: c.name, description: c.description ?? "", hint: c.argumentHint ?? "" }));
        plan = (info.account?.subscriptionType ?? "").replace(/^Claude /, "");
        if (info.models?.length)
            models = info.models.map(m => ({ value: m.value, name: m.value === "default" ? "Varsayılan" : m.displayName, description: m.description }));
    }
    function limits(info: var): void {
        const w = info.unifiedWindows ?? {};
        if (w.five_hour) { fiveHour = w.five_hour.utilization ?? -1; fiveHourReset = (w.five_hour.resetsAt ?? 0) * 1000 }
        if (w.seven_day) { sevenDay = w.seven_day.utilization ?? -1; sevenDayReset = (w.seven_day.resetsAt ?? 0) * 1000 }
        memory.usage = [fiveHour, fiveHourReset, sevenDay, sevenDayReset];
    }
    Component.onCompleted: { refresh(); newChat() }
}
