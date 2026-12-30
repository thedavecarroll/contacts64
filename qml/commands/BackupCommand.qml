// BACKUP in SETUP: writes the settings to a file.
import QtQuick 2.6

Command {
    label: qsTr("BACKUP")
    function run() { host.backup.save() }
}
