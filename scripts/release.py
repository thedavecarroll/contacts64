#!/usr/bin/env python3
"""Set the version and date the changelog. It changes files only; git is left to you.

Usage: release.py [VERSION] [--date YYYY-MM-DD]
Without VERSION it uses the one in qml/js/AppInfo.js; without --date, today.
The entries under [Unreleased] in CHANGELOG.md move under "## [VERSION] - DATE".
"""
import argparse, datetime, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INFO = ROOT / "qml" / "js" / "AppInfo.js"
CHANGELOG = ROOT / "CHANGELOG.md"
VERSION = re.compile(r'^(var version = ")([^"]*)(")', re.M)


def read(path):
    with open(path, encoding="utf-8", newline="") as file:
        return file.read()


def write(path, text):
    with open(path, "w", encoding="utf-8", newline="") as file:
        file.write(text)


def number(version):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit("%s is not a version such as 0.2.0" % version)
    return tuple(int(part) for part in version.split("."))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("version", nargs="?")
    parser.add_argument("--date", default=datetime.date.today().isoformat())
    args = parser.parse_args()

    info, changelog = read(INFO), read(CHANGELOG)
    current = VERSION.search(info)[2]
    version = args.version or current
    if number(version) < number(current):
        sys.exit("%s is older than the current version %s" % (version, current))
    try:
        datetime.datetime.strptime(args.date, "%Y-%m-%d")
    except ValueError:
        sys.exit("%s is not a date such as 2026-12-29" % args.date)

    if re.search(r"^## \[%s\]" % re.escape(version), changelog, re.M):
        sys.exit("CHANGELOG.md already has a [%s] section" % version)
    unreleased = re.search(r"^## \[Unreleased\][ \t]*(\r?\n)(.*?)(?=^## |^\[[^\]]+\]: |\Z)", changelog, re.M | re.S)
    if not unreleased:
        sys.exit("CHANGELOG.md has no [Unreleased] section")
    if not any(line.strip() and not line.startswith("###") for line in unreleased[2].splitlines()):
        sys.exit("Nothing is listed under [Unreleased]")

    end, at = unreleased[1], unreleased.start(2)
    heading = "%s## [%s] - %s%s" % (end, version, args.date, end)
    write(CHANGELOG, changelog[:at] + heading + changelog[at:])
    write(INFO, VERSION.sub(lambda m: m[1] + version + m[3], info, count=1))
    print("Version %s, dated %s. Commit and merge, then tag v%s." % (version, args.date, version))


if __name__ == "__main__":
    main()
