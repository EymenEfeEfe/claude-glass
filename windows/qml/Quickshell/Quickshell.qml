pragma Singleton
import QtQml
import ClaudeGlass

QtObject {
    function env(name: string): var { return Host.env(name) }
    function shellPath(path: string): string { return Host.root + "/" + path }
    function statePath(path: string): string { return Host.state + "/" + path }
    // There is no icon theme; the interface draws its own icon instead.
    function iconPath(name: string, check: var): string { return "" }
    function execDetached(command: var): void { Host.start(command) }
}
