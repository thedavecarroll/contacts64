// ADD on an entry: another field.
import QtQuick 2.6

Command {
    label: qsTr("ADD FIELD")
    function run() {
        if (host.editing >= 0) host.stopTyping()
        host.openAdd()
    }
}
