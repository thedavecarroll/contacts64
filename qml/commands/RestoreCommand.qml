// RESTORE in SETUP: reads them back, after asking.
import QtQuick 2.6

Command {
    label: qsTr("RESTORE")
    function run() { host.backup.restore() }
}
