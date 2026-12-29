.pragma library
// Reading vCards (from a file or the SIM) and telling which are already held.
// Covers versions 2.1 (versit), 3.0 (RFC 2426) and 4.0 (RFC 6350).

// 2.1 escapes only ";" and "\"; later versions also write a new line as "\n".
function unescape(v, old) {
    return v.replace(old ? /\\([;\\])/g : /\\(.)/g, function(all, c) {
        return !old && (c === "n" || c === "N") ? "\n" : c
    }).trim()
}

// Splits on a separator (";" or ",") that is not escaped. The parts stay escaped.
function split(v, separator) {
    var list = [""]
    for (var i = 0; i < v.length; i++) {
        if (v[i] === "\\" && i + 1 < v.length) list[list.length - 1] += v[i] + v[++i]
        else if (v[i] === separator) list.push("")
        else list[list.length - 1] += v[i]
    }
    return list
}

// The ";" parts of a value. Later versions allow a "," list within one; it reads as words.
function fields(v, old) {
    return split(v, ";").map(function(part) {
        return old ? unescape(part, old)
                   : split(part, ",").map(function(p) { return unescape(p, old) }).join(" ").trim()
    })
}

// Quoted-printable, as vCard 2.1 files use for anything beyond plain letters. Bytes that are
// not UTF-8, or a file that says Latin-1 or Windows, are read one byte to a letter.
function unquote(v, head) {
    var bytes = v.replace(/%/g, "%25").replace(/=([0-9A-Fa-f]{2})/g, "%$1")
    if (!/CHARSET=(ISO-8859|WINDOWS|CP125)/i.test(head))
        try { return decodeURIComponent(bytes).replace(/\r\n?/g, "\n") } catch (e) {}
    return v.replace(/=([0-9A-Fa-f]{2})/g, function(all, hex) { return String.fromCharCode(parseInt(hex, 16)) })
            .replace(/\r\n?/g, "\n")
}

// The TYPE words of a property, written "TYPE=HOME,CELL" or bare as in 2.1.
function types(params) {
    var list = []
    params.forEach(function(p) {
        var at = p.indexOf("=")
        if (at >= 0 && p.slice(0, at).toUpperCase() !== "TYPE") return
        p.slice(at + 1).replace(/"/g, "").split(",").forEach(function(t) { list.push(t.toUpperCase()) })
    })
    return list
}

// Each property with the physical lines it spans. A quoted-printable value goes on after a
// trailing "=", and the next line is all content; other values go on in indented lines.
function properties(text) {
    var list = [], current = null
    String(text).replace(/\r\n?/g, "\n").split("\n").forEach(function(line) {
        if (current && current.quoted && /=$/.test(current.value)) {
            current.value = current.value.slice(0, -1) + line
            current.lines.push(line)
        } else if (current && /^[ \t]/.test(line)) {
            current.value += line.slice(1)
            current.lines.push(line)
        } else if (line) {
            current = { value: line, lines: [line], quoted: /QUOTED-PRINTABLE/i.test(line.split(":")[0]) }
            list.push(current)
        }
    })
    return list
}

function keyOf(head) { return head.split(";")[0].split(".").pop().toUpperCase() }

// Whether two numbers or addresses are the same entry.
function sameAs(key, value) {
    return key === "TEL" ? value.replace(/[^0-9+*#]/g, "") : value.toLowerCase()
}

// An export without the picture, the sync service's own fields, or repeated entries.
function tidy(card) {
    var seen = {}
    return properties(card).filter(function(p) {
        var colon = p.value.indexOf(":")
        var key = keyOf(p.value.slice(0, colon < 0 ? p.value.length : colon))
        if (key === "PHOTO" || (key.indexOf("X-QTPROJECT") === 0 && key !== "X-QTPROJECT-FAVORITE")) return false
        if (key !== "TEL" && key !== "EMAIL" && key !== "URL") return true
        var entry = key + " " + sameAs(key, p.value.slice(colon + 1))
        if (seen[entry]) return false
        seen[entry] = true
        return true
    }).map(function(p) { return p.lines.join("\r\n") + "\r\n" }).join("")
}

function addOnce(list, key, value) {
    if (!list.some(function(v) { return sameAs(key, v) === sameAs(key, value) })) list.push(value)
}

// "types" holds the TYPE words of each number, address and email, by the value.
function blank() {
    return { first: "", last: "", middle: "", prefix: "", suffix: "", full: "", company: "", department: "",
             title: "", role: "", birthday: "", anniversaries: [], favorite: false, old: false, types: {},
             phones: [], emails: [], addresses: [], websites: [], nicknames: [], notes: [] }
}

function parse(text) {
    var found = [], c = null, nested = 0
    properties(text).forEach(function(property) {
        var line = property.value
        var colon = line.indexOf(":")
        if (colon < 0) return
        var head = line.slice(0, colon).split(";")
        var key = head[0].split(".").pop().toUpperCase()
        var raw = line.slice(colon + 1)
        if (/QUOTED-PRINTABLE/i.test(head.join(";"))) raw = unquote(raw, head.join(";"))

        // A 2.1 card may hold another person's card (AGENT). That one is passed over.
        if (key === "BEGIN" && /VCARD/i.test(raw)) { if (c) nested++; else c = blank(); return }
        if (!c) return
        if (key === "END") {
            if (nested) nested--
            else { name(c); found.push(c); c = null }
            return
        }
        if (nested || key === "AGENT") return

        if (key === "VERSION") c.old = raw.trim() === "2.1"
        else if (key === "N") {
            var n = fields(raw, c.old)
            c.last = n[0] || ""; c.first = n[1] || ""; c.middle = n[2] || ""; c.prefix = n[3] || ""; c.suffix = n[4] || ""
        }
        else if (key === "ADR") {
            var a = fields(raw, c.old)
            var street = [a[2], a[1]].filter(function(v) { return !!v }).join(" ")
            var parts = [street, a[3] || "", a[4] || "", a[5] || "", a[6] || "", a[0] || ""]
            var address = parts.map(function(v) { return v.replace(/\n/g, " ") }).join("\n")
            if (parts.join("")) { c.addresses.push(address); c.types[address] = types(head.slice(1)) }
        }
        else if (key === "ORG") {
            var org = fields(raw, c.old)
            c.company = org[0] || ""
            c.department = org.slice(1).filter(function(v) { return !!v }).join(", ")
        }
        else if (key === "NICKNAME" || key === "X-NICKNAME") {
            split(raw, ",").forEach(function(v) { var nick = unescape(v, c.old); if (nick) addOnce(c.nicknames, key, nick) })
        }
        else {
            var value = unescape(raw, c.old)
            if (!value) return
            if (key === "FN") c.full = value
            else if (key === "TITLE") c.title = value
            else if (key === "ROLE") c.role = value
            else if (key === "TEL") {
                var number = value.replace(/^tel:/i, "").split(";")[0]     // 4.0 may write a tel: link
                addOnce(c.phones, key, number)
                c.types[number] = types(head.slice(1))
            }
            else if (key === "EMAIL") { addOnce(c.emails, key, value); c.types[value] = types(head.slice(1)) }
            else if (key === "URL") addOnce(c.websites, key, value)
            else if (key === "NOTE") c.notes.push(value)
            else if (key === "X-QTPROJECT-FAVORITE") c.favorite = /^true/i.test(value)
            else if (key === "BDAY" || key === "ANNIVERSARY" || key === "X-ANNIVERSARY") {
                var label = key === "BDAY" ? "BIRTHDAY" : "ANNIVERSARY"
                var d = value.match(/^(\d{4})-?(\d\d)-?(\d\d)/)
                if (!d) c.notes.push(label + " " + value)          // no year: kept as a note
                else if (key === "BDAY") c.birthday = d[1] + "-" + d[2] + "-" + d[3]
                else c.anniversaries.push(d[1] + "-" + d[2] + "-" + d[3])
            }
        }
    })
    return found
}

// A card with only a display name has it split at the last space.
function name(c) {
    if (c.first || c.last || !c.full || c.full === c.company) return
    var space = c.full.lastIndexOf(" ")
    c.first = space < 0 ? c.full : c.full.slice(0, space)
    c.last = space < 0 ? "" : c.full.slice(space + 1)
}

function label(c) {
    return (c.first + " " + c.last).trim() || c.company || c.phones[0] || c.emails[0] || ""
}

// What two entries are compared by. A number counts by its last ten digits.
function mark(first, last, company, phones, emails) {
    return { name: ((first + " " + last).trim() || String(company || "")).toLowerCase(),
             phones: phones.map(function(p) { return String(p).replace(/[^0-9]/g, "").slice(-10) })
                           .filter(function(p) { return !!p }),
             emails: emails.map(function(e) { return String(e).toLowerCase() }) }
}

// An index of marks, so that a long file is not compared entry by entry.
function index() { return { names: {}, contacts: {} } }

function note(known, m) {
    var at = "=" + m.name
    if (m.name) known.names[at] = true
    m.phones.concat(m.emails).forEach(function(c) {
        var list = known.contacts["=" + c] || (known.contacts["=" + c] = [])
        list.push(m.name)
    })
}

// "" for a new entry, else "duplicate", "name" or "number".
function match(known, m) {
    var shared = m.phones.concat(m.emails)
    var sameName = !!m.name && known.names["=" + m.name] === true
    var sameContact = false, both = false
    shared.forEach(function(c) {
        var names = known.contacts["=" + c]
        if (!names) return
        sameContact = true
        if (names.indexOf(m.name) >= 0) both = true
    })
    if (both || (sameName && !shared.length)) return "duplicate"
    return sameName ? "name" : sameContact ? "number" : ""
}
