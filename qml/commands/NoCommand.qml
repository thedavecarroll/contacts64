// NO: leaves the delete question; nothing is deleted.
import QtQuick 2.6

Command {
    label: qsTr("NO")
    function run() {
        host.nav.goBack()
    }
}
