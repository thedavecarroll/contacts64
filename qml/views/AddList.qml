// ADD on the entry form: what kind of field to add.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null
    property var choices: []

    function open() {
        choices = host.contacts.addChoices()
        host.addRow = 0
        positionViewAtBeginning()
    }

    // Back to the form, on the new field.
    function choose(i) {
        var at = host.contacts.addField(choices[i].key)
        host.screen = "form"
        host.menu = -1
        host.field = at
        host.showField(at)
    }

    clip: true
    model: choices
    delegate: Item {
        readonly property bool current: host.menu < 0 && index === host.addRow
        width: view.width
        height: entry.height
        Rectangle { anchors.fill: parent; color: app.selection; visible: current }
        Line { id: entry; text: modelData.label; color: current ? app.selected : app.ink }
        MouseArea { anchors.fill: parent; onClicked: view.choose(index) }
    }
}
