-- Loads the addon's non-UI files (in TOC order) into a fresh namespace,
-- on top of the WoW stub. Returns SK, W.
local W = require("tests.helpers.wow")

local LIBS = {
	"Libs/LibStub/LibStub.lua",
	"Libs/LibSerialize/LibSerialize.lua",
	"Libs/LibDeflate/LibDeflate.lua",
}

local FILES = {
	"Core/Init.lua", "Core/Log.lua", "Core/Compat.lua", "Core/DB.lua", "Core/Identity.lua", "Core/Alts.lua",
	"Core/CraftIndex.lua", "Core/Favourites.lua", "Core/Reagents.lua", "Core/ProfBoard.lua",
	"Core/RecipeDB.lua", "Core/Onboarding.lua",
	"Core/Export.lua", "Core/Learn.lua",
	"Core/GearIndex.lua", "Core/Feed.lua", "Core/Overview.lua", "Core/ShortWords.lua", "Core/RaidBoard.lua",
	"Core/InviteOrder.lua", "Core/RaidGroups.lua", "Core/Absences.lua", "Core/RaidAssign.lua", "Core/Attendance.lua", "Core/GuildLog.lua",
	"Core/OfficerDir.lua",
	"Core/RosterPlan.lua", "Core/Promotion.lua",
	"Core/Reserves.lua", "Core/LootNight.lua", "Core/Handout.lua", "Core/LootMaster.lua",
	"Data/Professions.lua", "Data/Recipes.lua", "Data/Attunements.lua", "Data/Factions.lua", "Data/Enchants.lua", "Data/Words.lua",
	"Data/Roles.lua", "Data/Loot.lua",
	"Collect/Character.lua", "Collect/Talents.lua", "Collect/Professions.lua",
	"Collect/Reputation.lua", "Collect/Attunements.lua", "Collect/Profile.lua",
	"Sync/Codec.lua", "Sync/Frames.lua", "Sync/Merge.lua", "Sync/Sync.lua", "Sync/RaidSync.lua",
	"Sync/AttendanceSync.lua", "Sync/OfficerSync.lua", "Sync/ReserveSync.lua", "Sync/WordsSync.lua", "Sync/RollSync.lua",
}

-- UI files in TOC order (the stubbed frames are enough for them to build).
local UI_FILES = {
	"UI/Theme.lua", "UI/Motion.lua", "UI/Widgets.lua", "UI/MainFrame.lua", "UI/OverviewTab.lua", "UI/RosterTab.lua",
	"UI/CharacterTab.lua", "UI/RaidsTab.lua", "UI/LootTab.lua", "UI/LootWindow.lua",
	"UI/CraftersTab.lua", "UI/ProfessionsTab.lua", "UI/WordsTab.lua", "UI/FlightWords.lua", "UI/ReserveReminder.lua",
	"UI/BonusReminder.lua", "UI/RankNotice.lua", "UI/RollBar.lua",
	"UI/TradeTimers.lua",
	"UI/SignupReminder.lua",
	"UI/SettingsTab.lua", "UI/DebugWindow.lua",
	"UI/Minimap.lua", "UI/Tooltip.lua", "Commands.lua",
}

local function loadUI(SK)
	for _, f in ipairs(UI_FILES) do assert(loadfile(f))("ShortRoyalty", SK) end
end

local function load()
	W.reset()
	_G.LibStub = nil
	for _, f in ipairs(LIBS) do assert(loadfile(f))() end
	local SK = {}
	for _, f in ipairs(FILES) do
		assert(loadfile(f))("ShortRoyalty", SK)
	end
	-- v0.18.17: the stub's clock is years before the fresh start
	-- (Reserves.FRESH_FROM), so the specs run without it; its own spec
	-- puts the real time back (REAL_FRESH_FROM).
	SK.Reserves.REAL_FRESH_FROM = SK.Reserves.FRESH_FROM
	SK.Reserves.FRESH_FROM = 0
	-- v0.19.9: every day is a raid day in the older specs.
	SK.Attendance.REAL_RAID_DAYS = SK.Attendance.RAID_DAYS
	SK.Attendance.RAID_DAYS = { true, true, true, true, true, true, true }
	-- v0.19.14: raid changes send themselves (a timer, not only Sync:Flush);
	-- with no send library in the stub, and no captureSends, they go nowhere.
	local transport = SK.Sync.transport
	SK.Sync.transport = function(...)
		if _G.ChatThrottleLib or SK.Sync.SendCommMessage then return transport(...) end
	end
	-- What ADDON_LOADED would do.
	SK.DBM:Load({})
	return SK, W
end

-- Put a guild member into the roster AND the saved member list.
local function addMember(SK, name, guid, extra)
	W.member(name, guid, extra)
	SK.Identity:ReadRoster()
end

-- Capture everything Sync sends. Returns the list (decoded messages).
local function captureSends(SK)
	local sent = {}
	local asm = SK.Frames.NewAssembler()
	SK.Sync.transport = function(wire, dist, target, prio)
		-- Reassemble our numbered pieces like a receiver would.
		local text = SK.Frames.Add(asm, "test", wire, 0)
		if not text then return end
		local msg = SK.Codec.Decode(text)
		sent[#sent + 1] = { msg = msg, dist = dist, target = target, prio = prio }
	end
	return sent
end

-- Build an encoded message as a peer would send it.
local function peerMessage(SK, t, fields, fromGUID, version)
	local msg = { t = t, p = SK.PROTOCOL, s = fromGUID, v = version or "0.1.0" }
	for k, v in pairs(fields or {}) do msg[k] = v end
	return SK.Frames.WHOLE .. SK.Codec.Encode(msg)
end

-- v0.19.0: a raid's start is checked with these players signed up (whoever
-- is online then gets attendance credit, so the reserve bonus). Moves the
-- clock to just after the start.
local function startRaid(SK, world, id, guids)
	local board = SK.RaidBoard:Get()
	board.signups[id] = board.signups[id] or {}
	for _, g in ipairs(guids) do board.signups[id][g] = { s = "y", u = world.now, f = world.now } end
	local at = board.events[id].at
	if at > world.now then world.advance(at - world.now) end
	SK.Attendance:Tick(at)
	world.advance(SK.Attendance.ON_TIME + 10)
end

return {
	startRaid = startRaid,
	load = load, loadUI = loadUI, UI_FILES = UI_FILES, addMember = addMember, captureSends = captureSends, peerMessage = peerMessage, W = W }
