.pragma library
// The schedule lives in the phone's contact sync job, not in this app's settings.

function extract(profile) {
    var m = String(profile).match(/<schedule\b[^>]*\/>|<schedule\b[\s\S]*?<\/schedule>/)
    return m ? m[0] : ""
}

// 0 = off, -1 = not known.
function minutes(xml) {
    var head = (xml.match(/<schedule\b[^>]*>/) || [""])[0]
    if (!head) return 0
    if (!/\benabled="true"/.test(head)) return 0
    var n = /\binterval="(\d+)"/.exec(head)
    return n ? Number(n[1]) : -1
}

function name(minutes) {
    var names = { "60": qsTr("1 HOUR"), "720": qsTr("12 HOURS"), "1440": qsTr("DAILY"), "0": qsTr("OFF") }
    return minutes < 0 ? qsTr("UNKNOWN") : names[minutes] || qsTr("%1 MIN").arg(minutes)
}

// The same schedule with only the interval and the on/off switches changed.
function changed(old, minutes) {
    var xml = old || '<schedule enabled="true" days="1,2,3,4,5,6,7" time="" interval="720">'
                     + '<rush enabled="false" externalsync="false" begin="" end="" days="" interval="15"/>'
                     + '</schedule>'
    function set(tag, name, value) {
        xml = xml.replace(new RegExp("<" + tag + "\\b[^>]*>"), function(t) {
            var attr = new RegExp("\\b" + name + '="[^"]*"')
            return attr.test(t) ? t.replace(attr, name + '="' + value + '"')
                                : t.replace("<" + tag, "<" + tag + " " + name + '="' + value + '"')
        })
    }
    set("schedule", "enabled", minutes > 0 ? "true" : "false")
    if (minutes > 0) {
        set("schedule", "interval", minutes)
        set("rush", "enabled", "false")      // peak times would override the interval
        set("rush", "externalsync", "false")
        if (/<schedule\b[^>]*\bdays=""/.test(xml)) set("schedule", "days", "1,2,3,4,5,6,7")
    }
    return xml
}
