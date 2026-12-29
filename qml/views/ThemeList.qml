// The themes, and the colors of the custom one.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null

    function open() {
        host.themeRow = Math.max(0, host.prefs.themeChoices.indexOf(host.prefs.themeKey))
        host.channel = 0
        host.customShown = false
        showRow()
    }

    function rows() { return host.customShown ? 4 + host.prefs.colorRoles.length : 4 }

    // The custom colors are listed below CUSTOM, so show the end.
    function showRow() {
        if (host.customShown) positionViewAtEnd()
        else positionViewAtBeginning()
    }

    function focusRow(at) {
        host.themeRow = at
        if (at < 3) {                 // back on a preset: the colors close, unsaved ones are dropped
            host.customShown = false
            host.prefs.draft = null
        }
        showRow()
    }

    function adjust(step) {
        if (host.themeRow < 4) return
        if (!host.prefs.draft) host.prefs.editColors()
        host.message = host.prefs.changeColor(host.prefs.colorRoles[host.themeRow - 4].key, host.channel, step)
    }

    function select() {
        if (host.themeRow >= 4) { host.channel = (host.channel + 1) % 3; return }
        host.prefs.chooseTheme(host.prefs.themeChoices[host.themeRow])
        if (host.themeRow === 3) {      // CUSTOM
            host.customShown = true
            showRow()
        }
    }

    clip: true
    model: host.customShown ? 4 + host.prefs.colorRoles.length : 4
    delegate: Column {
        id: themeLine
        readonly property int at: index
        readonly property bool current: host.menu < 0 && index === host.themeRow
        readonly property var role: index < 4 ? null : host.prefs.colorRoles[index - 4]
        width: view.width
        Line { text: "               " + qsTr("R   G   B"); visible: themeLine.at === 4 }
        // A preset or CUSTOM. The one in use is starred.
        Line {
            visible: !themeLine.role
            readonly property string key: themeLine.role ? "" : host.prefs.themeChoices[themeLine.at] || ""
            text: (key === host.prefs.themeKey ? "* " : "  ")
                  + (key === "custom" ? qsTr("CUSTOM") : key ? host.prefs.themes[key].name : "")
            color: themeLine.current ? app.selected : app.ink
            Rectangle { anchors.fill: parent; color: app.selection; z: -1; visible: themeLine.current }
            MouseArea { anchors.fill: parent
                        onClicked: { host.menu = -1; view.focusRow(themeLine.at); view.select() } }
        }
        Row {
            visible: !!themeLine.role
            Line {
                text: ((themeLine.role ? themeLine.role.label : "") + "              ").slice(0, 14)
                color: themeLine.current ? app.selected : app.ink
                Rectangle { anchors.fill: parent; color: app.selection; z: -1
                            visible: themeLine.current }
            }
            Repeater {
                model: 3
                Line {
                    readonly property bool picked: themeLine.current && index === host.channel
                    text: themeLine.role
                          ? ("    " + host.prefs.channelValue(themeLine.role.key, index)).slice(-4) : ""
                    color: picked ? app.selected : app.ink
                    Rectangle { anchors.fill: parent; color: app.selection; z: -1
                                visible: parent.picked }
                    MouseArea { anchors.fill: parent
                                onClicked: { host.menu = -1; host.themeRow = themeLine.at
                                             host.channel = index } }
                }
            }
        }
    }
}
