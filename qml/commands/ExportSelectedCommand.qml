// EXPORT on the selection: writes the marked contacts.
import QtQuick 2.6

Command {
    label: qsTr("EXPORT")
    function run() {
        host.exporter.run(false)
    }
}
