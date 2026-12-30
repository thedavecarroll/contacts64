// BACKUP and RESTORE in SETUP: the app's own settings, in one file in Documents. No contact data.
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/Files.js" as Files

Item {
    id: backup
    property var host: null
    readonly property string path: StandardPaths.documents + "/contacts64-config.json"
    property string asking: ""           // "overwrite" or "restore"
    property string date: ""             // when the file found was written
    property var held: null              // its settings
    property string written: ""

    function parse(text) {
        try {
            var data = JSON.parse(text)
            return data && data.settings ? data : null
        } catch (e) { return null }
    }

    function ask(what, data) {
        asking = what
        held = data ? data.settings : null
        date = data && data.date ? String(data.date).slice(0, 16) : qsTr("AN UNKNOWN DATE")
        host.screen = "askconfig"
        host.menu = 1                    // on NO
    }

    function save() {
        Files.read(path, host.safe(function(text) {
            if (host.screen !== "setup") return
            if (text) ask("overwrite", parse(text))
            else write()
        }))
    }

    function write() {
        written = JSON.stringify({ app: "contacts64", date: Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm"),
                                   settings: host.prefs.exportSettings() }, null, 2) + "\n"
        Files.write(path, written)
        verify.restart()
    }

    function restore() {
        Files.read(path, host.safe(function(text) {
            if (host.screen !== "setup") return
            var data = parse(text)
            if (data) ask("restore", data)
            else host.message = text ? qsTr("BACKUP ?UNREADABLE") : qsTr("?NO BACKUP")
        }))
    }

    function confirm() {
        leave()
        if (asking === "overwrite") { write(); return }
        host.prefs.importSettings(held)
        host.row = 0
        host.contacts.resort()
        host.log("INFO ", "SETTINGS RESTORED")
        host.message = qsTr("SETUP RESTORED")
    }

    function leave() {
        host.screen = "setup"
        host.menu = -1
    }

    // Writing gives no result, so the file is read back.
    Timer {
        id: verify
        interval: 700
        onTriggered: Files.read(backup.path, backup.host.safe(function(text) {
            var ok = text === backup.written
            backup.host.log(ok ? "INFO " : "ERROR", "SETTINGS BACKUP " + (ok ? "OK" : "FAILED"))
            backup.host.message = ok ? qsTr("SETUP BACKED UP") : qsTr("BACKUP ?FAILED")
        }))
    }
}
