# Contacts64

A text-only contacts app in the style of the Commodore 64, for the Commodore Callback 8020 (Sailfish OS).
It works from the keypad, without needing the touch screen.

It works on your real contacts.
**Before you install it, export a vCard backup of your contacts and copy it off the phone.**
Changes to Google contacts sync to your account.

- [ABOUT.md](ABOUT.md) describes what the app does, its keys, settings and logs.
- [CHANGELOG.md](CHANGELOG.md) lists what changed in each version.
- [CONTRIBUTING.md](CONTRIBUTING.md) explains how to build it on macOS or Windows.

## Install

1. On a computer, download the `.rpm` file from the [Releases page](https://github.com/thedavecarroll/contacts64/releases/latest).
2. On the phone, allow installing untrusted software in Settings.
3. Copy the file to the phone's Downloads folder and open it there to install it.
   [Callback Command Center](https://github.com/darkuni/callback-command-center) by darkuni can also install it from your computer, by drag and drop.
4. Start Contacts64 from its icon and accept the [permissions](#permissions) it asks for.

To upgrade, uninstall the old version first.
To remove the app, uninstall it as you would any other.
Your contacts stay, and so do the logs and exports in Documents.
Sync choices made in the app's `SETUP` are the phone's own settings, so they stay too.

### Manual install from a terminal

This needs developer mode on the phone, with a developer password and remote connection turned on.
The commands are for release `0.1.0`; change the file name for a later one.

1. From your computer, copy the file to the phone:

   ```sh
   scp harbour-contacts64-0.1.0-1.noarch.rpm defaultuser@<phone-address>:Downloads/
   ```

2. Connect to the phone, or open its Terminal app and skip this step:

   ```sh
   ssh defaultuser@<phone-address>
   ```

3. Install it, entering the developer password when asked:

   ```sh
   devel-su pkcon install-local ~/Downloads/harbour-contacts64-0.1.0-1.noarch.rpm
   ```

To remove it:

```sh
devel-su pkcon remove harbour-contacts64
```

## Screenshots

The contacts shown are made-up samples.

| Contacts | Contact | Edit |
|---|---|---|
| <img src="screenshots/list.png" width="200" alt="Contacts screen"> | <img src="screenshots/contact.png" width="200" alt="Contact screen"> | <img src="screenshots/edit.png" width="200" alt="Edit screen"> |

| Load | Setup |
|---|---|
| <img src="screenshots/load.png" width="200" alt="Load screen"> | <img src="screenshots/setup.png" width="200" alt="Setup screen"> |

Themes:

| Amiga | VIC-20 | Custom |
|---|---|---|
| <img src="screenshots/theme-amiga.png" width="200" alt="Amiga screen"> | <img src="screenshots/theme-vic20.png" width="200" alt="VIC-20 screen"> | <img src="screenshots/theme-custom.png" width="200" alt="Custom screen"> |

## How it was made

Contacts64 was vibe coded in VS Code with [Claude Code](https://claude.com/claude-code), Anthropic's AI coding tool.
It was tried on a Callback 8020 as it went.
Read the code with that in mind, and keep your backup.

## Permissions

| Permission | Why the app asks |
|---|---|
| `Contacts` | Show, add, edit and delete contacts. It also covers calling and reading SIM contacts |
| `Privileged` | See the phone's shared contacts |
| `Accounts` | Check that the Google account is enabled, and start and schedule contact sync |
| `Documents` | Keep the logs, write exports and import `.vcf` files |
| `Downloads` | Import `.vcf` files |
| `RemovableMedia` | Import `.vcf` files from a memory card |

`Privileged` is not on Harbour's allowed list, so the app cannot be submitted to the Jolla Store.

## Known issues

- Google sometimes rejects a change made soon after another one to the same contact (`SYNC ?FAILED 501`).
  The change stays on the phone. Running `SYNC` has cleared it.
- Only US English so far.

The app writes no names to its logs, but exports and screenshots show personal data, so check them before sharing.

## Reporting a problem

`HELP` → `BUG REPORT` in the app shows what to include and has a QR code that opens the filled-in issue form.
Ask for new features in Discussions.

## License

[MIT](LICENSE).

This is an independent project, not made or endorsed by Commodore or Jolla.
