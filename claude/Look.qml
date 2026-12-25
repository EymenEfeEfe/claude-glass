pragma Singleton
import QtQuick

// Shared look of the app. All glass on the painting uses these, so every piece is the same material.
QtObject {
    // LiquidGlass settings. panel: text on it. clear: controls and small pieces, the painting shows.
    readonly property real panelFrost: 0.92
    readonly property real panelDim: 0.44
    readonly property real panelVeil: 0.40
    readonly property real clearFrost: 0.35
    readonly property real clearDim: 0.40
    readonly property real clearVeil: 0.18
    readonly property color blue: "#0a84ff"
    readonly property color orange: "#ff9f0a"
    readonly property color green: "#30d158"
    readonly property color red: "#ff453a"
    readonly property color purple: "#bf5af2"
    readonly property color text: "#ffffff"
    readonly property color dim: "#b8ffffff"
    readonly property color faint: "#80ffffff"
    readonly property color fill: "#1fffffff"
    readonly property color fillHover: "#33ffffff"
    readonly property color line: "#1affffff"
    readonly property string mono: "JetBrainsMono Nerd Font"
}
