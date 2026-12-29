import QtQuick
// Changed files, still to come. The interface is final.
Item {
    required property Item backdrop
    property rect area
    required property var chat
    property bool open: false
    readonly property bool ready: false
    signal done()
    onOpenChanged: if (open) Qt.callLater(done)
}
