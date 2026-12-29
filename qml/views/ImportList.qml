// What was found: where it will go, and which entries. Row 0 is the destination.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null

    function showRow(i) {
        if (i === 0) positionViewAtBeginning()
        else positionViewAtIndex(i - 1, ListView.Contain)
    }

    function select(i) {
        if (i === 0) host.importer.changeTarget()
        else host.importer.toggle(i - 1)
    }

    clip: true
    model: host.importer.entries
    header: Column {
        width: view.width
        Line {
            readonly property bool current: host.menu < 0 && host.importAt === 0
            text: qsTr("TO: %1").arg(host.importer.toGoogle ? qsTr("GOOGLE") : qsTr("PHONE"))
            color: current ? app.selected : app.ink
            Rectangle { anchors.fill: parent; color: app.selection; z: -1; visible: parent.current }
            MouseArea { anchors.fill: parent; onClicked: { host.importAt = 0; host.menu = -1; view.select(0) } }
        }
        Line { text: qsTr("CHOSEN %1 OF %2").arg(host.importer.picked).arg(host.importer.entries.count) }
        Line { text: qsTr("SKIPPED %1 EMPTY").arg(host.importer.skipped); visible: host.importer.skipped > 0 }
        Line { text: " " }
    }
    delegate: Item {
        readonly property bool current: host.menu < 0 && index + 1 === host.importAt
        width: view.width
        height: entry.height
        Rectangle { anchors.fill: parent; color: app.selection; visible: current }
        ScrollLine { id: entry; width: parent.width; active: current
               text: (model.chosen ? "* " : "  ") + model.name + (model.tag ? "\n    " + model.tag : "")
               color: current ? app.selected : app.ink }
        MouseArea { anchors.fill: parent
                    onClicked: { host.importAt = index + 1; host.menu = -1; view.select(index + 1) } }
    }
}
