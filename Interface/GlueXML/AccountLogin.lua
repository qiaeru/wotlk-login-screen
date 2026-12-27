FADE_IN_TIME = 2;
DEFAULT_TOOLTIP_COLOR = {0.8, 0.8, 0.8, 0.09, 0.09, 0.09};
MAX_PIN_LENGTH = 10;

-- Seconds before the automatic login. The Cancel button, Escape, or Shift stops it.
AUTO_LOGIN_DELAY = 3;

local LOCALE = (GetLocale and GetLocale()) or GetCVar("locale");

-- The 3.3.5a client has no string for this checkbox: without it the label shows the raw key.
-- Each translation follows the client's own wording for "Remember Account Name".
local SAVE_PASSWORD_STRINGS = {
	deDE = "Passwort speichern",
	esES = "Recordar contraseña",
	esMX = "Recordar contraseña",
	frFR = "Se souvenir du mot de passe",
	koKR = "비밀번호 저장",
	ruRU = "Запомнить пароль",
	zhCN = "记住密码",
	zhTW = "記住密碼",
};
if ( not SAVE_PASSWORD ) then
	SAVE_PASSWORD = SAVE_PASSWORD_STRINGS[LOCALE] or "Remember Password";
end

-- Label of the auto-login checkbox, worded after each client's Login button.
local AUTO_LOGIN_STRINGS = {
	deDE = "Automatisch einloggen",
	esES = "Conectarse automáticamente",
	esMX = "Conectarse automáticamente",
	frFR = "Connexion automatique",
	koKR = "자동 접속",
	ruRU = "Автоматический вход",
	zhCN = "自动登录",
	zhTW = "自動登入",
};
AUTO_LOGIN_LABEL = AUTO_LOGIN_STRINGS[LOCALE] or "Log In Automatically";

-- %s is the account name and %d the seconds left, in that order: the client's format takes no %1$s.
local AUTO_LOGIN_STATUS_STRINGS = {
	deDE = "Login als %s in %d...",
	esES = "Conectando como %s en %d...",
	esMX = "Conectando como %s en %d...",
	frFR = "Connexion à %s dans %d...",
	koKR = "%s 계정으로 %d초 후 자동 접속...",
	ruRU = "Вход как %s через %d...",
	zhCN = "%s 将在 %d 秒后自动登录...",
	zhTW = "%s 將在 %d 秒後自動登入...",
};
AUTO_LOGIN_STATUS = AUTO_LOGIN_STATUS_STRINGS[LOCALE] or "Logging in as %s in %d...";

-- Private servers take a plain account name, not a Battle.net one.
-- Locales missing from this list keep the client's own label.
local ACCOUNT_NAME_STRINGS = {
	deDE = "Account-Name",
	enGB = "Account Name",
	enUS = "Account Name",
	esES = "Nombre de cuenta",
	esMX = "Nombre de cuenta",
	frFR = "Nom de compte",
	koKR = "계정 이름",
	ruRU = "Учетная запись",
	zhCN = "账号名",
	zhTW = "帳號",
};

local BACKGROUND_RANDOM_STRINGS = {
	deDE = "Zufällig",
	esES = "Aleatorio",
	esMX = "Aleatorio",
	frFR = "Aléatoire",
	koKR = "무작위",
	ruRU = "Случайно",
	zhCN = "随机",
	zhTW = "隨機",
};

local LOGIN_BACKGROUND_STRINGS = {
	deDE = "Hintergrund",
	esES = "Fondo",
	esMX = "Fondo",
	frFR = "Décor",
	koKR = "배경",
	ruRU = "Фон",
	zhCN = "背景",
	zhTW = "背景",
};
LOGIN_BACKGROUND = LOGIN_BACKGROUND_STRINGS[LOCALE] or "Background";

-- The three login screens of the 3.3.5a client, each with its logo, music, and button color. They share
-- the scene settings of AccountLogin.xml: the 1.12, 2.4.3, and 3.3.5a clients all use that fog, and
-- 3.3.5a shows the Classic scene with its glow too, for streaming trial accounts. The menu names each one
-- with the client's own string, the one the Cinematics menu uses, or with the label if that's missing.
-- The 1.12 and 2.4.3 login screens had red buttons; Wrath of the Lich King made them blue.
local BACKGROUNDS = {
	wotlk = {
		name = "WRATH_OF_THE_LICH_KING",
		label = "Wrath of the Lich King",
		model = "Interface\\Glues\\Models\\UI_MainMenu_Northrend\\UI_MainMenu_Northrend.m2",
		logo = "Interface\\Glues\\Common\\Glues-WoW-WotLKLogo",
		music = "GS_LichKing",
	},
	tbc = {
		name = "BURNING_CRUSADE",
		label = "The Burning Crusade",
		model = "Interface\\Glues\\Models\\UI_MainMenu_BurningCrusade\\UI_MainMenu_BurningCrusade.m2",
		logo = "Interface\\Glues\\Common\\Glues-WoW-BCLogo",
		music = "GS_BurningCrusade",
		redButtons = true,
	},
	classic = {
		name = "WORLD_OF_WARCRAFT",
		label = "World of Warcraft",
		model = "Interface\\Glues\\Models\\UI_MainMenu\\UI_MainMenu.m2",
		-- The 1.12 logo, twice as sharp as Glues-WoW-Logo, comes in two halves side by side
		logo = "Interface\\Glues\\Common\\Glues-Logo-Left",
		logoRight = "Interface\\Glues\\Common\\Glues-Logo-Right",
		music = "GS_Retail",
		redButtons = true,
	},
};
-- In the menu's order, the same as the Cinematics menu. AccountLogin.xml has one button for each.
local BACKGROUND_CHOICES = { "classic", "tbc", "wotlk", "random" };

-- Everything this screen keeps goes into the accountList setting, the only one free on the login screen:
-- Blizzard used it for Battle.net game accounts, which private servers don't have. The value looks like
--   WLS1|D=random|L=tbc|A=a,MAIN,hunter2|A=,ALT,
-- D is the background choice and L the background shown last. Each A is a remembered account, the last
-- used first: flags ("a" for the one that logs in automatically), account name, then password (empty if
-- not saved). Names and passwords are %-escaped, so they never contain "|" or ",".
local STORE_PREFIX = "WLS1";
-- AccountLogin.xml has this many rows in the account list.
MAX_SAVED_ACCOUNTS = 8;

local store = { accounts = {} };

-- DefaultServerLogin writes zeros over the password string it gets, so that it doesn't stay in memory.
-- Lua 5.1 keeps a single copy of each string: that wipes every variable holding the same text, the
-- password field's GetText included. So an account keeps its password in a secret, the password
-- behind one extra character, which is never the string the client wipes.
local function toSecret(password)
	return (password ~= "") and ("=" .. password) or "";
end

function AccountLogin_GetPassword(account)
	return string.sub(account.secret, 2);
end

local function hasPassword(account)
	return account.secret ~= "";
end

local function escape(text)
	return (string.gsub(text, "[^%w_%.%-@]", function(c) return string.format("%%%02X", string.byte(c)); end));
end

local function unescape(text)
	return (string.gsub(text, "%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)); end));
end

function AccountLogin_LoadStore()
	local saved = GetSavedAccountList() or "";
	store = { accounts = {} };
	if ( string.sub(saved, 1, #STORE_PREFIX + 1) == STORE_PREFIX .. "|" ) then
		for field in string.gmatch(string.sub(saved, #STORE_PREFIX + 2), "[^|]+") do
			local key, value = string.match(field, "^(%u)=(.*)$");
			if ( key == "D" and (BACKGROUNDS[value] or value == "random") ) then
				store.background = value;
			elseif ( key == "L" and BACKGROUNDS[value] ) then
				store.lastBackground = value;
			elseif ( key == "A" and #store.accounts < MAX_SAVED_ACCOUNTS ) then
				local flags, name, password = string.match(value, "^(%l*),([^,]*),([^,]*)$");
				if ( name and name ~= "" ) then
					password = unescape(password);
					store.accounts[#store.accounts + 1] = {
						name = unescape(name),
						secret = toSecret(password),
						auto = (string.find(flags, "a", 1, true) ~= nil and password ~= ""),
					};
				end
			end
		end
	end
	return store;
end

function AccountLogin_SaveStore()
	local value = STORE_PREFIX;
	if ( store.background ) then
		value = value .. "|D=" .. store.background;
	end
	if ( store.lastBackground ) then
		value = value .. "|L=" .. store.lastBackground;
	end
	for _, account in ipairs(store.accounts) do
		value = value .. "|A=" .. (account.auto and "a" or "") .. "," .. escape(account.name) .. "," .. escape(AccountLogin_GetPassword(account));
	end
	if ( value == STORE_PREFIX ) then
		value = "";
	end
	SetSavedAccountList(value);
end

function AccountLogin_GetSavedAccounts()
	return store.accounts;
end

-- Account names don't depend on case.
local function findAccount(name)
	if ( not name or name == "" ) then
		return nil;
	end
	local upper = string.upper(name);
	for index, account in ipairs(store.accounts) do
		if ( string.upper(account.name) == upper ) then
			return account, index;
		end
	end
	return nil;
end

local function removeAccountAt(index)
	local accounts = store.accounts;
	for i = index, #accounts - 1 do
		accounts[i] = accounts[i + 1];
	end
	accounts[#accounts] = nil;
end

function AccountLogin_RememberAccount(name)
	local account, index = findAccount(name);
	if ( index ) then
		removeAccountAt(index);
	end
	account = account or { secret = "", auto = false };
	account.name = name;
	local accounts = store.accounts;
	for i = math.min(#accounts, MAX_SAVED_ACCOUNTS - 1), 1, -1 do
		accounts[i + 1] = accounts[i];
	end
	accounts[1] = account;
	return account;
end

function AccountLogin_ForgetAccount(name)
	local _, index = findAccount(name);
	if ( index ) then
		removeAccountAt(index);
	end
end

-- Only one account logs in automatically, and only with its password saved.
function AccountLogin_SetAutoLogin(account, on)
	if ( on and hasPassword(account) ) then
		for _, other in ipairs(store.accounts) do
			other.auto = false;
		end
		account.auto = true;
	else
		account.auto = false;
	end
end

function AccountLogin_GetAutoLoginAccount()
	for _, account in ipairs(store.accounts) do
		if ( account.auto ) then
			return account;
		end
	end
	return nil;
end

-- The client keeps one account name of its own, the last one used.
local function clearSavedAccountName(name)
	if ( string.upper(GetSavedAccountName() or "") == string.upper(name) ) then
		SetSavedAccountName("");
	end
end

-- The saved account whose name is in the name field, if any. The checkboxes show its settings.
local shownAccount;

local function showAccountSettings(account)
	AccountLoginSaveAccountName:SetChecked(1);
	AccountLoginSavePassword:SetChecked(hasPassword(account) and 1 or false);
	AccountLoginAutoLogin:SetChecked(account.auto and 1 or false);
	AccountLoginPasswordEdit:SetText(AccountLogin_GetPassword(account));
end

function AccountLogin_OnAccountNameChanged()
	local account = findAccount(AccountLoginAccountEdit:GetText());
	if ( account == shownAccount ) then
		return;
	end
	-- Leaving a saved account: its password doesn't go with the new name
	if ( shownAccount and hasPassword(shownAccount) and AccountLoginPasswordEdit:GetText() == AccountLogin_GetPassword(shownAccount) ) then
		AccountLoginPasswordEdit:SetText("");
	end
	shownAccount = account;
	AccountLoginAutoLoginStatus:Hide();
	if ( account ) then
		showAccountSettings(account);
	else
		AccountLoginSavePassword:SetChecked(false);
		AccountLoginAutoLogin:SetChecked(false);
	end
end

-- Each checkbox needs the one above it: auto-login needs the password, which needs the account name.
-- A click applies at once to the saved account in the name field. A new account is saved when it logs in.
function AccountLogin_UpdateRememberBoxes(clicked)
	if ( clicked:GetChecked() ) then
		if ( clicked == AccountLoginAutoLogin ) then
			AccountLoginSavePassword:SetChecked(1);
		end
		AccountLoginSaveAccountName:SetChecked(1);
	else
		if ( clicked == AccountLoginSaveAccountName ) then
			AccountLoginSavePassword:SetChecked(false);
		end
		if ( clicked ~= AccountLoginAutoLogin ) then
			AccountLoginAutoLogin:SetChecked(false);
		end
	end

	if ( not AccountLoginAutoLogin:GetChecked() ) then
		AccountLoginAutoLoginStatus:Hide();
	end

	local remember = AccountLoginSaveAccountName:GetChecked();
	if ( not remember ) then
		-- Even without a saved account: the name may come from the stock login screen
		clearSavedAccountName(AccountLoginAccountEdit:GetText());
	end

	local account = shownAccount;
	if ( not account ) then
		return;
	end
	if ( not remember ) then
		AccountLogin_ForgetAccount(account.name);
		shownAccount = nil;
	else
		if ( not AccountLoginSavePassword:GetChecked() ) then
			account.secret = "";
		end
		AccountLogin_SetAutoLogin(account, AccountLoginAutoLogin:GetChecked());
	end
	AccountLogin_SaveStore();
	AccountLogin_UpdateAccountList();
end

-- The saved accounts and account name as they were before the login in progress.
local beforeLogin;

local function copyAccounts()
	local copy = {};
	for index, account in ipairs(store.accounts) do
		copy[index] = { name = account.name, secret = account.secret, auto = account.auto };
	end
	return copy;
end

-- Saves what the checkboxes ask for when the login starts, before DefaultServerLogin wipes the password.
-- The server hasn't answered yet: if it refuses the login, AccountLogin_OnLoginRefused undoes this.
function AccountLogin_RememberLogin(name, password)
	beforeLogin = nil;
	if ( name == "" ) then
		return;
	end
	beforeLogin = { accounts = copyAccounts(), accountName = GetSavedAccountName() or "" };
	if ( AccountLoginSaveAccountName:GetChecked() ) then
		SetSavedAccountName(name);
		local account = AccountLogin_RememberAccount(name);
		account.secret = AccountLoginSavePassword:GetChecked() and toSecret(password) or "";
		AccountLogin_SetAutoLogin(account, AccountLoginAutoLogin:GetChecked());
		shownAccount = account;
	else
		SetSavedAccountName("");
		AccountLogin_ForgetAccount(name);
		shownAccount = nil;
	end
	AccountLogin_SaveStore();
end

-- The client's messages for a refused account name or password.
-- TrinityCore and AzerothCore answer a wrong password with the unknown account message.
local LOGIN_REFUSED = { "LOGIN_UNKNOWN_ACCOUNT", "LOGIN_INCORRECT_PASSWORD", "LOGIN_UNKNOWN_ACCOUNT_PIN" };

function AccountLogin_IsLoginRefused(...)
	for i = 1, select("#", ...) do
		local text = select(i, ...);
		if ( type(text) == "string" ) then
			for _, key in ipairs(LOGIN_REFUSED) do
				if ( text == key or text == _G[key] ) then
					return true;
				end
			end
		end
	end
	return false;
end

-- The account name of the login in progress, until the screen closes.
local loginAccountName;

-- A refused login leaves the saved accounts as they were, so a typing mistake in the name or the
-- password costs nothing. If the refused password is the saved one, it's forgotten, so the next launch
-- doesn't try it again: servers that lock an account after a few failed logins would end up locking it.
function AccountLogin_OnLoginRefused(name)
	if ( not beforeLogin ) then
		return;
	end
	local refused = findAccount(name);
	local refusedSecret = refused and refused.secret or "";
	store.accounts = beforeLogin.accounts;
	SetSavedAccountName(beforeLogin.accountName);
	beforeLogin = nil;

	local account = findAccount(name);
	local hadPassword = account and hasPassword(account);
	if ( hadPassword and account.secret == refusedSecret ) then
		account.secret = "";
		account.auto = false;
	end
	AccountLogin_SaveStore();

	shownAccount = findAccount(AccountLoginAccountEdit:GetText());
	if ( hadPassword and account == shownAccount ) then
		showAccountSettings(account);
	elseif ( refusedSecret ~= "" ) then
		-- The checkboxes stay as they are, for the next try
		AccountLoginPasswordEdit:SetText("");
	end
	AccountLogin_UpdateAccountList();
end

-- A focused edit box keeps Up and Down to itself: its OnKeyDown never sees them, and the 3.3.5a client
-- has no OnArrowPressed. Up and Down do go through the field's history, as in the chat, so the saved
-- accounts become that history, oldest line first. The newest line is the account after the one in the
-- field: Up brings back the accounts used before it, one at a time, and Down goes the other way.
function AccountLogin_GetAccountHistory(name)
	local accounts = store.accounts;
	local count = #accounts;
	local _, index = findAccount(name);
	index = index or 0;
	local names = {};
	for step = 0, count - 1 do
		names[#names + 1] = accounts[(index - 1 - step) % count + 1].name;
	end
	return names;
end

function AccountLogin_RemoveSavedAccount(index)
	local account = store.accounts[index];
	if ( not account ) then
		return;
	end
	removeAccountAt(index);
	clearSavedAccountName(account.name);
	if ( account == shownAccount ) then
		shownAccount = nil;
		AccountLoginSaveAccountName:SetChecked(false);
		AccountLoginSavePassword:SetChecked(false);
		AccountLoginAutoLogin:SetChecked(false);
		AccountLoginAutoLoginStatus:Hide();
		if ( hasPassword(account) and AccountLoginPasswordEdit:GetText() == AccountLogin_GetPassword(account) ) then
			AccountLoginPasswordEdit:SetText("");
		end
	end
	AccountLogin_SaveStore();
	AccountLogin_UpdateAccountList();
end

local autoLoginTried = false;

-- The countdown shows in the client's dialog box, the one that says "Connecting": Login logs in at
-- once, Cancel stops. The dialog's own keys go to these buttons too: Enter logs in, Escape cancels.
local AUTO_LOGIN_DIALOG = "WLS_AUTO_LOGIN";

local function isAutoLoginDialogShown()
	return GlueDialog:IsShown() and GlueDialog.which == AUTO_LOGIN_DIALOG;
end

function AccountLogin_StartAutoLogin(name)
	GlueDialogTypes[AUTO_LOGIN_DIALOG] = GlueDialogTypes[AUTO_LOGIN_DIALOG] or {
		button1 = LOGIN,
		button2 = CANCEL,
		OnAccept = function()
			AccountLogin_Login();
		end,
		OnCancel = function()
			PlaySound("gsTitleOptionOK");
			AccountLoginAutoLoginStatus:Hide();
		end,
	};
	local status = AccountLoginAutoLoginStatus;
	status.name = name;
	status.secret = toSecret(AccountLoginPasswordEdit:GetText());
	status.remaining = AUTO_LOGIN_DELAY;
	status.seconds = math.ceil(AUTO_LOGIN_DELAY);
	GlueDialog_Show(AUTO_LOGIN_DIALOG, string.format(AUTO_LOGIN_STATUS, name, status.seconds));
	status:Show();
end

function AccountLogin_AutoLoginOnUpdate(self, elapsed)
	-- Typing in the password field cancels too: a half-typed password would be sent
	local typed = toSecret(AccountLoginPasswordEdit:GetText()) ~= self.secret;
	if ( typed or not isAutoLoginDialogShown() or (IsShiftKeyDown and IsShiftKeyDown()) ) then
		self:Hide();
		return;
	end
	self.remaining = self.remaining - elapsed;
	if ( self.remaining > 0 ) then
		local seconds = math.ceil(self.remaining);
		if ( seconds ~= self.seconds ) then
			self.seconds = seconds;
			GlueDialogText:SetFormattedText(AUTO_LOGIN_STATUS, self.name, seconds);
		end
		return;
	end
	self:Hide();
	if ( AccountLoginUI:IsShown() and not GlueDialog:IsShown() and not TOSFrame:IsShown() ) then
		AccountLogin_Login();
	end
end

function AccountLogin_AutoLoginOnHide(self)
	if ( isAutoLoginDialogShown() ) then
		GlueDialog:Hide();
	end
end

function AccountLogin_PickBackground(choice, last)
	if ( BACKGROUNDS[choice] ) then
		return choice;
	elseif ( choice ~= "random" ) then
		return "wotlk";
	end
	local keys = {};
	for _, key in ipairs(BACKGROUND_CHOICES) do
		if ( BACKGROUNDS[key] and key ~= last ) then
			keys[#keys + 1] = key;
		end
	end
	return keys[random(#keys)];
end

function AccountLogin_GetBackgroundChoice(index)
	return BACKGROUND_CHOICES[index];
end

function AccountLogin_GetBackgroundLabel(choice)
	if ( choice == "random" ) then
		return BACKGROUND_RANDOM_STRINGS[LOCALE] or "Random";
	end
	local background = BACKGROUNDS[choice] or BACKGROUNDS.wotlk;
	return _G[background.name] or background.label;
end

-- Saves a choice from the menu and returns the background to show, given the one shown now.
-- Random shows another one at once, and the next launch shows yet another.
function AccountLogin_SetBackgroundChoice(choice, current)
	local key = AccountLogin_PickBackground(choice, current);
	store.background = choice;
	store.lastBackground = (choice == "random") and key or nil;
	AccountLogin_SaveStore();
	return key;
end

-- Picks the background of this launch. For "random", keeps which one came up, so that the next launch differs.
function AccountLogin_ChooseBackground()
	local key = AccountLogin_PickBackground(store.background, store.lastBackground);
	if ( store.background == "random" ) then
		store.lastBackground = key;
		AccountLogin_SaveStore();
	end
	return key;
end

-- The background shown now. The end of this file picks it as the login screen loads.
local backgroundKey = "wotlk";

-- The glue buttons of the login screen and of its menus, recolored with the background. The Options
-- menu and its Video and Sound windows only open from the login screen, so they follow it too.
local COLORED_BUTTONS = {
	"AccountLoginLoginButton", "AccountLoginBackgroundButton", "OptionsButton", "AccountLoginCinematicsButton", "AccountLoginExitButton",
	"CinematicsButton1", "CinematicsButton2", "CinematicsButton3",
	"AccountLoginBackgroundMenuButton1", "AccountLoginBackgroundMenuButton2",
	"AccountLoginBackgroundMenuButton3", "AccountLoginBackgroundMenuButton4",
	"OptionsSelectFrameBackgroundContainerVideoOptionsButton", "OptionsSelectFrameBackgroundContainerAudioOptionsButton",
	"OptionsSelectResetSettingsButton", "OptionsSelectFrameBackgroundOkayButton",
	"VideoOptionsFrameApply", "VideoOptionsFrameCancel", "VideoOptionsFrameOkay", "VideoOptionsFrameDefault",
	"AudioOptionsFrameCancel", "AudioOptionsFrameOkay", "AudioOptionsFrameDefault",
};
local BUTTON_TEXTURES = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" };

-- GlueButtons.xml gives the blue templates the red ones' texture files with "-Blue" at the end, and the
-- same texture coordinates, so the red file is the same name without it. Any other file stays as is.
function AccountLogin_GetRedButtonTexture(file)
	return (string.gsub(file, "%-[Bb][Ll][Uu][Ee](%.?%a*)$", "%1"));
end

local function isRedBackground()
	return BACKGROUNDS[backgroundKey] and BACKGROUNDS[backgroundKey].redButtons;
end

-- GlueDialog_OnUpdate makes the dialog's buttons blue on the login screen at every frame: with a red
-- background, make them red right after. Wrapped once, when every GlueXML file is loaded.
local dialogHooked = false;

local function hookDialogColors()
	if ( not GlueDialog_OnUpdate or dialogHooked ) then
		return;
	end
	dialogHooked = true;
	local blizzardOnUpdate = GlueDialog_OnUpdate;
	GlueDialog_OnUpdate = function(self, elapsed)
		blizzardOnUpdate(self, elapsed);
		if ( CURRENT_GLUE_SCREEN == "login" and isRedBackground() ) then
			for index = 1, 3 do
				local button = _G["GlueDialogButton"..index];
				if ( button ) then
					button:SetNormalTexture("Interface\\Glues\\Common\\Glue-Panel-Button-Up");
					button:SetPushedTexture("Interface\\Glues\\Common\\Glue-Panel-Button-Down");
					button:SetHighlightTexture("Interface\\Glues\\Common\\Glue-Panel-Button-Highlight");
				end
			end
		end
	end;
end

-- Some buttons are only made after AccountLogin's OnLoad: AccountLogin_OnShow colors them again.
function AccountLogin_UpdateButtonColors()
	local red = isRedBackground();
	for _, name in ipairs(COLORED_BUTTONS) do
		local button = _G[name];
		if ( button ) then
			if ( not button.blueTextures ) then
				button.blueTextures = {};
				for _, getter in ipairs(BUTTON_TEXTURES) do
					local texture = button[getter](button);
					button.blueTextures[getter] = texture and texture:GetTexture();
				end
			end
			for _, getter in ipairs(BUTTON_TEXTURES) do
				local texture, file = button[getter](button), button.blueTextures[getter];
				if ( texture and file ) then
					texture:SetTexture(red and AccountLogin_GetRedButtonTexture(file) or file);
				end
			end
		end
	end
end

function AccountLogin_ApplyBackground(key, restartMusic)
	local background = BACKGROUNDS[key] or BACKGROUNDS.wotlk;
	backgroundKey = key;
	AccountLogin_UpdateButtonColors();
	-- Every glue screen plays CurrentGlueMusic, the character screens too
	CurrentGlueMusic = background.music;
	AccountLogin:SetModel(background.model);
	AccountLogin:SetCamera(0);
	AccountLogin:SetSequence(0);
	AccountLoginLogo:SetTexture(background.logo);
	if ( background.logoRight ) then
		AccountLoginLogo:SetWidth(128);
		AccountLoginLogoRight:SetTexture(background.logoRight);
		AccountLoginLogoRight:Show();
	else
		AccountLoginLogo:SetWidth(256);
		AccountLoginLogoRight:Hide();
	end
	if ( restartMusic ) then
		if ( StopGlueMusic ) then
			StopGlueMusic();
		end
		PlayGlueMusic(CurrentGlueMusic);
	end
end

function AccountLogin_OnLoad(self)
	TOSFrame.noticeType = "EULA";

	if ( ACCOUNT_NAME_STRINGS[LOCALE] ) then
		AccountLoginAccountEditLabel:SetText(ACCOUNT_NAME_STRINGS[LOCALE]);
	end

	self:RegisterEvent("SHOW_SERVER_ALERT");
	self:RegisterEvent("SHOW_SURVEY_NOTIFICATION");
	self:RegisterEvent("CLIENT_ACCOUNT_MISMATCH");
	self:RegisterEvent("CLIENT_TRIAL");
	self:RegisterEvent("SCANDLL_ERROR");
	self:RegisterEvent("SCANDLL_FINISHED");
	-- To catch a refused password
	self:RegisterEvent("OPEN_STATUS_DIALOG");
	self:RegisterEvent("UPDATE_STATUS_DIALOG");

	local versionType, buildType, version, internalVersion, date = GetBuildInfo();
	AccountLoginVersion:SetFormattedText(VERSION_TEMPLATE, versionType, version, internalVersion, buildType, date);

	-- Color edit box backdrops
	local backdropColor = DEFAULT_TOOLTIP_COLOR;
	AccountLoginAccountEdit:SetBackdropBorderColor(backdropColor[1], backdropColor[2], backdropColor[3]);
	AccountLoginAccountEdit:SetBackdropColor(backdropColor[4], backdropColor[5], backdropColor[6]);
	AccountLoginPasswordEdit:SetBackdropBorderColor(backdropColor[1], backdropColor[2], backdropColor[3]);
	AccountLoginPasswordEdit:SetBackdropColor(backdropColor[4], backdropColor[5], backdropColor[6]);
	AccountLoginTokenEdit:SetBackdropBorderColor(backdropColor[1], backdropColor[2], backdropColor[3]);
	AccountLoginTokenEdit:SetBackdropColor(backdropColor[4], backdropColor[5], backdropColor[6]);
	TokenEnterDialogBackgroundEdit:SetBackdropBorderColor(backdropColor[1], backdropColor[2], backdropColor[3]);
	TokenEnterDialogBackgroundEdit:SetBackdropColor(backdropColor[4], backdropColor[5], backdropColor[6]);
	AccountLoginAccountList:SetBackdropBorderColor(backdropColor[1], backdropColor[2], backdropColor[3]);
	AccountLoginAccountList:SetBackdropColor(backdropColor[4], backdropColor[5], backdropColor[6]);

	if (IsStreamingTrial()) then
		AccountLoginCinematicsButton:Disable();
	end
	AccountLogin_ApplyBackground(backgroundKey);
end

function AccountLogin_OnShow(self)
	self:SetSequence(0);
	AccountLogin_UpdateButtonColors();
	hookDialogColors();
	PlayGlueMusic(CurrentGlueMusic);
	PlayGlueAmbience(GlueAmbienceTracks["DARKPORTAL"], 4.0);

	-- Try to show the EULA or the TOS
	AccountLogin_ShowUserAgreements();

	-- At launch, the account that logs in automatically comes first. Later, it's the one used last.
	AccountLogin_LoadStore();
	local autoLoginAccount = not autoLoginTried and AccountLogin_GetAutoLoginAccount();
	local accountName = autoLoginAccount and autoLoginAccount.name or GetSavedAccountName() or "";
	shownAccount = nil;
	AccountLoginPasswordEdit:SetText("");
	AccountLoginSaveAccountName:SetChecked(accountName ~= "" and 1 or false);
	AccountLoginAccountEdit:SetText(accountName);
	AccountLogin_OnAccountNameChanged();
	AccountLogin_UpdateAccountList();
	AccountLogin_FocusLoginField();

	-- Only once per launch, so a failed login or a return to this screen doesn't loop
	if ( TOSAccepted() ) then
		autoLoginTried = true;
		if ( autoLoginAccount ) then
			AccountLogin_StartAutoLogin(autoLoginAccount.name);
		end
	end

	ACCOUNT_MSG_NUM_AVAILABLE = 0;
	ACCOUNT_MSG_PRIORITY = 0;
	ACCOUNT_MSG_HEADERS_LOADED = false;
	ACCOUNT_MSG_BODY_LOADED = false;
	ACCOUNT_MSG_CURRENT_INDEX = nil;
end

function AccountLogin_OnHide(self)
	-- Stop the sounds from the login screen (like the dragon roaring etc)
	StopAllSFX( 1.0 );
	AccountLoginAutoLoginStatus:Hide();
	AccountLoginAccountList:Hide();
	AccountLoginBackgroundMenu:Hide();
	loginAccountName = nil;
	beforeLogin = nil;
end

function AccountLogin_FocusPassword()
	AccountLoginPasswordEdit:SetFocus();
end

function AccountLogin_FocusAccountName()
	AccountLoginAccountEdit:SetFocus();
end

-- Once the account name is filled in, the cursor goes to the password, so Enter is enough to log in.
-- Checks the field, not GetSavedAccountName: the field may show the account that logs in automatically.
function AccountLogin_FocusLoginField()
	if ( AccountLoginAccountEdit:GetText() == "" ) then
		AccountLogin_FocusAccountName();
	else
		AccountLogin_FocusPassword();
	end
end

function AccountLogin_UpdateAccountList()
	local accounts = AccountLogin_GetSavedAccounts();
	for index = 1, MAX_SAVED_ACCOUNTS do
		local button = _G["AccountLoginAccountListButton"..index];
		if ( accounts[index] ) then
			button:SetText(accounts[index].name);
			if ( accounts[index] == shownAccount ) then
				_G[button:GetName().."Check"]:Show();
			else
				_G[button:GetName().."Check"]:Hide();
			end
			button:Show();
		else
			button:Hide();
		end
	end
	AccountLoginAccountList:SetHeight(#accounts * ACCOUNTNAME_BUTTON_HEIGHT + 20);
	if ( #accounts == 0 ) then
		AccountLoginAccountList:Hide();
		AccountLoginAccountListToggle:Hide();
	else
		AccountLoginAccountListToggle:Show();
	end
	AccountLogin_UpdateAccountHistory();
end

-- Rebuilt when the account list changes and when the name field gets the focus, not while Up and Down
-- go through it: that would start the history over at each step.
function AccountLogin_UpdateAccountHistory()
	local edit = AccountLoginAccountEdit;
	edit:ClearHistory();
	for _, name in ipairs(AccountLogin_GetAccountHistory(edit:GetText())) do
		edit:AddHistoryLine(name);
	end
end

local function flipListArrow(up)
	local toggle = AccountLoginAccountListToggle;
	for _, texture in ipairs({ toggle:GetNormalTexture(), toggle:GetPushedTexture(), toggle:GetDisabledTexture() }) do
		if ( up ) then
			texture:SetTexCoord(0, 1, 1, 0);
		else
			texture:SetTexCoord(0, 1, 0, 1);
		end
	end
end

-- The list is drawn over the password field, which shows through its background: make the field
-- invisible meanwhile.
function AccountLogin_AccountListOnShow()
	AccountLoginPasswordEdit:SetAlpha(0);
	flipListArrow(true);
end

function AccountLogin_AccountListOnHide()
	AccountLoginPasswordEdit:SetAlpha(1);
	flipListArrow(false);
end

function AccountLogin_ToggleAccountList()
	if ( AccountLoginAccountList:IsShown() ) then
		PlaySound("igMainMenuOptionCheckBoxOff");
		AccountLoginAccountList:Hide();
	else
		PlaySound("igMainMenuOptionCheckBoxOn");
		AccountLogin_UpdateAccountList();
		AccountLoginAccountList:Show();
	end
end

function AccountLogin_SelectSavedAccount(index)
	local account = AccountLogin_GetSavedAccounts()[index];
	AccountLoginAccountList:Hide();
	if ( not account ) then
		return;
	end
	PlaySound("gsTitleOptionOK");
	-- Called directly too, in case the field already holds this name and OnTextChanged doesn't fire
	AccountLoginAccountEdit:SetText(account.name);
	AccountLogin_OnAccountNameChanged();
	AccountLogin_FocusPassword();
end

function AccountLogin_OnKeyDown(key)
	if ( key == "ESCAPE" ) then
		if ( AccountLoginAccountList:IsShown() ) then
			AccountLoginAccountList:Hide();
		elseif ( AccountLoginBackgroundMenu:IsShown() ) then
			AccountLoginBackgroundMenu:Hide();
		elseif ( CinematicsFrame:IsShown() ) then
			CinematicsFrame:Hide();
		elseif ( AccountLoginAutoLoginStatus:IsShown() ) then
			AccountLoginAutoLoginStatus:Hide();
		elseif ( ConnectionHelpFrame:IsShown() ) then
			ConnectionHelpFrame:Hide();
			AccountLoginUI:Show();
		elseif ( not SurveyNotificationFrame:IsShown() ) then
			AccountLogin_Exit();
		end
	elseif ( key == "ENTER" ) then
		if ( not TOSAccepted() ) then
			return;
		elseif ( TOSFrame:IsShown() or ConnectionHelpFrame:IsShown() ) then
			return;
		elseif ( SurveyNotificationFrame:IsShown() ) then
			AccountLogin_SurveyNotificationDone(1);
		end
		AccountLogin_Login();
	elseif ( key == "PRINTSCREEN" ) then
		Screenshot();
	end
end

function AccountLogin_OnEvent(event, arg1, arg2, arg3)
	if ( event == "SHOW_SERVER_ALERT" ) then
		ServerAlertText:SetText(arg1);
		ServerAlertFrame:Show();
	elseif ( event == "SHOW_SURVEY_NOTIFICATION" ) then
		AccountLogin_ShowSurveyNotification();
	elseif ( event == "CLIENT_ACCOUNT_MISMATCH" ) then
		local accountExpansionLevel = arg1;
		if ( accountExpansionLevel == 1 ) then
			GlueDialog_Show("CLIENT_ACCOUNT_MISMATCH", CLIENT_ACCOUNT_MISMATCH_BC);
		else
			GlueDialog_Show("CLIENT_ACCOUNT_MISMATCH", CLIENT_ACCOUNT_MISMATCH_LK);
		end
	elseif ( event == "CLIENT_TRIAL" ) then
		GlueDialog_Show("CLIENT_TRIAL");
	elseif ( event == "SCANDLL_ERROR" ) then
		GlueDialog:Hide();
		ScanDLLContinueAnyway();
		AccountLoginUI:Show();
	elseif ( event == "SCANDLL_FINISHED" ) then
		if ( arg1 == "OK" ) then
			GlueDialog:Hide();
			AccountLoginUI:Show();
		else
			AccountLogin.hackURL = _G["SCANDLL_URL_"..arg1];
			AccountLogin.hackName = arg2;
			AccountLogin.hackType = arg1;
			local formatString = _G["SCANDLL_MESSAGE_"..arg1];
			if ( arg3 == 1 ) then
				formatString = _G["SCANDLL_MESSAGE_HACKNOCONTINUE"];
			end
			local msg = format(formatString, AccountLogin.hackName, AccountLogin.hackURL);
			if ( arg3 == 1 ) then
				GlueDialog_Show("SCANDLL_HACKFOUND_NOCONTINUE", msg);
			else
				GlueDialog_Show("SCANDLL_HACKFOUND", msg);
			end
			PlaySoundFile("Sound\\Creature\\MobileAlertBot\\MobileAlertBotIntruderAlert01.wav");
		end
	elseif ( event == "OPEN_STATUS_DIALOG" or event == "UPDATE_STATUS_DIALOG" ) then
		-- The login messages come through the status dialog
		if ( loginAccountName and AccountLogin_IsLoginRefused(arg1, arg2) ) then
			AccountLogin_OnLoginRefused(loginAccountName);
			loginAccountName = nil;
		end
	end
end

function AccountLogin_Login()
	AccountLoginAutoLoginStatus:Hide();
	AccountLoginAccountList:Hide();
	PlaySound("gsLogin");
	local name, password = AccountLoginAccountEdit:GetText(), AccountLoginPasswordEdit:GetText();
	loginAccountName = name;
	autoLoginTried = true;
	AccountLogin_RememberLogin(name, password);
	AccountLogin_UpdateAccountList();
	-- Last: it wipes the password string, see toSecret
	DefaultServerLogin(name, password);
end

function AccountLogin_Cinematics()
	if ( not GlueDialog:IsShown() ) then
		PlaySound("gsLoginNewAccount");
		if ( CinematicsFrame.numMovies > 1 ) then
			CinematicsFrame:Show();
		else
			MovieFrame.version = 1;
			SetGlueScreen("movie");
		end
	end
end

function AccountLogin_ShowBackgroundMenu()
	if ( GlueDialog:IsShown() ) then
		return;
	end
	PlaySound("gsTitleOptions");
	AccountLoginAutoLoginStatus:Hide();
	AccountLoginAccountList:Hide();
	AccountLoginBackgroundMenu:Show();
end

function AccountLogin_BackgroundMenuOnLoad(self)
	for index, choice in ipairs(BACKGROUND_CHOICES) do
		_G["AccountLoginBackgroundMenuButton"..index]:SetText(AccountLogin_GetBackgroundLabel(choice));
	end
	AccountLoginBackgroundMenuBackground:SetHeight(#BACKGROUND_CHOICES * 40 + 70);
end

function AccountLogin_BackgroundMenuOnShow(self)
	self:Raise();
	local current = store.background or "wotlk";
	for index, choice in ipairs(BACKGROUND_CHOICES) do
		local button = _G["AccountLoginBackgroundMenuButton"..index];
		if ( choice == current ) then
			button:LockHighlight();
		else
			button:UnlockHighlight();
		end
	end
end

function AccountLogin_BackgroundMenuOnKeyDown(key)
	if ( key == "PRINTSCREEN" ) then
		Screenshot();
	else
		PlaySound("igMainMenuOptionCheckBoxOff");
		AccountLoginBackgroundMenu:Hide();
	end
end

function AccountLogin_SelectBackground(index)
	AccountLoginBackgroundMenu:Hide();
	PlaySound("gsTitleOptionOK");
	local choice = AccountLogin_GetBackgroundChoice(index);
	if ( not choice or choice == (store.background or "wotlk") ) then
		return;
	end
	local key = AccountLogin_SetBackgroundChoice(choice, backgroundKey);
	if ( key ~= backgroundKey ) then
		AccountLogin_ApplyBackground(key, true);
	end
end

function AccountLogin_Exit()
--	PlaySound("gsTitleQuit");
	QuitGame();
end

function AccountLogin_ShowSurveyNotification()
	GlueDialog:Hide();
	AccountLoginUI:Hide();
	SurveyNotificationAccept:Enable();
	SurveyNotificationDecline:Enable();
	SurveyNotificationFrame:Show();
end

function AccountLogin_SurveyNotificationDone(accepted)
	SurveyNotificationFrame:Hide();
	SurveyNotificationAccept:Disable();
	SurveyNotificationDecline:Disable();
	SurveyNotificationDone(accepted);
	AccountLoginUI:Show();
end

function AccountLogin_ShowUserAgreements()
	TOSScrollFrame:Hide();
	EULAScrollFrame:Hide();
	TerminationScrollFrame:Hide();
	ScanningScrollFrame:Hide();
	ContestScrollFrame:Hide();
	TOSText:Hide();
	EULAText:Hide();
	TerminationText:Hide();
	ScanningText:Hide();
	if ( not EULAAccepted() ) then
		if ( ShowEULANotice() ) then
			TOSNotice:SetText(EULA_NOTICE);
			TOSNotice:Show();
		end
		AccountLoginUI:Hide();
		TOSFrame.noticeType = "EULA";
		TOSFrameTitle:SetText(EULA_FRAME_TITLE);
		TOSFrameHeader:SetWidth(TOSFrameTitle:GetWidth());
		EULAScrollFrame:Show();
		EULAText:Show();
		TOSFrame:Show();
	elseif ( not TOSAccepted() ) then
		if ( ShowTOSNotice() ) then
			TOSNotice:SetText(TOS_NOTICE);
			TOSNotice:Show();
		end
		AccountLoginUI:Hide();
		TOSFrame.noticeType = "TOS";
		TOSFrameTitle:SetText(TOS_FRAME_TITLE);
		TOSFrameHeader:SetWidth(TOSFrameTitle:GetWidth());
		TOSScrollFrame:Show();
		TOSText:Show();
		TOSFrame:Show();
	elseif ( not TerminationWithoutNoticeAccepted() and SHOW_TERMINATION_WITHOUT_NOTICE_AGREEMENT ) then
		if ( ShowTerminationWithoutNoticeNotice() ) then
			TOSNotice:SetText(TERMINATION_WITHOUT_NOTICE_NOTICE);
			TOSNotice:Show();
		end
		AccountLoginUI:Hide();
		TOSFrame.noticeType = "TERMINATION";
		TOSFrameTitle:SetText(TERMINATION_WITHOUT_NOTICE_FRAME_TITLE);
		TOSFrameHeader:SetWidth(TOSFrameTitle:GetWidth());
		TerminationScrollFrame:Show();
		TerminationText:Show();
		TOSFrame:Show();
	elseif ( not ScanningAccepted() and SHOW_SCANNING_AGREEMENT ) then
		if ( ShowScanningNotice() ) then
			TOSNotice:SetText(SCANNING_NOTICE);
			TOSNotice:Show();
		end
		AccountLoginUI:Hide();
		TOSFrame.noticeType = "SCAN";
		TOSFrameTitle:SetText(SCAN_FRAME_TITLE);
		TOSFrameHeader:SetWidth(TOSFrameTitle:GetWidth());
		ScanningScrollFrame:Show();
		ScanningText:Show();
		TOSFrame:Show();
	elseif ( not ContestAccepted() and SHOW_CONTEST_AGREEMENT ) then
		if ( ShowContestNotice() ) then
			TOSNotice:SetText(CONTEST_NOTICE);
			TOSNotice:Show();
		end
		AccountLoginUI:Hide();
		TOSFrame.noticeType = "CONTEST";
		TOSFrameTitle:SetText(CONTEST_FRAME_TITLE);
		TOSFrameHeader:SetWidth(TOSFrameTitle:GetWidth());
		ContestScrollFrame:Show();
		ContestText:Show();
		TOSFrame:Show();
	elseif ( not IsScanDLLFinished() ) then
		AccountLoginUI:Hide();
		TOSFrame:Hide();
		local dllURL = "";
		if ( IsWindowsClient() ) then dllURL = SCANDLL_URL_WIN32_SCAN_DLL; end
		ScanDLLStart(SCANDLL_URL_LAUNCHER_TXT, dllURL);
	else
		AccountLoginUI:Show();
		TOSFrame:Hide();
	end
end

function AccountLogin_UpdateAcceptButton(scrollFrame, isAcceptedFunc, noticeType)
	local scrollbar = _G[scrollFrame:GetName().."ScrollBar"];
	local _, max = scrollbar:GetMinMaxValues();

	-- HACK: scrollbars do not handle max properly
	-- DO NOT CHANGE - without speaking to Mikros/Barris/Thompson
	if (scrollbar:GetValue() >= max - 20) then
		TOSAccept:Enable();
	else
		if ( not isAcceptedFunc() and TOSFrame.noticeType == noticeType ) then
			TOSAccept:Disable();
		end
	end
end

function ChangedOptionsDialog_OnShow(self)
	if ( not ShowChangedOptionWarnings() ) then
		self:Hide();
		return;
	end

	local options = ChangedOptionsDialog_BuildWarningsString(GetChangedOptionWarnings());
	if ( options == "" ) then
		self:Hide();
		return;
	end

	-- set text
	ChangedOptionsDialogText:SetText(options);

	-- resize the background to fit the text
	local textHeight = ChangedOptionsDialogText:GetHeight();
	local titleHeight = ChangedOptionsDialogTitle:GetHeight();
	local buttonHeight = ChangedOptionsDialogOkayButton:GetHeight();
	ChangedOptionsDialogBackground:SetHeight(26 + titleHeight + 16 + textHeight + 8 + buttonHeight + 16);
	self:Raise();
end

function ChangedOptionsDialog_OnKeyDown(self,key)
	if ( key == "PRINTSCREEN" ) then
		Screenshot();
		return;
	end

	if ( key == "ESCAPE" or key == "ENTER" ) then
		ChangedOptionsDialogOkayButton:Click();
	end
end

function ChangedOptionsDialog_BuildWarningsString(...)
	local options = "";
	for i=1, select("#", ...) do
		if ( i == 1 ) then
			options = select(1, ...);
		else
			options = options.."\n\n"..select(i, ...);
		end
	end
	return options;
end

-- Virtual keypad functions
function VirtualKeypadFrame_OnEvent(event, ...)
	if ( event == "PLAYER_ENTER_PIN" ) then
		for i=1, 10 do
			_G["VirtualKeypadButton"..i]:SetText(select(i,...));
		end
	end
	-- Randomize location to prevent hacking (yeah right)
	local xPadding = 5;
	local yPadding = 10;
	local xPos = random(xPadding, GlueParent:GetWidth()-VirtualKeypadFrame:GetWidth()-xPadding);
	local yPos = random(yPadding, GlueParent:GetHeight()-VirtualKeypadFrame:GetHeight()-yPadding);
	VirtualKeypadFrame:SetPoint("TOPLEFT", GlueParent, "TOPLEFT", xPos, -yPos);

	VirtualKeypadFrame:Show();
	VirtualKeypad_UpdateButtons();
end

function VirtualKeypadButton_OnClick(self)
	local text = VirtualKeypadText:GetText();
	if ( not text ) then
		text = "";
	end
	VirtualKeypadText:SetText(text.."*");
	VirtualKeypadFrame.PIN = VirtualKeypadFrame.PIN..self:GetID();
	VirtualKeypad_UpdateButtons();
end

function VirtualKeypadOkayButton_OnClick()
	local PIN = VirtualKeypadFrame.PIN;
	local numNumbers = strlen(PIN);
	local pinNumber = {};
	for i=1, MAX_PIN_LENGTH do
		if ( i <= numNumbers ) then
			pinNumber[i] = strsub(PIN,i,i);
		else
			pinNumber[i] = nil;
		end
	end
	PINEntered(pinNumber[1] , pinNumber[2], pinNumber[3], pinNumber[4], pinNumber[5], pinNumber[6], pinNumber[7], pinNumber[8], pinNumber[9], pinNumber[10]);
	VirtualKeypadFrame:Hide();
end

function VirtualKeypad_UpdateButtons()
	local numNumbers = strlen(VirtualKeypadFrame.PIN);
	if ( numNumbers >= 4 and numNumbers <= MAX_PIN_LENGTH ) then
		VirtualKeypadOkayButton:Enable();
	else
		VirtualKeypadOkayButton:Disable();
	end
	if ( numNumbers == 0 ) then
		VirtualKeypadBackButton:Disable();
	else
		VirtualKeypadBackButton:Enable();
	end
	if ( numNumbers >= MAX_PIN_LENGTH ) then
		for i=1, MAX_PIN_LENGTH do
			_G["VirtualKeypadButton"..i]:Disable();
		end
	else
		for i=1, MAX_PIN_LENGTH do
			_G["VirtualKeypadButton"..i]:Enable();
		end
	end
end

-- TOKEN SYSTEM
function TokenEntryOkayButton_OnLoad(self)
	self:RegisterEvent("PLAYER_ENTER_TOKEN");
end

function TokenEntryOkayButton_OnEvent(self, event)
	if (event == "PLAYER_ENTER_TOKEN") then
		self:Show();
	end
end

function TokenEntryOkayButton_OnShow()
	TokenEnterDialogBackgroundEdit:SetText("");
	TokenEnterDialogBackgroundEdit:SetFocus();
end

function TokenEntryOkayButton_OnKeyDown(self, key)
	if ( key == "ENTER" ) then
		TokenEntry_Okay(self);
	elseif ( key == "ESCAPE" ) then
		TokenEntry_Cancel(self);
	end
end

function TokenEntry_Okay(self)
	TokenEntered(TokenEnterDialogBackgroundEdit:GetText());
	TokenEnterDialog:Hide();
end

function TokenEntry_Cancel(self)
	TokenEnterDialog:Hide();
	CancelLogin();
end

-- WOW Account selection
function WoWAccountSelect_OnLoad(self)
	self:RegisterEvent("GAME_ACCOUNTS_UPDATED");
	self:RegisterEvent("OPEN_STATUS_DIALOG");
	WoWAccountSelectDialogBackgroundContainerScrollFrame.offset = 0
	CURRENT_SELECTED_WOW_ACCOUNT = 1;
end

function WoWAccountSelect_OnShow (self)
	AccountLoginAccountEdit:SetFocus();
	AccountLoginAccountEdit:ClearFocus();
	CURRENT_SELECTED_WOW_ACCOUNT = 1;
	WoWAccountSelect_Update();
end

function WoWAccountSelectButton_OnClick(self)
	CURRENT_SELECTED_WOW_ACCOUNT = self:GetID();
	WoWAccountSelect_Update();
end

function WoWAccountSelectButton_OnDoubleClick(self)
	WoWAccountSelect_SelectAccount(self:GetID());
end

function WoWAccountSelect_OnEvent(self, event)
	-- No auto-selection: accountList holds this screen's saved accounts, not the game account list
	if ( event == "GAME_ACCOUNTS_UPDATED" ) then
		self:Show();
	else
		self:Hide();
	end
end

function WoWAccountSelect_SelectAccount(index)
	WoWAccountSelectDialog:Hide();
	SetGameAccount(index);
end

ACCOUNTNAME_BUTTON_HEIGHT = 20;

function WoWAccountSelect_OnVerticalScroll (self, offset)
	local scrollbar = _G[self:GetName().."ScrollBar"];
	scrollbar:SetValue(offset);
	WoWAccountSelectDialogBackgroundContainerScrollFrame.offset = floor((offset / ACCOUNTNAME_BUTTON_HEIGHT) + 0.5);
	WoWAccountSelect_Update();
end

MAX_ACCOUNTS_DISPLAYED = 8;
function WoWAccountSelect_Update()
    local count = GetNumGameAccounts();

	local offset = WoWAccountSelectDialogBackgroundContainerScrollFrame.offset;
	for index=1, MAX_ACCOUNTS_DISPLAYED do
		local button = _G["WoWAccountSelectDialogBackgroundContainerButton" .. index];
		local name, regionID = GetGameAccountInfo(index + offset);
		button:SetButtonState("NORMAL");
		button.BG_Highlight:Hide();
		if ( name ) then
			button:SetID(index + offset);
			button:SetText(name);
			button.regionID = regionID;
			button:Show();
			if ( index == CURRENT_SELECTED_WOW_ACCOUNT) then
				button.BG_Highlight:Show();
			end
		else
			button:Hide();
		end
	end

	GlueScrollFrame_Update(WoWAccountSelectDialogBackgroundContainerScrollFrame, count, MAX_ACCOUNTS_DISPLAYED, ACCOUNTNAME_BUTTON_HEIGHT);
end

function WoWAccountSelect_OnKeyDown(self, key)
	if ( key == "ESCAPE" ) then
		WoWAccountSelect_OnCancel(self);
	elseif ( key == "UP" ) then
		CURRENT_SELECTED_WOW_ACCOUNT = max(1, CURRENT_SELECTED_WOW_ACCOUNT - 1);
		WoWAccountSelect_Update()
	elseif ( key == "DOWN" ) then
		CURRENT_SELECTED_WOW_ACCOUNT = min(GetNumGameAccounts(), CURRENT_SELECTED_WOW_ACCOUNT + 1);
		WoWAccountSelect_Update()
	elseif ( key == "ENTER" ) then
		WoWAccountSelect_SelectAccount(CURRENT_SELECTED_WOW_ACCOUNT);
	elseif ( key == "PRINTSCREEN" ) then
		Screenshot();
	end
end

function WoWAccountSelect_OnCancel (self)
	self:Hide();
	GlueDialog:Hide();
	CancelLogin();
end

function WoWAccountSelect_Accept()
	WoWAccountSelect_SelectAccount(CURRENT_SELECTED_WOW_ACCOUNT);
end

function CinematicsFrame_OnLoad(self)
	local numMovies = GetClientExpansionLevel();
	CinematicsFrame.numMovies = numMovies;
	if ( numMovies < 2 ) then
		return;
	end

	for i = 1, numMovies do
		_G["CinematicsButton"..i]:Show();
	end
	CinematicsBackground:SetHeight(numMovies * 40 + 70);
end

function CinematicsFrame_OnKeyDown(key)
	if ( key == "PRINTSCREEN" ) then
		Screenshot();
	else
		PlaySound("igMainMenuOptionCheckBoxOff");
		CinematicsFrame:Hide();
	end
end

function Cinematics_PlayMovie(self)
	CinematicsFrame:Hide();
	PlaySound("gsTitleOptionOK");
	MovieFrame.version = self:GetID();
	SetGlueScreen("movie");
end

-- Before the first glue music starts: the background of this launch sets it
AccountLogin_LoadStore();
backgroundKey = AccountLogin_ChooseBackground();
CurrentGlueMusic = BACKGROUNDS[backgroundKey].music;
