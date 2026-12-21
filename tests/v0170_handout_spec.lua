-- v0.17.0 (not released), steps 2 and 3 of the officers' Gargul plan
-- (owner, 3 Dec: "Can you build it all please."): the raiders' roll window
-- (LR on the raid channel, inside instances too) and handing loot out
-- (master loot when the game allows it, else the trade helper; the
-- disenchanter; loot rules).
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN = "Player-1-B", "Player-1-C", "Player-1-D"
local DEATHBRINGER, SHARD, LINEN = 17068, 17064, 2589

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function raidTonight(SK, W)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

local RAID = function()
	return { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT },
		{ name = "Dan Dee", guid = DAN } }
end

-- The game calls the hand-out uses, recorded.
local calls
local function stubGame(W, opts)
	calls = { rolls = {}, given = {}, trades = {}, putIn = {}, whispers = {}, chat = {} }
	opts = opts or {}
	_G.C_PartyInfo = { GetLootMethod = function()
		if opts.master then return 2, nil, 1 end
		return 3
	end }
	_G.UnitIsUnit = function(a, b) return a == "raid1" and b == "player" end
	_G.GetMasterLootCandidate = function(_, i) local m = W.raid and W.raid[i]; return m and m.name end
	_G.GiveMasterLoot = function(slot, i) calls.given[#calls.given + 1] = { slot, i } end
	_G.RandomRoll = function(lo, hi) calls.rolls[#calls.rolls + 1] = { lo, hi } end
	_G.CheckInteractDistance = function() return opts.inRange ~= false end
	_G.InitiateTrade = function(u) calls.trades[#calls.trades + 1] = u end
	_G.C_Container = {
		GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end,
		GetContainerItemID = function(bag, slot) return bag == 0 and opts.bagSlots and opts.bagSlots[slot] or nil end,
		PickupContainerItem = function(bag, slot) calls.putIn[#calls.putIn + 1] = { bag, slot } end,
	}
	_G.ClickTradeButton = function(n) calls.putIn[#calls.putIn].n = n end
	_G.C_ChatInfo.SendChatMessage = function(text, kind, _, target)
		if kind == "WHISPER" then calls.whispers[#calls.whispers + 1] = { target, text }
		else calls.chat[#calls.chat + 1] = { kind, text } end
	end
	_G.UnitIsGroupLeader = function(u) return u == "player" end
end
local function unstub()
	_G.C_PartyInfo, _G.UnitIsUnit, _G.GetMasterLootCandidate, _G.GiveMasterLoot, _G.RandomRoll = nil, nil, nil, nil, nil
	_G.CheckInteractDistance, _G.InitiateTrade, _G.C_Container, _G.ClickTradeButton = nil, nil, nil, nil
	_G.C_ChatInfo.SendChatMessage, _G.UnitIsGroupLeader = nil, nil
end

describe("v0.17.0 roll window message (LR)", function()
	local SK, W, RO
	before_each(function()
		SK, W = setup()
		RO = SK.RollSync
	end)

	it("checks every field, and only sends from a group, out of combat and chat lockdown", function()
		local good = { e = "x:1", i = SHARD, d = 10, n = 5 }
		assert.is_true((RO.Valid(good)))
		local function with(k, v)
			local t = { e = "x:1", i = SHARD, d = 10, n = 5 }
			t[k] = v
			return RO.Valid(t)
		end
		assert.is_false((with("e", "")))
		assert.is_false((with("e", "a|cff")))
		assert.is_false((with("e", string.rep("a", 81))))
		assert.is_false((with("i", 0)))
		assert.is_false((with("d", 4)))
		assert.is_false((with("d", 61)))
		assert.is_false((with("d", 10.5)))
		assert.is_false((with("n", 0)))
		assert.is_false((with("x", "yes")))
		assert.is_true((with("x", true)))
		assert.same({ nil, "in combat" }, { RO.Dist({ inCombat = true, group = "raid" }) })
		assert.same({ nil, "chat lockdown" }, { RO.Dist({ lockdown = true, group = "raid" }) })
		assert.equal("RAID", RO.Dist({ group = "raid" }))
		assert.equal("PARTY", RO.Dist({ group = "party" }))
		assert.same({ nil, "not in a group" }, { RO.Dist({ group = "none" }) })
		assert.equal(1000, RO.NextN(0, 1000))
		assert.equal(1001, RO.NextN(1000, 1000))
	end)

	it("an officer's Start reaches the raid inside an instance; Stop closes it", function()
		H.loadUI(SK)
		local id = raidTonight(SK, W)
		SK.DB.officer[ME] = true
		W.raid = RAID()
		W.instance = "raid" -- every other message waits here
		local sent = H.captureSends(SK)
		SK.LootNight:AddItem(id, DEATHBRINGER)
		SK.LootTab:Show("night")
		SK.MainFrame:Open("loot")
		SK.LootTab:StartStop()
		assert.equal(1, #sent)
		assert.equal("RAID", sent[1].dist)
		assert.equal("ALERT", sent[1].prio)
		assert.same({ "LR", id, DEATHBRINGER, 10 }, { sent[1].msg.t, sent[1].msg.e, sent[1].msg.i, sent[1].msg.d })
		SK.LootTab:StartStop() -- Stop
		assert.equal(2, #sent)
		assert.is_true(sent[2].msg.x)
		assert.equal(sent[1].msg.n, sent[2].msg.n)
		-- In combat: not sent (the roll-out itself still runs).
		W.combat = true
		SK.LootTab:StartStop()
		assert.equal(2, #sent)
		assert.equal("in combat", RO.lastRefused)
		assert.equal(0, #SK.errors)
	end)

	it("raiders get the bar: the item, their reserve, MS / OS / Pass, a countdown", function()
		H.loadUI(SK)
		stubGame(W)
		local id = raidTonight(SK, W)
		W.raid = RAID()
		W.instance = "raid"
		local R = SK.Reserves
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(R:Get(), { e = id, g = ME, i = { DEATHBRINGER }, u = W.now }, ctx))
		assert.is_truthy(R:Adjust(ME, DEATHBRINGER, 30, "seed"))
		local function deliver(fields, from, sender, dist)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LR", fields, from), dist or "RAID", sender)
		end
		deliver({ e = id, i = DEATHBRINGER, d = 10, n = 100 }, BOB, "Bob Stout")
		local Bar = SK.RollBar
		assert.is_truthy(Bar.info)
		assert.is_true(Bar.box:IsShown())
		assert.equal("Reserved: +30 points on MS.", Bar.box.text:GetText())
		assert.equal("10 s left", Bar.box.left:GetText())
		W.advance(4)
		assert.equal("6 s left", Bar.box.left:GetText())
		Bar:Roll("OS")
		assert.same({ { 1, 99 } }, calls.rolls)
		assert.is_nil(Bar.info)
		-- The next roll-out: MS = /roll 1-100.
		deliver({ e = id, i = SHARD, d = 10, n = 101 }, BOB, "Bob Stout")
		assert.equal("Not reserved: roll MS or OS.", Bar.box.text:GetText())
		Bar:Roll("MS")
		assert.same({ 1, 100 }, calls.rolls[2])
		-- Stop from the officer closes it; time running out too.
		deliver({ e = id, i = SHARD, d = 10, n = 102 }, BOB, "Bob Stout")
		deliver({ e = id, i = SHARD, d = 10, n = 102, x = true }, BOB, "Bob Stout")
		assert.is_nil(Bar.info)
		deliver({ e = id, i = SHARD, d = 5, n = 103 }, BOB, "Bob Stout")
		W.advance(6)
		assert.is_nil(Bar.info)
		-- Pass rolls nothing.
		deliver({ e = id, i = SHARD, d = 5, n = 104 }, BOB, "Bob Stout")
		Bar:Roll("pass")
		assert.equal(2, #calls.rolls)
		-- Setting off: no bar.
		SK.DB.settings.rollBar = false
		deliver({ e = id, i = SHARD, d = 5, n = 105 }, BOB, "Bob Stout")
		assert.is_nil(Bar.info)
		unstub()
		assert.equal(0, #SK.errors)
	end)

	it("refuses members, officers outside the group, old numbers and other channels", function()
		H.loadUI(SK)
		W.raid = RAID()
		local function deliver(fields, from, sender, dist)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LR", fields, from), dist or "RAID", sender)
		end
		deliver({ e = "a:1", i = SHARD, d = 10, n = 50 }, CAT, "Cat Nip")
		assert.equal("not from an officer", RO.lastReject)
		assert.is_nil(SK.RollBar.info)
		W.raid = { { name = "Pip", guid = ME } }
		deliver({ e = "a:1", i = SHARD, d = 10, n = 50 }, BOB, "Bob Stout")
		assert.equal("not in your group", RO.lastReject)
		W.raid = RAID()
		deliver({ e = "a:1", i = SHARD, d = 10, n = 50 }, BOB, "Bob Stout")
		assert.is_truthy(SK.RollBar.info)
		SK.RollBar:HideBar()
		deliver({ e = "a:1", i = SHARD, d = 10, n = 49 }, BOB, "Bob Stout")
		assert.equal("old", RO.lastReject)
		assert.is_nil(SK.RollBar.info)
		-- LR on the guild channel does nothing; nothing else is read on RAID.
		deliver({ e = "a:1", i = SHARD, d = 10, n = 60 }, BOB, "Bob Stout", "GUILD")
		assert.is_nil(SK.RollBar.info)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LE", { l = {} }, BOB), "RAID", "Bob Stout")
		assert.equal("not allowed on RAID", SK.Sync.lastReject)
		assert.equal(0, SK.ReserveSync.stats.gotLE)
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.17.0 hand-out rules (pure)", function()
	local HO
	before_each(function() HO = setup().Handout end)

	it("item rules beat quality rules; off or 'roll' means roll it out", function()
		local rules = { on = true, low = "rr", high = "roll", items = { [SHARD] = "me" } }
		assert.equal("rr", HO.RuleFor(rules, LINEN, 2))
		assert.is_nil(HO.RuleFor(rules, DEATHBRINGER, 4))
		assert.equal("me", HO.RuleFor(rules, SHARD, 4))
		rules.on = false
		assert.is_nil(HO.RuleFor(rules, SHARD, 4))
	end)

	it("finds candidates by name, round robin wraps, the disenchanter must be picked", function()
		local cands = { { index = 1, name = "Pip" }, { index = 2, name = "Bob Stout" }, { index = 3, name = "Cat Nip" },
			{ index = 4, name = "Cat Purr" } }
		assert.equal(2, HO.MatchCandidate(cands, "bob stout").index)
		assert.equal(2, HO.MatchCandidate(cands, "Bob").index)
		assert.is_nil(HO.MatchCandidate(cands, "Cat")) -- two Cats
		assert.equal("Bob Stout", HO.NextRR(cands, nil).name)
		assert.equal("Cat Nip", HO.NextRR(cands, "Bob Stout").name)
		assert.equal("Bob Stout", HO.NextRR(cands, "Pip").name)
		local ctx = { cands = cands, me = "Pip", nameOf = function(g) return g == CAT and "Cat Nip" or nil end }
		assert.equal(1, HO.Recipient("me", ctx).index)
		assert.equal(3, HO.Recipient(CAT, ctx).index)
		assert.same({ nil, "no disenchanter picked yet" }, { HO.Recipient("de", ctx) })
		assert.same({ nil, "not someone who can take this loot" }, { HO.Recipient(DAN, ctx) })
	end)

	it("disenchanters: Enchanting first by skill, then names", function()
		local profiles = { [CAT] = { profs = { [333] = { rank = 120 } } }, [DAN] = { profs = { [333] = { rank = 225 } } } }
		local list = HO.Disenchanters({ { guid = ME, name = "Pip" }, { guid = CAT, name = "Cat Nip" }, { guid = DAN, name = "Dan Dee" },
			{ guid = BOB, name = "Bob Stout" } }, function(g) return profiles[g] end)
		assert.same({ DAN, CAT, BOB, ME }, { list[1].guid, list[2].guid, list[3].guid, list[4].guid })
		assert.equal(225, list[1].skill)
	end)

	it("a trade holds at most 6 of their items; items that left the bags are done", function()
		local night = { give = {} }
		for n = 1, 8 do night.give[n] = { i = SHARD, g = CAT } end
		night.give[9] = { i = SHARD, g = DAN }
		assert.equal(6, #HO.ForTrade(night, CAT))
		local offered = { items = { { entry = night.give[1], i = SHARD, before = 3 }, { entry = night.give[2], i = SHARD, before = 3 } } }
		assert.equal(1, HO.Settle(offered, function() return 2 end)) -- only one left the bags
		assert.equal("trade", night.give[1].done)
		assert.is_nil(night.give[2].done)
		assert.equal(8, #HO.Owed(night))
	end)
end)

describe("v0.17.0 handing loot out (Loot night)", function()
	local SK, W, R, LN, LT, HO, id
	before_each(function()
		SK, W = setup()
		R, LN, HO = SK.Reserves, SK.LootNight, SK.Handout
		H.loadUI(SK)
		LT = SK.LootTab
		id = raidTonight(SK, W)
		SK.DB.officer[ME] = true
		W.raid = RAID()
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(R:Get(), { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now }, ctx))
		SK.LootTab:Show("night")
		SK.MainFrame:Open("loot")
	end)
	after_each(unstub)

	local function rollFor(item)
		LN:AddItem(id, item)
		LT:Refresh()
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 90 (1-100)")
		LT:Refresh()
	end

	it("master loot: Award gives the item from the open loot window", function()
		stubGame(W, { master = true })
		W.loot = { { itemID = LINEN, quality = 1 }, { itemID = DEATHBRINGER, quality = 4 } }
		rollFor(DEATHBRINGER)
		assert.equal(CAT, LT.winner)
		LT:Award()
		assert.same({ { 2, 3 } }, calls.given) -- slot 2, Cat is candidate 3
		local night = LN:Night(id)
		assert.equal("ml", night.give[1].done)
		assert.equal(0, #HO.Owed(night))
		assert.equal(0, #SK.errors)
	end)

	it("no master loot: still to hand out; Give whispers when out of range, else opens a trade", function()
		stubGame(W, { inRange = false, bagSlots = { [3] = DEATHBRINGER } })
		rollFor(DEATHBRINGER)
		LT:Award()
		local night = LN:Night(id)
		assert.equal(1, #HO.Owed(night))
		assert.equal(0, #calls.given)
		LT:Refresh()
		assert.equal("HAND OUT (1)", LT.handBtn.label:GetText())
		LT.giveMode = true
		LT:Refresh()
		assert.equal("BACK TO ROLLS", LT.handBtn.label:GetText()) -- v0.18.7
		assert.equal(night.give[1], LT.giveSel)
		assert.equal("TRADE", LT.giveGo.label:GetText())
		LT:GiveSelected()
		assert.same({ "Cat Nip", "I tried to trade you [Deathbringer], but it didn't work. Open a trade with me for it as soon as you can." },
			calls.whispers[1])
		_G.CheckInteractDistance = function() return true end
		LT:GiveSelected()
		assert.same({ "raid3" }, calls.trades)
		-- The trade opens: Cat's item goes in; the officer presses Trade.
		local realGUID = _G.UnitGUID
		_G.UnitGUID = function(u) if u == "NPC" then return CAT end return realGUID(u) end
		W.bags[DEATHBRINGER] = 1
		W.fire("TRADE_SHOW")
		assert.same({ 0, 3, n = 1 }, calls.putIn[1])
		W.bags[DEATHBRINGER] = 0
		W.fire("TRADE_CLOSED")
		W.advance(1)
		assert.equal("trade", night.give[1].done)
		_G.UnitGUID = realGUID
		-- Someone else's trade: nothing goes in.
		W.fire("TRADE_SHOW")
		assert.equal(1, #calls.putIn)
		assert.equal(0, #SK.errors)
	end)

	it("Disenchant: asks for the disenchanter once, then sends items there without a win", function()
		stubGame(W)
		SK.DBM:Guild().profiles[DAN] = { profs = { [333] = { rank = 225 } } }
		rollFor(SHARD) -- v0.18.7: even after someone rolled
		local items = LT:DisenchanterItems()
		assert.equal("Dan Dee (Enchanting 225)", items[2].text)
		local before = SK.Count(R:Get().ledger)
		-- v0.18.7: no disenchanter yet: asked right there, then it goes.
		LT:Disenchant()
		assert.is_falsy(LT.giveMode)
		assert.is_true(LT.dePick:IsShown())
		LT.dePick:Run("Dan Dee (Enchanting 225)")
		local night = LN:Night(id)
		assert.equal(DAN, night.de)
		assert.same({ "RAID", "[Shard of the Scale] goes to Dan Dee to disenchant." }, calls.chat[#calls.chat])
		assert.equal("de", night.give[1].k)
		assert.equal(DAN, night.give[1].g)
		assert.equal(before, SK.Count(R:Get().ledger)) -- no win: nobody's points change
		LT:MarkGiven()
		assert.equal(0, #SK.errors)
	end)

	it("loot rules under master loot; never a reserved item; item rules from the page", function()
		stubGame(W, { master = true })
		local night = LN:Night(id, true)
		HO:SetDisenchanter(night, DAN)
		LT.giveMode = true
		LT:Refresh()
		LT.rulesSwitch:GetScript("OnClick")(LT.rulesSwitch)
		assert.is_true(HO.Rules().on)
		LT.lowMenu:Choose("rr")
		LT.highMenu:Choose("de")
		LT.ruleText = "|cffa335ee|Hitem:" .. SHARD .. "::::|h[Shard]|h|r"
		LT.ruleTo = "me"
		LT:AddRule()
		assert.equal("me", HO.Rules().items[SHARD])
		W.loot = { { itemID = LINEN, quality = 2 }, { itemID = SHARD, quality = 4 }, { itemID = DEATHBRINGER, quality = 4 },
			{ itemID = 17067, quality = 4 } }
		W.fire("LOOT_OPENED")
		-- Linen: round robin, first by name = Bob (2); Shard: me (1); Deathbringer: Cat reserved it, left;
		-- the last epic: the disenchanter (Dan, 4).
		assert.same({ { 1, 2 }, { 2, 1 }, { 4, 4 } }, calls.given)
		assert.equal(3, #night.give)
		assert.equal(0, #HO.Owed(night))
		LT:Refresh()
		LT.ruleList.opts.onClick({ item = SHARD }, "RightButton")
		assert.is_nil(HO.Rules().items[SHARD])
		-- Not the master looter: rules do nothing.
		_G.C_PartyInfo.GetLootMethod = function() return 3 end
		W.fire("LOOT_OPENED")
		assert.equal(3, #calls.given)
		assert.equal(0, #SK.errors)
	end)
end)

-- v0.18.7 (owner, 7 Dec: "the items should also go into the master looters
-- bags for them to then be traded to the players. Obviously this shouldn't
-- happen for BoP items.")
describe("v0.18.7 master loot: tradeable items to my bags, then a trade", function()
	local SK, W, LN, LT, HO, id
	before_each(function()
		SK, W = setup()
		LN, HO = SK.LootNight, SK.Handout
		H.loadUI(SK)
		LT = SK.LootTab
		id = raidTonight(SK, W)
		SK.DB.officer[ME] = true
		W.raid = RAID()
		SK.LootTab:Show("night")
		SK.MainFrame:Open("loot")
		W.itemCached[DEATHBRINGER] = true
		W.itemNames[DEATHBRINGER] = "Deathbringer"
	end)
	after_each(function() unstub(); W.itemBind = nil end)

	local function award()
		LN:AddItem(id, DEATHBRINGER)
		LT:Refresh()
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 90 (1-100)")
		LT:Refresh()
		LT:Award()
		return LN:Night(id)
	end

	it("pure: only bindings we know trade", function()
		for _, b in ipairs({ 0, 2, 3 }) do assert.is_true(HO.ViaBags(b)) end
		for _, b in ipairs({ 1, 4, 7, 8, 9 }) do assert.is_false(HO.ViaBags(b)) end
		assert.is_false(HO.ViaBags(nil))
		-- v0.18.48: inside a raid, bind on pickup trades for 4 hours, and an
		-- item the game hasn't described yet goes to the bags too.
		for _, b in ipairs({ 0, 1, 2, 3 }) do assert.is_true(HO.ViaBags(b, true)) end
		assert.is_true(HO.ViaBags(nil, true))
		for _, b in ipairs({ 4, 7, 8, 9 }) do assert.is_false(HO.ViaBags(b, true)) end
	end)

	it("v0.18.48: inside a raid, bind on pickup loots to me for the trade", function()
		stubGame(W, { master = true, bagSlots = { [5] = DEATHBRINGER } })
		W.instance = "raid"
		W.itemBind = { [DEATHBRINGER] = 1 }
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		local night = award()
		assert.same({ { 1, 1 } }, calls.given) -- to me (Pip), not to Cat
		assert.is_true(night.give[1].bag)
		assert.is_nil(night.give[1].done)
		W.loot = {}
		HO:Give(night, night.give[1])
		assert.same({ "raid3" }, calls.trades)
		-- A quest item still goes straight to the winner.
		W.itemBind = { [DEATHBRINGER] = 4 }
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		calls.given = {}
		assert.equal("ml", award().give[2].done)
		assert.same({ { 1, 3 } }, calls.given)
		W.instance = nil
		assert.equal(0, #SK.errors)
	end)

	it("bind on equip: Award loots it to me; the trade with the winner puts it in", function()
		stubGame(W, { master = true, bagSlots = { [5] = DEATHBRINGER } })
		W.itemBind = { [DEATHBRINGER] = 2 }
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		local night = award()
		assert.same({ { 1, 1 } }, calls.given) -- slot 1 to candidate 1 = me (Pip)
		local e = night.give[1]
		assert.is_true(e.bag)
		assert.is_nil(e.done)
		assert.equal(1, #HO.Owed(night))
		assert.truthy(HO.last:find("in your bags", 1, true))
		-- The loot window is closed now: Give opens a trade with Cat.
		W.loot = {}
		HO:Give(night, e)
		assert.equal(1, #calls.given)
		assert.same({ "raid3" }, calls.trades)
		assert.equal(0, #SK.errors)
	end)

	it("outside a raid, bind on pickup or not known: straight to the winner as before", function()
		stubGame(W, { master = true })
		W.itemBind = { [DEATHBRINGER] = 1 }
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		local night = award()
		assert.same({ { 1, 3 } }, calls.given)
		assert.equal("ml", night.give[1].done)
		assert.is_nil(night.give[1].bag)
		assert.is_nil(SK.Compat.ItemBind(LINEN)) -- not cached: unknown
		assert.equal(0, #SK.errors)
	end)
end)

-- v0.18.12 (owner's Gargul screenshot, 8 Dec: "auto-open a trade window,
-- and … send that whisper", "then get the auto-message 'I gave X to Y'").
describe("v0.18.12 Award opens the trade, whispers, says who got it", function()
	local SK, W, LN, LT, HO, id
	before_each(function()
		SK, W = setup()
		LN, HO = SK.LootNight, SK.Handout
		H.loadUI(SK)
		LT = SK.LootTab
		id = raidTonight(SK, W)
		SK.DB.officer[ME] = true
		W.raid = RAID()
		SK.LootTab:Show("night")
		SK.MainFrame:Open("loot")
	end)
	after_each(unstub)

	local function rollFor(item)
		LN:AddItem(id, item)
		LT:Refresh()
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 90 (1-100)")
		LT:Refresh()
	end

	it("item in my bags (Take all): Award opens the trade; it finishes: 'I gave … to Cat Nip.'", function()
		stubGame(W, { bagSlots = { [3] = DEATHBRINGER } })
		W.bags[DEATHBRINGER] = 1
		rollFor(DEATHBRINGER)
		LT:Award()
		assert.same({ "raid3" }, calls.trades)
		local realGUID = _G.UnitGUID
		_G.UnitGUID = function(u) if u == "NPC" then return CAT end return realGUID(u) end
		W.fire("TRADE_SHOW")
		W.advance(HO.TRADE_WAIT + 1)
		assert.same({}, calls.whispers) -- the trade opened: no whisper
		W.bags[DEATHBRINGER] = 0
		W.fire("TRADE_CLOSED")
		W.advance(HO.SETTLE_DELAY + 0.5)
		_G.UnitGUID = realGUID
		assert.equal("trade", LN:Night(id).give[1].done)
		local last = calls.chat[#calls.chat]
		assert.same({ "RAID", "I gave [Deathbringer] to Cat Nip." }, last)
		assert.equal(0, #SK.errors)
	end)

	it("no trade window within a few seconds: the whisper", function()
		stubGame(W, { bagSlots = { [3] = DEATHBRINGER } })
		W.bags[DEATHBRINGER] = 1
		rollFor(DEATHBRINGER)
		LT:Award()
		assert.same({ "raid3" }, calls.trades)
		assert.same({}, calls.whispers)
		W.advance(HO.TRADE_WAIT + 1)
		assert.same({ "Cat Nip", "I tried to trade you [Deathbringer], but it didn't work. Open a trade with me for it as soon as you can." },
			calls.whispers[1])
	end)

	it("master loot from the window: 'I gave' at once; switch off: quiet", function()
		stubGame(W, { master = true })
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		rollFor(DEATHBRINGER)
		LT:Award()
		assert.same({ "RAID", "I gave [Deathbringer] to Cat Nip." }, calls.chat[#calls.chat])
		local n = #calls.chat
		SK.DB.settings.lootAnnounce = false
		HO:AnnounceGiven({ { i = DEATHBRINGER, g = CAT, k = "win" } }, true)
		assert.equal(n, #calls.chat)
		SK.DB.settings.lootAnnounce = true
		HO:AnnounceGiven({ { i = LINEN, g = CAT, k = "rule" } }, true) -- loot rules stay quiet
		assert.equal(n, #calls.chat)
	end)

	it("I won it myself, already in my bags: done, no trade", function()
		stubGame(W, { bagSlots = { [3] = DEATHBRINGER } })
		LN:AddItem(id, DEATHBRINGER)
		LT:Refresh()
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 99 (1-100)")
		LT:Refresh()
		assert.equal(ME, LT.winner)
		LT:Award()
		assert.same({}, calls.trades)
		assert.equal("hand", LN:Night(id).give[1].done)
	end)
end)

describe("v0.18.16 loot to myself: never a trade or a whisper", function()
	local SK, W, LN, HO, id
	before_each(function()
		SK, W = setup()
		LN, HO = SK.LootNight, SK.Handout
		H.loadUI(SK)
		id = raidTonight(SK, W)
		SK.DB.officer[ME] = true
		W.raid = RAID()
	end)
	after_each(unstub)

	it("knows me by GUID", function()
		assert.is_true(HO.IsMe(ME, ME))
		assert.is_false(HO.IsMe(CAT, ME))
		assert.is_false(HO.IsMe(nil, nil))
		assert.is_false(HO.IsMe("", ""))
	end)

	it("Give for my own win (in my bags, out of range or not): marked given, nothing sent", function()
		for _, inRange in ipairs({ true, false }) do
			stubGame(W, { bagSlots = { [3] = DEATHBRINGER }, inRange = inRange })
			local night = LN:Night(id, true)
			local e = HO:Owe(night, DEATHBRINGER, ME, "win")
			local said = HO:Give(night, e)
			assert.same({}, calls.trades)
			assert.same({}, calls.whispers)
			assert.equal("hand", e.done)
			assert.is_truthy(said:find("already in your bags", 1, true))
			W.advance(HO.TRADE_WAIT + 1)
			assert.same({}, calls.whispers)
		end
	end)

	it("I'm tonight's disenchanter: Disenchant doesn't trade me", function()
		stubGame(W, { bagSlots = { [3] = DEATHBRINGER } })
		local night = LN:Night(id, true)
		night.de = ME
		local e = HO:Disenchant(night, DEATHBRINGER)
		assert.same({}, calls.trades)
		assert.same({}, calls.whispers)
		assert.equal("hand", e.done)
	end)

	it("master loot with the window open: straight to me, not 'to my bags, then a trade'", function()
		stubGame(W, { master = true })
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		local night = LN:Night(id, true)
		local e = HO:Owe(night, DEATHBRINGER, ME, "win")
		HO:Give(night, e)
		assert.same({ { 1, 1 } }, calls.given)
		assert.equal("ml", e.done)
		assert.is_nil(e.bag)
		assert.same({}, calls.trades)
		assert.same({}, calls.whispers)
	end)
end)

describe("v0.18.16 Loot off (the panic switch)", function()
	local SK, W, LN, LT, HO, id
	before_each(function()
		SK, W = setup()
		LN, HO = SK.LootNight, SK.Handout
		H.loadUI(SK)
		LT = SK.LootTab
		id = raidTonight(SK, W)
		SK.DB.officer[ME] = true
		W.raid = RAID()
		SK.LootTab:Show("night")
		SK.MainFrame:Open("loot")
	end)
	after_each(unstub)

	it("stops a running roll without posting, then nothing is read, sent, shown or traded", function()
		stubGame(W, { bagSlots = { [3] = DEATHBRINGER } })
		local sent = H.captureSends(SK)
		LN:AddItem(id, DEATHBRINGER)
		LT:Refresh()
		LT:StartStop()
		assert.equal(1, #sent) -- LR: the roll pop-up
		local chatBefore = #calls.chat
		SK.LootMaster:SetOff(true)
		assert.is_true(SK.DB.settings.lootOff)
		assert.is_true(SK.LootMaster.Off())
		assert.is_false(SK.LootMaster.On())
		assert.is_true(LN:Night(id).timer.stopped)
		assert.equal(2, #sent) -- LR stop: the raiders' pop-ups close
		assert.is_true(sent[2].msg.x)
		-- the timer's end posts nothing
		W.advance(LN.TIMER_MAX + 1)
		assert.equal(chatBefore, #calls.chat)
		-- rolls aren't read
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 90 (1-100)")
		assert.equal(0, #(LN:Night(id).rolls[DEATHBRINGER] or {}))
		-- every button refuses: no chat, no LR, no trade, no whisper
		LT:StartStop()
		LT.winner = CAT
		LT:Award()
		LT:PostResults()
		LT:RemindRaid()
		local night = LN:Night(id)
		local e = HO:Owe(night, DEATHBRINGER, CAT, "win")
		assert.is_nil(HO:Give(night, e))
		HO:TakeAll()
		assert.equal(2, #sent)
		assert.equal(chatBefore, #calls.chat)
		assert.same({}, calls.trades)
		assert.same({}, calls.whispers)
		assert.equal(1, #night.give) -- only the one owed here: Award added nothing
		-- Alt-click, the roll pop-up, reminders, loot lists
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.same({ false, "loot is off" }, { SK.RollSync:Announce(id, DEATHBRINGER, 10) })
		SK.RollBar:ShowBar({ e = id, i = DEATHBRINGER, d = 10, n = 1, from = BOB, at = W.now })
		assert.is_nil(SK.RollBar.info)
		assert.equal(0, SK.Reserves:PublishBundled())
		assert.is_false(SK.LootMaster.Active())
		assert.equal("loot on", LT.offBtn.label:GetText():lower())
		assert.is_truthy(LT:Description():find("Loot is off", 1, true))
		-- back on: it works again
		SK.LootMaster:SetOff(false)
		assert.is_nil(SK.DB.settings.lootOff)
		assert.equal("loot off", LT.offBtn.label:GetText():lower())
		LT:StartStop()
		assert.equal(3, #sent)
		assert.equal(0, #SK.errors)
	end)

	it("/sr loot off and /sr loot on; /sr loot still opens the page", function()
		SK.Commands.Run("loot off")
		assert.is_true(SK.LootMaster.Off())
		SK.Commands.Run("loot off") -- already off: nothing changes
		assert.is_true(SK.LootMaster.Off())
		SK.Commands.Run("loot on")
		assert.is_false(SK.LootMaster.Off())
		SK.Commands.Run("loot")
		assert.is_false(SK.LootMaster.Off())
		assert.equal("loot", SK.MainFrame.current)
		assert.equal("Loot off", LT.OffLabel(false))
		assert.equal("Loot on", LT.OffLabel(true))
	end)
end)

describe("v0.18.16 the roll window moves", function()
	local SK, W, Bar
	before_each(function()
		SK, W = setup()
		H.loadUI(SK)
		Bar = SK.RollBar
	end)
	after_each(unstub)

	local function fakeFrame()
		local f = { points = {} }
		function f:ClearAllPoints() self.points = {} end
		function f:SetPoint(...) self.points[#self.points + 1] = { ... } end
		return f
	end

	it("is dragged, remembers the place, and /sr reset puts it back", function()
		local f = Bar:Build()
		assert.is_function(f:GetScript("OnDragStart"))
		f.GetPoint = function() return "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 120, 340 end
		f:GetScript("OnDragStop")(f)
		assert.same({ point = "BOTTOMLEFT", relPoint = "BOTTOMLEFT", x = 120, y = 340 }, SK.DB.settings.rollBarPos)
		local g = fakeFrame()
		Bar.Place(g)
		assert.same({ "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 120, 340 }, g.points[1])
		SK.Commands.Run("reset")
		assert.is_nil(SK.DB.settings.rollBarPos)
		Bar.Place(g)
		assert.equal("TOP", g.points[1][1])
	end)

	it("/sr rollbar shows a sample to place; its buttons never roll", function()
		stubGame(W)
		SK.Commands.Run("rollbar")
		assert.is_true(Bar.info.sample)
		Bar:Roll("MS")
		assert.same({}, calls.rolls)
		assert.is_nil(Bar.info)
		-- even with loot off (it's only for placing it)
		SK.LootMaster:SetOff(true)
		Bar:Sample()
		assert.is_true(Bar.info.sample)
		Bar:HideBar()
		assert.equal(0, #SK.errors)
	end)
end)
