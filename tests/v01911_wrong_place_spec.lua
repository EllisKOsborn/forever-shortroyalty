-- v0.19.11 (owner, 28 Dec, History screenshot: "on loot, why is it showing
-- UBRS loot in hyjal?"): an officer's UBRS run on the evening of a Hyjal
-- raid put UBRS drops on Hyjal's loot list.
local H = require("tests.helpers.load")

local ME = "Player-1-A"
local CLOAK = 22269     -- Shadow Prowler's Cloak: on the UBRS list
local BELT = 16680      -- Beaststalker's Belt: rare, on no list
local NEW_EPIC = 299999 -- an epic no list has yet
local WRIT = 299998     -- a rare no list has

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.now = os.time({ year = 2026, month = 12, day = 28, hour = 21 })
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[ME] = true
	W.raid = { { name = "Pip", guid = ME } }
	return SK, W
end

describe("v0.19.11 a raid learns only its own drops", function()
	local SK, W, R, LN, ev
	before_each(function()
		SK, W = setup()
		R, LN = SK.Reserves, SK.LootNight
		ev = assert(SK.RaidBoard:Create("hyjal", W.now + 1800))
	end)

	local function learned(key, i)
		local loot = R:State().loot[key]
		return loot ~= nil and loot[i] ~= nil
	end

	it("in a dungeon on a raid evening: nothing is listed, learned or counted", function()
		W.instance = "party"
		W.loot = { { itemID = CLOAK, quality = 3 }, { itemID = NEW_EPIC, quality = 4 } }
		W.fire("LOOT_OPENED")
		W.fire("ENCOUNTER_END", 1, "Drakkisath", 9, 10, 1)
		assert.is_false(learned("hyjal", CLOAK))
		assert.is_false(learned("hyjal", NEW_EPIC))
		local night = LN:Night(ev.id)
		assert.is_true(night == nil or (#night.drops == 0 and #night.kills == 0 and next(night.seen) == nil))
	end)

	it("in the raid: a new epic is learned, rares and other lists' items aren't (they can still be rolled)", function()
		W.instance = "raid"
		W.loot = { { itemID = CLOAK, quality = 4 }, { itemID = WRIT, quality = 3 }, { itemID = NEW_EPIC, quality = 4 } }
		W.fire("LOOT_OPENED")
		assert.is_true(learned("hyjal", NEW_EPIC))
		assert.is_false(learned("hyjal", CLOAK))
		assert.is_false(learned("hyjal", WRIT))
		assert.equal(3, #LN:Night(ev.id).drops)
	end)

	it("outdoors (a corpse on the way): listed for a roll, never learned", function()
		W.instance = nil
		W.loot = { { itemID = NEW_EPIC, quality = 4 } }
		W.fire("LOOT_OPENED")
		assert.is_false(learned("hyjal", NEW_EPIC))
	end)

	it("officers can still add anything by hand", function()
		assert.is_truthy(R:AddLoot("hyjal", WRIT))
		assert.is_true(learned("hyjal", WRIT))
	end)
end)

describe("v0.19.11 taking the wrong ones off", function()
	it("pure: learned entries from another list, or rare and unlisted; not hand-added, epic, unknown or undone", function()
		local SK = setup()
		local R = SK.Reserves
		local data = { hyjal = { status = "forever", items = { 1 } }, ubrs = { status = "classic", items = { 2, 9 } } }
		local q = { [1] = 4, [2] = 4, [3] = 3, [4] = 4, [6] = 3, [7] = 3 }
		local function l(c, i, r, raid) return { id = "e" .. c, c = c, k = "l", raid = raid or "hyjal", i = i, r = r } end
		local store = { ledger = {} }
		for _, e in ipairs({ l(1, 1), l(2, 2), l(3, 3), l(4, 4), l(5, 5), l(6, 6, R.HAND_REASON), l(7, 7), l(8, 3, nil, "ubrs"),
			l(9, 9, R.HAND_REASON) }) do store.ledger[e.id] = e end
		local ids, unknown = R.ToRetire(store, { undone = { e7 = "x" } }, data, { "hyjal", "ubrs" }, nil, function(i) return q[i] end)
		assert.same({ "e2", "e3" }, ids)
		assert.equal(1, unknown) -- item 5: the game hasn't said its quality yet
	end)

	it("an officer's game takes them off once, out of the History unless searched", function()
		local SK, W = setup()
		local R = SK.Reserves
		-- The game loads these only when asked (0.2 s later in the stub).
		for i, q in pairs({ [BELT] = 3, [NEW_EPIC] = 4, [WRIT] = 3 }) do W.itemNames[i], W.itemQuality[i] = "Item " .. i, q end
		-- What an older officer's addon learned (no reason).
		for _, i in ipairs({ CLOAK, BELT, NEW_EPIC }) do assert(R:Add({ k = "l", raid = "hyjal", i = i })) end
		assert(R:AddLoot("hyjal", WRIT))
		for _ = 1, 12 do W.advance(3600); R:PublishBundled() end
		local set = {}
		for _, i in ipairs((R.LootList(R:State(), "hyjal"))) do set[i] = true end
		assert.is_nil(set[CLOAK])
		assert.is_nil(set[BELT])
		assert.is_true(set[NEW_EPIC])
		assert.is_true(set[WRIT])
		assert.equal(0, R:PublishBundled())
		H.loadUI(SK)
		local function rows(query)
			local n = 0
			for _, r in ipairs(SK.LootTab.HistoryRows(R:Get(), R:State(), ME, "all", query, nil,
				function(i) return i == CLOAK and "Shadow Prowler's Cloak" or "other" end)) do
				if r.e.i == CLOAK and r.e.raid == "hyjal" then n = n + 1 end
			end
			return n
		end
		assert.equal(0, rows(nil))
		assert.equal(1, rows("prowler"))
	end)

	it("one an officer undoes by hand still shows, crossed out", function()
		local SK = setup()
		local R = SK.Reserves
		local e = assert(R:AddLoot("hyjal", WRIT))
		assert(R:Undo(e.id))
		H.loadUI(SK)
		local rows = SK.LootTab.HistoryRows(R:Get(), R:State(), ME, "all", nil, nil, function() return "x" end)
		assert.equal(2, #rows)
	end)
end)
