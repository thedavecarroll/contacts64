// HELP: the keys and the troubleshooting screens.
import QtQuick 2.6

Command {
    label: qsTr("HELP")
    function run() {
        host.screen = "help"
        host.menu = 0
    }
}
