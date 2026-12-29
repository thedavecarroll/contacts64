// EDIT: the shown contact's name and numbers.
import QtQuick 2.6

Command {
    label: qsTr("EDIT")
    function run() {
        if (!host.contacts.fillForm(false)) return
        host.field = 0
        host.editing = -1
        host.screen = "form"
        host.menu = -1
    }
}
