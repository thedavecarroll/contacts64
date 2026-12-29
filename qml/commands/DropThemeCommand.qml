// RESET on the theme screen: drops unsaved colors.
import QtQuick 2.6

Command {
    label: qsTr("RESET")
    function run() {
        host.prefs.draft = null
        host.message = qsTr("CHANGES DROPPED")
    }
}
