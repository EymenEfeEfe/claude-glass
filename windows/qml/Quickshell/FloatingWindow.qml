import QtQuick
import QtQuick.Window
import ClaudeGlass

// The app draws its own title bar and buttons, so the window has no frame of the system. Resizing
// at the edges and maximizing without covering the taskbar are done here.
Window {
    id: root
    property real implicitWidth: 800
    property real implicitHeight: 600
    property size minimumSize: Qt.size(200, 200)
    property bool minimized: false
    property bool maximized: false
    property rect before
    signal closed()

    width: implicitWidth
    height: implicitHeight
    minimumWidth: minimumSize.width
    minimumHeight: minimumSize.height
    flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowMinimizeButtonHint | Qt.WindowSystemMenuHint
    visible: true
    onClosing: e => { e.accepted = false; closed() }
    Component.onCompleted: {
        const free = Host.workArea(root);
        width = Math.min(width, free.width);
        height = Math.min(height, free.height);
        x = free.x + (free.width - width) / 2;
        y = free.y + (free.height - height) / 2;
        Host.adopt(root);
    }

    onMinimizedChanged: if (minimized) showMinimized()
    onVisibilityChanged: visibility => { if (visibility !== Window.Minimized && visibility !== Window.Hidden) minimized = false }
    onMaximizedChanged: {
        if (maximized)
            before = Qt.rect(x, y, width, height);
        const to = maximized ? Host.workArea(root) : before;
        x = to.x;
        y = to.y;
        width = to.width;
        height = to.height;
    }

    Repeater {
        parent: root.contentItem
        model: [Qt.LeftEdge, Qt.RightEdge, Qt.TopEdge, Qt.BottomEdge, Qt.LeftEdge | Qt.TopEdge, Qt.RightEdge | Qt.TopEdge, Qt.LeftEdge | Qt.BottomEdge, Qt.RightEdge | Qt.BottomEdge]
        MouseArea {
            required property int modelData
            readonly property bool atLeft: modelData & Qt.LeftEdge
            readonly property bool atRight: modelData & Qt.RightEdge
            readonly property bool atTop: modelData & Qt.TopEdge
            readonly property bool atBottom: modelData & Qt.BottomEdge
            readonly property int grip: 5
            parent: root.contentItem
            z: 100000
            enabled: !root.maximized
            visible: enabled
            x: atRight ? root.width - width : atLeft ? 0 : grip
            y: atBottom ? root.height - height : atTop ? 0 : grip
            width: atLeft || atRight ? grip : root.width - 2 * grip
            height: atTop || atBottom ? grip : root.height - 2 * grip
            cursorShape: atLeft && atTop || atRight && atBottom ? Qt.SizeFDiagCursor : atRight && atTop || atLeft && atBottom ? Qt.SizeBDiagCursor : atLeft || atRight ? Qt.SizeHorCursor : Qt.SizeVerCursor
            onPressed: root.startSystemResize(modelData)
        }
    }
}
