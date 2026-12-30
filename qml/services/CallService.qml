// Placing calls, and coming back when a call started here ends.
import QtQuick 2.6
import Nemo.DBus 2.0

Item {
    id: caller
    property var host: null
    property string callPath: ""         // the call started here, until it ends

    // Which SIM slots can place a call: a SIM that is registered on a network.
    property var usable: [false, false]
    // The choices offered, and the one in force. A saved SIM that is not usable means the default.
    readonly property var choices: ["default"].concat(["sim1", "sim2"].filter(function(c, n) { return usable[n] }))
    readonly property string sim: choices.indexOf(host.prefs.callSim) >= 0 ? host.prefs.callSim : "default"

    function changeSim(step) {
        var n = choices.length
        host.prefs.setSim(choices[(choices.indexOf(sim) + step + n) % n])
    }

    // Asks both slots, then continues. Only a slot with a SIM has a network to ask about.
    function refresh(then) {
        var found = [false, false], waiting = 2
        function answer(n, ok, state) {
            host.log("DEBUG", "SIM SLOT " + (n + 1) + " " + state)
            found[n] = ok
            if (--waiting) return
            usable = found
            if (then) host.safe(then)()
        }
        function ask(n) {
            ofono("/ril_" + n, "org.ofono.NetworkRegistration").typedCall("GetProperties", [],
                function(p) { answer(n, p.Status === "registered" || p.Status === "roaming", p.Status) },
                // ofono has no network interface for a SIM that is switched off or has no signal yet.
                function(name, text) {
                    answer(n, false, /UnknownMethod/.test(name) ? "NO NETWORK" : name + " " + text)
                })
        }
        ofono("/", "org.nemomobile.ofono.ModemManager").typedCall("GetPresentSims", [],
            function(present) {
                for (var n = 0; n < 2; n++) {
                    if (present[n]) ask(n)
                    else answer(n, false, "NO SIM")
                }
            },
            function() { ask(0); ask(1) })
    }

    // CALL places the call itself, so the phone does not ask first. The number is never logged.
    function call(number) {
        var digits = String(number).replace(/[^0-9+*#]/g, "")
        if (!digits) { host.message = qsTr("CONTACT ?NO NUMBER"); return }
        refresh(function() {
            if (sim === "sim1") dial("/ril_0", digits)
            else if (sim === "sim2") dial("/ril_1", digits)
            else ofono("/", "org.nemomobile.ofono.ModemManager").typedCall("GetDefaultVoiceModem", [],
                function(modem) { dial(String(modem) || "/ril_0", digits) },
                function() { dial("/ril_0", digits) })
        })
    }

    function dial(modem, digits) {
        host.log("DEBUG", "DIAL " + modem + " SIM SETTING " + sim)
        host.message = qsTr("CONTACT CALLING")
        ofono(modem, "org.ofono.VoiceCallManager").typedCall("Dial",
            [{ type: "s", value: digits }, { type: "s", value: "default" }],
            function(path) { callPath = String(path); host.log("INFO ", "CALL STARTED " + modem) },
            function(name, text) { host.message = qsTr("CONTACT ?CALL FAILED"); host.log("ERROR", "CALL FAILED " + modem + " " + name + " " + text) })
    }

    // Only a call started from this app brings it back to the front.
    function callEnded(path) {
        if (!callPath || String(path) !== callPath) return
        callPath = ""
        host.message = ""
        comeBack.restart()
    }

    function ofono(path, iface) {
        return Qt.createQmlObject('import Nemo.DBus 2.0; DBusInterface { bus: DBus.SystemBus;'
            + 'service: "org.ofono"; path: "' + path.replace(/[^a-z0-9_\/]/gi, "") + '";'
            + 'iface: "' + iface + '" }', caller)
    }

    Component.onCompleted: refresh()

    // The phone's call screen closes first, then the app comes forward.
    Timer { id: comeBack; interval: 1000; onTriggered: app.activate() }
    Repeater {
        model: ["/ril_0", "/ril_1"]          // the two SIM slots
        Item {
            DBusInterface {
                bus: DBus.SystemBus; service: "org.ofono"; path: modelData
                iface: "org.ofono.VoiceCallManager"; signalsEnabled: true
                function callRemoved(path) { caller.callEnded(path) }
            }
        }
    }
}
