// LOG: the list of logs.
import QtQuick 2.6

Command {
    label: qsTr("LOG")
    function run() {
        host.logRow = 0
        host.screen = "logmenu"
        host.menu = -1
    }
}
