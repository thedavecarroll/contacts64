.pragma library
// How a contact's name is shown and sorted. The contact itself is never changed.

function part(value) { return String(value || "").trim() }

function shown(p, lastNameFirst) {
    if (!p) return ""
    var first = part(p.firstName), last = part(p.lastName)
    var name = first && last ? (lastNameFirst ? last + ", " + first : first + " " + last)
                             : first || last || String(p.displayLabel || "")
    return name.toUpperCase()
}

function sortKey(p, byLast) {
    if (!p) return ""
    var first = part(p.firstName), last = part(p.lastName)
    var key = byLast ? (last + " " + first) : (first + " " + last)
    return (key.trim() || String(p.displayLabel || "")).toLowerCase()
}
