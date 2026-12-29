// SAVE on an entry: stores the contact.
import QtQuick 2.6

Command {
    label: qsTr("SAVE")
    function run() {
        if (host.editing >= 0) host.stopTyping()
        // What to say depends on the sync state, so it is read first.
        host.sync.whenIdle(function() { host.sync.checkSync(store) })
    }

    function store() {
        if (host.screen !== "form") return    // left while the state was being read
        if (host.contacts.save()) host.leaveForm()
    }
}
