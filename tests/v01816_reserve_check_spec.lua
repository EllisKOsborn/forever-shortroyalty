-- v0.18.16 (owner: someone reserved an item that doesn't come from the
-- raid by typing its item ID; "block them if the reserves aren't from the
-- raid. they shouldn't be reservable full stop."): only the night's loot
-- list can be reserved, and a reserve on anything else never counts.
local H = require("tests.helpers.load")

local ME
local BOB, CAT = "Player-1-B", "Player-1-C"
local HEAD, BACKPACK, LINEN = 18423, 17966, 2589 -- two Onyxia drops, and Linen Cloth

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

describe("v0.18.16 only the raid's loot can be reserved", function()
	local SK, W, R, id
	before_each(function()
		SK, W = setup()
		R = SK.Reserves
		local e = SK.RaidBoard:Create("ony", W.now + 3600)
		id = e.id
		R:Add({ k = "p", raid = "ony", n = 2 }) -- two reserves a night
	end)

	local function ctx(who)
		return { now = W.now + 10, raidExists = R.RaidExists, canWrite = function(g) return g == who end }
	end

	it("refuses an item that doesn't drop there, however it's asked for", function()
		local ok, why = R:SetMyPicks(id, { LINEN })
		assert.is_nil(ok)
		assert.is_truthy(why:find("doesn't drop in this raid", 1, true))
		assert.is_nil(R:SetMyPicks(id, { HEAD, LINEN }))
		assert.same({}, R:MyPicks(id))
		assert.is_true(R:SetMyPicks(id, { HEAD, HEAD }))
		assert.same({ HEAD, HEAD }, R:MyPicks(id))
		assert.same({ LINEN }, R.NotFromRaid({ HEAD, LINEN }, R.EventLootSet(R:State(), R.Event(id))))
	end)

	it("one received from another game is kept but never counts: no reserve, no lock copy", function()
		local store = R:Get()
		assert(R.MergePick(store, { e = id, g = CAT, i = { LINEN, BACKPACK }, u = W.now }, ctx(CAT)))
		local st, ev = R:State(), R.Event(id)
		local picks = R.PicksOf(store, id, R.EventPicks(st, ev), R.EventLootSet(st, ev))
		assert.same({ [BACKPACK] = 1 }, picks[CAT])
		assert.same({}, R.ReservedBy(picks, LINEN))
		-- only off-list items: no reserve at all
		assert(R.MergePick(store, { e = id, g = BOB, i = { LINEN, LINEN }, u = W.now }, ctx(BOB)))
		picks = R.PicksOf(store, id, R.EventPicks(st, ev), R.EventLootSet(st, ev))
		assert.is_nil(picks[BOB])
		-- the off-list item doesn't use up a reserve: the limit counts listed ones
		assert(R.MergePick(store, { e = id, g = CAT, i = { LINEN, HEAD, BACKPACK }, u = W.now + 1 }, ctx(CAT)))
		picks = R.PicksOf(store, id, 2, R.EventLootSet(st, ev))
		assert.same({ [HEAD] = 1, [BACKPACK] = 1 }, picks[CAT])
		-- the officer's lock copies only listed items
		local lock = R:Lock(id, false, function() return true end, function() return true end)
		assert.same({ HEAD, BACKPACK }, lock.s[CAT])
		assert.is_nil(lock.s[BOB])
		assert.equal(0, #SK.errors)
	end)

	it("a drop learned tonight becomes reservable", function()
		assert.is_nil(R:SetMyPicks(id, { LINEN }))
		R:AddLoot("ony", LINEN)
		assert.is_true(R:SetMyPicks(id, { LINEN }))
	end)
end)
