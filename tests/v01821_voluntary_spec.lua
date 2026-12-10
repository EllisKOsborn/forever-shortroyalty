-- v0.18.21 (owner, 10 Dec: "The warnings about signing etc are a bit much.
-- Can we create a 'mandatory' vs 'voluntary' listings? So, only the
-- mandatory weekly raids get those pop-ups and everything else just shows
-- voluntary, come if you want and doesn't get the pop-up?").
local H = require("tests.helpers.load")

local OFF, MEM, BOB = "Player-1-OFF", "Player-1-MEM", "Player-1-B"
local DAY = 86400

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 10, hour = 12 }) -- Thursday
	W.player.guid = OFF
	W.member("Pip Hocus", OFF, { rank = "Officer", rankIndex = 1, class = "WARRIOR", level = 60 })
	W.member("Mem Ber", MEM, { rank = "Trial Raider", rankIndex = 5, class = "MAGE", level = 60 })
	W.member("Bob Stone", BOB, { rank = "Raid Leader", rankIndex = 2, class = "PRIEST", level = 60 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[OFF] = true
	return SK, W
end

local function copyOf(t)
	local out = {}
	for k, v in pairs(t) do out[k] = v end
	return out
end

describe("v0.18.21 mandatory and voluntary raids", function()
	it("officers' raids are mandatory unless marked; groups are always voluntary", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local weekly = B:Create("ony", W.now + DAY)
		local extra = B:Create("ony", W.now + 2 * DAY, nil, nil, true)
		local ubrs = B:Create("ubrs", W.now + DAY)
		assert.is_true(B.IsMandatory(weekly))
		assert.is_nil(weekly.vo)
		assert.is_true(B.IsVoluntary(extra))
		assert.is_true(extra.vo)
		assert.is_true(B.IsVoluntary(ubrs))
		assert.is_true(B.IsVoluntary({ raid = "ony", g = true }))
		assert.is_false(B.IsMandatory(nil))
		-- a member can't mark their own group (it's voluntary anyway)
		W.player.guid = MEM
		local alt = B:Create("ony", W.now + DAY, nil, nil, true)
		assert.is_nil(alt.vo)
		assert.is_true(B.IsVoluntary(alt))
	end)

	it("checks the flag it receives", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = copyOf(B:Create("ony", W.now + DAY))
		e.vo = "yes"
		assert.same({ false, "bad voluntary flag" }, { B.ValidEvent(e, W.now) })
		e.vo = true
		assert.is_true((B.ValidEvent(e, W.now)))
	end)

	it("officers switch a raid, or the rest of its series, and it syncs", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local list = B:CreateSeries({ "ony" }, W.now + DAY, 4)
		local before = B.Digest(B:Get())[list[2].id]
		assert.equal(1, B:SetVoluntary(list[2].id, true))
		assert.is_true(B:Get().events[list[2].id].vo)
		assert.not_equal(before, B.Digest(B:Get())[list[2].id])
		assert.is_nil(B:Get().events[list[3].id].vo)
		assert.equal(2, B:SetVoluntary(list[3].id, true, true)) -- 3 and 4
		assert.is_true(B.IsVoluntary(B:Get().events[list[4].id]))
		assert.equal(3, B:SetVoluntary(list[2].id, false, true))
		for i = 2, 4 do assert.is_nil(B:Get().events[list[i].id].vo) end
		-- not for members, not for groups
		local ubrs = B:Create("ubrs", W.now + DAY)
		assert.same({ nil, "groups are always voluntary" }, { B:SetVoluntary(ubrs.id, false) })
		W.player.guid = MEM
		assert.is_nil((B:SetVoluntary(list[1].id, true)))
	end)

	it("a copy without the mark (older version) never takes it away, and is answered", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", W.now + DAY, nil, nil, true)
		local isLead = function(g) return B.CanLead(g) end
		local isMember = function(g) return SK.Identity:IsMember(g) end
		local old = copyOf(B:Get().events[e.id])
		old.vo = nil
		assert.same({ false, "not newer" }, { B.MergeEvent(B:Get(), old, W.now, isLead, isMember) })
		assert.is_true(B:Get().events[e.id].vo)
		-- and the other way: ours lost it, a copy of the same time has it
		B:Get().events[e.id].vo = nil
		local new = copyOf(B:Get().events[e.id])
		new.vo = true
		assert.is_true((B.MergeEvent(B:Get(), new, W.now, isLead, isMember)))
		assert.is_true(B:Get().events[e.id].vo)
		-- hearing the older copy on the channel: we answer with ours
		local sent = H.captureSends(SK)
		W.advance(SK.RaidSync.CHANGE_DELAY + 1)
		SK.Sync:Flush()
		for i = #sent, 1, -1 do sent[i] = nil end
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", { e = { old } }, BOB), "GUILD", "Bob Stone")
		W.advance(SK.RaidSync.ANSWER_MAX + 1)
		SK.Sync:Flush()
		local got
		for _, x in ipairs(sent) do
			if x.msg.t == "RB" then for _, it in ipairs(x.msg.e or {}) do if it.id == e.id then got = it end end end
		end
		assert.is_true(got and got.vo)
		assert.equal(0, #SK.errors)
	end)

	it("no sign-up pop-up for a voluntary raid", function()
		local SK, W = setup()
		H.loadUI(SK)
		local SR, now = SK.SignupReminder, W.now
		local vol = { id = "v", raid = "ony", at = now + DAY, vo = true }
		local weekly = { id = "w", raid = "ony", at = now + 3 * DAY }
		local say = SR.Pick({ { ev = vol }, { ev = weekly } }, now, true)
		assert.equal("w", say.ev.id)
		assert.equal(1, say.count)
		assert.is_nil(SR.Pick({ { ev = vol } }, now, true))
	end)

	it("no reserve pop-up for a voluntary raid", function()
		local SK, W = setup()
		H.loadUI(SK)
		local Rem, B = SK.ReserveReminder, SK.RaidBoard
		local now = B.StartAt(B.DayStart(W.now, 0), 12 * 60)
		local function r(ev) return { ev = ev, signed = true, mine = {}, limit = 1 } end
		local today = { id = "t", raid = "ony", at = now + 8 * 3600 }
		assert.equal("day", Rem.Pick({ r(today) }, now, false, nil, false).kind)
		today.vo = true
		assert.is_nil(Rem.Pick({ r(today) }, now, false, nil, false))
		assert.is_nil(Rem.Pick({ r(today) }, now, true, "t", false)) -- in its raid group
		local friday = { id = "f", raid = "ony", at = now + 2 * DAY, vo = true }
		assert.is_nil(Rem.Pick({ r(friday) }, now, false, nil, false))
	end)

	it("no 'no answer' rows, attendance or away clash for a voluntary raid", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local weekly = B:Create("ony", W.now + 3 * DAY)
		local extra = B:Create("ony", W.now + 3 * DAY + 3600, nil, nil, true)
		local ctx = B.Ctx()
		local function noAnswer(e)
			local names = {}
			for _, r in ipairs(B.NoAnswerRows(B:Get(), e, ctx, {})) do names[#names + 1] = r.name end
			return names
		end
		assert.same({ "Mem Ber" }, noAnswer(weekly))
		assert.same({}, noAnswer(extra))
		local ids = {}
		for _, e in ipairs(SK.Attendance.EventsNow(B:Get(), extra.at)) do ids[e.id] = true end
		assert.is_true(ids[weekly.id])
		assert.is_nil(ids[extra.id])
	end)

	it("the Raids page shows it, the day box makes it, the ··· menu switches it", function()
		local SK, W = setup()
		H.loadUI(SK)
		local B, RT = SK.RaidBoard, SK.RaidsTab
		-- pure bits
		assert.truthy(RT.KindText({ raid = "ony", vo = true }):find("Voluntary", 1, true))
		assert.truthy(RT.MineText(nil, nil, nil, nil, true):find("come if you want", 1, true))
		assert.truthy(RT.MineText(nil):find("haven't answered", 1, true))
		assert.truthy(RT.KindText({ raid = "ony" }):find("Mandatory", 1, true))
		assert.same({}, RT.KindItems({ raid = "ubrs" }, 3))
		local items = RT.KindItems({ raid = "ony" }, 3)
		assert.equal(2, #items)
		assert.is_true(items[1].vo)
		assert.truthy(items[2].text:find("and the 2 later voluntary", 1, true))
		assert.is_false(RT.KindItems({ raid = "ony", vo = true }, 1)[1].vo)
		assert.truthy(RT.FormWhat({ "ony" }, true, true):find("voluntary", 1, true))
		assert.is_nil(RT.FormWhat({ "ony" }, true, false):find("voluntary", 1, true))
		-- the day box: pick Voluntary, create
		SK.DB.settings.raidsView = "calendar"
		SK.MainFrame:Open("raids")
		RT:Refresh()
		local form = RT.NewRaidForm()
		form.keys, form.minutes, form.weeks = { "ony" }, 20 * 60, 1
		for i, c in ipairs(RT.calCells) do
			if os.date("%Y-%m-%d", c.cell.at) == "2026-12-12" then RT:CalendarDay(c.cell, c, i) end
		end
		local box = RT.dayBox
		assert.equal(2, #box.kinds)
		assert.is_true(box.kinds[1]:IsShown())
		assert.is_true(box.kinds[1].active) -- Mandatory by default
		box.kinds[2]:GetScript("OnClick")(box.kinds[2])
		assert.is_true(RT.NewRaidForm().vo)
		assert.is_true(box.kinds[2].active)
		box.create:GetScript("OnClick")(box.create)
		local e = B:Get().events[RT.selected]
		assert.is_true(e.vo)
		-- the list and the detail say so
		SK.DB.settings.raidsView = "upcoming"
		RT:Refresh()
		assert.truthy(RT.sub:GetText():find("Voluntary", 1, true))
		assert.truthy(RT.mine:GetText():find("come if you want", 1, true))
		local row
		for _, r in ipairs(RT.EventRows(B:Get(), W.now, OFF)) do if r.id == e.id then row = r end end
		assert.is_true(row.vo)
		local tip = table.concat(RT.EventTipLines(row), "\n")
		assert.truthy(tip:find("Voluntary", 1, true))
		-- the ··· menu makes it mandatory again
		local found
		for _, it in ipairs(RT:DetailOptions()) do if it.text:find("mandatory", 1, true) then found = it end end
		assert.truthy(found)
		found.onClick()
		assert.is_nil(B:Get().events[e.id].vo)
		assert.truthy(RT.sub:GetText():find("Mandatory", 1, true))
		assert.equal(0, #SK.errors)
	end)
end)
