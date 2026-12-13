-- v0.18.33 (owner, 13 Dec: "Make it so I can go to 0 on soft reserves in
-- the rules tab"). 0 reserves for an instance = nothing reservable there.
local H = require("tests.helpers.load")

local BOB = "Player-1-B"
local SHARD = 17064

local function setup(keys)
	local SK, W = H.load()
	local ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[ME] = true
	if keys then
		SK.Data.LOOT.barrow.items = { 900001, 900002 }
		local ev = SK.RaidBoard:Create(keys, W.now + 3 * 86400)
		return SK, W, ev.id, ME
	end
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(SK.RaidBoard:Get(), e, W.now, function() return true end))
	return SK, W, e.id, ME
end

describe("v0.18.33 zero reserves", function()
	it("an officer can set 0 and nothing can be reserved there", function()
		local SK, _, id = setup()
		local R = SK.Reserves
		assert.is_truthy(R:SetPicks("ony", 0))
		local st = R:State()
		assert.equal(0, R.PicksFor(st, "ony"))
		assert.equal(0, R.EventPicks(st, R.Event(id)))
		local ok, why = R:SetMyPicks(id, { SHARD })
		assert.is_nil(ok)
		assert.truthy(why:find("allows 0 reserves", 1, true))
		-- Back to 1: reserving works again.
		assert.is_truthy(R:SetPicks("ony", 1))
		assert.is_true(R:SetMyPicks(id, { SHARD }))
	end)

	it("received settings of 0 are accepted, below 0 refused", function()
		local SK = setup()
		local R = SK.Reserves
		assert.is_true((R.ValidEntry({ id = BOB .. ":1", by = BOB, c = 1, k = "p", raid = "ony", n = 0 }, 10)))
		assert.is_false((R.ValidEntry({ id = BOB .. ":2", by = BOB, c = 2, k = "p", raid = "ony", n = -1 }, 10)))
	end)

	it("the Loot page says so, and a two-instance night keeps the other's", function()
		local SK, _, id = setup({ "barrow", "ony" })
		local R = SK.Reserves
		H.loadUI(SK)
		assert.is_truthy(R:SetPicks("ony", 0))
		local st = R:State()
		local lim = R.EventLimits(st, R.Event(id))
		assert.equal(0, lim.ony)
		assert.equal(1, lim.barrow)
		assert.equal(1, R.EventPicks(st, R.Event(id)))
		local ok, why = R:SetMyPicks(id, { SHARD })
		assert.is_nil(ok)
		assert.truthy(why:find("allows 0", 1, true))
		-- One instance at 0: the page says no reserves.
		local SK2, _, id2 = setup()
		H.loadUI(SK2)
		assert.is_truthy(SK2.Reserves:SetPicks("ony", 0))
		local LT = SK2.LootTab
		SK2.MainFrame:Open("loot")
		LT:ShowRaid(id2)
		assert.truthy(LT.mineLine:GetText():find("No soft reserves", 1, true))
		assert.is_true(LT.reserveBtn.disabled)
	end)
end)
