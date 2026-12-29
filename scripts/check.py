#!/usr/bin/env python3
"""Read-only checks on the QML and JavaScript. Run before building."""
import re, sys
from pathlib import Path

QML = Path(__file__).resolve().parent.parent / "qml"
MAIN = QML / "harbour-contacts64.qml"
STRINGS = re.compile(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'')
problems = []


def code_of(path):
    """The source without comments and with strings and patterns emptied."""
    text = STRINGS.sub('""', path.read_text(encoding="utf-8"))
    text = re.sub(r"(?<=[(,=:] )/(?![/*])(?:\\.|[^/\\\n])+/[gim]*|(?<=[(])/(?![/*])(?:\\.|[^/\\\n])+/[gim]*", '""', text)
    return re.sub(r"//.*|/\*.*?\*/", "", text, flags=re.S if "/*" in text else 0)


def duplicates(path, code):
    """A function, property or id declared twice in the same object."""
    blocks, ids, seen = [0], [], set()
    count = 0
    for token in re.finditer(r"([{}])|\bfunction +(\w+) *\(|\bproperty +(?:alias|[\w<>]+) +(\w+)|\bid: *(\w+)", code):
        brace, function, prop, ident = token.groups()
        if brace == "{":
            count += 1
            blocks.append(count)
        elif brace == "}":
            blocks.pop()
        elif ident:
            ids.append(ident)
        else:
            key = (blocks[-1], "function" if function else "property", function or prop)
            if key in seen:
                problems.append("%s: duplicate %s: %s" % (path.name, key[1], key[2]))
            seen.add(key)
    for ident in {i for i in ids if ids.count(i) > 1}:
        problems.append("%s: duplicate id: %s" % (path.name, ident))


def members(path, indent):
    """Names declared by one object, found by their indentation."""
    pattern = r"^ {%d}(?:readonly |default )?(?:property +(?:alias|[\w<>]+) +|function +)(\w+)" % indent
    return set(re.findall(pattern, path.read_text(encoding="utf-8"), re.M))


page = members(MAIN, 12)
# What each file offers, for chains such as host.sync.request or contacts.model.
PARTS = {"contacts": "ContactStore", "sync": "SyncService", "calls": "CallService", "nav": "Navigation", "importer": "Importer", "exporter": "Exporter"}
parts = {name: members(QML / "services" / (file + ".qml"), 4) for name, file in PARTS.items()}
VIEWS = {"listView": "ContactList", "detailView": "ContactDetails", "formView": "ContactForm",
         "logs": "LogList", "setupView": "SetupList", "themeView": "ThemeList", "detailList": "ContactDetails",
         "themeList": "ThemeList", "findView": "FindList", "findList": "FindList", "addView": "AddList", "addList": "AddList", "importView": "ImportList", "importList": "ImportList", "exportView": "ExportList", "exportList": "ExportList"}
QT_VIEW = {"results", "list", "positionViewAtIndex", "positionViewAtBeginning", "positionViewAtEnd"}
settings = members(QML / "services" / "Settings.qml", 4)
types = {f.stem for f in QML.rglob("*.qml")}
sources = sorted(QML.rglob("*.qml")) + sorted(QML.rglob("*.js"))

for path in sources:
    code = code_of(path)
    name = str(path.relative_to(QML))
    for left, right in ("{}", "()", "[]"):
        if code.count(left) != code.count(right):
            problems.append("%s: unbalanced %s%s" % (name, left, right))
    duplicates(path, code)
    if re.search(r"property +[\w<>]+ +on[A-Z]", code):
        problems.append(name + ": property name starts with 'on'")
    for member in set(re.findall(r"\b(?:host|page)\.(\w+)", code)) - page:
        if not (path.name == "Diag.qml" and member == "log"):
            problems.append("%s: the page has no %s" % (name, member))
    for part, member in set(re.findall(r"(?<![\w.])(?:(?:host|page|syncer\.host|store\.host)\.)?(%s)\.(\w+)" % "|".join(PARTS), code)):
        if member not in parts[part]:
            problems.append("%s: %s has no %s" % (name, PARTS[part], member))
    if path.name in ("Navigation.qml", MAIN.name):
        for view, member in set(re.findall(r"\b(%s)\.(\w+)" % "|".join(VIEWS), code)):
            offered = members(QML / "views" / (VIEWS[view] + ".qml"), 4) | QT_VIEW
            if member not in offered:
                problems.append("%s: %s has no %s" % (name, VIEWS[view], member))
    for member in set(re.findall(r"\bprefs\.(\w+)", code)) - settings:
        problems.append("%s: Settings has no %s" % (name, member))
    for alias, file in re.findall(r'^import "([^"]+\.js)" as (\w+)', path.read_text(encoding="utf-8"), re.M):
        target = (path.parent / alias).resolve()
        if not target.is_file():
            problems.append("%s: missing %s" % (name, alias))
            continue
        offered = set(re.findall(r"^(?:function|var) +(\w+)", target.read_text(encoding="utf-8"), re.M))
        for member in set(re.findall(r"\b%s\.(\w+)" % file, code)) - offered:
            problems.append("%s: %s has no %s" % (name, target.name, member))
    for used in re.findall(r"\b([A-Z]\w+) *\{", code):
        if used in types and used != path.stem:
            folder = next(QML.rglob(used + ".qml")).parent
            imports = re.findall(r'^import "([^".]*(?:\.\.[^"]*)?)"$', path.read_text(encoding="utf-8"), re.M)
            if folder != path.parent and folder not in {(path.parent / i).resolve() for i in imports}:
                problems.append("%s: %s is not imported" % (name, used))
    # In a split-out file, the page's names are only reachable through host.
    if path.suffix == ".qml" and path != MAIN and path.parent.name != "js" and path.name != "Settings.qml":
        own = set(re.findall(r"(?:property +(?:alias|[\w<>]+) +|function +|\bid: *)(\w+)", code))
        for local in re.findall(r"\bvar +([^\n;]+)", code):      # local variables
            own |= set(re.findall(r"(?:^|, *)(\w+) *(?==|,|$| in )", local))
        for arguments in re.findall(r"\bfunction *\w* *\(([^)]*)\)|\bsignal \w+\(([^)]*)\)", code):
            own |= set(re.findall(r"(\w+)(?=\s*(?:,|$))", arguments[0])) | set(re.findall(r"(\w+)(?=\s*(?:,|$))", arguments[1]))
        builtin = {"host", "border", "color", "text", "width", "height", "model", "visible", "clip", "footer", "spacing", "data"}
        siblings = set()
        for other in parts.values():
            siblings |= other
        for view in set(VIEWS.values()):
            siblings |= members(QML / "views" / (view + ".qml"), 4)
        hidden = (page | siblings) - own - builtin
        # Object keys ("name:" after "{", "," or at the start of a line) are not uses.
        uses = re.sub(r"(?m)(^\s*|[{,]\s*)\w+(?=\s*:)", r"\1", code)
        for member in set(re.findall(r"(?<![\w.])([a-zA-Z_]\w*)\b", uses)) & hidden:
            problems.append("%s: %s needs host." % (name, member))

print("\n".join(problems) or "no problems found")
sys.exit(1 if problems else 0)
