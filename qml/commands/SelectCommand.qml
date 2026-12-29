// SELECT on EXPORT: choose which contacts.
import QtQuick 2.6

Command {
    label: qsTr("SELECT")
    function run() {
        host.openExportList()
    }
}
