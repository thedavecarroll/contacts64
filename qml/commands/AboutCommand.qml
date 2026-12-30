// ABOUT: what this app is.
import QtQuick 2.6

Command {
    label: qsTr("ABOUT")
    function run() {
        host.screen = "about"
        host.menu = 0
        host.nav.logs.positionViewAtBeginning()
    }
}
