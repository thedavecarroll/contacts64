// NEW: an empty entry.
import QtQuick 2.6

Command {
    label: qsTr("ADD")
    function run() {
        if (!host.contacts.fillForm(true)) return
        host.contacts.isNew = true
        host.field = 0
        host.editing = -1
        host.screen = "form"
        host.menu = -1
    }
}
