// LOG: opens the app log, with tabs for the others.
import QtQuick 2.6

Command {
    label: qsTr("LOG")
    function run() {
        host.openLog(0)
    }
}
