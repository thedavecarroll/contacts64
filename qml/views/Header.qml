// The lines at the top of each screen.
import QtQuick 2.6
import "../components"

Column {
    property var host: null
    Line { text: qsTr("**** CONTACTS64 V%1 ****").arg(app.appVersion); width: parent.width
           horizontalAlignment: Text.AlignHCenter
           visible: !host.aboutPerson && !host.typing && host.screen !== "bug" }
    Line { text: host.contacts.isNew ? qsTr("ADD CONTACT") : qsTr("EDIT CONTACT")
           visible: host.screen === "form" }
    Line { text: qsTr("SAVE"); visible: host.screen === "export" || host.screen === "exportlist" }
    Line { text: qsTr("LOAD"); visible: host.screen === "import" || host.screen === "importlist" }
    Line { text: qsTr("ADD FIELD"); visible: host.screen === "addfield" }
    Row {          // the log tabs
        visible: host.nav.isLog()
        spacing: host.cell * 2
        Repeater {
            model: [qsTr("APP"), qsTr("SYNC"), qsTr("DEBUG")]
            Line {
                readonly property bool current: index === ["logs", "synclog", "debuglog"].indexOf(host.screen)
                text: modelData
                color: current ? app.selected : app.ink
                Rectangle { anchors.fill: parent; color: app.selection; z: -1; visible: parent.current }
                MouseArea { anchors.fill: parent; onClicked: host.openLog(index) }
            }
        }
    }
    Line { text: host.screen === "logs" ? host.logPath : host.debugPath; width: parent.width; wrapMode: Text.WrapAnywhere
           visible: host.screen === "logs" || host.screen === "debuglog" }
    Line { text: qsTr("DELETE CONTACT"); visible: host.screen === "confirm" }
    Line { text: " "; visible: host.screen === "confirm" }
    Line { text: qsTr("DIAGNOSTICS"); visible: host.screen === "diag" }
    Line { text: qsTr("BUG REPORT"); visible: host.screen === "bug" }
    Line { text: qsTr("SETUP"); visible: host.screen === "setup" }
    Line { text: qsTr("ABOUT"); visible: host.screen === "about" }
    Line { text: qsTr("SETUP BACKUP"); visible: host.screen === "askconfig" }
    Line { text: qsTr("FIND"); visible: host.screen === "find" }
    Line { text: qsTr("THEME"); visible: host.screen === "themes" }
    ScrollLine { text: host.contacts.person && host.aboutPerson
                       ? host.contacts.nameOf(host.contacts.person) : ""
           width: parent.width; active: visible
           visible: host.aboutPerson }
    Line { text: " "; visible: !host.typing && host.screen !== "bug" }
}
