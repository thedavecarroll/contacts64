// The box around a text field, so that it reads as somewhere to type.
import QtQuick 2.6

Rectangle {
    property bool picked: false          // the row is selected, not being typed in
    property bool active: false          // being typed in
    color: picked ? app.selection : "transparent"
    border { color: app.ink; width: active ? 6 : 2 }
}
