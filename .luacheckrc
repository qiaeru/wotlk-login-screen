std = "lua51"

-- Blizzard writes long lines, and event handlers receive arguments they don't always use.
max_line_length = false
ignore = { "212" }

-- What AccountLogin.lua defines for the XML and the other GlueXML files, and the frames it changes.
globals = {
	"ACCOUNT_MSG_BODY_LOADED",
	"ACCOUNT_MSG_CURRENT_INDEX",
	"ACCOUNT_MSG_HEADERS_LOADED",
	"ACCOUNT_MSG_NUM_AVAILABLE",
	"ACCOUNT_MSG_PRIORITY",
	"AccountLogin_ApplyBackground",
	"AccountLogin_AutoLoginOnUpdate",
	"AccountLogin_ChooseBackground",
	"AccountLogin_Cinematics",
	"AccountLogin_Credits",
	"AccountLogin_CycleBackground",
	"AccountLogin_CycleSavedAccount",
	"AccountLogin_Exit",
	"AccountLogin_FocusAccountName",
	"AccountLogin_FocusPassword",
	"AccountLogin_ForgetAccount",
	"AccountLogin_GetAutoLoginAccount",
	"AccountLogin_GetBackgroundLabel",
	"AccountLogin_GetSavedAccounts",
	"AccountLogin_IsLoginRefused",
	"AccountLogin_LaunchCommunitySite",
	"AccountLogin_LoadStore",
	"AccountLogin_Login",
	"AccountLogin_ManageAccount",
	"AccountLogin_NextBackgroundChoice",
	"AccountLogin_OnAccountNameChanged",
	"AccountLogin_OnEvent",
	"AccountLogin_OnHide",
	"AccountLogin_OnKeyDown",
	"AccountLogin_OnLoad",
	"AccountLogin_OnLoginRefused",
	"AccountLogin_OnShow",
	"AccountLogin_Options",
	"AccountLogin_PickBackground",
	"AccountLogin_RememberAccount",
	"AccountLogin_RememberLogin",
	"AccountLogin_RemoveSavedAccount",
	"AccountLogin_SaveStore",
	"AccountLogin_SelectSavedAccount",
	"AccountLogin_SetAutoLogin",
	"AccountLogin_ShowSurveyNotification",
	"AccountLogin_ShowUserAgreements",
	"AccountLogin_StartAutoLogin",
	"AccountLogin_SurveyNotificationDone",
	"AccountLogin_ToggleAccountList",
	"AccountLogin_TOS",
	"AccountLogin_UpdateAcceptButton",
	"AccountLogin_UpdateAccountList",
	"AccountLogin_UpdateRememberBoxes",
	"ACCOUNTNAME_BUTTON_HEIGHT",
	"AUTO_LOGIN_DELAY",
	"AUTO_LOGIN_LABEL",
	"AUTO_LOGIN_STATUS",
	"BACKGROUND_TOOLTIP",
	"ChangedOptionsDialog_BuildWarningsString",
	"ChangedOptionsDialog_OnKeyDown",
	"ChangedOptionsDialog_OnShow",
	"CharacterSelect_UpgradeAccount",
	"Cinematics_PlayMovie",
	"CinematicsFrame_OnKeyDown",
	"CinematicsFrame_OnLoad",
	"CURRENT_SELECTED_WOW_ACCOUNT",
	"CurrentGlueMusic",
	"DEFAULT_TOOLTIP_COLOR",
	"FADE_IN_TIME",
	"MAX_ACCOUNTS_DISPLAYED",
	"MAX_PIN_LENGTH",
	"MAX_SAVED_ACCOUNTS",
	"SAVE_PASSWORD",
	"TOKEN_SEED",
	"TokenEntry_Cancel",
	"TokenEntry_Okay",
	"TokenEntryOkayButton_OnEvent",
	"TokenEntryOkayButton_OnKeyDown",
	"TokenEntryOkayButton_OnLoad",
	"TokenEntryOkayButton_OnShow",
	"VirtualKeypad_UpdateButtons",
	"VirtualKeypadButton_OnClick",
	"VirtualKeypadFrame_OnEvent",
	"VirtualKeypadOkayButton_OnClick",
	"WoWAccountSelect_Accept",
	"WoWAccountSelect_AccountButton_OnClick",
	"WoWAccountSelect_OnCancel",
	"WoWAccountSelect_OnEvent",
	"WoWAccountSelect_OnKeyDown",
	"WoWAccountSelect_OnLoad",
	"WoWAccountSelect_OnShow",
	"WoWAccountSelect_OnVerticalScroll",
	"WoWAccountSelect_SelectAccount",
	"WoWAccountSelect_Update",
	"WoWAccountSelectButton_OnClick",
	"WoWAccountSelectButton_OnDoubleClick",
	"AccountLogin",
	"AccountLoginAutoLoginStatus",
	"CinematicsFrame",
	"CreditsFrame",
	"MovieFrame",
	"TOSFrame",
	"TOSScrollFrame",
	"VirtualKeypadFrame",
	"WoWAccountSelectDialogBackgroundContainerScrollFrame",
}

-- The client's globals are listed once, in .luarc.json, which the editor's Lua language server reads too.
-- Those in the list above stay writable.
local function luarc_globals()
	local file = assert(io.open(".luarc.json", "r"), "run luacheck from the repo root");
	local json = file:read("*a");
	file:close();
	local list = assert(json:match('"diagnostics%.globals"%s*:%s*(%b[])'), "no diagnostics.globals in .luarc.json");
	local writable, names = {}, {};
	for _, name in ipairs(globals) do
		writable[name] = true;
	end
	for name in list:gmatch('"([%w_]+)"') do
		if ( not writable[name] ) then
			names[#names + 1] = name;
		end
	end
	return names;
end

read_globals = luarc_globals();
