// IMPORT: contacts from a SIM or a .vcf file.
import QtQuick 2.6

Command {
    label: qsTr("LOAD")
    function run() {
        host.openImport()
    }
}
