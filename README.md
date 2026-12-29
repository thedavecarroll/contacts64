# Contacts64

A text-only contacts app in the style of the Commodore 64, for the Commodore Callback 8020 (Sailfish OS).
It works from the keypad, without needing the touch screen.

It is a work in progress, and it works on your real contacts.
**Before you install it, export a vCard backup of your contacts and copy it off the phone.**
Changes to Google contacts sync to your account.

- [ABOUT.md](ABOUT.md) describes what the app does, its keys, settings and logs.
- [TODO.md](TODO.md) lists what is not built yet.
- [CHANGELOG.md](CHANGELOG.md) lists what changed in each version.
- [CONTRIBUTING.md](CONTRIBUTING.md) explains how to build it on macOS or Windows.

## How it was made

Contacts64 was vibe coded in VS Code with [Claude Code](https://claude.com/claude-code), Anthropic's AI coding tool.
It was tried on a Callback 8020 as it went.
Read the code with that in mind, and keep your backup.

## Permissions

The app asks for `Contacts`, `Privileged`, `Accounts`, `Documents`, `Downloads` and `RemovableMedia`.
`Privileged` is needed to see the phone's shared contacts.
It is not on Harbour's allowed list, so the app cannot be submitted to the Jolla Store.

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
