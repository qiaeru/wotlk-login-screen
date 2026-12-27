# WotLK Login Screen

A cleaner login screen for the World of Warcraft 3.3.5a client. It remembers your accounts and their passwords, can log you in on its own, and lets you pick the background.

![The login screen on the World of Warcraft background, with red buttons and the Remember Password and Log In Automatically checkboxes](docs/screenshot.jpg)

## Features

### Remember your password

Two checkboxes join "Remember Account Name" under the Login button. "Remember Password" fills in your password the next time you start the game, and "Log In Automatically" logs you in a few seconds after the screen appears.

Each box needs the one above it. Checking "Log In Automatically" checks the other two, unchecking "Remember Password" clears the saved password and the automatic login, and unchecking "Remember Account Name" forgets the account along with its password.

### Several accounts

Each account you log in with while "Remember Account Name" is checked joins a list of up to eight, the last one used first. The arrow at the right end of the account field opens the list, where a check marks the account shown: pick an account and its name, saved password, and checkboxes fill in. Typing a saved name does the same. In the account field, Up brings back the accounts after the one shown, one at a time, the way it brings back earlier lines in the chat, and Down goes the other way. The cross at the end of a row takes that account off the list, along with its password.

Only one account logs in automatically, so checking the box for one account unchecks it for the others. That account comes up when the game starts, even if you last logged in with another one. When you come back to the login screen later, the last account used is there instead.

### Automatic login

While the automatic login waits, the dialog box that later says "Connecting" names the account and counts down the seconds. Login or Enter logs in at once. Cancel, Escape, Shift, or typing in the password field keeps you on the login screen this time, and the box stays checked for the next launch. The game tries only once per launch, so a server that's down can't send it into a loop.

If the server refuses your saved password, the login screen forgets it and turns the automatic login off, so the next launch doesn't try the same wrong password again. Some servers lock an account after a few failed logins. If you mistyped the account name or the password, your saved accounts stay as they were.

To wait longer or shorter than three seconds, change `AUTO_LOGIN_DELAY` near the top of `Data/Interface/GlueXML/AccountLogin.lua`.

### Choose the background

The Background button above Options opens a menu, like the Cinematics one, with the three backgrounds that ship with the client: World of Warcraft, The Burning Crusade, and Wrath of the Lich King, each with its own logo and music. The buttons of the login screen follow it too: red for the first two, as in the 1.12 and 2.4.3 clients, and blue for Wrath of the Lich King. The fourth choice, Random, picks one at each launch and never shows the same one twice in a row. The music carries over to the character screens, but their buttons stay blue.

### A cleaner screen

- The account field reads "Account Name" instead of "Battle.net Account Name", without the "Enter your email address" hint, since private servers use plain account names.
- When your account name is already filled in, the cursor starts in the password field, so Enter is enough to log in.
- The buttons that only open Blizzard web pages are gone (Manage Account, Community Site, Credits, Terms of Use), and so are the Blizzard logo, the copyright line, and the "Show Launcher" checkbox. Background, Options, and Cinematics sit together above Quit.
- The new labels follow the client's language: English, French, German, Spanish, Russian, Korean, or Chinese.

## Install

You need a 3.3.5a client (build 12340) patched to load custom GlueXML files, which the stock client refuses. [St0ny's AIO WoW EXE Patcher](https://github.com/Raz0r1337/St0nys-AIO-WoW-EXE-Patcher) does it with patch 19, "Allow custom GlueXML".

1. If your client already has `Data/Interface/GlueXML/AccountLogin.lua` or `AccountLogin.xml`, back them up.
2. Download the zip from the [latest release](../../releases/latest) and unzip it into the folder that holds `Wow.exe`. The two files land in `Data/Interface/GlueXML/`.
3. Restart the game. Reloading the UI doesn't reload the login screen.

To uninstall, delete the two files or put your backups back.

## Where your password is stored

The login screen can't write files of its own, so the saved accounts, their passwords, and the background go into a setting the client already saves in `WTF/Config.wtf`: `accountList`, which Blizzard used for Battle.net game accounts. Passwords are stored there in plain text, and anyone who can open that file can read them. Keep your `WTF` folder to yourself, and use passwords you don't use anywhere else.

The client writes `Config.wtf` when it saves its settings, so a change made on the login screen may be lost if you quit the game without logging in.

## Development

GitHub Actions runs these checks on every push to `main` and every pull request. To run them locally from the repo root:

```sh
mkdir -p build
python3 tests/xml_scripts.py Interface/GlueXML/AccountLogin.xml > build/AccountLogin.xml.lua
luacheck .
lua5.1 tests/remember_boxes_test.lua
xmllint --noout --schema tests/schema/UI.xsd Interface/GlueXML/*.xml
shellcheck package.sh
ruff check
ruff format --check
```

The Python script copies the Lua embedded in the XML into `build/` with the XML's line numbers, so luacheck lints it along with `AccountLogin.lua`. The client's globals are listed once, in `.luarc.json`, which both luacheck and your editor's Lua language server read. The tests cover the saved accounts, the linked checkboxes, refused logins, the automatic login, the background choice, and the labels; LuaJIT runs them too. `tests/schema/UI.xsd` is Blizzard's UI schema for 3.3.5a.

`./package.sh 1.0.0` builds the release zip from the `v1.0.0` tag. Pushing a `v*` tag runs the checks, then publishes the release with that zip and the matching section of the CHANGELOG. Dependabot keeps the GitHub Actions up to date, but not the Ruff version that `ci.yml` pins.

## License

MIT, see [LICENSE](LICENSE). The license covers the changes this repo makes to Blizzard's 3.3.5a GlueXML, not the Blizzard code itself.
