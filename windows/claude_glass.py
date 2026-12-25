"""Runs Claude Glass without Quickshell, for Windows. The interface is the same QML as on Linux;
this program stands in for the parts of Quickshell it uses."""
import os
import shutil
import sys
from pathlib import Path

from PySide6.QtCore import Property, QMetaObject, QObject, QRect, QStandardPaths, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QFontDatabase, QGuiApplication, QIcon, QImage
from PySide6.QtNetwork import QLocalServer, QLocalSocket
from PySide6.QtQml import QQmlApplicationEngine, qmlRegisterSingletonInstance
from PySide6.QtWidgets import QApplication, QFileDialog, QSystemTrayIcon

import quickshell_io

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
WINDOWS = os.name == "nt"


class Host(QObject):
    filesPicked = Signal("QStringList", arguments=["paths"])
    folderPicked = Signal(str, arguments=["path"])
    fixed = Signal()

    def __init__(self):
        super().__init__()
        self.tray = None
        base = os.environ.get("LOCALAPPDATA") if WINDOWS else os.environ.get("XDG_STATE_HOME") or str(Path.home() / ".local/state")
        self._state = Path(base or Path.home()) / ("Claude Glass" if WINDOWS else "claude-glass")
        # Programs of the user that a menu shortcut may not have in its PATH.
        extra = [str(Path.home() / ".local/bin")]
        if WINDOWS:
            extra.append(os.path.join(os.environ.get("APPDATA", ""), "npm"))
        os.environ["PATH"] = os.pathsep.join([os.environ.get("PATH", ""), *extra])

    root = Property(str, lambda self: ROOT.as_posix(), notify=fixed)
    state = Property(str, lambda self: self._state.as_posix(), notify=fixed)

    @Slot(str, result=str)
    def env(self, name):
        if name == "HOME":
            return Path.home().as_posix()
        if name == "USER":
            return os.environ.get("USERNAME") or os.environ.get("USER") or ""
        if name == "CLAUDE_GLASS_HOST":
            return "1"
        return os.environ.get(name, "")

    def resolve(self, command):
        """The program behind a name the interface uses."""
        name, *rest = command
        if name == "python3":
            # pythonw has no output to read, python beside it does.
            exe = Path(sys.executable)
            console = exe.with_name("python.exe")
            return [str(console if WINDOWS and console.exists() else exe), *rest]
        if name == "claude" and os.environ.get("CLAUDE_GLASS_CLAUDE"):
            own = os.environ["CLAUDE_GLASS_CLAUDE"]
            return [*self.resolve(["python3", own]), *rest] if own.endswith(".py") else [own, *rest]
        return [shutil.which(name) or name, *rest]

    @Slot("QStringList")
    def start(self, command):
        from PySide6.QtCore import QProcess
        program, *rest = self.resolve(list(command))
        QProcess.startDetached(program, rest)

    # The dialogs run their own loop, so they open after the click that asked for them is over.
    @Slot()
    def pickFiles(self):
        def ask():
            paths = QFileDialog.getOpenFileNames(None, "Dosya ekle", str(Path.home()))[0]
            if paths:
                self.filesPicked.emit(paths)
        QTimer.singleShot(0, ask)

    @Slot(str)
    def pickFolder(self, start):
        QTimer.singleShot(0, lambda: self.folderPicked.emit(QFileDialog.getExistingDirectory(None, "Claude hangi klasörde çalışsın?", start)))

    @Slot(str, result=bool)
    def savePicture(self, path):
        data = QGuiApplication.clipboard().mimeData()
        if not data or not data.hasImage():
            return False
        picture = QImage(data.imageData())
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        return not picture.isNull() and picture.save(path)

    @Slot(str, str)
    def message(self, title, text):
        if not self.tray:
            self.tray = QSystemTrayIcon(QApplication.windowIcon(), self)
            self.tray.activated.connect(lambda _: call("front"))
            self.tray.messageClicked.connect(lambda: call("front"))
        self.tray.show()
        self.tray.showMessage(title, text, QApplication.windowIcon())

    @Slot(QObject, result=QRect)
    def workArea(self, window):
        """The screen without the taskbar."""
        return (window.screen() or QGuiApplication.primaryScreen()).availableGeometry()

    @Slot(QObject)
    def adopt(self, window):
        """Round corners from Windows 11, as other windows have."""
        if WINDOWS and QGuiApplication.platformName() == "windows":
            import ctypes
            round_corners = ctypes.c_int(2)
            ctypes.windll.dwmapi.DwmSetWindowAttribute(ctypes.c_void_p(int(window.winId())), 33, ctypes.byref(round_corners), 4)


def call(name):
    handler = quickshell_io.IpcHandler.known.get("app")
    if handler:
        QMetaObject.invokeMethod(handler, name)


def already_open(name):
    """Asks an open window to come to the front."""
    socket = QLocalSocket()
    socket.connectToServer(name)
    if not socket.waitForConnected(400):
        return False
    socket.write(b"front")
    socket.waitForBytesWritten(400)
    return True


def load(app):
    """Sets up everything and returns the engine; the test uses it too."""
    app.setApplicationName("Claude Glass")
    app.setWindowIcon(QIcon(str(HERE / "simge.ico")))
    app.setQuitOnLastWindowClosed(False)
    for font in sorted((HERE / "yazitipi").glob("*.ttf")):
        QFontDatabase.addApplicationFont(str(font))
    app.host = Host()
    quickshell_io.register(app.host)
    qmlRegisterSingletonInstance(Host, "ClaudeGlass", 1, 0, "Host", app.host)
    engine = QQmlApplicationEngine()
    engine.addImportPath(str(HERE / "qml"))
    engine.quit.connect(app.quit)
    engine.load(QUrl.fromLocalFile(str(ROOT / "shell.qml")))
    return engine


def main():
    if WINDOWS:
        import ctypes
        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID("ClaudeGlass")
    app = QApplication(sys.argv)
    name = "claude-glass-" + (os.environ.get("USERNAME") or os.environ.get("USER") or "")
    if already_open(name):
        return 0
    QLocalServer.removeServer(name)
    server = QLocalServer()
    server.listen(name)

    def visitor():
        server.nextPendingConnection().readyRead.connect(lambda: call("front"))
    server.newConnection.connect(visitor)
    engine = load(app)
    if not engine.rootObjects():
        return 1
    code = app.exec()
    del engine
    return code


if __name__ == "__main__":
    sys.exit(main())
