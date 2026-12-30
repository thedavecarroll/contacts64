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
        height: entry.y + entry.height
        // The last one brings the hint under the list into view.
        onCurrentChanged: if (current && index === view.count - 1) toEnd.restart()
        Line { id: gap; text: " "; visible: index > 0 }
        Rectangle { anchors.fill: entry; color: app.selection; visible: current }
        Line { id: entry; y: index > 0 ? gap.height : 0; width: parent.width; wrapMode: Text.WrapAnywhere; text: modelData.label
               color: current ? app.selected : app.ink }
        MouseArea { anchors.fill: parent
                    onClicked: { host.importRow = index; host.menu = -1; host.importer.load(index) } }
    }
    Timer { id: toEnd; interval: 50; onTriggered: view.positionViewAtEnd() }
    footer: Line {
        width: view.width
        wrapMode: Text.Wrap
        text: qsTr("\nFOR A FILE, PUT A .VCF IN\nDOCUMENTS OR DOWNLOADS.")
    }
}
