// The entry form: its fields, and saving them.
// A shown contact merges one or more stored copies (phone, Google). The database refuses to
// save the merged one, so each change is made to the copies behind it.
import QtQuick 2.6
import org.nemomobile.contacts 1.0

Item {
    id: editor
    property var store: null
    readonly property alias drafts: draftList
    property var removed: ({})           // kinds that had an entry taken off the form

    // In the order the form lists them. "prop" is a single value; "list" may repeat.
    readonly property var kinds: [
        { key: "first", label: qsTr("FIRST"), prop: "firstName" },
        { key: "last", label: qsTr("LAST"), prop: "lastName" },
        { key: "prefix", label: qsTr("PREFIX"), prop: "namePrefix" },
        { key: "middle", label: qsTr("MIDDLE NAME"), prop: "middleName" },
        { key: "suffix", label: qsTr("SUFFIX"), prop: "nameSuffix" },
        { key: "nickname", label: qsTr("NICKNAME"), list: "nicknameDetails", field: "nickname", type: Person.NicknameType },
        { key: "company", label: qsTr("COMPANY"), prop: "companyName" },
        { key: "title", label: qsTr("TITLE"), prop: "title" },
        { key: "role", label: qsTr("ROLE"), prop: "role" },
        { key: "department", label: qsTr("DEPARTMENT"), prop: "department" },
        { key: "phone", label: qsTr("PHONE"), list: "phoneDetails", field: "number", type: Person.PhoneNumberType, hint: "number" },
        { key: "email", label: qsTr("EMAIL"), list: "emailDetails", field: "address", type: Person.EmailAddressType, hint: "link" },
        { key: "address", label: qsTr("ADDRESS"), list: "addressDetails", field: "address", type: Person.AddressType },
        { key: "website", label: qsTr("WEBSITE"), list: "websiteDetails", field: "url", type: Person.WebsiteType, hint: "link" },
        { key: "birthday", label: qsTr("BIRTHDAY"), date: true, hint: "date" },
        { key: "anniversary", label: qsTr("ANNIVERSARY"), list: "anniversaryDetails", field: "originalDate",
          type: Person.AnniversaryType, date: true, hint: "date" },
        { key: "note", label: qsTr("NOTE"), list: "noteDetails", field: "note", type: Person.NoteType }]
    // An address is stored as these six lines.
    readonly property var addressParts: [qsTr("STREET"), qsTr("CITY"), qsTr("STATE"), qsTr("ZIP"),
                                         qsTr("COUNTRY"), qsTr("PO BOX")]

    function kindOf(key) { return kinds.filter(function(k) { return k.key === key })[0] }

    function dayText(value) {
        var d = value ? new Date(value) : null
        return d && !isNaN(d.getTime()) ? Qt.formatDate(d, "yyyy-MM-dd") : ""
    }

    // A date from YYYYMMDD, with or without separators; null if there is no such day.
    function parseDay(text) {
        var digits = String(text).replace(/[^0-9]/g, "")
        if (digits.length !== 8) return null
        var y = Number(digits.slice(0, 4)), m = Number(digits.slice(4, 6)), d = Number(digits.slice(6))
        var day = new Date(y, m - 1, d)
        return day.getMonth() === m - 1 && day.getDate() === d ? day : null
    }

    // The form rows for one entry: six for an address, otherwise one.
    function rowsFor(kind, value, src, group) {
        var label = kind.date ? qsTr("%1 YYYYMMDD").arg(kind.label) : kind.label
        function row(part, text, name) {
            return { kind: kind.key, part: part, group: group, label: name, hint: kind.hint || "text",
                     value: text, was: text, src: src }
        }
        if (kind.key !== "address") return [row(-1, value, label)]
        var lines = value.split("\n")
        return addressParts.map(function(name, i) { return row(i, lines[i] || "", label + " " + name) })
    }

    // The stored copies behind the shown contact, or null until all are read.
    function copies() {
        var ids = store.person ? store.person.constituents : [], list = []
        for (var i = 0; i < ids.length; i++) {
            var p = store.model.personById(ids[i])
            if (!p || !p.complete) return null
            list.push(p)
        }
        return list.length ? list : null
    }

    function load() {
        var ids = store.person ? store.person.constituents : []
        for (var i = 0; i < ids.length; i++) {
            var p = store.model.personById(ids[i])
            if (p) p.ensureComplete()
        }
    }

    // False while the contact is still being read.
    function fill(create) {
        var parts = create ? [] : copies()
        if (!parts) { load(); if (store.person) store.person.fetchConstituents(); return false }
        var rows = []
        function push(more) { rows = rows.concat(more) }
        removed = {}
        kinds.forEach(function(kind) {
            var always = kind.key === "first" || kind.key === "last"
            if (create) {
                if (always || kind.key === "phone") push(rowsFor(kind, "", "", kind.key + " new"))
            } else if (kind.prop) {
                var text = String(store.person[kind.prop] || "")
                if (text || always) push(rowsFor(kind, text, "", kind.key))
            } else if (!kind.list) {                                   // birthday
                for (var p = 0; p < parts.length; p++) {
                    var day = dayText(parts[p].birthday)
                    if (day) { push(rowsFor(kind, day, "", kind.key)); break }
                }
            } else {
                // The same entry held by two copies is listed once, and edited in both.
                var found = [], at = {}
                parts.forEach(function(part) {
                    var items = part[kind.list] || []
                    for (var i = 0; i < items.length; i++) {
                        var value = kind.date ? dayText(items[i][kind.field]) : String(items[i][kind.field])
                        var source = part.id + ":" + items[i].index
                        if (at[value] === undefined) { at[value] = found.length; found.push({ value: value, src: [source] }) }
                        else found[at[value]].src.push(source)
                    }
                })
                found.forEach(function(e, n) { push(rowsFor(kind, e.value, e.src.join(","), kind.key + " " + n)) })
            }
        })
        draftList.clear()
        rows.forEach(function(r) { draftList.append(r) })
        return true
    }

    function rows() {
        var list = []
        for (var i = 0; i < draftList.count; i++) list.push(draftList.get(i))
        return list
    }

    // What ADD offers: anything that repeats, and whatever single value is not on the form.
    function choices() {
        var have = rows().map(function(r) { return r.kind })
        return kinds.filter(function(k) { return k.list || have.indexOf(k.key) < 0 })
    }

    // Adds an empty entry and returns its row.
    function add(key) {
        var at = draftList.count
        rowsFor(kindOf(key), "", "", key + " new" + at).forEach(function(r) { draftList.append(r) })
        return at
    }

    function remove(i) {
        if (i < 0 || i >= draftList.count) return
        var row = draftList.get(i), key = row.kind, group = row.group
        if (key === "first" || key === "last") { draftList.setProperty(i, "value", ""); return }
        var gone = removed
        gone[key] = true
        removed = gone
        for (var n = draftList.count - 1; n >= 0; n--)
            if (draftList.get(n).group === group) draftList.remove(n)
    }

    // The form's entries of one kind, an address put back together.
    function entries(key) {
        var list = [], at = {}
        rows().forEach(function(r) {
            if (r.kind !== key) return
            if (at[r.group] === undefined) {
                at[r.group] = list.length
                list.push({ values: [], src: r.src, changed: false })
            }
            var e = list[at[r.group]]
            e.values.push(r.value.trim())
            if (r.value !== r.was) e.changed = true
        })
        list.forEach(function(e) {
            e.value = e.values.join("\n")
            e.empty = !e.values.join("")
        })
        return list
    }

    // Puts the changed fields into the copies, and returns those that changed.
    function apply(parts, home) {
        var dirty = []
        function touch(p) { if (dirty.indexOf(p) < 0) dirty.push(p) }
        kinds.forEach(function(kind) {
            var list = entries(kind.key)
            var changed = removed[kind.key] === true || list.some(function(e) { return e.changed })
            if (!changed) return
            if (!kind.list) {
                var entry = list[0], text = entry && !entry.empty ? entry.value : ""
                var held = parts.filter(function(p) {
                    return kind.prop ? !!p[kind.prop] : !!dayText(p.birthday)
                })
                if (text && held.indexOf(home) < 0 && !held.length) held = [home]
                held.forEach(function(p) {
                    if (kind.prop) p[kind.prop] = text
                    else p.birthday = text ? parseDay(text) : undefined
                    touch(p)
                })
                return
            }
            parts.forEach(function(part) {
                var items = part[kind.list] || [], keep = [], differs = false
                for (var i = 0; i < items.length; i++) {
                    var source = part.id + ":" + items[i].index
                    var match = list.filter(function(e) { return e.src.split(",").indexOf(source) >= 0 })[0]
                    if (!match || match.empty) { differs = true; continue }
                    if (match.changed) {
                        items[i][kind.field] = kind.date ? parseDay(match.value) : match.value
                        differs = true
                    }
                    keep.push(items[i])
                }
                if (part === home) list.forEach(function(e) {
                    if (e.src || e.empty) return
                    var item = { type: kind.type, index: -1 }
                    item[kind.field] = kind.date ? parseDay(e.value) : e.value
                    keep.push(item)
                    differs = true
                })
                if (differs) { part[kind.list] = keep; touch(part) }
            })
        })
        return dirty
    }

    // False if nothing was sent and the form should stay.
    function save() {
        var host = store.host, isNew = store.isNew, sync = host.sync
        var all = rows()
        var bad = all.filter(function(r) { return r.hint === "date" && r.value.trim() && !parseDay(r.value) })
        if (bad.length) { host.message = qsTr("DATE ?USE YYYYMMDD"); return false }
        var named = all.some(function(r) {
            return r.value.trim() && (!isNew || r.kind === "first" || r.kind === "last" || r.kind === "company")
        })
        if (!named) { host.message = qsTr("CONTACT ?NAME NEEDED"); return false }

        var parts = isNew ? [personComponent.createObject(editor)] : copies()
        if (!parts) { host.message = qsTr("CONTACT ?NOT SAVED"); return false }

        // A new contact goes to Google only when sync is on and working, otherwise to the phone.
        // An edited one stays where it is.
        var places = isNew ? [] : store.sources(store.person).split("\n  ")
        var toGoogle = sync.lastSyncOk && (isNew ? !!sync.googleBook && sync.syncOn && sync.twoWay
                                                 : places.indexOf(qsTr("GOOGLE")) >= 0)
        var downloadOnly = isNew ? sync.syncOn && !sync.twoWay
                                 : places.indexOf(qsTr("GOOGLE (DOWNLOAD ONLY)")) >= 0
        if (toGoogle && isNew) parts[0].addressBook = sync.googleBook

        // New entries go to the Google copy if it syncs, else the phone's.
        function first(test) { return parts.filter(test)[0] }
        var home = (toGoogle && !isNew ? first(function(p) { return sync.isGoogle(p.addressBook) }) : null)
                   || first(function(p) { return !isNew && p.addressBook.isLocal }) || parts[0]

        var dirty = apply(parts, home)
        host.log("DEBUG", "SAVE NEW " + isNew + " COPIES " + parts.length + " CHANGED " + dirty.length
                 + " GOOGLE " + toGoogle + " FIELDS " + all.map(function(r) { return r.kind }).join(","))
        if (!dirty.length && !isNew) { store.savedText = qsTr("NO CHANGES"); host.message = store.savedText; return true }
        store.changeSynced = isNew ? toGoogle : places.indexOf(qsTr("GOOGLE")) >= 0
        store.savedText = store.changeSynced ? qsTr("SAVED TO GOOGLE")
                        : downloadOnly ? qsTr("SAVED TO PHONE\nSYNC IS TO DEVICE ONLY") : qsTr("SAVED TO PHONE")
        host.message = qsTr("CONTACT SAVING")
        sync.mark()
        var sent = (isNew ? parts : dirty).map(function(p) { return store.model.savePerson(p) })
        var ok = sent.every(function(s) { return s })
        host.log("INFO ", "SAVE SENT " + ok + " COPIES " + sent.length)
        if (!ok) { host.message = qsTr("CONTACT ?NOT SAVED"); return false }
        return true
    }

    ListModel { id: draftList }
    Component { id: personComponent; Person {} }
}
