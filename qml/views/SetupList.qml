// The settings, one per line.
import QtQuick 2.6
import "../components"
import "../js/Schedule.js" as Schedule

ListView {
    id: view
    property var host: null

    readonly property int rows: 9 + host.prefs.fieldList.length

    function lineText(i) {
        function line(label, value) { return (label + "                 ").slice(0, Math.max(17, label.length + 1)) + value }
        if (i === 0) return line(qsTr("THEME"), host.prefs.savedColors.name)
        if (i === 1) return line(qsTr("SYNC CONTACTS"), Schedule.name(host.sync.syncMinutes))
        if (i === 2) return line(qsTr("SHOW NAMES"), host.prefs.lastNameFirst ? qsTr("LAST, FIRST") : qsTr("FIRST LAST"))
        if (i === 3) return line(qsTr("SORT BY"), host.prefs.sortByLast ? qsTr("LAST NAME") : qsTr("FIRST NAME"))
        if (i === 4) return line(qsTr("ORDER"), host.prefs.reverse ? qsTr("Z-A") : qsTr("A-Z"))
        if (i === 5) return line(qsTr("CALL WITH"), { "default": qsTr("DEFAULT SIM"), sim1: qsTr("SIM 1"), sim2: qsTr("SIM 2") }[host.calls.sim])
        if (i === 6) return line(qsTr("TEXT"), host.prefs.wrap ? qsTr("WRAP") : qsTr("SCROLL"))
        if (i === 7) return line(qsTr("DEBUG"), host.prefs.debug ? qsTr("ENABLED") : qsTr("DISABLED"))
        if (i === 8) return line(qsTr("GOOGLE CONTACTS"), host.google.value)
        var f = host.prefs.fieldList[i - 9]
        return line(f.label, host.prefs.shows(f.key) ? qsTr("ON") : qsTr("OFF"))
    }

    function change(step) {
        if (host.setupRow === 0) { host.openThemes(); return }
        var i = host.setupRow
        if (i === 1) host.sync.changeSchedule(step)
        else if (i === 2) host.prefs.toggleNames()
        else if (i === 3) { host.prefs.toggleSort(); host.row = 0; host.contacts.resort() }
        else if (i === 4) { host.prefs.toggleOrder(); host.row = 0; host.contacts.resort() }
        else if (i === 5) host.calls.changeSim(step)
        else if (i === 6) host.prefs.toggleWrap()
        else if (i === 7) {
            host.prefs.toggleDebug()
            host.log("DEBUG", "DEBUG ENABLED, Contacts64 " + app.appVersion)   // kept only if it is now on
        }
        else if (i === 8) host.google.change()
        else host.prefs.toggleField(host.prefs.fieldList[i - 9].key)
    }

    clip: true
    model: view.rows
    delegate: Column {
        width: view.width
        Line { text: " "; visible: index === 9 }
        Line { text: qsTr("SHOW ON CONTACT"); visible: index === 9 }
        Line {
            readonly property bool current: host.menu < 0 && index === host.setupRow
            text: view.lineText(index)
            color: current ? app.selected : app.ink
            Rectangle { anchors.fill: parent; color: app.selection; z: -1; visible: parent.current }
            MouseArea { anchors.fill: parent
                        onClicked: { host.setupRow = index; host.menu = -1
                                     view.change(1) } }
        }
    }
}
