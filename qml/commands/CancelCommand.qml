// CANCEL: leaves without saving. An entry goes back to where it came from; an import is left altogether.
import QtQuick 2.6

Command {
    label: qsTr("CANCEL")
    function run() {
        if (host.screen === "importlist") host.nav.goBack()      // to the sources, then out
        host.nav.goBack()
    }
}
