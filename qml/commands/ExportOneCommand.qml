// EXPORT on a contact: writes that one to a .vcf file.
import QtQuick 2.6

Command {
    label: qsTr("SAVE TO FILE")
    function run() {
        host.exporter.runOne()
    }
}
