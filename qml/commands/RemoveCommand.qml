// REMOVE on an entry: takes the selected field off. SAVE makes it so.
import QtQuick 2.6

Command {
    label: qsTr("REMOVE FIELD")
    function run() {
        if (host.editing >= 0) host.stopTyping()
        host.contacts.removeField(host.field)
        host.field = Math.max(0, Math.min(host.field, host.contacts.drafts.count - 1))
        host.menu = -1
    }
}
