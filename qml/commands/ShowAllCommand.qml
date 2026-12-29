// SHOW ALL and SHOW LESS: every detail of the contact, or the chosen ones.
import QtQuick 2.6

Command {
    label: host && host.contacts.showAll ? qsTr("SHOW LESS") : qsTr("SHOW ALL")
    function run() {
        host.contacts.showAll = !host.contacts.showAll
        host.detail = 0
        host.action = 0
        host.menu = -1                  // focus returns to the first entry
        host.contacts.collect()
        host.nav.detailView.positionViewAtBeginning()
    }
}
