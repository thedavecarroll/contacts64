// NO: the file and the settings stay as they are.
import QtQuick 2.6

Command {
    label: qsTr("NO")
    function run() { host.backup.leave() }
}
