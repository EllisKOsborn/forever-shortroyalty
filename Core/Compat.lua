-- Compat: the ONLY place that calls WoW APIs which differ between clients.
-- Every function checks that the API exists first, so a missing or renamed
-- function degrades a feature instead of throwing a Lua error.
--
-- Verified against Blizzard's UI source for WoW Forever 1.60.1 (70532).
-- Items marked "unverified" must be confirmed in game (see /sr debug).
local _, SK = ...

local Compat = {}
SK.Compat = Compat

local function has(ns, fn)
	local t = ns and _G[ns]
	if fn == nil then return type(_G[ns]) == "function" end
	return type(t) == "table" and type(t[fn]) == "function"
end
Compat.has = has

-- Midnight "secret values": never store or compare them.
function Compat.IsSecret(v)
	if issecretvalue then
		local ok, secret = pcall(issecretvalue, v)
		return ok and secret
	end
	return false
end

local function clean(v)
	if v == nil or Compat.IsSecret(v) then return nil end
	return v
end
Compat.clean = clean

---------------------------------------------------------------------------
-- Time, build, account
---------------------------------------------------------------------------
function Compat.Now()
	if GetServerTime then return GetServerTime() end
	return time()
end

function Compat.BuildInfo()
	if not GetBuildInfo then return {} end
	local version, build, date, interface = GetBuildInfo()
	return { version = version, build = build, date = date, interface = interface }
end

-- Trial / starter accounts cannot send addon messages on Forever.
function Compat.IsTrial()
	if IsTrialAccount and IsTrialAccount() then return true end
	if IsVeteranTrialAccount and IsVeteranTrialAccount() then return true end
	if GameLimitedMode_IsActive and GameLimitedMode_IsActive() then return true end
	return false
end

-- Only trial accounts are blocked up front. Blizzard's
-- C_ChatInfo.AreOutgoingAddonChatMessagesRestricted() says "restricted" on
-- normal Forever realms (Blizzard uses it only to gate an esports tool on
-- tournament realms), yet SendAddonMessage to GUILD returned Success and the
-- message arrived (tested in game on 5 Nov 2026, build 70790). So the send's
-- own result code decides; see Sync's onChunkSent.
function Compat.CanSendAddonMessages()
	if Compat.IsTrial() then return false, "trial" end
	return true
end

-- Blizzard's flag, for /sr debug only (never used to block sending).
function Compat.AddonChatFlag()
	if has("C_ChatInfo", "AreOutgoingAddonChatMessagesRestricted") then
		local ok, v = pcall(C_ChatInfo.AreOutgoingAddonChatMessagesRestricted)
		if ok then return v and true or false end
	end
	return nil
end

-- Name of a SendAddonMessageResult code, e.g. 11 -> "AddOnMessageLockdown".
function Compat.SendResultName(code)
	local E = Enum and Enum.SendAddonMessageResult
	if E then
		for name, value in pairs(E) do
			if value == code then return name end
		end
	end
	return tostring(code)
end

-- Highest level a character can reach (60 on Forever; API checked in 1.60.1).
function Compat.MaxPlayerLevel()
	local fn = GetMaxLevelForPlayerExpansion or GetMaxPlayerLevel
	if fn then
		local ok, v = pcall(fn)
		if ok and type(v) == "number" and v > 0 then return v end
	end
	return 60
end

function Compat.InCombat()
	return InCombatLockdown and InCombatLockdown() or false
end

-- On a flight path (v0.7.2)? UnitOnTaxi is in Forever's UnitDocumentation
-- (SecretArguments AllowedWhenUntainted: fine from our own code). pcall'd.
function Compat.OnTaxi()
	if not UnitOnTaxi then return false end
	local ok, on = pcall(UnitOnTaxi, "player")
	return ok and on == true
end

function Compat.InChatLockdown()
	if has("C_ChatInfo", "InChatMessagingLockdown") then
		return C_ChatInfo.InChatMessagingLockdown() and true or false
	end
	return false
end

-- Instance types where we pause sync. Housing ("neighborhood"/"interior")
-- is deliberately not paused.
local PAUSE_INSTANCE = { party = true, raid = true, pvp = true, arena = true, scenario = true }

function Compat.InInstance()
	if not IsInInstance then return false end
	local inInstance, kind = IsInInstance()
	return (inInstance and PAUSE_INSTANCE[kind or ""]) and true or false, kind
end

-- v0.18.47: inside a raid instance (where bind-on-pickup loot can be
-- traded to the raid for a while).
function Compat.InRaidInstance()
	local inInstance, kind = Compat.InInstance()
	return inInstance and kind == "raid" or false
end

---------------------------------------------------------------------------
-- Player identity
---------------------------------------------------------------------------
function Compat.PlayerGUID()
	return clean(UnitGUID and UnitGUID("player"))
end

function Compat.PlayerFullName()
	local name, realm
	if UnitFullName then name, realm = UnitFullName("player") end
	if not name and UnitName then name = UnitName("player") end
	return clean(name), clean(realm)
end

function Compat.PlayerBasics()
	local _, classFile, classID = UnitClass("player")
	local _, raceFile = UnitRace("player")
	return {
		class = classFile,
		classID = classID,
		race = raceFile,
		level = UnitLevel("player"),
		faction = UnitFactionGroup and UnitFactionGroup("player") or nil,
	}
end

-- The player's class colour as { r, g, b } (the "class colour" accent, v0.6.0).
function Compat.PlayerClassRGB()
	if not UnitClass then return nil end
	local _, classFile = UnitClass("player")
	if not classFile then return nil end
	local r, g, b = Compat.ClassColor(classFile)
	return { r, g, b }
end

-- Shift held (tooltips show their details while it is, v0.6.0).
function Compat.ShiftDown()
	return IsShiftKeyDown and IsShiftKeyDown() and true or false
end

-- Reload the interface (the body font only changes on a reload, v0.6.0).
-- Not protected; called only from a button click.
function Compat.ReloadUI()
	local reload = (C_UI and C_UI.Reload) or ReloadUI
	if reload then reload() return true end
	return false
end

---------------------------------------------------------------------------
-- Guild
---------------------------------------------------------------------------
function Compat.IsInGuild()
	return IsInGuild and IsInGuild() or false
end

-- Returns guildName, rankName, rankIndex, realm
function Compat.GuildInfo()
	if not GetGuildInfo then return nil end
	return GetGuildInfo("player")
end

function Compat.RequestRoster()
	if has("C_GuildInfo", "GuildRoster") then
		C_GuildInfo.GuildRoster()
	elseif GuildRoster then
		GuildRoster()
	end
end

-- v0.19.9: the guild log (joins, leaves, rank changes), as Blizzard's own
-- window reads it (Blizzard_Communities/GuildInfo.lua). The answer comes
-- with GUILD_EVENT_LOG_UPDATE. Returns whether the game has it.
function Compat.AskGuildLog()
	local f = rawget(_G, "QueryGuildEventLog")
	return type(f) == "function" and (pcall(f)) or false
end

-- The joins in it: { { name, at, rough = a month or more ago } }, and how
-- many events the log holds.
function Compat.GuildJoins(now)
	local count, info = rawget(_G, "GetNumGuildEvents"), rawget(_G, "GetGuildEventInfo")
	local out = {}
	if type(count) ~= "function" or type(info) ~= "function" then return out, 0 end
	local ok, n = pcall(count)
	n = ok and tonumber(clean(n)) or 0
	for i = 1, n do
		local good, kind, name, _, _, y, m, d, h = pcall(info, i)
		kind, name, y, m, d, h = clean(kind), clean(name), clean(y), clean(m), clean(d), clean(h)
		if good and kind == "join" and type(name) == "string" and type(y) == "number" and type(m) == "number"
			and type(d) == "number" and type(h) == "number" then
			out[#out + 1] = { name = name, at = now - (((y * 365 + m * 30 + d) * 24) + h) * 3600, rough = y > 0 or m > 0 }
		end
	end
	return out, n
end

-- v0.16.7: guild promotions for the Raider check (Core/Promotion.lua).
-- C_GuildInfo.Promote(name) moves a member up one rank; it has no
-- HasRestrictions in Forever's API docs (SetGuildRankOrder does, so we
-- don't use that). CanGuildPromote is the old global Blizzard's guild
-- roster still calls; when it's missing we let the server decide.
function Compat.CanGuildPromote()
	local f = rawget(_G, "CanGuildPromote")
	if type(f) ~= "function" then return true end
	local ok, v = pcall(f)
	return not ok or v and true or false
end

function Compat.GuildPromote(name)
	if type(name) ~= "string" or name == "" or not has("C_GuildInfo", "Promote") then return false end
	return (pcall(C_GuildInfo.Promote, name))
end

-- v0.19.0: the same for one rank down (C_GuildInfo.Demote, no
-- HasRestrictions either). Untested in game.
function Compat.CanGuildDemote()
	local f = rawget(_G, "CanGuildDemote")
	if type(f) ~= "function" then return true end
	local ok, v = pcall(f)
	return not ok or v and true or false
end

function Compat.GuildDemote(name)
	if type(name) ~= "string" or name == "" or not has("C_GuildInfo", "Demote") then return false end
	return (pcall(C_GuildInfo.Demote, name))
end

-- Officer notes are read only where the game allows it, and never synced.
function Compat.CanViewOfficerNote()
	if has("C_GuildInfo", "CanViewOfficerNote") then
		return C_GuildInfo.CanViewOfficerNote() and true or false
	end
	return CanViewOfficerNote and CanViewOfficerNote() and true or false
end

local function hoursAgo(years, months, days, hours)
	return ((years or 0) * 365 + (months or 0) * 30 + (days or 0)) * 24 + (hours or 0)
end

local function readLegacyRoster()
	if not (GetNumGuildMembers and GetGuildRosterInfo) then return nil end
	local total = GetNumGuildMembers()
	if not total or total == 0 then return nil end
	local canOfficer = Compat.CanViewOfficerNote()
	local out = {}
	for i = 1, total do
		local name, rankName, rankIndex, level, _, _, note, officerNote, online, _, classFile,
			_, _, _, _, _, guid = GetGuildRosterInfo(i)
		name, guid = clean(name), clean(guid)
		if name and guid then
			local entry = {
				name = name, guid = guid, rank = clean(rankName), rankIndex = clean(rankIndex),
				level = clean(level), class = clean(classFile), online = clean(online) and true or false,
				note = clean(note), officerNote = canOfficer and clean(officerNote) or nil,
			}
			if not entry.online and GetGuildRosterLastOnline then
				local y, m, d, h = GetGuildRosterLastOnline(i)
				if y or m or d or h then entry.lastOnlineHours = hoursAgo(y, m, d, h) end
			end
			out[#out + 1] = entry
		end
	end
	return out, total
end

local function classFileFromID(classID)
	if classID and has("C_CreatureInfo", "GetClassInfo") then
		local info = C_CreatureInfo.GetClassInfo(classID)
		return info and info.classFile
	end
end

local function readClubRoster()
	if not (has("C_Club", "GetGuildClubId") and has("C_Club", "GetClubMembers") and has("C_Club", "GetMemberInfo")) then
		return nil
	end
	local clubId = C_Club.GetGuildClubId()
	if not clubId then return nil end
	local ids = C_Club.GetClubMembers(clubId)
	if not ids or #ids == 0 then return nil end
	local out = {}
	local canOfficer = Compat.CanViewOfficerNote()
	local OFFLINE = Enum and Enum.ClubMemberPresence and Enum.ClubMemberPresence.Offline or 3
	local UNKNOWN = Enum and Enum.ClubMemberPresence and Enum.ClubMemberPresence.Unknown or 0
	for _, memberId in ipairs(ids) do
		local info = C_Club.GetMemberInfo(clubId, memberId)
		local name, guid = info and clean(info.name), info and clean(info.guid)
		if name and guid then
			local presence = clean(info.presence)
			local entry = {
				name = name, guid = guid, rank = clean(info.guildRank),
				rankIndex = info.guildRankOrder and (info.guildRankOrder - 1) or nil,
				level = clean(info.level), class = classFileFromID(clean(info.classID)),
				online = presence ~= nil and presence ~= OFFLINE and presence ~= UNKNOWN,
				note = clean(info.memberNote),
				officerNote = canOfficer and clean(info.officerNote) or nil,
			}
			if not entry.online and info.lastOnlineYear then
				entry.lastOnlineHours = hoursAgo(info.lastOnlineYear, info.lastOnlineMonth,
					info.lastOnlineDay, info.lastOnlineHour)
			end
			out[#out + 1] = entry
		end
	end
	return out, #ids
end

-- Returns list, complete, source. `complete` means we believe offline
-- members are included (needed before we mark anyone as "left").
function Compat.ReadRoster()
	local list, total = readLegacyRoster()
	if list and #list > 0 then
		local complete = #list >= total
		if GetGuildRosterShowOffline and not GetGuildRosterShowOffline() then
			complete = false
		end
		if complete then return list, true, "legacy" end
	end
	local clubList = readClubRoster()
	if clubList and #clubList > 0 then
		return clubList, true, "club"
	end
	if list and #list > 0 then return list, false, "legacy" end
	return {}, false, "none"
end

---------------------------------------------------------------------------
-- Gear
---------------------------------------------------------------------------
-- 1 Head ... 19 Tabard. 0 (ammo) is skipped.
Compat.GEAR_SLOTS = { 1, 2, 3, 15, 5, 4, 19, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }

function Compat.ReadGear()
	local gear = {}
	if not GetInventoryItemLink then return gear end
	for _, slot in ipairs(Compat.GEAR_SLOTS) do
		local link = clean(GetInventoryItemLink("player", slot))
		if link then gear[slot] = link end
	end
	return gear
end

function Compat.AverageItemLevel()
	if not GetAverageItemLevel then return nil end
	local overall, equipped = GetAverageItemLevel()
	local v = clean(equipped) or clean(overall)
	if v then return math.floor(v * 10 + 0.5) / 10 end
end

---------------------------------------------------------------------------
-- Talents
---------------------------------------------------------------------------
function Compat.TalentAPI()
	if has("C_Traits", "GetConfigInfo") and has("C_Traits", "GetTreeNodes") and has("C_Traits", "GetNodeInfo") then
		return "traits"
	elseif GetNumTalentTabs and GetTalentTabInfo then
		return "classic"
	end
	return "none"
end

function Compat.ActiveTraitConfigID()
	if has("C_SpecializationInfo", "GetCombatConfigIDForSpecGroup") then
		local group = 1
		if has("C_SpecializationInfo", "GetActiveSpecGroup") then
			group = C_SpecializationInfo.GetActiveSpecGroup() or 1
		elseif GetActiveTalentGroup then
			group = GetActiveTalentGroup() or 1
		end
		local id = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
		if id then return id end
	end
	if has("C_ClassTalents", "GetActiveConfigID") then
		return C_ClassTalents.GetActiveConfigID()
	end
end

---------------------------------------------------------------------------
-- Professions
---------------------------------------------------------------------------
-- Returns { [skillLineID] = { name, rank, max, icon, primary } }
function Compat.ReadProfessions()
	local out = {}
	if GetProfessions and GetProfessionInfo then
		-- Forever's ProfessionsBook reads: prof1, prof2, firstAid, fishing, cooking
		-- (Mainline's third value is archaeology). Only the first two are primary.
		local p1, p2, s1, s2, s3, s4 = GetProfessions()
		local slots = { { p1, true }, { p2, true }, { s1, false }, { s2, false }, { s3, false }, { s4, false } }
		for _, s in ipairs(slots) do
			local index = s[1]
			if index then
				local name, icon, rank, maxRank, _, _, skillLine = GetProfessionInfo(index)
				if skillLine and name then
					out[skillLine] = { name = name, rank = rank or 0, max = maxRank or 0, icon = icon, primary = s[2] }
				end
			end
		end
	end
	-- Fill gaps / zero ranks from the skill list (used by Forever's SkillsFrame).
	if has("C_SkillInfo", "GetNumSkillLines") and has("C_SkillInfo", "GetSkillLineInfo") then
		local known = SK.Data and SK.Data.PROFESSIONS or {}
		for i = 1, C_SkillInfo.GetNumSkillLines() do
			local info = C_SkillInfo.GetSkillLineInfo(i)
			if info and not info.isHeader and known[info.skillID] then
				local p = out[info.skillID]
				if not p then
					p = { name = info.name, primary = known[info.skillID].primary }
					out[info.skillID] = p
				end
				if (p.rank or 0) == 0 then
					p.rank, p.max = info.rank, info.maxRank
				end
			end
		end
	end
	return out
end

-- "modern" (C_TradeSkillUI), "classic" (GetTradeSkillInfo) or "none"
function Compat.TradeSkillAPI()
	if has("C_TradeSkillUI", "GetBaseProfessionInfo") and has("C_TradeSkillUI", "GetRecipeInfo")
		and (has("C_TradeSkillUI", "GetAllRecipeIDs") or has("C_TradeSkillUI", "GetFilteredRecipeIDs")) then
		return "modern"
	elseif GetNumTradeSkills and GetTradeSkillInfo then
		return "classic"
	end
	return "none"
end

-- True when the open profession window shows OUR recipes (not a linked,
-- guild or NPC window).
function Compat.IsOwnTradeSkill()
	local T = C_TradeSkillUI
	if not T then return true end
	if T.IsTradeSkillLinked and T.IsTradeSkillLinked() then return false end
	if T.IsTradeSkillGuild and T.IsTradeSkillGuild() then return false end
	if T.IsTradeSkillGuildMember and T.IsTradeSkillGuildMember() then return false end
	if T.IsNPCCrafting and T.IsNPCCrafting() then return false end
	if T.IsRuneforging and T.IsRuneforging() then return false end
	return true
end

-- Returns skillLineID, name, rank, max for the open window (modern API).
function Compat.OpenProfession()
	local info = C_TradeSkillUI.GetBaseProfessionInfo()
	if not info or not info.professionID then return nil end
	local rank, max = info.skillLevel, info.maxSkillLevel
	if (rank or 0) == 0 and has("C_TradeSkillUI", "GetChildProfessionInfo") then
		local child = C_TradeSkillUI.GetChildProfessionInfo()
		if child then rank, max = child.skillLevel, child.maxSkillLevel end
	end
	return info.professionID, info.professionName, rank, max
end

-- Returns list of recipe IDs and whether it is the complete list.
function Compat.RecipeIDs()
	if has("C_TradeSkillUI", "GetAllRecipeIDs") then
		return C_TradeSkillUI.GetAllRecipeIDs() or {}, true
	end
	return C_TradeSkillUI.GetFilteredRecipeIDs() or {}, false
end

function Compat.RecipeInfo(recipeID)
	local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
	if not info then return nil end
	local itemID
	if has("C_TradeSkillUI", "GetRecipeOutputItemData") then
		local ok, out = pcall(C_TradeSkillUI.GetRecipeOutputItemData, recipeID)
		if ok and out then itemID = out.itemID end
	end
	return { learned = info.learned and true or false, name = info.name, itemID = itemID,
		categoryID = info.categoryID, difficulty = clean(info.relativeDifficulty),
		disabledReason = clean(info.disabledReason) }
end

-- C_TradeSkillUI.GetShowLearned / GetShowUnlearned (the window's filter
-- checkboxes; in Forever's TradeSkillUIDocumentation). nil = unknown.
function Compat.RecipeFilters()
	local learned, unlearned
	if has("C_TradeSkillUI", "GetShowLearned") then
		local ok, v = pcall(C_TradeSkillUI.GetShowLearned)
		if ok then learned = v and true or false end
	end
	if has("C_TradeSkillUI", "GetShowUnlearned") then
		local ok, v = pcall(C_TradeSkillUI.GetShowUnlearned)
		if ok then unlearned = v and true or false end
	end
	return learned, unlearned
end

-- Category name and parent for a recipe's categoryID. GetCategoryInfo is
-- not in the generated docs, but Forever's own Blizzard_Professions.lua
-- calls it (categoryInfo.name, .parentCategoryID), so we probe for it.
function Compat.CategoryInfo(categoryID)
	if not categoryID or not has("C_TradeSkillUI", "GetCategoryInfo") then return nil end
	local ok, info = pcall(C_TradeSkillUI.GetCategoryInfo, categoryID)
	if not ok or type(info) ~= "table" then return nil end
	return clean(info.name), clean(info.parentCategoryID)
end

-- Reagents for a recipe: C_TradeSkillUI.GetRecipeSchematic(recipeSpellID,
-- isRecraft[, recipeLevel]) -> CraftingRecipeSchematic (Forever's
-- TradeSkillUIDocumentation / TradeSkillUITypesDocumentation).
-- Returns { output = itemID, min, max, reagents = { {itemID, currencyID, qty, required} } }
-- or nil plus a reason.
function Compat.RecipeSchematic(recipeID)
	if not has("C_TradeSkillUI", "GetRecipeSchematic") then return nil, "no GetRecipeSchematic" end
	local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
	if not ok then return nil, "error: " .. tostring(s) end
	if type(s) ~= "table" then return nil, "nothing returned" end
	local out = { output = clean(s.outputItemID), min = clean(s.quantityMin), max = clean(s.quantityMax),
		name = clean(s.name), reagents = {} }
	for _, slot in ipairs(s.reagentSlotSchematics or {}) do
		local first = slot.reagents and slot.reagents[1]
		out.reagents[#out.reagents + 1] = {
			itemID = first and clean(first.itemID), currencyID = first and clean(first.currencyID),
			qty = clean(slot.quantityRequired), required = slot.required and true or false,
		}
	end
	return out
end

---------------------------------------------------------------------------
-- Character model (v0.4.3). Forever's own dressing room (Mainline
-- DressUpFrames.lua) does: ModelScene from "ModelSceneMixinTemplate",
-- TransitionToModelSceneID(596, ...), scene:GetPlayerActor(nil, nil,
-- raceFile, gender) for the camera framing, actor:SetModelByUnit(unit,
-- sheathe, autoDress, hideWeapons, nativeForm, holdBowString, customRaceID),
-- actor:Undress(), actor:TryOn(itemLink). A model can only come from a unit
-- that's present (player, target, group); face, hair and gender can't be set
-- from data (only the barber shop and character select can).
---------------------------------------------------------------------------
Compat.DRESS_UP_SCENE = 596 -- DRESS_UP_FRAME_MODEL_SCENE_ID in DressUpFrames.lua

function Compat.CanShowModels()
	return type(CreateFrame) == "function" and type(ModelSceneMixin) == "table"
end

function Compat.CreateModelScene(parent)
	if not Compat.CanShowModels() then return nil end
	local ok, scene = pcall(CreateFrame, "ModelScene", nil, parent, "ModelSceneMixinTemplate")
	return ok and scene or nil
end

-- raceFile ("NightElf") -> raceID for customRaceID, via C_CreatureInfo.GetRaceInfo.
local raceIDs
function Compat.RaceID(raceFile)
	if not raceFile or not has("C_CreatureInfo", "GetRaceInfo") then return nil end
	if not raceIDs then
		raceIDs = {}
		for id = 1, 100 do
			local ok, info = pcall(C_CreatureInfo.GetRaceInfo, id)
			if ok and type(info) == "table" and info.clientFileString and not raceIDs[info.clientFileString] then
				raceIDs[info.clientFileString] = id
			end
		end
	end
	return raceIDs[raceFile]
end

-- A unit token for this character if they're here (you, target, focus,
-- mouseover, group), else nil.
local UNITS = { "player", "target", "focus", "mouseover" }
for i = 1, 4 do UNITS[#UNITS + 1] = "party" .. i end
for i = 1, 40 do UNITS[#UNITS + 1] = "raid" .. i end
function Compat.UnitForGUID(guid)
	if not guid or not UnitGUID then return nil end
	for _, u in ipairs(UNITS) do
		local ok, g = pcall(UnitGUID, u)
		if ok and clean(g) == guid then return u end
	end
end

local function isObject(v) return type(v) == "table" or type(v) == "userdata" end

-- Shows a character on `scene`. opts = { guid, raceFile, gear = { [slot] = link } }.
-- Returns "real" (their own model: they're here), "dressed" (your character
-- in their gear, as their race when the game allows), or nil + reason.
function Compat.ShowGearModel(scene, opts)
	if not isObject(scene) then return nil, "no model support" end
	opts = opts or {}
	local ok, err = pcall(function()
		if scene.ReleaseAllActors then scene:ReleaseAllActors() end
		scene:TransitionToModelSceneID(Compat.DRESS_UP_SCENE, CAMERA_TRANSITION_TYPE_IMMEDIATE or 1,
			CAMERA_MODIFICATION_TYPE_DISCARD or 1, true)
	end)
	if not ok then return nil, "scene: " .. tostring(err) end
	local unit = Compat.UnitForGUID(opts.guid)
	local mine = unit ~= nil
	local raceFile, gender
	if mine then
		local okR, _, rf = pcall(UnitRace, unit)
		raceFile = okR and clean(rf) or opts.raceFile
		local okS, sx = pcall(UnitSex, unit)
		gender = okS and clean(sx) or nil
	else
		raceFile = opts.raceFile
		gender = UnitSex and clean(UnitSex("player")) or nil -- the body is yours
	end
	local okA, actor = pcall(scene.GetPlayerActor, scene, nil, nil, raceFile, gender)
	if not okA or not isObject(actor) then return nil, "no actor" end
	if mine then
		local okM = pcall(actor.SetModelByUnit, actor, unit, false, true, false, true, false)
		if okM then return "real" end
	end
	local raceID = opts.raceFile and Compat.RaceID(opts.raceFile) or nil
	local okM, err2 = pcall(actor.SetModelByUnit, actor, "player", false, false, false, true, false, raceID)
	if not okM then return nil, "model: " .. tostring(err2) end
	pcall(actor.Undress, actor)
	-- Weapons need their hand named, or both end up in the main hand.
	local HANDS = { [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT" }
	local slots = {}
	for slot in pairs(opts.gear or {}) do slots[#slots + 1] = slot end
	table.sort(slots)
	for _, slot in ipairs(slots) do
		pcall(actor.TryOn, actor, opts.gear[slot], HANDS[slot])
	end
	return "dressed", raceID and "race" or "own race"
end

-- Does this spell exist on this client? C_Spell.DoesSpellExist is in
-- Forever's SpellDocumentation ("regardless of whether the player has
-- learned it"). nil = can't tell.
function Compat.SpellExists(spellID)
	if has("C_Spell", "DoesSpellExist") then
		local ok, v = pcall(C_Spell.DoesSpellExist, spellID)
		if ok then return v and true or false end
	end
	return nil
end

-- Does the player know this spell? C_SpellBook.IsSpellKnown(spellID[, bank])
-- is in Forever's SpellBookDocumentation (bank defaults to Player). The
-- globals are older fallbacks. Returns known (nil = can't tell), source.
function Compat.IsSpellKnown(spellID)
	if has("C_SpellBook", "IsSpellKnown") then
		local ok, v = pcall(C_SpellBook.IsSpellKnown, spellID)
		if ok then return v and true or false, "C_SpellBook.IsSpellKnown" end
	end
	if has("IsPlayerSpell") then
		local ok, v = pcall(IsPlayerSpell, spellID)
		if ok then return v and true or false, "IsPlayerSpell" end
	end
	if has("IsSpellKnown") then
		local ok, v = pcall(IsSpellKnown, spellID)
		if ok then return v and true or false, "IsSpellKnown" end
	end
	return nil, "none"
end

-- The client's GetTime() clock is milliseconds in 32 bits, so it wraps every
-- 2^32 ms (49 days 17 hours). A long cooldown started before the last wrap
-- (e.g. before the computer restarted) reports a start time on the far side
-- of it, and the time left came out about 49.7 days too long (v0.9.4,
-- owner's screenshot: transmutes "49d 19h").
Compat.TIMER_WRAP = 2 ^ 32 / 1000

-- Seconds remaining, or nil.
function Compat.RecipeCooldown(recipeID)
	if not has("C_TradeSkillUI", "GetRecipeCooldown") then return nil end
	local ok, cd = pcall(C_TradeSkillUI.GetRecipeCooldown, recipeID)
	if not ok or type(cd) ~= "number" then return nil end
	-- Same 49.7-day timer wrap as SpellCooldownRemaining (v0.9.4).
	if cd > Compat.TIMER_WRAP / 2 then cd = cd - Compat.TIMER_WRAP end
	if cd > 0 then return cd end
end

---------------------------------------------------------------------------
-- Reputation
---------------------------------------------------------------------------
-- Returns { [factionID] = { n = name, r = reaction, v = standing } }
function Compat.ReadReputations(extraIDs)
	local out = {}
	local function add(d)
		if d and d.factionID and d.factionID > 0 and (not d.isHeader or d.isHeaderWithRep) then
			out[d.factionID] = { n = d.name, r = d.reaction, v = d.currentStanding }
		end
	end
	if has("C_Reputation", "GetNumFactions") and has("C_Reputation", "GetFactionDataByIndex") then
		for i = 1, C_Reputation.GetNumFactions() do
			add(C_Reputation.GetFactionDataByIndex(i))
		end
		if extraIDs and has("C_Reputation", "GetFactionDataByID") then
			for _, id in ipairs(extraIDs) do
				if not out[id] then add(C_Reputation.GetFactionDataByID(id)) end
			end
		end
	elseif GetNumFactions and GetFactionInfo then
		for i = 1, GetNumFactions() do
			local name, _, standingID, _, _, barValue, _, _, isHeader, _, hasRep, _, _, factionID = GetFactionInfo(i)
			add({ factionID = factionID, name = name, reaction = standingID, currentStanding = barValue,
				isHeader = isHeader, isHeaderWithRep = hasRep })
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Quests
---------------------------------------------------------------------------
function Compat.IsQuestDone(questID)
	if has("C_QuestLog", "IsQuestFlaggedCompleted") then
		return C_QuestLog.IsQuestFlaggedCompleted(questID) and true or false
	elseif IsQuestFlaggedCompleted then
		return IsQuestFlaggedCompleted(questID) and true or false
	end
	return nil
end

-- How many of an item are in our bags (bank excluded), or nil if the client
-- can't tell. C_Item.GetItemCount(itemInfo, includeBank = false, ...) is in
-- Forever's ItemDocumentation.
function Compat.ItemCountInBags(itemID)
	if has("C_Item", "GetItemCount") then
		local ok, n = pcall(C_Item.GetItemCount, itemID, false)
		if ok then return clean(n) end
		return nil
	end
	if GetItemCount then return clean(GetItemCount(itemID)) end
end

-- Where an unlearned recipe comes from, as the game words it ("Trainer",
-- a vendor's name, "Drop"...). Blizzard's profession window calls this for
-- unlearned recipes; it isn't in the generated docs, so it's probed (v0.5.0).
function Compat.RecipeSourceText(recipeID)
	if not has("C_TradeSkillUI", "GetRecipeSourceText") then return nil end
	local ok, t = pcall(C_TradeSkillUI.GetRecipeSourceText, recipeID)
	t = ok and clean(t) or nil
	if type(t) ~= "string" or t == "" then return nil end
	return t
end

-- A copper amount we can trust (a number, 0..1e12), else nil.
local function copper(v)
	v = clean(v)
	if type(v) == "number" and v == v and v >= 0 and v < 1e12 then return math.floor(v) end
end

-- The open trainer's list: { { name, kind = "available"|"unavailable"|"used", skill, rank, cost } }.
-- Blizzard's Forever trainer window (Blizzard_TrainerUI, Mainline) uses the
-- same calls. Only what the trainer's filter currently shows is listed.
function Compat.TrainerServices()
	if type(GetNumTrainerServices) ~= "function" or type(GetTrainerServiceInfo) ~= "function" then return nil end
	local okN, n = pcall(GetNumTrainerServices)
	n = okN and clean(n) or 0
	local out = {}
	for i = 1, math.min(n, 500) do
		local ok, name, kind = pcall(GetTrainerServiceInfo, i)
		name, kind = ok and clean(name) or nil, ok and clean(kind) or nil
		if type(name) == "string" and kind ~= "header" then
			local s = { name = name, kind = kind }
			if type(GetTrainerServiceSkillReq) == "function" then
				local okS, skill, rank = pcall(GetTrainerServiceSkillReq, i)
				if okS then s.skill, s.rank = clean(skill), clean(rank) end
			end
			if type(GetTrainerServiceCost) == "function" then
				local okC, cost = pcall(GetTrainerServiceCost, i)
				if okC then s.cost = copper(cost) end
			end
			out[#out + 1] = s
		end
	end
	return out
end

-- Does this quest ID exist in this client's data? (nil = unknown yet)
function Compat.QuestTitle(questID)
	if has("C_QuestLog", "GetTitleForQuestID") then
		return C_QuestLog.GetTitleForQuestID(questID)
	end
end

---------------------------------------------------------------------------
-- Items / spells (for display)
---------------------------------------------------------------------------
-- Enchant ID from an item link ("item:itemID:enchantID:..."), 0 if none.
function Compat.EnchantFromLink(link)
	if type(link) ~= "string" then return nil end
	local e = link:match("item:%-?%d+:(%-?%d*)")
	return tonumber(e) or 0
end

-- equipLoc, classID, subClassID without needing the item cache.
function Compat.ItemEquipInfo(itemID)
	local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if not fn or not itemID then return nil end
	local _, _, _, equipLoc, _, classID, subClassID = fn(itemID)
	return equipLoc, classID, subClassID
end

-- Seconds until a (profession) spell is ready: >0 cooling down, 0 ready,
-- nil unknown. Ignores the 1.5 s global cooldown.
function Compat.SpellCooldownRemaining(spellID)
	local start, duration
	if has("C_Spell", "GetSpellCooldown") then
		local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
		if not ok or not info then return nil end
		start, duration = clean(info.startTime), clean(info.duration)
	elseif GetSpellCooldown then
		local ok, a, b = pcall(GetSpellCooldown, spellID)
		if not ok then return nil end
		start, duration = clean(a), clean(b)
	end
	if not start or not duration then return nil end
	if duration <= 1.5 or start == 0 then return 0 end
	local now = GetTime()
	if start > now then start = start - Compat.TIMER_WRAP end
	return math.max(0, math.min(duration, start + duration - now))
end
function Compat.ItemIDFromLink(link)
	if type(link) ~= "string" then return nil end
	local id = link:match("item:(%d+)")
	return id and tonumber(id)
end

function Compat.ItemIcon(itemIDOrLink)
	local id = type(itemIDOrLink) == "number" and itemIDOrLink or Compat.ItemIDFromLink(itemIDOrLink)
	if not id then return nil end
	if has("C_Item", "GetItemIconByID") then return C_Item.GetItemIconByID(id) end
	if GetItemIcon then return GetItemIcon(id) end
end

function Compat.SpellName(spellID)
	if has("C_Spell", "GetSpellName") then return C_Spell.GetSpellName(spellID) end
	if has("C_Spell", "GetSpellInfo") then
		local info = C_Spell.GetSpellInfo(spellID)
		return info and info.name
	end
	if GetSpellInfo then return (GetSpellInfo(spellID)) end
end

-- Item and spell names load asynchronously. These return nil until the
-- data is cached; Request* asks the client to load it, and the client then
-- fires ITEM_DATA_LOAD_RESULT / SPELL_DATA_LOAD_RESULT (itemID|spellID, success).
-- All checked in Blizzard's Forever ItemDocumentation / SpellDocumentation.
function Compat.ItemName(itemID)
	if not itemID or itemID == 0 then return nil end
	if has("C_Item", "GetItemNameByID") then return clean(C_Item.GetItemNameByID(itemID)) end
	if GetItemInfo then return clean((GetItemInfo(itemID))) end
end

function Compat.RequestItem(itemID)
	if itemID and itemID ~= 0 and has("C_Item", "RequestLoadItemDataByID") then
		pcall(C_Item.RequestLoadItemDataByID, itemID)
		return true
	end
	return false
end

function Compat.RequestSpell(spellID)
	if spellID and has("C_Spell", "RequestLoadSpellData") then
		pcall(C_Spell.RequestLoadSpellData, spellID)
		return true
	end
	return false
end

-- The item's quality (0 poor .. 5 legendary), or nil while it isn't cached.
function Compat.ItemQuality(itemID)
	if not itemID or itemID == 0 or not has("C_Item", "GetItemQualityByID") then return nil end
	return clean(C_Item.GetItemQualityByID(itemID))
end

-- "ffRRGGBB" for the item's quality, or nil while the item isn't cached.
function Compat.ItemQualityHex(itemID)
	return Compat.QualityHex(Compat.ItemQuality(itemID))
end

-- "ffRRGGBB" for a quality number, in the game's own colours (v0.14.1: the
-- Loot page colours items the game doesn't hold yet by their listed quality).
function Compat.QualityHex(q)
	if type(q) ~= "number" then return nil end
	local r, g, b
	if has("C_Item", "GetItemQualityColor") then
		r, g, b = C_Item.GetItemQualityColor(q)
	elseif ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] then
		local c = ITEM_QUALITY_COLORS[q]
		r, g, b = c.r, c.g, c.b
	end
	if not r then return nil end
	return string.format("ff%02x%02x%02x", r * 255, g * 255, b * 255)
end

function Compat.SpellIcon(spellID)
	if has("C_Spell", "GetSpellTexture") then return C_Spell.GetSpellTexture(spellID) end
end

-- v0.18.7: how an item binds (Enum.ItemBind: 0 none, 1 on pickup, 2 on
-- equip, 3 on use, 4 quest, 7-9 account), the 14th return of
-- C_Item.GetItemInfo (ItemDocumentation.lua, forever branch); nil when the
-- item isn't cached or the value is a secret.
function Compat.ItemBind(itemID)
	if not itemID or itemID == 0 then return nil end
	local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if type(fn) ~= "function" then return nil end
	local ok, name, _, _, _, _, _, _, _, _, _, _, _, _, bind = pcall(fn, itemID)
	if not ok or name == nil then return nil end
	bind = clean(bind)
	return type(bind) == "number" and bind or nil
end

-- Chat links for "Post to guild chat"; nil when not cached yet.
function Compat.ItemLink(itemID)
	if not itemID or itemID == 0 then return nil end
	if has("C_Item", "GetItemInfo") then
		local _, link = C_Item.GetItemInfo(itemID)
		return clean(link)
	end
	if GetItemInfo then return clean(select(2, GetItemInfo(itemID))) end
end

function Compat.SpellLink(spellID)
	if has("C_Spell", "GetSpellLink") then return clean(C_Spell.GetSpellLink(spellID)) end
end

---------------------------------------------------------------------------
-- Chat box (SendChatMessage is restricted on Forever, so we only ever open
-- or pre-fill the chat box; the player presses Enter themselves).
---------------------------------------------------------------------------
-- Opens a whisper to `name`. Forever's 12.x UI has ChatFrameUtil.SendTell
-- (Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua); ChatFrame_SendTell is
-- the older global.
function Compat.SendTell(name)
	if not name then return false end
	if ChatFrameUtil and ChatFrameUtil.SendTell then
		ChatFrameUtil.SendTell(name)
		return true
	elseif ChatFrame_SendTell then
		ChatFrame_SendTell(name)
		return true
	end
	return false
end

-- v0.18.24: puts a link (or text) into the chat box being typed in, the
-- way the game's own Shift-click does (ChatFrameUtil.InsertLink, Forever's
-- Blizzard_ChatFrameBase/Mainline/ChatFrameUtilOverrides.lua; it returns
-- false when no chat box is open), else opens the chat box with it.
function Compat.InsertChatLink(text)
	if type(text) ~= "string" or text == "" then return false end
	local CFU = rawget(_G, "ChatFrameUtil")
	if CFU and type(CFU.InsertLink) == "function" then
		local ok, done = pcall(CFU.InsertLink, text)
		if ok and done then return true end
	elseif type(rawget(_G, "ChatEdit_InsertLink")) == "function" then
		local ok, done = pcall(_G.ChatEdit_InsertLink, text)
		if ok and done then return true end
	end
	return Compat.OpenChat(text)
end

-- Opens one of your own profession windows (v0.3.4, the reminder banner).
-- Blizzard's Forever UI has OpenProfessionUIToSkillLine (Blizzard_Professions
-- bootstrap, always loaded) and C_TradeSkillUI.OpenTradeSkill(skillLineID);
-- neither is restricted. Not in combat. Returns ok, why.
function Compat.CanShowProfession()
	return type(_G.OpenProfessionUIToSkillLine) == "function" or has("C_TradeSkillUI", "OpenTradeSkill")
end

function Compat.ShowProfession(skillLine)
	if type(skillLine) ~= "number" then return false, "unknown" end
	if Compat.InCombat() then return false, "combat" end
	local ok, opened
	if type(_G.OpenProfessionUIToSkillLine) == "function" then
		ok = pcall(_G.OpenProfessionUIToSkillLine, skillLine)
		if ok then return true end
	end
	if has("C_TradeSkillUI", "OpenTradeSkill") then
		ok, opened = pcall(C_TradeSkillUI.OpenTradeSkill, skillLine)
		if ok and opened ~= false then return true end
	end
	return false, "unavailable"
end

-- Chat message filters (v0.8.2). Forever's 12.x UI has
-- ChatFrameUtil.AddMessageEventFilter (Blizzard_ChatFrameBase/Shared/
-- ChatFrameFilters.lua); the callback gets (chatFrame, event, message, ...)
-- and hides the message by returning true. Blizzard skips filters for
-- secret messages (canaccessvalue), so we never see one.
function Compat.AddChatFilter(event, fn)
	if ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter then
		ChatFrameUtil.AddMessageEventFilter(event, fn)
		return true
	elseif ChatFrame_AddMessageEventFilter then
		ChatFrame_AddMessageEventFilter(event, fn)
		return true
	end
	return false
end

-- Slash commands (v0.18.28; owner, 13 Dec: "/sr does nothing"). Forever's
-- chat box (Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua) calls
-- ChatFrameUtil.ImportAllListsToHash() as you type, which copies every
-- addon's SLASH_<KEY>n into the global hash_SlashCmdList in no fixed order:
-- when two addons register the same command, either one can get it.
Compat.slash = { hooked = false, taken = 0, lastTaken = nil }

-- Who else registered cmd ("/sr"): the KEYs of SLASH_<KEY>n globals other
-- than mine, sorted. Read from _G, once in a while (it walks every global).
function Compat.SlashOwners(cmd, mine)
	local want, out, seen = string.upper(cmd), {}, {}
	pcall(function()
		for k, v in pairs(_G) do
			if type(k) == "string" and type(v) == "string" and k:sub(1, 6) == "SLASH_" and string.upper(v) == want then
				local base = k:match("^SLASH_(.-)%d+$")
				if base and base ~= mine and not seen[base] then
					seen[base] = true
					out[#out + 1] = base
				end
			end
		end
	end)
	table.sort(out)
	return out
end

-- The game's own protected commands are looked up before any addon's
-- (IsSecureCmd, SlashCommandsRegistry.lua); nobody can take those.
function Compat.IsSecureSlash(cmd)
	if type(IsSecureCmd) ~= "function" then return false end
	local ok, v = pcall(IsSecureCmd, cmd)
	return ok and v and true or false
end

-- Keep cmd for fn: after each ImportAllListsToHash (hooksecurefunc runs
-- after it and taints nothing), put fn back if another addon's handler
-- landed on it. onTaken(handlerBefore) is called each time that happens.
function Compat.KeepSlash(cmd, fn, onTaken)
	local key = string.upper(cmd)
	local function put()
		local hash = rawget(_G, "hash_SlashCmdList")
		if type(hash) ~= "table" then return end
		local was = hash[key]
		if was ~= nil and was ~= fn then
			hash[key] = fn
			Compat.slash.taken = Compat.slash.taken + 1
			Compat.slash.lastTaken = Compat.Now()
			if onTaken then pcall(onTaken, was) end
		end
	end
	put()
	local util = rawget(_G, "ChatFrameUtil")
	if Compat.slash.hooked or not hooksecurefunc or type(util) ~= "table"
		or type(util.ImportAllListsToHash) ~= "function" then
		return Compat.slash.hooked
	end
	hooksecurefunc(util, "ImportAllListsToHash", put)
	Compat.slash.hooked = true
	return true
end

-- A game message with one "%s" (a player name) as a Lua pattern that
-- captures the name. Built from the client's own text, so it follows the
-- game's language.
local namePatterns = {}
local function namePattern(key)
	if namePatterns[key] == nil then
		local s = _G[key]
		local pat = false
		if type(s) == "string" and s:find("%s", 1, true) then
			local escaped = s:gsub("([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")
			pat = "^" .. escaped:gsub("%%%%s", "(.+)", 1) .. "$"
		end
		namePatterns[key] = pat
	end
	return namePatterns[key] or nil
end

local function nameIn(key, msg)
	if type(msg) ~= "string" then return nil end
	local pat = namePattern(key)
	local name = pat and msg:match(pat)
	if not name then return nil end
	return name:match("|h%[(.-)%]|h") or name -- a player link: keep the name
end

-- "No player named 'X' is currently playing." (a whisper to someone offline,
-- including our addon's own whispers) → "X".
function Compat.NotFoundName(msg) return nameIn("ERR_CHAT_PLAYER_NOT_FOUND_S", msg) end
-- "X has gone offline." (guildmates and friends) → "X".
function Compat.WentOfflineName(msg) return nameIn("ERR_FRIEND_OFFLINE_S", msg) end

-- Opens the chat box with `text` already typed. ChatFrameUtil.OpenChat is
-- in the same Forever file; its edit box parses a leading "/g " into the
-- guild channel (ParseText on the next frame).
function Compat.OpenChat(text)
	if ChatFrameUtil and ChatFrameUtil.OpenChat then
		ChatFrameUtil.OpenChat(text)
		return true
	elseif ChatFrame_OpenChat then
		ChatFrame_OpenChat(text)
		return true
	end
	return false
end

-- v0.17.0: send one chat line ("RAID", "RAID_WARNING", "PARTY") on an
-- officer's button press. Forever lists C_ChatInfo.SendChatMessage with
-- restrictions (HasRestrictions in ChatInfoDocumentation), so this never
-- sends during chat lockdown (boss fights) or after the game blocked it
-- once this session (ADDON_ACTION_BLOCKED / FORBIDDEN naming it); then
-- the caller types the line into the chat box instead (OpenChat).
-- Returns true if handed to the game.
-- v0.18.10: auto = sent without a button press (the epic announcement):
-- the game refusing one of those (autoBlocked) never stops the button
-- lines. chat.lastWhy = why the last line wasn't handed to the game, in
-- words (the owner, 8 Dec: "I had to click enter for it to post"; shown
-- in /sr debug and once in chat).
Compat.chat = { sent = 0, failed = 0, blocked = false, autoBlocked = false, lastWhy = nil, lastAuto = false }
local function refuse(why)
	Compat.chat.lastWhy = why
	return false
end
function Compat.SendChat(text, kind, target, auto)
	local c = Compat.chat
	if type(text) ~= "string" or text == "" or #text > 255 or text:find("[%c]") then return refuse("line too long or empty") end
	if auto and c.autoBlocked then return refuse("the game blocked an automatic line earlier this session") end
	if c.blocked then return refuse("the game blocked a chat line earlier this session") end
	if Compat.InChatLockdown() then return refuse("chat lockdown (a boss fight)") end
	local fn = has("C_ChatInfo", "SendChatMessage") and C_ChatInfo.SendChatMessage or SendChatMessage
	if type(fn) ~= "function" then return refuse("the game has no chat function for addons") end
	-- v0.17.0: a whisper names its target (Gargul's "not in range" note).
	if kind == "WHISPER" and (type(target) ~= "string" or target == "" or #target > 60 or target:find("[%c|]")) then
		return refuse("no one to whisper")
	end
	c.lastAuto = auto and true or false
	local ok, err = pcall(fn, text, kind, nil, kind == "WHISPER" and target or nil)
	if ok then
		c.sent = c.sent + 1
		c.lastWhy = nil
	else
		c.failed = c.failed + 1
		c.lastWhy = "game error: " .. tostring(err):sub(1, 120)
	end
	return ok
end

-- Called with the blocked function's name (from the events below).
-- Returns "auto" when the line refused was an automatic one.
function Compat.ChatBlocked(fnName)
	if type(fnName) == "string" and fnName:find("SendChatMessage", 1, true) then
		if Compat.chat.lastAuto then
			Compat.chat.autoBlocked = true
			Compat.chat.lastWhy = "the game blocked an automatic line"
			return "auto"
		end
		Compat.chat.blocked = true
		Compat.chat.lastWhy = "the game blocked the line"
		return true
	end
	return false
end

-- v0.18.10: the game's "You receive loot: [item]." (and "…x2.", "You
-- receive item: …") → link, itemID; nil for anything else (other players'
-- loot, secret messages, a link that isn't a plain item link). Patterns
-- come from the client's own LOOT_ITEM_* texts, so they follow its language.
local SELF_LOOT_KEYS = { "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }
local selfLootPats
local function lootPattern(s)
	if type(s) ~= "string" or not s:find("%s", 1, true) then return nil end
	local escaped = s:gsub("([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")
	escaped = escaped:gsub("%%%%s", "(.+)", 1):gsub("%%%%d", "%%d+")
	return "^" .. escaped .. "$"
end
function Compat.SelfLoot(msg)
	if type(msg) ~= "string" or Compat.IsSecret(msg) or #msg > 400 then return nil end
	if not selfLootPats then
		selfLootPats = {}
		for _, key in ipairs(SELF_LOOT_KEYS) do
			local pat = lootPattern(rawget(_G, key))
			if pat then selfLootPats[#selfLootPats + 1] = pat end
		end
	end
	for _, pat in ipairs(selfLootPats) do
		local link = msg:match(pat)
		-- Only a whole, ordinary item link goes back into chat ("…x2." also
		-- fits the single pattern, with "x2" stuck on: the next one takes it).
		local ok = link and link:match("^|c[%w:]+|Hitem:[%-%d:]+|h%[[^|%]]+%]|h|r$")
		local id = ok and tonumber(link:match("|Hitem:(%d+)"))
		if id then return link, id end
	end
	return nil
end

-- v0.17.0: fn(itemID) when an item is Alt-clicked (no Shift or Ctrl) in
-- the bags, the loot window or a chat link. All of these call the global
-- HandleModifiedItemClick (Blizzard_ItemButton/Mainline/
-- ItemButtonTemplate.lua; LootFrame.lua, ContainerFrame.lua, ItemRef.lua
-- in Forever's source); hooksecurefunc runs after it and taints nothing.
function Compat.OnItemAltClick(fn)
	if not hooksecurefunc or type(HandleModifiedItemClick) ~= "function" then return false end
	hooksecurefunc("HandleModifiedItemClick", function(link)
		if type(link) ~= "string" or Compat.IsSecret(link) then return end
		local alt = IsAltKeyDown and IsAltKeyDown()
		local other = (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown())
		if not alt or other then return end
		local id = tonumber(link:match("|Hitem:(%d+)") or "")
		if id then fn(id) end
	end)
	Compat.altClickHooked = true
	return true
end

---------------------------------------------------------------------------
-- v0.18.6: our entries in the game's master-loot popup (a click on an item
-- in the loot window while you're master looter: "Master Looter / Assign
-- Loot / Request Roll"). Forever's Blizzard_UIPanels_Game/Mainline/
-- GroupLootFrame.lua builds it with MenuUtil.CreateContextMenu and the tag
-- "MENU_GROUP_LOOT"; Blizzard_Menu/Menu.lua's Menu.ModifyMenu(tag, fn)
-- lets an addon add to it. The item is LootFrame.selectedItemLink /
-- selectedSlot (set by LootFrame.lua just before the popup opens).
-- fn(add, itemID, slot); add(text, onClick, tooltipTitle, tooltipText,
-- disabled) puts a button under a divider.
---------------------------------------------------------------------------
Compat.lootMenu = { opened = 0 }
function Compat.OnMasterLootMenu(fn)
	local Menu = rawget(_G, "Menu")
	if type(Menu) ~= "table" or type(Menu.ModifyMenu) ~= "function" then return false end
	local ok = pcall(Menu.ModifyMenu, "MENU_GROUP_LOOT", function(_, root)
		-- v0.18.25: what the last popup looked like, for /sr debug.
		local seen = Compat.lootMenu
		seen.opened, seen.at = seen.opened + 1, Compat.Now()
		if type(root) ~= "table" or not root.CreateButton then seen.link = "no menu to add to"; return end
		local lf = rawget(_G, "LootFrame")
		local link = type(lf) == "table" and lf.selectedItemLink or nil
		-- v0.18.25 (owner, 11 Dec: "Take all" was missing on raid night): an
		-- item link we can't read no longer hides everything; fn gets id nil
		-- and adds what doesn't need the item.
		local id
		if Compat.IsSecret(link) then
			seen.link = "secret"
		elseif type(link) ~= "string" then
			seen.link = "none"
		else
			id = tonumber(link:match("|Hitem:(%d+)") or "")
			seen.link = id and "read" or "not an item"
		end
		local divided = false
		local function add(text, onClick, tipTitle, tipText, disabled)
			if not divided and root.CreateDivider then root:CreateDivider() end
			divided = true
			local b = root:CreateButton(text, function() SK:Safe("loot menu", onClick) end)
			if b and disabled and b.SetEnabled then b:SetEnabled(false) end
			if b and tipTitle and b.SetTooltip then
				b:SetTooltip(function(tooltip)
					tooltip:SetText(tipTitle)
					if tipText then tooltip:AddLine(tipText, 1, 1, 1, true) end
				end)
			end
		end
		SK:Safe("loot menu", fn, add, id, type(lf) == "table" and lf.selectedSlot or nil)
	end)
	Compat.lootMenuHooked = ok
	return ok
end

---------------------------------------------------------------------------
-- Item tooltips: TooltipDataProcessor (Blizzard_SharedXMLGame/Tooltip/
-- TooltipDataHandler.lua) with Enum.TooltipDataType.Item (= 0 in
-- TooltipInfoSharedDocumentation). fn(tooltip, itemID).
---------------------------------------------------------------------------
function Compat.HookItemTooltips(fn)
	local kind = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
	if not (kind and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall) then return false end
	TooltipDataProcessor.AddTooltipPostCall(kind, function(tooltip, data)
		local id = data and clean(data.id)
		if type(id) == "number" and tooltip and tooltip.AddLine then
			local ok, err = pcall(fn, tooltip, id)
			if not ok and SK.RecordError then SK:RecordError("item tooltip", err) end
		end
	end)
	return true
end

function Compat.ClassColor(classFile)
	local c
	if has("C_ClassColor", "GetClassColor") and classFile then c = C_ClassColor.GetClassColor(classFile) end
	if not c and RAID_CLASS_COLORS and classFile then c = RAID_CLASS_COLORS[classFile] end
	if c then return c.r, c.g, c.b end
	return 0.8, 0.8, 0.8
end

-- A colour object for Texture:SetGradient (v0.18.0 glass). CreateColor
-- (ColorMixin) is in Blizzard's SharedXML; nil on a client without it.
function Compat.Color(r, g, b, a)
	local make = rawget(_G, "CreateColor")
	if type(make) ~= "function" then return nil end
	local ok, c = pcall(make, r, g, b, a)
	return ok and c or nil
end

-- Client locale ("enUS" when unknown). Picks the body font in UI/Theme.lua.
function Compat.Locale()
	if has("GetLocale") then
		local ok, l = pcall(GetLocale)
		if ok and type(l) == "string" then return l end
	end
	return "enUS"
end

-- Scale animation from -> to (both uniform). Mainline has SetScaleFrom /
-- SetScaleTo (SimpleAnimScaleAPI, 1.60.1); returns false if missing so the
-- caller can drop the scale part and keep the fade.
function Compat.SetAnimScale(anim, from, to)
	if anim and anim.SetScaleFrom and anim.SetScaleTo then
		anim:SetScaleFrom(from, from)
		anim:SetScaleTo(to, to)
		return true
	end
	return false
end

---------------------------------------------------------------------------
-- Calendar probe for /sr debug.
-- Returns present, numGuildEvents (nil if the call isn't there or fails).
---------------------------------------------------------------------------
function Compat.CalendarStatus()
	if type(C_Calendar) ~= "table" then return false, nil end
	local n
	if has("C_Calendar", "GetNumGuildEvents") then
		local ok, v = pcall(C_Calendar.GetNumGuildEvents)
		if ok then n = clean(v) end
	end
	return true, n
end

---------------------------------------------------------------------------
-- Report for /sr debug: which APIs this client actually has.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Raid group (v0.8.0 attendance). GetRaidRosterInfo and IsInRaid are old
-- global functions (not in Blizzard's generated docs); Blizzard's own raid
-- window in the Forever UI calls GetRaidRosterInfo(i) for name, rank,
-- subgroup, level, class, fileName, zone, online. UnitGUID is
-- SecretWhenUnitIdentityRestricted, so a hidden GUID is looked up by name.
---------------------------------------------------------------------------
function Compat.InRaidGroup()
	if not IsInRaid then return false end
	local ok, v = pcall(IsInRaid)
	return ok and clean(v) and true or false
end

function Compat.RaidMembers()
	local out = {}
	if not Compat.InRaidGroup() or not GetRaidRosterInfo then return out end
	local okN, n = pcall(GetNumGroupMembers or function() return 0 end)
	n = okN and clean(n) or 0
	for i = 1, math.min(n, 40) do
		local ok, name, _, subgroup, _, _, fileName, _, online = pcall(GetRaidRosterInfo, i)
		if ok and clean(name) then
			local guid
			if UnitGUID then
				local okG, g = pcall(UnitGUID, "raid" .. i)
				guid = okG and clean(g) or nil
			end
			-- A hidden "online" counts as online: they're in the group.
			local on = online
			if Compat.IsSecret(on) then on = true end
			out[#out + 1] = { name = clean(name), class = clean(fileName), guid = guid, online = on and true or false,
				index = i, subgroup = clean(subgroup) }
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Setting the raid up (v0.11.0 Invite & arrange). Forever's docs:
-- C_PartyInfo.InviteUnit (no restriction), C_PartyInfo.ConvertToRaid
-- (HasRestrictions: only from a button press), UnitIsGroupLeader /
-- UnitIsGroupAssistant. SetRaidSubgroup / SwapRaidSubgroup are old globals
-- Blizzard's own Forever raid window calls (RaidFrameSocialView.lua). All
-- unconfirmed from an addon in game; every call is pcall'd.
---------------------------------------------------------------------------
-- "none" | "party" | "raid"
function Compat.GroupState()
	if Compat.InRaidGroup() then return "raid" end
	local ok, n = pcall(GetNumGroupMembers or function() return 0 end)
	n = ok and clean(n) or 0
	return n > 0 and "party" or "none"
end

-- The party's members' names (not the player), for "already in the group".
function Compat.PartyNames()
	local out = {}
	for i = 1, 4 do
		local unit = "party" .. i
		local ok, name, realm = pcall(UnitName or function() end, unit)
		name = ok and clean(name) or nil
		if name then out[#out + 1] = (clean(realm) and clean(realm) ~= "") and (name .. " " .. clean(realm)) or name end
	end
	return out
end

function Compat.IsLeaderOrAssist()
	local function yes(fn)
		if not fn then return false end
		local ok, v = pcall(fn, "player")
		return ok and clean(v) and true or false
	end
	if Compat.GroupState() == "none" then return true end -- nobody to lead yet
	return yes(UnitIsGroupLeader) or yes(UnitIsGroupAssistant)
end

function Compat.InviteUnit(name)
	local fn = has("C_PartyInfo", "InviteUnit") and C_PartyInfo.InviteUnit or InviteUnit
	if not fn or not name then return false end
	return pcall(fn, name)
end

-- Only from a button press (restricted).
function Compat.ConvertToRaid()
	local fn = has("C_PartyInfo", "ConvertToRaid") and C_PartyInfo.ConvertToRaid or ConvertToRaid
	if not fn then return false end
	return pcall(fn)
end

function Compat.SetRaidSubgroup(index, group)
	if not SetRaidSubgroup then return false end
	return pcall(SetRaidSubgroup, index, group)
end

function Compat.SwapRaidSubgroup(a, b)
	if not SwapRaidSubgroup then return false end
	return pcall(SwapRaidSubgroup, a, b)
end

---------------------------------------------------------------------------
-- Reserve+ loot night (v0.9.0). The loot window calls are the ones
-- Blizzard's Forever LootFrame.lua uses (GetNumLootItems, GetLootSlotInfo,
-- GetLootSlotLink). Rolls come from the game's "%s rolls %d (%d-%d)" system
-- message (global RANDOM_ROLL_RESULT, so it follows the game's language).
---------------------------------------------------------------------------
-- The items in the open loot window: { { itemID, quality } }.
-- anySlot (v0.18.25, Take all): also item slots whose link can't be read,
-- as { slot = n } without itemID (GetLootSlotType 1 = item).
function Compat.LootItems(anySlot)
	local out = {}
	if not (GetNumLootItems and GetLootSlotLink) then return out end
	local okN, n = pcall(GetNumLootItems)
	n = okN and clean(n) or 0
	for slot = 1, math.min(n, 40) do
		local okL, link = pcall(GetLootSlotLink, slot)
		link = okL and clean(link) or nil
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
		if id then
			local quality
			if GetLootSlotInfo then
				local okI, _, _, _, _, q = pcall(GetLootSlotInfo, slot)
				quality = okI and clean(q) or nil
			end
			out[#out + 1] = { itemID = id, slot = slot, quality = type(quality) == "number" and quality or nil }
		elseif anySlot and GetLootSlotType then
			local okT, kind = pcall(GetLootSlotType, slot)
			if okT and clean(kind) == 1 then out[#out + 1] = { slot = slot } end
		end
	end
	return out
end

local rollPattern
-- "Name rolls 57 (1-100)" -> "Name", 57, 1, 100; anything else -> nil.
function Compat.ParseRoll(msg)
	if type(msg) ~= "string" or Compat.IsSecret(msg) then return nil end
	if rollPattern == nil then
		local s = type(RANDOM_ROLL_RESULT) == "string" and RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)"
		local escaped = s:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
		escaped = escaped:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
		rollPattern = "^" .. escaped .. "$"
	end
	local name, roll, lo, hi = msg:match(rollPattern)
	if not name then return nil end
	return name, tonumber(roll), tonumber(lo), tonumber(hi)
end

-- Blizzard's Encounter Journal (v0.9.0): Forever's client has it (the
-- Mainline Blizzard_EncounterJournal, C_EncounterJournal) behind a game
-- rule (GameRulesUtil.EJIsDisabled, in the Camelot micro menu), and on
-- 16 Nov its data held no journal tables. If Forever turns it on for its
-- raids, every player's addon reads the loot from it. The same calls as
-- Blizzard's Mainline Blizzard_EncounterJournal.lua: EJ_GetNumTiers,
-- EJ_SelectTier, EJ_GetInstanceByIndex(i, isRaid) -> id, name,
-- EJ_SelectInstance, EJ_GetNumLoot, C_EncounterJournal.GetLootInfoByIndex.
-- All pcall'd; nothing is read while the journal window is open (it shares
-- the selected tier and instance).
function Compat.JournalState()
	local disabled
	if GameRulesUtil and type(GameRulesUtil.EJIsDisabled) == "function" then
		local ok, v = pcall(GameRulesUtil.EJIsDisabled)
		if ok then disabled = clean(v) and true or false end
	end
	local calls = type(EJ_GetNumTiers) == "function" and type(EJ_SelectTier) == "function"
		and type(EJ_GetInstanceByIndex) == "function" and type(EJ_SelectInstance) == "function"
		and type(EJ_GetNumLoot) == "function" and has("C_EncounterJournal", "GetLootInfoByIndex")
	return { disabled = disabled, calls = calls and true or false }
end

-- names = { [key] = "Raid Name" }. Returns { [key] = { itemID, ... } } for
-- the raids the journal lists, and every raid name it saw (for /sr debug).
function Compat.JournalRaidLoot(names)
	local out, seen = {}, {}
	local state = Compat.JournalState()
	if not state.calls or state.disabled then return out, seen end
	local ui = rawget(_G, "EncounterJournal")
	if ui and ui.IsShown and ui:IsShown() then return out, seen end
	local byName = {}
	for key, n in pairs(names) do byName[n:lower()] = key end
	local okT, tiers = pcall(EJ_GetNumTiers)
	tiers = okT and clean(tiers) or 0
	local okC, before = pcall(EJ_GetCurrentTier or function() return nil end)
	for tier = 1, math.min(tiers or 0, 30) do
		if pcall(EJ_SelectTier, tier) then
			for i = 1, 60 do
				local ok, id, name = pcall(EJ_GetInstanceByIndex, i, true)
				id, name = ok and clean(id) or nil, ok and clean(name) or nil
				if not id then break end
				if type(name) == "string" then
					seen[#seen + 1] = name
					local key = byName[name:lower()]
					if key and pcall(EJ_SelectInstance, id) then
						local okN, n = pcall(EJ_GetNumLoot)
						n = okN and clean(n) or 0
						local list = {}
						for j = 1, math.min(n or 0, 200) do
							local okI, info = pcall(C_EncounterJournal.GetLootInfoByIndex, j)
							local itemID = okI and type(info) == "table" and clean(info.itemID)
							if type(itemID) == "number" and itemID > 0 then list[#list + 1] = itemID end
						end
						out[key] = list
					end
				end
			end
		end
	end
	if okC and clean(before) then pcall(EJ_SelectTier, before) end
	return out, seen
end

-- The raid's loot method name for /sr debug (master loot or not).
function Compat.LootMethodName()
	if not has("C_PartyInfo", "GetLootMethod") then return nil end
	local ok, m = pcall(C_PartyInfo.GetLootMethod)
	m = ok and clean(m) or nil
	if m == nil then return nil end
	local names = Enum and Enum.LootMethod
	if type(names) == "table" then
		for k, v in pairs(names) do if v == m then return k end end
	end
	return tostring(m)
end

---------------------------------------------------------------------------
-- v0.17.0 hand-out (the officers' Gargul workflow). From Forever's API
-- files and UI source (3 Dec):
--   C_PartyInfo.GetLootMethod -> method, masterLootPartyID, masterLooterRaidID
--     (PartyInfoDocumentation; 0 = the player in a party).
--   GetMasterLootCandidate(slot, i) -> name, class, className and
--     GiveMasterLoot(slot, i): old globals, not in the generated docs;
--     Forever's own GroupLootFrame.lua (MasterLooterFrame) calls both.
--   RandomRoll(min, max): PlayerScript, SecretArguments only (no restriction).
--   InitiateTrade(unit), CheckInteractDistance(unit, 2): no restriction.
--   C_Container.GetContainerNumSlots / GetContainerItemID /
--     PickupContainerItem: no restriction. ClickTradeButton(slot): old
--     global, Forever's TradeFrame.lua calls it. GetUnitName("NPC") = the
--     trade partner (TradeFrame.lua). C_SecureTransfer.AcceptTrade IS
--     restricted, so the officer always presses Trade themselves.
-- All of it is unconfirmed from an addon in game; every call is pcall'd
-- and /sr debug reports what answered.
---------------------------------------------------------------------------
Compat.handout = { rolls = 0, given = 0, giveFailed = 0, trades = 0, putIn = 0, putFailed = 0 }

-- The player's /roll lo-hi (the raiders' roll window buttons).
function Compat.RandomRoll(lo, hi)
	if type(RandomRoll) ~= "function" then return false end
	local ok = pcall(RandomRoll, lo, hi)
	if ok then Compat.handout.rolls = Compat.handout.rolls + 1 end
	return ok
end

-- { method = "Masterlooter" | ..., me = true when the player is the master looter }.
function Compat.MasterLoot()
	local out = { method = Compat.LootMethodName(), me = false }
	if not has("C_PartyInfo", "GetLootMethod") then return out end
	local ok, m, partyID, raidID = pcall(C_PartyInfo.GetLootMethod)
	if not ok then return out end
	m, partyID, raidID = clean(m), clean(partyID), clean(raidID)
	local master = Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter or 2
	if m ~= master then return out end
	if type(raidID) == "number" and raidID > 0 and Compat.InRaidGroup() then
		local okU, same = pcall(UnitIsUnit or function() return false end, "raid" .. raidID, "player")
		out.me = okU and clean(same) and true or false
	elseif partyID == 0 then
		out.me = true
	end
	return out
end

-- The loot window slot holding `itemID` (the first one not in `skip`), or nil.
function Compat.LootSlotOf(itemID, skip)
	if not (GetNumLootItems and GetLootSlotLink) then return nil end
	local okN, n = pcall(GetNumLootItems)
	n = okN and clean(n) or 0
	for slot = 1, math.min(n or 0, 40) do
		local okL, link = pcall(GetLootSlotLink, slot)
		link = okL and clean(link) or nil
		if type(link) == "string" and tonumber(link:match("item:(%d+)")) == itemID and not (skip and skip[slot]) then return slot end
	end
	return nil
end

-- Who may receive a loot slot: { { index, name } }.
function Compat.MasterLootCandidates(slot)
	local out = {}
	if type(GetMasterLootCandidate) ~= "function" then return out end
	for i = 1, 40 do
		local ok, name = pcall(GetMasterLootCandidate, slot, i)
		name = ok and clean(name) or nil
		if type(name) == "string" and name ~= "" then out[#out + 1] = { index = i, name = name } end
	end
	return out
end

function Compat.GiveMasterLoot(slot, index)
	if type(GiveMasterLoot) ~= "function" then return false end
	local ok = pcall(GiveMasterLoot, slot, index)
	if ok then Compat.handout.given = Compat.handout.given + 1 else Compat.handout.giveFailed = Compat.handout.giveFailed + 1 end
	return ok
end

-- Close enough to trade (CheckInteractDistance index 2 = trade).
function Compat.InTradeRange(unit)
	if type(CheckInteractDistance) ~= "function" or not unit then return nil end
	local ok, v = pcall(CheckInteractDistance, unit, 2)
	if not ok or Compat.IsSecret(v) then return nil end
	return v and true or false
end

function Compat.InitiateTrade(unit)
	if type(InitiateTrade) ~= "function" or not unit then return false end
	local ok = pcall(InitiateTrade, unit)
	if ok then Compat.handout.trades = Compat.handout.trades + 1 end
	return ok
end

-- The trade partner: guid, name (nil when no trade is open).
function Compat.TradePartner()
	local guid, name
	if UnitGUID then
		local ok, g = pcall(UnitGUID, "NPC")
		guid = ok and clean(g) or nil
	end
	local fn = GetUnitName or UnitName
	if fn then
		local ok, n = pcall(fn, "NPC", false)
		name = ok and clean(n) or nil
	end
	return guid, name
end

local BAGS = 4 -- backpack 0 and bags 1-4
-- How many of an item are in the bags (not the bank).
function Compat.BagCount(itemID)
	if has("C_Item", "GetItemCount") then
		local ok, n = pcall(C_Item.GetItemCount, itemID, false, false, false, false)
		n = ok and clean(n) or nil
		if type(n) == "number" then return n end
	end
	return 0
end

-- The first bag slot with `itemID` not in `skip` ("bag:slot" keys): bag, slot.
function Compat.FindBagItem(itemID, skip)
	if not (has("C_Container", "GetContainerNumSlots") and has("C_Container", "GetContainerItemID")) then return nil end
	for bag = 0, BAGS do
		local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
		n = okN and clean(n) or 0
		for slot = 1, math.min(n or 0, 40) do
			local okI, id = pcall(C_Container.GetContainerItemID, bag, slot)
			if okI and clean(id) == itemID and not (skip and skip[bag .. ":" .. slot]) then return bag, slot end
		end
	end
	return nil
end

-- v0.18.7 trade timers (owner: Gargul "has a popup that tracks when I got
-- stuff in my bag and how much longer I can trade it for"). A looted item
-- that can still be traded shows the game's tooltip line "You may trade
-- this item with players that were also eligible to loot this item for the
-- next 1 hour 52 min." = Enum.TooltipDataLineType.TradeTimeRemaining 36
-- (TooltipInfoSharedDocumentation.lua; C_TooltipInfo.GetBagItem in
-- TooltipInfoDocumentation.lua, forever branch).
Compat.TRADE_TIME_LINE = 36

-- Seconds in "1 hour 52 min" / "1 hr 52 min" / "45 sec" / "2 days"; nil
-- when there's no number with a unit. Pure.
-- v0.18.9: the game's time words come as grammar codes ("3 |4hour:hours;
-- 53 min"); the "4" of "|4" was read as 4 hours and the real 3 skipped
-- (owner, 7 Dec: the window said 4 h 36 to 4 h 53, the trade time is at
-- most 4 hours). Codes and colours are turned into plain words first.
function Compat.PlainText(text)
	if type(text) ~= "string" then return nil end
	text = text:gsub("|4([^:;|]*):([^;|]*);", "%2")
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|n", " ")
	return (text:gsub("|", ""))
end

function Compat.ParseTradeTime(text)
	text = Compat.PlainText(text)
	if not text then return nil end
	local total, found = 0, false
	for n, unit in text:lower():gmatch("(%d+)%s*(%a+)") do
		local u = unit:sub(1, 1)
		local mult = (u == "d" and 86400) or (u == "h" and 3600) or (u == "m" and 60) or (u == "s" and 1) or nil
		if mult then total, found = total + tonumber(n) * mult, true end
	end
	return found and total or nil
end

-- Every bag item with that line: { { bag, slot, itemID, left = seconds or
-- nil (the line was there, the time unreadable) } }. Reads at most
-- BAGS + 1 bags; nothing when the tooltip API is missing.
function Compat.BagTradeTimes()
	local out = {}
	if not (has("C_TooltipInfo", "GetBagItem") and has("C_Container", "GetContainerNumSlots")
		and has("C_Container", "GetContainerItemID")) then return out, "no tooltip API" end
	for bag = 0, BAGS do
		local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
		n = okN and clean(n) or 0
		for slot = 1, math.min(n or 0, 40) do
			local okI, id = pcall(C_Container.GetContainerItemID, bag, slot)
			id = okI and clean(id) or nil
			if type(id) == "number" then
				local okT, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
				local lines = okT and type(data) == "table" and data.lines
				for _, l in ipairs(type(lines) == "table" and lines or {}) do
					if type(l) == "table" and clean(l.type) == Compat.TRADE_TIME_LINE then
						local text = clean(l.leftText)
						out[#out + 1] = { bag = bag, slot = slot, itemID = id, left = Compat.ParseTradeTime(text) }
						if type(text) == "string" then Compat.lastTradeText = text:sub(1, 200) end
						break
					end
				end
			end
		end
	end
	return out
end

-- Puts a bag item in trade slot `n` (1-6). The officer still presses Trade.
function Compat.PutInTrade(bag, slot, n)
	if not has("C_Container", "PickupContainerItem") or type(ClickTradeButton) ~= "function" then return false end
	local ok = pcall(C_Container.PickupContainerItem, bag, slot) and pcall(ClickTradeButton, n)
	if CursorHasItem and ClearCursor then
		local okC, held = pcall(CursorHasItem)
		if okC and clean(held) then pcall(ClearCursor) end
	end
	if ok then Compat.handout.putIn = Compat.handout.putIn + 1 else Compat.handout.putFailed = Compat.handout.putFailed + 1 end
	return ok
end

-- What the hand-out can use on this client (for /sr debug).
function Compat.HandoutCalls()
	return {
		roll = type(RandomRoll) == "function",
		masterLoot = type(GiveMasterLoot) == "function" and type(GetMasterLootCandidate) == "function",
		trade = type(InitiateTrade) == "function" and type(ClickTradeButton) == "function" and has("C_Container", "PickupContainerItem"),
		range = type(CheckInteractDistance) == "function",
	}
end

-- Is a guild member online right now (from the guild roster)?
function Compat.MemberOnline(guid)
	local m = SK.Identity and SK.Identity:Member(guid)
	return m ~= nil and m.online == true
end

-- For /sr debug only: what the game says about the player's own rank.
function Compat.GuildOfficerFlags()
	local officer, leader
	if has("C_GuildInfo", "IsGuildOfficer") then
		local ok, v = pcall(C_GuildInfo.IsGuildOfficer)
		if ok then officer = clean(v) and true or false end
	end
	if IsGuildLeader then
		local ok, v = pcall(IsGuildLeader)
		if ok then leader = clean(v) and true or false end
	end
	return officer, leader
end

Compat.PROBES = {
	"C_ChatInfo.SendAddonMessage", "C_ChatInfo.InChatMessagingLockdown",
	"C_ChatInfo.AreOutgoingAddonChatMessagesRestricted",
	"IsTrialAccount", "IsVeteranTrialAccount", "GameLimitedMode_IsActive", "issecretvalue",
	"GetNumGuildMembers", "GetGuildRosterInfo", "GetGuildRosterLastOnline", "C_GuildInfo.GuildRoster",
	"C_Club.GetGuildClubId", "C_Club.GetClubMembers",
	"GetInventoryItemLink", "GetAverageItemLevel",
	"C_Traits.GetConfigInfo", "C_Traits.GetTreeNodes", "C_Traits.GetGroupDisplayInfoByTreeID",
	"C_SpecializationInfo.GetCombatConfigIDForSpecGroup", "C_ClassTalents.GetActiveConfigID",
	"GetNumTalentTabs", "GetTalentTabInfo",
	"GetProfessions", "GetProfessionInfo", "C_SkillInfo.GetSkillLineInfo",
	"C_TradeSkillUI.GetBaseProfessionInfo", "C_TradeSkillUI.GetAllRecipeIDs",
	"C_TradeSkillUI.GetFilteredRecipeIDs", "C_TradeSkillUI.GetRecipeInfo",
	"C_TradeSkillUI.GetRecipeOutputItemData", "C_TradeSkillUI.GetRecipeCooldown",
	"C_TradeSkillUI.IsTradeSkillLinked", "C_TradeSkillUI.IsGuildTradeSkillsEnabled",
	"GetNumTradeSkills", "GetTradeSkillInfo", "GetCraftInfo",
	"C_Reputation.GetFactionDataByIndex", "C_Reputation.GetFactionDataByID", "GetFactionInfo",
	"C_QuestLog.IsQuestFlaggedCompleted", "C_QuestLog.GetTitleForQuestID", "C_Item.GetItemCount",
	"C_Calendar.GetNumDayEvents", "C_Calendar.EventSignUp", "C_Calendar.OpenEvent",
	"C_Calendar.GetNumGuildEvents", "C_Calendar.GetGuildEventInfo", "C_Calendar.EventGetInvite",
	"C_Calendar.AddEvent", "C_PartyInfo.InviteUnit", "C_PartyInfo.ConvertToRaid",
	"C_Item.GetItemIconByID", "C_Item.GetItemInfoInstant", "C_Spell.GetSpellName", "C_Spell.GetSpellCooldown",
	"C_GuildInfo.CanViewOfficerNote", "C_GuildInfo.Promote", "CanGuildPromote",
	"C_GuildInfo.Demote", "CanGuildDemote",
	-- v0.2 Crafters and tooltips
	"C_Item.GetItemNameByID", "C_Item.RequestLoadItemDataByID", "C_Item.GetItemQualityByID",
	"C_Item.GetItemQualityColor", "C_Item.GetItemInfo", "C_Spell.RequestLoadSpellData",
	"C_Spell.GetSpellTexture", "C_Spell.GetSpellLink",
	"ChatFrameUtil.SendTell", "ChatFrameUtil.OpenChat", "TooltipDataProcessor.AddTooltipPostCall",
	-- v0.2.7 profession probes (for v0.3 Professions)
	"C_TradeSkillUI.GetRecipeSchematic", "C_TradeSkillUI.GetCategoryInfo", "C_TradeSkillUI.GetCategories",
	"C_TradeSkillUI.GetShowLearned", "C_TradeSkillUI.GetShowUnlearned",
	"C_TradeSkillUI.GetProfessionInfoBySkillLineID", "C_SpellBook.IsSpellKnown", "IsPlayerSpell",
	-- v0.3.1 recipe list
	"C_Spell.DoesSpellExist",
	-- v0.4.3 character model
	"ModelSceneMixin.GetPlayerActor", "C_CreatureInfo.GetRaceInfo", "UnitSex",
	-- v0.8.0 raids and attendance
	"IsInRaid", "GetNumGroupMembers", "GetRaidRosterInfo", "UnitGUID", "C_GuildInfo.IsGuildOfficer", "IsGuildLeader",
	-- v0.11.0 Invite & arrange
	"SetRaidSubgroup", "SwapRaidSubgroup", "UnitIsGroupLeader", "UnitIsGroupAssistant",
	-- v0.9.0 Reserve+ loot night
	"GetNumLootItems", "GetLootSlotInfo", "GetLootSlotLink", "C_PartyInfo.GetLootMethod", "GiveMasterLoot",
}

function Compat.ProbeAll()
	local out = {}
	for _, path in ipairs(Compat.PROBES) do
		local ns, fn = path:match("^([^.]+)%.(.+)$")
		out[#out + 1] = { path, ns and has(ns, fn) or has(path) }
	end
	return out
end
