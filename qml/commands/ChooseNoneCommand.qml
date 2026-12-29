// NONE on an import: unmark every entry.
import QtQuick 2.6

Command {
    label: qsTr("NONE")
    function run() {
        host.importer.chooseAll(false)
    }
}
