-- luacheck configuration for Short Royalty (WoW runs Lua 5.1).
std = "lua51"
max_line_length = 140
exclude_files = { "Libs/**", ".luarocks/**", ".release/**" }
ignore = {
	"212/self",   -- unused self (methods)
	"212/_.*",    -- unused arguments starting with _
	"211/_.*",
	"213/_.*",
	"432/self",   -- nested scripts reuse the name self
}

globals = {
	"ShortRoyaltyBody13",
	"ShortRoyaltyDB", "ShortRoyalty",
	"SLASH_SHORTROYALTY1", "SLASH_SHORTROYALTY2", "SLASH_SHORTROYALTY3", "SlashCmdList", "UISpecialFrames",
}

read_globals = {
	-- Lua extensions in WoW
	"wipe", "date", "time", "strsplit", "strtrim", "tinsert", "tremove", "format",
	"issecretvalue", "canaccessvalue", "geterrorhandler", "hooksecurefunc", "IsSecureCmd",
	-- Libraries
	"LibStub",
	-- Frames & UI
	"CreateFrame", "UIParent", "GameTooltip", "Minimap", "DEFAULT_CHAT_FRAME", "GameFontNormal",
	"CreateColor", "BackdropTemplateMixin", "UIPanelCloseButton", "STANDARD_TEXT_FONT",
	"PlaySound", "SOUNDKIT", "IsShiftKeyDown", "IsAltKeyDown", "SendChatMessage",
	"RandomRoll", "UnitIsUnit", "GetMasterLootCandidate", "GiveMasterLoot", "CheckInteractDistance", "InitiateTrade",
	"GetUnitName", "C_Container", "C_TooltipInfo", "ClickTradeButton", "CursorHasItem", "ClearCursor", "C_UI", "ReloadUI", "IsControlKeyDown", "ChatEdit_InsertLink",
	"ChatFrame_SendTell", "ChatFrame_OpenChat", "ChatFrame_AddMessageEventFilter", "ChatFrameUtil", "HandleModifiedItemClick", "GetCursorPosition",
	"RAID_CLASS_COLORS", "ITEM_QUALITY_COLORS", "Settings", "ToggleCalendar", "Calendar_Toggle",
	"FACTION_BAR_COLORS", "TooltipDataProcessor", "ItemRefTooltip", "unpack", "ColorPickerFrame", "SetPortraitTexture", "GetScreenWidth", "GetScreenHeight",
	-- C_ namespaces
	"C_Timer", "C_AddOns", "C_ChatInfo", "C_GuildInfo", "C_Club", "C_BattleNet", "C_DateAndTime", "C_CreatureInfo", "C_Traits",
	"C_SpecializationInfo", "C_ClassTalents", "C_TradeSkillUI", "C_SpellBook", "C_SkillInfo", "C_Reputation",
	"C_QuestLog", "C_Item", "C_Spell", "C_ClassColor", "C_Calendar", "C_PartyInfo", "C_MerchantFrame", "Enum",
	-- Other addons' public APIs (optional, always guarded)
	"Auctionator", "TSM_API",
	-- Global API
	"GetAddOnMetadata", "GetServerTime", "GetTime", "GetBuildInfo", "IsTrialAccount",
	"IsVeteranTrialAccount", "IsRestrictedAccount", "GameLimitedMode_IsActive", "InCombatLockdown", "UnitOnTaxi",
	"IsInRaid", "GetRaidRosterInfo", "GetNumGroupMembers", "IsGuildLeader",
	"SetRaidSubgroup", "SwapRaidSubgroup", "UnitIsGroupLeader", "UnitIsGroupAssistant", "InviteUnit", "ConvertToRaid",
	"GetNumLootItems", "GetLootSlotLink", "GetLootSlotInfo", "GetLootSlotType", "RANDOM_ROLL_RESULT",
	"C_EncounterJournal", "EJ_GetCurrentTier", "EJ_GetInstanceByIndex", "EJ_GetNumLoot", "EJ_GetNumTiers",
	"EJ_SelectInstance", "EJ_SelectTier", "GameRulesUtil",
	"IsInInstance", "UnitGUID", "UnitFullName", "UnitName", "UnitClass", "UnitRace", "UnitLevel",
	"UnitFactionGroup", "IsInGuild", "GetGuildInfo", "GuildRoster", "GetNumGuildMembers",
	"GetGuildRosterInfo", "GetGuildRosterLastOnline", "GetGuildRosterShowOffline",
	"GetInventoryItemLink", "GetAverageItemLevel", "GetActiveTalentGroup", "GetNumTalentTabs",
	"GetTalentTabInfo", "GetNumTalents", "GetTalentInfo", "GetProfessions", "GetProfessionInfo",
	"GetNumTradeSkills", "GetTradeSkillInfo", "GetTradeSkillLine", "GetTradeSkillRecipeLink",
	"GetTradeSkillItemLink", "GetNumFactions", "GetFactionInfo", "IsQuestFlaggedCompleted", "UnitSex", "ModelSceneMixin", "CAMERA_TRANSITION_TYPE_IMMEDIATE", "CAMERA_MODIFICATION_TYPE_DISCARD", "IsPlayerSpell", "IsSpellKnown",
	"GetItemIcon", "GetSpellInfo", "GetItemInfo", "GetItemQualityColor", "GetInventorySlotInfo",
	"CanViewOfficerNote", "GetMaxLevelForPlayerExpansion", "GetMaxPlayerLevel", "GetItemInfoInstant", "GetSpellCooldown", "GetItemCount", "GetLocale",
	"GetMerchantNumItems", "GetMerchantItemID",
	"EventRegistry", "GetNumTrainerServices", "GetTrainerServiceInfo", "GetTrainerServiceSkillReq", "GetTrainerServiceCost",
}
