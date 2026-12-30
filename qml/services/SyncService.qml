// The phone's Google contact sync: its switch, schedule, history and the Google address book.
import QtQuick 2.6
import Sailfish.Silica 1.0
import org.nemomobile.contacts 1.0
import Nemo.DBus 2.0
import "../js/Schedule.js" as Schedule
import "../js/SyncData.js" as SyncData

Item {
    id: syncer
    property var host: null
    property var googleBook: null        // the Google address book on the phone
    property bool syncOn: false          // contact sync is switched on
    property bool lastSyncOk: false
    property bool twoWay: true           // changes made here are uploaded
    property string syncProfile: ""
    property int syncMinutes: -1         // the contacts job's schedule; 0 = off, -1 = not known
    readonly property var syncChoices: [60, 720, 1440, 0]
    property string rawSync: ""          // the phone's sync history file, as written
    signal jobStatus(string name, int status, int more)

    // Changes made while a sync runs are rejected by Google, so anything that writes or
    // syncs waits its turn. "quiet" covers the gap before the phone starts a sync, and the
    // second one it can start right after the first.
    property bool running: false
    property var held: null              // the one action waiting: { work, screen }
    readonly property bool busy: running || quiet.running || expecting

    // A change that goes to Google is only reported once its sync has ended. The phone starts
    // that sync itself; if it does not, the app asks for one.
    property string pending: ""          // what to say if it succeeds
    property string progress: ""         // shown meanwhile; no key press can clear it
    property string result: ""           // how a sync ended, held on screen for 5 seconds
    readonly property alias holding: hold.running
    function announce(text) { result = text; host.message = text; hold.restart() }
    property var outcome: null           // how the sync after the last change ended
    property bool expecting: false       // that sync has not started yet
    property bool asked: false           // the app has had to ask for it
    // The phone can start a second sync right after a good one, which fails at once with 404.
    // It is not counted as a failure.
    property double doneAt: 0            // when the last good sync finished
    property bool followUpFailed: false

    function whenIdle(work) {
        if (held) { host.message = qsTr("SYNC RUNNING\nPLEASE WAIT"); return }
        if (!busy) { work(); return }
        held = { work: work, screen: host.screen }
        host.message = qsTr("SYNC QUEUED")
        host.log("INFO ", "WAITING FOR SYNC")
    }
    // Called just before a change is written.
    function mark() { outcome = null; asked = false }
    // Called when the change has been written. "synced" is true if it goes to Google.
    function report(what, synced) {
        if (!synced || !syncOn || !twoWay) { host.message = what; return }
        pending = what
        progress = qsTr("SYNCING")
        host.message = ""
        expecting = !running && outcome === null
        if (expecting) noStart.restart()
        else if (!running) quiet.restart()
    }
    // The sync has ended and nothing more is coming: says how it went.
    function settled() {
        if (running || expecting) return
        if (pending) {
            var what = pending
            pending = ""
            if (!outcome) announce(qsTr("NOT SYNCED YET\nON PHONE ONLY"))
            else if (outcome.ok) announce(qsTr("%1\nSYNC OK").arg(what))
            else announce(qsTr("SYNC ?FAILED %1\nON PHONE ONLY").arg(outcome.code))
            host.log(outcome && outcome.ok ? "INFO " : "ERROR",
                     "CHANGE SYNC " + (!outcome ? "NOT STARTED" : outcome.ok ? "OK" : "FAILED " + outcome.code))
            // A change still waiting is not piled on top of a failed one.
            if (held && !(outcome && outcome.ok)) held = null
            if (held) return             // it runs once the result has been seen
        }
        runHeld()
    }
    // A period a second shows that it is still going.
    function tick() { progress += "." }
    function neverStarted() {
        if (!expecting) return
        if (!asked) {
            asked = true
            host.log("INFO ", "NO SYNC FROM PHONE, ASKING")
            checkSync(startSync)
            noStart.restart()
        } else {
            expecting = false
            settled()
        }
    }
    // Leaving the screen an action was chosen on cancels it.
    function screenChanged() {
        if (!held || held.screen === host.screen) return
        held = null
        host.message = qsTr("SYNC WAIT CANCELLED")
        host.log("INFO ", "WAIT CANCELLED")
    }
    function runHeld() {
        if (running || !held) return
        var work = held.work
        held = null
        host.message = ""
        host.log("INFO ", "WAIT OVER")
        work()
    }

    Timer { id: quiet; interval: 3000; onTriggered: syncer.host.safe(syncer.settled)() }
    Timer { interval: 1000; repeat: true; running: syncer.pending !== ""; onTriggered: syncer.tick() }
    Timer { id: hold; interval: 5000; onTriggered: syncer.host.safe(syncer.runHeld)() }
    Timer { id: noStart; interval: 10000; onTriggered: syncer.host.safe(syncer.neverStarted)() }
    // Should the end of a sync never be heard, stop waiting for it.
    Timer { interval: 120000; running: syncer.running; onTriggered: { syncer.running = false; quiet.restart() } }

    // The sync service's own file of recent results. It holds times and codes only.
    function historyPath() {
        return StandardPaths.home + "/.local/share/system/privileged/msyncd/sync/logs/"
               + syncProfile + ".log.xml"
    }

    function msyncd() {
        return Qt.createQmlObject('import Nemo.DBus 2.0; DBusInterface {'
            + 'service: "com.meego.msyncd"; path: "/synchronizer";'
            + 'iface: "com.meego.msyncd" }', syncer)
    }

    function findSync() {
        msyncd().typedCall("syncProfilesByType", [{ type: "s", value: "sync" }], host.safe(function(list) {
            host.log("DEBUG", "SYNC PROFILES " + list.length)
            for (var i = 0; i < list.length; i++)
                if (/^google\.contacts-\d+$/i.test(String(list[i])))
                    syncProfile = String(list[i])
            if (host.screen === "setup") readSchedule()
            msyncd().typedCall("runningSyncs", [], host.safe(function(names) {
                for (var n = 0; n < names.length; n++)
                    if (String(names[n]) === syncProfile) running = true
            }), function(name, text) { host.log("ERROR", "RUNNING SYNCS FAILED " + name + " " + text) })
            checkSync()
        }), function(name, text) { host.log("ERROR", "SYNC LOOKUP FAILED " + name + " " + text) })
    }

    // Reads the switch and the last result afresh, then continues.
    function checkSync(then) {
        function done() { if (then) then() }
        if (!syncProfile) { syncOn = false; lastSyncOk = false; done(); return }
        var name = [{ type: "s", value: syncProfile }]
        msyncd().typedCall("syncProfile", name, host.safe(function(xml) {
            syncOn = SyncData.isEnabled(xml)
            twoWay = SyncData.isTwoWay(xml)
            host.log("DEBUG", "SYNC PROFILE ON " + syncOn + " TWO WAY " + twoWay)
            msyncd().typedCall("getLastSyncResult", name, host.safe(function(result) {
                lastSyncOk = /majorcode="0"/.test(result)
                             || (followUpFailed && /minorcode="404"/.test(result))
                host.log("DEBUG", "LAST SYNC OK " + lastSyncOk)
                done()
            }), function(n, text) { host.log("ERROR", "SYNC RESULT FAILED " + n + " " + text); lastSyncOk = false; done() })
        }), function(n, text) { host.log("ERROR", "SYNC PROFILE FAILED " + n + " " + text); syncOn = false; lastSyncOk = false; done() })
    }

    function readSchedule() {
        if (!syncProfile) { syncMinutes = -1; return }
        msyncd().typedCall("syncProfile", [{ type: "s", value: syncProfile }],
            function(xml) { syncMinutes = Schedule.minutes(Schedule.extract(xml)) },
            function() { syncMinutes = -1 })
    }

    function changeSchedule(step) { whenIdle(function() { setSchedule(step) }) }
    function setSchedule(step) {
        if (!syncProfile) { host.message = qsTr("SYNC ?NOT FOUND"); return }
        var n = syncChoices.length, at = syncChoices.indexOf(syncMinutes)
        var next = syncChoices[at < 0 ? 0 : (at + step + n) % n]
        msyncd().typedCall("syncProfile", [{ type: "s", value: syncProfile }], function(profile) {
            msyncd().typedCall("setSyncSchedule",
                [{ type: "s", value: syncProfile },
                 { type: "s", value: Schedule.changed(Schedule.extract(profile), next) }],
                function(ok) {
                    host.log("INFO ", "SCHEDULE SET " + next + " " + ok)
                    if (!ok) host.message = qsTr("SYNC ?NOT SAVED")
                    readSchedule()      // show what the phone now holds
                },
                function() { host.message = qsTr("SYNC ?NOT SAVED"); host.log("ERROR", "SCHEDULE FAILED") })
        }, function() { host.message = qsTr("SYNC ?NOT SAVED") })
    }

    function startSync() {
        if (!syncProfile) { host.message = qsTr("SYNC ?NOT FOUND"); return }
        if (!syncOn) { host.message = qsTr("SYNC ?DISABLED"); return }
        if (!pending) host.message = qsTr("SYNC STARTING")
        msyncd().typedCall("startSync", [{ type: "s", value: syncProfile }],
            function(ok) { if (!ok) host.message = qsTr("SYNC ?NOT STARTED")
                           host.log("INFO ", "SYNC STARTED " + ok) },
            function() { host.message = qsTr("SYNC ?FAILED"); host.log("ERROR", "SYNC FAILED") })
    }

    function showSync(status, more) { host.safe(showStatus)(status, more) }
    function showStatus(status, more) {
        var error = SyncData.errorText(status)
        running = status <= 2 || status === 7
        if (!running) quiet.restart()
        if (!running) host.contacts.resort()       // every sync can change the list
        var saved = host.contacts.savedText !== "" && host.message === host.contacts.savedText      // stays until the next input
        if (running) { expecting = false; noStart.stop() }
        var followUp = status === 3 && more === 404 && Date.now() - doneAt < 5000
        if (status === 4) doneAt = Date.now()
        if (!running) {
            followUpFailed = followUp
            if (!followUp) outcome = { ok: status === 4, code: more }
            else host.log("INFO ", "SYNC FOLLOW-UP 404 IGNORED")
        }
        if (held || pending) { }      // the waiting message stays
        else if (running) { if (!saved) host.message = qsTr("SYNC RUNNING") }
        else if (status === 4 || followUp) { if (!saved) announce(qsTr("SYNC DONE")) }
        else announce(qsTr("SYNC ?%1").arg(error || qsTr("FAILED")))
        if (status > 2 && status !== 7) checkSync()
        host.log(error === undefined || followUp ? "INFO " : "ERROR",
            "SYNC STATUS " + status + " " + SyncData.statusName(status) + " DETAIL " + more)
    }

    // Sync detail for LOGS: counts and codes only, never names or the service's free text.
    function logTransfer(database, type, count) { host.log("INFO ", SyncData.transferLine(database, type, count)) }

    function logResults(xml) {
        SyncData.resultLines(xml).forEach(function(line) { host.log("INFO ", line) })
    }

    // Read each time. It is shown, never copied to the log.
    function readRawSync() {
        rawSync = qsTr("READING...")
        host.readFile(historyPath(), function(text) { rawSync = text || qsTr("?NOT READABLE") })
    }

    // Finds the Google address book.
    function reloadBooks() {
        books.active = false
        googleBook = null
        books.active = true
    }

    // The accounts whose contacts are switched on.
    function enabledAccounts() {
        var on = {}, list = books.item
        for (var i = 0; list && i < list.count; i++) on[list.itemAt(i).accountId] = true
        return on
    }

    function isGoogle(book) {
        return !!book && !!book.extendedMetaData
            && book.extendedMetaData.resourceName === "contactGroups/myContacts"
    }

    // Reads the switch afresh, then starts.
    // A sync the phone is already doing, or is about to, is not asked for twice.
    function request() {
        if (running || expecting || pending) { if (!pending) host.message = qsTr("SYNC RUNNING"); return }
        checkSync(startSync)
    }

    DBusInterface {
        service: "com.meego.msyncd"
        path: "/synchronizer"
        iface: "com.meego.msyncd"
        signalsEnabled: true
        function syncStatus(name, status, detail, more) {
            if (name === syncer.syncProfile) syncer.showSync(status, more)
            syncer.jobStatus(name, status, more)
        }
        function transferProgress(name, database, type, mime, count) {
            if (name === syncer.syncProfile) syncer.logTransfer(database, type, count)
        }
        function resultsAvailable(name, xml) {
            if (name === syncer.syncProfile) syncer.logResults(xml)
        }
    }

    Loader { id: books; sourceComponent: bookFinder }
    Component {
        id: bookFinder
        Repeater {
            model: AddressBookModel {}
            Item {
                // The model lists only enabled address books.
                readonly property int accountId: model.addressBook.accountId
                Component.onDestruction: if (syncer.googleBook && syncer.isGoogle(model.addressBook))
                    syncer.googleBook = null
                Component.onCompleted: if (syncer.isGoogle(model.addressBook)) {
                    syncer.googleBook = model.addressBook
                    syncer.host.log("INFO ", "GOOGLE BOOK FOUND")
                }
            }
        }
    }
}
