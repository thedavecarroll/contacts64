// DELETE: asks first. NO is focused, so that pressing select again does nothing.
import QtQuick 2.6

Command {
    label: qsTr("DELETE")
    function run() {
        host.contacts.checkPlaces()
        host.screen = "confirm"
        host.menu = 1
    }
}
