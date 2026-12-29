# Contacts64

A text-only contacts app in the style of the Commodore 64, for the Commodore Callback 8020 (Sailfish OS).
It works from the keypad, without needing the touch screen.

It is a work in progress, and it works on your real contacts.
**Before you install it, export a vCard backup of your contacts and copy it off the phone.**
Changes to Google contacts sync to your account.

- [ABOUT.md](ABOUT.md) describes what the app does.
- [TODO.md](TODO.md) lists what is not built yet.
- [CHANGELOG.md](CHANGELOG.md) lists what changed in each version.
- [CONTRIBUTING.md](CONTRIBUTING.md) explains how to build it on macOS or Windows.

## How it was made

Contacts64 was vibe coded in VS Code with [Claude Code](https://claude.com/claude-code), Anthropic's AI coding tool.
It was tried on a Callback 8020 as it went.
Read the code with that in mind, and keep your backup.

## Keys

| Key | Action |
|---|---|
| Up, down (or `5`, `0`) | Move through contacts, numbers or fields, then the commands |
| Left, right (or `7`, `9`) | Page the list, or choose `CALL` or `TEXT` |
| Center select (or `8`) | Choose, or start and stop typing in a field |
| Left soft key | Go back, or delete a character while typing |
| Right soft key | Jump to the commands, and back again |

On the list, `SYS` holds most commands.
Other screens show theirs directly.

## Permissions

The app asks for `Contacts`, `Privileged`, `Accounts`, `Documents`, `Downloads` and `RemovableMedia`.
`Privileged` is needed to see the phone's shared contacts.
It is not on Harbour's allowed list, so the app cannot be submitted to the Jolla Store.

## Known issues

- Google sometimes rejects a change made soon after another one to the same contact (`SYNC ?FAILED 501`).
  The change stays on the phone. Running `SYNC` has cleared it.
- Only US English so far.

## Logs and privacy

`HELP` → `LOG` shows the app log, the phone's sync history and the debug log.
`DEBUG` in `SETUP` turns on the debug log until the app closes.
The app keeps one log a day in Documents on the phone, `contacts64-mon.log` to `contacts64-sun.log`,
and the debug log as `contacts64-debug-mon.log` and so on, so it holds seven days at most.

The app does not write names to its logs, and the debug log masks email addresses and long numbers.
Exports, screenshots and system logs can still show personal data, so check them before sharing.

## Settings

Settings are saved under `/apps/harbour-contacts64/`; a missing or invalid value uses the default.
They likely survive uninstalling. `RESET` in `SETUP` restores the defaults,
or run `dconf reset -f /apps/harbour-contacts64/` on the phone.
Neither changes the sync schedule.

## Reporting a problem

`HELP` → `BUG REPORT` in the app shows what to include and has a QR code that opens the filled-in issue form.
Ask for new features in Discussions.

## License

[MIT](LICENSE).

This is an independent project, not made or endorsed by Commodore or Jolla.
