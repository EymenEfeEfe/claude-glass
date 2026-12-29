import QtQuick
import "../../common"

TextEdit {
    readOnly: true
    selectByMouse: true
    wrapMode: TextEdit.Wrap
    textFormat: TextEdit.PlainText
    color: "white"
    font.family: Theme.ui
    font.pixelSize: 15
    selectedTextColor: "white"
    selectionColor: "#668899aa"
}
