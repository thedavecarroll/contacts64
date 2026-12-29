.pragma library
// Reading and writing text files. Both finish later.

function read(path, then) {
    var x = new XMLHttpRequest()
    x.onreadystatechange = function() {
        if (x.readyState === XMLHttpRequest.DONE) then(x.responseText)
    }
    x.open("GET", "file://" + encodeURI(path))
    x.send()
}

function write(path, text) {
    var x = new XMLHttpRequest()
    x.open("PUT", "file://" + encodeURI(path))
    x.send(text)
}

// The log lines dated no earlier than the given day.
function linesSince(text, day) {
    return String(text).split("\n").filter(function(line) {
        return /^\d{4}-\d\d-\d\d /.test(line) && line.slice(0, 10) >= day
    }).map(function(line) { return line + "\n" }).join("")
}
