// IMPORT: contacts from a SIM or a .vcf file.
import QtQuick 2.6

Command {
    label: qsTr("IMPORT")
    function run() {
        host.openImport()
    }
}
