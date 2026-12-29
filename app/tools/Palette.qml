import QtQuick
// Command palette, still to come. The interface is final.
Item {
    required property Item backdrop
    property rect area
    property bool open: false
    readonly property bool ready: false
    signal done()
    signal action(string name)
    signal command(string text)
    onOpenChanged: if (open) Qt.callLater(done)
}
