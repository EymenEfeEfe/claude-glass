import QtQuick
import ClaudeGlass

// Windows: the host program (windows/claude_glass.py) does it.
Item {
    id: root
    signal filesPicked(var paths)
    signal folderPicked(string path)
    signal noPicture()
    function pickFiles(): void { Host.pickFiles() }
    function pickFolder(from: string): void { Host.pickFolder(from) }
    function takePicture(path: string): void {
        if (Host.savePicture(path))
            root.filesPicked([path]);
        else
            root.noPicture();
    }
    function message(title: string, text: string): void { Host.message(title, text) }
    Connections {
        target: Host
        function onFilesPicked(paths) { root.filesPicked(paths) }
        function onFolderPicked(path) { root.folderPicked(path) }
    }
}
