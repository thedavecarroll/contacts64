// SYS: opens the commands behind it.
import QtQuick 2.6

Command {
    label: qsTr("SYS")
    function run() {
        host.sysOpen = true
        host.menu = 0
    }
}
