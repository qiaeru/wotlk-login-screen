-- Tests for the saved password, the auto-login flag, the three linked checkboxes, and the labels.
-- Runs outside the game with Lua 5.1 or LuaJIT, from the repo root:
--   lua5.1 tests/remember_boxes_test.lua

local SOURCE = "Interface/GlueXML/AccountLogin.lua";

local function checkbox(checked)
	return {
		checked = checked,
		GetChecked = function(self) return self.checked and 1 or nil; end,
		SetChecked = function(self, value) self.checked = (value == 1 or value == true); end,
	};
end

-- Loads the top of AccountLogin.lua, where the new code lives, against stand-ins for the client.
local function load(locale, saved)
	local env = { string = string, select = select };
	env.GetCVar = function() return locale; end
	env.GetSavedAccountList = function() return env.saved; end
	env.SetSavedAccountList = function(value) env.saved = value; end
	env.saved = saved or "";
	env.AccountLoginSaveAccountName = checkbox(false);
	env.AccountLoginSavePassword = checkbox(false);
	env.AccountLoginAutoLogin = checkbox(false);
	env.AccountLoginAutoLoginStatus = { shown = true, Hide = function(self) self.shown = false; end };

	local file = assert(io.open(SOURCE, "r"));
	local source = file:read("*a");
	file:close();
	local head = assert(source:match("^(.-)\nfunction AccountLogin_OnLoad"), "AccountLogin_OnLoad not found");
	local chunk = assert(loadstring(head, "=" .. SOURCE));
	setfenv(chunk, env);
	chunk();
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

local tests = {};
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn }; end

local function equal(actual, expected, what)
	if ( actual ~= expected ) then
		error(string.format("%s: expected %q, got %q", what, tostring(expected), tostring(actual)), 2);
	end
end

test("reads a password saved before the auto-login flag existed", function()
	local env = load("enUS", "hunter2");
	local password, autoLogin = env.AccountLogin_GetSavedPassword();
	equal(password, "hunter2", "password");
	equal(autoLogin, false, "auto-login");
end)

test("stores and reads the auto-login flag", function()
	local env = load("enUS");
	env.AccountLogin_SavePassword("hunter2", 1);
	equal(env.saved, "autologin:hunter2", "saved value");
	local password, autoLogin = env.AccountLogin_GetSavedPassword();
	equal(password, "hunter2", "password");
	equal(autoLogin, true, "auto-login");
end)

test("never stores the flag without a password", function()
	local env = load("enUS");
	env.AccountLogin_SavePassword("", 1);
	equal(env.saved, "", "saved value");
end)

test("checking auto-login checks the two boxes above and flags the saved password", function()
	local env = load("enUS", "hunter2");
	click(env, "AccountLoginAutoLogin");
	equal(boxes(env), "NPA", "boxes");
	equal(env.saved, "autologin:hunter2", "saved value");
end)

test("unchecking auto-login keeps the password and stops a pending login", function()
	local env = load("enUS", "autologin:hunter2");
	env.AccountLoginSaveAccountName.checked = true;
	env.AccountLoginSavePassword.checked = true;
	env.AccountLoginAutoLogin.checked = true;
	click(env, "AccountLoginAutoLogin");
	equal(boxes(env), "NP-", "boxes");
	equal(env.saved, "hunter2", "saved value");
	equal(env.AccountLoginAutoLoginStatus.shown, false, "pending login");
end)

test("checking remember password checks the account name", function()
	local env = load("enUS");
	click(env, "AccountLoginSavePassword");
	equal(boxes(env), "NP-", "boxes");
end)

test("unchecking remember password erases it and turns off auto-login", function()
	local env = load("enUS", "autologin:hunter2");
	env.AccountLoginSaveAccountName.checked = true;
	env.AccountLoginSavePassword.checked = true;
	env.AccountLoginAutoLogin.checked = true;
	click(env, "AccountLoginSavePassword");
	equal(boxes(env), "N--", "boxes");
	equal(env.saved, "", "saved value");
end)

test("unchecking the account name unchecks everything and erases the password", function()
	local env = load("enUS", "autologin:hunter2");
	env.AccountLoginSaveAccountName.checked = true;
	env.AccountLoginSavePassword.checked = true;
	env.AccountLoginAutoLogin.checked = true;
	click(env, "AccountLoginSaveAccountName");
	equal(boxes(env), "---", "boxes");
	equal(env.saved, "", "saved value");
end)

test("labels follow the client language", function()
	local env = load("frFR");
	equal(env.SAVE_PASSWORD, "Se souvenir du mot de passe", "SAVE_PASSWORD");
	equal(env.AUTO_LOGIN_LABEL, "Connexion automatique", "AUTO_LOGIN_LABEL");
end)

test("labels fall back to English", function()
	local env = load("enGB");
	equal(env.SAVE_PASSWORD, "Remember Password", "SAVE_PASSWORD");
	equal(env.AUTO_LOGIN_LABEL, "Log In Automatically", "AUTO_LOGIN_LABEL");
end)

test("a string already defined by the client wins", function()
	local env = { string = string, GetCVar = function() return "frFR"; end, SAVE_PASSWORD = "From the client" };
	local file = assert(io.open(SOURCE, "r"));
	local head = file:read("*a"):match("^(.-)\nfunction AccountLogin_OnLoad");
	file:close();
	local chunk = assert(loadstring(head));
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
