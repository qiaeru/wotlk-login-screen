# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.2] - 2026-12-27

### Changed

- The account that logs in automatically comes up only when the game starts. When you come back to the login screen later, the last account used is there instead.

### Fixed

- Mistyping an account name no longer adds it to the list, pushes out the eighth account, or turns off another account's automatic login once the server refuses it.
- Mistyping a password no longer erases the saved one.
- Typing in the password field stops the automatic login, which used to send the half-typed password.
- Checking "Log In Automatically" no longer logs you back in when you return to the login screen before restarting the game.
- Unchecking "Remember Account Name" also forgets a name saved by the original login screen or by 1.0.0.

## [1.1.1] - 2026-12-08

### Fixed

- When the login screen comes back after the terms of use or the survey, the cursor goes to the password field whenever the account name is filled in, not only for the account used last.

## [1.1.0] - 2026-12-05

### Added

- A list of up to eight saved accounts, opened by the arrow at the right end of the account name field. Up and Down in the field go through it, and a cross on each row removes an account.
- A countdown naming the account while the automatic login waits, in the same dialog box as "Connecting", with Login and Cancel buttons.
- A Background button above Options that opens a menu of the World of Warcraft, Burning Crusade, and Wrath of the Lich King backgrounds, each with its logo and music, or a random one at each launch. The buttons of the login screen and its menus turn red with the first two backgrounds, as in the 1.12 and 2.4.3 clients.

### Changed

- A password the server refuses is forgotten, and the automatic login turned off, so the next launch doesn't try it again.
- The automatic login waits three seconds instead of one.
- Holding Shift cancels the automatic login at any point during the wait.
- Typing another account name no longer forgets the saved one.
- The saved data in `accountList` uses a new format. A password saved by 1.0.0 has to be typed again.

## [1.0.0] - 2026-12-04

### Added

- Initial release.

[Unreleased]: https://github.com/qiaeru/wotlk-login-screen/compare/v1.1.2...HEAD
[1.1.2]: https://github.com/qiaeru/wotlk-login-screen/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/qiaeru/wotlk-login-screen/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/qiaeru/wotlk-login-screen/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/qiaeru/wotlk-login-screen/releases/tag/v1.0.0
