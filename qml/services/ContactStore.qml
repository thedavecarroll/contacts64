// The phone's contacts: the list and its order, the shown contact's details, and new entries.
import QtQuick 2.6
import org.nemomobile.contacts 1.0
import "../js/Names.js" as Names

Item {
    id: store
    property var host: null
    property var order: []               // people rows, in the order listed: favorites first
    property int favorites: 0            // how many of them are favorites
    property int focusId: 0              // contact to keep focused when the list is put in order
    property var person: null
    property var details: []             // phone numbers (and emails), no repeats
    property bool showAll: false         // SHOW ALL on the open contact; display only
    property bool isNew: false           // the form is for a new contact
    property string savedText: ""        // what to say once the save succeeds
    property bool changeSynced: false    // and whether that change goes to Google
    function onGoogle(p) { return sources(p).split("\n  ").indexOf(qsTr("GOOGLE")) >= 0 }
    property int accountId: 0            // Google account of the shown contact
    // The accounts library keeps an account as first read, until the app closes.
    property bool accountSeen: false
    property var removeQueue: []         // copies still to delete
    property int removingId: 0
    readonly property string accountName: account.item ? String(account.item.displayName) : ""
    readonly property alias model: people
    readonly property alias drafts: editor.drafts

    function collect() {
        var list = [], seen = {}
        // group is the type of detail: SHOW ALL puts an empty line between types only.
        function add(kind, value, group) {
            var key = kind + value.toLowerCase().replace(/\s/g, "")
            if (value && !seen[key]) {
                seen[key] = true
                list.push({ kind: kind, value: value, group: group || kind })
            }
        }
        if (person) {
            var i
            function info(label, value) {
                var text = value === undefined || value === null ? "" : String(value).trim()
                if (text) add("info", label + "\n" + text, label)
            }
            if (host.prefs.shows("first")) info(qsTr("FIRST NAME"), person.firstName)
            if (host.prefs.shows("last")) info(qsTr("LAST NAME"), person.lastName)
            if (host.prefs.shows("full"))
                info(qsTr("FULL NAME"), [person.namePrefix, person.firstName, person.middleName,
                                   person.lastName, person.nameSuffix]
                                  .filter(function(v) { return !!v }).join(" "))
            if (showAll || host.prefs.shows("company")) info(qsTr("COMPANY"), person.companyName)
            if (showAll || host.prefs.shows("phones"))
                for (i = 0; i < person.phoneDetails.length; i++) add("tel", person.phoneDetails[i].number)
            if (showAll || host.prefs.shows("emails"))
                for (i = 0; i < person.emailDetails.length; i++) add("mail", person.emailDetails[i].address)
            if (showAll || host.prefs.shows("address"))
                for (i = 0; person.addressDetails && i < person.addressDetails.length; i++)
                    info(qsTr("ADDRESS"), person.addressDetails[i].address)
            if ((showAll || host.prefs.shows("birthday")) && person.birthday
                    && !isNaN(new Date(person.birthday).getTime()))
                info(qsTr("BIRTHDAY"), Qt.formatDate(new Date(person.birthday), "yyyy-MM-dd"))
            if (showAll) addAll(info)
        }
        // A heading is shown once for several of the same type.
        for (var n = list.length - 1; n > 0; n--)
            if (list[n].kind === "info" && list[n].group === list[n - 1].group)
                list[n].value = list[n].value.slice(list[n].group.length + 1)
        details = list
        if (host.detail >= list.length) host.detail = 0
    }

    // Everything else the contact holds, except the picture. Reads only.
    function addAll(info) {
        function each(label, items, field) {
            for (var i = 0; items && i < items.length; i++) info(label, items[i][field])
        }
        function day(label, date) {
            if (date && !isNaN(new Date(date).getTime()))
                info(label, Qt.formatDate(new Date(date), "yyyy-MM-dd"))
        }
        info(qsTr("PREFIX"), person.namePrefix)
        info(qsTr("MIDDLE NAME"), person.middleName)
        info(qsTr("SUFFIX"), person.nameSuffix)
        each(qsTr("NICKNAME"), person.nicknameDetails, "nickname")
        info(qsTr("TITLE"), person.title)
        info(qsTr("ROLE"), person.role)
        info(qsTr("DEPARTMENT"), person.department)
        each(qsTr("WEBSITE"), person.websiteDetails, "url")
        var dates = person.anniversaryDetails
        for (var i = 0; dates && i < dates.length; i++) day(qsTr("ANNIVERSARY"), dates[i].originalDate)
        each(qsTr("ACCOUNT"), person.accountDetails, "accountUri")
        each(qsTr("NOTE"), person.noteDetails, "note")
    }

    function nameOf(p) { return Names.shown(p, host.prefs.lastNameFirst) }

    property bool copiesPending: false
    property int copyTries: 0

    // True if every copy of a contact is in an account that is switched off.
    function switchedOff(p, on) {
        if (!p.constituents.length) {
            p.fetchConstituents()            // arrives later; listed until then
            copiesPending = true
            return false
        }
        for (var i = 0; i < p.constituents.length; i++) {
            var part = people.personById(p.constituents[i])
            if (!part) return false
            var book = part.addressBook
            if (book.isLocal || !book.accountId || on[book.accountId]) return false
        }
        return true
    }

    function resort() {
        var keys = [], on = host.sync.enabledAccounts()
        copiesPending = false
        for (var i = 0; i < people.count; i++) {
            var p = people.personByRow(i)
            if (p && switchedOff(p, on)) continue
            keys.push({ row: i, id: p ? p.id : 0, favorite: p && p.favorite ? 1 : 0,
                        key: Names.sortKey(p, host.prefs.sortByLast) })
        }
        keys.sort(function(a, b) { return b.favorite - a.favorite || a.key.localeCompare(b.key) * (host.prefs.reverse ? -1 : 1) || a.row - b.row })
        favorites = keys.filter(function(k) { return k.favorite }).length
        order = keys.map(function(k) { return k.row })
        for (var n = 0; focusId && n < keys.length; n++)
            if (keys[n].id === focusId) host.row = n
        if (host.row >= order.length) host.row = Math.max(0, order.length - 1)
        if (!copiesPending) copyTries = 0
        else if (++copyTries < 30) recheck.restart()
    }

    // The address books a contact comes from. A shown contact merges one or more.
    function sources(p) {
        if (!p) return ""
        var names = [], ids = p.constituents, account = 0
        var phone = qsTr("PHONE"), google = qsTr("GOOGLE")
        for (var i = 0; i < ids.length; i++) {
            var part = people.personById(ids[i])
            if (!part) continue
            var book = part.addressBook
            var name = book.isLocal ? phone : String(book.name).toUpperCase()
            if (host.sync.isGoogle(book)) {
                if (!(host.sync.syncOn && host.sync.googleBook && book.accountId === host.sync.googleBook.accountId))
                    name = qsTr("GOOGLE (OFF)")
                else if (!host.sync.twoWay) name = qsTr("GOOGLE (DOWNLOAD ONLY)")
                else {
                    account = book.accountId
                    name = google
                }
            }
            if (name && names.indexOf(name) < 0) names.push(name)
        }
        accountId = account
        // PHONE first; GOOGLE last, so the account name sits under it.
        names.sort(function(a, b) { return (b === phone) - (a === phone)
                                           || (a === google) - (b === google) })
        return names.join("\n  ")
    }

    // Makes the listed contact the shown one. False if there is none.
    function open(i) {
        var p = people.personByRow(order[i])
        if (!p) return false
        p.ensureComplete()
        p.fetchConstituents()
        person = p
        focusId = 0
        editor.load()
        accountId = 0
        showAll = false
        collect()
        return true
    }

    // Set on every stored copy, since the merged contact cannot be saved itself.
    function toggleFavorite() {
        if (!person) return
        var parts = editor.copies()
        if (!parts) { editor.load(); host.message = qsTr("CONTACT LOADING\nTRY AGAIN"); return }
        var on = !person.favorite
        host.log("DEBUG", "FAVORITE " + on + " CONTACT #" + person.id + " COPIES " + parts.length)
        savedText = on ? qsTr("ADDED TO FAVORITES") : qsTr("REMOVED FROM FAVORITES")
        focusId = person.id
        changeSynced = onGoogle(person)
        host.sync.mark()
        host.message = qsTr("CONTACT SAVING")
        var ok = parts.map(function(p) {
            p.favorite = on
            return people.savePerson(p)
        }).every(function(sent) { return sent })
        host.log("INFO ", "FAVORITE SENT " + ok)
        if (!ok) host.message = qsTr("CONTACT ?NOT SAVED")
    }

    // The entry form. False if the contact is still being read.
    function fillForm(create) {
        if (!create && !person) return false
        isNew = create
        if (editor.fill(create)) return true
        host.message = qsTr("CONTACT LOADING\nTRY AGAIN")
        return false
    }
    function save() { return editor.save() }
    function addChoices() { return editor.choices() }
    function addField(key) { return editor.add(key) }
    function removeField(i) { editor.remove(i) }

    function nameAt(i) { return nameOf(people.personByRow(order[i])) }

    // Places in the list order whose name, company or number matches.
    function find(query) {
        var wanted = String(query).trim().toLowerCase(), found = []
        if (!wanted) return found
        // Only something that looks like a number is matched against numbers.
        var digits = /^[0-9 ()+.*#-]+$/.test(wanted) ? wanted.replace(/[^0-9]/g, "") : ""
        function has(text) { return String(text || "").toLowerCase().indexOf(wanted) >= 0 }
        for (var i = 0; i < order.length; i++) {
            var p = people.personByRow(order[i])
            if (!p) continue
            var match = has(p.firstName + " " + p.lastName) || has(p.lastName + ", " + p.firstName)
                        || has(p.companyName) || has(p.displayLabel)
            for (var n = 0; !match && digits && n < p.phoneDetails.length; n++)
                match = String(p.phoneDetails[n].number).replace(/[^0-9]/g, "").indexOf(digits) >= 0
            if (match) found.push(i)
        }
        return found
    }

    property bool bothPlaces: false      // the shown contact has a phone copy and a Google copy
    property var trimmed: null           // the contact whose phone copy is being deleted
    property var trimmedIds: []

    // The ids of a contact's copies that are on the phone, or else in Google.
    function copiesIn(p, phone) {
        var found = []
        for (var i = 0; i < p.constituents.length; i++) {
            var part = people.personById(p.constituents[i])
            if (part && (phone ? part.addressBook.isLocal : host.sync.isGoogle(part.addressBook)))
                found.push(p.constituents[i])
        }
        return found
    }

    function checkPlaces() {
        bothPlaces = !!person && copiesIn(person, true).length > 0 && copiesIn(person, false).length > 0
    }

    // The database refuses to delete the merged entry that is shown, so each copy behind it
    // (phone, Google) is deleted instead. False if there is nothing to delete.
    function deletePerson(phoneOnly) {
        var p = person
        if (!p) return false
        var queue = []
        if (phoneOnly) queue = copiesIn(p, true)
        else for (var i = 0; i < p.constituents.length; i++) queue.push(p.constituents[i])
        if (!queue.length) return false
        host.log("DEBUG", "DELETE CONTACT #" + p.id + " COPIES " + queue.length)
        removingId = p.id
        changeSynced = !phoneOnly && onGoogle(p)
        trimmed = phoneOnly ? p : null
        trimmedIds = phoneOnly ? queue.slice() : []
        host.sync.mark()
        person = null
        details = []
        host.message = qsTr("CONTACT DELETING")
        removeQueue = queue
        removeNext()
        remover.restart()
        return true
    }

    // Removals made together go to the database as one batch, which it rejects when the
    // copies are in different address books. Hence the pause between them.
    function removeNext() {
        if (!removeQueue.length) {
            remover.stop()
            var left = !!trimmed && trimmedIds.some(function(id) { return trimmed.constituents.indexOf(id) >= 0 })
            for (var i = 0; !trimmed && !left && i < people.count; i++) {
                var shown = people.personByRow(i)
                left = !!shown && shown.id === removingId
            }
            if (left) host.message = qsTr("CONTACT ?NOT DELETED")
            else host.sync.report(trimmed ? qsTr("PHONE COPY DELETED") : qsTr("CONTACT DELETED"), changeSynced)
            if (trimmed) resortSoon.restart()     // it may now be hidden
            host.log(left ? "ERROR" : "INFO ", left ? "DELETE FAILED" : "DELETE OK")
            return
        }
        var queue = removeQueue.slice()
        var part = people.personById(queue.shift())
        removeQueue = queue
        if (part) { people.removePerson(part); host.log("INFO ", "REMOVE SENT") }
        if (trimmed) trimmed.fetchConstituents()     // read again, to see that the copy went
    }

    // Details can arrive after the screen opens.
    Connections {
        target: store.person
        onPhoneDetailsChanged: store.collect()
        onEmailDetailsChanged: store.collect()
        onCompleteChanged: store.collect()
        onConstituentsChanged: editor.load()
    }

    Loader {
        id: account
        active: store.accountId > 0
        source: "AccountName.qml"
        onLoaded: { item.identifier = store.accountId; store.accountSeen = true }
    }
    onAccountIdChanged: if (account.item && accountId > 0) account.item.identifier = accountId

    ContactEditor { id: editor; store: editor.parent }
    Timer { id: remover; interval: 2000; repeat: true; onTriggered: store.host.safe(store.removeNext)() }
    Timer { id: recheck; interval: 500; onTriggered: store.host.safe(store.resort)() }
    Timer { id: resortSoon; interval: 100; onTriggered: store.host.safe(store.resort)() }

    PeopleModel {
        id: people
        filterType: PeopleModel.FilterAll
        onPopulatedChanged: { store.resort(); store.host.log("INFO ", "LOADED " + count) }
        onCountChanged: resortSoon.restart()
        onDataChanged: resortSoon.restart()
        onSavePersonSucceeded: {
            if (store.host.importer.busy) store.host.message = store.savedText
            else store.host.sync.report(store.savedText, store.changeSynced); store.host.log("INFO ", "SAVE OK") }
        onSavePersonFailed: { store.host.message = qsTr("CONTACT ?NOT SAVED"); store.host.log("ERROR", "SAVE FAILED") }
    }
}
