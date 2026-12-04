# wotlk-login-screen

A cleaner login screen for the World of Warcraft 3.3.5a client. It remembers your password and can log you in on its own.

![The login screen with its Remember Password and Log In Automatically checkboxes](docs/screenshot.jpg)

## Features

### Remember your password

Two checkboxes join "Remember Account Name" under the Login button. "Remember Password" fills in your password the next time you start the game, and "Log In Automatically" logs you in one second after the screen appears.

Each box needs the one above it. Checking "Log In Automatically" checks the other two, and unchecking "Remember Account Name" clears all three along with the saved password. Typing a different account name forgets the saved password too.

### Automatic login

While the automatic login waits, a line above the Login button says so. Press Escape or hold Shift to stay on the login screen this time; the box stays checked for the next launch. The game tries only once per launch, so a wrong password or a server that's down can't send it into a loop.

To wait longer or shorter than one second, change `AUTO_LOGIN_DELAY` near the top of `Data/Interface/GlueXML/AccountLogin.lua`.

### A cleaner screen

- The account field reads "Account Name" instead of "Battle.net Account Name", without the "Enter your email address" hint, since private servers use plain account names.
- When your account name is already filled in, the cursor starts in the password field, so Enter is enough to log in.
- The buttons that only open Blizzard web pages are gone (Manage Account, Community Site, Credits, Terms of Use), and so are the Blizzard logo, the copyright line, and the "Show Launcher" checkbox. Options and Cinematics sit together above Quit.
- The new labels follow the client's language: English, French, German, Spanish, Russian, Korean, or Chinese.

## Install

You need a 3.3.5a client (build 12340) patched to load custom GlueXML files, which the stock client refuses. [St0ny's AIO WoW EXE Patcher](https://github.com/Raz0r1337/St0nys-AIO-WoW-EXE-Patcher) does it with patch 19, "Allow custom GlueXML".

1. If your client already has `Data/Interface/GlueXML/AccountLogin.lua` or `AccountLogin.xml`, back them up.
2. Download the zip from the [latest release](../../releases/latest) and unzip it into the folder that holds `Wow.exe`. The two files land in `Data/Interface/GlueXML/`.
3. Restart the game. Reloading the UI doesn't reload the login screen.

To uninstall, delete the two files or put your backups back.

## Where your password is stored

The login screen can't write files of its own, so the password goes into a setting the client already saves in `WTF/Config.wtf`: `accountList`, which Blizzard used for Battle.net game accounts. It's stored there in plain text, and anyone who can open that file can read it. Keep your `WTF` folder to yourself, and use a password you don't use anywhere else.

## Development

GitHub Actions runs these checks on every push and pull request. To run them locally from the repo root:

```sh
mkdir -p build
python3 tests/xml_scripts.py Interface/GlueXML/AccountLogin.xml > build/AccountLogin.xml.lua
luacheck .
lua5.1 tests/remember_boxes_test.lua
xmllint --noout --schema tests/schema/UI.xsd Interface/GlueXML/*.xml
shellcheck package.sh
```

The Python script copies the Lua embedded in the XML into `build/` with the XML's line numbers, so luacheck lints it along with `AccountLogin.lua`. The client's globals are listed once, in `.luarc.json`, which both luacheck and your editor's Lua language server read. The tests cover the saved password, the linked checkboxes, and the labels; LuaJIT runs them too. `tests/schema/UI.xsd` is Blizzard's UI schema for 3.3.5a.

`./package.sh 1.0.0` builds the release zip from the `v1.0.0` tag. Pushing a `v*` tag runs the checks, then publishes the release with that zip and the matching section of the CHANGELOG. Dependabot keeps the GitHub Actions up to date.

## License

MIT, see [LICENSE](LICENSE). The license covers the changes this repo makes to Blizzard's 3.3.5a GlueXML, not the Blizzard code itself.
