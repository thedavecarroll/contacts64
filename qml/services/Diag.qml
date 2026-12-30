// Diagnostics. Loaded only when opened. No names, numbers or addresses on screen or in the log.
import QtQuick 2.6
import Nemo.DBus 2.0

Item {
    id: diag
    property var host: null
    property string version: ""
    property var lines: []
    property bool quick: false           // for a bug report: looks only, and does not sync
    property bool ready: false           // everything has answered, or has had long enough
    readonly property string summary: ready ? summarize(lines) : ""
    property var history: ["  ..."]      // recent sync results, newest first

    property var order: ["APP", "CONTACTS", "LOG FILE", "GOOGLE ACCOUNT", "GOOGLE BOOK", "SYNC SERVICE", "SYNC JOB",
                         "CONTACT SYNC", "SYNC DIRECTION",
                         "LAST SYNC", "SYNC TEST", "PHONE", "GOOGLE", "SIM 1", "SIM 2"]
    property var results: ({})
    property var people: []              // contacts whose copies are being counted
    property int tries: 0
    property bool testing: false

    // Buteo's SyncResults minor codes.
    readonly property var reasons: ({
        301: "ITEM_FAILURES", 401: "INTERNAL_ERROR", 402: "AUTHENTICATION_FAILURE",
        403: "DATABASE_FAILURE", 404: "PLUGIN_ERROR", 405: "PLUGIN_TIMEOUT", 501: "ABORTED",
        502: "CONNECTION_ERROR", 503: "UNSUPPORTED_SYNC_TYPE", 504: "UNSUPPORTED_STORAGE_TYPE",
        601: "LOW_BATTERY_POWER", 602: "POWER_SAVING_MODE", 603: "OFFLINE_MODE",
        604: "BACKUP_IN_PROGRESS", 605: "LOW_MEMORY" })

    // Results are kept under these names; this is what is shown for each.
    readonly property var labelText: ({
        "APP": qsTr("APP"),
        "CONTACTS": qsTr("CONTACTS"),
        "LOG FILE": qsTr("LOG FILE"),
        "GOOGLE ACCOUNT": qsTr("GOOGLE ACCOUNT"),
        "GOOGLE BOOK": qsTr("GOOGLE BOOK"),
        "SYNC SERVICE": qsTr("SYNC SERVICE"),
        "SYNC JOB": qsTr("SYNC JOB"),
        "CONTACT SYNC": qsTr("CONTACT SYNC"),
        "SYNC DIRECTION": qsTr("SYNC DIRECTION"),
        "LAST SYNC": qsTr("LAST SYNC"),
        "SYNC TEST": qsTr("SYNC TEST"),
        "PHONE": qsTr("PHONE"),
        "GOOGLE": qsTr("GOOGLE"),
        "SIM 1": qsTr("SIM 1"),
        "SIM 2": qsTr("SIM 2")
    })

    function render() {
        var out = []
        for (var i = 0; i < order.length; i++) {
            var label = labelText[order[i]]
            out.push((label + "                ").slice(0, Math.max(15, label.length + 1)) + (results[order[i]] || "..."))
        }
        lines = out.concat([qsTr("SYNC HISTORY")], history)
        if (order.every(function(k) { return k === "APP" || (results[k] && results[k] !== "...") })) ready = true
    }

    // The same results, short enough to travel in a QR code. "lines" is here so it is redone.
    function summarize(unused) {
        function r(k) { return String(results[k] || "?").replace(/\s+/g, " ") }
        var past = history.slice(0, 5).map(function(h) {
            return h.trim().replace(/^\d\d-\d\d /, "").replace(/\?FAIL (\d+).*/, "F$1")
        })
        return ["contacts " + r("CONTACTS") + ", phone " + r("PHONE") + ", google " + r("GOOGLE"),
                "sim1 " + r("SIM 1") + ", sim2 " + r("SIM 2"),
                "service " + r("SYNC SERVICE") + ", job " + r("SYNC JOB") + ", log " + r("LOG FILE"),
                "account " + r("GOOGLE ACCOUNT") + ", book " + r("GOOGLE BOOK"),
                "sync " + r("CONTACT SYNC") + " " + r("SYNC DIRECTION"),
                "history " + past.join(", ")].join("\n")
    }

    function set(label, value) {
        results[label] = value
        render()
        if (value !== "...") host.log("INFO ", "DIAG " + label + ": " + value.replace(/\s+/g, " "))
    }

    function reason(code) { return code + " " + (reasons[code] || "UNKNOWN") }

    property bool accountWasSeen: false

    function run() {
        set("APP", version)
        set("CONTACTS", host.contacts.model.populated && host.contacts.model.count
                        ? qsTr("%1 OK").arg(host.contacts.model.count) : qsTr("?FAIL"))
        checkLog()
        checkSync()
        checkCopies()
        checkSim()
    }

    // The app rewrites the log for each line, so a read can catch it empty. Try again.
    property int logTries: 0

    function checkLog() {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.responseText.length) set("LOG FILE", qsTr("OK"))
            else if (++logTries < 5) logRetry.restart()
            else set("LOG FILE", qsTr("?FAIL"))
        }
        x.open("GET", "file://" + encodeURI(host.logPath))
        x.send()
    }

    property int accountNumber: 0

    function skip(labels) {
        for (var i = 0; i < labels.length; i++) set(labels[i], qsTr("SKIPPED"))
    }

    function checkSync() {
        host.sync.msyncd().typedCall("syncProfilesByType", [{ type: "s", value: "sync" }], function(list) {
            var jobs = 0, name = ""
            for (var i = 0; i < list.length; i++)
                if (/^google\.contacts-\d+$/i.test(String(list[i]))) { jobs++; name = String(list[i]) }
            host.sync.syncProfile = name              // may have changed since the app started
            set("SYNC SERVICE", qsTr("OK"))
            set("SYNC JOB", jobs === 1 ? qsTr("OK") : qsTr("?FAIL %1 JOBS").arg(jobs))
            if (!jobs) {
                set("GOOGLE ACCOUNT", qsTr("NONE"))
                skip(["GOOGLE BOOK", "CONTACT SYNC", "SYNC DIRECTION", "LAST SYNC", "SYNC TEST"])
                noHistory(qsTr("SKIPPED"))
                return
            }
            lastSync("LAST SYNC")
            readHistory()
            // The job names its account.
            host.sync.msyncd().typedCall("syncProfile", [{ type: "s", value: name }], function(xml) {
                var keys = String(xml).match(/<key\b[^>]*>/g) || []
                for (var k = 0; k < keys.length; k++)
                    if (keys[k].indexOf('name="accountid"') >= 0)
                        accountNumber = Number((/value="(\d+)"/.exec(keys[k]) || [0, 0])[1])
                if (!accountNumber) { readAccount(null); return }
                accountWasSeen = host.contacts.accountSeen
                host.contacts.accountSeen = true
                account.active = true
                accountWait.restart()            // the account's details arrive shortly after
            }, function() { readAccount(null) })
        }, function() {
            set("SYNC SERVICE", qsTr("?FAIL RESTART PHONE"))
            skip(["GOOGLE ACCOUNT", "GOOGLE BOOK", "SYNC JOB", "CONTACT SYNC", "SYNC DIRECTION",
                  "LAST SYNC", "SYNC TEST"])
            noHistory(qsTr("SKIPPED"))
        })
    }

    // Off by choice is stated, not reported as a failure.
    // An account read earlier in this run may be out of date, so it is not repeated.
    function readAccount(found) {
        var old = accountWasSeen
        var disabled = !!found && !found.enabled
        host.sync.checkSync(function() {
            var again = qsTr("RESTART APP\n               TO CHECK")
            // Contact sync can only be on while the account is enabled.
            set("GOOGLE ACCOUNT", host.sync.syncOn ? qsTr("ENABLED") : old ? again
                                  : !found ? qsTr("?FAIL") : disabled ? qsTr("DISABLED") : qsTr("ENABLED"))
            set("GOOGLE BOOK", host.sync.syncOn ? (host.sync.googleBook ? qsTr("FOUND OK") : old ? again : qsTr("?FAIL NONE"))
                               : !old && host.sync.googleBook ? qsTr("FOUND OK") : qsTr("SKIPPED"))
            set("CONTACT SYNC", host.sync.syncOn ? qsTr("ON") : qsTr("OFF"))
            set("SYNC DIRECTION", host.sync.twoWay ? qsTr("TWO-WAY") : qsTr("TO DEVICE\n               ONLY"))
            if (host.sync.syncOn && !quick) startTest()
            else set("SYNC TEST", qsTr("SKIPPED"))
        })
    }

    Loader {
        id: account
        active: false
        source: "AccountName.qml"
        onLoaded: item.identifier = diag.accountNumber
    }
    Timer { id: accountWait; interval: 1500; onTriggered: diag.readAccount(account.item) }

    function lastSync(label) {
        host.sync.msyncd().typedCall("getLastSyncResult", [{ type: "s", value: host.sync.syncProfile }], function(xml) {
            var major = /majorcode="(-?\d+)"/.exec(xml), minor = /minorcode="(\d+)"/.exec(xml)
            var time = /time="[^"T]*T(\d\d:\d\d)/.exec(xml)
            if (!major) { set(label, qsTr("NONE")); return }
            set(label, (time ? time[1] + " " : "")
                       + (major[1] === "0" ? qsTr("OK") : qsTr("?FAIL %1").arg(reason(minor ? Number(minor[1]) : 0))))
        }, function() { set(label, qsTr("?FAIL")) })
    }

    function startTest() {
        testing = true
        set("SYNC TEST", "...")
        limit.restart()
        host.sync.msyncd().typedCall("startSync", [{ type: "s", value: host.sync.syncProfile }],
            function() {}, function() { finishTest(qsTr("?FAIL NOT STARTED")) })
    }

    function syncStatus(name, status, more) {
        if (!testing || name !== host.sync.syncProfile || status <= 2 || status === 7) return
        finishTest(status === 4 ? qsTr("OK")
                   : qsTr("?FAIL STATUS %1").arg(status) + (more ? ", " + reason(more) : ""))
    }

    function finishTest(value) {
        if (!testing) return
        testing = false
        limit.stop()
        set("SYNC TEST", value)
        lastSync("LAST SYNC")
        readHistory()
    }

    function noHistory(why) {
        history = ["  " + why]
        render()
    }

    function readHistory() {
        host.readFile(host.sync.historyPath(), function(text) {
            var entries = text.match(/<syncresults [^>]*>/g)
            if (!entries) { noHistory(qsTr("?FAIL NO ACCESS")); host.log("INFO ", "DIAG HISTORY: NO ACCESS"); return }
            var out = []
            for (var i = entries.length - 1; i >= 0; i--) {
                var time = /time="\d{4}-(\d\d-\d\d)T(\d\d:\d\d)/.exec(entries[i])
                var major = /majorcode="(-?\d+)"/.exec(entries[i]), minor = /minorcode="(\d+)"/.exec(entries[i])
                if (!time || !major) continue
                out.push("  " + time[1] + " " + time[2] + " "
                         + (major[1] === "0" ? qsTr("OK") : qsTr("?FAIL %1").arg(reason(minor ? Number(minor[1]) : 0))))
                host.log("INFO ", "DIAG HISTORY:" + out[out.length - 1])
            }
            history = out
            render()
        })
    }

    // A contact saved in two places counts in each.
    function checkCopies() {
        var list = []
        for (var i = 0; i < host.contacts.model.count; i++) {
            var p = host.contacts.model.personByRow(i)
            if (p) { p.fetchConstituents(); list.push(p) }
        }
        people = list
        tries = 0
        counter.restart()
    }

    function countCopies() {
        var ready = 0, i, j
        for (i = 0; i < people.length; i++) if (people[i].constituents.length) ready++
        if (ready < people.length && ++tries < 30) return
        counter.stop()
        var phone = 0, google = 0
        for (i = 0; i < people.length; i++) {
            var ids = people[i].constituents, onPhone = false, onGoogle = false
            for (j = 0; j < ids.length; j++) {
                var part = host.contacts.model.personById(ids[j])
                if (!part) continue
                if (part.addressBook.isLocal) onPhone = true
                if (host.sync.isGoogle(part.addressBook)) onGoogle = true
            }
            if (onPhone) phone++
            if (onGoogle) google++
        }
        var note = ready < people.length ? " " + qsTr("(%1 OF %2 READ)").arg(ready).arg(people.length) : ""
        set("PHONE", phone + note)
        set("GOOGLE", google + note)
    }

    function ofono(path, iface) {
        return Qt.createQmlObject('import Nemo.DBus 2.0; DBusInterface {'
            + 'bus: DBus.SystemBus; service: "org.ofono"; path: "' + path + '";'
            + 'iface: "' + iface + '" }', diag)
    }

    // Says why a slot has no contacts, or counts them. Nothing is imported.
    function checkSim() {
        var slots = ofono("/", "org.nemomobile.ofono.ModemManager")
        function failed() { set("SIM 1", qsTr("?FAIL")); set("SIM 2", qsTr("?FAIL")) }
        slots.typedCall("GetAvailableModems", [], function(modems) {
            slots.typedCall("GetPresentSims", [], function(present) {
                slots.typedCall("GetEnabledModems", [], function(enabled) {
                    var on = []
                    for (var i = 0; i < enabled.length; i++) on.push(String(enabled[i]))
                    for (var n = 0; n < 2; n++) {
                        var label = "SIM " + (n + 1)
                        if (!present[n]) set(label, qsTr("NOT PRESENT"))
                        else if (on.indexOf(String(modems[n])) < 0) set(label, qsTr("DISABLED"))
                        else readSim(label, String(modems[n]))
                    }
                }, failed)
            }, failed)
        }, failed)
    }

    function readSim(label, path) {
        ofono(path, "org.ofono.Phonebook").typedCall("Import", [], function(text) {
            var count = (String(text).match(/BEGIN:VCARD/g) || []).length
            set(label, count ? String(count) : qsTr("NO CONTACTS"))
        }, function() { set(label, qsTr("?FAIL")) })
    }

    Timer { running: diag.quick; interval: 8000; onTriggered: diag.ready = true }
    Timer { id: logRetry; interval: 700; onTriggered: diag.checkLog() }
    Timer { id: counter; interval: 1000; repeat: true; onTriggered: diag.countCopies() }
    Timer { id: limit; interval: 60000; onTriggered: diag.finishTest(qsTr("?FAIL NO ANSWER")) }
}
