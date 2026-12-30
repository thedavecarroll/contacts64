// The commands of each screen, and what the keys do.
import QtQuick 2.6

QtObject {
    id: nav
    property var host: null
    // The lists on screen, which the keys move through.
    property var listView: null
    property var detailView: null
    property var formView: null
    property var logs: null
    property var setupView: null
    property var themeView: null
    property var findView: null
    property var addView: null
    property var importView: null
    property var exportView: null
    property var commands: null

    readonly property var menus: ({
        list: host.sysOpen ? ["FIND", "NEW", "SYNC", "IMPORT", "EXPORT", "SETUP"] : ["SYS", "HELP"],
        contact: ["EDIT", "DELETE", "SHOW ALL", "FAVORITE", "EXPORT ONE", "RETURN"],
        help: ["DIAG", "LOG", "BUG", "ABOUT", "RETURN"],
        bug: ["QR", "RETURN"],
        setup: ["BACKUP", "RESTORE", "RESET", "RETURN"],
        askconfig: ["CONFIG YES", "CONFIG NO"],
        find: ["RETURN"],
        about: ["RETURN"],
        themes: host.customShown ? ["SAVE THEME", "DROP THEME", "RETURN"] : ["RETURN"],
        logs: ["RETURN"],
        synclog: ["RETURN"],
        debuglog: ["RETURN"],
        diag: ["RETURN"],
        form: ["ADD", "REMOVE", "SAVE", "CANCEL"],
        addfield: ["RETURN"],
        "import": ["RETURN"],
        importlist: ["LOAD", "MARK ALL", "MARK NONE", "CANCEL"],
        "export": ["ALL", "SELECT", "RETURN"],
        exportlist: ["EXPORT SELECTED", "RETURN"],
        confirm: host.contacts.bothPlaces ? ["YES", "NO", "PHONE ONLY"] : ["YES", "NO"]
    })

    // Each command is its own file in commands/; the menus above list them by name.
    function commandText(id) {
        var command = commands ? commands.byName[id] : null
        return command ? command.label : ""
    }

    // The commands as shown: rows of indexes into the menu. RETURN gets its own row.
    readonly property var menuRows: layoutMenu(menus[host.screen], host.screen === "help" ? 4 : host.screen === "form" ? 2 : 3)
    function layoutMenu(items, width) {
        var rows = [], line = []
        for (var i = 0; i < items.length; i++) {
            if (line.length === width || (items[i] === "RETURN" && line.length)) {
                rows.push(line)
                line = []
            }
            line.push(i)
        }
        rows.push(line)
        return rows
    }

    // The command above or below the focused one, or -1 if there is none.
    function menuBeside(step) {
        for (var r = 0; r < menuRows.length; r++) {
            var c = menuRows[r].indexOf(host.menu)
            if (c < 0) continue
            var other = menuRows[r + step]
            return other && c < other.length ? other[c] : -1
        }
        return -1
    }

    function goBack() {
        if (host.screen === "themes") {           // leaving without SAVE drops the changes
            host.prefs.draft = null
            host.screen = "setup"; host.menu = -1; host.clearNotice(); return
        }
        if (isLog() || host.screen === "diag" || host.screen === "about" || host.screen === "bug") {
            host.menu = host.helpItem
            host.screen = "help"; host.clearNotice(); return
        }
        if (host.screen === "exportlist") { host.screen = "export"; host.menu = 1; host.clearNotice(); return }
        if (host.screen === "importlist") { host.screen = "import"; host.menu = -1; host.clearNotice(); return }
        if (host.screen === "addfield") { host.screen = "form"; host.menu = -1; host.clearNotice(); return }
        if (host.screen === "form") { host.clearNotice(); host.leaveForm(); return }
        if (host.screen === "contact" && host.fromFind) {
            host.screen = "find"; host.menu = -1; host.clearNotice(); findView.search(); return
        }
        if (host.screen === "askconfig") { host.clearNotice(); host.backup.leave(); return }
        if (host.screen === "confirm") { host.screen = "contact"; host.menu = -1; host.clearNotice(); return }
        var from = host.screen
        if (from === "setup") host.prefs.setupDone = true
        host.screen = "list"
        host.sysOpen = false
        host.clearNotice()
        host.menu = from === "help" ? 1 : -1      // back on HELP
        listView.positionViewAtIndex(host.row, ListView.Contain)
    }

    function isLog() {
        return host.screen === "logs" || host.screen === "synclog" || host.screen === "debuglog"
    }

    function closeSys() {
        host.sysOpen = false
        if (host.menu >= 0) host.menu = menus[host.screen].indexOf("SYS")
    }

    function choose() { host.safe(chooseNow)() }
    function pressed(event) { host.safe(keyDown)(event) }
    function released(event) { host.safe(keyUp)(event) }

    function chooseNow() {
        if (host.menu < 0) {
            if (host.screen === "list") host.openContact(host.row)
            else if (host.screen === "contact") detailView.act(host.detail, host.action)
            else if (host.screen === "form") host.editing = host.field
            else if (host.screen === "setup") setupView.change(1)
            else if (host.screen === "themes") themeView.select()
            else if (host.screen === "addfield") addView.choose(host.addRow)
            else if (host.screen === "import") host.importer.load(host.importRow)
            else if (host.screen === "importlist") importView.select(host.importAt)
            else if (host.screen === "exportlist") host.exporter.toggle(host.exportAt)
            else if (host.screen === "find") {
                if (host.found === 0) findView.type()
                else host.openContact(findView.results[host.found - 1])
            }
            return
        }
        var name = menus[host.screen][host.menu]
        host.log("DEBUG", "COMMAND " + name)
        host.clearNotice()
        if (host.screen === "help") host.helpItem = host.menu
        if (host.sysOpen && name !== "SYS") closeSys()
        commands.byName[name].run()
    }

    // Up and down run through the rows (or numbers), then the menu, and wrap.
    function move(step) {
        host.clearNotice()
        if (host.logShown) {      // up and down scroll
            logs.scroll(step)
            return
        }
        var beside = host.menu >= 0 ? menuBeside(step) : -1
        if (beside >= 0) { host.menu = beside; return }
        var items = menus[host.screen].length
        var rows = host.screen === "list" ? host.contacts.order.length
                 : host.screen === "contact" ? host.contacts.details.length
                 : host.screen === "form" ? host.contacts.drafts.count
                 : host.screen === "setup" ? setupView.rows
                 : host.screen === "themes" ? themeView.rows()
                 : host.screen === "addfield" ? addView.choices.length
                 : host.screen === "import" ? host.importer.sources.length
                 : host.screen === "importlist" ? 1 + host.importer.entries.count
                 : host.screen === "exportlist" ? host.contacts.order.length
                 : host.screen === "find" ? 1 + findView.results.length : 0
        var at = host.menu >= 0 ? rows + host.menu
               : host.screen === "list" ? host.row
               : host.screen === "form" ? host.field
               : host.screen === "setup" ? host.setupRow
               : host.screen === "themes" ? host.themeRow
               : host.screen === "addfield" ? host.addRow
               : host.screen === "import" ? host.importRow
               : host.screen === "importlist" ? host.importAt
               : host.screen === "exportlist" ? host.exportAt
               : host.screen === "find" ? host.found : host.detail
        at = (at + step + rows + items) % (rows + items)
        if (at < rows) {
            host.menu = -1
            host.sysOpen = false
            if (host.screen === "list") { host.row = at; listView.positionViewAtIndex(at, ListView.Contain) }
            else if (host.screen === "form") { host.field = at; formView.positionViewAtIndex(at, ListView.Contain) }
            else if (host.screen === "themes") themeView.focusRow(at)
            else if (host.screen === "import") host.importRow = at
            else if (host.screen === "importlist") { host.importAt = at; importView.showRow(at) }
            else if (host.screen === "exportlist") { host.exportAt = at; exportView.positionViewAtIndex(at, ListView.Contain) }
            else if (host.screen === "addfield") { host.addRow = at; addView.positionViewAtIndex(at, ListView.Contain) }
            else if (host.screen === "find") { host.found = at; findView.showRow(at) }
            else if (host.screen === "setup") {
                host.setupRow = at
                setupView.positionViewAtIndex(at, ListView.Contain)
            }
            else if (host.screen === "contact") {
                host.detail = at
                if (at === host.contacts.details.length - 1) detailView.positionViewAtEnd()
                else detailView.positionViewAtIndex(at, ListView.Contain)
            }
        } else {
            host.menu = at - rows
        }
    }

    // Right soft key: to the commands from anywhere, and back to the same place.
    function softMenu() {
        host.clearNotice()
        var hasRows = ["list", "contact", "form", "setup", "logs", "synclog", "debuglog", "themes", "find", "addfield", "import", "importlist", "exportlist"].indexOf(host.screen) >= 0
        // On the delete question it rests on NO, never on YES.
        host.menu = host.screen === "confirm" || host.screen === "askconfig" ? 1 : hasRows && host.menu >= 0 ? -1 : 0
        host.sysOpen = false           // SYS opens only when selected
    }

    function sideways(step, held) {
        if (isLog()) {                 // the tabs, wherever the focus is
            var tab = ["logs", "synclog", "debuglog"].indexOf(host.screen)
            host.clearNotice()
            host.openLog((tab + step + 3) % 3)
        }
        else if (host.menu >= 0) {
            host.clearNotice()
            var items = menus[host.screen].length
            host.menu = (host.menu + step + items) % items
        }
        else if (host.screen === "list") turnPage(step)
        else if (host.screen === "contact") host.action = step > 0 ? 1 : 0
        else if (host.screen === "setup") setupView.change(step)
        else if (host.screen === "importlist") {      // changes the destination, or pages the entries
            if (host.importAt === 0) host.importer.changeTarget()
            else {
                host.importAt = Math.max(1, Math.min(host.importer.entries.count, host.importAt + step * 8))
                importView.showRow(host.importAt)
            }
        }
        else if (host.screen === "exportlist") {
            host.exportAt = Math.max(0, Math.min(host.contacts.order.length - 1, host.exportAt + step * 8))
            exportView.positionViewAtIndex(host.exportAt, ListView.Beginning)
        }
        else if (host.screen === "themes") themeView.adjust(held ? step * 2 : step)
    }

    function turnPage(step) {
        if (host.screen !== "list" || host.menu >= 0 || !host.contacts.order.length) return
        host.row = Math.max(0, Math.min(host.contacts.order.length - 1, host.row + step * 8))
        listView.positionViewAtIndex(host.row, ListView.Beginning)
    }

    function isBack(key) {
        return key === Qt.Key_Back || key === Qt.Key_Escape || key === Qt.Key_Backspace
    }

    // While typing, the field handles its own keys.
    function keyDown(event) {
        if (host.editing >= 0 || host.finding) { event.accepted = false; return }
        // The right soft key. Scan code 147 is the menu key.
        if (event.key === Qt.Key_Menu || event.nativeScanCode === 147) {
            event.accepted = true
            if (!event.isAutoRepeat) softMenu()
            return
        }
        host.clearNotice()
        // Back acts on release, so one press cannot go back twice.
        if (isBack(event.key)) {
            event.accepted = host.screen !== "list" || host.sysOpen
            return
        }
        event.accepted = true
        var k = event.key
        host.log("DEBUG", "KEY 0x" + k.toString(16) + " SCAN " + event.nativeScanCode)
        if (k === Qt.Key_Up || k === Qt.Key_5) move(-1)
        else if (k === Qt.Key_Down || k === Qt.Key_0) move(1)
        else if (k === Qt.Key_Left || k === Qt.Key_7) {
            sideways(-1, event.isAutoRepeat)
        } else if (k === Qt.Key_Right || k === Qt.Key_9) {
            sideways(1, event.isAutoRepeat)
        } else if (k === Qt.Key_Select || k === Qt.Key_Return
                   || k === Qt.Key_Enter || k === Qt.Key_8) {
            if (!event.isAutoRepeat) choose()
        } else {
            host.log("DEBUG", "UNUSED KEY 0x" + k.toString(16))
            event.accepted = false
        }
    }

    function keyUp(event) {
        if (host.editing >= 0 || host.finding) { event.accepted = true; return }
        if (isBack(event.key) && (host.screen !== "list" || host.sysOpen)) {
            event.accepted = true
            if (event.isAutoRepeat) return
            if (host.sysOpen) { host.sysOpen = false; host.menu = -1 }
            else goBack()
        }
    }
}
