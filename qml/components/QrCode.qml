// A QR code, black on white whatever the theme so that it can be scanned.
import QtQuick 2.6
import "../js/QR.js" as QR

Canvas {
    id: code
    property string text: ""
    property real room: width            // the height it must fit in
    readonly property var rows: text ? QR.encode(text) : null
    // A white border four modules wide, and whole pixels for each module.
    readonly property int module: rows ? Math.floor(Math.min(width, room) / (rows.length + 8)) : 0
    height: rows ? module * (rows.length + 8) : 0

    onRowsChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var c = getContext("2d")
        c.clearRect(0, 0, width, code.height)
        if (!rows) return
        var side = module * (rows.length + 8), left = Math.floor((width - side) / 2)
        c.fillStyle = "#ffffff"
        c.fillRect(left, 0, side, side)
        c.fillStyle = "#000000"
        for (var y = 0; y < rows.length; y++)
            for (var x = 0; x < rows.length; x++)
                if (rows[y][x]) c.fillRect(left + (x + 4) * module, (y + 4) * module, module, module)
    }
}
