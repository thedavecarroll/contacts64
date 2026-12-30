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
    // The longest command in a column. RETURN stands alone and does not count.
    // Only the list's commands line up: elsewhere a long name would push its neighbors away.
    function widest(column) {
        if (host.screen !== "list") return ""
        var rows = host.nav.menuRows, items = host.nav.menus[host.screen], longest = ""
        for (var r = 0; r < rows.length; r++) {
            var id = items[rows[r][column]]
            if (id === undefined || id === "RETURN") continue
            var text = host.nav.commandText(id)
            if (text.length > longest.length) longest = text
        }
        return longest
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
                    Item {
                        width: Math.max(command.width, column.width)
                        height: command.height
                        Line { id: column; visible: false; text: footerBar.widest(index) }
                        Line {
                            id: command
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
    }
    Item {
        width: parent.width
        height: status.height
        Line { id: status
               text: host.message !== "" ? host.message
                   : host.sync.pending !== "" ? host.sync.progress
                   : host.screen !== "list" ? " "
                   : host.contacts.model.populated ? qsTr("%1 ENTRIES").arg(host.contacts.order.length) : qsTr("LOADING...") }

    }
}
