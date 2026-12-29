// RETURN: back to the screen before.
import QtQuick 2.6

Command {
    label: qsTr("RETURN")
    function run() {
        host.nav.goBack()
    }
}
