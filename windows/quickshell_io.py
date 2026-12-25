"""Quickshell.Io for Qt for Python: the few types the app uses, with the same names and behaviour."""
import json
import os

from PySide6.QtCore import ClassInfo, Property, QObject, QProcess, QProcessEnvironment, Signal, SIGNAL, SLOT, Slot
from PySide6.QtQml import QJSValue, QPyQmlParserStatus, qmlRegisterType


def plain(value):
    return value.toVariant() if isinstance(value, QJSValue) else value


class Parser(QObject):
    def feed(self, data):
        pass

    def end(self):
        pass


class SplitParser(Parser):
    read = Signal(str, arguments=["data"])

    def __init__(self, parent=None):
        super().__init__(parent)
        self.rest = b""

    def feed(self, data):
        *lines, self.rest = (self.rest + data).split(b"\n")
        for line in lines:
            self.read.emit(line.decode("utf-8", "replace").rstrip("\r"))

    def end(self):
        rest, self.rest = self.rest, b""
        if rest:
            self.read.emit(rest.decode("utf-8", "replace"))


class StdioCollector(Parser):
    streamFinished = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.data = b""
        self.done = ""

    def feed(self, data):
        self.data += data

    def end(self):
        self.done, self.data = self.data.decode("utf-8", "replace").replace("\r\n", "\n"), b""
        self.streamFinished.emit()

    text = Property(str, lambda self: self.done, notify=streamFinished)


class Process(QObject):
    started = Signal()
    exited = Signal(int, int, arguments=["code", "status"])
    runningChanged = Signal()
    changed = Signal()
    host = None  # knows where programs are

    def __init__(self, parent=None):
        super().__init__(parent)
        self._command, self._folder, self._environment = [], "", {}
        self._stdout = self._stderr = None
        self._input = False
        self.process = None

    def isRunning(self):
        return self.process is not None

    def setRunning(self, on):
        if on and not self.process:
            self.begin()
        elif not on and self.process:
            self.process.terminate()

    def begin(self):
        if not self._command:
            return
        p = self.process = QProcess(self)
        env = QProcessEnvironment.systemEnvironment()
        for name, value in (self._environment or {}).items():
            if value is None:
                env.remove(name)
            else:
                env.insert(name, str(value))
        p.setProcessEnvironment(env)
        if self._folder:
            p.setWorkingDirectory(self._folder)
        p.readyReadStandardOutput.connect(self.takeOutput)
        p.readyReadStandardError.connect(self.takeErrors)
        p.started.connect(self.started)
        p.finished.connect(self.finish)
        p.errorOccurred.connect(self.fail)
        program, *arguments = self.host.resolve(list(self._command))
        p.start(program, arguments)
        if self.process and not self._input:
            p.closeWriteChannel()
        self.runningChanged.emit()

    def takeOutput(self):
        if self.process:
            data = self.process.readAllStandardOutput().data()
            if self._stdout and data:
                self._stdout.feed(data)

    def takeErrors(self):
        if self.process:
            data = self.process.readAllStandardError().data()
            if self._stderr and data:
                self._stderr.feed(data)

    def finish(self, code, status):
        self.takeOutput()
        self.takeErrors()
        self.close(code, status.value)

    def fail(self, error):
        if error == QProcess.ProcessError.FailedToStart and self.process:
            if self._stderr:
                self._stderr.feed(f"{self._command[0]} başlatılamadı: {self.process.errorString()}\n".encode())
            self.close(127, 1)

    def close(self, code, status):
        old, self.process = self.process, None
        old.deleteLater()
        for parser in (self._stdout, self._stderr):
            if parser:
                parser.end()
        self.runningChanged.emit()
        self.exited.emit(code, status)

    @Slot(str)
    def write(self, text):
        if self.process:
            self.process.write(text.encode("utf-8"))

    def field(name, convert=lambda v: v):
        def assign(self, value):
            setattr(self, name, convert(value))
            self.changed.emit()
        return (lambda self: getattr(self, name)), assign

    running = Property(bool, isRunning, setRunning, notify=runningChanged)
    command = Property("QStringList", *field("_command", list), notify=changed)
    workingDirectory = Property(str, *field("_folder"), notify=changed)
    environment = Property("QVariant", *field("_environment", plain), notify=changed)
    stdinEnabled = Property(bool, *field("_input"), notify=changed)
    stdout = Property(Parser, *field("_stdout"), notify=changed)
    stderr = Property(Parser, *field("_stderr"), notify=changed)
    del field


class JsonAdapter(QObject):
    """Its properties, declared in QML, are what the file holds."""
    updated = Signal()

    def own(self):
        meta = self.metaObject()
        return [meta.property(i) for i in range(JsonAdapter.staticMetaObject.propertyCount(), meta.propertyCount())]

    def watch(self):
        for p in self.own():
            QObject.connect(self, SIGNAL(p.notifySignal().methodSignature().data().decode()), self, SLOT("tell()"))

    @Slot()
    def tell(self):
        self.updated.emit()


@ClassInfo(DefaultProperty="adapter")
class FileView(QPyQmlParserStatus):
    changed = Signal()
    loaded = Signal()
    adapterUpdated = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._path, self._adapter = "", None
        self._block = self._errors = False
        self.busy = False

    def classBegin(self):
        pass

    def componentComplete(self):
        if self._adapter:
            self._adapter.watch()
            self._adapter.updated.connect(lambda: self.busy or self.adapterUpdated.emit())
        try:
            with open(self._path, encoding="utf-8") as f:
                values = json.load(f)
        except (OSError, ValueError):
            return
        self.busy = True
        for p in self._adapter.own() if self._adapter else []:
            if p.name() in values:
                self._adapter.setProperty(p.name(), values[p.name()])
        self.busy = False
        self.loaded.emit()

    @Slot()
    def writeAdapter(self):
        values = {p.name(): plain(self._adapter.property(p.name())) for p in self._adapter.own()}
        os.makedirs(os.path.dirname(self._path), exist_ok=True)
        with open(self._path + ".yeni", "w", encoding="utf-8") as f:
            json.dump(values, f, ensure_ascii=False)
        os.replace(self._path + ".yeni", self._path)

    path = Property(str, lambda self: self._path, lambda self, v: setattr(self, "_path", v), notify=changed)
    adapter = Property(JsonAdapter, lambda self: self._adapter, lambda self, v: setattr(self, "_adapter", v), notify=changed)
    blockLoading = Property(bool, lambda self: self._block, lambda self, v: setattr(self, "_block", v), notify=changed)
    printErrors = Property(bool, lambda self: self._errors, lambda self, v: setattr(self, "_errors", v), notify=changed)


class IpcHandler(QObject):
    """Functions another start of the program may call."""
    changed = Signal()
    known = {}

    def __init__(self, parent=None):
        super().__init__(parent)
        self._target = ""

    def setTarget(self, name):
        self._target = name
        self.known[name] = self

    target = Property(str, lambda self: self._target, setTarget, notify=changed)


def register(host):
    Process.host = host
    for kind in (SplitParser, StdioCollector, Process, JsonAdapter, FileView, IpcHandler):
        qmlRegisterType(kind, "Quickshell.Io", 1, 0, kind.__name__)
