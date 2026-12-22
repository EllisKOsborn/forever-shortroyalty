-- v0.19.0 step 3: the invitation order (the officers' document, 22 Dec):
-- 1. raid composition, 2. guild rank for sign-ups at least 72 hours before
-- the start, 3. who signed up first. The list, Auto-fill and the reasons
-- all come from Core/InviteOrder.lua.
local H = require("tests.helpers.load")

local AT = 2000000
local HOUR = 3600
local n
-- A sign-up `h` hours before the start.
local function row(name, class, role, h, extra)
	n = (n or 0) + 1
	local r = { guid = "g-" .. name, player = "g-" .. name, name = name, class = class, role = role, status = "y",
		rankTier = 1, signedAt = AT - (h or 100) * HOUR }
	for k, v in pairs(extra or {}) do r[k] = v end
	return r
end
local function names(list, picked)
	local out = {}
	for _, r in ipairs(list) do if picked == nil or r.invite.picked == picked then out[#out + 1] = r.name end end
	return out
end
local function byName(list) local out = {} for _, r in ipairs(list) do out[r.name] = r end return out end
local DPS4 = { "MAGE", "WARLOCK", "ROGUE", "HUNTER" }

describe("v0.19.0 what a raid needs", function()
	local SK, IO
	before_each(function() SK = H.load(); IO = SK.InviteOrder end)

	it("follows the document for 10 and 20 players, doubled for two groups", function()
		local ten = IO.Needs("barrow", 1)
		assert.same({ TANK = 1, OFFTANK = 1, HEALER = 2, DPS = 6 }, ten.spots)
		assert.equal(10, ten.size)
		assert.equal(1, ten.classes.PALADIN)
		assert.equal(8, SK.Count(ten.classes))
		local two = IO.Needs("barrow", 2)
		assert.same({ TANK = 2, OFFTANK = 2, HEALER = 4, DPS = 12 }, two.spots)
		assert.equal(20, two.size)
		assert.equal(2, two.classes.MAGE)
		local twenty = IO.Needs("hyjal", 1)
		assert.same({ TANK = 2, OFFTANK = 0, HEALER = 4, DPS = 14 }, twenty.spots)
		assert.equal(2, twenty.classes.PALADIN)
		assert.equal(1, twenty.classes.DRUID)
		assert.same({ DRUID = 1, PRIEST = 1 }, twenty.dps)
	end)

	it("Onyxia keeps 4 tanks and 10 healers, no class rule; to be decided has none", function()
		local ony = IO.Needs("ony", 1)
		assert.same({ TANK = 4, OFFTANK = 0, HEALER = 10, DPS = 26 }, ony.spots)
		assert.same({}, ony.classes)
		assert.is_nil(IO.Needs(nil, 1))
	end)
end)

describe("v0.19.0 the invitation order", function()
	local SK, IO
	before_each(function() SK = H.load(); IO = SK.InviteOrder end)
	local function build(rows, key, plan, runs, seeds)
		return IO.Build(rows, key and IO.Needs(key, runs or 1), AT, plan, seeds)
	end

	it("early sign-ups by rank (officers first), then late ones by time only", function()
		local out = build({
			row("LateOfficer", "MAGE", "DPS", 10, { lead = true }),
			row("LateMember", "MAGE", "DPS", 71, { rankTier = 3 }),
			row("Member", "MAGE", "DPS", 500, { rankTier = 3 }),
			row("Trial", "MAGE", "DPS", 400, { rankTier = 2 }),
			row("Raider2", "MAGE", "DPS", 80),
			row("Raider1", "MAGE", "DPS", 90),
			row("Officer", "MAGE", "DPS", 72, { lead = true }), -- 72 hours exactly is early
		})
		assert.same({ "Officer", "Raider1", "Raider2", "Trial", "Member", "LateMember", "LateOfficer" }, names(out.list))
		assert.equal(1, out.list[1].invite.n)
		assert.is_false(out.list[1].invite.late)
		assert.is_true(out.list[6].invite.late)
	end)

	it("composition comes before rank and time", function()
		local rows = { row("Tank", "WARRIOR", "TANK", 100), row("Heal1", "PRIEST", "HEALER", 100), row("Heal2", "PALADIN", "HEALER", 99) }
		for i = 1, 8 do rows[#rows + 1] = row("Rogue" .. i, "ROGUE", "DPS", 200 - i, { lead = true }) end
		rows[#rows + 1] = row("Magus", "MAGE", "DPS", 5, { rankTier = 3 }) -- a late Member, the only Mage
		local out = build(rows, "barrow")
		local r = byName(out.list)
		assert.is_true(r.Magus.invite.picked)
		assert.is_true(r.Tank.invite.picked and r.Heal1.invite.picked and r.Heal2.invite.picked)
		assert.is_true(r.Magus.invite.n < r.Rogue2.invite.n) -- fills something the raid needs
		assert.equal("Rogue1", out.list[1].name) -- the raid needs a Rogue; officer, early
		assert.is_false(r.Rogue8.invite.picked)
		assert.equal("The only Mage signed up", IO.Why(r.Magus)[1])
		assert.truthy(IO.Why(r.Magus)[2]:find("less than 72 hours", 1, true))
		assert.truthy(IO.Why(r.Rogue1)[2]:find("^Officer, signed up"))
	end)

	it("a 10-player raid wants a main tank and a DPS who can tank", function()
		local plan = { ["g-Fury"] = { tiers = { DPS = "m", TANK = "b" } } }
		local rows = { row("Tank1", "WARRIOR", "TANK", 200), row("Tank2", "WARRIOR", "TANK", 190), row("Fury", "WARRIOR", "DPS", 80) }
		local out = build(rows, "barrow", plan)
		local r = byName(out.list)
		assert.equal("TANK", r.Tank1.invite.spot)
		assert.equal("OFFTANK", r.Fury.invite.spot)
		assert.is_false(r.Tank2.invite.picked)
		assert.equal("No tank spot left", IO.Why(r.Tank2)[1])
		-- Nobody is marked in the planner: the second tank takes the spot.
		out = build({ row("Tank1", "WARRIOR", "TANK", 200), row("Tank2", "WARRIOR", "TANK", 190) }, "barrow")
		assert.is_true(byName(out.list).Tank2.invite.picked)
	end)

	it("main spec before backup, and a backup before an empty spot", function()
		local plan = { ["g-Shadow"] = { tiers = { DPS = "m", HEALER = "b" } } }
		local rows = { row("Shadow", "PRIEST", "HEALER", 300, { lead = true }), row("H1", "PRIEST", "HEALER", 90, { rankTier = 3 }),
			row("H2", "PRIEST", "HEALER", 80, { rankTier = 3 }) }
		local r = byName(build(rows, "barrow", plan).list)
		assert.equal("HEALER", r.H1.invite.spot)
		assert.equal("HEALER", r.H2.invite.spot)
		assert.equal("DPS", r.Shadow.invite.spot)
		assert.truthy(IO.Why(r.Shadow)[1]:find("as DPS", 1, true)) -- signed up as Healer
		r = byName(build({ rows[1], rows[2] }, "barrow", plan).list)
		assert.equal("HEALER", r.Shadow.invite.spot)
	end)

	it("tentative comes after everyone signed up, and still fills an open spot", function()
		local out = build({ row("Maybe", "MAGE", "DPS", 500, { status = "t", lead = true }), row("Yes", "ROGUE", "DPS", 1, { rankTier = 3 }) },
			"barrow")
		assert.same({ "Yes", "Maybe" }, names(out.list))
		assert.is_true(out.list[2].invite.picked)
	end)

	it("one player signed up on two characters gets one spot", function()
		local out = build({ row("Main", "ROGUE", "DPS", 200), row("Alt", "MAGE", "DPS", 200, { player = "g-Main" }),
			row("Rog", "ROGUE", "DPS", 100) }, "barrow")
		local r = byName(out.list)
		assert.is_true(r.Alt.invite.picked) -- the raid's only Mage; Rog covers the Rogue
		assert.is_false(r.Main.invite.picked)
		assert.equal("Already in as Alt", IO.Why(r.Main)[1])
	end)

	it("away and Can't come go last, without a number", function()
		local out = build({ row("Away", "MAGE", "DPS", 200, { away = true }), row("No", "MAGE", "DPS", 200, { status = "n" }),
			row("Yes", "MAGE", "DPS", 100) }, "barrow")
		assert.same({ "Yes", "Away", "No" }, names(out.list))
		assert.is_nil(out.list[2].invite.n)
		assert.equal("Marked away that day", IO.Why(out.list[2])[1])
	end)

	it("says what's missing and when the raid is full", function()
		local out = build({ row("Tank", "WARRIOR", "TANK", 100), row("Heal", "PRIEST", "HEALER", 100) }, "barrow")
		assert.is_false(out.full)
		assert.same({ "1 DPS who can tank", "1 healer", "6 DPS", "no Paladin", "no Hunter", "no Rogue", "no Mage", "no Warlock", "no Druid" },
			out.missing)
		local rows = { row("T1", "WARRIOR", "TANK"), row("T2", "DRUID", "TANK"), row("H1", "PRIEST", "HEALER"), row("H2", "PALADIN", "HEALER") }
		for i = 1, 8 do rows[#rows + 1] = row("D" .. i, DPS4[(i - 1) % 4 + 1], "DPS", 100 - i) end
		out = build(rows, "barrow")
		assert.is_true(out.full)
		assert.same({}, out.missing)
		assert.equal(10, #names(out.list, true))
		assert.equal("Raid full", IO.Why(byName(out.list).D8)[1])
	end)

	it("a 20-player raid takes two Paladins, a DPS Druid and a DPS Priest", function()
		local rows = {}
		for i = 1, 3 do rows[#rows + 1] = row("Tank" .. i, "WARRIOR", "TANK", 300) end
		for i = 1, 5 do rows[#rows + 1] = row("Heal" .. i, "PRIEST", "HEALER", 300, { lead = true }) end
		for i = 1, 20 do rows[#rows + 1] = row("Dps" .. i, DPS4[(i - 1) % 4 + 1], "DPS", 300, { lead = true }) end
		rows[#rows + 1] = row("Cat", "DRUID", "DPS", 4, { rankTier = 3 })
		rows[#rows + 1] = row("Shadow", "PRIEST", "DPS", 4, { rankTier = 3 })
		rows[#rows + 1] = row("Ret", "PALADIN", "DPS", 4, { rankTier = 3 })
		rows[#rows + 1] = row("Holy", "PALADIN", "HEALER", 4, { rankTier = 3 })
		local out = build(rows, "hyjal")
		local r = byName(out.list)
		for _, name in ipairs({ "Cat", "Shadow", "Ret", "Holy" }) do assert.is_true(r[name].invite.picked, name) end
		assert.equal(20, #names(out.list, true))
		assert.is_true(out.full)
		assert.same({}, out.missing)
	end)

	it("keeps DPS spots for classes that can only be DPS", function()
		-- Four hybrids ranked above the pure DPS classes: all eight still fit.
		local rows = { row("Tank", "WARRIOR", "TANK", 90, { rankTier = 3 }), row("Tank2", "WARRIOR", "TANK", 90, { rankTier = 3 }),
			row("HolyP", "PRIEST", "HEALER", 90, { rankTier = 3 }), row("HolyD", "DRUID", "HEALER", 90, { rankTier = 3 }),
			row("HolyP2", "PRIEST", "HEALER", 89, { rankTier = 3 }), row("HolyD2", "DRUID", "HEALER", 89, { rankTier = 3 }) }
		for _, c in ipairs({ "WARRIOR", "PALADIN", "PRIEST", "DRUID" }) do rows[#rows + 1] = row("Dps" .. c, c, "DPS", 300, { lead = true }) end
		for _, c in ipairs(DPS4) do for i = 1, 5 do rows[#rows + 1] = row(c .. i, c, "DPS", 80, { rankTier = 3 }) end end
		local out = build(rows, "barrow")
		assert.same({}, out.missing)
	end)

	it("players already In keep their spots; the rest is picked around them", function()
		local seeds = { row("InTank", "WARRIOR", "TANK", 5), row("InMage", "MAGE", "DPS", 5) }
		local out = build({ row("Tank", "WARRIOR", "TANK", 300), row("Tank2", "WARRIOR", "TANK", 200), row("Mage", "MAGE", "DPS", 300) },
			"barrow", nil, 1, seeds)
		local r = byName(out.list)
		assert.is_true(r.Tank.invite.picked)
		assert.is_false(r.Tank2.invite.picked)
		assert.equal("TANK", out.spots["g-InTank"])
		assert.equal("OFFTANK", out.spots["g-Tank"])
		for _, m in ipairs(out.missing) do assert.not_equal("no Mage", m) end
	end)

	it("gives the same answer whatever order the sign-ups arrive in", function()
		local rows = {}
		for i = 1, 30 do rows[i] = row("P" .. i, IO.CLASSES[i % 8 + 1], i % 5 == 0 and "HEALER" or i % 7 == 0 and "TANK" or "DPS", 60 + i % 4,
			{ rankTier = i % 3 + 1 }) end
		local first = names(build(rows, "barrow", nil, 2).list)
		local back = {}
		for i = #rows, 1, -1 do back[#back + 1] = rows[i] end
		assert.same(first, names(build(back, "barrow", nil, 2).list))
	end)
end)

---------------------------------------------------------------------------
-- In the raid: Auto-fill, Reset, two groups, the page
---------------------------------------------------------------------------
local function R(i) return "Player-1-R" .. i end
-- 4 tanks, 5 healers, 16 DPS signed up for a raid five days ahead.
local function world(key)
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1, class = "WARRIOR" })
	local cls = { "WARRIOR", "WARRIOR", "DRUID", "PALADIN", "PRIEST", "PRIEST", "PALADIN", "DRUID", "PRIEST" }
	for i = 1, 25 do
		W.member("Raider " .. string.char(64 + i), R(i), { rank = i % 4 == 0 and "Trial Raider" or "Raider", rankIndex = 3,
			class = cls[i] or DPS4[i % 4 + 1] })
	end
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[W.player.guid] = true
	SK.DB.settings.reduceMotion = true
	local B = SK.RaidBoard
	local e = B:Create(key or "barrow", W.now + 5 * 86400)
	local list = {}
	for i = 1, 25 do
		list[R(i)] = { s = "y", r = i <= 4 and "TANK" or i <= 9 and "HEALER" or "DPS", u = W.now - i * 60, f = W.now - i * 60 }
	end
	B:Get().signups[e.id] = list
	return SK, W, B, e
end
local function groups(SK, e, key)
	local B = SK.RaidBoard
	return SK.RaidGroups.Layout(B:Get(), e, (B.LineUp(B:Get(), e, B.Ctx())), key)
end

describe("v0.19.0 two Barrow Deeps groups", function()
	it("new Barrow Deeps raids start with two, officers can change it", function()
		local SK, W, B, e = world()
		assert.same({ barrow = 2 }, e.ru)
		assert.equal(20, B.EventSize(e))
		assert.equal("2 x 10", B.SizeText(e))
		assert.is_true(SK.RaidGroups:SetRuns(e.id, "barrow", 1))
		assert.equal(10, B.EventSize(e))
		assert.equal("10", B.SizeText(e))
		assert.is_nil(B:Create("hyjal", W.now + 86400).ru)
		-- a raid that gets Barrow Deeps later
		local tbd = B:Create({}, W.now + 2 * 86400)
		assert.is_true(B:SetRaids(tbd.id, { "barrow" }))
		assert.same({ barrow = 2 }, B:Get().events[tbd.id].ru)
		-- adding another instance doesn't bring back a run officers took away
		assert.is_true(B:SetRaids(e.id, { "barrow", "ony" }))
		assert.is_nil(B:Get().events[e.id].ru)
		assert.equal(0, #SK.errors)
	end)

	it("a member's group stays one group", function()
		local SK, W = H.load()
		W.member("Pip Hocus", W.player.guid, { rank = "Member", rankIndex = 5 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		assert.is_nil(SK.RaidBoard:Create("barrow", W.now + 86400).ru)
	end)
end)

describe("v0.19.0 Auto-fill and Reset", function()
	it("Auto-fill puts exactly the picked players in, spots and classes spread over both groups", function()
		local SK, _, B, e = world()
		local rows = B.LineUp(B:Get(), e, B.Ctx())
		local order = SK.InviteOrder.Build(rows, SK.InviteOrder.Needs("barrow", 2), e.at, {})
		local placed, benched = SK.RaidGroups:Fill(e.id)
		assert.equal(20, placed)
		assert.equal(5, benched)
		for _, r in ipairs(order.list) do
			assert.equal(r.invite.picked and "i" or "b", B.PlaceOf(B:Get(), e.id, r.guid), r.name)
		end
		local L = groups(SK, e)
		for run = 0, 1 do
			local role, class = { TANK = 0, HEALER = 0, DPS = 0 }, {}
			for g = 1, 2 do
				for _, r in ipairs(L.groups[run * 2 + g]) do
					role[r.role] = role[r.role] + 1
					class[r.class] = (class[r.class] or 0) + 1
				end
			end
			assert.same({ TANK = 2, HEALER = 2, DPS = 6 }, role)
			assert.equal(8, SK.Count(class))
		end
		assert.equal(0, #SK.errors)
	end)

	it("leaves people available, not benched, while the raid has room", function()
		local SK, _, B, e = world()
		local list = B:Get().signups[e.id]
		for i = 10, 25 do list[R(i)] = nil end -- no DPS: 4 tanks, 5 healers for 4 + 4 spots
		local placed, benched, out = SK.RaidGroups:Fill(e.id)
		assert.equal(8, placed)
		assert.equal(0, benched)
		assert.equal("12 DPS", out.missing[1])
	end)

	it("Reset undoes moves by hand and gives the invite order again", function()
		local SK, _, B, e = world()
		local RG = SK.RaidGroups
		RG:Fill(e.id)
		local before = B:Get().places[e.id]
		local want, slot = {}, {}
		for g, p in pairs(before) do want[g], slot[g] = p.v, (RG.SlotOf(B:Get(), RG.SlotId(e), g)) end
		-- An officer swaps people around by hand and marks one late.
		RG:CycleMark(e.id, R(10))
		for i = 1, 5 do RG:Move(e.id, R(i), { kind = "bench" }) end
		RG:Move(e.id, R(20), { kind = "available" })
		local ok = RG:Reset(e.id)
		assert.equal(20, ok)
		for g, v in pairs(want) do
			assert.equal(v, B.PlaceOf(B:Get(), e.id, g))
			assert.equal(slot[g], (RG.SlotOf(B:Get(), RG.SlotId(e), g)))
		end
		local L, count = groups(SK, e), 0
		for g = 1, 4 do count = count + #L.groups[g]; assert.equal(5, #L.groups[g]) end
		assert.equal(20, count)
		assert.equal("l", select(2, RG.SlotOf(B:Get(), RG.SlotId(e), R(10))))
		-- pressing it again changes nothing
		local u = B.Digest(B:Get())[e.id]
		RG:Reset(e.id)
		assert.equal(u, B.Digest(B:Get())[e.id])
		assert.equal(0, #SK.errors)
	end)

	it("Reset puts swapped full groups back", function()
		local SK, _, B, e = world()
		local RG = SK.RaidGroups
		RG:Fill(e.id)
		local L0 = groups(SK, e)
		for i = 1, 5 do
			assert.is_true(RG:Move(e.id, L0.groups[1][i].guid, { kind = "group", n = 3 }, L0.groups[3][i].guid))
		end
		assert.equal(3, (RG.SlotOf(B:Get(), RG.SlotId(e), L0.groups[1][1].guid)))
		assert.equal(20, (RG:Reset(e.id)))
		for g = 1, 4 do
			for _, x in ipairs(L0.groups[g]) do assert.equal(g, (RG.SlotOf(B:Get(), RG.SlotId(e), x.guid))) end
		end
	end)

	it("Reset takes out someone who can't come any more, and members can't use it", function()
		local SK, W, B, e = world()
		SK.RaidGroups:Fill(e.id)
		local s = B:Get().signups[e.id][R(1)]
		s.s, s.f, s.u = "n", nil, W.now
		SK.RaidGroups:Reset(e.id)
		assert.is_nil(B.PlaceOf(B:Get(), e.id, R(1)))
		W.member("Pip Hocus", W.player.guid, { rank = "Member", rankIndex = 5 })
		SK.Identity:ReadRoster()
		assert.is_nil((SK.RaidGroups:Reset(e.id)))
	end)

	it("Reset of one instance leaves the night's other instance alone", function()
		local SK, _, B, e = world()
		B:SetRaids(e.id, { "barrow", "hyjal" })
		local RG = SK.RaidGroups
		assert.is_true(RG:Move(e.id, R(25), { kind = "group", n = 2 }, nil, "hyjal"))
		-- R10 signed up last: not in Barrow Deeps' pick, but still In for Hyjal.
		assert.is_true(RG:Move(e.id, R(10), { kind = "group", n = 3 }, nil, "hyjal"))
		RG:Reset(e.id, "barrow")
		assert.equal(2, (RG.SlotOf(B:Get(), RG.SlotId(e, "hyjal"), R(25))))
		assert.equal(3, (RG.SlotOf(B:Get(), RG.SlotId(e, "hyjal"), R(10))))
		assert.equal("i", B.PlaceOf(B:Get(), e.id, R(10)))
	end)
end)

describe("v0.19.0 the Raids page in invite order", function()
	local function open(SK, view)
		H.loadUI(SK)
		SK.DB.settings.raidsView = view or "upcoming"
		SK.MainFrame:Open("raids")
	end

	it("officers see it numbered, can sort, and go back with Invite order", function()
		local SK, _, B, e = world()
		open(SK)
		local RT = SK.RaidsTab
		RT.selected = e.id
		RT:Refresh()
		local keys = {}
		for _, c in ipairs(RT.INVITE_COLUMNS) do keys[#keys + 1] = c.key end
		assert.same({ "n", "name", "status", "place", "role", "rank", "signed" }, keys)
		assert.equal("#", RT.INVITE_COLUMNS[1].title)
		local order = SK.InviteOrder.Build(B.LineUp(B:Get(), e, B.Ctx()), SK.InviteOrder.Needs("barrow", 2), e.at, {})
		local want = {}
		for i = 1, 25 do want[i] = order.list[i].name; assert.equal(want[i], RT.lineup.items[i].name) end
		assert.is_false(RT.inviteBtn:IsShown())
		RT.lineup.headerButtons[2]:GetScript("OnClick")()
		assert.equal("Raider A", RT.lineup.items[1].name)
		assert.is_true(RT.inviteBtn:IsShown())
		RT.inviteBtn:GetScript("OnClick")(RT.inviteBtn)
		assert.equal(want[1], RT.lineup.items[1].name)
		assert.is_false(RT.inviteBtn:IsShown())
		assert.truthy(RT.inviteText:GetText():find("Raid full after 20", 1, true))
		-- another raid starts in invite order again
		RT.lineup.headerButtons[2]:GetScript("OnClick")()
		local other = B:Create("hyjal", e.at + 86400)
		RT.selected = other.id
		RT:Refresh()
		assert.is_false(RT.inviteBtn:IsShown())
		assert.truthy(RT.inviteText:GetText():find("^Missing: "))
		assert.equal(0, #SK.errors, tostring(SK.errors[1] and SK.errors[1].msg))
	end)

	it("uses the planner's mains and backups", function()
		local SK, _, B, e = world()
		B:Get().signups[e.id][R(3)], B:Get().signups[e.id][R(4)] = nil, nil
		SK.OfficerDir:SetTier(R(22), "DPS", "m")
		SK.OfficerDir:SetTier(R(22), "TANK", "b")
		open(SK)
		local RT = SK.RaidsTab
		RT.selected = e.id
		RT:Refresh()
		local r = byName(RT.lineup.items)["Raider V"]
		assert.equal("OFFTANK", r.invite.spot)
	end)

	it("members keep the old list, without numbers", function()
		local SK, W, B, e = world()
		SK.DB.officer[W.player.guid] = nil
		open(SK)
		local RT = SK.RaidsTab
		RT.selected = e.id
		RT:Refresh()
		local rows = B.LineUp(B:Get(), e, B.Ctx())
		for i, r in ipairs(rows) do
			assert.equal(r.name, RT.lineup.items[i].name)
			assert.is_nil(RT.lineup.items[i].invite)
		end
		assert.is_false(RT.inviteBtn:IsShown())
		assert.is_false(RT.inviteText:IsShown())
		assert.equal("name", RT.lineup.opts.columns[1].key)
	end)

	it("Reset order on Groups asks first", function()
		local SK, _, B, e = world()
		open(SK, "groups")
		local RT = SK.RaidsTab
		RT.selected = e.id
		RT:Refresh()
		RT.grpReset:GetScript("OnClick")(RT.grpReset)
		assert.is_nil(B.PlaceOf(B:Get(), e.id, R(25)))
		assert.is_true(RT.runMenu:Run("Clear and fill in invite order"))
		assert.equal("i", B.PlaceOf(B:Get(), e.id, R(25)))
		assert.truthy(RT.setupMsg:find("20 players placed", 1, true))
		assert.equal(0, #SK.errors, tostring(SK.errors[1] and SK.errors[1].msg))
	end)
end)
