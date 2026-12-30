# Contacts64

A text-only contacts app that looks like a Commodore 64, for the Commodore Callback 8020.

## What it does

- Lists your phone's contacts by name, with favorites first.
`FAVORITE` on a contact adds it; `UNFAVORITE` takes it out.
Contacts that are only in a switched-off account are hidden; restart the app after switching in Settings.
- Finds a contact by name, company or number.
- Shows a contact's details, and whether it is saved on the phone or in Google.
Phone numbers have `CALL` and `TEXT`.
`SHOW ALL` lists everything it holds except the picture.
- Saves all or selected contacts to a `.vcf` file, and loads from one or from a SIM.
- Creates new contacts.
They are saved to Google when contact sync is on, two-way, and the last sync succeeded; otherwise to the phone.
The screen says which.
- Edits a contact's details, and adds or removes entries.
- Deletes contacts, after showing where each one will be deleted from.
- Syncs Google contacts.
The phone may also sync on its own after you save.
- Has C64, VIC-20 and Amiga themes, and a custom one with your own colors.
- Has an app log, the phone's sync history, a debug log that can be enabled until the app closes and a set of checks (`DIAG`) for troubleshooting.

## What it doesn't do

`LOAD` reads SIMs and `.vcf` files only; there is no CSV import.

## Keys

| Key | What it does |
|---|---|
| Up, down (or `5`, `0`) | Move through the list, numbers or fields, then the commands |
| Left, right (or `7`, `9`) | Page the list, pick `CALL` or `TEXT`, or change a setting or color (hold to change a color faster) |
| Center select (or `8`) | Open or choose; start and stop typing in a field |
| Right soft key | Jump to the commands, and back |
| Left soft key | Go back; delete a letter while typing |

On the list, `SYS` holds `FIND`, `ADD`, `SYNC`, `LOAD`, `SAVE` and `SETUP`.
`HELP` sits beside it, with `DIAG`, `LOG`, `BUG REPORT` and `ABOUT` inside.
`MORE` above the commands means there is more to scroll to.

## Setup

`SETUP` opens by itself on the first run; `RETURN` saves that it has been done.
It sets:

- The theme.
- How names show and sort, A-Z or Z-A.
- Which details a contact shows before `SHOW ALL`.
- Whether long lines wrap or scroll (`TEXT`).
- Whether the debug log is on (`DEBUG`). It turns off again when the app closes.
- Which SIM `CALL` uses.
Only a SIM registered on a network is offered, and `CALL` uses the default if the chosen one is not.
- How often the phone syncs your contacts: every hour, every 12 hours, daily or off.
- Whether Google contacts are on (`GOOGLE CONTACTS`).
Only contacts are switched; mail and calendar are left alone.

`CALL` dials at once, without the phone asking first, and the app comes back when that call ends.

The sync and `GOOGLE CONTACTS` choices change the phone's own settings, so they stay after the app is removed.
The other choices change only what this app displays and which SIM it calls with.
They are saved under `/apps/harbour-contacts64/`; a missing or invalid value uses the default.
They likely survive uninstalling.
`RESET ALL` in `SETUP` restores the defaults, or run `dconf reset -f /apps/harbour-contacts64/` on the phone.
Neither changes the sync schedule or `GOOGLE CONTACTS`.

### Backup and restore

`BACKUP` in `SETUP` writes the app's settings, with the date, to `contacts64-config.json` in Documents.
It asks before replacing an earlier backup. `RESTORE` reads it back, after asking.
The file holds no contact data. `DEBUG`, the sync schedule and `GOOGLE CONTACTS` are not in it.

### Custom colors

1. In `SETUP`, open `THEME`.
2. Move to `CUSTOM` and press center select; its colors are listed below.
3. Move to a color, press center select to pick red, green or blue, and use left and right to change it.
Values that would make text unreadable are skipped.
4. Choose `SAVE` to keep the colors, or `RESET` to discard the changes.

## Logs and privacy

`HELP` → `LOG` shows the app log, with tabs for the phone's sync history (`SYNC`) and the debug log (`DEBUG`).
Left and right change tabs; up and down scroll.
`DEBUG` in `SETUP` turns on the debug log until the app closes.
The app keeps one log a day in Documents on the phone, `contacts64-mon.log` to `contacts64-sun.log`,
and the debug log as `contacts64-debug-mon.log` and so on, so it holds seven days at most.

The app does not write names to its logs, and the debug log masks email addresses and long numbers.
Exports, screenshots and system logs can still show personal data, so check them before sharing.

## Sync messages

After you save, delete or favorite a Google contact, the app waits for the sync and then says how it went.
The phone usually starts that sync itself; if it has not after ten seconds, the app asks for one.

| Message | Meaning |
|---|---|
| `SYNCING...` | A sync is running; a period is added each second |
| `SYNC QUEUED` | Your action waits for the running sync to finish |
| `SYNC OK` | The change reached Google |
| `SYNC DONE` | A sync not tied to a change of yours has finished |
| `NOT SYNCED YET`, `ON PHONE ONLY` | The change is saved on the phone, and no sync has started for it |
| `SYNC ?FAILED` and a number, `ON PHONE ONLY` | The change is saved on the phone but did not reach Google |

The contact list refreshes after every sync.

## Finding a contact

`SYS`, then `FIND`, and type part of a name, company or number.
Press center select or down to leave the field, then choose a match.

## Loading contacts

1. `SYS`, then `LOAD`.
2. Choose a SIM, shown with the number of contacts on it, or a `.vcf` file in Documents, Downloads or at the top of a memory card.
3. Set `TO:` to `PHONE` or `GOOGLE`.
Google is offered only when contact sync is on, two-way and working.
4. Entries that look new are marked `*`.
Those marked `DUPLICATE`, `SAME NAME` or `SAME NUMBER` are left out unless you select them.
Select an entry to mark or unmark it, or use `ALL` and `NONE`.
5. Choose `LOAD`.

The file and the SIM are only read.
vCard 2.1, 3.0 and 4.0 files are read.
Pictures, sounds, keys, locations, instant-message accounts and groups are not imported.

## Saving contacts to a file

1. `SYS`, then `SAVE`.
2. Choose `ALL`, or `SELECT`, mark contacts and choose `SAVE`.

`SAVE TO FILE` on a contact writes that one.

The file is written to Documents, named with the date and time.
It holds your contacts' details, so keep it private; the app cannot delete it.
Pictures are not included.

## Editing a contact

1. Open it and choose `EDIT`.
2. Change fields as for a new contact.
`ADD FIELD` puts another field on the form, such as an email, address or birthday.
`REMOVE FIELD` takes off the highlighted one; the contact itself stays.
Dates are typed as `YYYYMMDD`.
3. Choose `SAVE`, or `CANCEL` to leave the contact as it was.

## Deleting a contact

Open it, choose `DELETE`, check where it will be deleted from, then `YES`.
There is no undo in the app; Google keeps deleted contacts in its bin for a while.

For a contact saved on both the phone and Google, `PHONE ONLY` deletes just the phone copy.
Details held only on that copy are lost, so export the contact first if unsure.

## Adding a contact

1. `SYS`, then `ADD`.
2. Pick a field, press center select, type, and press center select again.
3. Choose `SAVE`.

## Good to know

- It works on your real contacts, so back them up first.
- It asks for access to contacts and accounts, including the `Privileged` permission, which it needs to see your contacts.
It also asks for Documents, Downloads and memory card access.

## If sync fails

1. Check that the internet works.
2. Check that the Google account and its contact sync are on, in Settings → Accounts.
3. Sync from Settings → Accounts.
If that fails too, the problem is in the phone's Google sync, not in this app.
4. Remove the Google account and add it again, allowing everything Google asks.

`501 ABORTED` does not say why a sync failed; the phone reports its Google sync failures that way.
The app cannot read the phone's error log.

## Reporting a problem

Open `HELP` → `BUG REPORT`.
It lists what a report needs and what the app fills in: version, phone, Sailfish OS version and diagnostics.
It collects those without running a sync.

`QR CODE` shows a code to scan with another device, which opens the issue form with those fields filled in.
You add what happened, what you expected, the steps and where the contact is stored.
Check the diagnostics and any log lines before submitting.

`HELP` → `DIAG` shows the full set of checks.
Unlike `BUG REPORT`, it runs a real sync when contact sync is on, so anything waiting to upload will upload.
If it says `RESTART APP TO CHECK`, close the app, open it and run `DIAG` again.
