// Search by name, company or number. The field is row 0; the matches follow it.
import QtQuick 2.6
import "../components"

FocusScope {
    id: view
    property var host: null
    property var results: []             // places in the list order
    readonly property alias list: matches

    // A new search, ready to type.
    function start() {
        input.text = ""
        results = []
        host.found = 0
        type()
    }

    function type() {
        host.finding = true
        input.forceActiveFocus()
        Qt.inputMethod.show()            // without this the keypad gives only digits
    }

    // The field must give up focus, or it goes on taking the keys.
    function release() {
        input.focus = false
        view.focus = false
    }

    function search() { results = host.contacts.find(input.text) }

    function showRow(i) {
        if (i > 0) matches.positionViewAtIndex(i - 1, ListView.Contain)
        else matches.positionViewAtBeginning()
    }

    Column {
        id: box
        width: parent.width
        Line { id: label; text: qsTr("SEARCH") }
        Item {
            width: parent.width
            height: label.height + 16
            FieldBox {
                anchors.fill: parent
                picked: !view.host.finding && view.host.menu < 0 && view.host.found === 0
                active: view.host.finding
            }
            TextInput {
                id: input
                anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10
                          verticalCenter: parent.verticalCenter }
                height: label.height
                clip: true
                activeFocusOnPress: false
                color: !view.host.finding && view.host.menu < 0 && view.host.found === 0 ? app.selected : app.typed
                font.family: label.font.family
                font.pixelSize: label.font.pixelSize
                cursorVisible: view.host.finding
                inputMethodHints: Qt.ImhNoPredictiveText
                onTextChanged: view.search()
                Keys.onPressed: {
                    if (event.key === Qt.Key_Select || event.key === Qt.Key_Return
                            || event.key === Qt.Key_Enter || event.key === Qt.Key_Down) {
                        view.host.stopTyping()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Back) {
                        // The left soft key deletes to the left while typing.
                        if (cursorPosition > 0) remove(cursorPosition - 1, cursorPosition)
                        event.accepted = true
                    }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: { view.host.menu = -1; view.host.found = 0; view.type() } }
        }
        Line { text: qsTr("NO MATCH"); visible: input.text.length > 0 && !view.results.length }
        Line { text: " "; visible: !view.host.typing }
    }

    ListView {
        id: matches
        anchors { top: box.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        clip: true
        model: view.results
        delegate: Item {
            readonly property bool current: view.host.menu < 0 && index + 1 === view.host.found
            width: matches.width
            height: entry.height
            Rectangle { anchors.fill: parent; color: app.selection; visible: current }
            ScrollLine { id: entry; width: parent.width; active: current
                   text: view.host.contacts.nameAt(modelData)
                   color: current ? app.selected : view.host.ink }
            MouseArea { anchors.fill: parent; onClicked: view.host.openContact(modelData) }
        }
    }
}
