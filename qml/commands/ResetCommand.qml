// RESET in SETUP: every setting back to its default.
import QtQuick 2.6

Command {
    label: qsTr("RESET ALL")
    function run() {
        host.prefs.resetSettings()
        host.row = 0
        host.contacts.resort()
        host.message = qsTr("SETUP RESET")
    }
}
