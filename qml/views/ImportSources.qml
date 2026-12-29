// IMPORT: the SIMs and contact files found.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null
    clip: true
    model: host.importer.sources
    delegate: Item {
        readonly property bool current: host.menu < 0 && index === host.importRow
        width: view.width
        height: entry.height
        Rectangle { anchors.fill: parent; color: app.selection; visible: current }
        Line { id: entry; width: parent.width; wrapMode: Text.WrapAnywhere; text: modelData.label
               color: current ? app.selected : app.ink }
        MouseArea { anchors.fill: parent
                    onClicked: { host.importRow = index; host.menu = -1; host.importer.load(index) } }
    }
    footer: Line {
        width: view.width
        wrapMode: Text.Wrap
        text: qsTr("\nFOR A FILE, PUT A .VCF IN\nDOCUMENTS OR DOWNLOADS.")
    }
}
