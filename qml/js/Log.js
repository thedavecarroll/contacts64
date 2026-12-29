.pragma library
// What the logs need: hiding personal data, and naming the file and line a call came from.

// Email addresses and long digit runs (phone numbers, SIM ids) are replaced. Names cannot be
// recognized, so they must never be passed to the log.
function scrub(text) {
    return String(text)
        .replace(/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/g, "<email>")
        .replace(/(^|[^\w])(\+?\d[\d ()\-.]{5,}\d)/g, function(all, before, run) {
            return run.replace(/\D/g, "").length < 7 ? all : before + "<number>"      // not a version
        })
}

// "File.qml:12" for each frame of an error's stack, innermost first.
function frames(stack) {
    return String(stack || "").split("\n").map(function(line) {
        var m = /([^\/@:]+\.(?:qml|js)):(\d+)/.exec(line)
        return m ? m[1] + ":" + m[2] : ""
    }).filter(function(f) { return f })
}
