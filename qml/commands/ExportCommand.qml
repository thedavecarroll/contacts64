// EXPORT: contacts to a .vcf file.
import QtQuick 2.6

Command {
    label: qsTr("EXPORT")
    function run() {
        host.openExport()
    }
}
