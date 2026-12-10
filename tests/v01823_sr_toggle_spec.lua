-- v0.18.23 (owner, 10 Dec: "we maybe want to pause SR for the first few
-- raids. can we add a toggle for SR for each raid?"): officers turn soft
-- reserves off (and back on) per raid, or for the rest of a series.
local H = require("tests.helpers.load")

local ME
local BOB, CAT = "Player-1-B", "Player-1-C"
local HEAD, BACKPACK = 18423, 17966 -- two Onyxia drops
local DAY = 86400

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip Hocus", ME, { rank = "Officer", rankIndex = 1, class = "WARRIOR", level = 60 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2, class = "PRIEST", level = 60 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4, class = "MAGE", level = 60 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[ME] = true
	return SK, W
end

local function copyOf(t)
	local out = {}
	for k, v in pairs(t) do out[k] = v end
	return out
end

describe("v0.18.23 soft reserves off for a raid", function()
	it("is on unless marked, and checks the flag it receives", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", W.now + DAY)
		assert.is_false(B.ReservesOff(e))
		assert.is_false(B.ReservesOff(nil))
		local c = copyOf(e)
		c.ns = "yes"
		assert.same({ false, "bad reserves flag" }, { B.ValidEvent(c, W.now) })
		c.ns = true
		assert.is_true((B.ValidEvent(c, W.now)))
		assert.is_true(B.ReservesOff(c))
	end)

	it("officers switch a raid, or the rest of its series; members and alt runs can't", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local list = B:CreateSeries({ "ony" }, W.now + DAY, 4)
		local before = B.Digest(B:Get())[list[1].id]
		assert.equal(1, B:SetReserves(list[1].id, false))
		assert.is_true(B:Get().events[list[1].id].ns)
		assert.not_equal(before, B.Digest(B:Get())[list[1].id])
		assert.equal(0, B:SetReserves(list[1].id, false)) -- already off
		assert.equal(3, B:SetReserves(list[2].id, false, true)) -- 2, 3 and 4
		for i = 1, 4 do assert.is_true(B.ReservesOff(B:Get().events[list[i].id])) end
		assert.equal(2, B:SetReserves(list[3].id, true, true)) -- back on from week 3
		assert.is_true(B.ReservesOff(B:Get().events[list[2].id]))
		assert.is_nil(B:Get().events[list[3].id].ns)
		assert.is_nil(B:Get().events[list[4].id].ns)
		W.player.guid = CAT
		assert.is_nil((B:SetReserves(list[3].id, false)))
		local alt = B:Create("ony", W.now + DAY) -- a member's alt run (g)
		W.player.guid = ME
		assert.same({ nil, "groups have no soft reserves" }, { B:SetReserves(alt.id, false) })
	end)

	it("nothing can be reserved, nobody's reserves count, no bonus; back on brings them back", function()
		local SK, W = setup()
		local B, R = SK.RaidBoard, SK.Reserves
		local e = B:Create("ony", W.now + 3600)
		R:Add({ k = "p", raid = "ony", n = 2 })
		assert.is_true(R:SetMyPicks(e.id, { HEAD, BACKPACK }))
		assert(R.MergePick(R:Get(), { e = e.id, g = CAT, i = { HEAD }, u = W.now },
			{ now = W.now + 10, raidExists = R.RaidExists, canWrite = function() return true end }))
		B:SetReserves(e.id, false)
		local st, ev = R:State(), R.Event(e.id)
		assert.equal(0, R.EventPicks(st, ev))
		assert.same({}, R.PicksOf(R:Get(), e.id, R.EventPicks(st, ev), R.EventLootSet(st, ev)))
		assert.same({ nil, "soft reserves are off for this raid" }, { R:SetMyPicks(e.id, { HEAD }) })
		assert.is_true(R:SetMyPicks(e.id, {})) -- clearing still works
		-- the night: nobody gets a bonus
		local _, grants = SK.LootNight.EndRows({ e = e.id, seen = { [ME] = true, [CAT] = true }, won = {} },
			R.PicksOf(R:Get(), e.id, R.EventPicks(st, ev), R.EventLootSet(st, ev)), nil)
		assert.same({}, grants)
		-- back on: Cat's reserve counts again
		B:SetReserves(e.id, true)
		ev = R.Event(e.id)
		assert.equal(2, R.EventPicks(st, ev))
		local picks = R.PicksOf(R:Get(), e.id, R.EventPicks(st, ev), R.EventLootSet(st, ev))
		assert.same({ [HEAD] = 1 }, picks[CAT])
		assert.equal(0, #SK.errors)
	end)

	it("a copy without the flag (older version) never turns reserves back on, and is answered", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", W.now + DAY)
		B:SetReserves(e.id, false)
		local isLead = function(g) return B.CanLead(g) end
		local isMember = function(g) return SK.Identity:IsMember(g) end
		local old = copyOf(B:Get().events[e.id])
		old.ns = nil
		assert.same({ false, "not newer" }, { B.MergeEvent(B:Get(), old, W.now, isLead, isMember) })
		assert.is_true(B:Get().events[e.id].ns)
		-- ours lost it, a copy of the same time has it
		B:Get().events[e.id].ns = nil
		local new = copyOf(B:Get().events[e.id])
		new.ns = true
		assert.is_true((B.MergeEvent(B:Get(), new, W.now, isLead, isMember)))
		assert.is_true(B:Get().events[e.id].ns)
		-- hearing the older copy on the channel: we answer with ours
		local sent = H.captureSends(SK)
		W.advance(SK.RaidSync.CHANGE_DELAY + 1)
		SK.Sync:Flush()
		for i = #sent, 1, -1 do sent[i] = nil end
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", { e = { old } }, BOB), "GUILD", "Bob Stout")
		W.advance(SK.RaidSync.ANSWER_MAX + 1)
		SK.Sync:Flush()
		local got
		for _, x in ipairs(sent) do
			if x.msg.t == "RB" then for _, it in ipairs(x.msg.e or {}) do if it.id == e.id then got = it end end end
		end
		assert.is_true(got and got.ns)
		assert.equal(0, #SK.errors)
	end)

	it("no reserve pop-up for a raid with reserves off", function()
		local SK, W = setup()
		H.loadUI(SK)
		local Rem, B, R = SK.ReserveReminder, SK.RaidBoard, SK.Reserves
		local e = B:Create("ony", W.now + DAY)
		B:SignUp(e.id, "y", "DPS")
		local function mine()
			for _, r in ipairs(Rem.Raids(W.now, ME)) do if r.ev.id == e.id then return r end end
		end
		assert.equal(1, mine().limit)
		B:SetReserves(e.id, false)
		assert.equal(0, mine().limit)
		assert.is_nil(Rem.Pick({ mine() }, W.now, false, nil, false))
		assert.equal(0, R.EventPicks(R:State(), e))
	end)

	it("the Raids page shows it and the ··· menu switches it; the Loot page says so", function()
		local SK, W = setup()
		H.loadUI(SK)
		local B, RT, LT = SK.RaidBoard, SK.RaidsTab, SK.LootTab
		-- pure bits
		assert.same({}, RT.ReserveItems({ raid = "ony", g = true }, 3))
		local items = RT.ReserveItems({ raid = "ony" }, 3)
		assert.equal(2, #items)
		assert.is_false(items[1].on)
		assert.truthy(items[1].text:find("off", 1, true))
		assert.truthy(items[2].text:find("and the 2 later", 1, true))
		assert.is_true(RT.ReserveItems({ raid = "ony", ns = true }, 1)[1].on)
		assert.truthy(RT.KindText({ raid = "ony", ns = true }):find("SR off", 1, true))
		assert.is_nil(RT.KindText({ raid = "ony" }):find("SR off", 1, true))
		-- the raid page
		local e = B:Create("ony", W.now + DAY)
		B:SignUp(e.id, "y", "DPS")
		SK.DB.settings.raidsView = "upcoming"
		SK.MainFrame:Open("raids")
		RT.selected = e.id
		RT:Refresh()
		assert.is_true(RT.reserveBtn:IsShown())
		local found
		for _, it in ipairs(RT:DetailOptions()) do
			if it.text:find("soft reserves off", 1, true) then found = it end
		end
		assert.truthy(found)
		found.onClick()
		assert.is_true(B:Get().events[e.id].ns)
		assert.truthy(RT.sub:GetText():find("SR off", 1, true))
		assert.is_false(RT.reserveBtn:IsShown())
		local row
		for _, r in ipairs(RT.EventRows(B:Get(), W.now, ME)) do if r.id == e.id then row = r end end
		assert.truthy(table.concat(RT.EventTipLines(row), "\n"):find("Soft reserves off", 1, true))
		-- the Loot page
		LT:ShowRaid(e.id)
		assert.truthy(LT.mineLine:GetText():find("Soft reserves are off", 1, true))
		assert.is_true(LT.reserveBtn.disabled == true or LT.reserveBtn:IsEnabled() == false)
		-- and back on from the menu
		found = nil
		for _, it in ipairs(RT:DetailOptions()) do
			if it.text:find("back on", 1, true) then found = it end
		end
		assert.truthy(found)
		found.onClick()
		assert.is_nil(B:Get().events[e.id].ns)
		assert.equal(0, #SK.errors)
	end)
end)
