#!/usr/bin/env python3
# Prints the last messages of one conversation as raw JSON lines (user and assistant rows only).
import glob, json, os, sys

sys.stdout.reconfigure(encoding="utf-8")

path = next(iter(glob.glob(os.path.expanduser("~/.claude/projects/*/") + os.path.basename(sys.argv[1]) + ".jsonl")), None)
rows = []
if path:
    with open(path, "rb") as f:
        f.seek(0, 2)
        end = f.tell()
        size = min(end, 12_000_000)
        f.seek(end - size)
        lines = f.read().split(b"\n")
    if end > size:
        lines = lines[1:]
    for line in reversed(lines):
        if b'"message"' not in line:
            continue
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if o.get("type") not in ("user", "assistant") or o.get("isMeta") or o.get("isSidechain") or o.get("isCompactSummary"):
            continue
        content = o["message"].get("content", "")
        if isinstance(content, str):
            content = [{"type": "text", "text": content}]
        slim = []
        for b in content:
            t = b.get("type")
            if t == "text":
                if o["type"] == "user" and b["text"].lstrip().startswith(("<system-reminder", "<local-command", "<command-", "<task-notification", "Caveat:", "[SYSTEM NOTIFICATION", "[Request interrupted")):
                    continue
                slim.append({"type": "text", "text": b["text"][:60000]})
            elif t == "tool_use":
                slim.append({"type": t, "id": b["id"], "name": b["name"], "input": {k: (v[:4000] if isinstance(v, str) else v) for k, v in b.get("input", {}).items()}})
            elif t == "tool_result":
                c = b.get("content", "")
                if not isinstance(c, str):
                    c = "\n".join(x.get("text", "[resim]") for x in c if isinstance(x, dict))
                slim.append({"type": t, "tool_use_id": b["tool_use_id"], "content": c[:4000], "is_error": bool(b.get("is_error"))})
            elif t == "image":
                slim.append({"type": "text", "text": "[resim]"})
        if slim:
            rows.append({"type": o["type"], "message": {"id": o["message"].get("id", ""), "content": slim}})
        if len(rows) >= 260:
            break
rows.reverse()
json.dump(rows, sys.stdout, ensure_ascii=False)
