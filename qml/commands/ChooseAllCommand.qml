// ALL on an import: mark every entry.
import QtQuick 2.6

Command {
    label: qsTr("ALL")
    function run() {
        host.importer.chooseAll(true)
    }
}
