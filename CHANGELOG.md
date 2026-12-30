# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-29

### Added

- A text-only contacts app with C64, VIC-20, Amiga and custom themes, worked from the keypad.
- A contact list with favorites on top, and search by name, company or number.
- Calling from the app with a choice of SIM, and handing off to the phone's text and email apps.
- Creating, editing and deleting contacts, including adding and removing fields.
- Import from vCard files and SIMs, marking likely duplicates, into the phone or Google.
- Export of all, selected or single contacts to a vCard file.
- Google contact sync: start it from the app, set its schedule, and see whether each change reached Google.
- Setup for name order, sort order, long lines, shown fields and the SIM used for calls.
- Backup and restore of the app's settings.
- Turning Google contacts on and off; contacts from a switched-off account are hidden.
- Deleting only the phone copy of a contact that is also in Google.
- An app log, the phone's sync history, a debug log and a set of checks (`DIAG`).
- A `BUG REPORT` screen under `HELP` with what an issue asks for and a QR code that opens the filled-in form.
- Packaging without the Sailfish SDK, and builds and releases through GitHub Actions.
