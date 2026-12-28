-- v0.9.0 Reserve+ (not released): loot lists, tonight's reserves, the
-- officer's lock, sharing them, and the officer's loot night.
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN, EVE = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E"
local DEATHBRINGER, SHARD, NEW_ITEM = 17068, 17064, 290001

local function setup(myRank)
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, myRank or { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	W.member("Eve Ning", EVE, { rank = "Member", rankIndex = 4, online = false })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

-- A raid tonight made by an officer (Bob), as if it arrived over sync.
local function raidTonight(SK, W, raidKey)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = raidKey or "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

local function deliver(SK, t, fields, sender, fromGUID)
	SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, fromGUID), "GUILD", sender)
end

describe("v0.9.0 loot lists", function()
	it("Onyxia's bundled list, plus items officers added or saw drop", function()
		local SK = setup()
		local R = SK.Reserves
		local list = R.LootList(R:State(), "ony")
		assert.is_true(#list >= 18)
		SK.Data.LOOT.barrow.items = {} -- v0.18.22: a raid with no bundled list (as before softres.it's came)
		assert.is_truthy(R:AddLoot("barrow", NEW_ITEM))
		local b, added = R.LootList(R:State(), "barrow")
		assert.same({ NEW_ITEM }, b)
		assert.is_truthy(added[NEW_ITEM])
		-- Undo removes it again.
		assert.is_truthy(R:Undo(added[NEW_ITEM], "wrong raid"))
		assert.same({}, (R.LootList(R:State(), "barrow")))
	end)
end)

describe("v0.9.0 tonight's reserves", function()
	local SK, W, R, id
	before_each(function()
		SK, W = setup()
		R = SK.Reserves
		id = raidTonight(SK, W)
	end)

	local function ctx(from, officer)
		return { now = W.now, officer = officer, raidExists = R.RaidExists, canWrite = function(g) return g == from or officer end }
	end

	it("each player sets their own; the raid's limit counts; the same item twice is fine", function()
		assert.is_true(R:SetMyPicks(id, { SHARD }))
		assert.same({ SHARD }, R:MyPicks(id))
		local ok, why = R:SetMyPicks(id, { SHARD, SHARD })
		assert.is_nil(ok)
		assert.equal("this raid allows 1 reserve", why)
		assert.is_truthy(R:SetPicks("ony", 2))
		assert.is_true(R:SetMyPicks(id, { SHARD, SHARD }))
		assert.same({ [SHARD] = 2 }, R.PicksOf(R:Get(), id)[ME])
	end)

	it("nobody can set someone else's reserve, except an officer", function()
		local store = R:Get()
		assert.is_false((R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx(DAN))))
		assert.is_true((R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx(CAT))))
		assert.is_true((R.MergePick(store, { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now + 1 }, ctx(BOB, true))))
		assert.is_false((R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx(CAT)))) -- older
		assert.is_false((R.MergePick(store, { e = "nope", g = CAT, i = { SHARD }, u = W.now + 5 }, ctx(CAT))))
		assert.is_false((R.MergePick(store, { e = id, g = CAT, i = { 1.5 }, u = W.now + 5 }, ctx(CAT))))
		assert.is_false((R.MergePick(store, { e = id, g = CAT, i = { [3] = SHARD }, u = W.now + 5 }, ctx(CAT))))
	end)

	it("the lock: only officers; it records the bench (online or not) and a copy of the reserves", function()
		local store = R:Get()
		assert(R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx(CAT)))
		assert(R.MergePick(store, { e = id, g = DAN, i = { DEATHBRINGER }, u = W.now }, ctx(DAN)))
		assert(R.MergePick(store, { e = id, g = EVE, i = { DEATHBRINGER }, u = W.now }, ctx(EVE)))
		local inRaid = function(g) return g == CAT or g == ME end
		local lock = R:Lock(id, false, inRaid, SK.Compat.MemberOnline)
		assert.is_truthy(lock)
		assert.same({ [DAN] = "bench", [EVE] = "offline" }, lock.b)
		assert.same({ SHARD }, lock.s[CAT])
		-- After the lock, players can't change; the copy is what counts.
		local ok = R.MergePick(store, { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now + 10 }, ctx(CAT))
		assert.is_false(ok)
		assert.equal(1, R.PicksOf(store, id)[CAT][SHARD])
		-- Members can't lock.
		local SK2, W2 = setup({ rank = "Member", rankIndex = 4 })
		local id2 = raidTonight(SK2, W2)
		assert.is_nil((SK2.Reserves:Lock(id2, false, function() return false end, function() return true end)))
	end)

	it("raid check and who reserved an item", function()
		local picks = { [CAT] = { [SHARD] = 1 }, [DAN] = { [SHARD] = 2 }, [EVE] = { [DEATHBRINGER] = 1 } }
		local missing, noReserve = R.RaidCheck(picks, { [CAT] = true, [DAN] = true, [BOB] = true })
		assert.same({ EVE }, missing)
		assert.same({ BOB }, noReserve)
		local by = R.ReservedBy(picks, SHARD)
		assert.equal(DAN, by[1].guid)
		assert.equal(2, by[1].count)
	end)

	it("reserves of raids the board deleted are pruned", function()
		local store = R:Get()
		assert(R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx(CAT)))
		SK.RaidBoard:Get().events[id] = nil
		assert.equal(1, R.PruneNights(store, R.RaidExists))
		assert.is_nil(store.picks[id])
	end)
end)

describe("v0.9.0 sharing points and reserves", function()
	local SK, W, R, id
	before_each(function()
		SK, W = setup({ rank = "Member", rankIndex = 4 })
		R = SK.Reserves
		id = raidTonight(SK, W)
	end)

	local function entry(by, c, f)
		local e = { by = by, c = c }
		for k, v in pairs(f) do e[k] = v end
		e.id = by .. ":" .. string.format("%d", c)
		return e
	end

	it("points history only from an officer sender, whatever the entry says", function()
		-- Cat (a member) passes on an entry that claims Bob (an officer) made it.
		deliver(SK, "LE", { l = { entry(BOB, W.now, { k = "a", g = CAT, i = SHARD, d = 500 }) } }, "Cat Nip", CAT)
		assert.equal(0, R.PointsOf(R:State(), CAT, SHARD))
		-- Bob sends it himself.
		deliver(SK, "LE", { l = { entry(BOB, W.now, { k = "a", g = CAT, i = SHARD, d = 20, r = "Welcome" }) } }, "Bob Stout", BOB)
		assert.equal(20, R.PointsOf(R:State(), CAT, SHARD))
		-- An officer may pass on another officer's entry, but not a member's.
		deliver(SK, "LE", { l = { entry(CAT, W.now + 1, { k = "a", g = CAT, i = SHARD, d = 999 }) } }, "Bob Stout", BOB)
		assert.equal(20, R.PointsOf(R:State(), CAT, SHARD))
	end)

	it("reserves from their owner or an officer; locks only from officers", function()
		deliver(SK, "LP", { q = { { e = id, g = DAN, i = { SHARD }, u = W.now } } }, "Cat Nip", CAT)
		assert.is_nil(R:Get().picks[id] and R:Get().picks[id][DAN])
		deliver(SK, "LP", { q = { { e = id, g = DAN, i = { SHARD }, u = W.now } } }, "Dan Dee", DAN)
		assert.same({ SHARD }, R:Get().picks[id][DAN].i)
		deliver(SK, "LP", { k = { { e = id, by = CAT, u = W.now, b = {}, s = {} } } }, "Cat Nip", CAT)
		assert.is_nil(R:Get().locks[id])
		deliver(SK, "LP", { k = { { e = id, by = BOB, u = W.now, b = { [DAN] = "bench" }, s = { [DAN] = { SHARD } } } } }, "Bob Stout", BOB)
		assert.equal("bench", R:Get().locks[id].b[DAN])
	end)

	it("my own reserve goes out on the guild channel; a member never sends history", function()
		local sent = H.captureSends(SK)
		assert.is_true(R:SetMyPicks(id, { SHARD }))
		W.advance(5)
		SK.Sync:Flush()
		local kinds = {}
		for _, s in ipairs(sent) do kinds[s.msg.t] = (kinds[s.msg.t] or 0) + 1 end
		assert.equal(1, kinds.LP)
		assert.is_nil(kinds.LE)
	end)

	it("history fingerprints by week; an officer answers what differs", function()
		local SK2, W2 = setup()
		local R2 = SK2.Reserves
		assert.is_truthy(R2:Adjust(CAT, SHARD, 10, "a"))
		W2.advance(10)
		local sent = H.captureSends(SK2)
		deliver(SK2, "LQ", { w = {}, r = {} }, "Cat Nip", CAT)
		W2.advance(10)
		SK2.Sync:Flush()
		local got = false
		for _, s in ipairs(sent) do if s.msg.t == "LE" then got = true end end
		assert.is_true(got)
		local d = SK2.ReserveSync.LedgerDigest(R2:Get())
		assert.equal(1, SK.Count(d))
	end)
end)

describe("v0.9.0 the officer's loot night", function()
	local SK, W, R, LN, id
	before_each(function()
		SK, W = setup()
		R, LN = SK.Reserves, SK.LootNight
		SK.DB.officer[ME] = true
		id = raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT } }
	end)

	it("tonight's raid, and names from chat", function()
		assert.equal(id, LN.Tonight(SK.RaidBoard:Get(), W.now).id)
		assert.is_nil(LN.Tonight(SK.RaidBoard:Get(), W.now + 10 * 3600))
		local members = SK.Compat.RaidMembers()
		assert.equal(CAT, LN.MatchName("Cat Nip", members))
		assert.equal(CAT, LN.MatchName("Cat", members))
		assert.is_nil(LN.MatchName("Zed", members))
	end)

	it("reads rolls, drops, kills; learns new items; awards; saves the bonus once", function()
		local store = R:Get()
		assert(R.MergePick(store, { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now },
			{ now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }))
		assert(R.MergePick(store, { e = id, g = BOB, i = { DEATHBRINGER }, u = W.now },
			{ now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }))
		assert(R.MergePick(store, { e = id, g = DAN, i = { SHARD }, u = W.now },
			{ now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }))
		H.startRaid(SK, W, id, { CAT, BOB, DAN })
		assert.is_truthy(R:Lock(id, false, function(g) return g ~= DAN end, function() return true end))
		-- v0.18.32: the bonus goes in at the lock (Dan: not invited, online at the start).
		for _, g in ipairs({ CAT, BOB }) do assert.equal(10, R.PointsOf(R:State(), g, DEATHBRINGER)) end
		assert.equal(10, R.PointsOf(R:State(), DAN, SHARD))
		W.instance = "raid" -- v0.19.11: only drops inside the raid are learned
		W.fire("ENCOUNTER_END", 1084, "Onyxia", 9, 40, 1)
		W.loot = { { itemID = DEATHBRINGER, quality = 4 }, { itemID = NEW_ITEM, quality = 4 }, { itemID = 2589, quality = 1 } }
		W.fire("LOOT_OPENED")
		W.fire("LOOT_OPENED") -- the same corpse again
		local night = LN:Night(id)
		assert.equal(2, #night.drops)
		assert.equal(1, #night.kills)
		assert.is_truthy(R:State().loot.ony[NEW_ITEM]) -- learned and shared
		LN:Select(id, DEATHBRINGER)
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 20 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Bob Stout rolls 90 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Not a roll")
		assert.equal(2, #night.rolls[DEATHBRINGER])
		local rows = R.Rank(DEATHBRINGER, night.rolls[DEATHBRINGER], R.PicksOf(store, id), R:State())
		assert.equal(BOB, rows[1].guid)
		assert.is_truthy(LN:Award(id, DEATHBRINGER, BOB))
		-- End of night: Cat and Dan +10 (attendance credit), Bob won it.
		local endRows, grants = LN:NightRows(id)
		assert.same({ DEATHBRINGER }, grants[CAT])
		assert.same({ SHARD }, grants[DAN])
		assert.is_nil(grants[BOB])
		assert.equal(3, #endRows)
		-- v0.18.32: already saved at the lock; Bob's win took his to 0.
		assert.is_nil((LN:SaveNight(id)))
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		assert.equal(10, R.PointsOf(R:State(), DAN, SHARD))
		assert.equal(0, R.PointsOf(R:State(), BOB, DEATHBRINGER))
	end)

	it("texts for raid chat", function()
		-- v0.17.0 wording (rolls 100 + 10 = 110: tests/v0170_rolls_spec.lua).
		assert.equal("Deathbringer: reserved by Cat (20), Bob. Points count on MS rolls.",
			LN.PostText("Deathbringer", { { name = "Cat", points = 20 }, { name = "Bob" } }))
		assert.equal("Deathbringer goes to Bob.", LN.AwardText("Deathbringer", "Bob"))
	end)

	it("parses rolls from the game's own text", function()
		local n, roll, lo, hi = SK.Compat.ParseRoll("Fizz Wick rolls 57 (1-100)")
		assert.equal("Fizz Wick", n)
		assert.equal(57, roll)
		assert.equal(1, lo)
		assert.equal(100, hi)
		assert.is_nil(SK.Compat.ParseRoll("Fizz says hi"))
	end)

	it("nothing happens for non-officers", function()
		SK.DB.officer[ME] = nil
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		W.fire("LOOT_OPENED")
		assert.is_nil(LN:Night(id))
	end)
end)

describe("v0.9.0 the Loot page", function()
	local SK, W, R, LT, id
	before_each(function()
		SK, W = setup()
		H.loadUI(SK)
		R, LT = SK.Reserves, SK.LootTab
		id = raidTonight(SK, W)
	end)

	it("members see Reserves, Points and History; reserving works from the page", function()
		SK.DB.settings.lootView = "night"
		assert.equal("reserves", LT.View(false))
		SK.MainFrame:Open("loot")
		assert.equal(id, LT.raidID)
		assert.is_false(LT.views.tabs[4]:IsShown())
		LT.item = SHARD
		LT:Reserve()
		assert.same({ SHARD }, R:MyPicks(id))
		assert.truthy(LT.mineLine:GetText():find("1 of 1", 1, true))
		LT:ClearMine()
		assert.same({}, R:MyPicks(id))
		for _, v in ipairs({ "points", "history" }) do
			SK.DB.settings.lootView = v
			LT:Refresh()
		end
		SK.DB.settings.lootPoints = "all"
		LT:Refresh()
		assert.equal(0, #SK.errors)
	end)

	it("officers: change points by hand, lock, roll, award, end of night, rules", function()
		SK.DB.officer[ME] = true
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT } }
		SK.MainFrame:Open("loot")
		assert.is_true(LT.views.tabs[4]:IsShown())
		-- Points → Everyone → Change points.
		SK.DB.settings.lootPoints = "all"
		SK.DB.settings.lootView = "points"
		LT:Refresh()
		LT.form.g, LT.form.i, LT.form.d, LT.form.r = CAT, SHARD, "-30", "Left halfway"
		LT:SaveForm()
		assert.equal(-30, R.PointsOf(R:State(), CAT, SHARD))
		LT.form.mode, LT.form.g2, LT.form.i2, LT.form.d = "move", DAN, SHARD, ""
		LT:SaveForm()
		assert.equal(-30, R.PointsOf(R:State(), DAN, SHARD))
		LT:Refresh()
		-- Reserves from Cat and Bob, then the loot night.
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(R:Get(), { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now }, ctx))
		assert(R.MergePick(R:Get(), { e = id, g = BOB, i = { DEATHBRINGER }, u = W.now }, ctx))
		H.startRaid(SK, W, id, { CAT, BOB })
		LT:Show("night")
		LT:Refresh()
		LT:ToggleLock()
		assert.is_truthy(R:Get().locks[id])
		LT.addText = "|cffa335ee|Hitem:" .. DEATHBRINGER .. "::::|h[Deathbringer]|h|r"
		LT:AddDrop()
		assert.equal(DEATHBRINGER, LT.night.current)
		LT:StartStop() -- v0.17.0: Start (was Post)
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 70 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Bob Stout rolls 10 (1-100)")
		LT:Refresh()
		assert.equal(CAT, LT.winner)
		LT:Award()
		assert.is_truthy(LT.night.won[CAT])
		LT.endMode = true
		LT:Refresh()
		LT:SaveNight()
		assert.equal(10, R.PointsOf(R:State(), BOB, DEATHBRINGER))
		-- History: right-click undoes.
		SK.DB.settings.lootView = "history"
		LT:Refresh()
		local rows = LT.HistoryRows(R:Get(), R:State(), ME, "hand")
		assert.is_true(#rows >= 2)
		SK.DB.settings.lootView = "rules"
		LT:Refresh()
		SK.Data.LOOT.barrow.items = {} -- v0.18.22: as before softres.it's list came
		LT.lootRaid, LT.lootText = "barrow", tostring(NEW_ITEM)
		LT:AddLootItem()
		assert.same({ NEW_ITEM }, (R.LootList(R:State(), "barrow")))
		assert.equal(0, #SK.errors)
	end)

	it("item tooltips say who reserved it on a raid night", function()
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(R:Get(), { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx))
		assert.is_truthy(R:Adjust(CAT, SHARD, 40, "seed"))
		local text = SK.Tooltip.ReserveText(SHARD)
		assert.truthy(text:find("Reserved by 1", 1, true))
		assert.truthy(text:find("40", 1, true))
		assert.is_nil(SK.Tooltip.ReserveText(DEATHBRINGER))
	end)

	it("item links and IDs typed by officers", function()
		assert.equal(17068, LT.ParseItem("|cffa335ee|Hitem:17068::::|h[Deathbringer]|h|r"))
		assert.equal(17068, LT.ParseItem(" 17068 "))
		assert.is_nil(LT.ParseItem("Deathbringer"))
	end)

	it("/sr debug has a Reserve+ block", function()
		local text = table.concat(SK.Commands.BuildReport(), "\n")
		assert.truthy(text:find("== Reserve+ (v0.9.0) ==", 1, true))
		assert.truthy(text:find("Tonight: ony", 1, true))
	end)
end)

describe("v0.9.0 loot lists without typing (journal, wiki data, drops)", function()
	after_each(function()
		_G.EJ_GetNumTiers, _G.EJ_SelectTier, _G.EJ_GetInstanceByIndex, _G.EJ_SelectInstance = nil, nil, nil, nil
		_G.EJ_GetNumLoot, _G.EJ_GetCurrentTier, _G.C_EncounterJournal, _G.GameRulesUtil = nil, nil, nil, nil
	end)

	local function journal(disabled)
		local tier, inst = 1, nil
		local raids = { [1] = { { 901, "Barrow Deeps" }, { 902, "Some Other Raid" } } }
		local loot = { [901] = { 290001, 290002 } }
		_G.GameRulesUtil = { EJIsDisabled = function() return disabled end }
		_G.EJ_GetNumTiers = function() return 1 end
		_G.EJ_GetCurrentTier = function() return tier end
		_G.EJ_SelectTier = function(t) tier = t end
		_G.EJ_GetInstanceByIndex = function(i, isRaid)
			local r = isRaid and raids[tier] and raids[tier][i]
			if r then return r[1], r[2] end
		end
		_G.EJ_SelectInstance = function(id) inst = id end
		_G.EJ_GetNumLoot = function() return #(loot[inst] or {}) end
		_G.C_EncounterJournal = { GetLootInfoByIndex = function(i) return { itemID = loot[inst][i] } end }
	end

	it("reads a raid's loot from the game's Encounter Journal when Forever turns it on", function()
		local SK = setup()
		SK.Data.LOOT.barrow.items = {} -- v0.18.22: the journal alone (softres.it's list aside)
		journal(false)
		SK.Reserves:ReadJournal()
		local list = SK.Reserves.LootList(SK.Reserves:State(), "barrow")
		assert.same({ 290001, 290002 }, list)
		assert.same({ "Barrow Deeps", "Some Other Raid" }, SK.Reserves.journalSeen)
	end)

	it("does nothing when the game turns the journal off, or it isn't there", function()
		local SK = setup()
		SK.Data.LOOT.barrow.items = {} -- v0.18.22: as before softres.it's list came
		journal(true)
		SK.Reserves:ReadJournal()
		assert.same({}, (SK.Reserves.LootList(SK.Reserves:State(), "barrow")))
		assert.is_true(SK.Compat.JournalState().disabled)
		_G.EJ_GetNumTiers = nil
		assert.is_false(SK.Compat.JournalState().calls)
	end)

	it("the bundled list comes from tools/loot.js (wiki + Forever's item data)", function()
		local SK = setup()
		local ony = SK.Data.LOOT.ony
		-- v0.18.22: Forever's Onyxia list from softres.it (was the wiki's Classic page).
		assert.equal("softres.it", ony.source)
		assert.equal("forever", ony.status)
		local set = {}
		for _, i in ipairs(ony.items) do set[i] = true end
		assert.is_true(set[17068] and set[17064] and set[18423] and true) -- Deathbringer, Shard of the Scale, Head of Onyxia
		assert.is_true(set[279033]) -- Corrupted Helm of the Harbinger: new in Forever
		assert.is_nil(set[16900]) -- Stormrage Cover: not in Forever's Onyxia
		for _, key in ipairs({ "barrow", "hyjal" }) do
			assert.equal("forever", SK.Data.LOOT[key].status)
			assert.is_true(#SK.Data.LOOT[key].items >= 50)
		end
		assert.is_nil(set[228759]) -- not the Season of Discovery copy
		assert.is_nil(set[21108])  -- not the quest book
	end)
end)

describe("v0.9.1 the addon creator counts as an officer", function()
	local CREATOR = "Player-6937-001743F0"

	it("everywhere a rank is checked, while in the guild; nobody else does", function()
		local SK, W = H.load()
		W.member("Pip", W.player.guid, { rank = "Member", rankIndex = 4 })
		W.member("Maker Person", CREATOR, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
		local B = SK.RaidBoard
		assert.is_true(B.CanLead(CREATOR))
		assert.is_false(B.CanLead(W.player.guid))
		-- Their points changes are accepted by everyone else's game.
		local R = SK.Reserves
		local e = { by = CREATOR, c = W.now, k = "a", g = W.player.guid, i = 17064, d = 5 }
		e.id = CREATOR .. ":" .. W.now
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LE", { l = { e } }, CREATOR), "GUILD", "Maker Person")
		assert.equal(5, R.PointsOf(R:State(), W.player.guid, 17064))
		-- Not once they've left the guild.
		SK.DBM:Guild().members[CREATOR].leftAt = W.now
		assert.is_false(B.CanLead(CREATOR))
	end)

	it("playing on that character: officer tools work with /sr officer", function()
		local SK, W = H.load()
		W.player.guid = CREATOR
		W.member("Maker Person", CREATOR, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
		H.loadUI(SK)
		SK.Commands.Run("officer")
		assert.is_true(SK.RaidBoard.OfficerView())
		assert.is_truthy(SK.RaidBoard:Create("ony", W.now + 3600))
		assert.is_truthy(SK.Reserves:SetBonus(15))
	end)
end)

describe("v0.9.1 reserve reminders", function()
	-- A raid at 20:00 local time, `days` from W.now's day.
	local function raidAt(SK, W, days, signed, key)
		local at = SK.RaidBoard.StartAt(SK.RaidBoard.DayStart(W.now, days), 20 * 60)
		local board = SK.RaidBoard:Get()
		local c = W.now + days
		local e = { id = BOB .. ":" .. string.format("%d", c), by = BOB, c = c, raid = key or "ony", at = at, u = c }
		assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
		if signed then board.signups[e.id] = { [ME] = { s = signed, u = W.now } } end
		return e
	end

	it("picks the gentle one for a signed-up raid this week, the urgent one on raid day", function()
		local SK = setup()
		H.loadUI(SK)
		local Rem = SK.ReserveReminder
		local now = SK.RaidBoard.StartAt(SK.RaidBoard.DayStart(1800000000, 0), 12 * 60) -- noon
		local today = { id = "t", raid = "ony", at = now + 8 * 3600 }      -- 20:00 today
		local friday = { id = "f", raid = "ony", at = now + 3 * 86400 }
		local function r(ev, signed, mine, limit, locked)
			return { ev = ev, signed = signed, mine = mine or {}, limit = limit or 1, locked = locked }
		end
		-- Raid day, signed up, nothing reserved: urgent.
		local say = Rem.Pick({ r(today, true) }, now, false, nil, false)
		assert.equal("day", say.kind)
		assert.equal("Raid today: Onyxia's Lair, 20:00", say.title)
		assert.equal("Nothing reserved yet.", say.text)
		-- Signed up for a raid later this week: gentle.
		say = Rem.Pick({ r(friday, true, { SHARD }, 2) }, now, false, nil, false)
		assert.equal("login", say.kind)
		assert.equal("Signed up, 1 of 2 reserved.", say.text)
		assert.equal("Onyxia's Lair, " .. date("%a %H:%M", friday.at), say.title)
		-- Not signed up: nothing, unless you're in tonight's raid group.
		assert.is_nil(Rem.Pick({ r(today, false), r(friday, false) }, now, false, nil, false))
		assert.equal("day", Rem.Pick({ r(today, false) }, now, true, "t", false).kind)
		-- Done, locked, in combat, more than a week away: nothing.
		assert.is_nil(Rem.Pick({ r(today, true, { SHARD }) }, now, false, nil, false))
		assert.is_nil(Rem.Pick({ r(today, true, {}, 1, true) }, now, false, nil, false))
		assert.is_nil(Rem.Pick({ r(today, true) }, now, false, nil, true))
		-- v0.18.2: no loot list yet (a new raid's first week) = nothing to reserve, no box.
		local empty = r(today, true); empty.empty = true
		assert.is_nil(Rem.Pick({ empty }, now, false, nil, false))
		assert.is_nil(Rem.Pick({ empty }, now, true, "t", false))
		assert.is_nil(Rem.Pick({ r({ id = "x", raid = "ony", at = now + 9 * 86400 }, true) }, now, false, nil, false))
		-- Raid day starts at 00:01 that day, not the evening before.
		local lateEve = SK.RaidBoard.DayStart(today.at, 0) - 3600 -- 23:00 the day before
		assert.equal("login", Rem.Pick({ r(today, true) }, lateEve, false, nil, false).kind)
		assert.equal("day", Rem.Pick({ r(today, true) }, SK.RaidBoard.DayStart(today.at, 0) + 120, false, nil, false).kind)
	end)

	it("at login: the box shows; reserving hides it", function()
		local SK, W = setup()
		H.loadUI(SK)
		SK.DB.settings.reduceMotion = true -- boxes hide at once
		local ev = raidAt(SK, W, 2, "y")
		local Rem = SK.ReserveReminder
		Rem:Check("login")
		assert.is_truthy(Rem.box and Rem.box:IsShown())
		assert.equal(ev.id, Rem.raidID)
		assert.is_true(SK.Reserves:SetMyPicks(ev.id, { SHARD }))
		assert.is_false(Rem.box:IsShown())
		assert.equal(0, #SK.errors)
	end)

	-- v0.18.5 (owner, 7 Dec: "apparently the reserve button does nothing when
	-- being clicked on"): it only switched pages inside a closed window.
	it("v0.18.5: Reserve opens the closed window on this raid's reserves, in combat too", function()
		local SK, W = setup()
		H.loadUI(SK)
		SK.DB.settings.reduceMotion = true
		SK.DB.settings.lootView = "history"
		local ev = raidAt(SK, W, 0, "y")
		local other = raidAt(SK, W, 3, "y")
		local Rem = SK.ReserveReminder
		Rem:Check("login")
		assert.is_truthy(Rem.box and Rem.box:IsShown())
		assert.equal(ev.id, Rem.raidID)
		SK.LootTab.raidID = other.id
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		W.combat = true
		Rem.box.go:GetScript("OnClick")(Rem.box.go)
		W.combat = false
		assert.is_true(SK.MainFrame.frame:IsShown())
		assert.equal("loot", SK.MainFrame.current)
		assert.equal("reserves", SK.DB.settings.lootView)
		assert.equal(ev.id, SK.LootTab.raidID)
		assert.is_false(Rem.box:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("v0.18.5: Alt-click on an item opens the closed window on Loot night", function()
		local SK = setup()
		H.loadUI(SK)
		SK.DB.settings.reduceMotion = true
		SK.DB.officer[ME] = true
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		SK:Fire("LOOTNIGHT_SHOW", SHARD)
		-- v0.18.12: the loot window, on its own.
		assert.is_true(SK.LootWindow.frame:IsShown())
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("v0.18.2: no box for a raid whose loot isn't known yet", function()
		local SK, W = setup()
		H.loadUI(SK)
		SK.DB.settings.reduceMotion = true
		SK.Data.LOOT.hyjal.items = {} -- v0.18.22: Hyjal has softres.it's list now; as before it came
		local ev = raidAt(SK, W, 2, "y", "hyjal")
		local Rem = SK.ReserveReminder
		local raids = Rem.Raids(W.now, ME)
		assert.equal(1, #raids)
		assert.is_true(raids[1].empty)
		Rem:Check("login")
		assert.is_falsy(Rem.box and Rem.box:IsShown())
		-- The first drop an officer loots (or adds) puts it on the list: the box comes back.
		local R = SK.Reserves
		-- v0.18.17: items nobody can name yet still count as no list (the
		-- page would show nothing to pick).
		R.journal = { hyjal = { NEW_ITEM } }
		assert.is_nil(R.ItemLook(NEW_ITEM).name)
		assert.is_true(Rem.Raids(W.now, ME)[1].empty)
		Rem:Check("login")
		assert.is_falsy(Rem.box and Rem.box:IsShown())
		R.journal = { hyjal = { SHARD } }
		assert.is_false(Rem.Raids(W.now, ME)[1].empty)
		R.journal = {}
		assert.equal(ev.id, Rem.Raids(W.now, ME)[1].ev.id)
		assert.equal(0, #SK.errors)
	end)

	-- v0.18.20 (owner, 9 Dec: the box showed 2.5 hours after the UBRS run
	-- ended): raid day stops at the start, in or out of the raid group.
	it("v0.18.20: no raid-day box once the raid has started", function()
		local SK, W = setup()
		H.loadUI(SK)
		W.now = SK.RaidBoard.StartAt(SK.RaidBoard.DayStart(W.now, 0), 12 * 60)
		local Rem = SK.ReserveReminder
		local id = raidTonight(SK, W) -- starts 12:30
		local ev = SK.RaidBoard:Get().events[id]
		local raids = { { ev = ev, signed = true, mine = {}, limit = 1 } }
		assert.equal("day", Rem.Pick(raids, W.now, false, nil, false).kind)
		assert.equal("day", Rem.Pick(raids, W.now, true, id, false).kind)
		for _, later in ipairs({ 0, 60, 4.5 * 3600 }) do
			local t = ev.at + later
			assert.is_nil(Rem.Pick(raids, t, false, nil, false))
			assert.is_nil(Rem.Pick(raids, t, true, id, false))
		end
	end)

	-- v0.18.18 (owner, 9 Dec: "only on a login per day"): no 30-minute
	-- repeat, no box on joining the raid group, one login a day.
	it("v0.18.18: once a day at login, never on a timer or joining the raid group", function()
		local SK, W = setup()
		H.loadUI(SK)
		SK.DB.settings.reduceMotion = true
		W.now = SK.RaidBoard.StartAt(SK.RaidBoard.DayStart(W.now, 0), 12 * 60) -- noon on raid day
		local Rem = SK.ReserveReminder
		local id = raidTonight(SK, W)
		-- Joining tonight's raid group: nothing.
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB } }
		W.fire("GROUP_ROSTER_UPDATE")
		W.advance(3)
		assert.is_falsy(Rem.box and Rem.box:IsShown())
		-- A while of play: nothing (no ticker any more).
		W.advance(20 * 60)
		assert.is_falsy(Rem.box and Rem.box:IsShown())
		-- Login: shows once.
		Rem:Check("login")
		assert.is_true(Rem.box:IsShown())
		assert.equal(id, Rem.raidID)
		assert.equal(Rem.Today(W.now), SK.DB.reserveRemindDay)
		Rem:HideBox()
		-- A second login (or /reload) the same day: nothing.
		Rem:Check("login")
		assert.is_false(Rem.box:IsShown())
		-- The next day's login: again (still signed up for a raid this week).
		raidAt(SK, W, 3, "y")
		W.now = W.now + 86400
		Rem:Check("login")
		assert.is_true(Rem.box:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("v0.18.18: a login in combat waits for combat to end, once", function()
		local SK, W = setup()
		H.loadUI(SK)
		SK.DB.settings.reduceMotion = true
		raidAt(SK, W, 2, "y")
		local Rem = SK.ReserveReminder
		W.combat = true
		Rem:Check("login")
		assert.is_falsy(Rem.box and Rem.box:IsShown())
		assert.is_nil(SK.DB.reserveRemindDay)
		W.combat = false
		W.fire("PLAYER_REGEN_ENABLED")
		W.advance(4)
		assert.is_true(Rem.box:IsShown())
		Rem:HideBox()
		W.combat = true; W.fire("PLAYER_REGEN_DISABLED"); W.combat = false
		W.fire("PLAYER_REGEN_ENABLED")
		W.advance(4)
		assert.is_false(Rem.box:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("officers can type who hasn't reserved into raid chat", function()
		local SK = setup()
		H.loadUI(SK)
		assert.equal("Reserves close soon. Not reserved yet: Cat Nip, Dan Dee. Type /sr loot to reserve.",
			SK.ReserveReminder.RaidChatText({ "Cat Nip", "Dan Dee" }))
		assert.is_nil(SK.ReserveReminder.RaidChatText({}))
	end)
end)
