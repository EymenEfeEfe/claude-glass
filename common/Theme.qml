pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property color glass: "transparent"
    readonly property color raised: Qt.rgba(1, 1, 1, 0.07)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.13)
    readonly property color line: Qt.rgba(1, 1, 1, 0.14)
    readonly property color text: "#f2f3f5"
    readonly property color dim: Qt.rgba(1, 1, 1, 0.68)
    readonly property color accent: "#6cb6ff"
    readonly property color danger: "#ff6b6b"

    readonly property string ui: "Inter"
    readonly property string display: "Inter Display"
    readonly property string font: "CaskaydiaCove Nerd Font"
    readonly property string icons: "Material Symbols Rounded"
    readonly property int small: 12
    readonly property int body: 14
    readonly property int title: 18

    readonly property int gap: 8
    readonly property int pad: 16
    readonly property int radius: 22
    readonly property int innerRadius: 12
    readonly property int barHeight: 40
    readonly property int margin: 8

    // Liquid Glass presets, see glass/LiquidGlass.qml
    readonly property real clearFrost: 0.12
    readonly property real clearDim: 0.34
    readonly property bool dock: true

    readonly property int fast: 140
    readonly property int morph: 340
}
