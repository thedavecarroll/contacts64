# Contributing

The app is QML and JavaScript only, packaged as a `noarch` RPM by a Python script.
You do not need the Sailfish SDK, a compiler or any Python packages.

Ask for new features in the repository's Discussions, and report bugs in Issues.

## What you need

- Python 3.9 or later.
- Git.
- A phone running Sailfish OS, to try your change. It was written for the Commodore Callback 8020.
- Optionally, an SSH client, to copy files and read logs.

## Build on macOS

`python3` comes with Apple's Command Line Tools (`xcode-select --install`) or the installer from python.org.

```sh
python3 scripts/check.py
python3 scripts/build-rpm.py
```

## Build on Windows

Install Python from python.org, then in PowerShell:

```powershell
py scripts/check.py
py scripts/build-rpm.py
```

Windows 10 and 11 include `ssh` and `scp`.
The Windows build has not been tried yet; please report what happens.

Both builds write `RPMS/harbour-contacts64-<version>-1.noarch.rpm`.

## Pull requests

1. Fork the repository and make a branch.
2. Make the change, run `check.py` and try it on a phone.
3. Add a line under `[Unreleased]` in `CHANGELOG.md`.
4. Open a pull request. Leave the version as it is, and say what you tried it on.

No build runs on a pull request, so say so if you could not try it on a phone.

## Releases (maintainer only)

GitHub Actions checks and builds only for a `v*` tag, or when the Build workflow is started by hand.
It then verifies the package with the `rpm` tool and installs it into an empty folder.
The package is attached to the run.

To publish a release, set the version and date the changelog:

```sh
python3 scripts/release.py 0.2.0
```

It writes the version to `qml/js/AppInfo.js` and moves the `[Unreleased]` entries in `CHANGELOG.md`
under a heading with that version and today's date. Without a version it keeps the current one.
That section becomes the release notes.
Merge both into `main` with no `[skip ci]` in the merge message, which would also skip the release,
then check, and push a matching tag:

```sh
python3 scripts/release-notes.py v0.2.0
git tag v0.2.0
git push origin v0.2.0
```

The script, which the release also runs, fails if the tag does not match the version,
if the changelog has no entries for it, or if anything is still under `[Unreleased]`.

## Install your build on the phone

1. In the phone's settings, allow installing untrusted software.
2. Uninstall any earlier Contacts64.
3. Copy the package to the phone:

   ```sh
   scp RPMS/harbour-contacts64-<version>-1.noarch.rpm defaultuser@<phone-address>:Downloads/
   ```

4. Open it from the phone's file manager, then start the app from its icon so the sandbox applies.

## When something breaks

A white screen means the QML failed to load.
This shows the error:

```sh
ssh defaultuser@<phone-address> 'QT_LOGGING_TO_CONSOLE=1 sailfish-qml harbour-contacts64 2>&1 & sleep 12; kill $!'
```

For errors while the app runs, enable `DEBUG` in `SETUP`, then copy the logs to a folder outside the repository:

```sh
scp 'defaultuser@<phone-address>:Documents/contacts64-*.log' <folder>
```

## Where things are

| Path | Purpose |
|---|---|
| `qml/harbour-contacts64.qml` | The page: screen state, and moving between screens |
| `qml/commands/` | One file for each command in the menus |
| `qml/views/` | One file per screen, the header and the cover |
| `qml/services/` | What works behind the screens: contacts, sync, calls, import, export, keys, settings, logs, `DIAG` |
| `qml/components/` | Visual pieces shared by the screens |
| `qml/js/` | Name and version, themes, colors, names, files, vCard, schedule, sync data and log helpers |
| `scripts/check.py` | Checks for mistakes that would cause a white screen |
| `scripts/build-rpm.py` | Packages the app |
| `scripts/release.py` | Sets the version and dates the changelog |
| `scripts/release-notes.py` | Checks that a tag is ready and prints its release notes |
| `scripts/make-icons.py` | Redraws the icons in `icons/` |

## Guidelines

- Run `check.py` before building. It does not replace trying the change on a phone.
- Put user-visible text in `qsTr()`. Log lines are not translated.
- Never pass names, numbers or addresses to the log.
- Never commit real contact data: no logs or exports, and screenshots only with made-up contacts.
- Test changes on a contact made for testing, not a real one.
- The name and version are in `qml/js/AppInfo.js`.

## Localization

The screen text is US English, written in the code inside `qsTr()`.
Command and `DIAG` names stay fixed in the code; `commandText` and `labelText` hold what is shown.
Logs and the diagnostics in a bug report stay in English.

To add a language, you need Qt Linguist's `lupdate` and `lrelease`:

```sh
lupdate qml -ts translations/harbour-contacts64-de.ts
# translate the file, then:
lrelease translations/harbour-contacts64-de.ts
```

Commit the `.ts` and `.qm` files. `build-rpm.py` packages every `.qm` file,
and the phone picks the one for its language.
Screen lines are about 25 characters wide, so keep translations short and check them on the phone.
This has not been tried with a real language yet.
