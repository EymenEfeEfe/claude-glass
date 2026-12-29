import QtQuick
import ".."
import "../../common"

Column {
    id: root
    property string source
    spacing: 12
    function safe(value) {
        return value.replace(/</g,"&lt;").replace(/!\[/g,"[").replace(/!/g,"&#33;")
    }
    function colour(source) {
        function escape(s) { return s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;") }
        const pattern = /(\/\/[^\n]*|#[^\n]*)|("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|\b(\d+(?:\.\d+)?)\b|\b(if|else|for|while|return|const|let|var|function|def|class|import|from|true|false|null|new)\b/g
        let out = "", end = 0, m
        while ((m = pattern.exec(source)) !== null) {
            out += escape(source.slice(end,m.index)) + '<span style="color:' + (m[1] ? "#9aaba0" : m[2] ? "#e1bd9d" : m[3] ? "#b6cbe9" : "#d4b1dd") + '">' + escape(m[0]) + '</span>'
            end = pattern.lastIndex
        }
        return "<pre>" + out + escape(source.slice(end)) + "</pre>"
    }
    function update() {
        const parts = []
        let prose = [], code = [], fence = "", lang = ""
        function flush() {
            if (prose.join("").trim()) parts.push(["prose", prose.join("\n").replace(/^\n+|\n+$/g, ""), ""])
            prose = []
        }
        const lines = source.split("\n")
        for (let n = 0; n < lines.length; ++n) {
            const line = lines[n]
            const f = line.match(/^ {0,3}(`{3,}|~{3,})(.*)$/)
            if (fence) {
                if (f && f[1][0] === fence[0] && f[1].length >= fence.length && !f[2].trim()) {
                    parts.push(["finished", code.join("\n"), lang]); fence = ""; code = []
                } else code.push(line)
            } else if (f) { flush(); fence = f[1]; lang = f[2].trim() }
            else {
                if (line.includes("|") && /^\s*\|?\s*:?-{3,}:?\s*(?:\|\s*:?-{3,}:?\s*)*\|?\s*$/.test(lines[n+1] || "")) {
                    flush()
                    const cells = l => l.trim().replace(/^\||\|$/g,"").split("|").map(v => v.trim())
                    const rows = [cells(line)]
                    n++
                    while (n+1 < lines.length && lines[n+1].includes("|")) rows.push(cells(lines[++n]))
                    parts.push(["table", JSON.stringify(rows), ""])
                    continue
                }
                const h = line.match(/^(#{1,6})\s+(.*)$/)
                if (h) { flush(); parts.push(["h" + h[1].length, h[2], ""]) }
                else prose.push(line)
            }
        }
        if (fence) parts.push(["code", code.join("\n"), lang])
        flush()
        while (blocks.count > parts.length) blocks.remove(blocks.count-1)
        parts.forEach((p,i) => {
            const b = {kind:p[0], body:p[1], language:p[2]}
            if (i === blocks.count) blocks.append(b)
            else if (blocks.get(i).body !== b.body || blocks.get(i).kind !== b.kind || blocks.get(i).language !== b.language) blocks.set(i,b)
        })
    }
    onSourceChanged: update()
    ListModel { id: blocks }
    Repeater {
        model: blocks
        delegate: Rectangle {
            id: block
            required property string kind
            required property string body
            required property string language
            readonly property bool code: kind === "code" || kind === "finished"
            width: root.width
            height: content.height + (code ? 20 : 0)
            radius: 14
            color: code ? "#59000000" : "transparent"
            Column {
                id: content
                x: block.code ? 12 : 0
                y: block.code ? 10 : 0
                width: parent.width - 2*x
                Item {
                    visible: block.code
                    width: parent.width
                    height: visible ? 28 : 0
                    Text { text: block.language || I18n.t("Code"); textFormat: Text.PlainText; color: Theme.dim; font.family: Theme.ui; font.pixelSize: 12 }
                    Action { anchors.right: parent.right; y: -5; size: 26; symbol: reset.running ? "check" : "content_copy"; onClicked: { editor.selectAll(); editor.copy(); editor.deselect(); reset.restart() } }
                    Timer { id: reset; interval: 1500 }
                }
                Column {
                    width: parent.width
                    property var rows: { if (block.kind !== "table") return []; try { return JSON.parse(block.body) } catch (e) { return [] } }
                    Repeater {
                        model: parent.rows
                        delegate: Row {
                            id: tableRow
                            required property var modelData
                            required property int index
                            width: parent.width
                            Repeater {
                                model: tableRow.modelData
                                delegate: Rectangle {
                                    required property string modelData
                                    width: tableRow.width/tableRow.modelData.length
                                    height: implicitHeight
                                    implicitHeight: cell.height+12
                                    color: tableRow.index ? "transparent" : "#14ffffff"
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#1affffff" }
                                    EditText { id: cell; x: 6; y: 6; width: parent.width-12; textFormat: TextEdit.MarkdownText; text: root.safe(parent.modelData); font.weight: tableRow.index ? Font.Normal : Font.DemiBold; onLinkActivated: link => { if (/^https?:\/\//i.test(link)) Qt.openUrlExternally(link) } }
                                }
                            }
                        }
                    }
                }
                Flickable {
                    visible: block.kind !== "table"
                    width: parent.width
                    height: editor.height
                    contentWidth: editor.width
                    clip: true
                    EditText {
                        id: editor
                        width: block.code ? Math.max(parent.parent.width, implicitWidth) : content.width
                        wrapMode: block.code ? TextEdit.NoWrap : TextEdit.Wrap
                        readonly property bool highlight: block.kind === "finished" && block.body.split("\n").length <= 300
                        textFormat: highlight ? TextEdit.RichText : block.code ? TextEdit.PlainText : TextEdit.MarkdownText
                        text: highlight ? root.colour(block.body) : block.code ? block.body : root.safe(block.body)
                        font.family: block.code ? "JetBrainsMono Nerd Font" : block.kind === "h1" ? Theme.display : Theme.ui
                        font.pixelSize: block.code ? 13 : ({"h1":22,"h2":19,"h3":17})[block.kind] || 15
                        font.weight: block.kind.startsWith("h") ? Font.DemiBold : Font.Normal
                        onLinkActivated: link => { if (/^https?:\/\//i.test(link)) Qt.openUrlExternally(link) }
                    }
                }
            }
        }
    }
}
