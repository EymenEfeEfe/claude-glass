import QtQml

Scope {
    component Settings: QtObject { property bool watchFiles }
    property Settings settings: Settings {}
}
