// Contacts64: the page. It holds the screen state, puts the parts together and moves between screens.
import QtQuick 2.6
import Sailfish.Silica 1.0
import "components"
import "services"
import "views"
import "commands"
import "js/AppInfo.js" as AppInfo
import "js/Files.js" as Files
import "js/Log.js" as Log

ApplicationWindow {
    id: app
    allowedOrientations: Orientation.Portrait
    readonly property string appVersion: AppInfo.version

    // Saved settings, themes and what they mean. Theme colors are repeated here for short use.
    Settings { id: prefs }
    readonly property alias settings: prefs
    readonly property color paper: prefs.paper
    readonly property color ink: prefs.ink
    readonly property color edge: prefs.edge
    readonly property color selection: prefs.selection
    readonly property color selected: prefs.selected
    readonly property color typed: prefs.typed

    cover: Component { AppCover {} }

    initialPage: Component {
        Page {
            id: page

            readonly property color paper: app.paper
            readonly property color ink: app.ink
            readonly property color border: app.edge
            readonly property int cell: 16

            property string screen: "list"       // list, contact, form, help, setup, themes, about, diag, logs, synclog, debuglog, bug
            property string message: ""          // the status line
            property int row: 0                  // focused contact
            property int menu: -1                // focused menu item, -1 when a row has focus
            property bool sysOpen: false         // SYS shows the commands
            property int helpItem: 0             // where to return to on HELP
            property int detail: 0               // focused detail row
            property int action: 0               // focused action on that row: 0 = CALL, 1 = TEXT
            property int field: 0                // focused form field
            property int addRow: 0               // focused line on ADD FIELD
            property int exportAt: 0             // focused contact on EXPORT, SELECT
            property int importRow: 0            // focused source on IMPORT
            property int importAt: 0             // focused line of what was found: 0 is the destination
            property int editing: -1             // form field being typed in
            property bool finding: false         // typing in the FIND field
            property int found: 0                // focused line in FIND: 0 is the field
            property bool fromFind: false        // the open contact was chosen in FIND
            property int setupRow: 0             // focused line in Setup
            property int themeRow: 0             // 0-2 presets, 3 CUSTOM, then its six colors
            property int channel: 0              // red, green or blue on a color line
            property bool customShown: false      // the custom colors are listed, after CUSTOM is chosen
            // The on-screen keyboard leaves little room, and the commands cannot be used while typing.
            readonly property bool typing: finding || editing >= 0
            readonly property bool aboutPerson: screen === "contact" || screen === "confirm"

            readonly property var prefs: app.settings
            readonly property alias contacts: contactStore
            readonly property alias sync: syncService
            readonly property alias calls: callService
            readonly property alias google: googleSwitch
            readonly property alias backup: configBackup
            readonly property alias importer: importService
            readonly property alias exporter: exportService
            readonly property alias nav: navigation
            readonly property alias logText: appLog.text
            readonly property alias logPath: appLog.path
            readonly property alias debugText: debugLog.text
            readonly property alias debugPath: debugLog.path
            readonly property bool logShown: screen === "logs" || screen === "synclog"
                || screen === "debuglog" || screen === "diag" || screen === "bug"
                || screen === "about"
            property var bugLines: []            // the BUG REPORT screen
            property string bugLink: ""          // and what its QR code holds
            readonly property string bugDiag: bugChecks.item ? bugChecks.item.summary : ""
            // A fresh set of checks for a bug report. Nothing is synced.
            function startBugDiag() {
                sync.reloadBooks()
                bugChecks.active = false
                bugChecks.active = true
            }
            readonly property var diagLines: checks.item ? checks.item.lines : []

            // Never pass names, numbers or addresses to this.
            // DEBUG lines go only to the debug log, which holds everything while DEBUG is enabled.
            // There, each line ends with the file and line that logged it.
            function log(level, s) {
                var text = Log.scrub(s)
                console.log(text)
                if (level !== "DEBUG") appLog.write(level, text)
                if (!prefs.debug) return
                var from = Log.frames(new Error().stack)[1]      // [0] is this function
                debugLog.write(level, text + (from ? " @" + from : ""))
            }
            // An error in the app's own code, with where it was raised.
            function fail(e) {
                var at = Log.frames(e.stack)
                if (!at.length && e.fileName) at = Log.frames(e.fileName + ":" + e.lineNumber)
                log("ERROR", "EXCEPTION " + e.message + " AT " + (at.join(" < ") || "?"))
                message = qsTr("APP ?ERROR")
            }
            // The same function, with its errors logged. For key presses and late replies.
            function safe(work) {
                return function() {
                    try { return work.apply(this, arguments) } catch (e) { fail(e) }
                }
            }
            function readFile(path, then) { Files.read(path, then) }

            // Run on any input. Clears any final status, not a sync still in progress.
            function clearNotice() {
                if (!importer.busy && !exporter.busy && !sync.held && !(sync.holding && message === sync.result) && message !== qsTr("LOAD READING")
                        && message !== qsTr("SYNC STARTING") && message !== qsTr("SYNC RUNNING")
                        && message !== qsTr("CONTACT DELETING")) message = ""
            }

            function openContact(i) {
                if (!contacts.open(i)) return
                fromFind = screen === "find"
                row = i
                detail = 0
                action = 0
                sysOpen = false
                clearNotice()
                sync.checkSync()
                screen = "contact"
                menu = -1
                detailList.positionViewAtBeginning()
            }

            function stopTyping() {
                editing = -1
                finding = false
                findList.release()
                Qt.inputMethod.hide()
                keys.forceActiveFocus()
            }

            function leaveForm() {
                if (editing >= 0) stopTyping()
                screen = contacts.isNew ? "list" : "contact"
                sysOpen = false
                menu = -1
                if (!contacts.isNew) contacts.collect()
            }

            function openAdd() {
                addList.open()
                screen = "addfield"
                menu = -1
            }

            function showField(i) { form.positionViewAtIndex(i, ListView.Contain) }

            function openExport() {
                exporter.clear()
                screen = "export"
                menu = 0
            }

            function openExportList() {
                exportAt = 0
                screen = "exportlist"
                menu = -1
                exportList.positionViewAtBeginning()
            }

            function openImport() {
                importer.open()
                importRow = 0
                screen = "import"
                menu = -1
            }

            function openThemes() {
                themeList.open()
                screen = "themes"
                menu = -1
            }

            // 0 the app log, 1 the phone's sync history, 2 the debug log.
            function openLog(i) {
                screen = ["logs", "synclog", "debuglog"][i]
                menu = -1
                if (i === 1) { sync.readRawSync(); logView.positionViewAtBeginning() }
                else logView.positionViewAtEnd()
            }

            onScreenChanged: { log("DEBUG", "SCREEN " + screen); sync.screenChanged(); importer.screenChanged() }
            onMessageChanged: if (message) log("DEBUG", "STATUS " + message.replace(/\n/g, " "))

            function startDiag() {
                sync.reloadBooks()
                checks.active = false
                checks.active = true
            }

            Component.onCompleted: {
                appLog.open()
                debugLog.open()
                log("INFO ", "Contacts64 " + app.appVersion + " started")
                if (prefs.setupDone !== true) { screen = "setup"; setupRow = 0 }
                sync.findSync()
            }

            AppLog { id: appLog }
            AppLog { id: debugLog; name: "contacts64-debug" }
            ContactStore { id: contactStore; host: page }
            SyncService {
                id: syncService
                host: page
                onJobStatus: if (checks.item) checks.item.syncStatus(name, status, more)
            }
            CallService { id: callService; host: page }
            GoogleSwitch { id: googleSwitch; host: page }
            ConfigBackup { id: configBackup; host: page }
            Importer { id: importService; host: page }
            Exporter { id: exportService; host: page }
            CommandSet { id: commandSet; host: page }
            Navigation {
                id: navigation
                host: page
                listView: list
                detailView: detailList
                formView: form
                logs: logView
                setupView: setupList
                themeView: themeList
                addView: addList
                importView: importList
                exportView: exportList
                findView: findList
                commands: commandSet
            }
            Loader {
                id: checks
                active: false
                source: "services/Diag.qml"
                onLoaded: { item.host = page; item.version = app.appVersion; item.run() }
            }

            Loader {
                id: bugChecks
                active: false
                source: "services/Diag.qml"
                onLoaded: { item.host = page; item.version = app.appVersion; item.quick = true; item.run() }
            }

            Rectangle { anchors.fill: parent; color: page.border }

            FocusScope {
                id: keys
                anchors.fill: parent
                focus: true
                Keys.onPressed: navigation.pressed(event)
                Keys.onReleased: navigation.released(event)

                Rectangle {
                    id: paper
                    anchors.fill: parent
                    anchors.margins: page.cell
                    anchors.topMargin: page.cell + 8     // the bezel covers part of the top border
                    color: page.paper

                    Header {
                        id: header
                        host: page
                        width: parent.width
                    }

                    ContactList {
                        id: list
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "list"
                    }

                    FindList {
                        id: findList
                        host: page
                        anchors { top: header.bottom; left: parent.left; right: parent.right }
                        anchors.bottom: page.typing ? parent.bottom : footer.top
                        visible: page.screen === "find"
                    }

                    ContactDetails {
                        id: detailList
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "contact"
                    }

                    DeleteConfirm {
                        host: page
                        anchors { top: header.bottom; left: parent.left; right: parent.right }
                        visible: page.screen === "confirm"
                    }

                    ExportText {
                        anchors { top: header.bottom; left: parent.left; right: parent.right }
                        visible: page.screen === "export"
                    }

                    ExportList {
                        id: exportList
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "exportlist"
                    }

                    ImportSources {
                        id: importSources
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "import"
                    }

                    ImportList {
                        id: importList
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "importlist"
                    }

                    AddList {
                        id: addList
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "addfield"
                    }

                    ContactForm {
                        id: form
                        host: page
                        anchors { top: header.bottom; left: parent.left; right: parent.right }
                        anchors.bottom: page.typing ? parent.bottom : footer.top
                        visible: page.screen === "form"
                    }

                    LogList {
                        id: logView
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.logShown
                    }

                    HelpText {
                        anchors { top: header.bottom; left: parent.left; right: parent.right }
                        visible: page.screen === "help"
                    }

                    SetupList {
                        id: setupList
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "setup"
                    }

                    Line {
                        anchors { top: header.bottom; left: parent.left; right: parent.right }
                        visible: page.screen === "askconfig"
                        wrapMode: Text.Wrap
                        text: configBackup.asking === "overwrite"
                              ? qsTr("A BACKUP FROM\n%1\nEXISTS.\n\nOVERWRITE IT?").arg(configBackup.date)
                              : qsTr("RESTORE SETUP FROM\n%1?").arg(configBackup.date)
                    }

                    ThemeList {
                        id: themeList
                        host: page
                        anchors { top: header.bottom; bottom: footer.top; left: parent.left; right: parent.right }
                        visible: page.screen === "themes"
                    }

                    CommandBar {
                        id: footer
                        host: page
                        visible: !page.typing
                        anchors.bottom: parent.bottom
                        width: parent.width
                        // The list on screen, for the MORE marker.
                        view: page.screen === "list" ? list
                            : page.screen === "contact" ? detailList
                            : page.screen === "find" ? findList.list
                            : page.screen === "form" ? form
                            : page.screen === "setup" ? setupList
                            : page.screen === "themes" ? themeList
                            : page.screen === "import" ? importSources
                            : page.screen === "importlist" ? importList
                            : page.screen === "exportlist" ? exportList
                            : page.screen === "addfield" ? addList
                            : page.logShown ? logView : null
                    }
                }
            }
        }
    }
}
