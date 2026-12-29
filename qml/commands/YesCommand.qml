// YES: deletes the shown contact.
import QtQuick 2.6

Command {
    label: qsTr("YES")
    function run() { host.sync.whenIdle(remove) }

    function remove() {
        if (!host.contacts.deletePerson()) {
            host.message = qsTr("CONTACT ?NOT DELETED")
            host.screen = "contact"
            host.menu = -1
            return
        }
        host.screen = "list"
        host.sysOpen = false
        host.menu = -1
    }
}
