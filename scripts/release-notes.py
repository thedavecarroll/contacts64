#!/usr/bin/env python3
"""Check that a tag is ready to release, and print its release notes.

Usage: release-notes.py v0.1.0
It fails if the tag does not match the app's version, if CHANGELOG.md has no
entries for that version, or if anything is still listed under [Unreleased].
"""
import re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def section(changelog, name):
    """The lines under "## [name]", up to the next version or the link list."""
    lines, inside = [], False
    for line in changelog.splitlines():
        if line.startswith("## "):
            inside = line.startswith("## [%s]" % name)
        elif re.match(r"\[[^\]]+\]: ", line):
            inside = False
        elif inside:
            lines.append(line)
    return "\n".join(lines).strip()


def has_entries(text):
    return any(line.strip() and not line.startswith("###") for line in text.splitlines())


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    tag = sys.argv[1]
    info = (ROOT / "qml" / "js" / "AppInfo.js").read_text(encoding="utf-8")
    version = re.search(r'^var version = "(.*)"', info, re.M)[1]
    changelog = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    notes = section(changelog, version)
    problems = []
    if tag != "v" + version:
        problems.append("Tag %s does not match version %s in qml/js/AppInfo.js" % (tag, version))
    if not has_entries(notes):
        problems.append("CHANGELOG.md has no entries under [%s]" % version)
    if has_entries(section(changelog, "Unreleased")):
        problems.append("CHANGELOG.md still has entries under [Unreleased]")
    if problems:
        sys.exit("\n".join(problems))
    sys.stdout.reconfigure(encoding="utf-8")
    print(notes)


if __name__ == "__main__":
    main()
