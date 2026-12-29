// ALL on EXPORT: every contact.
import QtQuick 2.6

Command {
    label: qsTr("ALL")
    function run() {
        host.exporter.run(true)
    }
}
