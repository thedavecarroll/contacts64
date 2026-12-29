.pragma library
// Reading what the phone's sync service (Buteo) reports.

// The job is disabled when the account, or only its contact sync, is switched off.
function isEnabled(xml) {
    var keys = String(xml).match(/<key\b[^>]*>/g) || []
    for (var i = 0; i < keys.length; i++)
        if (keys[i].indexOf('name="enabled"') >= 0) return keys[i].indexOf('value="true"') >= 0
    return false
}

// With two-way sync off, the plugin downloads only. Two-way is its default.
function isTwoWay(xml) {
    var keys = String(xml).match(/<key\b[^>]*>/g) || []
    for (var i = 0; i < keys.length; i++)
        if (keys[i].indexOf('name="Sync Direction"') >= 0)
            return keys[i].indexOf('value="from-remote"') < 0
    return true
}

// Buteo's SyncStatus enum, in order from 0.
var statusNames = ["QUEUED", "STARTED", "PROGRESS", "ERROR", "DONE",
    "ABORTED", "CANCELLED", "STOPPING", "NOTPOSSIBLE", "AUTHENTICATION_FAILURE",
    "DATABASE_FAILURE", "CONNECTION_ERROR", "SERVER_FAILURE", "BAD_REQUEST",
    "PLUGIN_ERROR", "PLUGIN_TIMEOUT"]

function statusName(status) { return statusNames[status] || "UNKNOWN" }

// What to show for a failed status; undefined if the status is not a failure.
function errorText(status) {
    return { 3: "", 5: qsTr("STOPPED"), 6: qsTr("CANCELLED"), 8: qsTr("NOT POSSIBLE"), 9: qsTr("SIGN-IN"),
             10: qsTr("DATABASE"), 11: qsTr("NO CONNECTION"), 12: qsTr("SERVER"), 13: qsTr("BAD REQUEST"),
             14: qsTr("PLUGIN"), 15: qsTr("TIMED OUT") }[status]
}

function transferLine(database, type, count) {
    return (database === 0 ? "PHONE " : "GOOGLE ")
        + (["ADDED", "CHANGED", "DELETED", "FAILED"][type] || "?") + " " + count
}

// Counts and codes from a result, as log lines.
function resultLines(xml) {
    var s = String(xml)
    function attr(tag, name) {
        var m = tag.match(new RegExp("\\b" + name + '="(\\d+)"'))
        return m ? m[1] : "?"
    }
    var head = (s.match(/<syncresults\b[^>]*>/) || [""])[0]
    var lines = ["RESULT MAJOR " + attr(head, "majorcode") + " MINOR " + attr(head, "minorcode")]
    var sides = s.match(/<(local|remote)\b[^>]*>/g) || []
    for (var i = 0; i < sides.length; i++)
        lines.push((sides[i].indexOf("<local") === 0 ? "PHONE" : "GOOGLE")
                   + " ADDED " + attr(sides[i], "added")
                   + " CHANGED " + attr(sides[i], "modified")
                   + " DELETED " + attr(sides[i], "deleted"))
    if (!sides.length) lines.push("NO ITEMS CHANGED")
    return lines
}
