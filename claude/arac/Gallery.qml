import QtQuick
import ".."
// Painting gallery, still to come. Until then it goes to the next painting.
Item {
    required property Item backdrop
    property rect area
    property bool open: false
    signal done()
    onOpenChanged: if (open) { App.paintingIndex = (App.paintingIndex + 1) % App.paintings.length; Qt.callLater(done) }
}
