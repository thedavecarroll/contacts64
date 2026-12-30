// YES to overwriting or restoring the settings file.
import QtQuick 2.6

Command {
    label: qsTr("YES")
    function run() { host.backup.confirm() }
}
