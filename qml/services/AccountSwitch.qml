// The Google account's contacts switch. Loaded separately, so the app still starts if the module fails.
import QtQuick 2.6
import Sailfish.Accounts 1.0

Account {
    id: account
    readonly property string service: "google-contacts"
    property bool loaded: false
    property bool saving: false
    property bool on: false              // contacts are on for this account
    signal saved(bool ok)

    function read() { on = enabled && isEnabledWithService(service) }

    // False if the account as a whole is disabled: that is left to Settings.
    function turn(value) {
        if (!enabled) return false
        saving = true
        if (value) enableWithService(service)
        else disableWithService(service)
        account.sync()                   // saves the change to the account
        return true
    }

    onStatusChanged: {
        if (!loaded && status === Account.Initialized) { loaded = true; read() }
        else if (saving && (status === Account.Synced || status === Account.Error)) {
            saving = false
            read()
            saved(status === Account.Synced)
        }
    }
}
