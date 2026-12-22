-- v0.18.15: runs. One instance run by more than one team the same night
-- (two Barrow Deeps tens): run 2 uses groups 3-4 of the same slot list.
local H = require("tests.helpers.load")

local BOB, CAT = "Player-1-B", "Player-1-C"
local function R(i) return "Player-1-R" .. i end

local function setup(myRank)
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, myRank or { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stone", BOB, { rank = "Raid Leader", rankIndex = 2, class = "WARRIOR" })
	W.member("Cat Fern", CAT, { rank = "Member", rankIndex = 4, class = "PRIEST" })
	for i = 1, 24 do W.member("Raider " .. i, R(i), { class = "MAGE" }) end
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function signUp(B, id, list, now)
	B:Get().signups[id] = B:Get().signups[id] or {}
	for _, x in ipairs(list) do B:Get().signups[id][x[1]] = { s = "y", r = x[2] or "DPS", u = now } end
end

describe("v0.18.15 runs", function()
	local SK, W, B, RG, e
	before_each(function()
		SK, W = setup()
		B, RG = SK.RaidBoard, SK.RaidGroups
		e = B:Create("barrow", W.now + 3600)
		e.ru = nil -- one group (v0.19.0 starts Barrow Deeps with two)
		local all = { { CAT }, { BOB } }
		for i = 1, 14 do all[#all + 1] = { R(i) } end
		signUp(B, e.id, all, W.now)
	end)

	it("knows how many runs fit and where a group belongs", function()
		assert.equal(4, RG.MaxRuns("barrow"))
		assert.equal(2, RG.MaxRuns("hyjal"))
		assert.equal(1, RG.MaxRuns("ony"))
		assert.equal(1, RG.Runs(e, "barrow"))
		assert.same({ 2, 1 }, { RG.RunOf(3, 2) })
		assert.same({ 1, 2 }, { RG.RunOf(2, 2) })
		assert.same({ 2, 4 }, { RG.RunOf(8, 4) })
	end)

	it("officers add a second run: four groups, moves into run 2, fewer runs puts them back", function()
		assert.is_false(RG:Move(e.id, CAT, { kind = "group", n = 3 }))
		assert.is_true(RG:SetRuns(e.id, "barrow", 2))
		assert.equal(2, RG.Runs(B:Get().events[e.id], "barrow"))
		assert.is_true(RG:Move(e.id, CAT, { kind = "group", n = 3 }))
		local L = RG.Layout(B:Get(), B:Get().events[e.id], (B.LineUp(B:Get(), B:Get().events[e.id], B.Ctx())))
		assert.same({ 4, 2, 2 }, { L.count, L.per, L.runs })
		assert.equal(CAT, L.groups[3][1].guid)
		-- run 2's part for Invite & arrange: its groups become 1-2
		local L2 = RG.RunLayout(L, 2)
		assert.equal(2, L2.count)
		assert.equal(CAT, L2.groups[1][1].guid)
		assert.same({ [CAT] = 1 }, RG.Want(L2))
		assert.same({}, RG.Want(RG.RunLayout(L, 1)))
		-- too many runs, Onyxia, members
		assert.is_false(RG:SetRuns(e.id, "barrow", 5))
		assert.is_false(RG:SetRuns(e.id, "ony", 2))
		-- back to one run: Cat is In without a group
		assert.is_true(RG:SetRuns(e.id, "barrow", 1))
		assert.is_nil(B:Get().events[e.id].ru)
		assert.equal(0, (RG.SlotOf(B:Get(), e.id, CAT)))
		assert.equal("i", B.PlaceOf(B:Get(), e.id, CAT))
		local SK2 = setup({ rank = "Member", rankIndex = 4 })
		assert.is_false(SK2.RaidGroups:SetRuns(e.id, "barrow", 2))
		assert.equal(0, #SK.errors)
	end)

	it("my run: the one I'm placed in", function()
		signUp(B, e.id, { { W.player.guid } }, W.now)
		RG:SetRuns(e.id, "barrow", 2)
		assert.is_nil(RG:MyRun(e.id, "barrow"))
		RG:Move(e.id, W.player.guid, { kind = "group", n = 4 })
		assert.equal(2, RG:MyRun(e.id, "barrow"))
	end)

	it("is checked and shared on the event; changing instances drops runs of the ones gone", function()
		local now = W.now
		local ev = { id = "X:1", by = "X", c = 1, raid = "barrow", at = now + 3600, u = now }
		ev.ru = { barrow = 2 }
		assert.is_true(B.ValidEvent(ev, now))
		for _, bad in ipairs({ { barrow = 1 }, { barrow = 5 }, { hyjal = 2 }, { barrow = 2.5 }, { barrow = "2" }, {}, "2" }) do
			ev.ru = bad
			assert.is_false((B.ValidEvent(ev, now)))
		end
		ev.ru = { ony = 2 }
		ev.raid, ev.rs = "ony", nil
		assert.is_false((B.ValidEvent(ev, now)))
		-- sent in RB
		local sent = H.captureSends(SK)
		RG:SetRuns(e.id, "barrow", 2)
		W.advance(SK.RaidSync.CHANGE_DELAY + 1)
		SK.Sync:Flush()
		local got
		for _, x in ipairs(sent) do
			if x.msg.t == "RB" then for _, it in ipairs(x.msg.e or {}) do if it.id == e.id then got = it end end end
		end
		assert.same({ barrow = 2 }, got and got.ru)
		-- received from an officer
		local id = e.id
		local copy = {}
		for k, v in pairs(B:Get().events[id]) do copy[k] = v end
		copy.ru, copy.u, copy.eb = { barrow = 3 }, W.now + 5, BOB
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", { e = { copy } }, BOB), "GUILD", "Bob Stone")
		assert.equal(3, RG.Runs(B:Get().events[id], "barrow"))
		-- the night becomes Barrow + Hyjal, then only Hyjal: Barrow's runs go
		assert.is_true(B:SetRaids(id, { "barrow", "hyjal" }))
		assert.same({ barrow = 3 }, B:Get().events[id].ru)
		assert.is_true(B:SetRaids(id, { "hyjal" }))
		assert.is_nil(B:Get().events[id].ru)
		assert.equal(0, #SK.errors)
	end)

	it("Auto-fill gives every run its tanks and healers", function()
		local list = {}
		for i = 1, 4 do list[#list + 1] = { R(i), "TANK" } end
		for i = 5, 10 do list[#list + 1] = { R(i), "HEALER" } end
		for i = 11, 24 do list[#list + 1] = { R(i), "DPS" } end
		signUp(B, e.id, list, W.now)
		RG:SetRuns(e.id, "barrow", 2)
		local ev = B:Get().events[e.id]
		local L = RG.Layout(B:Get(), ev, (B.LineUp(B:Get(), ev, B.Ctx())))
		local moves = RG.AutoFill(L, "barrow", ev.at, {})
		local roles = { {}, {} }
		local roleOf = {}
		for _, x in ipairs(list) do roleOf[x[1]] = x[2] end
		for _, m in ipairs(moves) do
			if m.kind == "group" then
				local run = RG.RunOf(m.n, 2)
				local r = roleOf[m.guid] or "DPS"
				roles[run][r] = (roles[run][r] or 0) + 1
			end
		end
		for run = 1, 2 do
			assert.equal(2, roles[run].TANK)
			assert.equal(2, roles[run].HEALER) -- v0.19.0: the officers' composition
			assert.equal(6, roles[run].DPS)
		end
	end)
end)

describe("v0.18.15 runs on the Groups page", function()
	it("officers get + Run, boxes say Run 2, Invite & arrange asks which run", function()
		local SK, W = setup()
		H.loadUI(SK)
		local B, RG, RT = SK.RaidBoard, SK.RaidGroups, SK.RaidsTab
		local e = B:Create("barrow", W.now + 3600)
		e.ru = nil -- one group (v0.19.0 starts Barrow Deeps with two)
		signUp(B, e.id, { { W.player.guid }, { CAT }, { BOB } }, W.now)
		SK.DB.officer[W.player.guid] = true
		SK.DB.settings.raidsView = "groups"
		SK.MainFrame:Open("raids")
		assert.is_true(RT.grpRuns:IsShown())
		assert.equal("+ Run", RT.grpRuns.label:GetText())
		assert.is_false(RT.grpBoxes[3]:IsShown())
		RT.grpRuns:GetScript("OnClick")(RT.grpRuns)
		assert.is_true(RT.runMenu:Run("2 runs, 20 players"))
		assert.equal(2, RG.Runs(B:Get().events[e.id], "barrow"))
		assert.is_true(RT.grpBoxes[4]:IsShown())
		assert.equal("Run 2 · Group 1", RT.grpBoxes[3].title:GetText())
		assert.equal("0/5", RT.grpBoxes[3].count:GetText())
		assert.equal("Runs: 2", RT.grpRuns.label:GetText())
		assert.truthy(RT.grpCounts:GetText():find("3 / 20", 1, true))
		-- Invite & arrange with no run of mine: asks
		RT.grpSetup:GetScript("OnClick")(RT.grpSetup)
		assert.is_true(RT.runMenu:IsShown())
		assert.is_true(RT.runMenu:Run("I lead run 2"))
		assert.equal(2, RT.grpLead[RT.grpLayout.sid])
		assert.equal("invite & arrange run 2", RT.grpSetup.label:GetText():lower())
		-- the Runs menu changes the run I lead
		RT.grpRuns:GetScript("OnClick")(RT.grpRuns)
		assert.is_true(RT.runMenu:Run("I lead run 1 (Invite & arrange)"))
		assert.equal(1, RT.grpLead[RT.grpLayout.sid])
		-- members see their run
		assert.equal("You're in run 2, group 1.", RT.GroupsHint(false, 3, 2, 2))
		assert.equal("You're in group 2.", RT.GroupsHint(false, 2, 2, 1))
		SK.DB.officer[W.player.guid] = nil
		RT:Refresh()
		assert.is_false(RT.grpRuns:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("no Runs chip for Onyxia", function()
		local SK, W = setup()
		H.loadUI(SK)
		local B, RT = SK.RaidBoard, SK.RaidsTab
		B:Create("ony", W.now + 3600)
		SK.DB.officer[W.player.guid] = true
		SK.DB.settings.raidsView = "groups"
		SK.MainFrame:Open("raids")
		assert.is_false(RT.grpRuns:IsShown())
	end)
end)
