// SETUP: the settings screen.
import QtQuick 2.6

Command {
    label: qsTr("SETUP")
    function run() {
        host.screen = "setup"
        host.menu = -1
        host.setupRow = 0
        host.sync.readSchedule()
        host.google.read()
        host.calls.refresh()
        host.nav.setupView.positionViewAtBeginning()
    }
}
