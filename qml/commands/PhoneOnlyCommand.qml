// PHONE ONLY: deletes the shown contact's phone copy. The Google copy stays.
import QtQuick 2.6

Command {
    label: qsTr("PHONE ONLY")
    function run() { host.sync.whenIdle(remove) }

    function remove() {
        if (!host.contacts.deletePerson(true)) {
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
