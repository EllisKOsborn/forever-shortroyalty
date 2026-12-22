-- v0.18.37 (owner, 15 Dec: "reschedule a calendar event that's already
-- available"): move a raid or group to another day or time; sign-ups and
-- the rest stay, everyone sees "moved from".
local H = require("tests.helpers.load")

local BOB, CAT = "Player-1-B", "Player-1-C"
local DAY = 86400

local function setup()
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1, class = "WARRIOR", level = 60 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2, class = "PRIEST", level = 60 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4, class = "MAGE", level = 60 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[W.player.guid] = true
	W.now = os.time({ year = 2026, month = 12, day = 2, hour = 15 }) -- Wednesday 2 Dec 2026
	return SK, W
end

local function at(day, hour, min)
	return os.time({ year = 2026, month = 12, day = day, hour = hour, min = min or 0 })
end

local function copyOf(t)
	local out = {}
	for k, v in pairs(t) do out[k] = v end
	return out
end

describe("v0.18.37 moving a raid", function()
	it("moves the start; sign-ups, places and groups stay; mv says where it was", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", at(10, 20))
		B:SignUp(e.id, "y", "TANK")
		B:SetPlace(e.id, W.player.guid, "i")
		local digest = B.Digest(B:Get())[e.id]
		assert.equal(1, B:Reschedule(e.id, at(11, 19, 30)))
		local ev = B:Get().events[e.id]
		assert.equal(at(11, 19, 30), ev.at)
		assert.equal(at(10, 20), ev.mv)
		assert.equal(W.player.guid, ev.eb)
		assert.equal("y", B.SignupOf(B:Get(), e.id, W.player.guid).s)
		assert.equal("i", B.PlaceOf(B:Get(), e.id, W.player.guid))
		assert.not_equal(digest, B.Digest(B:Get())[e.id])
		assert.equal("moved from Thu 10 Dec", B.MovedText(ev))
		assert.equal(1, B:Reschedule(e.id, at(11, 21)))
		assert.equal("moved from 19:30", B.MovedText(B:Get().events[e.id]))
		assert.is_nil(B.MovedText(B:Create("hyjal", at(12, 20))))
	end)

	it("refuses past times, started or cancelled raids, the same time, and members", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local me = W.player.guid
		local e = B:Create("ony", at(10, 20))
		assert.same({ nil, "that time has passed" }, { B:Reschedule(e.id, at(1, 20)) })
		assert.same({ nil, "that's more than a year ahead" }, { B:Reschedule(e.id, W.now + 401 * DAY) })
		assert.same({ nil, "it's already then" }, { B:Reschedule(e.id, at(10, 20)) })
		assert.same({ nil, "bad time" }, { B:Reschedule(e.id, 0 / 0) })
		W.player.guid = CAT
		assert.same({ nil, "only officers and raid leaders can move raids" }, { B:Reschedule(e.id, at(11, 20)) })
		-- a member moves their own group
		local g = B:Create("ubrs", at(5, 19))
		assert.equal(1, B:Reschedule(g.id, at(6, 19)))
		W.player.guid = me
		W.now = at(10, 20, 5)
		assert.same({ nil, "it has already started" }, { B:Reschedule(e.id, at(11, 20)) })
		W.now = at(2, 15)
		B:Cancel(e.id)
		assert.same({ nil, "unknown raid" }, { B:Reschedule(e.id, at(11, 20)) })
	end)

	it("moves the rest of a series by the same number of days, to the new time", function()
		local SK = setup()
		local B = SK.RaidBoard
		local list = B:CreateSeries({ "ony" }, at(3, 20), 4) -- Thursdays 3, 10, 17, 24 Dec
		assert.equal(3, B:Reschedule(list[2].id, at(11, 19), true)) -- Friday at 19:00, from week 2
		local ev = B:Get().events
		assert.equal(at(3, 20), ev[list[1].id].at)
		assert.is_nil(ev[list[1].id].mv)
		assert.equal(at(11, 19), ev[list[2].id].at)
		assert.equal(at(18, 19), ev[list[3].id].at)
		assert.equal(at(25, 19), ev[list[4].id].at)
		assert.equal(at(17, 20), ev[list[3].id].mv)
		assert.equal(at(18, 19), B.ShiftStart(at(10, 20), at(11, 19), at(17, 20)))
	end)

	it("travels in RB; older copies without mv are answered, equal ones adopt it", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", at(10, 20))
		B:Reschedule(e.id, at(11, 20))
		local c = copyOf(B:Get().events[e.id])
		assert.is_true((B.ValidEvent(c, W.now)))
		c.mv = "soon"
		assert.same({ false, "bad move" }, { B.ValidEvent(c, W.now) })
		-- An empty board takes the moved raid with its mv.
		local other = B.New()
		local isLead = function(g) return B.CanLead(g) end
		c = copyOf(B:Get().events[e.id])
		assert.is_true((B.MergeEvent(other, c, W.now, isLead)))
		assert.equal(at(10, 20), other.events[e.id].mv)
		-- A relay that dropped mv (same time) gets it back.
		local stripped = copyOf(c)
		stripped.mv = nil
		local third = B.New()
		assert.is_true((B.MergeEvent(third, stripped, W.now, isLead)))
		assert.is_true((B.MergeEvent(third, c, W.now, isLead)))
		assert.equal(at(10, 20), third.events[e.id].mv)
	end)

	it("tells a signed-up player in chat when a raid they answered moves", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local ev = { id = "x", raid = "ony", at = at(11, 20) }
		local text = B.MovedNotice(ev, at(10, 20), { s = "y" }, W.now)
		assert.equal("Onyxia moved to Fri 11 Dec, 20:00 (was Thu 10 Dec, 20:00). You're still signed up: " ..
			"change your answer on the Raids page if you can't make it.", text)
		assert.truthy(B.MovedNotice(ev, at(10, 20), { s = "t" }, W.now):find("Tentative", 1, true))
		assert.is_nil(B.MovedNotice(ev, at(10, 20), { s = "n" }, W.now))
		assert.is_nil(B.MovedNotice(ev, at(10, 20), nil, W.now))
		assert.is_nil(B.MovedNotice(ev, at(11, 20), { s = "y" }, W.now))
		-- through the sync: an officer's RB moves my raid
		local e = B:Create("ony", at(10, 20))
		B:SignUp(e.id, "y", "TANK")
		local moved = copyOf(B:Get().events[e.id])
		moved.at, moved.mv, moved.u, moved.eb = at(11, 20), at(10, 20), moved.u + 5, BOB
		local said = {}
		local print0 = SK.Print
		SK.Print = function(_, fmt, ...) said[#said + 1] = string.format(fmt, ...) end
		SK.RaidSync:HandleRB({ e = { moved } }, "Bob Stout")
		SK.Print = print0
		assert.equal(at(11, 20), B:Get().events[e.id].at)
		assert.equal(1, #said)
		assert.truthy(said[1]:find("moved to Fri 11 Dec", 1, true))
	end)

	it("a raid moved onto my away day after I signed up is answered Can't come", function()
		local SK, W = setup()
		local B, A = SK.RaidBoard, SK.Absences
		local e = B:Create("ony", at(10, 20))
		B:SignUp(e.id, "y", "TANK")
		A:SetRange(at(11, 12), 1) -- away Fri 11 Dec
		assert.equal("y", B.SignupOf(B:Get(), e.id, W.player.guid).s)
		W.now = W.now + 60
		B:Reschedule(e.id, at(11, 20))
		W.now = W.now + 60
		assert.equal(1, A.DeclineClashes(W.now, false))
		assert.equal("n", B.SignupOf(B:Get(), e.id, W.player.guid).s)
		-- signing up again afterwards sticks
		W.now = W.now + 60
		B:SignUp(e.id, "y", "TANK")
		assert.equal(0, A.DeclineClashes(W.now, false))
	end)
end)

describe("v0.18.37 moving from the Raids page", function()
	it("··· offers Move until the raid starts; the day box moves it", function()
		local SK, W = setup()
		H.loadUI(SK)
		local B, RT = SK.RaidBoard, SK.RaidsTab
		local list = B:CreateSeries({ "ony" }, at(3, 20, 15), 2)
		local e = list[1]
		assert.same({}, RT.MoveItems(nil, 0, W.now))
		assert.equal(2, #RT.MoveItems(e, 2, W.now))
		assert.equal(1, #RT.MoveItems(e, 1, W.now))
		assert.same({}, RT.MoveItems(e, 2, at(3, 20, 15)))
		RT:ShowRaid(e.id)
		local texts = {}
		for _, it in ipairs(RT:DetailOptions()) do texts[it.text] = it.onClick end
		assert.truthy(texts["Move this and the 1 later (same change)"])
		texts["Move to another day or time"]()
		assert.equal("calendar", SK.DB.settings.raidsView)
		assert.is_true(RT.dayBox:IsShown())
		assert.equal(20 * 60 + 15, RT.moveMinutes)
		assert.is_true(RT.dayBox.moveBtn:IsShown())
		assert.is_true(RT.dayBox.stopMove:IsShown())
		assert.is_false(RT.dayBox.create:IsShown())
		assert.is_false(RT.dayBox.away:IsShown())
		assert.equal("Move Onyxia here", RT.dayBox.newLabel:GetText())
		assert.truthy(RT:Description():find("Moving Onyxia", 1, true))
		-- the time menu keeps 20:15
		local found = false
		for _, it in ipairs(RT.TimeItems(RT.moveMinutes)) do if it.value == 20 * 60 + 15 then found = true end end
		assert.is_true(found)
		assert.equal(48, #RT.TimeItems(nil))
		assert.equal(49, #RT.TimeItems(20 * 60 + 15))
		assert.equal(48, #RT.TimeItems(20 * 60))
		-- the same day and time: refused in the box
		RT.dayBox.moveBtn:GetScript("OnClick")(RT.dayBox.moveBtn)
		assert.truthy(RT.dayResult:find("already then", 1, true))
		-- Friday 4 Dec (cell 5)
		RT:CalendarDay(RT.calCells[5].cell, RT.calCells[5], 5)
		assert.is_true(RT.dayBox.moveBtn:IsShown())
		RT.moveMinutes = 19 * 60
		RT.dayBox.moveBtn:GetScript("OnClick")(RT.dayBox.moveBtn)
		assert.equal(at(4, 19), B:Get().events[e.id].at)
		assert.equal(at(10, 20, 15), B:Get().events[list[2].id].at) -- not the series
		assert.is_nil(RT.moving)
		assert.equal("upcoming", SK.DB.settings.raidsView)
		assert.equal(e.id, RT.selected)
		-- v0.19.0: on its own line when the line above is full.
		assert.truthy((RT.sub:GetText() .. (RT.movedText:IsShown() and RT.movedText:GetText() or "")):find("oved from Thu 3 Dec", 1, true))
		-- Don't move leaves it be
		RT:StartMove(list[2].id, true)
		assert.is_true(RT.moving.series)
		RT.dayBox.stopMove:GetScript("OnClick")(RT.dayBox.stopMove)
		assert.is_nil(RT.moving)
		assert.is_false(RT.dayBox:IsShown())
		assert.equal(at(10, 20, 15), B:Get().events[list[2].id].at)
		assert.equal(0, #SK.errors)
	end)
end)
