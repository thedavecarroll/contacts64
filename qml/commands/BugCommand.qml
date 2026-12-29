// BUG REPORT: what a bug report asks for, with what the app already knows filled in.
import QtQuick 2.6

Command {
    label: qsTr("BUG REPORT")

    property string phone: ""
    property string system: ""
    property Connections watch: Connections {
        target: host
        onBugDiagChanged: if (host.screen === "bug") show()
    }

    function run() {
        host.menu = 0
        host.screen = "bug"
        host.startBugDiag()
        show()
        host.nav.logs.positionViewAtBeginning()
        // Either may be unreadable inside the sandbox, so each is filled in as it arrives.
        host.readFile("/etc/hw-release", function(text) { phone = value(text, "NAME"); show() })
        host.readFile("/etc/os-release", function(text) { system = value(text, "VERSION_ID"); show() })
    }

    function value(text, key) {
        var found = new RegExp("^" + key + '="?([^"\\n]*)', "m").exec(String(text))
        return found ? found[1] : ""
    }

    // The bug form, with its fields filled in. The names are the form's field ids.
    function link(fields) {
        return Object.keys(fields).reduce(function(url, key) {
            if (!fields[key]) return url
            // These need no escaping in a query, and each escape makes the QR code denser.
            var text = encodeURIComponent(fields[key]).replace(/%20/g, "+").replace(/%2C/g, ",")
                                                      .replace(/%3A/g, ":").replace(/%2F/g, "/")
            return url + "&" + key + "=" + text
        }, "https://github.com/thedavecarroll/contacts64/issues/new?template=bug_report.yml")
    }

    function show() {
        var errors = host.logText.split("\n").filter(function(line) { return line.indexOf(" ERROR ") === 23 })
                         .slice(-3).reverse().map(function(line) { return line.slice(11, 16) + " " + line.slice(30) })
        var unknown = qsTr("SEE SETTINGS, ABOUT PRODUCT")
        var fields = { version: app.appVersion,
                       phone: [phone, system ? "Sailfish OS " + system : ""].filter(function(s) { return s }).join(", ") }
        if (host.bugDiag) {
            var diag = host.bugDiag.split("\n").concat(errors.map(function(e) { return "error " + e }))
            // Kept small enough to scan; the oldest errors go first.
            do { fields.diag = diag.join("\n"); diag.pop() } while (link(fields).length > 520 && diag.length)
        }
        host.bugLink = link(fields)

        host.bugLines = [
            host.bugDiag ? qsTr("TO SCAN, CHOOSE QR CODE, OR GO TO:") : qsTr("COLLECTING, WAIT TO SCAN..."),
            "github.com/thedavecarroll/contacts64/issues",
            qsTr("THE CODE FILLS IN THESE:"),
            " ",
            qsTr("VERSION: %1").arg(app.appVersion),
            qsTr("PHONE: %1").arg(phone ? phone.toUpperCase() : unknown),
            qsTr("SAILFISH OS: %1").arg(system || unknown),
            qsTr("DIAGNOSTICS:")
        ].concat((fields.diag || "...").toUpperCase().split("\n"), [
            " ",
            qsTr("YOU ADD:"),
            qsTr("WHAT HAPPENED, AND ANY STATUS MESSAGE"),
            qsTr("WHAT YOU EXPECTED"),
            qsTr("STEPS TO MAKE IT HAPPEN AGAIN"),
            qsTr("CONTACT STORED IN: GOOGLE, PHONE OR BOTH"),
            " ",
            qsTr("LOG LINES: SET DEBUG TO ENABLED IN SETUP, REPEAT THE PROBLEM, THEN COPY FROM:"),
            host.debugPath,
            " ",
            qsTr("LEAVE OUT REAL NAMES, NUMBERS AND ADDRESSES.")
        ])
    }
}
