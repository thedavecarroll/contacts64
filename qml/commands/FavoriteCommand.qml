// FAVORITE on a contact: puts it in, or takes it out of, the favorites at the top of the list.
import QtQuick 2.6

Command {
    label: host.contacts.person && host.contacts.person.favorite ? qsTr("UNFAVORITE") : qsTr("FAVORITE")
    function run() {
        host.sync.whenIdle(function() { host.contacts.toggleFavorite() })
    }
}
