# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- A list of up to eight saved accounts, opened by the arrow next to the account name field. Up and Down in the field step through it, and a cross on each row removes an account.
- A countdown naming the account, and a Cancel button, while the automatic login waits.
- A button above Options that switches the login screen between the Lich King, Burning Crusade, and Classic backgrounds, each with its logo and music, or picks one at random at each launch.

### Changed

- A password the server refuses is forgotten, and the automatic login turned off, so the next launch doesn't try it again.
- The automatic login waits three seconds instead of one.
- Holding Shift cancels the automatic login at any point during the wait.
- Typing another account name no longer forgets the saved one.
- The saved data in `accountList` uses a new format. Passwords saved by 1.0.0 carry over.

## [1.0.0] - 2026-12-04

### Added

- Initial release.
