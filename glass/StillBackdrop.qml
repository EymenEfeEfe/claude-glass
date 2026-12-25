import QtQuick
import QtQuick.Effects

// Backdrop made from a picture instead of the screen, for the lock screen: while it is locked
// nothing may capture the screen. Draws the picture itself. Same interface as Backdrop.
Item {
    id: root
    property string path
    // Size to decode at; 0 follows the item. Set it where the window can be resized.
    property int decodeWidth: 0
    property int softness: 40
    // Moves the picture inside its frame, for parallax. The glass follows because it reads the same
    // scene. margin is how much larger than the frame it is drawn, on every side.
    property real margin: 0
    property real shiftX: 0
    property real shiftY: 0
    property bool background: false // decode without blocking
    readonly property bool ready: picture.status === Image.Ready
    readonly property alias sharp: sharpTexture
    readonly property alias soft: softTexture
    readonly property size frame: Qt.size(width, height)

    Rectangle { anchors.fill: parent; color: "black" }
    Item {
        id: scene
        anchors.fill: parent
        clip: root.margin > 0
        Rectangle { anchors.fill: parent; color: "black" }
        Image {
            id: picture
            x: -root.margin + root.shiftX
            y: -root.margin + root.shiftY
            width: parent.width + 2 * root.margin
            height: parent.height + 2 * root.margin
            source: root.path ? (root.path.startsWith("/") ? "file://" : "file:///") + root.path : ""
            sourceSize.width: root.decodeWidth || root.width
            fillMode: Image.PreserveAspectCrop
            asynchronous: root.background // off: the first frame already shows it, no black flash
        }
    }
    MultiEffect {
        id: blurred
        anchors.fill: parent
        source: scene
        visible: false
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: root.softness
    }
    ShaderEffectSource { id: sharpTexture; anchors.fill: parent; sourceItem: scene; visible: false; smooth: true }
    ShaderEffectSource {
        id: softTexture
        anchors.fill: parent
        sourceItem: blurred
        textureSize: Qt.size(root.width / 2, root.height / 2)
        visible: false
        smooth: true
    }
}
