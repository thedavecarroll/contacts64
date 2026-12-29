.pragma library
// Theme colors are "#rrggbb" strings.

// 1 is no difference, 21 is black on white.
function contrast(a, b) {
    function light(hex) {
        var sum = 0, weight = [0.2126, 0.7152, 0.0722]
        for (var i = 0; i < 3; i++) {
            var v = parseInt(hex.substr(1 + i * 2, 2), 16) / 255
            sum += weight[i] * (v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4))
        }
        return sum
    }
    var x = light(a) + 0.05, y = light(b) + 0.05
    return x > y ? x / y : y / x
}

// Text must stand out from what it is drawn on, and the selection bar from the background.
function readable(c) {
    return contrast(c.ink, c.paper) >= 2 && contrast(c.typed, c.paper) >= 2
        && contrast(c.selected, c.selection) >= 2 && contrast(c.selection, c.paper) >= 1.5
}

// The saved custom theme, or null if it is missing, invalid or unreadable.
function parse(value, roles) {
    var parts = typeof value === "string" ? value.split(",") : []
    if (parts.length !== roles.length) return null
    var c = { name: qsTr("CUSTOM") }
    for (var i = 0; i < parts.length; i++) {
        if (!/^#[0-9a-f]{6}$/i.test(parts[i])) return null
        c[roles[i].key] = parts[i]
    }
    return readable(c) ? c : null
}

function copy(from, roles) {
    var c = {}
    for (var i = 0; i < roles.length; i++) c[roles[i].key] = String(from[roles[i].key])
    return c
}

function channel(hex, n) {
    return parseInt(hex.substr(1 + n * 2, 2), 16)
}

// Returns the colors after the step, and what to tell the user.
function step(colors, role, n, amount) {
    var value = channel(colors[role], n), direction = amount > 0 ? 1 : -1
    var next = Math.max(0, Math.min(255, value + amount))
    var skipped = false
    while (next !== value) {
        var c = {}
        for (var key in colors) c[key] = colors[key]
        var hex = (next < 16 ? "0" : "") + next.toString(16)
        c[role] = c[role].substr(0, 1 + n * 2) + hex + c[role].substr(3 + n * 2)
        if (readable(c)) return { colors: c, message: skipped ? qsTr("SKIPPED UNREADABLE") : "" }
        skipped = true
        if (next + direction < 0 || next + direction > 255) return { colors: colors, message: qsTr("?CANNOT READ THAT") }
        next += direction
    }
    return { colors: colors, message: "" }
}
