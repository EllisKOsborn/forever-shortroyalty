-- v0.18.16: runs reach everyone (a copy that lost them gets them back),
-- and dragging a name onto another swaps with whoever is where the mouse
-- is let go.
local H = require("tests.helpers.load")

local BOB = "Player-1-B"
local function R(i) return "Player-1-R" .. i end

local function setup()
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stone", BOB, { rank = "Raid Leader", rankIndex = 2, class = "WARRIOR" })
	for i = 1, 14 do W.member("Raider " .. i, R(i), { class = "MAGE" }) end
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function signUp(B, id, n, now)
	B:Get().signups[id] = B:Get().signups[id] or {}
	for i = 1, n do B:Get().signups[id][R(i)] = { s = "y", r = "DPS", u = now } end
end

local function copyOf(t)
	local out = {}
	for k, v in pairs(t) do out[k] = v end
	return out
end

describe("v0.18.16 runs reach everyone", function()
	local SK, W, B, RG, e
	before_each(function()
		SK, W = setup()
		B, RG = SK.RaidBoard, SK.RaidGroups
		e = B:Create("barrow", W.now + 3600)
		e.ru = nil -- one group (v0.19.0 starts Barrow Deeps with two)
		signUp(B, e.id, 12, W.now)
	end)

	it("a copy without runs takes them from a copy of the same time", function()
		local board = B:Get()
		local copy = copyOf(board.events[e.id])
		copy.ru = { barrow = 2 }
		local isLead = function(g) return B.CanLead(g, SK.DBM:Guild()) end
		local isMember = function(g) return SK.Identity:IsMember(g) end
		assert.is_nil(board.events[e.id].ru)
		assert.is_true((B.MergeEvent(board, copy, W.now, isLead, isMember)))
		assert.same({ barrow = 2 }, board.events[e.id].ru)
		-- but an older-version copy without them never takes them away
		local old = copyOf(board.events[e.id])
		old.ru = nil
		assert.same({ false, "not newer" }, { B.MergeEvent(board, old, W.now, isLead, isMember) })
		assert.same({ barrow = 2 }, board.events[e.id].ru)
	end)

	it("runs change the raid's fingerprint", function()
		local before = B.Digest(B:Get())[e.id]
		B:Get().events[e.id].ru = { barrow = 2 }
		assert.not_equal(before, B.Digest(B:Get())[e.id])
	end)

	it("hearing an older copy without the runs answers with ours", function()
		local sent = H.captureSends(SK)
		assert.is_true(RG:SetRuns(e.id, "barrow", 2))
		W.advance(SK.RaidSync.CHANGE_DELAY + 1)
		SK.Sync:Flush()
		for i = #sent, 1, -1 do sent[i] = nil end
		local old = copyOf(B:Get().events[e.id])
		old.ru = nil
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", { e = { old } }, BOB), "GUILD", "Bob Stone")
		assert.same({ barrow = 2 }, B:Get().events[e.id].ru)
		W.advance(SK.RaidSync.ANSWER_MAX + 1)
		SK.Sync:Flush()
		local got
		for _, x in ipairs(sent) do
			if x.msg.t == "RB" then for _, it in ipairs(x.msg.e or {}) do if it.id == e.id then got = it end end end
		end
		assert.same({ barrow = 2 }, got and got.ru)
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.16 dragging on the Groups page", function()
	local SK, W, B, RG, RT, e
	before_each(function()
		SK, W = setup()
		H.loadUI(SK)
		B, RG, RT = SK.RaidBoard, SK.RaidGroups, SK.RaidsTab
		e = B:Create("barrow", W.now + 3600)
		e.ru = nil -- one group (v0.19.0 starts Barrow Deeps with two)
		signUp(B, e.id, 14, W.now)
		SK.DB.officer[W.player.guid] = true
		SK.DB.settings.raidsView = "groups"
		SK.MainFrame:Open("raids")
		assert.is_true(RG:SetRuns(e.id, "barrow", 2))
		-- run 1: group 1 = R1-R5, group 2 = R6-R10
		for i = 1, 10 do assert.is_true(RG:Move(e.id, R(i), { kind = "group", n = i <= 5 and 1 or 2 })) end
		RT:Refresh()
	end)

	-- Let go with the mouse over `over` (frames) only.
	local function dragAndDrop(from, over)
		local isOver = {}
		for _, f in ipairs(over) do isOver[f] = true end
		for _, f in ipairs(RT.dropTargets) do
			f.IsMouseOver = function() return isOver[f] == true end
			f.IsVisible = function() return true end
		end
		from:GetScript("OnDragStart")(from)
		assert.is_not_nil(RT.carry)
		from:GetScript("OnDragStop")(from)
		assert.is_nil(RT.carry)
	end

	-- Every signed-up player is in exactly one list the page shows.
	local function everyoneShown()
		local L = RT.grpLayout
		local seen = {}
		local function add(r) seen[r.guid] = (seen[r.guid] or 0) + 1 end
		for g = 1, L.count do for _, r in ipairs(L.groups[g]) do add(r) end end
		for _, r in ipairs(L.unplaced) do add(r) end
		for _, r in ipairs(L.available) do add(r) end
		for _, r in ipairs(L.bench) do add(r) end
		for i = 1, 14 do assert.equal(1, seen[R(i)], "Raider " .. i) end
	end

	it("finds the row level with the cursor", function()
		assert.equal(1, RT.RowAt(100, 100 - 18 - 1, 18, 5))
		assert.equal(3, RT.RowAt(100, 100 - 18 * 3 - 5, 18, 5))
		assert.equal(5, RT.RowAt(100, -400, 18, 5))
		assert.is_nil(RT.RowAt(100, 95, 18, 5)) -- the box's title line
		assert.is_nil(RT.RowAt(nil, 10, 18, 5))
	end)

	it("dropping run 1 group 2's player on a name in group 1 swaps them", function()
		local from = RT.grpBoxes[2].slots[2]
		local mover = from.item.guid
		local onto = RT.grpBoxes[1].slots[3]
		local other = onto.item.guid
		dragAndDrop(from, { onto, RT.grpBoxes[1] })
		local board = B:Get()
		local sid = RG.SlotId(board.events[e.id], "barrow")
		assert.equal(1, (RG.SlotOf(board, sid, mover)))
		assert.equal(2, (RG.SlotOf(board, sid, other)))
		assert.equal(5, #RT.grpLayout.groups[1])
		assert.equal(5, #RT.grpLayout.groups[2])
		everyoneShown()
		assert.equal(0, #SK.errors)
	end)

	it("dropping on a full group between rows swaps with the row under the cursor", function()
		local box = RT.grpBoxes[1]
		local from = RT.grpBoxes[2].slots[1]
		local mover = from.item.guid
		local other = box.slots[4].item.guid
		box.GetTop = function() return 500 end
		local cursor = RT.CursorY
		RT.CursorY = function() return 500 - RT.GRP_ROW * 4 - 2 end
		dragAndDrop(from, { box })
		RT.CursorY = cursor
		local board = B:Get()
		local sid = RG.SlotId(board.events[e.id], "barrow")
		assert.equal(1, (RG.SlotOf(board, sid, mover)))
		assert.equal(2, (RG.SlotOf(board, sid, other)))
		everyoneShown()
		assert.equal(0, #SK.errors)
	end)

	it("moves into run 2, to an empty row, and back never lose anyone", function()
		dragAndDrop(RT.grpBoxes[1].slots[1], { RT.grpBoxes[3].slots[1], RT.grpBoxes[3] })
		everyoneShown()
		assert.equal(1, #RT.grpLayout.groups[3])
		dragAndDrop(RT.grpBoxes[3].slots[1], { RT.grpBoxes[4] })
		everyoneShown()
		assert.equal(1, #RT.grpLayout.groups[4])
		dragAndDrop(RT.grpBoxes[4].slots[1], { RT.grpBoxes[1].slots[5], RT.grpBoxes[1] })
		everyoneShown()
		assert.equal(5, #RT.grpLayout.groups[1])
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.16 the raid list's Signed column", function()
	it("has room for the biggest count at every window width, with a hover line", function()
		local SK, W = setup()
		H.loadUI(SK)
		local Theme, RT = SK.Theme, SK.RaidsTab
		local text = "40/40" -- the biggest a raid gets (the faint part is a colour code, not letters)
		for _, w in ipairs({ "normal", "wide", "wider" }) do
			Theme.SetWidth(w)
			local col = RT.EVENT_COLUMNS[3]
			assert.equal("signed", col.key)
			-- List cells are 16 narrower than their column.
			assert.is_true(col.width - 16 >= #text * W.STUB_CHAR_W, w)
			local total = 0
			for _, c in ipairs(RT.EVENT_COLUMNS) do total = total + c.width end
			assert.is_true(total <= RT.LEFT_W, w)
		end
		Theme.SetWidth("normal")
		assert.equal("11", RT.SignedCount(11, nil))
		assert.is_truthy(RT.SignedCount(11, 10):find("/10", 1, true))
		local B = SK.RaidBoard
		local e = B:Create({ "barrow", "ony" }, W.now + 3600)
		local rows = RT.EventRows(B:Get(), W.now, W.player.guid)
		local lines = RT.EventTipLines(rows[1])
		assert.equal("Barrow Deeps + Onyxia's Lair", lines[1])
		assert.equal("0 signed up for 40 places", lines[3])
		assert.is_not_nil(e)
	end)
end)
