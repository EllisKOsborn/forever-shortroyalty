-- v0.18.25 (owner, 11 Dec, after the first raid night: "the 'loot everything
-- to bags' was missing from the menu"). Take all no longer depends on an
-- officer rank, a raid group or an item link we can read; it's also a button
-- on the Loot master window and /sr takeall; /sr debug says what the last
-- popup held and why.
local H = require("tests.helpers.load")

local ME
local BOB, CAT = "Player-1-B", "Player-1-C"
local DEATHBRINGER, SHARD = 17068, 17064
local EPIC = "|cffa335ee|Hitem:" .. DEATHBRINGER .. "::::::::60:::::|h[Deathbringer]|h|r"

local savedParty = _G.C_PartyInfo
local function masterLooter(off)
	_G.C_PartyInfo = setmetatable({ GetLootMethod = function() return off and 0 or 2, 0, nil end }, { __index = savedParty })
end

local function setup(rank)
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, rank or { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	return SK, W
end

local function raidTonight(SK, W)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

local function printed(W, text)
	for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
	return false
end

local given
local function lootReady(_, W)
	W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
	masterLooter()
	given = {}
	_G.GetMasterLootCandidate = function(_, i) local m = W.raid and W.raid[i]; return m and m.name end
	_G.GiveMasterLoot = function(slot, i)
		given[#given + 1] = { slot, i }
		table.remove(W.loot, slot)
	end
	W.loot = { { itemID = DEATHBRINGER }, { itemID = SHARD, unread = true } }
end

local function fakeMenu()
	local m = { callbacks = {} }
	_G.Menu = { ModifyMenu = function(tag, fn) m.callbacks[tag] = fn; return {} end }
	function m.open(link)
		_G.LootFrame = { selectedItemLink = link, selectedSlot = 1 }
		local root = { items = {} }
		function root:CreateDivider() self.items[#self.items + 1] = { divider = true } end
		function root:CreateButton(text, onClick)
			local b = { text = text, onClick = onClick, enabled = true }
			function b:SetEnabled(v) self.enabled = v end
			function b:SetTooltip(fn) self.tip = fn end
			self.items[#self.items + 1] = b
			return b
		end
		m.callbacks.MENU_GROUP_LOOT(nil, root)
		return root.items
	end
	return m
end

local function texts(items)
	local out = {}
	for _, b in ipairs(items) do if b.text then out[#out + 1] = b.text end end
	return out
end

describe("v0.18.25 Take all is always there for the master looter", function()
	after_each(function()
		_G.C_PartyInfo = savedParty
		_G.GetMasterLootCandidate, _G.GiveMasterLoot, _G.Menu, _G.LootFrame = nil, nil, nil, nil
	end)

	it("in a party (a 5-player run) the popup has Take all, not the roll", function()
		local SK, W = setup()
		raidTonight(SK, W)
		lootReady(SK, W)
		W.raid = nil
		_G.GetNumGroupMembers = function() return 3 end
		local m = fakeMenu()
		SK.LootNight:OnLogin()
		assert.same({ "Take all to my bags" }, texts(m.open(EPIC)))
		assert.equal("not in a raid group", SK.LootNight.menuLast.roll)
		assert.equal("shown", SK.LootNight.menuLast.take)
		_G.GetNumGroupMembers = nil
	end)

	it("a link that's a secret value: Take all still shows and takes that slot too", function()
		local SK, W = setup()
		raidTonight(SK, W)
		lootReady(SK, W)
		local m = fakeMenu()
		SK.LootNight:OnLogin()
		local was = _G.issecretvalue
		_G.issecretvalue = function(v) return v == "SECRET" end
		local items = m.open("SECRET")
		_G.issecretvalue = was
		assert.same({ "Take all to my bags" }, texts(items))
		assert.equal("secret", SK.Compat.lootMenu.link)
		assert.equal("the item's link couldn't be read", SK.LootNight.menuLast.roll)
		items[#items].onClick()
		assert.same({ { 2, 1 }, { 1, 1 } }, given) -- the unreadable slot 2 as well
		assert.equal(0, #SK.errors)
	end)

	it("Loot off or the Loot master switch off: nothing added, and it says why", function()
		local SK, W = setup()
		lootReady(SK, W)
		local m = fakeMenu()
		SK.LootNight:OnLogin()
		SK.DB.settings.lootMaster = false
		assert.same({}, m.open(EPIC))
		assert.truthy(SK.LootNight.menuLast.take:find("off", 1, true))
	end)

	it("the game's menu code missing at login: hooked when a loot window opens", function()
		local SK, W = setup()
		lootReady(SK, W)
		_G.Menu = nil
		SK.LootNight:OnLogin()
		assert.is_falsy(SK.Compat.lootMenuHooked)
		local m = fakeMenu()
		W.fire("LOOT_OPENED")
		assert.is_true(SK.Compat.lootMenuHooked)
		assert.same({ "Roll with Short Royalty", "Take all to my bags" }, texts(m.open(EPIC)))
		assert.equal(0, #SK.errors)
	end)

	it("an empty loot window: says so instead of nothing", function()
		local SK, W = setup()
		lootReady(SK, W)
		W.loot = {}
		assert.equal(0, SK.Handout:TakeAll())
		assert.is_true(printed(W, "open the boss's loot window first"))
	end)

	it("/sr takeall does the same", function()
		local SK, W = setup()
		lootReady(SK, W)
		SK.Commands.Run("takeall")
		assert.equal(2, #given)
		assert.equal(0, #W.loot)
	end)

	it("/sr debug reports the last popup", function()
		local SK, W = setup()
		raidTonight(SK, W)
		lootReady(SK, W)
		local m = fakeMenu()
		SK.LootNight:OnLogin()
		m.open(EPIC)
		local report = SK.Commands.BuildReport()
		local text = type(report) == "table" and table.concat(report, "\n") or tostring(report)
		assert.truthy(text:find("Master-loot popup (v0.18.25): opened 1 times", 1, true))
		assert.truthy(text:find("item link: read; Roll entry: greyed: No raid or group tonight", 1, true)
			or text:find("item link: read; Roll entry: shown", 1, true))
		assert.truthy(text:find("Take all: shown", 1, true))
	end)
end)

describe("v0.18.25 Take all on the Loot master window", function()
	after_each(function()
		_G.C_PartyInfo = savedParty
		_G.GetMasterLootCandidate, _G.GiveMasterLoot = nil, nil
	end)

	it("pure: when the button shows", function()
		local LW = setup().LootWindow
		assert.is_true(LW.CanTake(true, "master", 2))
		assert.is_false(LW.CanTake(false, "master", 2))
		assert.is_false(LW.CanTake(true, "other", 2))
		assert.is_false(LW.CanTake(true, "master", 0))
	end)

	it("shows while I master loot an open loot window, takes everything, then hides", function()
		local SK, W = setup()
		raidTonight(SK, W)
		SK.DB.officer[ME] = true
		lootReady(SK, W)
		assert.is_true(SK.LootWindow:Open())
		local f = SK.LootWindow.frame
		assert.is_true(f.take:IsShown())
		f.take:GetScript("OnClick")(f.take, "LeftButton")
		assert.equal(2, #given)
		W.fire("LOOT_CLOSED") -- the window listens and redraws
		assert.is_false(f.take:IsShown())
		-- Not the master looter: never shown.
		W.loot = { { itemID = DEATHBRINGER } }
		masterLooter(true)
		SK.LootWindow:Refresh()
		assert.is_false(f.take:IsShown())
		SK.Widgets.ScanCut(f, "test")
		assert.is_nil(next(SK.Widgets.cutSeen))
		assert.equal(0, #SK.errors)
	end)
end)
