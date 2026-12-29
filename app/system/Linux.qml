import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Linux: zenity, wl-clipboard and libnotify.
Item {
    id: root
    signal filesPicked(var paths)
    signal folderPicked(string path)
    signal noPicture()
    function pickFiles(): void { files.running = true }
    function pickFolder(from: string): void { folder.from = from; folder.running = true }
    // A picture in the clipboard becomes a file, anything else is pasted as text.
    function takePicture(path: string): void {
        if (types.running || picture.running)
            return;
        picture.path = path;
        types.running = true;
    }
    function message(title: string, text: string): void { Quickshell.execDetached(["notify-send", "-a", "Fresco", "-i", "applications-development", title, text]) }

    Process {
        id: files
        command: ["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=" + I18n.t("Attach files")]
        stdout: StdioCollector { onStreamFinished: root.filesPicked(text.split("\n").filter(Boolean)) }
    }
    Process {
        id: folder
        property string from
        command: ["zenity", "--file-selection", "--directory", "--title=" + I18n.t("Choose a working folder"), "--filename=" + from + "/"]
        stdout: StdioCollector { onStreamFinished: root.folderPicked(text.trim()) }
    }
    Process {
        id: types
        command: ["wl-paste", "--list-types"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.split("\n").includes("image/png"))
                    picture.running = true;
                else
                    root.noPicture();
            }
        }
    }
    Process {
        id: picture
        property string path
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && wl-paste -t image/png > \"$1\"", "sh", path]
        onExited: code => { if (!code) root.filesPicked([path]) }
    }
}
