-- v0.18.34 (owner, 14 Dec: a reserve made before Onyxia was set to 0 still
-- showed; "This should remove any SRs that are already there if we change
-- the reserves to 0 for that raid").
local H = require("tests.helpers.load")

local BOB = "Player-1-B"
local SHARD = 17064

local function setup()
	local SK, W = H.load()
	local ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[ME] = true
	SK.Data.LOOT.barrow.items = { 900001, 900002 }
	local ev = SK.RaidBoard:Create({ "barrow", "ony" }, W.now + 3 * 86400)
	return SK, W, ev.id, ME
end

describe("v0.18.34 reserves over the number come off", function()
	it("cuts a list to each instance's number, in the order reserved", function()
		local R = H.load().Reserves
		local allowed = { [1] = "a", [2] = "a", [3] = "b" }
		local kept, dropped = R.TrimToLimits({ 1, 3, 2, 99 }, allowed, { a = 1, b = 0 })
		assert.same({ 1, 99 }, kept)
		assert.same({ 3, 2 }, dropped)
	end)

	it("setting Onyxia to 0 takes an earlier Onyxia reserve off for good", function()
		local SK, W, id, ME = setup()
		local R = SK.Reserves
		assert.is_true(R:SetMyPicks(id, { 900001, SHARD }))
		assert.is_truthy(R:SetPicks("ony", 0))
		-- Shown at once without it (it never counted).
		assert.same({ 900001 }, R:MyPicks(id))
		W.prints = {}
		assert.equal(1, R:TrimMine())
		assert.same({ 900001 }, R:Get().picks[id][ME].i)
		assert.truthy(table.concat(W.prints, "\n"):find("was taken off: officers set Onyxia's Lair to 0 reserves", 1, true))
		-- Back to 1: it doesn't come back.
		assert.is_truthy(R:SetPicks("ony", 1))
		assert.same({ 900001 }, R:MyPicks(id))
		assert.equal(0, R:TrimMine())
	end)

	it("happens by itself after the number changes", function()
		local SK, W, id, ME = setup()
		local R = SK.Reserves
		R:OnLogin()
		assert.is_true(R:SetMyPicks(id, { SHARD }))
		assert.is_truthy(R:SetPicks("ony", 0))
		W.advance(R.TRIM_DELAY + 1)
		assert.same({}, R:Get().picks[id][ME].i)
	end)

	it("leaves locked nights and nights with soft reserves off alone", function()
		local SK, _, id, ME = setup()
		local R = SK.Reserves
		assert.is_true(R:SetMyPicks(id, { SHARD }))
		assert.is_truthy(R:Lock(id, false, function() return true end, function() return true end))
		assert.is_truthy(R:SetPicks("ony", 0))
		assert.equal(0, R:TrimMine())
		assert.same({ SHARD }, R:Get().picks[id][ME].i)
		assert.is_truthy(R:Lock(id, true))
		assert.is_truthy(SK.RaidBoard:SetReserves(id, false))
		assert.equal(0, R:TrimMine())
		assert.same({ SHARD }, R:Get().picks[id][ME].i)
	end)
end)

-- v0.18.34 (owner, 14 Dec: "Codex's and books, grimoires, tomes etcetc
-- should be removed from the loot list").
describe("v0.18.34 class spell books aren't loot", function()
	it("the bundled lists hold none", function()
		local SK = H.load()
		for key, list in pairs(SK.Data.LOOT) do
			for _, id in ipairs(list.items or {}) do
				local look = SK.Data.LOOT_ITEMS[id]
				local name = look and look.name or ""
				assert.is_falsy(not look.slot and (name:find("^Book") or name:find("^Codex") or name:find("^Grimoire")
					or name:find("^Tome") or name:find("^Tablet")), key .. ": " .. name)
			end
		end
	end)

	it("a book learned from a drop or added by hand stays off the list", function()
		local SK, W = H.load()
		local R = SK.Reserves
		W.items[17414] = { "", 9, 0 }       -- Codex: Prayer of Fortitude II
		W.items[12717] = { "", 9, 4 }       -- Plans: Lionheart Helm
		W.items[17067] = { "INVTYPE_HOLDABLE", 4, 0 } -- Ancient Cornerstone Grimoire
		local st = { loot = { ony = { [17414] = true, [12717] = true, [17067] = true } } }
		local set = {}
		for _, i in ipairs((R.LootList(st, "ony", {}))) do set[i] = true end
		assert.is_nil(set[17414])
		assert.is_true(set[12717])
		assert.is_true(set[17067])
		assert.is_true(R.IsSpellBook(17414))
		assert.is_false(R.IsSpellBook(12717))
	end)
end)
