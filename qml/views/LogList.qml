// A log, the diagnostics, the sync history, the bug report or ABOUT, a line at a time.
import QtQuick 2.6
import "../components"

ListView {
    id: view
    property var host: null

    // Half a screen up or down, stopping at either end.
    function scroll(step) {
        var last = originY + Math.max(0, contentHeight - height)
        contentY = Math.max(originY, Math.min(last, contentY + step * height / 2))
    }

    clip: true
    // The bug report has its QR code below the lines: scroll down, or choose QR CODE.
    footer: Item {
        width: view.width
        height: qr.visible ? qr.height + view.host.cell : 0
        QrCode {
            id: qr
            y: view.host.cell
            visible: view.host.screen === "bug"
            width: parent.width
            room: view.height            // whole on screen, so that it can be scanned
            text: visible && view.host.bugDiag ? view.host.bugLink : ""
        }
    }
    onCountChanged: if (host.screen === "logs" || host.screen === "debuglog") positionViewAtEnd()
    model: host.screen === "logs" ? host.logText.trim().split("\n")
         : host.screen === "debuglog" ? (host.debugText.trim() || qsTr("NOTHING LOGGED")).split("\n")
         : host.screen === "diag" ? host.diagLines
         : host.screen === "bug" ? host.bugLines
         : host.screen === "about" ? qsTr("FOR THE COMMODORE\nCALLBACK 8020.\n \n"
               + "BY DAVE CARROLL\nMIT LICENSE, 2026\nMADE WITH CLAUDE CODE\n"
               + "GITHUB.COM/THEDAVECARROLL\n  /CONTACTS64\n \n"
               + "NOT MADE OR ENDORSED BY\nCOMMODORE OR JOLLA.").split("\n")
         : host.screen === "synclog" ? host.sync.rawSync.trim().split("\n") : []
    delegate: Line {
        width: view.width
        wrapMode: Text.Wrap
        // The time and the message; the file also has the date.
        text: host.screen !== "logs" && host.screen !== "debuglog" || modelData.length < 24 ? modelData
              : modelData.slice(11, 19) + " " + modelData.slice(24)
    }
}
