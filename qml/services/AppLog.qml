// A log (the app log, or the debug log): one file per weekday, so there are never more than seven. A day's file starts
// over when the same weekday comes round; the app is not allowed to delete files.
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/Files.js" as Files

QtObject {
    id: appLog

    property string name: "contacts64"
    readonly property var weekdays: ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    property string text: ""
    property string day: Qt.formatDateTime(new Date(), "yyyy-MM-dd")
    property string path: dayPath(new Date().getDay())
    property bool ready: false           // today's earlier lines have been read

    function dayPath(n) { return StandardPaths.documents + "/" + name + "-" + weekdays[n] + ".log" }

    // Never pass names, numbers or addresses to this.
    function write(level, s) {
        var now = new Date(), today = Qt.formatDateTime(now, "yyyy-MM-dd")
        if (today !== day) {             // midnight passed while running
            day = today; path = dayPath(now.getDay()); text = ""; ready = true
        }
        text += Qt.formatDateTime(now, "yyyy-MM-dd HH:mm:ss.zzz") + " " + level + " " + s + "\n"
        if (ready) Files.write(path, text)
    }

    // Adds to what today's file already holds, and empties any day over a week old.
    function open() {
        var now = new Date()
        var oldest = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 6)
        var from = Qt.formatDateTime(oldest, "yyyy-MM-dd")
        Files.read(path, function(earlier) {
            if (ready) return
            text = Files.linesSince(earlier, day) + text
            ready = true
            if (text.length || earlier.length) Files.write(path, text)
        })
        weekdays.forEach(function(name, n) {
            if (n === now.getDay()) return
            var old = dayPath(n)
            Files.read(old, function(held) {
                if (held.length && !Files.linesSince(held, from)) Files.write(old, "")
            })
        })
    }
}
