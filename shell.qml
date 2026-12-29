//@ pragma AppId fresco
//@ pragma UseQApplication
import QtQuick
import Quickshell
import "app"

// Claude Code as an app. bin/fresco opens it, or brings it to the front when it is open.
ShellRoot {
    settings.watchFiles: false
    Main {}
}
