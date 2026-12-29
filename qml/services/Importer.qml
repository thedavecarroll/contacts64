// IMPORT: where contacts can come from, what was found there, and saving the chosen ones.
// Files and the SIM are only read.
import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.DBus 2.0
import Qt.labs.folderlistmodel 2.1
import org.nemomobile.contacts 1.0
import "../js/Files.js" as Files
import "../js/VCard.js" as VCard

Item {
    id: importer
    property var host: null
    property var sources: []             // { label, sim or path }
    property var found: []               // the cards read, in the order listed
    property int skipped: 0              // cards with no name, number or address
    property int picked: 0
    property bool toGoogle: false
    property var sim: [false, false]     // which slots hold a SIM
    property var simText: [null, null]   // each SIM's cards, read on opening IMPORT to count them
    property var simState: ["", ""]      // the count, or why there is none
    property var queue: []               // people still to save
    property int total: 0
    property string done: ""             // what to say when all are sent
    readonly property bool busy: saver.running
    readonly property alias entries: list
    // Google only when sync is on, two-way and working.
    readonly property bool googleReady: !!host.sync.googleBook && host.sync.syncOn
                                        && host.sync.twoWay && host.sync.lastSyncOk

    function ofono(path, iface) {
        return Qt.createQmlObject('import Nemo.DBus 2.0; DBusInterface { bus: DBus.SystemBus;'
            + 'service: "org.ofono"; path: "' + path + '"; iface: "' + iface + '" }', importer)
    }

    function open() {
        toGoogle = false
        host.sync.checkSync()
        refresh()
        simText = [null, null]
        simState = [qsTr("READING"), qsTr("READING")]
        var held = [false, false]
        held.forEach(function(unused, n) {
            ofono("/ril_" + n, "org.ofono.SimManager").typedCall("GetProperties", [], function(p) {
                held[n] = p.Present === true
                sim = held
                refresh()
                if (held[n]) readSim(n)
            }, function(name, text) { host.log("ERROR", "SIM " + (n + 1) + " NOT ANSWERING " + name + " " + text) })
        })
    }

    function readSim(n) {
        function answer(text, state) {
            var texts = simText.slice(), states = simState.slice()
            texts[n] = text
            states[n] = state
            simText = texts
            simState = states
            refresh()
            if (waitingFor !== n) return
            waitingFor = -1
            if (text === null) host.message = qsTr("IMPORT ?SIM NOT READ")
            else show(text)
        }
        ofono("/ril_" + n, "org.ofono.Phonebook").typedCall("Import", [],
            host.safe(function(text) {
                var count = VCard.parse(String(text)).filter(function(c) { return !!VCard.label(c) }).length
                host.log("DEBUG", "SIM " + (n + 1) + " ENTRIES " + count)
                answer(String(text), qsTr("%1 CONTACTS").arg(count))
            }),
            function(name, text) { answer(null, qsTr("?NOT READ")); host.log("ERROR", "SIM READ FAILED " + name + " " + text) })
    }

    function refresh() {
        var all = []
        sim.forEach(function(present, n) { if (present) all.push({ label: qsTr("SIM %1").arg(n + 1) + "  " + simState[n], sim: n, path: "" }) })
        function files(model, where) {
            for (var i = 0; model && i < model.count; i++)
                all.push({ label: where + "/" + model.get(i, "fileName"), sim: -1, path: String(model.get(i, "filePath")) })
        }
        files(documents, qsTr("DOCUMENTS"))
        files(downloads, qsTr("DOWNLOADS"))
        for (var c = 0; c < cardFiles.count; c++)
            if (cardFiles.itemAt(c)) files(cardFiles.itemAt(c).files, qsTr("CARD"))
        sources = all
    }

    function screenChanged() {
        if (host.screen === "import") return
        waitingFor = -1
        if (host.message === qsTr("IMPORT READING")) host.message = ""
    }

    property int waitingFor: -1          // a SIM chosen while it was still being read
    function load(i) {
        var source = sources[i]
        if (!source) return
        host.message = qsTr("IMPORT READING")
        if (source.sim < 0) Files.read(source.path, host.safe(show))
        else if (typeof simText[source.sim] === "string") show(simText[source.sim])
        else if (simState[source.sim] !== qsTr("READING")) {     // failed before: try again
            host.message = qsTr("IMPORT ?SIM NOT READ")
            readSim(source.sim)
        } else waitingFor = source.sim
    }

    // Lists what was read. Only entries that look new start out chosen.
    function show(text) {
        if (host.screen !== "import") return      // left while reading
        var known = VCard.index()
        var people = host.contacts.model
        for (var i = 0; i < people.count; i++) {
            var p = people.personByRow(i)
            if (!p) continue
            VCard.note(known, VCard.mark(p.firstName, p.lastName, p.companyName,
                p.phoneDetails.map(function(d) { return d.number }),
                p.emailDetails.map(function(d) { return d.address })))
        }
        var tags = { duplicate: qsTr("DUPLICATE"), name: qsTr("SAME NAME"), number: qsTr("SAME NUMBER") }
        var cards = VCard.parse(text), keep = []
        list.clear()
        skipped = 0
        picked = 0
        cards.forEach(function(c) {
            if (!VCard.label(c)) { skipped++; return }
            var m = VCard.mark(c.first, c.last, c.company, c.phones, c.emails)
            var kind = VCard.match(known, m)
            VCard.note(known, m)                  // repeats within the file count too
            keep.push(c)
            list.append({ name: VCard.label(c), tag: tags[kind] || "", chosen: !kind })
            if (!kind) picked++
        })
        found = keep
        host.log("INFO ", "IMPORT READ " + keep.length + " NEW " + picked + " SKIPPED " + skipped)
        if (!keep.length) { host.message = qsTr("IMPORT ?NOTHING FOUND"); return }
        host.message = ""
        host.importAt = 0
        host.menu = -1
        host.screen = "importlist"
    }

    function toggle(i) {
        if (i < 0 || i >= list.count) return
        var chosen = !list.get(i).chosen
        list.setProperty(i, "chosen", chosen)
        picked += chosen ? 1 : -1
    }

    // ALL and NONE.
    function chooseAll(on) {
        for (var i = 0; i < list.count; i++) list.setProperty(i, "chosen", on)
        picked = on ? list.count : 0
    }

    function changeTarget() {
        if (!toGoogle && !googleReady) { host.message = qsTr("GOOGLE ?NOT SYNCING"); return }
        toGoogle = !toGoogle
    }

    function person(c) {
        var p = personComponent.createObject(importer)
        // HOME and WORK, and for numbers what kind of line it is.
        function mark(d, words, isPhone) {
            function has(word) { return words.indexOf(word) >= 0 }
            if (has("HOME")) d.label = Person.HomeLabel
            else if (has("WORK")) d.label = Person.WorkLabel
            if (!isPhone) return
            if (has("CELL")) d.subTypes = [Person.PhoneSubTypeMobile]
            else if (has("FAX")) d.subTypes = [Person.PhoneSubTypeFax]
            else if (has("PAGER")) d.subTypes = [Person.PhoneSubTypePager]
        }
        function details(values, type, field) {
            return values.map(function(v) {
                var d = { type: type, index: -1 }
                d[field] = v
                mark(d, c.types[v] || [], type === Person.PhoneNumberType)
                return d
            })
        }
        function day(text) {
            var d = text.split("-")
            return new Date(Number(d[0]), Number(d[1]) - 1, Number(d[2]))
        }
        if (toGoogle) p.addressBook = host.sync.googleBook
        p.firstName = c.first
        p.lastName = c.last
        if (c.middle) p.middleName = c.middle
        if (c.prefix) p.namePrefix = c.prefix
        if (c.suffix) p.nameSuffix = c.suffix
        if (c.company) p.companyName = c.company
        if (c.department) p.department = c.department
        if (c.title) p.title = c.title
        if (c.role) p.role = c.role
        if (c.favorite) p.favorite = true
        p.phoneDetails = details(c.phones, Person.PhoneNumberType, "number")
        p.emailDetails = details(c.emails, Person.EmailAddressType, "address")
        p.addressDetails = details(c.addresses, Person.AddressType, "address")
        p.websiteDetails = details(c.websites, Person.WebsiteType, "url")
        p.nicknameDetails = details(c.nicknames, Person.NicknameType, "nickname")
        p.noteDetails = details(c.notes, Person.NoteType, "note")
        p.anniversaryDetails = c.anniversaries.map(function(a) {
            return { type: Person.AnniversaryType, index: -1, originalDate: day(a) }
        })
        if (c.birthday) p.birthday = day(c.birthday)
        return p
    }

    // LOAD: saves the chosen entries, a few at a time.
    function run() {
        if (busy) return
        if (!picked) { host.message = qsTr("IMPORT ?NONE CHOSEN"); return }
        if (toGoogle && !googleReady) { toGoogle = false; host.message = qsTr("GOOGLE ?NOT SYNCING"); return }
        var all = []
        for (var i = 0; i < list.count; i++)
            if (list.get(i).chosen) all.push(person(found[i]))
        queue = all
        host.contacts.changeSynced = toGoogle
        host.sync.mark()
        total = all.length
        host.log("INFO ", "IMPORT " + total + (toGoogle ? " TO GOOGLE" : " TO PHONE"))
        done = toGoogle ? qsTr("IMPORTED %1 TO GOOGLE").arg(total) : qsTr("IMPORTED %1 TO PHONE").arg(total)
        host.screen = "list"
        host.menu = -1
        saver.start()
        step()
    }

    function step() {
        var batch = queue.slice(0, 20)
        queue = queue.slice(20)
        if (!host.contacts.model.savePeople(batch)) {
            saver.stop()
            queue = []
            host.message = qsTr("IMPORT ?FAILED")
            host.log("ERROR", "IMPORT FAILED")
        } else {
            if (!queue.length) saver.stop()
            // Each save that succeeds shows savedText, so it follows the progress.
            host.contacts.savedText = queue.length ? qsTr("IMPORTING %1 OF %2").arg(total - queue.length).arg(total) : done
            if (queue.length) host.message = host.contacts.savedText     // the end waits for its sync
        }
    }

    Timer { id: saver; interval: 1000; repeat: true; onTriggered: importer.host.safe(importer.step)() }
    ListModel { id: list }
    Component { id: personComponent; Person {} }

    FolderListModel {
        id: documents
        folder: "file://" + StandardPaths.documents
        nameFilters: ["*.vcf", "*.VCF"]; showDirs: false
        onCountChanged: importer.refresh()
    }
    FolderListModel {
        id: downloads
        folder: "file://" + StandardPaths.download
        nameFilters: ["*.vcf", "*.VCF"]; showDirs: false
        onCountChanged: importer.refresh()
    }
    // Memory cards are mounted one folder each. Only files at the top of a card are listed.
    FolderListModel { id: cards; folder: "file:///run/media/defaultuser"; showFiles: false }
    Repeater {
        id: cardFiles
        model: cards
        Item {
            readonly property alias files: onCard
            FolderListModel {
                id: onCard
                folder: "file://" + filePath
                nameFilters: ["*.vcf", "*.VCF"]; showDirs: false
                onCountChanged: importer.refresh()
            }
        }
    }
}
