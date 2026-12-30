// Saved settings, the themes, and what the settings mean.
import QtQuick 2.6
import Nemo.Configuration 1.0
import "../js/Colors.js" as Colors
import "../js/Themes.js" as Themes

Item {
    id: prefs

    property alias setupDone: setupDoneFlag.value
    // Saved settings. A missing or unknown value falls back to the default.
    ConfigurationValue { id: themeSetting; key: "/apps/harbour-contacts64/theme"; defaultValue: "c64" }
    // The custom theme: six colors in colorRoles order, or "" for none.
    ConfigurationValue { id: customSetting; key: "/apps/harbour-contacts64/custom"; defaultValue: "" }
    ConfigurationValue { id: nameSetting; key: "/apps/harbour-contacts64/names"; defaultValue: "first" }
    ConfigurationValue { id: sortSetting; key: "/apps/harbour-contacts64/sort"; defaultValue: "first" }
    ConfigurationValue { id: orderSetting; key: "/apps/harbour-contacts64/order"; defaultValue: "az" }
    ConfigurationValue { id: fieldSetting; key: "/apps/harbour-contacts64/fields"; defaultValue: "phones" }
    // Which SIM CALL uses.
    ConfigurationValue { id: simSetting; key: "/apps/harbour-contacts64/sim"; defaultValue: "default" }
    // Saved once SETUP has been left, so it only opens by itself on the first run.
    ConfigurationValue { id: setupDoneFlag; key: "/apps/harbour-contacts64/setupdone"; defaultValue: false }

    // Long list lines: "wrap" or "scroll".
    ConfigurationValue { id: wrapSetting; key: "/apps/harbour-contacts64/wrap"; defaultValue: "wrap" }
    readonly property bool wrap: wrapSetting.value !== "scroll"
    property bool debug: false          // never saved: closing the app disables it
    function toggleWrap() { wrapSetting.value = wrap ? "scroll" : "wrap" }
    function toggleDebug() { debug = !debug }

    readonly property var themes: Themes.presets
    readonly property var colorRoles: [
        { key: "paper", label: qsTr("BACKGROUND") }, { key: "ink", label: qsTr("TEXT") }, { key: "border", label: qsTr("BORDER") },
        { key: "selection", label: qsTr("SELECTION BAR") }, { key: "selected", label: qsTr("SELECTED TEXT") },
        { key: "typed", label: qsTr("TYPED TEXT") }]
    readonly property var custom: Colors.parse(customSetting.value, colorRoles)

    readonly property string themeKey: themeSetting.value === "custom" && custom ? "custom"
        : themes.hasOwnProperty(themeSetting.value) ? themeSetting.value : "c64"
    readonly property var savedColors: themeKey === "custom" ? custom : themes[themeKey]
    property var draft: null             // colors being edited: shown at once, kept only by SAVE
    readonly property var colors: draft || savedColors
    readonly property color paper: colors.paper
    readonly property color ink: colors.ink
    readonly property color edge: colors.border
    readonly property color selection: colors.selection
    readonly property color selected: colors.selected
    readonly property color typed: colors.typed

    function editColors() { draft = Colors.copy(savedColors, colorRoles) }
    function saveColors() {
        var c = draft || savedColors
        customSetting.value = colorRoles.map(function(r) { return String(c[r.key]) }).join(",")
        themeSetting.value = "custom"
        draft = null
    }

    function channelValue(role, channel) { return Colors.channel(colors[role], channel) }

    // Steps one channel, passing over colors that could not be read.
    function changeColor(role, channel, step) {
        var result = Colors.step(draft, role, channel, step)
        draft = result.colors
        return result.message
    }

    // Anything other than "last" means first name.
    readonly property bool lastNameFirst: nameSetting.value === "last"
    readonly property bool sortByLast: sortSetting.value === "last"
    function toggleNames() { nameSetting.value = lastNameFirst ? "first" : "last" }
    function toggleSort() { sortSetting.value = sortByLast ? "first" : "last" }

    readonly property bool reverse: orderSetting.value === "za"
    function toggleOrder() { orderSetting.value = reverse ? "az" : "za" }

    // Which SIM CALL uses: the phone's default, or one chosen here.
    readonly property var simChoices: ["default", "sim1", "sim2"]
    readonly property string callSim: simChoices.indexOf(simSetting.value) >= 0 ? simSetting.value : "default"
    function setSim(choice) { simSetting.value = choice }

    // What a contact shows without SHOW ALL.
    readonly property var fieldList: [
        { key: "first", label: qsTr("FIRST NAME") }, { key: "last", label: qsTr("LAST NAME") },
        { key: "full", label: qsTr("FULL NAME") }, { key: "company", label: qsTr("COMPANY") },
        { key: "phones", label: qsTr("PHONE NUMBERS") }, { key: "emails", label: qsTr("EMAIL") },
        { key: "address", label: qsTr("ADDRESS") }, { key: "birthday", label: qsTr("BIRTHDAY") }]
    readonly property var shownFields: validFields(fieldSetting.value) ? fieldSetting.value.split(",") : ["phones"]
    function validFields(value) {
        if (typeof value !== "string") return false
        var known = fieldList.map(function(f) { return f.key })
        return value === "" || value.split(",").every(function(k) { return known.indexOf(k) >= 0 })
    }
    function shows(key) { return shownFields.indexOf(key) >= 0 }
    function toggleField(key) {
        var keep = []
        for (var i = 0; i < fieldList.length; i++) {
            var k = fieldList[i].key
            if (shows(k) !== (k === key)) keep.push(k)
        }
        fieldSetting.value = keep.join(",")
    }

    // Back to the defaults. The sync schedule is the phone's setting and is left alone.
    function resetSettings() {
        themeSetting.value = "c64"
        nameSetting.value = "first"
        sortSetting.value = "first"
        orderSetting.value = "az"
        fieldSetting.value = "phones"
        simSetting.value = "default"
        customSetting.value = ""
        wrapSetting.value = "wrap"
        debug = false
    }

    // For BACKUP and RESTORE. A missing or unknown value is left as it is.
    function exportSettings() {
        return { theme: String(themeSetting.value), custom: String(customSetting.value),
                 names: String(nameSetting.value), sort: String(sortSetting.value), order: String(orderSetting.value),
                 fields: String(fieldSetting.value), sim: String(simSetting.value),
                 wrap: String(wrapSetting.value) }
    }
    function importSettings(s) {
        if (!s) return
        function one(setting, value, choices) { if (choices.indexOf(value) >= 0) setting.value = value }
        if (typeof s.custom === "string" && (s.custom === "" || Colors.parse(s.custom, colorRoles)))
            customSetting.value = s.custom
        one(themeSetting, s.theme, Object.keys(themes).concat(["custom"]))
        one(nameSetting, s.names, ["first", "last"])
        one(sortSetting, s.sort, ["first", "last"])
        one(orderSetting, s.order, ["az", "za"])
        one(simSetting, s.sim, simChoices)
        one(wrapSetting, s.wrap, ["wrap", "scroll"])
        if (validFields(s.fields)) fieldSetting.value = s.fields
        draft = null
    }

    // The three presets, then CUSTOM.
    readonly property var themeChoices: Object.keys(themes).concat(["custom"])
    function chooseTheme(key) {
        if (key !== "custom" || custom) { draft = null; themeSetting.value = key }
    }
}
