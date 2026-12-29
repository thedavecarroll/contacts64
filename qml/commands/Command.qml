// One command: what it is called on screen and what it does.
import QtQuick 2.6

QtObject {
    property var host: null              // the page
    property string label: ""

    // A command with nothing of its own yet says so.
    function run() { host.message = qsTr("?%1 NOT BUILT").arg(label) }
}
