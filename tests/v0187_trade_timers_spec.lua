-- v0.18.7 (owner, 7 Dec): "They're having to manually send the chat lines
-- too?", "I would really like the disenchant button even if people did
-- roll" (tests in v0170_handout_spec) and Gargul's trade timers: "a popup
-- that tracks when I got stuff in my bag and how much longer I can trade
-- it for".
local H = require("tests.helpers.load")

local ME
local BOB, CAT = "Player-1-B", "Player-1-C"
local DEATHBRINGER, SHARD, BOE = 17068, 17064, 18205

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

-- v0.18.10: the trade timers read the bags only as master looter in a raid.
local savedParty = _G.C_PartyInfo
local function masterLooter(off)
	_G.C_PartyInfo = setmetatable({ GetLootMethod = function() return off and 0 or 2, 0, nil end }, { __index = savedParty })
end

-- Bags: slot -> { id, text = the trade line or nil }.
local function stubBags(bags)
	_G.C_Container = {
		GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end,
		GetContainerItemID = function(bag, slot) return bag == 0 and bags[slot] and bags[slot].id or nil end,
		PickupContainerItem = function() end,
	}
	_G.C_TooltipInfo = { GetBagItem = function(bag, slot)
		local b = bag == 0 and bags[slot]
		if not b then return nil end
		local lines = { { type = 0, leftText = "Item" } }
		if b.text then lines[2] = { type = 36, leftText = b.text } end
		return { lines = lines }
	end }
end

describe("v0.18.7 trade timers", function()
	after_each(function() _G.C_PartyInfo = savedParty end)
	after_each(function() _G.C_Container, _G.C_TooltipInfo, _G.InitiateTrade, _G.CheckInteractDistance = nil, nil, nil, nil end)

	it("pure: reading the game's time, the words, the rows", function()
		local SK = setup()
		local P, TT = SK.Compat.ParseTradeTime, SK.TradeTimers
		assert.equal(3600 + 52 * 60,
			P("You may trade this item with players that were also eligible to loot this item for the next 1 hour 52 min."))
		assert.equal(3600 + 52 * 60, P("for the next 1 hr 52 mins."))
		assert.equal(45 * 60, P("for the next 45 minutes."))
		assert.equal(30, P("30 sec"))
		assert.is_nil(P("for a while"))
		assert.is_nil(P(nil))
		assert.equal("1 h 52 min", TT.TimeText(3600 + 52 * 60 + 10))
		assert.equal("9 min", TT.TimeText(9 * 60))
		assert.equal("under 1 min", TT.TimeText(20))
		assert.equal("no time limit", TT.TimeText(nil))
		local owedBag = { i = BOE, g = CAT, bag = true }
		local give = { { i = DEATHBRINGER, g = BOB, done = "ml" }, { i = DEATHBRINGER, g = CAT }, owedBag }
		local rows = TT.Rows({ { itemID = SHARD, left = 3000 }, { itemID = DEATHBRINGER, left = 600 }, { itemID = 99, left = 100 } }, 200, give)
		assert.same({ DEATHBRINGER, SHARD, BOE }, { rows[1].itemID, rows[2].itemID, rows[3].itemID })
		assert.equal(400, rows[1].left)
		assert.equal(give[2], rows[1].entry) -- the owed one, not the one given
		assert.is_nil(rows[2].entry)
		assert.equal(owedBag, rows[3].entry)
		assert.is_nil(rows[3].left)
		assert.equal(3, #rows) -- item 99's time ran out
		assert.equal(TT.Key(rows), TT.Key({ rows[3], rows[1], rows[2] }))
	end)

	it("reads the bags: only items with the trade line, with their time", function()
		local SK = setup()
		stubBags({ [2] = { id = DEATHBRINGER, text = "… for the next 1 hour 10 min." }, [3] = { id = SHARD },
			[5] = { id = BOE, text = "odd words" } })
		local found = SK.Compat.BagTradeTimes()
		assert.equal(2, #found)
		assert.same({ 0, 2, DEATHBRINGER, 4200 }, { found[1].bag, found[1].slot, found[1].itemID, found[1].left })
		assert.same({ BOE }, { found[2].itemID, found[2].left })
		_G.C_TooltipInfo = nil
		local none, why = SK.Compat.BagTradeTimes()
		assert.same({}, none)
		assert.equal("no tooltip API", why)
	end)

	it("the window: shortest first, who it's for, click opens the trade; x hides it until something new", function()
		local SK, W = setup()
		local TT, LN = SK.TradeTimers, SK.LootNight
		SK.DB.officer[ME] = true
		local id = raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		masterLooter()
		local night = LN:Night(id, true)
		local owed = SK.Handout:Owe(night, DEATHBRINGER, CAT, "win")
		stubBags({ [2] = { id = DEATHBRINGER, text = "for the next 1 hour 52 min." }, [4] = { id = SHARD, text = "for the next 9 min." } })
		local trades = {}
		_G.InitiateTrade = function(u) trades[#trades + 1] = u end
		_G.CheckInteractDistance = function() return true end
		TT:Scan()
		local f = TT.box
		assert.is_true(f:IsShown())
		assert.equal(SHARD, f.lines[1].row.itemID)
		assert.truthy(f.lines[1].time:GetText():find("9 min", 1, true))
		assert.equal("not handed out", f.lines[1].who:GetText())
		assert.equal("for Cat Nip", f.lines[2].who:GetText())
		-- Every row fits: item, who and time side by side inside the box.
		for i = 1, 2 do
			local b = f.lines[i]
			local need = SK.Widgets.TextWidth(b.item) + SK.Theme.SPACE.s + SK.Widgets.TextWidth(b.who) +
				SK.Theme.SPACE.l + SK.Widgets.TextWidth(b.time) + SK.Theme.SPACE.m * 2
			assert.is_true(need <= f:GetWidth(), "row " .. i .. " needs " .. need .. ", box " .. f:GetWidth())
		end
		f.lines[2]:GetScript("OnClick")(f.lines[2])
		assert.same({ "raid2" }, trades)
		-- Time passes before the next scan: the times count down.
		W.advance(50)
		TT:Update()
		assert.truthy(f.lines[1].time:GetText():find("8 min", 1, true))
		-- The x: hidden, and stays hidden for the same items.
		TT:Dismiss()
		assert.is_false(f:IsShown())
		TT:Scan()
		assert.is_false(f:IsShown())
		-- Something new in the bags: it's back.
		stubBags({ [2] = { id = DEATHBRINGER, text = "for the next 1 hour 47 min." }, [4] = { id = SHARD, text = "4 min" },
			[6] = { id = BOE, text = "for the next 2 hours" } })
		TT:Scan()
		assert.is_true(f:IsShown())
		-- Traded away: nothing to list, it closes.
		owed.done = "trade"
		stubBags({})
		TT:Scan()
		assert.is_false(f:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("members, or the switch off: never shown", function()
		local SK = setup({ rank = "Member", rankIndex = 4 })
		stubBags({ [2] = { id = DEATHBRINGER, text = "for the next 1 hour" } })
		SK.TradeTimers:Scan()
		assert.is_falsy(SK.TradeTimers.box and SK.TradeTimers.box:IsShown())
		local SK2, W2 = setup()
		SK2.DB.officer[ME] = true
		W2.raid = { { name = "Pip", guid = ME } }
		masterLooter()
		SK2.DB.settings.lootMaster = false
		SK2.TradeTimers:Scan()
		assert.is_falsy(SK2.TradeTimers.box and SK2.TradeTimers.box:IsShown())
		SK2.DB.settings.lootMaster = true
		SK2.TradeTimers:Scan()
		assert.is_true(SK2.TradeTimers.box:IsShown())
	end)
end)

describe("v0.18.7 one press sends every chat line", function()
	after_each(function() _G.C_ChatInfo.SendChatMessage, _G.UnitIsGroupLeader = nil, nil end)

	it("Post results sends all its lines at once; if the game blocks one, it and the rest wait", function()
		local SK, W = setup()
		local LT, LN = SK.LootTab, SK.LootNight
		SK.DB.officer[ME] = true
		local id = raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT } }
		local sent = {}
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		_G.UnitIsGroupLeader = function(u) return u == "player" end
		LT:Show("night")
		LN:AddItem(id, DEATHBRINGER)
		LT:Refresh()
		LT:StartStop()
		assert.equal(2, #sent) -- raid warning + who reserved it, one press
		assert.equal(0, #(LT.chatQueue or {}))
		-- The game blocks the second line: it and the third wait for the button.
		sent = {}
		local n = 0
		_G.C_ChatInfo.SendChatMessage = function(text, kind)
			n = n + 1
			if n == 2 then W.fire("ADDON_ACTION_BLOCKED", SK.ADDON_NAME, "C_ChatInfo.SendChatMessage()") return end
			sent[#sent + 1] = { kind, text }
		end
		LT:Say({ { "one" }, { "two" }, { "three" } })
		assert.same({ { "RAID", "one" } }, sent)
		assert.same({ "/ra three" }, LT.chatQueue)
		assert.same({ "open", "/ra two" }, W.chat[#W.chat])
		SK.Compat.chat.blocked = false
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.8 trade time in /sr debug", function()
	it("shows the game's own words and what we read", function()
		local SK = setup()
		local P = SK.Compat.ParseTradeTime
		-- The UBRS night: "|4" read as 4 hours, the real hours skipped.
		assert.equal(3 * 3600 + 53 * 60, P("for the next 3 |4hour:hours; 53 |4min:mins;."))
		assert.equal(3600 + 36 * 60, P("for the next 1 |4hour:hours; 36 min"))
		assert.equal(53 * 60, P("for the next 53 |4minute:minutes;"))
		assert.equal(2 * 3600, P("|cffffffffnext 2 |4hr:hrs;|r"))
		assert.equal(3600 + 52 * 60, P("1h 52m"))
		assert.equal("3 hours 53 mins.", SK.Compat.PlainText("3 |4hour:hours; 53 |4min:mins;."))
		SK.Compat.lastTradeText = "You may trade this item with players that were also eligible to loot this item for the next 3 hours 53 min."
		local text = table.concat(SK.Commands.ReserveLines(), "\n")
		assert.truthy(text:find("for the next 3 hours 53 min", 1, true))
		assert.truthy(text:find("read as 3 h 53 min", 1, true))
	end)
end)
