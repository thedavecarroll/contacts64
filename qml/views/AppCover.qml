// The tile shown when the app is minimized. No names, numbers or counts.
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

CoverBackground {
    id: tile
    readonly property int textSize: Math.floor(width / 12)
    Rectangle { anchors.fill: parent; color: app.edge }
    Rectangle {
        anchors.fill: parent
        anchors.margins: Math.round(tile.width / 24)
        color: app.paper
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            spacing: tile.textSize
            Line { font.pixelSize: tile.textSize; anchors.horizontalCenter: parent.horizontalCenter
                   text: "**** **** ****" }
            Column {
                width: parent.width
                Line { font.pixelSize: tile.textSize; anchors.horizontalCenter: parent.horizontalCenter
                       text: qsTr("CONTACTS 64") }
                Line { font.pixelSize: tile.textSize; anchors.horizontalCenter: parent.horizontalCenter
                       text: qsTr("V%1").arg(app.appVersion) }
            }
            Column {
                x: tile.textSize / 2
                Line { font.pixelSize: tile.textSize; text: qsTr("READY.") }
                Rectangle { width: Math.round(tile.textSize * 0.6); height: tile.textSize; color: app.ink }
            }
        }
    }
}
