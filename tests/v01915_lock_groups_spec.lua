-- v0.19.15 (owner, 30 Dec): "A 'lock this raid group' needs to be created.
-- This means that members don't see themselves as being in the raid group
-- until we select lock the raid. Needs to be PER GROUP on barrows deep."
local H = require("tests.helpers.load")
local GAME = 1.11 -- in-game text is about this much wider than the font file says

local BOB, CAT = "Player-1-B", "Player-1-C"
local function R(i) return "Player-1-R" .. i end

local function setup(officer)
	local SK, W = H.load()
	H.loadUI(SK)
	W.member("Pip Hocus", W.player.guid, officer == false and { rank = "Member", rankIndex = 4 } or { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stone", BOB, { rank = "Officer", rankIndex = 1, class = "WARRIOR" })
	W.member("Cat Fern", CAT, { rank = "Member", rankIndex = 4, class = "PRIEST" })
	for i = 1, 24 do W.member("Raider " .. i, R(i), { class = "MAGE" }) end
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[W.player.guid] = officer ~= false
	return SK, W
end

-- A Barrow Deeps night with two runs, made by Bob: me in run 1 (group 2),
-- Cat in run 2 (group 3), Raider 1 on the bench, Raider 2 not placed.
local function night(SK, W, lk, extra)
	local B, now = SK.RaidBoard, W.now
	local me = W.player.guid
	local board = B:Get()
	local e = { id = BOB .. ":1", by = BOB, c = 1, raid = "barrow", at = now + 86400, u = now, ru = { barrow = 2 }, lk = lk }
	for k, v in pairs(extra or {}) do e[k] = v end
	board.events[e.id] = e
	board.signups[e.id] = {}
	for _, g in ipairs({ me, CAT, R(1), R(2) }) do board.signups[e.id][g] = { s = "y", r = "DPS", u = now } end
	board.places[e.id] = { [me] = { v = "i", u = now, by = BOB }, [CAT] = { v = "i", u = now, by = BOB },
		[R(1)] = { v = "b", u = now, by = BOB } }
	board.slots[e.id] = { [me] = { n = 2, m = "", u = now, by = BOB }, [CAT] = { n = 3, m = "", u = now, by = BOB } }
	SK.RaidsTab.selected = e.id
	return e, board
end

describe("v0.19.15 what members see", function()
	it("nothing about In, Bench or groups until a run is locked; then only that run", function()
		local SK, W = setup(false)
		local RG, B = SK.RaidGroups, SK.RaidBoard
		local e, board = night(SK, W)
		local me = W.player.guid
		for _, g in ipairs({ me, CAT, R(1), R(2) }) do assert.is_nil(RG.SeenPlace(board, e, g)) end
		e.lk = { barrow = "1" }
		assert.equal("i", RG.SeenPlace(board, e, me))
		assert.equal(2, (RG.SeenGroup(board, e, me)))
		assert.is_nil(RG.SeenPlace(board, e, CAT))
		assert.equal(0, (RG.SeenGroup(board, e, CAT)))
		-- the bench could still go in the other run
		assert.is_nil(RG.SeenPlace(board, e, R(1)))
		e.lk = { barrow = "12" }
		assert.equal("i", RG.SeenPlace(board, e, CAT))
		assert.equal("b", RG.SeenPlace(board, e, R(1)))
		assert.is_nil(RG.SeenPlace(board, e, R(2)))
		assert.equal("barrow", B.Keys(e)[1])
	end)

	it("the line-up, its numbers and the layout keep an unlocked run out", function()
		local SK, W = setup(false)
		local RG, B, RT = SK.RaidGroups, SK.RaidBoard, SK.RaidsTab
		local e, board = night(SK, W, { barrow = "1" })
		local rows, sum = B.LineUp(board, e, RT.Ctx(e))
		assert.equal(1, sum.placedIn)
		assert.equal(0, sum.placedBench)
		assert.is_true(sum.partly)
		assert.is_nil(B.CountsText(sum):find("Bench"))
		for _, f in ipairs(RT.LineUpFigures(sum)) do assert.not_equal("Bench", f.caption) end
		local L = RG.Layout(board, e, rows, "barrow", true)
		assert.equal(W.player.guid, L.groups[2][1].guid)
		assert.equal(0, #L.groups[3])
		assert.equal(0, #L.bench)
		assert.equal(0, #L.unplaced)
		assert.equal(3, #L.available)
		-- nothing locked: like before anyone was placed
		e.lk = nil
		rows, sum = B.LineUp(board, e, RT.Ctx(e))
		assert.equal(0, sum.placedIn)
		assert.equal(4, #RG.Layout(board, e, rows, "barrow", true).available)
	end)

	it("a player in the other raid's unlocked groups isn't given away on a night with two raids", function()
		local SK, W = setup(false)
		local RG, B = SK.RaidGroups, SK.RaidBoard
		local me, now = W.player.guid, W.now
		local e, board = night(SK, W, { hyjal = "1" }, { raid = "hyjal", rs = "hyjal,ony", ru = false })
		e.ru = nil
		board.slots[e.id .. "@hyjal"] = { [me] = { n = 1, m = "", u = now, by = BOB } }
		board.slots[e.id .. "@ony"] = { [me] = { n = 5, m = "", u = now, by = BOB } }
		assert.equal("i", RG.SeenPlace(board, e, me))
		assert.same({ 1, "hyjal" }, { RG.SeenGroup(board, e, me) })
		local rows = B.LineUp(board, e, SK.RaidsTab.Ctx(e))
		local L = RG.Layout(board, e, rows, "ony", true)
		assert.equal(0, #L.groups[5])
		assert.equal(0, #L.unplaced)
	end)

	it("Raids, Groups, Assignments, Calendar and Overview say nothing before the lock", function()
		for _, locked in ipairs({ false, true }) do
			local SK, W = setup(false)
			local RT, me = SK.RaidsTab, W.player.guid
			local e, board = night(SK, W, locked and { barrow = "1" } or nil)
			board.assign[e.id] = { ["b1"] = { name = "Trash", o = 1, u = W.now, by = BOB,
				lines = { { t = SK.RaidAssign.TASKS[1][1], g = { me, CAT } } } } }
			local settings = SK.DB.settings
			settings.raidsView = "upcoming"
			SK.MainFrame:Open("raids")
			RT:Refresh()
			local mine = RT.mine:GetText()
			assert.equal(locked, mine:find("In run 1, group 2", 1, true) ~= nil, mine)
			assert.equal(locked, mine:find(SK.RaidAssign.TASK_NAME[SK.RaidAssign.TASKS[1][1]], 1, true) ~= nil, mine)
			settings.raidsView = "groups"
			RT:Refresh()
			local hint = RT.grpHint:GetText()
			assert.equal(locked, hint:find("You're in run 1, group 2", 1, true) ~= nil, hint)
			assert.equal(locked, RT.grpBoxes[2].slots[1].item ~= false)
			assert.is_false(RT.grpBoxes[3].slots[1].item)
			assert.is_false(RT.grpLocks[1].chip:IsShown())
			settings.raidsView = "assign"
			RT:Refresh()
			assert.equal(locked, RT.asgHint:GetText():find("Your jobs", 1, true) ~= nil)
			local who = RT.LinePlayers({ g = { me, CAT } }, SK.DBM:Guild(), board, e)
			assert.equal(locked, who:find("Pip", 1, true) ~= nil, who)
			assert.is_nil(who:find("Cat", 1, true))
			local grid = RT.MonthGrid(tonumber(date("%Y", e.at)), tonumber(date("%m", e.at)), board, W.now, me)
			local place
			for _, c in ipairs(grid.cells) do for _, r in ipairs(c.raids) do place = r.place end end
			assert.equal(locked and "i" or nil, place)
			assert.equal(locked and "i" or nil, SK.Overview.Build(SK.DBM:Guild(), W.now).nextRaid.place)
			assert.equal(0, #SK.errors)
		end
	end)

	it("a members' dungeon group has no lock: everyone sees it as before", function()
		local SK, W = setup(false)
		local RG = SK.RaidGroups
		local e, board = night(SK, W, nil, { raid = "ubrs", ru = false })
		e.ru = nil
		assert.is_false(RG.NeedsLock(e))
		assert.equal("i", RG.SeenPlace(board, e, W.player.guid))
		assert.equal("b", RG.SeenPlace(board, e, R(1)))
	end)

	it("the text for Discord and the bot's code say only what's locked, also from an officer", function()
		local SK, W = setup()
		local RT, B = SK.RaidsTab, SK.RaidBoard
		local e, board = night(SK, W, { barrow = "1" })
		local texts = {}
		SK.DebugWindow.ShowText = function(_, _, t) texts[#texts + 1] = t end
		RT:CopyDiscord()
		RT:CopyBot()
		assert.truthy(texts[1]:find("In, DPS (1):** Pip Hocus", 1, true), texts[1])
		assert.is_nil(texts[1]:find("Bench", 1, true))
		assert.truthy(texts[1]:find("Signed up, groups not final yet (3)", 1, true), texts[1])
		assert.truthy(texts[2]:find("Pip Hocus;y;DPS;i;", 1, true), texts[2])
		assert.truthy(texts[2]:find("Cat Fern;y;DPS;;", 1, true), texts[2])
		assert.truthy(texts[2]:find("Raider 1;y;DPS;;", 1, true), texts[2])
		-- the officer's own pages show everything
		local _, sum = B.LineUp(board, e, RT.Ctx(e))
		assert.same({ 2, 1 }, { sum.placedIn, sum.placedBench })
	end)
end)

describe("v0.19.15 locking", function()
	local SK, W, RG, B, e, board
	before_each(function()
		SK, W = setup()
		RG, B = SK.RaidGroups, SK.RaidBoard
		e, board = night(SK, W)
	end)

	it("officers lock and unlock one run at a time; members can't", function()
		local u = e.u
		assert.is_true(RG:SetLock(e.id, "barrow", 2, true))
		assert.is_true(RG.IsLocked(e, "barrow", 2))
		assert.is_false(RG.IsLocked(e, "barrow", 1))
		assert.is_true(e.u > u)
		assert.equal(W.player.guid, e.eb)
		assert.is_true(RG:SetLock(e.id, "barrow", 1, true))
		assert.is_true(RG.AllShown(e))
		assert.is_true(RG:SetLock(e.id, "barrow", 2, false))
		assert.is_true(RG.IsLocked(e, "barrow", 1))
		assert.is_false(RG.IsLocked(e, "barrow", 2))
		assert.is_false((RG:SetLock(e.id, "barrow", 3, true)))
		assert.is_false((RG:SetLock(e.id, "hyjal", 1, true)))
		local SK2, W2 = setup(false)
		local e2 = night(SK2, W2)
		assert.is_false((SK2.RaidGroups:SetLock(e2.id, "barrow", 1, true)))
	end)

	-- Owner, 30 Dec: "locked group can be changed, only by officers."
	it("officers can still change a locked run, and everyone sees it at once; members can't", function()
		local me = W.player.guid
		RG:SetLock(e.id, "barrow", 1, true)
		-- in from the list, a swap with the other run, onto the bench
		assert.is_true(RG:Move(e.id, R(2), { kind = "group", n = 1 }))
		assert.same({ 1, "barrow" }, { RG.SeenGroup(board, e, R(2)) })
		assert.is_true(RG:Move(e.id, CAT, { kind = "group", n = 2 }, me))
		assert.equal("i", RG.SeenPlace(board, e, CAT))
		assert.is_nil(RG.SeenPlace(board, e, me)) -- now in run 2, not locked
		assert.is_true(RG:Move(e.id, CAT, { kind = "bench" }))
		assert.is_nil(RG.SeenPlace(board, e, CAT))
		assert.is_true(B:SetPlace(e.id, R(2), "-"))
		assert.is_true(RG:CycleMark(e.id, me, "barrow"))
		assert.is_true(RG.IsLocked(e, "barrow", 1)) -- still locked
		local SK2, W2 = setup(false)
		local e2, board2 = night(SK2, W2, { barrow = "1" })
		assert.is_false((SK2.RaidGroups:Move(e2.id, R(2), { kind = "group", n = 1 })))
		assert.is_false((SK2.RaidBoard:SetPlace(e2.id, W2.player.guid, "b")))
		assert.is_nil(SK2.RaidBoard.PlaceOf(board2, e2.id, R(2)))
	end)

	it("taking a locked run away takes its lock too, so a new run 2 starts unlocked", function()
		RG:SetLock(e.id, "barrow", 1, true)
		RG:SetLock(e.id, "barrow", 2, true)
		assert.is_true(RG:SetRuns(e.id, "barrow", 1))
		assert.is_true(RG.AllShown(e))
		assert.is_true(RG:SetRuns(e.id, "barrow", 2))
		assert.is_true(RG.IsLocked(e, "barrow", 1))
		assert.is_false(RG.IsLocked(e, "barrow", 2))
	end)

	it("Reset order never takes someone out of the night's other raid while that's locked", function()
		local now = W.now
		e.ru, e.rs, e.raid, e.lk = nil, "hyjal,barrow", "hyjal", { hyjal = "1" }
		board.slots[e.id .. "@hyjal"], board.slots[e.id .. "@barrow"] = {}, {}
		for i = 3, 22 do
			board.signups[e.id][R(i)] = { s = "y", r = "DPS", u = now }
			board.places[e.id][R(i)] = { v = "i", u = now, by = BOB }
			board.slots[e.id .. "@hyjal"][R(i)] = { n = math.floor((i - 3) / 5) + 1, m = "", u = now, by = BOB }
		end
		RG:Reset(e.id, "barrow")
		for i = 3, 22 do assert.equal("i", RG.SeenPlace(board, e, R(i)), "Raider " .. i) end
	end)

	it("Auto-fill and Reset order leave a locked run alone and fill the other", function()
		local roles = { "TANK", "TANK", "HEALER", "HEALER" }
		for i = 3, 24 do board.signups[e.id][R(i)] = { s = "y", r = roles[i - 2] or "DPS", u = W.now } end
		RG:SetLock(e.id, "barrow", 1, true)
		local function run1()
			local out = {}
			for g, s in pairs(board.slots[e.id]) do
				if s.n >= 1 and s.n <= 2 and B.PlaceOf(board, e.id, g) == "i" then out[#out + 1] = g end
			end
			return out
		end
		local function run2()
			local n = 0
			for g, s in pairs(board.slots[e.id]) do if s.n >= 3 and B.PlaceOf(board, e.id, g) == "i" then n = n + 1 end end
			return n
		end
		RG:Fill(e.id, "barrow")
		assert.same({ W.player.guid }, run1())
		assert.equal(10, run2())
		RG:Reset(e.id, "barrow")
		assert.same({ W.player.guid }, run1())
		assert.equal(10, run2())
	end)

	it("the lock is checked, travels with the raid, and an older version's copy can't take it off", function()
		local now = W.now
		local isLead, isMember = function() return true end, function() return true end
		local function ev(lk, u, extra)
			local x = { id = BOB .. ":9", by = BOB, c = 9, raid = "barrow", at = now + 3600, u = u or now, ru = { barrow = 2 }, lk = lk }
			for k, v in pairs(extra or {}) do x[k] = v end
			return x
		end
		assert.is_true(B.ValidEvent(ev({ barrow = "12" }), now))
		assert.is_true(B.ValidEvent(ev({ barrow = "" }), now))
		for _, bad in ipairs({ { barrow = "5" }, { barrow = 1 }, { hyjal = "1" }, { barrow = "11111" }, {}, "1" }) do
			assert.is_false((B.ValidEvent(ev(bad), now)))
		end
		local b = B.New()
		assert.is_true(B.MergeEvent(b, ev(nil), now, isLead, isMember))
		local d0 = B.Digest(b)[BOB .. ":9"]
		-- same version, but with the lock: taken
		assert.is_true(B.MergeEvent(b, ev({ barrow = "1" }), now, isLead, isMember))
		assert.same({ barrow = "1" }, b.events[BOB .. ":9"].lk)
		assert.not_equal(d0, B.Digest(b)[BOB .. ":9"])
		-- an officer on an older version changes the raid: no lock on the wire
		assert.is_true(B.MergeEvent(b, ev(nil, now + 1), now, isLead, isMember))
		assert.same({ barrow = "1" }, b.events[BOB .. ":9"].lk)
		-- the raid is changed to another instance: that lock is gone
		local ony = ev(nil, now + 2, { raid = "ony" })
		ony.ru = nil
		assert.is_true(B.MergeEvent(b, ony, now, isLead, isMember))
		assert.is_nil(b.events[BOB .. ":9"].lk)
		-- an unlock is written down, so it wins
		assert.is_true(B.MergeEvent(b, ev({ barrow = "" }, now + 5), now, isLead, isMember))
		assert.is_false(SK.RaidGroups.IsLocked(b.events[BOB .. ":9"], "barrow", 1))
	end)

	it("reaches the others with the raid", function()
		W.advance(10)
		local sent = H.captureSends(SK)
		RG:SetLock(e.id, "barrow", 1, true)
		W.advance(1)
		local lk
		for _, x in ipairs(sent) do for _, ev in ipairs(x.msg.t == "RB" and x.msg.e or {}) do lk = ev.lk end end
		assert.same({ barrow = "1" }, lk)
		-- someone sends the same raid without it: answered with ours
		SK.RaidSync:HandleRB({ e = { { id = e.id, by = e.by, c = e.c, raid = e.raid, at = e.at, u = e.u, eb = e.eb, ru = e.ru } } }, "Bob Stone")
		assert.is_true(SK.RaidSync.pending["E:" .. e.id])
	end)

	it("changing the night's raids drops the lock of the ones taken off", function()
		RG:SetLock(e.id, "barrow", 1, true)
		assert.is_true(B:SetRaids(e.id, { "barrow", "ony" }))
		assert.is_true(RG.IsLocked(e, "barrow", 1))
		assert.is_true(B:SetRaids(e.id, { "ony" }))
		assert.is_nil(e.lk and e.lk.barrow)
	end)

	it("the Groups page has a lock under each run, with who can see it", function()
		local RT = SK.RaidsTab
		SK.DB.settings.raidsView = "groups"
		SK.MainFrame:Open("raids")
		RT:Refresh()
		assert.equal("Lock run 1", RT.grpLocks[1].chip.label:GetText())
		assert.equal("Lock run 2", RT.grpLocks[2].chip.label:GetText())
		assert.is_false(RT.grpLocks[3].chip:IsShown())
		assert.truthy(RT.grpLocks[1].text:GetText():find("Only officers see it", 1, true))
		RT.grpLocks[1].chip:GetScript("OnClick")(RT.grpLocks[1].chip)
		assert.is_true(RG.IsLocked(e, "barrow", 1))
		assert.equal("Unlock run 1", RT.grpLocks[1].chip.label:GetText())
		assert.truthy(RT.grpLocks[1].text:GetText():find("Everyone sees it", 1, true))
		-- the officer's own line follows the lock, like everyone's
		assert.equal(CAT, RT.grpBoxes[3].slots[1].item.guid)
		assert.equal(0, #SK.errors)
	end)

	it("the locks fit under their groups at every raid size", function()
		local RT = SK.RaidsTab
		for _, x in ipairs({ { 2, 1 }, { 2, 2 }, { 2, 4 }, { 4, 1 }, { 4, 2 }, { 8, 1 } }) do
			local per, runs = x[1], x[2]
			local spots = RT.GroupSpots(per, runs, true)
			assert.equal(per * runs, #spots.boxes)
			assert.equal(runs, #spots.locks)
			for k, lock in ipairs(spots.locks) do
				for g = (k - 1) * per + 1, k * per do assert.is_true(spots.boxes[g].y + RT.GRP_BOX_H <= lock.y) end
				for g = k * per + 1, per * runs do
					assert.is_true(spots.boxes[g].y >= lock.y + 20 or spots.boxes[g].x >= lock.x + lock.w)
				end
			end
		end
	end)

	it("the lock line's words fit under a two-group run, and the last line stays on the page", function()
		local RT, ttf = SK.RaidsTab, require("tests.helpers.ttf")
		local font = ttf.load("Media/Fonts/HankenGrotesk-Regular.ttf")
		local S, SP = SK.Theme.SIZES, SK.Theme.SPACE
		SK.MainFrame:Open("raids") -- builds the page
		for _, x in ipairs({ { 2, 2 }, { 2, 4 }, { 4, 2 }, { 8, 1 } }) do
			local spots = RT.GroupSpots(x[1], x[2], true)
			for run, at in ipairs(spots.locks) do
				for _, locked in ipairs({ true, false }) do
					local button, words = RT.LockText(run, x[2], locked)
					words = words:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
					local w = font(button, 11) * GAME + 2 * SP.m + SP.s + font(words, 12) * GAME
					assert.is_true(w <= at.w, button .. " " .. w .. " > " .. at.w)
				end
				assert.is_true(RT.grpTop + at.y + RT.GRP_LOCK_H <= S.window[2] - S.pageHead - S.subTabs - SP.m - SP.l)
			end
		end
	end)
end)
