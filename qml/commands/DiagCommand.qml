// DIAG: runs the checks.
import QtQuick 2.6

Command {
    label: qsTr("DIAG")
    function run() {
        host.screen = "diag"
        host.menu = 0
        host.startDiag()
    }
}
