-- v0.18.28 (owner, 13 Dec, screenshot of Who reserved what: "item 16914",
-- "item 16939": "why are items showing like this then?"). Netherwind Crown
-- and Dragonstalker's Helm were on the bundled Onyxia list (the original
-- game's) until v0.18.22 took softres.it's Forever list; an officer's addon
-- had shared them through the History, so they stayed reservable, and the
-- addon had forgotten their names.
local H = require("tests.helpers.load")

local ME
local CAT = "Player-1-C"
local CROWN, DSHELM, HEAD = 16914, 16939, 18423

local function setup(rank)
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, rank or { rank = "Officer", rankIndex = 1 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

describe("v0.18.28 items that left a loot list", function()
	it("keep their names, marked as no longer on a list", function()
		local SK = setup()
		local look = SK.Reserves.ItemLook(CROWN)
		assert.equal("Netherwind Crown", look.name)
		assert.is_true(look.old)
		assert.is_false(look.listed)
		assert.equal("Dragonstalker's Helm", SK.Reserves.ItemLook(DSHELM).name)
		-- and are on no list
		for _, key in ipairs({ "ony", "barrow", "hyjal", "ubrs" }) do
			for _, i in ipairs(SK.Data.LOOT[key].items) do
				assert.is_nil(SK.Data.LOOT_OLD[i], key .. " " .. i)
			end
		end
		H.loadUI(SK)
		assert.truthy(SK.LootTab.ItemText(CROWN, true):find("Netherwind Crown", 1, true))
	end)

	it("pure: only shared list items (not drops or pastes) of Forever's own lists, once", function()
		local SK = setup()
		local R = SK.Reserves
		local data = { ony = { status = "forever", items = { HEAD } }, ubrs = { status = "classic", items = { 1 } },
			empty = { status = "forever", items = {} } }
		local store = { ledger = {
			a = { id = "a", c = 1, k = "l", raid = "ony", i = CROWN, r = R.AUTO_REASON },
			b = { id = "b", c = 2, k = "l", raid = "ony", i = HEAD, r = R.AUTO_REASON }, -- still listed
			c = { id = "c", c = 3, k = "l", raid = "ony", i = DSHELM }, -- a drop seen in game
			d = { id = "d", c = 4, k = "l", raid = "ubrs", i = 2, r = R.AUTO_REASON }, -- not Forever's list
			e = { id = "e", c = 5, k = "l", raid = "empty", i = 3, r = R.AUTO_REASON }, -- empty list
			f = { id = "f", c = 6, k = "l", raid = "ony", i = DSHELM, r = R.AUTO_REASON },
			g = { id = "g", c = 7, k = "l", raid = "ony", i = 999, r = R.AUTO_REASON }, -- already undone
		} }
		local st = { undone = { g = "x1" } }
		assert.same({ "a", "f" }, R.ToRetire(store, st, data, { "ony", "ubrs", "empty" }))
		assert.same({ "a" }, R.ToRetire(store, st, data, { "ony" }, 1))
		assert.same({}, R.ToRetire(store, st, data, { "ubrs" }))
	end)

	it("an officer's addon takes them off; their reserves stop counting; never shared again", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev = SK.RaidBoard:Create("ony", W.now + 3 * 86400)
		-- What an older officer's addon shared (v0.18.3-v0.18.21 lists).
		assert(R:Add({ k = "l", raid = "ony", i = CROWN, r = R.AUTO_REASON }))
		assert(R:Add({ k = "l", raid = "ony", i = DSHELM, r = R.AUTO_REASON }))
		local store = R:Get()
		assert(R.MergePick(store, { e = ev.id, g = CAT, i = { CROWN }, u = W.now },
			{ now = W.now + 10, raidExists = R.RaidExists, canWrite = function(g) return g == CAT end }))
		local function catPicks()
			local st, e = R:State(), R.Event(ev.id)
			return R.PicksOf(R:Get(), ev.id, R.EventPicks(st, e), R.EventLootSet(st, e))[CAT]
		end
		assert.same({ [CROWN] = 1 }, catPicks())
		W.advance(3600)
		local n, total = R:PublishBundled(), 0
		while n > 0 do total = total + n; W.advance(3600); n = R:PublishBundled() end
		local list = {}
		for _, i in ipairs((R.LootList(R:State(), "ony"))) do list[i] = true end
		assert.is_nil(list[CROWN])
		assert.is_nil(list[DSHELM])
		assert.is_true(list[HEAD])
		assert.is_nil(catPicks()) -- Cat has nothing reserved now: the reminder asks again
		-- Taken off with the reason; kept out of the History list unless searched.
		local undos = 0
		for _, e in pairs(R:Get().ledger) do
			if e.k == "x" and e.r == R.RETIRE_REASON then undos = undos + 1 end
		end
		assert.equal(2, undos)
		H.loadUI(SK)
		local rows = SK.LootTab.HistoryRows(R:Get(), R:State(), ME, "all", nil, nil, function(i) return R.ItemLook(i).name end)
		for _, r in ipairs(rows) do
			assert.is_false(r.e.k == "x" and r.e.r == R.RETIRE_REASON)
		end
		assert.equal(0, R:PublishBundled())
		assert.same({}, R.ToPublish(R:Get(), { ony = { items = { CROWN } } }, { "ony" }))
	end)

	it("a member's addon doesn't", function()
		local SK = setup({ rank = "Member", rankIndex = 4 })
		assert.equal(0, SK.Reserves:PublishBundled())
	end)
end)
