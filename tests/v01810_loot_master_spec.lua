-- v0.18.10 (owner, 8 Dec): "put the loot master stuff in its own module to
-- be able to toggle on or off until we are finished"; "the Trade timers and
-- other windows popped up during my strat ud run also … only activate
-- while being master looter in a raid"; "some kind of button to hide items
-- already given out/not relevant"; "I had to click enter for it to post in
-- chat"; "Can the addon announce when I pick up epics to my bag in raid?"
local H = require("tests.helpers.load")

local ME
local BOB, CAT = "Player-1-B", "Player-1-C"
local DEATHBRINGER, SHARD, BOE = 17068, 17064, 18205
local EPIC = "|cffa335ee|Hitem:" .. DEATHBRINGER .. "::::::::60:::::|h[Deathbringer]|h|r"
local BLUE = "|cff0070dd|Hitem:" .. BOE .. "::::::::60:::::|h[Blue Thing]|h|r"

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
	_G.LOOT_ITEM_SELF = "You receive loot: %s."
	_G.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
	_G.LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
	return SK, W
end

local function raidTonight(SK, W)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

local function inRaid(W)
	W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
end

local function inParty(W)
	W.raid = nil
	_G.GetNumGroupMembers = function() return 3 end
end

local function stubBags(bags)
	_G.C_Container = {
		GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end,
		GetContainerItemID = function(bag, slot) return bag == 0 and bags[slot] and bags[slot].id or nil end,
		PickupContainerItem = function() end,
	}
	_G.C_TooltipInfo = { GetBagItem = function(bag, slot)
		local b = bag == 0 and bags[slot]
		if not b or not b.text then return { lines = {} } end
		return { lines = { { type = 36, leftText = "You may trade this item with players that were also eligible to loot this item "
			.. b.text } } }
	end }
end

local function printed(W, text)
	for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
	return false
end

describe("v0.18.10 loot master tools: pure", function()
	it("active only with the switch, officer tools, a raid group and master loot", function()
		local SK = setup()
		local LM = SK.LootMaster
		assert.is_true(LM.IsActive(true, true, "raid", true))
		assert.is_false(LM.IsActive(false, true, "raid", true))
		assert.is_false(LM.IsActive(true, false, "raid", true))
		assert.is_false(LM.IsActive(true, true, "party", true))
		assert.is_false(LM.IsActive(true, true, "raid", false))
		assert.is_nil(LM.WhyNot(true, true, "raid", true))
		assert.truthy(LM.WhyNot(false, true, "raid", true):find("switched off", 1, true))
		assert.truthy(LM.WhyNot(true, true, "party", true):find("party", 1, true))
		assert.truthy(LM.WhyNot(true, true, "raid", false):find("master looter", 1, true))
	end)

	it("epics by the game's quality, else the link's colour", function()
		local LM = setup().LootMaster
		assert.is_true(LM.IsEpic(4))
		assert.is_true(LM.IsEpic(5))
		assert.is_false(LM.IsEpic(3, EPIC))
		assert.is_true(LM.IsEpic(nil, EPIC))
		assert.is_false(LM.IsEpic(nil, BLUE))
		assert.is_true(LM.IsEpic(nil, "|cnIQ4:|Hitem:1|h[X]|h|r"))
		assert.is_false(LM.IsEpic(nil, nil))
	end)

	it("chat lines stay under 255 bytes and never split a link", function()
		local LM = setup().LootMaster
		assert.same({ "Looted to my bags: " .. EPIC .. ", " .. BLUE }, LM.Lines({ EPIC, BLUE }))
		local many = {}
		for i = 1, 6 do many[i] = EPIC end
		local lines = LM.Lines(many)
		assert.is_true(#lines > 1)
		local count = 0
		for _, l in ipairs(lines) do
			assert.is_true(#l <= 255)
			assert.truthy(l:find("^Looted to my bags: "))
			for _ in l:gmatch("|h%[Deathbringer%]|h") do count = count + 1 end
		end
		assert.equal(6, count)
		assert.same({}, LM.Lines({ string.rep("x", 250) }))
	end)

	it("reads only my own loot lines, and only plain item links", function()
		local SK = setup()
		local C = SK.Compat
		assert.same({ EPIC, DEATHBRINGER }, { C.SelfLoot("You receive loot: " .. EPIC .. ".") })
		assert.same({ EPIC, DEATHBRINGER }, { C.SelfLoot("You receive loot: " .. EPIC .. "x2.") })
		assert.same({ EPIC, DEATHBRINGER }, { C.SelfLoot("You receive item: " .. EPIC .. ".") })
		assert.is_nil(C.SelfLoot("Cat Nip receives loot: " .. EPIC .. "."))
		assert.is_nil(C.SelfLoot("You receive loot: |cffa335ee|Hspell:1|h[Evil]|h|r."))
		assert.is_nil(C.SelfLoot("You receive loot: " .. EPIC .. " |Hurl:x|h[click]|h."))
		assert.is_nil(C.SelfLoot(nil))
	end)
end)

describe("v0.18.10 only as master looter in a raid", function()
	after_each(function() _G.C_PartyInfo = savedParty; _G.GetNumGroupMembers = nil end)

	it("a party (Stratholme on a UBRS evening): no Alt-click, no loot learned, no trade timers", function()
		local SK, W = setup()
		local LN, TT = SK.LootNight, SK.TradeTimers
		SK.DB.officer[ME] = true
		local id = raidTonight(SK, W)
		inParty(W)
		masterLooter()
		assert.equal("party", SK.Compat.GroupState())
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		assert.equal(0, #W.prints)
		assert.is_false(LN.Active())
		stubBags({ [2] = { id = SHARD, text = "for the next 1 hour 52 min." } })
		TT:Scan()
		assert.is_falsy(TT.box and TT.box:IsShown())
		assert.equal(0, TT.stats.scans) -- the bags weren't even read
		assert.is_nil(LN:Night(id))
		assert.equal(0, #SK.errors)
	end)

	it("in the raid, not master looter: Alt-click and the popup leave it alone", function()
		local SK, W = setup()
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		inRaid(W)
		masterLooter(true)
		assert.is_false(SK.LootNight:AltClick(DEATHBRINGER, true))
		assert.equal(0, #W.prints)
		assert.is_false(SK.LootMaster.Active())
		assert.truthy(SK.LootMaster.Why():find("master looter", 1, true))
	end)

	it("the switch off: nothing from the master looter's tools, Loot night still records", function()
		local SK, W = setup()
		local LN, LT = SK.LootNight, SK.LootTab
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		inRaid(W)
		masterLooter()
		assert.is_true(SK.LootMaster.Active())
		SK.DB.settings.lootMaster = false
		assert.is_false(SK.LootMaster.Active())
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.is_true(LN.Active()) -- rolls and drops are still read
		stubBags({ [2] = { id = SHARD, text = "for the next 1 hour 52 min." } })
		SK.TradeTimers:Scan()
		assert.is_falsy(SK.TradeTimers.box and SK.TradeTimers.box:IsShown())
		LT:Show("night")
		LT.giveMode = true
		LT:Refresh()
		assert.is_false(LT.handBtn:IsShown())
		assert.is_true(LT.startBtn:IsShown())
		SK.DB.settings.lootMaster = true
		LT:Refresh()
		assert.is_true(LT.handBtn:IsShown())
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.10 trade timers: raid items only, and a hide button per row", function()
	after_each(function() _G.C_PartyInfo = savedParty; _G.GetNumGroupMembers = nil end)

	it("keeps the raid's items after the raid, never a dungeon's; x hides one row", function()
		local SK, W = setup()
		local TT = SK.TradeTimers
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		inRaid(W)
		masterLooter()
		stubBags({ [2] = { id = DEATHBRINGER, text = "for the next 1 hour 52 min." }, [4] = { id = SHARD, text = "for the next 9 min." } })
		TT:Scan()
		local f = TT.box
		assert.is_true(f:IsShown())
		assert.equal(2, #TT.rows)
		assert.is_truthy(SK.DB.tradeSeen[DEATHBRINGER])
		-- The raid ends; a dungeon item lands in the bags: only the raid's two.
		W.raid = nil
		inParty(W)
		stubBags({ [2] = { id = DEATHBRINGER, text = "for the next 1 hour 40 min." }, [4] = { id = SHARD, text = "for the next 5 min." },
			[6] = { id = BOE, text = "for the next 2 hours" } })
		TT:Scan()
		assert.equal(2, #TT.rows)
		for _, r in ipairs(TT.rows) do assert.is_true(r.itemID ~= BOE) end
		-- The x on Shard's row: gone, and it stays gone after the next read.
		assert.equal(SHARD, f.lines[1].row.itemID)
		f.lines[1].hide:GetScript("OnClick")(f.lines[1].hide)
		assert.equal(1, #TT.rows)
		assert.equal(DEATHBRINGER, TT.rows[1].itemID)
		TT:Scan()
		assert.equal(1, #TT.rows)
		assert.is_true(f:IsShown())
		-- Five hours on, the raid's items are forgotten: nothing read, nothing shown.
		W.advance(TT.KEEP_FOR + 60)
		TT:Scan()
		assert.is_nil(next(SK.DB.tradeSeen))
		assert.is_nil(next(SK.DB.tradeHidden))
		assert.is_false(f:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("pure: keep and hidden", function()
		local TT = setup().TradeTimers
		local found = { { bag = 0, slot = 2, itemID = 1, left = 600 }, { bag = 0, slot = 3, itemID = 2, left = 300 } }
		assert.equal(2, #TT.Rows(found, 0, nil))
		assert.equal(1, #TT.Rows(found, 0, nil, { keep = { [1] = 1 } }))
		local rows = TT.Rows(found, 0, nil, { hidden = { ["0:3:2"] = 1 } })
		assert.same({ 1 }, { rows[1].itemID, rows[2] })
		-- An owed item shows even when it isn't one kept from the raid.
		local give = { { i = 2, g = "x" } }
		rows = TT.Rows(found, 0, give, { keep = {} })
		assert.equal(1, #rows)
		assert.equal(2, rows[1].itemID)
		-- Owed items in my bags without a timer have their own key.
		give = { { i = 9, g = "x", bag = true, at = 5 } }
		assert.equal("o:5:9", TT.Rows({}, 0, give)[1].key)
		assert.equal(0, #TT.Rows({}, 0, give, { hidden = { ["o:5:9"] = 1 } }))
	end)
end)

describe("v0.18.10 epic loot announced in raid chat", function()
	local sent
	before_each(function() sent = {} end)
	after_each(function()
		_G.C_PartyInfo = savedParty
		_G.C_ChatInfo.SendChatMessage = nil
	end)

	local function ready()
		local SK, W = setup()
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		inRaid(W)
		masterLooter()
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		return SK, W
	end

	it("gathers epics into one line; blues and other people's loot stay quiet", function()
		local SK, W = ready()
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC .. ".")
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. BLUE .. ".")
		W.fire("CHAT_MSG_LOOT", "Cat Nip receives loot: " .. EPIC .. ".")
		W.fire("CHAT_MSG_LOOT", "You receive item: " .. EPIC .. ".")
		assert.equal(0, #sent)
		W.advance(SK.LootMaster.GATHER + 1)
		assert.same({ { "RAID", "Looted to my bags: " .. EPIC .. ", " .. EPIC } }, sent)
		assert.equal(1, SK.LootMaster.stats.sent)
		assert.equal(0, #SK.errors)
	end)

	it("not without master loot, not in a party, not with the switch off", function()
		local SK, W = ready()
		SK.DB.settings.lootAnnounce = false
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC .. ".")
		W.advance(5)
		SK.DB.settings.lootAnnounce = true
		masterLooter(true)
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC .. ".")
		W.advance(5)
		assert.equal(0, #sent)
	end)

	it("the game blocking it says so once, and button lines still go out", function()
		local SK, W = ready()
		local C = SK.Compat
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC .. ".")
		W.advance(5)
		assert.equal(1, #sent)
		-- The game reports it blocked that automatic line.
		W.fire("ADDON_ACTION_BLOCKED", SK.ADDON_NAME, "C_ChatInfo.SendChatMessage()")
		assert.is_true(C.chat.autoBlocked)
		assert.is_false(C.chat.blocked)
		assert.is_true(printed(W, "Button lines still go out"))
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC .. ".")
		W.advance(5)
		assert.equal(1, #sent)
		assert.is_true(printed(W, "Couldn't post your epic loot"))
		local n = #W.prints
		W.fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC .. ".")
		W.advance(5)
		assert.equal(n, #W.prints) -- once a session
		-- A button line still goes out.
		assert.is_true(C.SendChat("Roll for Deathbringer", "RAID"))
		assert.equal(2, #sent)
	end)
end)

describe("v0.18.10 why chat lines are typed in", function()
	after_each(function() _G.C_ChatInfo.SendChatMessage, _G.UnitIsGroupLeader = nil, nil end)

	it("each refusal has a reason; Say tells it once and /sr debug shows it", function()
		local SK, W = setup()
		local C, LT = SK.Compat, SK.LootTab
		SK.DB.officer[ME] = true
		inRaid(W)
		local sent = {}
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		W.lockdown = true
		assert.is_false(C.SendChat("hello", "RAID"))
		assert.truthy(C.chat.lastWhy:find("lockdown", 1, true))
		LT:Say({ { "one" }, { "two" } })
		assert.equal(0, #sent)
		assert.equal(1, #LT.chatQueue) -- the first is in the chat box, one waits
		assert.equal(1, LT.typedIn)
		assert.is_true(printed(W, "Chat line typed in for you to press Enter: chat lockdown"))
		local n = #W.prints
		LT:Say({ { "three" } })
		assert.equal(n, #W.prints) -- same reason: not again
		W.lockdown = false
		assert.is_true(C.SendChat("hello", "RAID"))
		assert.is_nil(C.chat.lastWhy)
		SK.DB.settings.lootChatDirect = false
		LT:Say({ { "four" } })
		assert.is_true(printed(W, "Send chat lines is off"))
		local text = table.concat(SK.Commands.ReserveLines(), "\n")
		assert.truthy(text:find("Chat lines (v0.18.10)", 1, true))
		assert.truthy(text:find("Loot master tools (v0.18.10): switch on", 1, true))
		assert.equal(0, #SK.errors)
	end)

	it("Remind in raid chat goes out like the roll lines", function()
		local SK, W = setup()
		local LT = SK.LootTab
		inRaid(W)
		local sent = {}
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		LT.noReserve = { "Cat Nip" }
		LT:RemindRaid()
		assert.equal(1, #sent)
		assert.equal("RAID", sent[1][1])
	end)
end)

-- v0.18.11 (owner, 8 Dec: "it speeds it up by the loot master just taking
-- it all and then rolling it out as we're moving to the next boss").
describe("v0.18.11 Take all to my bags", function()
	local given
	after_each(function()
		_G.C_PartyInfo = savedParty
		_G.GetMasterLootCandidate, _G.GiveMasterLoot, _G.Menu, _G.LootFrame = nil, nil, nil, nil
	end)

	local function ready(blocked)
		local SK, W = setup()
		raidTonight(SK, W)
		inRaid(W)
		masterLooter()
		given = {}
		_G.GetMasterLootCandidate = function(_, i) local m = W.raid and W.raid[i]; return m and m.name end
		_G.GiveMasterLoot = function(slot, i)
			given[#given + 1] = { slot, i }
			if not blocked then table.remove(W.loot, slot) end
		end
		W.loot = { { itemID = DEATHBRINGER }, { itemID = SHARD }, { itemID = BOE, quality = 3 } }
		return SK, W
	end

	it("pure: last slot first", function()
		local HO = setup().Handout
		-- v0.18.25: a slot whose link can't be read is taken too (by slot).
		assert.same({ { slot = 3, itemID = 7 }, { slot = 2 }, { slot = 1, itemID = 5 } },
			HO.TakeAllPlan({ { slot = 1, itemID = 5 }, { slot = 3, itemID = 7 }, { slot = 2 } }))
	end)

	it("every item to me, last slot first, and it says how many", function()
		local SK, W = ready()
		assert.equal(3, SK.Handout:TakeAll())
		assert.same({ { 3, 1 }, { 2, 1 }, { 1, 1 } }, given) -- Pip is raid member 1
		assert.is_true(SK.DB.officer[ME]) -- turned on for Loot night and the trade timers
		W.advance(SK.Handout.TAKE_CHECK + 0.5)
		assert.is_true(printed(W, "Took 3 item(s) to your bags"))
		assert.equal(0, #SK.errors)
	end)

	it("says so when the game didn't move them", function()
		local SK, W = ready(true)
		SK.Handout:TakeAll()
		W.advance(SK.Handout.TAKE_CHECK + 0.5)
		assert.is_true(printed(W, "the game didn't let Short Royalty assign them"))
		assert.equal(1, SK.Handout.take.stayed)
	end)

	it("not the master looter: nothing given", function()
		local SK, W = ready()
		masterLooter(true)
		assert.equal(0, SK.Handout:TakeAll())
		assert.same({}, given)
		assert.is_true(printed(W, "not the master looter"))
	end)

	it("is in the game's master-loot popup for officers", function()
		local SK, W = ready()
		local cbs = {}
		_G.Menu = { ModifyMenu = function(tag, fn) cbs[tag] = fn; return {} end }
		_G.LootFrame = { selectedItemLink = EPIC, selectedSlot = 1 }
		SK.LootNight:OnLogin()
		local root = { items = {} }
		function root:CreateDivider() self.items[#self.items + 1] = { divider = true } end
		function root:CreateButton(text, onClick)
			local b = { text = text, onClick = onClick }
			function b:SetEnabled() end
			function b:SetTooltip() end
			self.items[#self.items + 1] = b
			return b
		end
		cbs.MENU_GROUP_LOOT(nil, root)
		local take = root.items[#root.items]
		assert.equal("Take all to my bags", take.text)
		take.onClick()
		assert.equal(3, #given)
		assert.equal(0, #W.loot)
	end)
end)
