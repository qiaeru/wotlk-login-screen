-- Tests for the saved accounts, the linked checkboxes, refused logins, the automatic login, the background choice, and the labels.
-- Runs outside the game with Lua 5.1 or LuaJIT, from the repo root:
--   lua5.1 tests/remember_boxes_test.lua

local SOURCE = "Interface/GlueXML/AccountLogin.lua";

local function readSource()
	local file = assert(io.open(SOURCE, "r"));
	local source = file:read("*a");
	file:close();
	return source;
end

local function readHead()
	return assert(readSource():match("^(.-)\nfunction AccountLogin_OnLoad"), "AccountLogin_OnLoad not found");
end

local function checkbox(checked)
	return {
		checked = checked,
		GetChecked = function(self) return self.checked and 1 or nil; end,
		SetChecked = function(self, value) self.checked = (value == 1 or value == true); end,
	};
end

-- Loads the top of AccountLogin.lua, where the new code lives, against stand-ins for the client.
-- saved is the accountList setting, accountName the saved account name, source the code to run instead.
local function load(locale, saved, accountName, source)
	local env = {
		string = string, math = math, table = table, select = select, ipairs = ipairs, pairs = pairs, type = type, tonumber = tonumber,
		random = function(n) return n; end,
	};
	env._G = env;
	env.LOGIN_UNKNOWN_ACCOUNT = "<html>The information you have entered is not valid.</html>";
	env.LOGIN_SERVER_DOWN = "Login Server Down";
	env.GetCVar = function() return locale; end
	env.GetSavedAccountList = function() return env.saved; end
	env.SetSavedAccountList = function(value) env.saved = value; end
	env.GetSavedAccountName = function() return env.accountName; end
	env.SetSavedAccountName = function(value) env.accountName = value; end
	env.saved = saved or "";
	env.accountName = accountName or "";
	env.AccountLoginSaveAccountName = checkbox(false);
	env.AccountLoginSavePassword = checkbox(false);
	env.AccountLoginAutoLogin = checkbox(false);
	-- Like the client, hiding a shown frame runs its OnHide script
	env.AccountLoginAutoLoginStatus = {
		shown = true,
		Show = function(self) self.shown = true; end,
		IsShown = function(self) return self.shown; end,
		Hide = function(self)
			if ( self.shown ) then
				self.shown = false;
				env.AccountLogin_AutoLoginOnHide(self);
			end
		end,
	};
	env.AccountLoginPasswordEdit = {
		text = "",
		GetText = function(self) return self.text; end,
		SetText = function(self, text) self.text = text; end,
	};
	-- Like the client, changing the name field runs its OnTextChanged script
	env.AccountLoginAccountEdit = {
		text = "",
		GetText = function(self) return self.text; end,
		SetText = function(self, text) self.text = text; env.AccountLogin_OnAccountNameChanged(); end,
	};
	env.AccountLogin_UpdateAccountList = function() end;
	env.GlueDialog = {
		which = nil,
		shown = false,
		IsShown = function(self) return self.shown; end,
		Hide = function(self) self.shown = false; end,
	};
	env.GlueDialogTypes = {};
	env.GlueDialog_Show = function(which, text)
		env.GlueDialog.which = which;
		env.GlueDialog.shown = true;
		env.dialogText = text;
	end
	env.GlueDialogText = {
		text = "",
		calls = 0,
		SetFormattedText = function(self, fmt, ...)
			self.calls = self.calls + 1;
			self.text = string.format(fmt, ...);
		end,
	};
	env.IsShiftKeyDown = function() return env.shiftKeyDown; end
	env.shiftKeyDown = false;
	env.PlaySound = function() end
	env.LOGIN = "Login";
	env.CANCEL = "Cancel";
	env.AccountLoginUI = { shown = true, IsShown = function(self) return self.shown; end };
	env.TOSFrame = { shown = false, IsShown = function(self) return self.shown; end };
	env.loginCalls = 0;
	env.AccountLogin_Login = function() env.loginCalls = env.loginCalls + 1; end;

	local chunk = assert(loadstring(source or readHead(), "=" .. SOURCE));
	setfenv(chunk, env);
	chunk();
	env.AccountLogin_LoadStore();
	return env;
end

-- Loads the whole file, for the tests of AccountLogin_OnShow and AccountLogin_Login.
local function loadScreen(saved, accountName)
	local env = load("enUS", saved, accountName, readSource());
	local function nothing() end
	env.AccountLogin_UpdateAccountList = nothing;
	env.AccountLogin_ShowUserAgreements = nothing;
	env.PlayGlueMusic = nothing;
	env.PlayGlueAmbience = nothing;
	env.StopAllSFX = nothing;
	env.GlueAmbienceTracks = {};
	env.AccountLoginAccountList = { Hide = nothing };
	env.AccountLoginBackgroundMenu = { Hide = nothing };
	env.AccountLoginAccountEdit.SetFocus = function() env.focus = "name"; end
	env.AccountLoginPasswordEdit.SetFocus = function() env.focus = "password"; end
	env.TOSAccepted = function() return env.tosAccepted; end
	env.tosAccepted = true;
	env.DefaultServerLogin = function(name, password) env.sent = name .. "/" .. password; end
	env.AccountLoginAutoLoginStatus.shown = false;
	env.show = function() env.AccountLogin_OnShow({ SetSequence = nothing }); end
	return env;
end

-- Clicking a checkbox flips it, then runs its OnClick handler.
local function click(env, name)
	local box = env[name];
	box.checked = not box.checked;
	env.AccountLogin_UpdateRememberBoxes(box);
end

local function boxes(env)
	return (env.AccountLoginSaveAccountName.checked and "N" or "-")
		.. (env.AccountLoginSavePassword.checked and "P" or "-")
		.. (env.AccountLoginAutoLogin.checked and "A" or "-");
end

-- Types a name and a password, sets the boxes ("NPA" for all three, "N--" for the name only),
-- then clicks the login button: AccountLogin_Login without the call to the server.
local function login(env, name, password, checked)
	env.AccountLoginAccountEdit:SetText(name);
	env.AccountLoginPasswordEdit:SetText(password);
	env.AccountLoginSaveAccountName.checked = (checked:sub(1, 1) == "N");
	env.AccountLoginSavePassword.checked = (checked:sub(2, 2) == "P");
	env.AccountLoginAutoLogin.checked = (checked:sub(3, 3) == "A");
	env.AccountLogin_RememberLogin(name, password);
end

local tests = {};
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn }; end

local function equal(actual, expected, what)
	if ( actual ~= expected ) then
		error(string.format("%s: expected %q, got %q", what, tostring(expected), tostring(actual)), 2);
	end
end

-- Saved accounts

test("stores names and passwords with any character", function()
	local env = load("enUS");
	login(env, "Main", "a|b,c%d:é ", "NP-");
	local reloaded = load("enUS", env.saved, env.accountName);
	equal(reloaded.AccountLogin_GetPassword(reloaded.AccountLogin_GetSavedAccounts()[1]), "a|b,c%d:é ", "password");
end)

-- DefaultServerLogin writes zeros over the password string, and every variable with the same text
-- shares it: an account must never hold that string itself.
test("an account never holds the password string the client gets", function()
	local env = load("enUS");
	login(env, "Main", "hunter2", "NP-");
	local account = env.AccountLogin_GetSavedAccounts()[1];
	for key, value in pairs(account) do
		if ( value == "hunter2" ) then
			error("account." .. key .. " is the password itself", 0);
		end
	end
	equal(env.saved, "WLS1|A=,Main,hunter2", "saved value");
end)

test("keeps the last used account first and at most eight", function()
	local env = load("enUS");
	for i = 1, 10 do
		login(env, "Alt" .. i, "", "N--");
	end
	login(env, "ALT5", "", "N--");
	local accounts = env.AccountLogin_GetSavedAccounts();
	equal(#accounts, 8, "accounts");
	equal(accounts[1].name, "ALT5", "first account");
	equal(accounts[2].name, "Alt10", "second account");
	equal(accounts[8].name, "Alt3", "last account");
	equal(env.accountName, "ALT5", "saved account name");
end)

test("doesn't save an account when Remember Account Name is unchecked", function()
	local env = load("enUS", "WLS1|A=,Main,", "Main");
	login(env, "Main", "hunter2", "---");
	equal(#env.AccountLogin_GetSavedAccounts(), 0, "accounts");
	equal(env.accountName, "", "saved account name");
	equal(env.saved, "", "saved value");
end)

test("only one account logs in automatically", function()
	local env = load("enUS");
	login(env, "Main", "hunter2", "NPA");
	login(env, "Alt", "secret", "NPA");
	equal(env.AccountLogin_GetAutoLoginAccount().name, "Alt", "auto-login account");
	equal(env.saved, "WLS1|A=a,Alt,secret|A=,Main,hunter2", "saved value");
end)

test("logging in another account by hand keeps the automatic one", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2", "Main");
	login(env, "Alt", "secret", "N--");
	equal(env.AccountLogin_GetAutoLoginAccount().name, "Main", "auto-login account");
end)

test("never logs in automatically without a password", function()
	local env = load("enUS", "WLS1|A=a,Main,", "Main");
	equal(env.AccountLogin_GetAutoLoginAccount(), nil, "auto-login account");
end)

-- The name field and the checkboxes

test("typing a saved account name fills in its password and checkboxes", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2|A=,Alt,", "Main");
	env.AccountLoginAccountEdit:SetText("main");
	equal(env.AccountLoginPasswordEdit.text, "hunter2", "password");
	equal(boxes(env), "NPA", "boxes");
	env.AccountLoginAccountEdit:SetText("Alt");
	equal(env.AccountLoginPasswordEdit.text, "", "password");
	equal(boxes(env), "N--", "boxes");
end)

test("typing a new name takes the saved password out", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	env.AccountLoginAutoLoginStatus.shown = true;
	env.AccountLoginAccountEdit:SetText("Mai");
	equal(env.AccountLoginPasswordEdit.text, "", "password");
	equal(boxes(env), "N--", "boxes");
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
	equal(env.saved, "WLS1|A=a,Main,hunter2", "saved value");
end)

test("checking auto-login checks the two boxes above and flags the saved password", function()
	local env = load("enUS", "WLS1|A=,Main,hunter2", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	click(env, "AccountLoginAutoLogin");
	equal(boxes(env), "NPA", "boxes");
	equal(env.saved, "WLS1|A=a,Main,hunter2", "saved value");
end)

test("unchecking auto-login keeps the password and stops a pending login", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	env.AccountLoginAutoLoginStatus.shown = true;
	click(env, "AccountLoginAutoLogin");
	equal(boxes(env), "NP-", "boxes");
	equal(env.saved, "WLS1|A=,Main,hunter2", "saved value");
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
end)

test("checking remember password checks the account name", function()
	local env = load("enUS");
	click(env, "AccountLoginSavePassword");
	equal(boxes(env), "NP-", "boxes");
end)

test("unchecking remember password erases it and turns off auto-login", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	click(env, "AccountLoginSavePassword");
	equal(boxes(env), "N--", "boxes");
	equal(env.saved, "WLS1|A=,Main,", "saved value");
end)

test("unchecking the account name forgets that account only", function()
	local env = load("enUS", "WLS1|D=tbc|A=a,Main,hunter2|A=,Alt,", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	click(env, "AccountLoginSaveAccountName");
	equal(boxes(env), "---", "boxes");
	equal(env.saved, "WLS1|D=tbc|A=,Alt,", "saved value");
	equal(env.accountName, "", "saved account name");
end)

test("unchecking the account name forgets a name saved by the stock login screen", function()
	local env = load("enUS", "", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	env.AccountLoginSaveAccountName.checked = true;
	click(env, "AccountLoginSaveAccountName");
	equal(env.accountName, "", "saved account name");
	local env2 = load("enUS", "", "Main");
	env2.AccountLoginAccountEdit:SetText("Other");
	env2.AccountLoginSaveAccountName.checked = true;
	click(env2, "AccountLoginSaveAccountName");
	equal(env2.accountName, "Main", "another saved account name");
end)

-- The history's newest line comes first under Up, so it's the last one in the list.
test("Up goes from the account in the field to the next ones, then back to it", function()
	local env = load("enUS", "WLS1|A=,Main,|A=,Alt,|A=,Third,", "Main");
	equal(table.concat(env.AccountLogin_GetAccountHistory("alt"), " "), "Alt Main Third", "history");
end)

test("Up from a name that isn't saved starts with the last account used", function()
	local env = load("enUS", "WLS1|A=,Main,|A=,Alt,", "Main");
	equal(table.concat(env.AccountLogin_GetAccountHistory("Someone"), " "), "Alt Main", "history");
	equal(#load("enUS").AccountLogin_GetAccountHistory(""), 0, "lines without accounts");
end)

test("the cross forgets the account in the name field", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2|A=,Alt,", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	env.AccountLogin_RemoveSavedAccount(1);
	equal(env.saved, "WLS1|A=,Alt,", "saved value");
	equal(env.accountName, "", "saved account name");
	equal(boxes(env), "---", "boxes");
	equal(env.AccountLoginPasswordEdit.text, "", "password");
end)

test("the cross on another account leaves the name field alone", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2|A=,Alt,", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	env.AccountLogin_RemoveSavedAccount(2);
	equal(env.saved, "WLS1|A=a,Main,hunter2", "saved value");
	equal(boxes(env), "NPA", "boxes");
	equal(env.AccountLoginPasswordEdit.text, "hunter2", "password");
end)

-- Refused password

test("a refused password is forgotten", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2", "Main");
	login(env, "Main", "hunter2", "NPA");
	equal(env.AccountLogin_IsLoginRefused("OKAY", env.LOGIN_UNKNOWN_ACCOUNT), true, "refused");
	env.AccountLogin_OnLoginRefused("Main");
	equal(env.saved, "WLS1|A=,Main,", "saved value");
	equal(boxes(env), "N--", "boxes");
	equal(env.AccountLoginPasswordEdit.text, "", "password");
end)

test("the refusal is recognized by its key too", function()
	local env = load("enUS");
	equal(env.AccountLogin_IsLoginRefused("LOGIN_INCORRECT_PASSWORD"), true, "refused");
end)

test("a server that's down isn't a refused password", function()
	local env = load("enUS");
	equal(env.AccountLogin_IsLoginRefused("OKAY", env.LOGIN_SERVER_DOWN), false, "refused");
	equal(env.AccountLogin_IsLoginRefused(nil, 3), false, "refused");
end)

test("a mistyped account name leaves the saved accounts as they were", function()
	local saved = "WLS1|A=a,Main,hunter2";
	for i = 2, 8 do
		saved = saved .. "|A=,Alt" .. i .. ",secret" .. i;
	end
	for _, checked in ipairs({ "NPA", "N--", "---" }) do
		local env = load("enUS", saved, "Main");
		login(env, "Mian", "hunter2", checked);
		env.AccountLogin_OnLoginRefused("Mian");
		equal(env.saved, saved, "saved value");
		equal(env.accountName, "Main", "saved account name");
		equal(boxes(env), checked, "boxes");
	end
end)

test("a mistyped password brings the saved one back", function()
	local env = load("enUS", "WLS1|A=,Alt,|A=a,Main,hunter2", "Alt");
	login(env, "Main", "hunter3", "NPA");
	env.AccountLogin_OnLoginRefused("Main");
	equal(env.saved, "WLS1|A=,Alt,|A=a,Main,hunter2", "saved value");
	equal(env.AccountLoginPasswordEdit.text, "hunter2", "password");
	equal(boxes(env), "NPA", "boxes");
	-- The saved one is refused in turn
	login(env, "Main", "hunter2", "NPA");
	env.AccountLogin_OnLoginRefused("Main");
	equal(env.saved, "WLS1|A=,Alt,|A=,Main,", "saved value");
end)

test("a refused first password isn't saved, and the boxes stay checked for the next try", function()
	local env = load("enUS", "WLS1|A=,Main,", "Main");
	login(env, "Main", "hunter3", "NP-");
	env.AccountLogin_OnLoginRefused("Main");
	equal(env.saved, "WLS1|A=,Main,", "saved value");
	equal(env.AccountLoginPasswordEdit.text, "", "password");
	equal(boxes(env), "NP-", "boxes");
	login(env, "Main", "hunter2", boxes(env));
	equal(env.saved, "WLS1|A=,Main,hunter2", "saved value after the next try");
end)

-- Automatic login

test("typing a password cancels the automatic login", function()
	local env = load("enUS", "WLS1|A=a,Main,hunter2", "Main");
	env.AccountLoginAccountEdit:SetText("Main");
	env.AccountLogin_StartAutoLogin("Main");
	env.AccountLogin_AutoLoginOnUpdate(env.AccountLoginAutoLoginStatus, 1);
	equal(env.AccountLoginAutoLoginStatus.shown, true, "pending login");
	env.AccountLoginPasswordEdit:SetText("hunter2h");
	env.AccountLogin_AutoLoginOnUpdate(env.AccountLoginAutoLoginStatus, 3);
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
	equal(env.GlueDialog.shown, false, "dialog");
	equal(env.loginCalls, 0, "login calls");
end)

test("starting the automatic login shows the countdown", function()
	local env = load("enUS");
	env.AccountLoginAutoLoginStatus.shown = false;
	env.AccountLogin_StartAutoLogin("Main");
	equal(env.GlueDialog.which, "WLS_AUTO_LOGIN", "dialog");
	equal(env.dialogText, string.format(env.AUTO_LOGIN_STATUS, "Main", 3), "dialog text");
	equal(env.AccountLoginAutoLoginStatus:IsShown(), true, "pending login");
end)

test("the countdown updates the dialog only when the seconds change", function()
	local env = load("enUS");
	local status = env.AccountLoginAutoLoginStatus;
	env.AccountLogin_StartAutoLogin("Main");
	env.AccountLogin_AutoLoginOnUpdate(status, 0.5);
	env.AccountLogin_AutoLoginOnUpdate(status, 0.4);
	equal(env.GlueDialogText.calls, 0, "updates");
	env.AccountLogin_AutoLoginOnUpdate(status, 0.2);
	equal(env.GlueDialogText.calls, 1, "updates");
	equal(env.GlueDialogText.text, string.format(env.AUTO_LOGIN_STATUS, "Main", 2), "dialog text");
end)

test("the login runs once when the countdown ends", function()
	local env = load("enUS");
	local status = env.AccountLoginAutoLoginStatus;
	env.AccountLogin_StartAutoLogin("Main");
	env.AccountLogin_AutoLoginOnUpdate(status, 2);
	env.AccountLogin_AutoLoginOnUpdate(status, 1);
	equal(env.loginCalls, 1, "login calls");
	equal(status.shown, false, "pending login");
end)

test("holding Shift cancels the automatic login", function()
	local env = load("enUS");
	env.AccountLogin_StartAutoLogin("Main");
	env.shiftKeyDown = true;
	env.AccountLogin_AutoLoginOnUpdate(env.AccountLoginAutoLoginStatus, 0.1);
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
	equal(env.loginCalls, 0, "login calls");
end)

test("closing the dialog cancels the automatic login", function()
	local env = load("enUS");
	env.AccountLogin_StartAutoLogin("Main");
	env.GlueDialog.shown = false;
	env.AccountLogin_AutoLoginOnUpdate(env.AccountLoginAutoLoginStatus, 0.1);
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
	equal(env.loginCalls, 0, "login calls");
	local env2 = load("enUS");
	env2.AccountLogin_StartAutoLogin("Main");
	env2.GlueDialog.which = "WLS_SOMETHING_ELSE";
	env2.AccountLogin_AutoLoginOnUpdate(env2.AccountLoginAutoLoginStatus, 0.1);
	equal(env2.AccountLoginAutoLoginStatus.shown, false, "pending login");
	equal(env2.loginCalls, 0, "login calls");
end)

test("the login waits behind the terms or a hidden login screen", function()
	local env = load("enUS");
	env.AccountLogin_StartAutoLogin("Main");
	env.TOSFrame.shown = true;
	env.AccountLogin_AutoLoginOnUpdate(env.AccountLoginAutoLoginStatus, 3);
	equal(env.loginCalls, 0, "login calls");
	local env2 = load("enUS");
	env2.AccountLogin_StartAutoLogin("Main");
	env2.AccountLoginUI.shown = false;
	env2.AccountLogin_AutoLoginOnUpdate(env2.AccountLoginAutoLoginStatus, 3);
	equal(env2.loginCalls, 0, "login calls");
end)

test("the dialog buttons log in and cancel", function()
	local env = load("enUS");
	env.AccountLogin_StartAutoLogin("Main");
	local dialog = env.GlueDialogTypes["WLS_AUTO_LOGIN"];
	equal(dialog.button1, env.LOGIN, "login button");
	equal(dialog.button2, env.CANCEL, "cancel button");
	dialog.OnAccept();
	equal(env.loginCalls, 1, "login calls");
	local env2 = load("enUS");
	env2.AccountLogin_StartAutoLogin("Main");
	env2.GlueDialogTypes["WLS_AUTO_LOGIN"].OnCancel();
	equal(env2.AccountLoginAutoLoginStatus.shown, false, "pending login");
	equal(env2.loginCalls, 0, "login calls");
end)

test("hiding the status frame closes only the automatic login dialog", function()
	local env = load("enUS");
	env.AccountLogin_StartAutoLogin("Main");
	env.AccountLogin_AutoLoginOnHide(env.AccountLoginAutoLoginStatus);
	equal(env.GlueDialog.shown, false, "dialog");
	local env2 = load("enUS");
	env2.AccountLogin_StartAutoLogin("Main");
	env2.GlueDialog.which = "WLS_SOMETHING_ELSE";
	env2.AccountLogin_AutoLoginOnHide(env2.AccountLoginAutoLoginStatus);
	equal(env2.GlueDialog.shown, true, "dialog");
end)

-- The login screen as a whole

test("the automatic account comes up at launch, then the last one used", function()
	local env = loadScreen("WLS1|A=,Alt,|A=a,Main,hunter2", "Alt");
	env.show();
	equal(env.AccountLoginAccountEdit.text, "Main", "account at launch");
	equal(boxes(env), "NPA", "boxes");
	equal(env.focus, "password", "focus");
	equal(env.AccountLoginAutoLoginStatus.shown, true, "pending login");
	env.AccountLogin_OnHide();
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
	env.show();
	equal(env.AccountLoginAccountEdit.text, "Alt", "account on the way back");
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
end)

test("checking auto-login waits for the next launch", function()
	for _, tosAccepted in ipairs({ true, false }) do
		local env = loadScreen("", "");
		env.tosAccepted = tosAccepted;
		env.show();
		equal(env.focus, "name", "focus");
		env.tosAccepted = true;
		env.AccountLoginAccountEdit:SetText("Main");
		env.AccountLoginPasswordEdit:SetText("hunter2");
		click(env, "AccountLoginAutoLogin");
		env.AccountLogin_Login();
		equal(env.sent, "Main/hunter2", "login sent");
		equal(env.saved, "WLS1|A=a,Main,hunter2", "saved value");
		env.AccountLogin_OnHide();
		env.show();
		equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
	end
end)

test("the automatic login waits until the terms are accepted", function()
	local env = loadScreen("WLS1|A=a,Main,hunter2", "Main");
	env.tosAccepted = false;
	env.show();
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
end)

test("a refusal undoes the login in progress only", function()
	local env = loadScreen("WLS1|A=,Main,hunter2", "Main");
	env.show();
	env.AccountLogin_OnEvent("OPEN_STATUS_DIALOG", "OKAY", env.LOGIN_UNKNOWN_ACCOUNT);
	equal(env.saved, "WLS1|A=,Main,hunter2", "saved value without a login");
	env.AccountLogin_Login();
	env.AccountLogin_OnEvent("UPDATE_STATUS_DIALOG", env.LOGIN_SERVER_DOWN);
	equal(env.saved, "WLS1|A=,Main,hunter2", "saved value with the server down");
	env.AccountLogin_OnEvent("OPEN_STATUS_DIALOG", "OKAY", env.LOGIN_UNKNOWN_ACCOUNT);
	equal(env.saved, "WLS1|A=,Main,", "saved value after the refusal");
end)

test("logging in without a name saves nothing", function()
	local env = loadScreen("WLS1|A=,Main,hunter2", "Main");
	env.AccountLogin_Login();
	equal(env.sent, "/", "login sent");
	equal(env.saved, "WLS1|A=,Main,hunter2", "saved value");
	equal(env.accountName, "Main", "saved account name");
end)

test("ignores saved data it can't read", function()
	for _, saved in ipairs({ "!Main|Alt|", "WLS1", "WLS10|A=,Main,", "WLS1|A=Main|A=,,x|A=a,Main|X=1|D=|L=random" }) do
		local env = load("enUS", saved);
		equal(#env.AccountLogin_GetSavedAccounts(), 0, "accounts in " .. saved);
		equal(env.AccountLogin_ChooseBackground(), "wotlk", "background in " .. saved);
	end
	local env = load("enUS", "WLS1|A=broken|A=,Main,hunter2");
	equal(env.AccountLogin_GetSavedAccounts()[1].name, "Main", "account after a broken one");
end)

-- Background

test("random never shows the same background twice in a row", function()
	local env = load("enUS");
	for _, last in ipairs({ "wotlk", "tbc", "classic" }) do
		for n = 1, 2 do
			env.random = function() return n; end
			local key = env.AccountLogin_PickBackground("random", last);
			if ( key == last ) then
				error("random gave " .. key .. " again", 0);
			end
		end
	end
end)

test("the menu lists the backgrounds in the Cinematics menu's order, then Random", function()
	local env = load("enUS");
	local labels = {};
	for index = 1, 4 do
		labels[index] = env.AccountLogin_GetBackgroundLabel(env.AccountLogin_GetBackgroundChoice(index));
	end
	equal(table.concat(labels, ", "), "World of Warcraft, The Burning Crusade, Wrath of the Lich King, Random", "labels");
	equal(env.AccountLogin_GetBackgroundChoice(5), nil, "fifth choice");
	env.BURNING_CRUSADE = "Burning Crusade";
	equal(env.AccountLogin_GetBackgroundLabel("tbc"), "Burning Crusade", "the client's string");
end)

test("a background picked in the menu is saved", function()
	local env = load("enUS", "WLS1|A=,Main,", "Main");
	equal(env.AccountLogin_SetBackgroundChoice("classic", "wotlk"), "classic", "shown");
	equal(env.saved, "WLS1|D=classic|A=,Main,", "saved value");
end)

test("Random in the menu shows another background at once and remembers it", function()
	local env = load("enUS", "WLS1|D=wotlk|A=,Main,", "Main");
	local key = env.AccountLogin_SetBackgroundChoice("random", "wotlk");
	if ( key == "wotlk" ) then
		error("random kept the background shown", 0);
	end
	equal(env.saved, "WLS1|D=random|L=" .. key .. "|A=,Main,", "saved value");
end)

test("red buttons use the blue textures' files without -Blue", function()
	local env = load("enUS");
	equal(env.AccountLogin_GetRedButtonTexture("Interface\\Glues\\Common\\Glue-Panel-Button-Up-Blue"), "Interface\\Glues\\Common\\Glue-Panel-Button-Up", "up");
	equal(env.AccountLogin_GetRedButtonTexture("Interface\\Glues\\Common\\Glue-Panel-Button-Highlight-Blue.blp"), "Interface\\Glues\\Common\\Glue-Panel-Button-Highlight.blp", "with extension");
	equal(env.AccountLogin_GetRedButtonTexture("Interface\\Glues\\Common\\Glue-Panel-Button-Disabled"), "Interface\\Glues\\Common\\Glue-Panel-Button-Disabled", "disabled");
end)

test("a random background is remembered for the next launch", function()
	local env = load("enUS", "WLS1|D=random|L=wotlk|A=,Main,", "Main");
	local key = env.AccountLogin_ChooseBackground();
	equal(env.saved, "WLS1|D=random|L=" .. key .. "|A=,Main,", "saved value");
end)

test("an unknown background falls back to Wrath of the Lich King", function()
	local env = load("enUS", "WLS1|D=cataclysm");
	equal(env.AccountLogin_ChooseBackground(), "wotlk", "background");
	equal(env.AccountLogin_GetBackgroundLabel("random"), "Random", "label");
end)

-- Labels

test("labels follow the client language", function()
	local env = load("frFR");
	equal(env.SAVE_PASSWORD, "Se souvenir du mot de passe", "SAVE_PASSWORD");
	equal(env.AUTO_LOGIN_LABEL, "Connexion automatique", "AUTO_LOGIN_LABEL");
	equal(string.format(env.AUTO_LOGIN_STATUS, "MAIN", 3), "Connexion à MAIN dans 3...", "AUTO_LOGIN_STATUS");
	equal(env.AccountLogin_GetBackgroundLabel("random"), "Aléatoire", "background label");
end)

test("labels fall back to English", function()
	local env = load("enGB");
	equal(env.SAVE_PASSWORD, "Remember Password", "SAVE_PASSWORD");
	equal(env.AUTO_LOGIN_LABEL, "Log In Automatically", "AUTO_LOGIN_LABEL");
end)

test("every countdown text takes the account name, then the seconds", function()
	for _, locale in ipairs({ "deDE", "enUS", "esES", "esMX", "frFR", "koKR", "ruRU", "zhCN", "zhTW" }) do
		local text = string.format(load(locale).AUTO_LOGIN_STATUS, "MAIN", 7);
		if ( not text:find("MAIN", 1, true) or not text:find("7", 1, true) ) then
			error(locale .. ": " .. text, 0);
		end
	end
end)

test("a string already defined by the client wins", function()
	local env = { string = string, math = math, ipairs = ipairs, GetCVar = function() return "frFR"; end, SAVE_PASSWORD = "From the client" };
	local chunk = assert(loadstring(readHead()));
	setfenv(chunk, env);
	chunk();
	equal(env.SAVE_PASSWORD, "From the client", "SAVE_PASSWORD");
end)

local failed = 0;
for _, t in ipairs(tests) do
	local ok, err = pcall(t.fn);
	if ( ok ) then
		print("ok   " .. t.name);
	else
		failed = failed + 1;
		print("FAIL " .. t.name .. "\n     " .. tostring(err));
	end
end
print(string.format("%d tests, %d failed", #tests, failed));
os.exit(failed == 0 and 0 or 1);
