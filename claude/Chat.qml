import QtQuick
import Quickshell
import Quickshell.Io

// One conversation with Claude Code. Runs `claude` in stream-json mode and turns what it says into
// a list of items for the screen. Nothing is allowed without a click: see answer().
Scope {
    id: chat
    property string sessionId: ""
    property string folder: ""
    property string title: ""
    property bool resumed: false          // continue sessionId instead of starting a new one
    property bool copy: false             // open elsewhere: continue in a copy
    property bool busy: false
    property string activity: ""          // "Düşünüyor", "Çalışıyor: ...", shown while busy
    property bool loading: false
    // Unsent text and files, kept by the composer. Not in a WeakMap there: Qt reads keys of it that
    // are already freed and crashes.
    property string draftText: ""
    property var draftFiles: []
    property bool stopping: false
    property real busySince: 0            // ms, start of the running turn
    onBusyChanged: if (busy) busySince = Date.now()
    // Files changed in this conversation, last changed first: path, name, adds, dels, changes (count),
    // diff (all changes one after the other, lines start with "+ " or "- ").
    readonly property ListModel touched: ListModel {}

    // Rows: kind "user" | "text" | "tool" | "note" | "error", text (Markdown for "text"), live (still
    // being written), and for tools: toolId, name, icon, title, detail, output, state "running" |
    // "done" | "failed", note (what a helper is doing). files: JSON list of attached paths.
    readonly property ListModel items: ListModel {}
    readonly property int count: items.count

    // What waits for the user, oldest first. `ask` is a permission, `question` a set of questions.
    property var waiting: []
    readonly property var ask: waiting.length && waiting[0].tool !== "AskUserQuestion" ? waiting[0] : null
    readonly property var question: waiting.length && waiting[0].tool === "AskUserQuestion" ? waiting[0] : null

    // ---- for the interface
    function send(text: string, files: var): void {
        text = text.trim();
        if (!text && !(files?.length))
            return;
        add({ kind: "user", text, files: JSON.stringify(files ?? []) });
        if (!title)
            title = (text || "Dosya").split("\n")[0].slice(0, 60);
        busy = true;
        activity = "Düşünüyor";
        if (files?.length)
            packer.createObject(chat, { words: text, command: ["python3", "-I", App.here + "/ekle.py", ...files] }).running = true;
        else
            say([{ type: "text", text }]);
    }
    function stop(): void {
        if (!busy)
            return;
        waiting.slice().forEach(w => reply(w.id, { behavior: "deny", message: "Kullanıcı durdurdu.", interrupt: true }));
        waiting = [];
        stopping = true;
        control({ subtype: "interrupt" });
        activity = "Durduruluyor";
    }
    // Permission: allow once, allow and stop asking for things like it, or refuse with a reason.
    function allow(always: bool): void {
        if (!ask)
            return;
        const w = ask;
        waiting = waiting.slice(1);
        const r = { behavior: "allow", updatedInput: w.input };
        if (always && w.suggestions.length)
            r.updatedPermissions = w.suggestions;
        reply(w.id, r);
    }
    function deny(reason: string): void {
        if (!waiting.length)
            return;
        const w = waiting[0];
        waiting = waiting.slice(1);
        reply(w.id, { behavior: "deny", message: reason || "Kullanıcı buna izin vermedi. Ne yapmak istediğini sor." });
    }
    // answers: { "question text": "label" } (several labels joined with ", ")
    function answer(answers: var): void {
        if (!question)
            return;
        const w = question;
        waiting = waiting.slice(1);
        reply(w.id, { behavior: "allow", updatedInput: Object.assign({}, w.input, { answers }) });
    }
    function setModel(value: string): void { App.model = value; if (cli.running) control({ subtype: "set_model", model: value }) }
    function setMode(value: string): void { App.mode = value; if (cli.running) control({ subtype: "set_permission_mode", mode: value }) }
    // Start early so the first answer comes sooner.
    function warm(): void { if (!cli.running) begin() }
    function loadPast(): void { loading = true; past.running = true }

    // ---- the program
    property int counter: 0
    property string lastError: ""
    property var queue: []                // lines for a program that is not ready yet
    property bool ready: false
    property string buffer: ""
    property int liveRow: -1
    property var streamed: ({})           // message ids that came in pieces
    property string messageId: ""

    function begin(): void {
        ready = false;
        lastError = "";
        cli.command = ["claude", "-p", "--input-format", "stream-json", "--output-format", "stream-json", "--verbose",
            "--include-partial-messages", "--permission-prompt-tool", "stdio", "--permission-mode", App.mode,
            ...(App.model !== "default" ? ["--model", App.model] : []),
            ...(resumed && sessionId ? ["--resume", sessionId] : []), ...(copy ? ["--fork-session"] : [])];
        cli.running = true;
        write({ type: "control_request", request_id: "start", request: { subtype: "initialize", hooks: null } });
    }
    function write(o: var): void { cli.write(JSON.stringify(o) + "\n") }
    function control(request: var): void { write({ type: "control_request", request_id: "k" + (++counter), request }) }
    function reply(id: string, response: var): void { write({ type: "control_response", response: { subtype: "success", request_id: id, response } }) }
    function say(content: var): void {
        const line = { type: "user", message: { role: "user", content } };
        if (!cli.running)
            begin();
        if (ready)
            write(line);
        else
            queue = [...queue, line];
    }
    Component {
        id: packer
        Process {
            id: pack
            property string words
            stdout: StdioCollector {
                onStreamFinished: {
                    let blocks = [];
                    try { blocks = JSON.parse(text) } catch (e) {}
                    if (pack.words)
                        blocks.push({ type: "text", text: pack.words });
                    chat.say(blocks);
                    pack.destroy();
                }
            }
        }
    }
    Process {
        id: cli
        workingDirectory: chat.folder || App.home
        stdinEnabled: true
        // Unset, so it also works when the app was started from inside Claude Code.
        environment: ({ CLAUDECODE: null, CLAUDE_CODE_ENTRYPOINT: null, CLAUDE_CODE_SSE_PORT: null })
        stdout: SplitParser {
            onRead: line => {
                let o;
                try { o = JSON.parse(line) } catch (e) { return }
                chat.take(o);
            }
        }
        stderr: SplitParser { onRead: line => { if (line.trim()) chat.lastError = line.trim() } }
        onExited: code => {
            const worked = chat.busy;
            chat.settle();
            chat.waiting = [];
            chat.ready = false;
            if (chat.sessionId)
                chat.resumed = true;
            if (worked)
                chat.add({ kind: "error", text: chat.lastError || "Claude beklenmedik şekilde kapandı (kod " + code + "). Tekrar yazınca kaldığı yerden devam eder." });
            chat.busy = false;
            chat.stopping = false;
            chat.activity = "";
        }
    }
    Process {
        id: past
        command: ["python3", "-I", App.here + "/gecmis.py", chat.sessionId]
        stdout: StdioCollector {
            onStreamFinished: {
                try { JSON.parse(text).forEach(o => chat.take(o)) } catch (e) {}
                for (let i = 0; i < chat.items.count; ++i)
                    if (chat.items.get(i).state === "running")
                        chat.items.setProperty(i, "state", "done");
                if (chat.copy)
                    chat.add({ kind: "note", text: "Bu sohbet başka bir pencerede açık. Buradan yazarsan bir kopyasından devam eder." });
                chat.loading = false;
            }
        }
    }

    // ---- what it says
    function add(row: var): int {
        items.append(Object.assign({ kind: "note", text: "", live: false, files: "[]", toolId: "", name: "", icon: "", title: "", detail: "", output: "", state: "", note: "" }, row));
        return items.count - 1;
    }
    property var counted: ({})
    function touch(id: string, name: string, i: var): void {
        const path = String(i.file_path ?? i.notebook_path ?? "");
        if (!path || counted[id] || !["Write", "Edit", "NotebookEdit"].includes(name))
            return;
        counted[id] = true;
        const lines = s => { s = String(s ?? ""); return s ? s.replace(/\n$/, "").split("\n") : [] };
        const out = name === "Edit" ? lines(i.old_string) : [], into = lines(name === "Edit" ? i.new_string : i.content ?? i.new_source);
        const diff = out.map(l => "- " + l).concat(into.map(l => "+ " + l)).join("\n").slice(0, 20000);
        let at = 0;
        while (at < touched.count && touched.get(at).path !== path)
            ++at;
        const old = at < touched.count ? touched.get(at) : null;
        const row = { path, name: App.baseName(path), adds: (old?.adds ?? 0) + into.length, dels: (old?.dels ?? 0) + out.length, changes: (old?.changes ?? 0) + 1, diff: old ? old.diff + "\n\n" + diff : diff };
        if (old)
            touched.remove(at);
        touched.insert(0, row);
    }
    function toolRow(id: string): int {
        for (let i = items.count - 1; i >= 0; --i)
            if (items.get(i).toolId === id)
                return i;
        return -1;
    }
    Timer { id: pen; interval: 33; onTriggered: chat.flush() }
    function flush(): void {
        pen.stop();
        if (buffer && liveRow >= 0)
            items.setProperty(liveRow, "text", items.get(liveRow).text + buffer);
        buffer = "";
    }
    // Close whatever was still being written.
    function settle(): void {
        flush();
        if (liveRow >= 0)
            items.setProperty(liveRow, "live", false);
        liveRow = -1;
    }
    property var inputs: ({})             // of tools that are still running
    function useTool(b: var): void {
        inputs[b.id] = b.input ?? {};
        const d = describe(b.name, b.input ?? {});
        const i = toolRow(b.id);
        if (i < 0)
            add(Object.assign({ kind: "tool", toolId: b.id, name: b.name, state: "running" }, d));
        else
            Object.keys(d).forEach(k => items.setProperty(i, k, d[k]));
        if (!stopping && !loading)
            activity = d.title;
    }
    function take(o: var): void {
        switch (o.type) {
        case "control_response":
            if (o.response.request_id === "start") {
                App.learn(o.response.response ?? {});
                ready = true;
                queue.forEach(write);
                queue = [];
            } else if (o.response.subtype === "error") {
                add({ kind: "error", text: String(o.response.error ?? "İstek kabul edilmedi") });
            }
            break;
        case "control_request":
            request(o);
            break;
        case "control_cancel_request":
            waiting = waiting.filter(w => w.id !== o.request_id);
            break;
        case "system":
            if (o.subtype === "init") {
                if (o.session_id && o.session_id !== sessionId) {
                    sessionId = o.session_id;
                    copy = false;
                }
            } else if (o.subtype === "status" && o.status === "compacting") {
                activity = "Sohbeti özetliyor";
            } else if (o.subtype === "compact_boundary") {
                add({ kind: "note", text: "Sohbet uzadığı için eski kısmı özetlendi." });
            }
            break;
        case "rate_limit_event":
            App.limits(o.rate_limit_info ?? {});
            break;
        case "stream_event":
            if (!o.parent_tool_use_id)
                piece(o.event);
            break;
        case "assistant":
            if (o.parent_tool_use_id) {
                const i = toolRow(o.parent_tool_use_id);
                const t = (o.message.content ?? []).find(b => b.type === "tool_use");
                if (i >= 0 && t)
                    items.setProperty(i, "note", describe(t.name, t.input ?? {}).title);
                break;
            }
            for (const b of o.message.content ?? []) {
                if (b.type === "tool_use")
                    useTool(b);
                else if (b.type === "text" && b.text.trim() && !streamed[o.message.id])
                    add({ kind: o.error ? "error" : "text", text: b.text });
            }
            break;
        case "user":
            if (o.parent_tool_use_id)
                break;
            for (const b of Array.isArray(o.message.content) ? o.message.content : []) {
                if (b.type === "tool_result") {
                    const i = toolRow(b.tool_use_id);
                    if (i < 0)
                        continue;
                    const text = typeof b.content === "string" ? b.content : (b.content ?? []).map(x => x.text ?? "[resim]").join("\n");
                    items.setProperty(i, "output", text.slice(0, 6000));
                    items.setProperty(i, "state", b.is_error ? "failed" : "done");
                    if (!b.is_error)
                        touch(b.tool_use_id, items.get(i).name, inputs[b.tool_use_id] ?? {});
                    delete inputs[b.tool_use_id];
                    items.setProperty(i, "note", "");
                    if (!stopping && !loading)
                        activity = "Düşünüyor";
                } else if (b.type === "text" && loading) {
                    add({ kind: "user", text: b.text });
                }
            }
            break;
        case "result":
            settle();
            if (stopping)
                add({ kind: "note", text: "Durduruldu." });
            else if (o.subtype !== "success")
                add({ kind: "error", text: o.result || (o.errors ?? []).join("\n") || "Bir hata oldu: " + o.subtype });
            for (let i = items.count - 1; i >= 0 && items.get(i).kind !== "user"; --i)
                if (items.get(i).state === "running")
                    items.setProperty(i, "state", "failed");
            busy = false;
            activity = "";
            App.refresh();
            if (!stopping)
                App.attention("Claude bitirdi", title);
            stopping = false;
            // Worked in the background: it can be opened again from the list.
            if (App.current !== chat)
                Qt.callLater(App.leave, chat);
            break;
        }
    }
    function piece(e: var): void {
        switch (e.type) {
        case "message_start":
            messageId = e.message.id;
            streamed[messageId] = true;
            break;
        case "content_block_start":
            settle();
            if (e.content_block.type === "text")
                liveRow = add({ kind: "text", text: e.content_block.text ?? "", live: true });
            else if (e.content_block.type === "tool_use")
                useTool(e.content_block);
            else
                activity = "Düşünüyor";
            break;
        case "content_block_delta":
            if (e.delta.type === "text_delta") {
                activity = "Yazıyor";
                buffer += e.delta.text;
                if (!pen.running)
                    pen.start();
            }
            break;
        case "content_block_stop":
            settle();
            break;
        }
    }
    function request(o: var): void {
        const r = o.request;
        if (r.subtype !== "can_use_tool") {
            write({ type: "control_response", response: { subtype: "error", request_id: o.request_id, error: "not supported" } });
            return;
        }
        const d = describe(r.tool_name, r.input ?? {});
        waiting = [...waiting, {
            id: o.request_id, tool: r.tool_name, input: r.input ?? {}, icon: d.icon, title: d.title,
            detail: r.tool_name === "ExitPlanMode" ? String(r.input?.plan ?? "") : d.detail || JSON.stringify(r.input ?? {}, null, 2),
            markdown: r.tool_name === "ExitPlanMode",
            why: r.decision_reason ?? r.description ?? "",
            suggestions: r.permission_suggestions ?? [],
            questions: r.input?.questions ?? []
        }];
        App.attention(r.tool_name === "AskUserQuestion" ? "Claude bir şey soruyor" : "Claude izin istiyor", d.title);
    }
    function describe(name: string, i: var): var {
        const file = p => App.baseName(p);
        const cut = (s, n) => { s = String(s ?? "").replace(/\s+/g, " ").trim(); return s.length > n ? s.slice(0, n - 1) + "…" : s };
        switch (name) {
        case "Bash": return { icon: "terminal", title: cut(i.description || i.command || "Komut", 90), detail: String(i.command ?? "") };
        case "PowerShell": return { icon: "terminal", title: cut(i.description || i.command || "Komut", 90), detail: String(i.command ?? "") };
        case "Read": return { icon: "description", title: "Okuyor: " + file(i.file_path), detail: String(i.file_path ?? "") };
        case "Write": return { icon: "note_add", title: "Yazıyor: " + file(i.file_path), detail: String(i.file_path ?? "") + "\n\n" + String(i.content ?? "").slice(0, 6000) };
        case "Edit": return { icon: "edit", title: "Düzenliyor: " + file(i.file_path), detail: String(i.file_path ?? "") + "\n\n" + String(i.old_string ?? "").slice(0, 3000).split("\n").map(l => "- " + l).join("\n") + "\n" + String(i.new_string ?? "").slice(0, 3000).split("\n").map(l => "+ " + l).join("\n") };
        case "NotebookEdit": return { icon: "edit", title: "Düzenliyor: " + file(i.notebook_path), detail: String(i.new_source ?? "").slice(0, 6000) };
        case "Glob": case "Grep": return { icon: "search", title: "Arıyor: " + cut(i.pattern, 70), detail: String(i.path ?? "") };
        case "WebSearch": return { icon: "travel_explore", title: "Webde arıyor: " + cut(i.query, 70), detail: String(i.query ?? "") };
        case "WebFetch": return { icon: "public", title: "Sayfa okuyor: " + cut(String(i.url ?? "").replace(/^https?:\/\//, ""), 70), detail: String(i.url ?? "") };
        case "Task": case "Agent": return { icon: "smart_toy", title: "Yardımcı: " + cut(i.description, 70), detail: String(i.prompt ?? "").slice(0, 4000) };
        case "Skill": return { icon: "auto_awesome", title: "Beceri: " + cut(i.skill, 60), detail: String(i.args ?? "") };
        case "AskUserQuestion": return { icon: "help", title: cut(i.questions?.[0]?.question ?? "Soru", 90), detail: "" };
        case "ExitPlanMode": return { icon: "checklist", title: "Plan hazır", detail: String(i.plan ?? "") };
        case "TodoWrite": case "TaskCreate": case "TaskUpdate": case "TaskList": return { icon: "checklist", title: "Yapılacaklar: " + cut(i.subject ?? "", 60), detail: "" };
        }
        const m = name.match(/^mcp__(.+?)__(.+)$/);
        return { icon: m ? "extension" : "build", title: m ? m[1].replace(/_/g, " ") + ": " + m[2].replace(/_/g, " ") : name, detail: Object.keys(i).length ? JSON.stringify(i, null, 2).slice(0, 4000) : "" };
    }
}
