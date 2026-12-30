// Says where a contact will be deleted from, before it is.
import QtQuick 2.6
import "../components"

Line {
    property var host: null
    readonly property string places: host.contacts.person ? host.contacts.sources(host.contacts.person) : ""
    readonly property string who: host.contacts.accountId > 0 ? host.contacts.accountName.toUpperCase() : ""
    // A Google copy that is not being uploaded loses only what is on this phone.
    readonly property bool googleStays: places.indexOf(qsTr("GOOGLE (OFF)")) >= 0
                                        || places.indexOf(qsTr("GOOGLE (DOWNLOAD ONLY)")) >= 0
    wrapMode: Text.Wrap
    text: qsTr("DELETE FROM:") + "\n  " + places + (who ? " (" + who + ")" : "") + "\n\n"
          + (googleStays ? qsTr("GOOGLE IS NOT SYNCING:\nIT MAY STAY THERE.") + "\n\n" : "")
          + (host.contacts.bothPlaces ? qsTr("PHONE ONLY KEEPS THE\nGOOGLE COPY.") + "\n\n" : "")
          + qsTr("ARE YOU SURE?")
}
