// EXPORT on the selection: writes the marked contacts.
import QtQuick 2.6

Command {
    label: qsTr("SAVE")
    function run() {
        host.exporter.run(false)
    }
}
