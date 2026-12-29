// One contact, and what can be done with each number or address.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null

    // Action 0 calls (or emails), action 1 texts.
    function act(i, a) {
        var d = host.contacts.details[i]
        if (!d || d.kind === "info") return
        host.detail = i
        host.action = a
        host.menu = -1
        host.clearNotice()
        if (d.kind === "tel" && a === 0) { host.calls.call(d.value); return }
        var scheme = d.kind === "mail" ? "mailto:" : a === 1 ? "sms:" : "tel:"
        if (!Qt.openUrlExternally(scheme + d.value)) host.message = qsTr("CONTACT ?CANNOT OPEN")
    }

    clip: true
    model: host.contacts.details
    footer: Line {
        readonly property string places: host.contacts.sources(host.contacts.person)
        readonly property string who: host.contacts.accountId > 0 ? host.contacts.accountName.toUpperCase() : ""
        width: view.width
        wrapMode: Text.Wrap
        text: places ? qsTr("SAVED ON:") + "\n  " + places + (who ? " (" + who + ")" : "") : ""
    }
    delegate: Item {
        id: detailRow
        readonly property bool current: host.menu < 0 && index === host.detail
        readonly property var labels: modelData.kind === "tel" ? [qsTr("CALL"), qsTr("TEXT")]
            : modelData.kind === "mail" ? [qsTr("EMAIL")] : []
        readonly property int rowIndex: index
        width: view.width
        // An empty line only where the type of detail changes.
        readonly property bool spaced: index === host.contacts.details.length - 1
            || host.contacts.details[index + 1].group !== modelData.group
        height: heading.height + value.height + (spaced ? gap.height : 0)
        // Numbers and addresses are labelled, as other details are.
        Line { id: heading; text: modelData.kind === "mail" ? qsTr("EMAIL") : qsTr("PHONE")
               visible: modelData.kind !== "info"
                   && (index === 0 || host.contacts.details[index - 1].group !== modelData.group)
               height: visible ? implicitHeight : 0 }
        Line { id: gap; text: " "; anchors.top: value.bottom }
        // An entry with nothing to do is highlighted itself.
        Rectangle { anchors.fill: value; color: app.selection
                    visible: detailRow.current && !detailRow.labels.length }
        ScrollLine { id: value; active: detailRow.current; anchors.top: heading.bottom; anchors.left: parent.left; anchors.right: buttons.left
               wrapMode: modelData.kind === "info" ? Text.Wrap : Text.WrapAnywhere
               text: modelData.value.toUpperCase()
               color: detailRow.current && !detailRow.labels.length ? app.selected : host.ink }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.top: heading.bottom
            spacing: host.cell
            Repeater {
                model: detailRow.labels
                Line {
                    readonly property bool focused: detailRow.current
                        && (index === host.action || detailRow.labels.length === 1)
                    text: modelData
                    color: focused ? app.selected : host.ink
                    Rectangle { anchors.fill: parent; color: app.selection; z: -1; visible: parent.focused }
                    MouseArea { anchors.fill: parent
                                onClicked: view.act(detailRow.rowIndex, index) }
                }
            }
        }
    }
}
