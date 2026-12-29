// SAVE on the theme screen: keeps the custom colors.
import QtQuick 2.6

Command {
    label: qsTr("SAVE")
    function run() {
        host.prefs.saveColors()
        host.message = qsTr("THEME SAVED")
    }
}
