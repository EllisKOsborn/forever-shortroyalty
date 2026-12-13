-- v0.18.29 (Nuhra, officer, 13 Dec: "Give me the option as officer to
-- remove/change someone's SR"). Officers click a row in Loot -> Reserves ->
-- Who reserved what: change it to the item picked on the left, remove it,
-- or remove all of that player's reserves; also after the lock.
local H = require("tests.helpers.load")

local ME
local CAT = "Player-1-C"
local NUHRA = "Player-1-N"

local function setup(rank)
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, rank or { rank = "Officer", rankIndex = 1 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Nuhra Moon", NUHRA, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function printed(W, text)
	for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
	return false
end

-- Two items on Onyxia's list, the night, and Cat's reserves on it.
local function night(SK, W)
	local R = SK.Reserves
	local ev = SK.RaidBoard:Create("ony", W.now + 3 * 86400)
	local items = SK.Data.LOOT.ony.items
	local A, B = items[1], items[2]
	if SK.RaidBoard.CanLead(SK.Compat.PlayerGUID()) then assert(R:SetPicks("ony", 2)) end
	assert(R.MergePick(R:Get(), { e = ev.id, g = CAT, i = { A, B }, u = W.now },
		{ now = W.now + 10, raidExists = R.RaidExists, canWrite = function(g) return g == CAT end }))
	local function catPicks()
		local st, e = R:State(), R.Event(ev.id)
		return R.PicksOf(R:Get(), ev.id, R.EventPicks(st, e), R.EventLootSet(st, e))[CAT]
	end
	return ev, A, B, catPicks
end

describe("v0.18.29 officers change someone's reserves", function()
	it("pure: one copy of the item taken out or swapped", function()
		local SK = setup()
		local R = SK.Reserves
		assert.same({ 2, 1 }, (R.ChangePick({ 1, 2, 1 }, 1)))
		assert.same({ 3, 2, 1 }, (R.ChangePick({ 1, 2, 1 }, 1, 3)))
		local out, done = R.ChangePick({ 1, 2 }, 9)
		assert.same({ 1, 2 }, out)
		assert.is_false(done)
		assert.same({}, (R.ChangePick(nil, 1)))
	end)

	it("an officer changes and removes a member's reserve; the change is marked", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, A, B, catPicks = night(SK, W)
		local C = SK.Data.LOOT.ony.items[3]
		W.advance(5)
		assert.is_true(R:SetPicksFor(ev.id, CAT, R.ChangePick({ A, B }, A, C)))
		assert.same({ [C] = 1, [B] = 1 }, catPicks())
		assert.equal(ME, R.PickBy(R:Get(), ev.id, CAT))
		assert.is_true(R:SetPicksFor(ev.id, CAT, {}))
		assert.is_nil(catPicks())
		-- Still only the raid's loot, and the raid's limit.
		local ok, why = R:SetPicksFor(ev.id, CAT, { 12345 })
		assert.is_nil(ok)
		assert.truthy(why:find("doesn't drop in this raid", 1, true))
		ok, why = R:SetPicksFor(ev.id, CAT, { A, B, C })
		assert.is_nil(ok)
		assert.truthy(why:find("allows 2", 1, true))
		-- My own reserves aren't marked as changed by someone else.
		assert(R:SetMyPicks(ev.id, { A }))
		assert.is_nil(R.PickBy(R:Get(), ev.id, ME))
	end)

	it("a member can't change someone else's", function()
		local SK, W = setup({ rank = "Member", rankIndex = 4 })
		local ev = SK.RaidBoard:Create("ubrs", W.now + 86400)
		local A = SK.Data.LOOT.ubrs.items[1]
		local ok, why = SK.Reserves:SetPicksFor(ev.id, CAT, { A })
		assert.is_nil(ok)
		assert.truthy(why:find("only officers", 1, true))
	end)

	it("after the lock: the officer's change counts, without locking again", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, A, B, catPicks = night(SK, W)
		W.advance(5)
		assert(R:Lock(ev.id, false, function() return true end, function() return true end))
		assert.same({ [A] = 1, [B] = 1 }, catPicks())
		local lockU = R:Get().locks[ev.id].u
		-- The same second as the lock still lands after it.
		assert.is_true(R:SetPicksFor(ev.id, CAT, { B }))
		assert.same({ [B] = 1 }, catPicks())
		assert.is_true(R:Get().picks[ev.id][CAT].u > lockU)
		assert.equal(lockU, R:Get().locks[ev.id].u) -- the lock itself is unchanged
	end)

	it("a member's reserve claiming an officer's change is stored without it", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, A, B, catPicks = night(SK, W)
		W.advance(5)
		assert(R:Lock(ev.id, false, function() return true end, function() return true end))
		local store = R:Get()
		-- Sent by Cat with b = an officer, dated after the lock: refused (locked).
		local ok, why = R.MergePick(store, { e = ev.id, g = CAT, i = { A }, u = W.now + 60, b = NUHRA },
			{ now = W.now, raidExists = R.RaidExists, officer = false, canWrite = function(g) return g == CAT end })
		assert.is_false(ok)
		assert.equal("locked", why)
		assert.same({ [A] = 1, [B] = 1 }, catPicks())
		-- Before a lock, b from a member is dropped.
		local ev2 = SK.RaidBoard:Create("ony", W.now + 10 * 86400)
		assert(R.MergePick(store, { e = ev2.id, g = CAT, i = { A }, u = W.now, b = NUHRA },
			{ now = W.now, raidExists = R.RaidExists, officer = false, canWrite = function(g) return g == CAT end }))
		assert.is_nil(store.picks[ev2.id][CAT].b)
		assert.is_false(R.ValidPick({ e = ev2.id, g = CAT, i = {}, u = W.now, b = 5 }, W.now))
	end)

	it("the change is sent with the officer, and the player is told in chat", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, A, B = night(SK, W)
		W.advance(5)
		assert(R:SetPicksFor(ev.id, CAT, { B }))
		local sent
		local real = SK.Sync.Enqueue
		SK.Sync.Enqueue = function(_, _, _, _, _, msg) if msg.t == "LP" then sent = msg end return true end
		SK.ReserveSync:SendPending()
		SK.Sync.Enqueue = real
		assert.truthy(sent)
		local q
		for _, p in ipairs(sent.q) do if p.g == CAT then q = p end end
		assert.equal(ME, q.b)
		assert.same({ B }, q.i)

		-- Cat's game hears it from an officer (Nuhra here).
		local SK2, W2 = H.load()
		W2.player.guid = CAT
		W2.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
		W2.member("Nuhra Moon", NUHRA, { rank = "Officer", rankIndex = 1 })
		SK2.Identity:ReadRoster()
		local ev2 = SK2.RaidBoard:Create("ony", W2.now + 3 * 86400)
		-- (a member can't make the raid: copy it in as the officer's)
		if not ev2 then
			local e = {}
			for k, v in pairs(ev) do e[k] = v end
			e.by, e.u = NUHRA, W2.now
			SK2.RaidBoard:Get().events[e.id] = e
			ev2 = e
		end
		SK2.ReserveSync:HandleLP({ q = { { e = ev2.id, g = CAT, i = { B }, u = W2.now, b = NUHRA } } }, NUHRA)
		assert.equal(NUHRA, SK2.Reserves.PickBy(SK2.Reserves:Get(), ev2.id, CAT))
		assert.is_true(printed(W2, "Nuhra Moon changed your reserves for"))
		-- From Cat herself, no line and no mark.
		local before = #W2.prints
		SK2.ReserveSync:HandleLP({ q = { { e = ev2.id, g = CAT, i = { A }, u = W2.now + 1, b = NUHRA } } }, CAT)
		assert.equal(before, #W2.prints)
	end)

	it("pure wording of the chat line", function()
		local SK = setup()
		local RV = SK.ReserveSync
		local name = function(i) return "I" .. i end
		assert.equal("Nuhra changed your reserves for Onyxia: now I1, I2.", RV.ChangedText("Nuhra", nil, "Onyxia", { 1, 2 }, name))
		assert.equal("Nuhra changed Alt's reserves for Onyxia: all removed.", RV.ChangedText("Nuhra", "Alt", "Onyxia", {}, name))
	end)

	it("UI: an officer's menu on Who reserved what", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, A, B, catPicks = night(SK, W)
		local C = SK.Data.LOOT.ony.items[3]
		H.loadUI(SK)
		local LT = SK.LootTab
		local nameFn = function(i) return "I" .. i end
		local r = { guid = CAT, item = A, name = "Cat Nip", list = { A, B } }
		local texts = {}
		for _, it in ipairs(LT.WhoItems(r, C, nameFn)) do texts[#texts + 1] = it.text end
		assert.same({ "Change to I" .. C, "Remove this reserve", "Remove all of Cat Nip's reserves", "Open their character" }, texts)
		-- Nothing picked on the left (or the same item): no change entry.
		assert.equal("Remove this reserve", LT.WhoItems(r, A, nameFn)[1].text)
		assert.equal(3, #LT.WhoItems({ guid = CAT, item = A, name = "Cat Nip", list = { A } }, nil, nameFn) + 1)
		assert.same({ C, B }, LT.WhoChange(r, "change", C))
		assert.same({ B }, LT.WhoChange(r, "remove"))
		assert.same({}, LT.WhoChange(r, "clear"))

		-- On the page: the row menu changes it.
		SK.MainFrame:Open("loot")
		LT:Show("reserves")
		LT.raidID, LT.item = ev.id, C
		LT:Refresh()
		local row
		for _, x in ipairs(LT.whoList.items or {}) do if x.guid == CAT and x.item == A then row = x end end
		assert.truthy(row)
		local want = { A, B }
		table.sort(want)
		assert.same(want, row.list)
		LT:OpenWhoMenu(LT.whoList, row)
		assert.is_true(LT.whoMenu:Run("Change to " .. R.ItemLook(C).name))
		assert.same({ [C] = 1, [B] = 1 }, catPicks())
		assert.is_true(printed(W, "Cat Nip's reserve is now"))
		LT:Refresh()
		for _, x in ipairs(LT.whoList.items or {}) do
			if x.guid == CAT then assert.equal(ME, x.by) end
		end
	end)
end)

-- v0.18.29 (owner, 13 Dec: "if there's a barrow deeps and onyxia run on the
-- same calendar event … currently, its only giving 1 SR").
describe("v0.18.29 a night with two instances", function()
	local function both(SK, W, barrowN, onyN)
		local R = SK.Reserves
		SK.Data.LOOT.barrow.items = { 900001, 900002 }
		local ev = SK.RaidBoard:Create({ "barrow", "ony" }, W.now + 3 * 86400)
		assert(ev, "night made")
		if barrowN then assert(R:SetPicks("barrow", barrowN)) end
		if onyN then assert(R:SetPicks("ony", onyN)) end
		return ev, SK.Data.LOOT.ony.items
	end

	it("each instance keeps its own reserves: 1 + 1 = 2", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, ony = both(SK, W)
		local e = R.Event(ev.id)
		assert.same({ barrow = 1, ony = 1 }, R.EventLimits(R:State(), e))
		assert.equal(2, R.EventPicks(R:State(), e))
		-- One of each: fine.
		assert.is_true(R:SetMyPicks(ev.id, { 900001, ony[1] }))
		local st = R:State()
		assert.same({ [900001] = 1, [ony[1]] = 1 }, R.PicksOf(R:Get(), ev.id, R.EventLimits(st, e), R.EventLootSet(st, e))[ME])
		-- Two from Onyxia: refused, Onyxia allows 1.
		local ok, why = R:SetMyPicks(ev.id, { ony[1], ony[2] })
		assert.is_nil(ok)
		assert.equal("Onyxia's Lair allows 1 reserve", why)
	end)

	it("different limits per instance, and a received list counts per instance", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ev, ony = both(SK, W, 1, 2)
		local e = R.Event(ev.id)
		assert.equal(3, R.EventPicks(R:State(), e))
		assert.is_true(R:SetMyPicks(ev.id, { ony[1], ony[2], 900002 }))
		-- From an older game: two Barrow items. Only the first counts.
		assert(R.MergePick(R:Get(), { e = ev.id, g = CAT, i = { 900001, 900002, ony[1] }, u = W.now },
			{ now = W.now + 10, raidExists = R.RaidExists, canWrite = function(g) return g == CAT end }))
		local st = R:State()
		local picks = R.PicksOf(R:Get(), ev.id, R.EventLimits(st, e), R.EventLootSet(st, e))
		assert.same({ [900001] = 1, [ony[1]] = 1 }, picks[CAT])
	end)

	it("pure: over a limit, and the label", function()
		local SK = setup()
		local R = SK.Reserves
		local allowed = { [1] = "barrow", [2] = "barrow", [3] = "ony" }
		assert.is_nil(R.OverLimit({ 1, 3 }, allowed, { barrow = 1, ony = 1 }))
		assert.same({ "barrow", 1 }, { R.OverLimit({ 1, 2, 3 }, allowed, { barrow = 1, ony = 1 }) })
		assert.same({ "*", 1 }, { R.OverLimit({ 1, 2 }, allowed, 1) })
		H.loadUI(SK)
		assert.equal("1 Barrow + 2 Onyxia", SK.LootTab.LimitText({ barrow = 1, ony = 2 }, { "barrow", "ony" }))
		assert.is_nil(SK.LootTab.LimitText({ ony = 2 }, { "ony" }))
	end)
end)
