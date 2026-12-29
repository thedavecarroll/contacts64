// SYNC: asks the phone to sync Google contacts.
import QtQuick 2.6

Command {
    label: qsTr("SYNC")
    function run() {
        host.sync.request()
    }
}
