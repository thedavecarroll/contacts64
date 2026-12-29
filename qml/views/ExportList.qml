// EXPORT, SELECT: the contacts, each marked if it will be written.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null
    clip: true
    model: host.contacts.order.length
    header: Column {
        width: view.width
        Line { text: qsTr("CHOSEN %1 OF %2").arg(host.exporter.picked).arg(view.count) }
        Line { text: " " }
    }
    delegate: Item {
        readonly property var p: host.contacts.model.personByRow(host.contacts.order[index])
        readonly property bool current: host.menu < 0 && index === host.exportAt
        // picked is read so that the mark follows the choice.
        readonly property bool marked: host.exporter.picked >= 0 && !!p && !!host.exporter.chosen[p.id]
        width: view.width
        height: entry.height
        Rectangle { anchors.fill: parent; color: app.selection; visible: current }
        ScrollLine { id: entry; width: parent.width; active: current
               text: (marked ? "* " : "  ") + host.contacts.nameOf(p)
               color: current ? app.selected : app.ink }
        MouseArea { anchors.fill: parent
                    onClicked: { host.exportAt = index; host.menu = -1; host.exporter.toggle(index) } }
    }
}
