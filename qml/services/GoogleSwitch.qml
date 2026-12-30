// GOOGLE CONTACTS in SETUP: turns the account's contact sync on and off.
import QtQuick 2.6

Item {
    id: toggle
    property var host: null
    property int account: 0              // the sync job names its account
    readonly property var item: loader.item
    readonly property string value: !host.sync.syncProfile ? qsTr("NONE")
                                    : !item || !item.loaded || item.saving ? "..."
                                    : item.on ? qsTr("ON") : qsTr("OFF")

    // Called when SETUP opens.
    function read() {
        if (!host.sync.syncProfile) return
        host.sync.msyncd().typedCall("syncProfile", [{ type: "s", value: host.sync.syncProfile }], host.safe(function(xml) {
            var keys = String(xml).match(/<key\b[^>]*>/g) || []
            for (var i = 0; i < keys.length; i++)
                if (keys[i].indexOf('name="accountid"') >= 0)
                    account = Number((/value="(\d+)"/.exec(keys[i]) || [0, 0])[1])
        }), function(name, text) { host.log("ERROR", "ACCOUNT LOOKUP FAILED " + name + " " + text) })
    }

    function change() {
        if (!item || !item.loaded || item.saving) return
        var value = !item.on
        host.log("INFO ", "GOOGLE CONTACTS SET " + value)
        if (!item.turn(value)) host.message = qsTr("ACCOUNT ?DISABLED\nENABLE IT IN SETTINGS")
    }

    function saved(ok) {
        host.log(ok ? "INFO " : "ERROR", "GOOGLE CONTACTS SAVED " + ok)
        if (!ok) { host.message = qsTr("ACCOUNT ?NOT SAVED"); return }
        settle.restart()                 // the sync job follows the account shortly after
    }

    Loader {
        id: loader
        active: toggle.account > 0
        source: "AccountSwitch.qml"
        onLoaded: {
            item.saved.connect(toggle.saved)
            item.identifier = toggle.account
        }
    }
    Timer {
        id: settle
        interval: 1500
        onTriggered: toggle.host.safe(function() {
            toggle.host.sync.reloadBooks()
            toggle.host.sync.checkSync()
            toggle.host.contacts.resort()
        })()
    }
}
