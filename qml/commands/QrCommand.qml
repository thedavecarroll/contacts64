// QR CODE: goes to the code at the foot of the bug report.
import QtQuick 2.6

Command {
    label: qsTr("QR CODE")
    function run() { host.nav.logs.positionViewAtEnd() }
}
