// Entry of a contact's fields.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null
    clip: true
    model: host.contacts.drafts
    // Keeps the field being typed in on screen when the keyboard takes up room.
    onHeightChanged: if (host.editing >= 0) positionViewAtIndex(host.editing, ListView.Contain)
    delegate: Item {
        readonly property bool current: index === host.field
        readonly property bool typing: host.editing === index
        width: view.width
        height: box.height + label.height + host.cell
        onTypingChanged: {
            if (typing) {
                input.forceActiveFocus()
                Qt.inputMethod.show()    // without this the keypad gives only digits
            } else input.focus = false
        }
        Line { id: label; text: model.label }
        FieldBox {
            id: box
            anchors.top: label.bottom
            width: parent.width
            height: label.height + 16
            picked: current && !typing
            active: typing
        }
        TextInput {
            id: input
            anchors { left: box.left; right: box.right; leftMargin: 10; rightMargin: 10
                      verticalCenter: box.verticalCenter }
            height: label.height
            clip: true
            text: model.value
            activeFocusOnPress: false
            color: current && !typing ? app.selected : app.typed
            font.family: label.font.family
            font.pixelSize: label.font.pixelSize
            cursorVisible: typing
            inputMethodHints: model.hint === "number" ? Qt.ImhDialableCharactersOnly
                              : model.hint === "date" ? Qt.ImhDigitsOnly
                              : model.hint === "link" ? Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                              : Qt.ImhNoPredictiveText
            onTextChanged: if (typing) host.contacts.drafts.setProperty(index, "value", text)
            Keys.onPressed: {
                if (event.key === Qt.Key_Select || event.key === Qt.Key_Return
                        || event.key === Qt.Key_Enter) {
                    host.stopTyping()
                    event.accepted = true
                } else if (event.key === Qt.Key_Back) {
                    // The left soft key deletes to the left while typing.
                    if (cursorPosition > 0) remove(cursorPosition - 1, cursorPosition)
                    event.accepted = true
                }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: { host.field = index; host.menu = -1; host.editing = index } }
    }
}
