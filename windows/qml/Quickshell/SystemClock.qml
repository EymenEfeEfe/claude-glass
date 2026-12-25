import QtQml

QtObject {
    id: root
    enum Precision { Hours, Minutes, Seconds }
    property int precision: SystemClock.Seconds
    property date date: new Date()
    readonly property Timer ticker: Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: {
            const now = new Date();
            root.date = now;
            const step = root.precision === SystemClock.Seconds ? 1000 : root.precision === SystemClock.Minutes ? 60000 : 3600000;
            interval = step - now.getTime() % step + 5;
        }
    }
}
