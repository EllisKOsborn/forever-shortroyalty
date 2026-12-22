-- v0.18.3: soft reserves and Loot night for dungeon groups (owner, 7 Dec:
-- "We're going to test it tonight in that run", UBRS). v0.16.8 left
-- dungeon groups out of reserves ("not now"); attendance and the Raider
-- check still leave them out.
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN = "Player-1-B", "Player-1-C", "Player-1-D"
local FELSTRIKER, TOOTH, NEW_ITEM = 12590, 13141, 290002

local function setup(myRank)
	local SK, W = H.load()
	ME = W.player.guid
	W.now = os.time({ year = 2026, month = 12, day = 7, hour = 19 })
	W.member("Pip", ME, myRank or { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

-- A UBRS group tonight made by a member (Cat), as if it arrived over sync.
local function ubrsTonight(SK, W)
	local board = SK.RaidBoard:Get()
	local e = { id = CAT .. ":" .. W.now, by = CAT, c = W.now, raid = "ubrs", rs = "ubrs", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return false end, function() return true end))
	return e.id
end

-- A 5-player party (not a raid group): you plus party1..4.
local function party(names)
	_G.GetNumGroupMembers = function() return #names + 1 end
	_G.UnitName = function(u)
		if u == "player" then return "Pip" end
		local i = tonumber(tostring(u):match("^party(%d+)$"))
		local full = i and names[i]
		if full then return full:match("^(%S+)"), full:match("^%S+ (.+)$") end
	end
end

describe("v0.18.3 UBRS: the loot list", function()
	it("has the bundled UBRS list (the original game's until Forever has its own)", function()
		local SK = setup()
		local R = SK.Reserves
		assert.equal("classic", SK.Data.LOOT.ubrs.status)
		local list = R.LootList(R:State(), "ubrs")
		assert.is_true(#list >= 40)
		local has = {}
		for _, i in ipairs(list) do has[i] = true end
		assert.is_true(has[FELSTRIKER])
		assert.is_true(has[TOOTH])
		assert.equal("Felstriker", R.ItemLook(FELSTRIKER).name)
	end)
end)

describe("v0.18.3 UBRS: reserves", function()
	local SK, W, R, B, id
	before_each(function()
		SK, W = setup({ rank = "Member", rankIndex = 4 })
		R, B = SK.Reserves, SK.RaidBoard
		id = ubrsTonight(SK, W)
	end)

	it("a dungeon group is one you can reserve for", function()
		local ids = {}
		for _, e in ipairs(B.ReserveRaids(B:Get(), W.now)) do ids[#ids + 1] = e.id end
		assert.same({ id }, ids)
		assert.is_true(#R.EventLoot(R:State(), B:Get().events[id]) >= 40)
		assert.equal(1, R.EventPicks(R:State(), B:Get().events[id]))
	end)

	it("a member reserves; it goes out on the guild channel; another game takes it", function()
		local sent = H.captureSends(SK)
		assert.is_true(R:SetMyPicks(id, { FELSTRIKER }))
		W.advance(5)
		SK.Sync:Flush()
		local lp
		for _, s in ipairs(sent) do if s.msg.t == "LP" then lp = s.msg end end
		assert.truthy(lp)
		assert.equal(id, lp.q[1].e)
		-- Dan's reserve for the same group arrives here.
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LP", { q = { { e = id, g = DAN, i = { TOOTH }, u = W.now } } }, DAN),
			"GUILD", "Dan Dee")
		assert.same({ TOOTH }, R:Get().picks[id][DAN].i)
	end)

	-- v0.18.21 (owner: only mandatory raids get the pop-ups): a UBRS group
	-- is voluntary, so it's listed but never pops up.
	it("the reserve reminder lists a UBRS group I signed up for, without a pop-up", function()
		H.loadUI(SK)
		assert.is_true((B:SignUp(id, "y", "DPS")))
		local raids = SK.ReserveReminder.Raids(W.now, ME)
		assert.equal(1, #raids)
		assert.is_false(raids[1].empty)
		local say = SK.ReserveReminder.Pick(raids, W.now, false, nil, false)
		assert.is_nil(say)
	end)

	it("the Raids page shows Reserve loot once signed up", function()
		H.loadUI(SK)
		local RT = SK.RaidsTab
		SK.MainFrame:Open("raids")
		RT:ShowRaid(id)
		RT:Refresh()
		assert.is_false(RT.reserveBtn:IsShown())
		assert.is_true((B:SignUp(id, "y", "TANK")))
		RT:Refresh()
		assert.is_true(RT.reserveBtn:IsShown())
	end)
end)

describe("v0.18.3 UBRS: the officer's loot night", function()
	local SK, W, R, LN, id
	before_each(function()
		SK, W = setup()
		R, LN = SK.Reserves, SK.LootNight
		SK.DB.officer[ME] = true
		id = ubrsTonight(SK, W)
	end)

	it("is tonight's night; the Rules page lists UBRS's reserves per player", function()
		assert.equal(id, LN.Tonight(SK.RaidBoard:Get(), W.now).id)
		H.loadUI(SK)
		SK.DB.settings.lootView = "rules"
		SK.MainFrame:Open("loot")
		local found = false
		for _, it in ipairs(SK.LootTab.picksCard.items) do
			if it.label == "Upper Blackrock Spire (10)" then found = true end
		end
		assert.is_true(found)
		assert.is_truthy(R:SetPicks("ubrs", 2))
		assert.equal(2, R.EventPicks(R:State(), SK.RaidBoard:Get().events[id]))
	end)

	local function runNight()
		local store = R:Get()
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(store, { e = id, g = CAT, i = { FELSTRIKER }, u = W.now }, ctx))
		assert(R.MergePick(store, { e = id, g = BOB, i = { FELSTRIKER }, u = W.now }, ctx))
		W.loot = { { itemID = FELSTRIKER, quality = 4 }, { itemID = NEW_ITEM, quality = 3 } }
		W.fire("LOOT_OPENED")
		local night = LN:Night(id)
		assert.truthy(night)
		assert.equal(2, #night.drops)
		-- v0.18.30: a dungeon group's drops aren't learned (owner, 13 Dec).
		assert.is_falsy(R:State().loot.ubrs and R:State().loot.ubrs[NEW_ITEM])
		LN:Select(id, FELSTRIKER)
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 20 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Bob Stout rolls 90 (1-100)")
		assert.equal(2, #night.rolls[FELSTRIKER])
		assert.equal(CAT, night.rolls[FELSTRIKER][1].guid)
		local rows = R.Rank(FELSTRIKER, night.rolls[FELSTRIKER], R.PicksOf(store, id), R:State())
		assert.equal(BOB, rows[1].guid)
		assert.is_truthy(LN:Award(id, FELSTRIKER, BOB))
		-- v0.19.0 (owner, 22 Dec): voluntary raids and groups add no bonus.
		local ok, why = LN:SaveNight(id)
		assert.is_nil(ok)
		assert.equal("voluntary raids add no bonus", why)
		assert.equal(0, R.PointsOf(R:State(), CAT, FELSTRIKER))
	end

	it("works in a raid group: drops, rolls, award, no bonus", function()
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT } }
		runNight()
	end)

	-- v0.18.10 (owner, 8 Dec: windows popped up in a Stratholme party on
	-- the evening of a UBRS group): a 5-player party isn't Loot night any
	-- more. UBRS is a 10-player raid group.
	it("not in a 5-player party: no rolls read, no drops learned", function()
		party({ "Bob Stout", "Cat Nip" })
		assert.equal("party", SK.Compat.GroupState())
		assert.is_false(LN.Active())
		local members = LN.GroupMembers()
		assert.equal(3, #members)
		assert.equal(ME, members[1].guid)
		LN:OnLootOpened()
		assert.is_nil(LN:Night(id))
	end)
end)

describe("v0.18.3 reserving inside the instance", function()
	local SK, W, R, id
	before_each(function()
		SK, W = setup({ rank = "Member", rankIndex = 4 })
		R = SK.Reserves
		id = ubrsTonight(SK, W)
	end)

	it("my reserve goes to the raid at once, even while sharing is paused", function()
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB } }
		W.instance = "party"
		assert.truthy(SK.Sync:IsPaused())
		local sent = H.captureSends(SK)
		assert.is_true(R:SetMyPicks(id, { FELSTRIKER }))
		assert.equal(1, #sent)
		assert.equal("RAID", sent[1].dist)
		assert.equal("LP", sent[1].msg.t)
		assert.same({ FELSTRIKER }, sent[1].msg.q[1].i)
		assert.is_nil(sent[1].msg.k)
	end)

	it("never in combat; it goes once combat is over", function()
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB } }
		W.combat = true
		local sent = H.captureSends(SK)
		assert.is_true(R:SetMyPicks(id, { FELSTRIKER }))
		local function groupSends()
			local n = 0
			for _, s in ipairs(sent) do if s.dist == "RAID" then n = n + 1 end end
			return n
		end
		assert.equal(0, groupSends())
		W.combat = false
		W.advance(6)
		assert.equal(1, groupSends())
	end)

	it("fits in one message with real-length IDs and the most reserves", function()
		local g = "Player-6937-001743F0"
		local msg = { t = "LP", p = SK.PROTOCOL, s = g, v = "0.18.3",
			q = { { e = g .. ":1796680800", g = g, i = { 12590, 13141, 22225, 18102, 12709, 16672, 16730, 13098 }, u = 1796680900 } } }
		local wires = SK.Frames.Split(SK.Codec.Encode(msg))
		assert.equal(1, #wires)
		assert.is_true(#wires[1] <= SK.Sync.GROUP_MAX)
	end)

	it("the officer in the group takes it from the raid channel (from its owner only)", function()
		local SK2, W2 = setup()
		W2.now = W.now
		ubrsTonight(SK2, W2)
		W2.raid = { { name = "Pip", guid = ME }, { name = "Dan Dee", guid = DAN } }
		W2.instance = "party"
		local function from(guid, sender, pick)
			SK2.Sync:OnCommReceived(SK2.PREFIX, H.peerMessage(SK2, "LP", { q = { pick } }, guid), "RAID", sender)
		end
		from(DAN, "Dan Dee", { e = id, g = DAN, i = { TOOTH }, u = W.now })
		assert.same({ TOOTH }, SK2.Reserves:Get().picks[id][DAN].i)
		from(DAN, "Dan Dee", { e = id, g = CAT, i = { TOOTH }, u = W.now }) -- not Dan's to set
		assert.is_nil(SK2.Reserves:Get().picks[id][CAT])
		-- Other kinds of message are still refused on the raid channel.
		SK2.Sync:OnCommReceived(SK2.PREFIX, H.peerMessage(SK2, "LE", { l = {} }, DAN), "RAID", "Dan Dee")
		assert.equal("not allowed on RAID", SK2.Sync.lastReject)
	end)

	it("sends my reserve again when the group changes (the officer joined late)", function()
		assert.is_true(R:SetMyPicks(id, { FELSTRIKER })) -- made before joining a group
		local sent = H.captureSends(SK)
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB } }
		W.fire("GROUP_ROSTER_UPDATE")
		W.advance(9)
		local n = 0
		for _, s in ipairs(sent) do if s.dist == "RAID" and s.msg.t == "LP" then n = n + 1 end end
		assert.equal(1, n)
		W.fire("GROUP_ROSTER_UPDATE")
		W.advance(9)
		n = 0
		for _, s in ipairs(sent) do if s.dist == "RAID" and s.msg.t == "LP" then n = n + 1 end end
		assert.equal(1, n) -- not again within 30 s
	end)
end)

describe("v0.18.3 pasting a loot list", function()
	it("finds item IDs in addresses, links or plain numbers", function()
		local SK = setup()
		local P = SK.Reserves.ParseItemIDs
		assert.same({ 12590, 13141 }, P("https://www.wowhead.com/forever/item=12590/felstriker\n" ..
			"https://www.wowhead.com/forever/item=13141/tooth-of-gnarr https://www.wowhead.com/forever/item=12590"))
		assert.same({ 17068 }, P("|cffa335ee|Hitem:17068::::::::60:::::|h[Deathbringer]|h|r and 2026"))
		assert.same({ 12590, 13141 }, P("12590, 13141\n12590"))
		assert.same({}, P("no numbers 12 here"))
		assert.same({}, P(nil))
		local many = {}
		for i = 1, 200 do many[#many + 1] = tostring(20000 + i) end
		assert.equal(SK.Reserves.MAX_PASTE, #P(table.concat(many, " ")))
	end)

	it("an officer pastes Barrow Deeps' list; it goes in the History for everyone", function()
		local SK, W = setup()
		local R = SK.Reserves
		H.loadUI(SK)
		SK.DB.settings.lootView = "rules"
		SK.MainFrame:Open("loot")
		local LT = SK.LootTab
		SK.Data.LOOT.barrow.items = {} -- v0.18.22: as before softres.it's list came
		LT.lootRaid = "barrow"
		LT:PasteLootList()
		assert.truthy(SK.DebugWindow.asking)
		local line = LT.DoPasteLoot("barrow", "item=290010 item=290011\nitem=290012")
		assert.truthy(line:find("Added 3 items", 1, true))
		assert.same({ 290010, 290011, 290012 }, (R.LootList(R:State(), "barrow")))
		line = LT.DoPasteLoot("barrow", "290011 290013")
		assert.truthy(line:find("Added 1 item (1 already on the list)", 1, true))
		local sent = H.captureSends(SK)
		W.advance(10)
		SK.Sync:Flush()
		local le = 0
		for _, s in ipairs(sent) do if s.msg.t == "LE" then le = le + #s.msg.l end end
		assert.equal(4, le)
	end)

	it("members can't", function()
		local SK = setup({ rank = "Member", rankIndex = 4 })
		local added, why = SK.Reserves:AddLootList("barrow", "item=290010")
		assert.is_nil(added)
		assert.truthy(why:find("only officers", 1, true))
	end)
end)

describe("v0.18.3 an officer's addon shares its bundled loot lists", function()
	it("pure: only items the History never had, at most MAX_PASTE", function()
		local SK = setup()
		local R = SK.Reserves
		local data = { hyjal = { items = { 1001, 1002, 1003 } }, ony = { items = { 17068 } } }
		local store = { ledger = {
			["a:1"] = { k = "l", raid = "hyjal", i = 1002 },
			["a:2"] = { k = "l", raid = "ony", i = 17068 }, -- (even if undone later)
		} }
		assert.same({ { raid = "hyjal", i = 1001 }, { raid = "hyjal", i = 1003 } }, R.ToPublish(store, data, { "hyjal", "ony", "barrow" }))
		local big = { items = {} }
		for i = 1, 400 do big.items[i] = 5000 + i end
		assert.equal(R.MAX_PASTE, #R.ToPublish({ ledger = {} }, { hyjal = big }, { "hyjal" }))
	end)

	it("an officer's game shares them once; a member's never; a player on an older list can reserve them", function()
		local SK, W = setup()
		local R = SK.Reserves
		-- v0.18.22: Barrow, Hyjal and Onyxia from softres.it + UBRS = over
		-- MAX_PASTE, so it takes more than one go (one per login in game).
		local n, total = R:PublishBundled(), 0
		assert.equal(R.MAX_PASTE, n)
		-- One go per login: each go's entries are dated a second apart from
		-- then (R.MAX_FUTURE), so the next login comes later (v0.18.26 lists
		-- are over 300 items).
		while n > 0 do total = total + n; W.advance(3600); n = R:PublishBundled() end
		assert.is_true(total >= 300)
		assert.equal(0, R:PublishBundled()) -- nothing left to share
		-- Kept out of the History list, found by a search.
		H.loadUI(SK)
		local function rows(q)
			return SK.LootTab.HistoryRows(R:Get(), R:State(), ME, "all", q, nil, function(i) return R.ItemLook(i).name end)
		end
		assert.equal(0, #rows(nil))
		assert.equal(1, #rows("felstriker"))
		-- What goes out passes the checks of a game that receives it.
		local sent = H.captureSends(SK)
		W.advance(10)
		-- 25 entries per LE, 4 messages per flush: flush until all are out.
		for _ = 1, 10 do SK.Sync:Flush() end
		local entries = {}
		for _, s in ipairs(sent) do if s.msg.t == "LE" then for _, e in ipairs(s.msg.l) do entries[#entries + 1] = e end end end
		assert.equal(total, #entries)
		assert.equal(R.AUTO_REASON, entries[1].r)
		assert.is_true((R.ValidEntry(entries[1], W.now)))
		-- A member's game: nothing.
		local SK2 = setup({ rank = "Member", rankIndex = 4 })
		assert.equal(0, SK2.Reserves:PublishBundled())
	end)

	it("an older list (no UBRS items bundled) gets them from the History", function()
		local SK = setup({ rank = "Member", rankIndex = 4 })
		local R = SK.Reserves
		local saved = SK.Data.LOOT.ubrs
		SK.Data.LOOT.ubrs = nil -- as on a version without the UBRS list
		assert.same({}, (R.LootList(R:State(), "ubrs")))
		local c = os.time({ year = 2026, month = 12, day = 7, hour = 18 })
		local e = { by = BOB, c = c, k = "l", raid = "ubrs", i = FELSTRIKER, r = R.AUTO_REASON }
		e.id = BOB .. ":" .. e.c
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LE", { l = { e } }, BOB), "GUILD", "Bob Stout")
		assert.same({ FELSTRIKER }, (R.LootList(R:State(), "ubrs")))
		SK.Data.LOOT.ubrs = saved
	end)
end)
