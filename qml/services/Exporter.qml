// EXPORT: writes contacts to a .vcf file in Documents. The contacts themselves are only read.
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../js/Files.js" as Files
import "../js/VCard.js" as VCard

Item {
    id: exporter
    property var host: null
    property var chosen: ({})            // contact id -> true, for SELECT
    property int picked: 0
    property var queue: []               // people being read before they are written
    property int tries: 0
    property string path: ""
    readonly property bool busy: reader.running || checker.running

    function clear() {
        chosen = {}
        picked = 0
    }

    function person(i) { return host.contacts.model.personByRow(host.contacts.order[i]) }

    // i is a place in the list order.
    function toggle(i) {
        var p = person(i)
        if (!p) return
        var next = chosen
        if (next[p.id]) { delete next[p.id]; picked-- }
        else { next[p.id] = true; picked++ }
        chosen = next
    }

    function run(all) {
        if (busy) return
        var list = []
        for (var i = 0; i < host.contacts.order.length; i++) {
            var p = person(i)
            if (p && (all || chosen[p.id])) list.push(p)
        }
        if (!list.length) { host.message = qsTr("EXPORT ?NONE CHOSEN"); return }
        host.screen = "list"
        host.menu = -1
        begin(list)
    }

    // The contact that is open, which stays open.
    function runOne() {
        if (!busy && host.contacts.person) begin([host.contacts.person])
    }

    function begin(list) {
        host.log("DEBUG", "EXPORT START " + list.length)
        list.forEach(function(p) { p.ensureComplete() })      // details are read as needed
        queue = list
        tries = 0
        host.message = qsTr("EXPORTING %1").arg(list.length)
        reader.start()
    }

    // Writes only once every contact has been read in full.
    function write() {
        if (!queue.every(function(p) { return p.complete })) {
            if (++tries < 100) return
            return fail("NOT ALL READ")
        }
        var cards = queue.map(function(p) { return p.vCard() })
        if (cards.some(function(c) { return !c })) return fail("BAD CARD")
        reader.stop()
        path = StandardPaths.documents + "/contacts64-export-"
               + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".vcf"
        Files.write(path, cards.map(VCard.tidy).join(""))
        checker.restart()
    }

    function fail(why) {
        reader.stop()
        queue = []
        host.message = qsTr("EXPORT ?FAILED")
        host.log("ERROR", "EXPORT FAILED " + why)
    }

    function check() {
        var count = queue.length
        queue = []
        Files.read(path, host.safe(function(written) {
            if (!written) return fail("NOT WRITTEN")
            host.message = qsTr("EXPORTED %1 TO\nDOCUMENTS").arg(count)
            host.log("INFO ", "EXPORTED " + count)
        }))
    }

    Timer { id: reader; interval: 300; repeat: true; onTriggered: exporter.host.safe(exporter.write)() }
    Timer { id: checker; interval: 1000; onTriggered: exporter.host.safe(exporter.check)() }
}
