-- v0.18.17: the fresh start before Thursday's raids (owner, 8 Dec: "Clear
-- the soft reserves, loot history and points so far"), and saving the
-- end-of-night bonus after the night (owner: "I've reserved an item
-- yesterday, didn't get it - but now my points are nowhere to be seen").
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN = "Player-1-B", "Player-1-C", "Player-1-D"
local DEATHBRINGER, SHARD = 17068, 17064

local function setup(ui)
	local SK, W = H.load()
	if ui then H.loadUI(SK) end
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function raidAt(SK, W, at)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = at, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

local function yes() return true end

describe("v0.18.17 fresh start", function()
	local SK, W, R, F
	before_each(function()
		SK, W = setup()
		R = SK.Reserves
		R.FRESH_FROM = R.REAL_FRESH_FROM
		F = R.FRESH_FROM
		assert.is_true(F < W.now) -- the stub's clock is after it
	end)

	it("is 8 Dec 2026, before Thursday's raids", function()
		assert.equal("2026-12-08", os.date("!%Y-%m-%d", R.REAL_FRESH_FROM))
	end)

	it("drops points history, reserves and locks from before it; keeps loot lists and settings", function()
		local old, new = F - 86400, F + 60
		local store = { ledger = {}, picks = {}, locks = {} }
		local function put(e) e.id = e.by .. ":" .. e.c; store.ledger[e.id] = e; return e.id end
		local n = put({ k = "n", by = BOB, c = old, e = "r1", b = 10, g = { [CAT] = { SHARD } } })
		put({ k = "w", by = BOB, c = old + 1, g = DAN, i = SHARD })
		put({ k = "a", by = BOB, c = old + 2, g = CAT, i = SHARD, d = 5 })
		local l = put({ k = "l", by = BOB, c = old + 3, raid = "barrow", i = 123 })
		local s = put({ k = "s", by = BOB, c = old + 4, b = 20 })
		local p = put({ k = "p", by = BOB, c = old + 5, raid = "ony", n = 2 })
		local xl = put({ k = "x", by = BOB, c = old + 6, x = l })
		put({ k = "x", by = BOB, c = old + 7, x = n })
		local after = put({ k = "n", by = BOB, c = new, e = "r2", b = 10, g = { [CAT] = { SHARD } } })
		store.picks.r1 = { [CAT] = { i = { SHARD }, u = old } }
		store.picks.r2 = { [CAT] = { i = { SHARD }, u = old }, [DAN] = { i = { SHARD }, u = new } }
		store.locks.r1 = { e = "r1", by = BOB, u = old, b = {}, s = {} }
		store.locks.r2 = { e = "r2", by = BOB, u = new, b = {}, s = {} }
		local e, pk, lk = R.Freshen(store)
		assert.equal(4, e)
		assert.equal(2, pk)
		assert.equal(1, lk)
		local kept = {}
		for id in pairs(store.ledger) do kept[#kept + 1] = id end
		table.sort(kept)
		local want = { l, s, p, xl, after }
		table.sort(want)
		assert.same(want, kept)
		assert.is_nil(store.picks.r1)
		assert.same({ [DAN] = { i = { SHARD }, u = new } }, store.picks.r2)
		assert.is_nil(store.locks.r1)
		assert.is_truthy(store.locks.r2)
		assert.equal(F, store.fresh)
		-- Once only.
		store.ledger.extra = { k = "n", by = BOB, c = old, e = "r1", b = 10, g = {}, id = "extra" }
		assert.equal(0, (R.Freshen(store)))
		assert.is_truthy(store.ledger.extra)
	end)

	it("refuses old copies from games that aren't updated yet, quietly", function()
		local store = R:Get()
		local old = F - 3600
		local ok, why = R.Merge(store, { k = "n", id = BOB .. ":" .. old, by = BOB, c = old, e = "r1", b = 10,
			g = { [CAT] = { SHARD } } }, W.now, yes)
		assert.is_false(ok)
		assert.equal(R.FRESH_WHY, why)
		assert.is_true((R.Merge(store, { k = "l", id = BOB .. ":" .. (old + 1), by = BOB, c = old + 1, raid = "barrow", i = 5 }, W.now, yes)))
		local id = raidAt(SK, W, W.now + 3600)
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = yes }
		ok, why = R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = old }, ctx)
		assert.is_false(ok)
		assert.equal(R.FRESH_WHY, why)
		assert.is_true((R.MergePick(store, { e = id, g = CAT, i = { SHARD }, u = W.now }, ctx)))
		ok, why = R.MergeLock(store, { e = id, by = BOB, u = old }, W.now, yes, R.RaidExists)
		assert.is_false(ok)
		assert.equal(R.FRESH_WHY, why)
		-- Not counted as a rejected message in /sr debug.
		local before = SK.ReserveSync.stats.rejected
		SK.ReserveSync:HandleLE({ l = { { k = "w", id = BOB .. ":" .. old, by = BOB, c = old, g = CAT, i = SHARD } } }, BOB)
		assert.equal(before, SK.ReserveSync.stats.rejected)
	end)

	it("clears a saved guild's points the first time it's read", function()
		local guild = SK.DBM:Guild()
		local old = F - 86400
		guild.reserves = { ledger = { [BOB .. ":" .. old] = { k = "a", id = BOB .. ":" .. old, by = BOB, c = old, g = CAT, i = SHARD, d = 30 } },
			picks = {}, locks = {} }
		assert.equal(0, R.PointsOf(R:State(), CAT, SHARD))
		assert.is_nil(next(guild.reserves.ledger))
	end)

	it("forgets the officer's loot nights from before it", function()
		SK.DB.lootNight = { old = { e = "old", started = F - 60 }, new = { e = "new", started = F + 60 } }
		SK.DB.lootNightFresh = nil
		assert.is_nil(SK.LootNight:Night("old"))
		assert.is_truthy(SK.LootNight:Night("new"))
	end)
end)

describe("v0.18.17 saving the bonus after the night", function()
	local SK, W, R, LN, id

	local function runNight()
		local store = R:Get()
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = yes }
		assert(R.MergePick(store, { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now }, ctx))
		assert(R.MergePick(store, { e = id, g = DAN, i = { SHARD }, u = W.now }, ctx))
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT },
			{ name = "Dan Dee", guid = DAN } }
		W.loot = { { itemID = DEATHBRINGER, quality = 4 } }
		W.fire("LOOT_OPENED")
		assert.is_truthy(next(LN:Night(id).seen))
	end

	before_each(function()
		SK, W = setup(true)
		R, LN = SK.Reserves, SK.LootNight
		SK.DB.officer[ME] = true
		id = raidAt(SK, W, W.now + 1800)
	end)

	it("lists nights not saved: started, within 7 days, someone there, no Night bonus anywhere", function()
		local board = { events = {
			a = { id = "a", at = 1000 }, b = { id = "b", at = 2000 }, c = { id = "c", at = 3000, x = true },
			d = { id = "d", at = 9000 }, old = { id = "old", at = 1000 - LN.SAVE_FOR - 10 },
		} }
		local seen = { seen = { g = true } }
		local nights = { a = seen, b = seen, c = seen, d = seen, old = seen, gone = seen,
			empty = { seen = {} }, done = { seen = { g = true }, saved = "x" } }
		board.events.empty = { id = "empty", at = 1500 }
		board.events.done = { id = "done", at = 1500 }
		local list = LN.Unsaved(nights, board, 5000, function(i) return i == "b" end)
		assert.equal(1, #list)
		assert.equal("a", list[1].ev.id)
		list = LN.Unsaved(nights, board, 5000, function() return false end)
		assert.same({ "b", "a" }, { list[1].ev.id, list[2].ev.id })
		assert.equal(0, #LN.Unsaved(nights, board, 5000, function() return false end, "a") - 1)
	end)

	it("the Loot night page shows yesterday's End of night and saves it", function()
		runNight()
		W.advance(LN.AFTER + 3600) -- the next day
		assert.is_nil(LN.Tonight(SK.RaidBoard:Get(), W.now))
		W.raid = { { name = "Pip", guid = ME }, { name = "Zed", guid = "Player-1-Z" } } -- another group now
		local LT = SK.LootTab
		LT:Show("night")
		LT:Refresh()
		assert.is_truthy(LT.endNight)
		assert.equal(id, LT.endNight.e)
		assert.is_true(LT.saveBtn:IsShown())
		assert.is_false(LT.lockBtn:IsShown())
		assert.truthy(LT.nightLine:GetText():find("Not saved", 1, true))
		LT:SaveNight()
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		assert.equal(10, R.PointsOf(R:State(), DAN, SHARD))
		assert.is_nil(LN:Night(id).seen["Player-1-Z"]) -- tonight's group didn't count
		assert.equal(0, #LN:UnsavedNights())
		LT:Refresh()
		assert.is_nil(LT.endNight)
	end)

	it("only once per raid, whichever officer saves", function()
		runNight()
		local c = W.now
		assert(R.Merge(R:Get(), { k = "n", id = BOB .. ":" .. c, by = BOB, c = c, e = id, b = 10, g = { [CAT] = { DEATHBRINGER } } },
			W.now, yes))
		local ok, why = LN:SaveNight(id)
		assert.is_nil(ok)
		assert.equal("already saved (see the History)", why)
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		W.advance(LN.AFTER + 3600)
		assert.equal(0, #LN:UnsavedNights())
	end)

	it("reminds the officer once, out of the raid group, and closes once saved", function()
		local BR = SK.BonusReminder
		SK.DB.settings.reduceMotion = true -- the stub's fades never finish
		runNight()
		LN:Start(id, DEATHBRINGER, 30) -- v0.18.36: this officer ran the loot
		W.advance(LN.AFTER + 3600)
		-- Still in a raid group: not yet.
		BR:Check()
		assert.is_falsy(BR.box and BR.box:IsShown())
		W.raid = nil
		BR:Check()
		assert.is_true(BR.box:IsShown())
		assert.truthy(BR.box.title:GetText():find("Bonus not saved", 1, true))
		assert.equal(id, BR.raidID)
		BR:HideBox()
		BR:Check() -- once per session
		assert.is_false(BR.box:IsShown())
		BR.shown = {}
		BR:Check()
		assert.is_true(BR.box:IsShown())
		BR:Open() -- Check & save
		assert.equal(id, SK.LootTab.endNight.e)
		SK.LootTab:SaveNight()
		assert.is_false(BR.box:IsShown())
	end)

	it("v0.18.36: only the officer who ran the loot gets the pop-up", function()
		local BR = SK.BonusReminder
		SK.DB.settings.reduceMotion = true
		runNight() -- in the raid group, but never pressed Start, Award or Lock
		W.advance(LN.AFTER + 3600)
		W.raid = nil
		BR:Check()
		assert.is_falsy(BR.box and BR.box:IsShown())
		assert.equal(0, #LN:UnsavedNights(nil, true))
		assert.equal(1, #LN:UnsavedNights()) -- the Loot page still lists it
		-- Pure check: Start, a win, or our own lock count; another officer's lock doesn't.
		assert.is_false(LN.RanLoot({ won = {} }, nil, ME))
		assert.is_true(LN.RanLoot({ ran = true }, nil, ME))
		assert.is_true(LN.RanLoot({ timer = { i = 1 } }, nil, ME))
		assert.is_true(LN.RanLoot({ won = { [CAT] = { [1] = true } } }, nil, ME))
		assert.is_true(LN.RanLoot({ won = {} }, { by = ME }, ME))
		assert.is_false(LN.RanLoot({ won = {} }, { by = BOB }, ME))
		assert.is_false(LN.RanLoot(nil, { by = ME }, ME))
	end)

	it("v0.18.36: locking reserves marks the night as run here", function()
		runNight()
		assert.is_falsy(LN:Night(id).ran)
		assert(R:Lock(id, false, function() return true end, function() return true end))
		assert.is_true(LN:Night(id).ran)
	end)

	it("says nothing to members, with Loot off, or in combat", function()
		local BR = SK.BonusReminder
		assert.is_nil(BR.Pick({ { ev = { id = "a", at = 0 } } }, {}, true, false))
		assert.is_nil(BR.Pick({ { ev = { id = "a", at = 0 } } }, {}, false, true))
		assert.is_nil(BR.Pick({ { ev = { id = "a", at = 0 } } }, { a = true }, false, false))
		local say = BR.Pick({ { ev = { id = "a", at = 0, raid = "ony" } }, { ev = { id = "b", at = 0, raid = "ony" } } }, {}, false, false)
		assert.truthy(say.text:find("(1 more)", 1, true))
		runNight()
		W.advance(LN.AFTER + 3600)
		W.raid = nil
		SK.LootMaster:SetOff(true)
		BR:Check()
		assert.is_falsy(BR.box and BR.box:IsShown())
		SK.LootMaster:SetOff(false)
		SK.DB.officer[ME] = nil
		BR:Check()
		assert.is_falsy(BR.box and BR.box:IsShown())
	end)
end)
