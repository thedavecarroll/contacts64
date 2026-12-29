// LOAD: saves the chosen entries.
import QtQuick 2.6

Command {
    label: qsTr("LOAD")
    function run() {
        host.sync.whenIdle(function() { host.importer.run() })
    }
}
