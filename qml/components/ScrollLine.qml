// A line of a list. With TEXT set to WRAP it wraps. With SCROLL it stays on one line, and the
// highlighted one moves sideways when it is too long to fit.
import QtQuick 2.6

Item {
    id: box
    property alias text: line.text
    property alias color: line.color
    property int wrapMode: Text.Wrap     // used with WRAP
    property bool active: false          // highlighted
    readonly property bool scrolling: !app.settings.wrap
    readonly property real over: scrolling ? Math.max(0, line.implicitWidth - width) : 0

    implicitHeight: line.height
    height: implicitHeight
    clip: scrolling

    Line {
        id: line
        width: box.scrolling ? implicitWidth : box.width
        wrapMode: box.scrolling ? Text.NoWrap : box.wrapMode
    }

    onOverChanged: if (move.running) move.restart()

    SequentialAnimation {
        id: move
        running: box.active && box.over > 0
        loops: Animation.Infinite
        onRunningChanged: if (!move.running) line.x = 0
        PropertyAction { target: line; property: "x"; value: 0 }
        PauseAnimation { duration: 1000 }
        NumberAnimation { target: line; property: "x"; to: -box.over; duration: box.over * 8 }
        PauseAnimation { duration: 1000 }
    }
}
