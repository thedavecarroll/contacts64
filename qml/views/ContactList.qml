// The list of contacts.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null
    clip: true
    interactive: true
    onMovementStarted: host.clearNotice()
    model: host.contacts.order.length
    delegate: Column {
        readonly property var p: host.contacts.model.personByRow(host.contacts.order[index])
        readonly property bool current: host.menu < 0 && index === host.row
        width: view.width
        // Favorites have their own part at the top.
        Line { text: qsTr("FAVORITES"); visible: host.contacts.favorites > 0 && index === 0 }
        Line { text: " "; visible: host.contacts.favorites > 0 && index === host.contacts.favorites }
        Line { text: qsTr("EVERYONE ELSE"); visible: host.contacts.favorites > 0 && index === host.contacts.favorites }
        Item {
            width: parent.width
            height: entry.height
            Rectangle { anchors.fill: parent; color: app.selection; visible: current }
            ScrollLine { id: entry; width: parent.width; active: current
                   text: ("  " + (index + 1)).slice(-3) + " "
                         + host.contacts.nameOf(p)
                   color: current ? app.selected : host.ink }
            MouseArea { anchors.fill: parent; onClicked: host.openContact(index) }
        }
    }
}
