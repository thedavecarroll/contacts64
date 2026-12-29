// The commands at the bottom, the status line and the MORE marker.
import QtQuick 2.6

Column {
    id: footerBar
    property var host: null
    property var view: null             // the list on screen, if it can scroll
    // The space above the commands, which also marks a screen that scrolls.
    Item {
        width: parent.width
        height: gap.height
        Line { id: gap; text: " " }
        Line {
            readonly property var view: footerBar.view
            readonly property bool above: !!view && view.contentY - view.originY > 4
            readonly property bool below: !!view && view.originY + view.contentHeight
                                          - view.contentY - view.height > 4
            anchors.right: parent.right
            text: above || below
                  ? (above ? "\u25b2" : " ") + (below ? "\u25bc" : " ") + " " + qsTr("MORE") : " "
        }
    }
    Repeater {
        model: host.nav.menuRows
        Column {
            readonly property var line: modelData
            // An empty line above RETURN when it follows other commands.
            Line { text: " "
                   visible: index > 0 && host.nav.menus[host.screen][line[0]] === "RETURN" }
            Row {
                spacing: host.screen === "help" ? host.cell * 1.5 : host.cell * 2
                Repeater {
                    model: line
                    Line {
                        readonly property bool current: modelData === host.menu
                        text: host.nav.commandText(host.nav.menus[host.screen][modelData])
                        color: current ? app.selected : host.ink
                        Rectangle { anchors.fill: parent; color: app.selection; z: -1
                                    visible: parent.current }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { host.menu = modelData; host.nav.choose() }
                        }
                    }
                }
            }
        }
    }
    Item {
        width: parent.width
        height: status.height
        Line { id: status
               text: host.message !== "" ? host.message
                   : host.sync.pending !== "" ? host.sync.progress
                   : host.screen !== "list" ? " "
                   : host.contacts.model.populated ? qsTr("%1 ENTRIES").arg(host.contacts.model.count) : qsTr("LOADING...") }

    }
}
