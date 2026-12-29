#!/usr/bin/env python3
# Prints the saved conversations as JSON, newest first: id, title, folder, time (ms), live (open in another program).
import glob, json, os, sys

sys.stdout.reconfigure(encoding="utf-8")

HOME = os.path.expanduser("~")
LIMIT = 60

def tail(path, size):
    with open(path, "rb") as f:
        f.seek(0, 2)
        end = f.tell()
        f.seek(max(0, end - size))
        lines = f.read().split(b"\n")
    return lines[1:] if end > size else lines

def words(content):
    if isinstance(content, str):
        return content
    return " ".join(b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text")

def first_words(path):
    with open(path, "rb") as f:
        for _, line in zip(range(400), f):
            if b'"type":"user"' not in line or len(line) > 400000:
                continue
            try:
                o = json.loads(line)
            except ValueError:
                continue
            if o.get("type") != "user" or o.get("isMeta") or o.get("isSidechain"):
                continue
            text = words(o["message"].get("content", "")).strip()
            if text and not text.startswith("<"):
                return text.split("\n")[0][:80]
    return ""

def start_folder(path):
    # Where it was started: a conversation can only be continued from there.
    with open(path, "rb") as f:
        for _, line in zip(range(400), f):
            if b'"cwd"' in line and len(line) < 400000:
                try:
                    return json.loads(line).get("cwd", "")
                except ValueError:
                    pass
    return ""

def alive(pid):
    if os.name != "nt":
        os.kill(pid, 0)
        return True
    # os.kill(pid, 0) would send Ctrl+C there.
    import ctypes
    kernel = ctypes.windll.kernel32
    kernel.OpenProcess.restype = ctypes.c_void_p
    handle = kernel.OpenProcess(0x1000, False, pid)
    if not handle:
        return False
    code = ctypes.c_ulong()
    kernel.GetExitCodeProcess(ctypes.c_void_p(handle), ctypes.byref(code))
    kernel.CloseHandle(ctypes.c_void_p(handle))
    return code.value == 259  # STILL_ACTIVE

def running():
    ids = set()
    for p in glob.glob(HOME + "/.claude/sessions/*.json"):
        try:
            with open(p, encoding="utf-8") as f:
                d = json.load(f)
            if alive(int(d["pid"])):
                ids.add(d["sessionId"])
        except (OSError, ValueError, KeyError):
            pass
    return ids

live = running()
files = sorted(glob.glob(HOME + "/.claude/projects/*/*.jsonl"), key=os.path.getmtime, reverse=True)
out = []
for path in files:
    if len(out) >= LIMIT:
        break
    title = folder = ""
    moved = talk = False
    try:
        # The title is repeated now and then; a long tool output can push it far from the end.
        for size in (400_000, 6_000_000, 30_000_000):
            for line in reversed(tail(path, size)):
                if not title and b'"ai-title"' in line[:200]:
                    title = json.loads(line).get("aiTitle", "")
                elif not title and b'"custom-title"' in line[:200]:
                    title = json.loads(line).get("customTitle", "")
                elif b'"continued-in"' in line[:400] and json.loads(line).get("type") == "continued-in":
                    moved = True
                    break
                if (not folder or not talk) and b'"cwd"' in line:
                    o = json.loads(line)
                    folder = folder or o.get("cwd", "")
                    talk = talk or o.get("type") in ("user", "assistant")
                if title and folder and talk:
                    break
            if moved or (title and talk) or os.path.getsize(path) <= size:
                break
        if moved or not talk:
            continue
        title = title or first_words(path)
        folder = start_folder(path) or folder
    except (OSError, ValueError):
        continue
    if title:
        name = os.path.basename(path)[:-6]
        out.append({"id": name, "title": title, "folder": (folder or HOME).replace("\\", "/"), "time": int(os.path.getmtime(path) * 1000), "live": name in live})
json.dump(out, sys.stdout, ensure_ascii=False)
