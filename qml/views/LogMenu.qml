// The three logs, one per line.
import QtQuick 2.6
import "../components"

Column {
    id: view
    property var host: null

    Repeater {
        model: [qsTr("APP LOG"), qsTr("SYNC LOG"), qsTr("DEBUG LOG")]
        Line {
            readonly property bool current: view.host.menu < 0 && index === view.host.logRow
            width: view.width
            text: modelData
            color: current ? app.selected : app.ink
            Rectangle { anchors.fill: parent; color: app.selection; z: -1; visible: parent.current }
            MouseArea { anchors.fill: parent
                        onClicked: { view.host.menu = -1; view.host.logRow = index; view.host.openLog(index) } }
        }
    }
}
