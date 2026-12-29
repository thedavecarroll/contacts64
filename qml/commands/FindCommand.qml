// FIND: search the contacts.
import QtQuick 2.6

Command {
    label: qsTr("FIND")
    function run() {
        host.screen = "find"
        host.menu = -1
        host.nav.findView.start()
    }
}
