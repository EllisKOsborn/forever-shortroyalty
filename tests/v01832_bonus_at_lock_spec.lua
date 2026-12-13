-- v0.18.32 (owner, 13 Dec: "they want points to be added straight away,
-- not at end of night … just change it to be as soon as the reserves are
-- locked"). Locking reserves puts tonight's bonus in the History at once.
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN, EVE = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E"
local DEATHBRINGER, SHARD = 17068, 17064

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	W.member("Eve Ning", EVE, { rank = "Member", rankIndex = 4, online = false })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[ME] = true
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT } }
	return SK, W, e.id
end

local function pick(SK, W, id, g, items)
	local R = SK.Reserves
	assert(R.MergePick(R:Get(), { e = id, g = g, i = items, u = W.now },
		{ now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }))
end

local function lock(SK, id)
	-- in the raid: Pip, Bob, Cat; Dan online on the bench; Eve offline.
	return SK.Reserves:Lock(id, false, function(g) return g == ME or g == BOB or g == CAT end,
		function(g) return g ~= EVE end)
end

describe("v0.18.32 the bonus at the lock", function()
	it("pure: where people were, what was given, what's still owed", function()
		local SK = setup()
		local R = SK.Reserves
		local where = R.LockWhere({ b = { [DAN] = "bench", [EVE] = "offline" }, s = { [CAT] = { 1 } } }, { [BOB] = true })
		assert.equal("bench", where(DAN))
		assert.equal("offline", where(EVE))
		assert.equal("raid", where(CAT))
		assert.equal("raid", where(BOB))
		assert.is_nil(where("Player-1-Z"))
		assert.is_nil(R.NewGrants({ [CAT] = { 1, 1 } }, { [CAT] = { [1] = 2 } }))
		assert.same({ [CAT] = { 1 } }, R.NewGrants({ [CAT] = { 1, 1 } }, { [CAT] = { [1] = 1 } }))
		assert.same({ [CAT] = { 2 }, [DAN] = { 3 } }, R.NewGrants({ [CAT] = { 1, 2 }, [DAN] = { 3 } }, { [CAT] = { [1] = 1 } }))
	end)

	it("locking adds +10 at once, and tonight's rolls count it", function()
		local SK, W, id = setup()
		local R = SK.Reserves
		pick(SK, W, id, CAT, { DEATHBRINGER })
		pick(SK, W, id, BOB, { DEATHBRINGER })
		pick(SK, W, id, DAN, { SHARD })
		pick(SK, W, id, EVE, { SHARD })
		assert.equal(0, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		assert.is_truthy(lock(SK, id))
		local st = R:State()
		assert.equal(10, R.PointsOf(st, CAT, DEATHBRINGER))
		assert.equal(10, R.PointsOf(st, BOB, DEATHBRINGER))
		assert.equal(10, R.PointsOf(st, DAN, SHARD)) -- bench, online
		assert.equal(0, R.PointsOf(st, EVE, SHARD))  -- bench, offline
		local printed = false
		for _, p in ipairs(W.prints) do if p:find("Reserves locked: +10 added for 3 players", 1, true) then printed = true end end
		assert.is_true(printed)
		-- A first-time reserver's roll already has it.
		local rows = R.Rank(DEATHBRINGER, { { guid = CAT, roll = 50, min = 1, max = 100 } },
			R.PicksOf(R:Get(), id), R:State())
		assert.equal(10, rows[1].bonus)
		assert.equal(60, rows[1].total)
		-- Unlock: tonight's bonus comes back off. Lock again: added once.
		assert.is_truthy(R:Lock(id, true))
		assert.equal(0, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		assert.equal(0, R.PointsOf(R:State(), DAN, SHARD))
		W.advance(5)
		assert.is_truthy(lock(SK, id))
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		assert.equal(10, R.PointsOf(R:State(), BOB, DEATHBRINGER))
		-- End of night has nothing left to save.
		local LN = SK.LootNight
		LN:Night(id, true)
		local ok, why = LN:SaveNight(id)
		assert.is_nil(ok)
		assert.truthy(why:find("already saved", 1, true))
	end)

	it("a win resets the item, including tonight's bonus", function()
		local SK, W, id = setup()
		local R = SK.Reserves
		pick(SK, W, id, CAT, { DEATHBRINGER })
		assert.is_truthy(lock(SK, id))
		W.advance(60)
		assert.is_truthy(SK.LootNight:Award(id, DEATHBRINGER, CAT))
		assert.equal(0, R.PointsOf(R:State(), CAT, DEATHBRINGER))
	end)

	it("an officer's change after the lock gets tonight's bonus too", function()
		local SK, W, id = setup()
		local R = SK.Reserves
		pick(SK, W, id, CAT, { DEATHBRINGER })
		assert.is_truthy(lock(SK, id))
		W.advance(30)
		assert.is_true(R:SetPicksFor(id, CAT, { SHARD }))
		local st = R:State()
		assert.equal(10, R.PointsOf(st, CAT, SHARD))
		assert.equal(10, R.PointsOf(st, CAT, DEATHBRINGER)) -- stays (Change points takes it off)
		-- Changing it again to the same item doesn't add more.
		W.advance(30)
		assert.is_true(R:SetPicksFor(id, CAT, { SHARD }))
		assert.equal(10, R.PointsOf(R:State(), CAT, SHARD))
	end)

	it("a night that was never locked still saves at End of night", function()
		local SK, W, id = setup()
		local R, LN = SK.Reserves, SK.LootNight
		pick(SK, W, id, CAT, { DEATHBRINGER })
		local night = LN:Night(id, true)
		LN:NoteRaid(night)
		assert.equal(0, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		assert.is_truthy(LN:SaveNight(id))
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		-- Locking afterwards doesn't pay again.
		W.advance(5)
		assert.is_truthy(lock(SK, id))
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
	end)

	it("reserve, lock, unlock, change, lock: only the new reserve has tonight's bonus", function()
		local SK, W, id = setup()
		local R = SK.Reserves
		pick(SK, W, id, CAT, { DEATHBRINGER })
		assert.is_truthy(lock(SK, id))
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		W.advance(10)
		assert.is_truthy(R:Lock(id, true))
		local undid = false
		for _, p in ipairs(W.prints) do if p:find("taken back off for 1 player", 1, true) then undid = true end end
		assert.is_true(undid)
		W.advance(10)
		pick(SK, W, id, CAT, { SHARD })
		W.advance(10)
		assert.is_truthy(lock(SK, id))
		local st = R:State()
		assert.equal(0, R.PointsOf(st, CAT, DEATHBRINGER))
		assert.equal(10, R.PointsOf(st, CAT, SHARD))
		-- Points from earlier nights stay through an unlock.
		assert.equal(1, #R.NightEntries(R:Get(), st, id))
	end)

	it("an unlock that's never relocked leaves End of night to save it", function()
		local SK, W, id = setup()
		local R, LN = SK.Reserves, SK.LootNight
		pick(SK, W, id, CAT, { DEATHBRINGER })
		local night = LN:Night(id, true)
		assert.is_truthy(lock(SK, id))
		assert.truthy(night.saved)
		W.advance(10)
		assert.is_truthy(R:Lock(id, true))
		assert.is_nil(night.saved)
		assert.equal(0, R.PointsOf(R:State(), CAT, DEATHBRINGER))
		LN:NoteRaid(night)
		assert.is_truthy(LN:SaveNight(id))
		assert.equal(10, R.PointsOf(R:State(), CAT, DEATHBRINGER))
	end)

	it("the same item twice shows ×2, not twice", function()
		local SK = setup()
		H.loadUI(SK)
		local LT, LN, RV = SK.LootTab, SK.LootNight, SK.ReserveSync
		assert.equal("", LT.TimesText(1))
		assert.equal(" ×3", LT.TimesText(3))
		assert.equal("A ×2, B", LT.PicksText({ 1, 2, 1 }, function(i) return i == 1 and "A" or "B" end))
		assert.equal("Cover: reserved by Cat ×2 (20), Bob. Points count on MS rolls.",
			LN.PostText("Cover", { { name = "Cat", count = 2, points = 20 }, { name = "Bob", count = 1 } }))
		assert.equal("Pip changed your reserves for Onyxia: now A ×2.",
			RV.ChangedText("Pip", nil, "Onyxia", { 1, 1 }, function() return "A" end))
		local items = LT.WhoItems({ item = 1, copies = 2, list = { 1, 1 }, name = "Cat" }, 2, function() return "B" end)
		assert.equal("Change one to B", items[1].text)
		assert.equal("Remove one of the 2", items[2].text)
		assert.same({ 1 }, LT.WhoChange({ item = 1, list = { 1, 1 } }, "remove"))
	end)
end)
