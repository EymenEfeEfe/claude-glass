import QtQuick
import ".."
import "../../common"

// What Claude waits for: a permission or a set of questions. Only a click on a button answers.
Rectangle {
    id: root
    required property var chat
    readonly property var ask: chat?.ask ?? null
    readonly property var survey: chat?.question ?? null
    readonly property var request: ask || survey
    property int index: 0
    readonly property var current: survey?.questions[index] ?? null
    property var choices: []
    property var answers: ({})
    readonly property string sentence: !ask ? current?.question ?? "" : ({
        Bash: I18n.t("Claude wants to run a command"), PowerShell: I18n.t("Claude wants to run a command"), Write: I18n.t("Claude wants to write a file"), Edit: I18n.t("Claude wants to edit a file"),
        ExitPlanMode: I18n.t("Claude has prepared a plan"), WebFetch: I18n.t("Claude wants to open a page"), WebSearch: I18n.t("Claude wants to search the web") })[ask.tool]
        ?? I18n.t("Claude wants to use: ") + ask.tool

    function advance(labels: var): void {
        if (!current || delay.running || !labels.length)
            return;
        answers[current.question] = labels.join(", ");
        if (index + 1 === survey.questions.length) {
            chat.answer(answers);
            return;
        }
        ++index;
        choices = [];
        entry.text = "";
        delay.restart();
    }
    function pick(label: string): void {
        if (delay.running)
            return;
        if (!current.multiSelect)
            advance([label]);
        else
            choices = choices.includes(label) ? choices.filter(x => x !== label) : [...choices, label];
    }
    onRequestChanged: {
        index = 0;
        choices = [];
        answers = {};
        entry.text = "";
        box.contentY = 0;
        delay.restart();
    }
    // A click meant for something else must not answer a card that has just appeared.
    Timer { id: delay; interval: 350 }

    // Lies on the composer's glass, so it has no panel of its own.
    implicitHeight: request ? body.height + 32 : 0
    height: implicitHeight
    visible: implicitHeight > 1
    color: "transparent"
    // Commands that delete or overwrite, or run as root.
    readonly property bool risky: ["Bash", "PowerShell"].includes(ask?.tool ?? "") && (/(^|[\s;&|(])(sudo|doas|rm|dd|shred|mkfs\S*|wipefs|fdisk|parted)\s|chmod\s+-R|chown\s+-R|git\s+push\s+.*(--force|-f\b)|git\s+reset\s+--hard|git\s+clean|>\s*\/dev\/(sd|nvme)|find\s.*-delete/.test(ask.detail)
        || /(^|[\s;&|({])(Remove-Item|Clear-Content|Clear-RecycleBin|Format-Volume|Clear-Disk|Stop-Computer|Restart-Computer|del|erase|rd|rmdir|ri|format|diskpart|reg\s+delete)\b|-Verb\s+RunAs/i.test(ask.detail))

    component Words: Text {
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: "white"
        font.family: Theme.ui
        font.pixelSize: 13
    }
    Column {
        id: body
        x: 16; y: 16
        width: parent.width - 32
        spacing: 12
        Row {
            width: parent.width
            spacing: 12
            Rectangle {
                id: badge
                width: 44; height: 44; radius: 13
                color: root.risky ? "#40ff453a" : root.ask ? "#33ff9f0a" : "#336cb6ff"
                Icon { anchors.centerIn: parent; size: 22; text: root.ask?.icon || "help"; color: root.risky ? "#ff6961" : root.ask ? "#ffb340" : Theme.accent }
            }
            Column {
                width: parent.width - badge.width - 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Words { width: parent.width; text: root.sentence; font.pixelSize: 16; font.weight: Font.DemiBold }
                Words { visible: root.risky; text: I18n.t("This may be irreversible"); color: "#ff6961"; font.weight: Font.DemiBold }
                Words {
                    width: parent.width
                    visible: !!text
                    color: Theme.dim
                    text: root.ask ? [I18n.format(root.ask.titleKey, root.ask.title), root.ask.why].filter((t, i, a) => t && a.indexOf(t) === i).join("\n") : root.current?.multiSelect ? I18n.t("Select one or more") : ""
                }
            }
        }
        // Everything that will run or be written, never shortened.
        Rectangle {
            visible: !!root.ask?.detail
            width: parent.width
            height: visible ? box.height + 20 : 0
            radius: 14
            color: "#66000000"
            Flickable {
                id: box
                x: 12; y: 10
                width: parent.width - 24
                height: Math.min(240, contentHeight)
                contentHeight: detail.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: detail
                    width: box.width - 8
                    Markdown { width: parent.width; visible: !!root.ask?.markdown; source: visible ? root.ask.detail : "" }
                    EditText { width: parent.width; visible: !!root.ask && !root.ask.markdown; text: root.ask?.detail ?? ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; wrapMode: TextEdit.WrapAnywhere }
                }
            }
            Rectangle {
                visible: box.contentHeight > box.height
                x: parent.width - 8
                y: box.y + box.visibleArea.yPosition * box.height
                width: 3; radius: 2
                height: box.visibleArea.heightRatio * box.height
                color: "#77ffffff"
            }
            Rectangle {
                visible: box.contentHeight > box.height && !box.atYEnd
                anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter }
                width: more.implicitWidth + 22; height: 24; radius: 12
                color: "#e63a3a3c"
                Words { id: more; anchors.centerIn: parent; font.pixelSize: 11; text: I18n.t("Scroll for more ↓") }
                TapHandler { onTapped: box.contentY = box.contentHeight - box.height }
            }
        }
        Column {
            visible: !!root.current
            width: parent.width
            spacing: 6
            Repeater {
                model: root.current?.options ?? []
                Rectangle {
                    id: option
                    required property var modelData
                    readonly property bool chosen: root.choices.includes(modelData.label)
                    width: parent.width
                    height: texts.height + 20
                    radius: 14
                    color: chosen ? "#336cb6ff" : area.containsMouse ? "#24ffffff" : "#12ffffff"
                    border.color: chosen ? Theme.accent : "transparent"
                    Icon {
                        id: mark
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        size: 20
                        text: root.current?.multiSelect ? (option.chosen ? "check_box" : "check_box_outline_blank") : "radio_button_unchecked"
                        color: option.chosen ? Theme.accent : Theme.dim
                    }
                    Column {
                        id: texts
                        x: 44; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 56
                        spacing: 1
                        Words { width: parent.width; text: option.modelData.label; font.pixelSize: 14; font.weight: Font.Medium }
                        Words { width: parent.width; visible: !!text; text: option.modelData.description ?? ""; font.pixelSize: 12; color: Theme.dim }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.pick(option.modelData.label) }
                }
            }
            Rectangle {
                width: parent.width; height: 42; radius: 14
                color: entry.activeFocus ? "#24ffffff" : "#12ffffff"
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 20; text: "edit"; color: Theme.dim }
                Words { x: 44; anchors.verticalCenter: parent.verticalCenter; visible: !entry.text; text: I18n.t("Write another answer…"); font.pixelSize: 14; color: Theme.dim }
                TextInput {
                    id: entry
                    x: 44; width: parent.width - 56; height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: "white"
                    font.family: Theme.ui
                    font.pixelSize: 14
                    onAccepted: entry.focus = false
                }
            }
        }
        Item {
            width: parent.width
            height: 34
            Row {
                visible: (root.survey?.questions.length ?? 0) > 1
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: root.survey?.questions.length ?? 0
                    Rectangle { required property int index; width: 7; height: 7; radius: 4; color: index === root.index ? "white" : "#44ffffff" }
                }
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Action { symbol: "close"; label: root.ask ? I18n.t("Deny") : I18n.t("Cancel"); onClicked: if (!delay.running) root.chat.deny(root.ask ? "" : "The user did not answer the question.") }
                Action { objectName: "allowAlways"; visible: !!root.ask?.suggestions?.length; symbol: "done_all"; label: I18n.t("Allow always"); onClicked: if (!delay.running) root.chat.allow(true) }
                Action { objectName: "allowOnce"; visible: !!root.ask; primary: true; danger: root.risky; symbol: "check"; label: root.ask?.tool === "ExitPlanMode" ? I18n.t("Approve plan") : I18n.t("Allow"); onClicked: if (!delay.running) root.chat.allow(false) }
                Action { visible: !!root.current && (!!root.current.multiSelect || !!entry.text.trim()); opacity: root.choices.length || entry.text.trim() ? 1 : 0.4; primary: true; label: I18n.t("Continue"); onClicked: root.advance([...root.choices, ...(entry.text.trim() ? [entry.text.trim()] : [])]) }
            }
        }
    }
}
