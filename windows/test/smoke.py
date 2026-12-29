"""Starts the real interface with a pretend Claude, uses it and takes pictures.
smoke.py DIRECTORY            the whole tour
smoke.py DIRECTORY --real   only: does the installed Claude Code answer?"""
import json
import os
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = Path(sys.argv[1]).resolve()
REAL = "--real" in sys.argv
OUT.mkdir(parents=True, exist_ok=True)
home = Path(tempfile.mkdtemp(prefix="fresco-"))
if not REAL:
    os.environ.update(HOME=str(home), USERPROFILE=str(home), FRESCO_CLAUDE=str(HERE / "fake_claude.py"))
os.environ.update(LOCALAPPDATA=str(home / "state"), XDG_STATE_HOME=str(home / "state"))
chats = home / ".claude/projects/-demo"
chats.mkdir(parents=True)
for n, title in enumerate(["Portfolio website", "Snake game", "Poetry homework"]):
    rows = [{"type": "user", "cwd": f"C:\\Projects\\work{n}", "message": {"role": "user", "content": title}}, {"type": "ai-title", "aiTitle": title}]
    (chats / f"old-{n}.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows), "utf-8")

sys.path.insert(0, str(HERE.parent))
from PySide6.QtCore import QPointF, QLocale, QCoreApplication, QEvent, Qt, QUrl, qInstallMessageHandler  # noqa: E402
from PySide6.QtGui import QImage, QKeyEvent  # noqa: E402
from PySide6.QtQml import QQmlComponent  # noqa: E402
from PySide6.QtQuick import QQuickItem, QQuickWindow  # noqa: E402,F401  so that windows arrive as what they are
from PySide6.QtTest import QTest
from PySide6.QtWidgets import QApplication  # noqa: E402

import fresco  # noqa: E402

problems = []


def listen(kind, context, text):
    print("  qt:", text, flush=True)
    if any(w in text for w in ("Error", "Unable to assign", "Cannot", "is not a type", "not installed", "Failed", "Binding loop")) and ".face" not in text:
        problems.append(text)


def check(name, ok, more=""):
    print("OK  " if ok else "BAD ", name, more, flush=True)
    if not ok:
        problems.append(name)


def wait(test, seconds=20):
    end = time.time() + seconds
    while time.time() < end:
        app.processEvents()
        if test():
            return True
        time.sleep(.005)
    return False


def rest(seconds):
    wait(lambda: False, seconds)


qInstallMessageHandler(listen)
QLocale.setDefault(QLocale("en_US"))
app = QApplication(sys.argv)
quits = []
app.quit = lambda: quits.append(1)
engine = fresco.load(app)
probe = QQmlComponent(engine)
probe.setData(b"""import QtQml
import "app"
QtObject {
    function look(): string {
        const c = App.current, rows = [];
        for (let i = 0; i < c.count; ++i) { const r = c.items.get(i); rows.push([r.kind, r.state, I18n.format(r.titleKey, r.title), r.text]) }
        return JSON.stringify({ busy: c.busy, ask: c.ask?.detail ?? null, rows, saved: App.saved, home: App.home, commands: App.commands.length, models: App.models.map(m => m.name), five: App.fiveHour, touched: c.touched.count ? c.touched.get(0).name : "", tasks: c.tasks.length })
    }
    function language(): string { return I18n.language }
    function warm(): void { App.current.warm() }
    function stopJobs(): void { App.current.tasks.forEach(t => App.current.stopTask(t.task_id)) }
    function fresh(): void { App.newChat() }
    function model(m: string): void { App.current.setModel(m) }
    function url(p: string): string { return App.fileUrl(p) }
    function back(u: string): string { return App.localPath(u) }
}""", QUrl.fromLocalFile(str(fresco.ROOT / "probe.qml")))
eye = probe.create()
if not engine.rootObjects() or not eye:
    print(probe.errorString())
    sys.exit("the interface did not load")


def look():
    return json.loads(eye.look())


if REAL:
    eye.warm()
    check("the installed Claude Code answers", wait(lambda: look()["commands"] > 0, 60), str(look()["models"][:6]))
    sys.exit(bool(problems))

window = next(w for w in app.topLevelWindows() if w.title() == "Fresco")
window.requestActivate()
check("saved conversations are listed", wait(lambda: len(look()["saved"]) == 3), str([(s["title"], s["folder"]) for s in look()["saved"]]))
rest(2.5)


def picture(name):
    image = window.grabWindow()
    image.save(str(OUT / f"{name}.png"))
    seen = {image.pixel(x, y) for x in range(0, image.width(), 37) for y in range(0, image.height(), 31)}
    check(f"picture {name}", len(seen) > 200, f"{image.width()}x{image.height()}, {len(seen)} colours, {window.rendererInterface().graphicsApi().name}")


def press(text, key=0):
    for kind in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
        QCoreApplication.sendEvent(window, QKeyEvent(kind, key, Qt.KeyboardModifier.NoModifier, text))


picture("1-home")
for c in "write a file: ğüşiöç":
    press(c)
press("\r", Qt.Key.Key_Return)
check("typing and Enter send", wait(lambda: look()["rows"]) and look()["rows"][0][3] == "write a file: ğüşiöç", str(look()["rows"][:1]))
check("permission is asked", wait(lambda: look()["ask"]), str(look()["ask"]))
rest(1.2)
picture("2-permission")
check("nothing happens before a click", look()["busy"] and look()["rows"][-1][1] == "running")
for code, expected in (("es", "Escribiendo: hello.py"), ("tr", "Yazıyor: hello.py"), ("de", "Schreibt: hello.py"), ("en", "Writing: hello.py")):
    fresco.call("language", code)
    check(f"switch to {code} while permission is pending",
          wait(lambda: eye.language() == code and look()["rows"][1][2] == expected, 2) and bool(look()["ask"]))
check("allow always is offered", window.findChild(QQuickItem, "allowAlways").isVisible())
button = window.findChild(QQuickItem, "allowOnce")
point = button.mapToScene(QPointF(button.width() / 2, button.height() / 2)).toPoint()
QTest.mouseClick(window, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, point)
check("the answer arrives", wait(lambda: not look()["busy"]) and "ğüşöçı" in look()["rows"][-1][3])
check("file name without its folder", look()["rows"][1][2] == "Writing: hello.py" and look()["touched"] == "hello.py", look()["rows"][1][2])
check("a job left running is shown", wait(lambda: look()["tasks"] == 1))
rest(1.2)
picture("3-answer")

app.clipboard().setImage(QImage(40, 30, QImage.Format.Format_RGB32))
shot = home / "clipboard folder/ş.png"
check("picture from the clipboard", app.host.savePicture(shot.as_posix()) and shot.exists())
check("file addresses", eye.back(eye.url("C:\\Users\\Ayşe Y\\a#b.png")) == "C:/Users/Ayşe Y/a#b.png" and eye.back(eye.url("/home/a b/ç.png")) == "/home/a b/ç.png", eye.url("C:\\Users\\Ayşe Y\\a#b.png"))
eye.model("haiku")
state = app.host._state / "settings.json"
check("settings are saved", wait(lambda: state.exists() and json.loads(state.read_text("utf-8")).items() >= {"model": "haiku", "language": "en"}.items(), 5))
small = window.geometry()
window.setProperty("maximized", True)
rest(.3)
check("maximized leaves the taskbar free", window.geometry() == window.screen().availableGeometry(), str(window.geometry()))
window.setProperty("maximized", False)
rest(.3)
check("and goes back", window.geometry() == small)
eye.stopJobs()
check("the job can be stopped", wait(lambda: look()["tasks"] == 0))
fresco.call("front")
window.close()
check("closing ends the program", wait(lambda: quits, 5))
print("problems:", problems or "none")
sys.stdout.flush()
os._exit(bool(problems))
