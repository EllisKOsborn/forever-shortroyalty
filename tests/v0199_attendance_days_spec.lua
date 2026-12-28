-- v0.19.9 (officers, 28 Dec): attendance only counts raids on the guild's
-- raid days (Monday, Thursday) and only those since the player joined the
-- guild (read from the game's guild log). Members no longer see what a
-- raid is missing.
local H = require("tests.helpers.load")

local BOB, CAT, DAN, EVE = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E"
local DAY = 86400

local function at(y, m, d, h) return os.time({ year = y, month = m, day = d, hour = h or 20 }) end
local THU17, MON21, THU24, SAT26, MON28 = at(2026, 12, 17), at(2026, 12, 21), at(2026, 12, 24), at(2026, 12, 26), at(2026, 12, 28)

local function setup(rank)
	local SK, W = H.load()
	SK.Attendance.RAID_DAYS = SK.Attendance.REAL_RAID_DAYS
	W.now = MON28 + 2 * 3600
	W.member("Pip", W.player.guid, { rank = rank or "Officer", rankIndex = rank and 5 or 1 })
	W.member("Bob", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat", CAT, { rank = "Raider", rankIndex = 3 })
	W.member("Durth Durth", DAN, { rank = "Trial Raider", rankIndex = 4 })
	W.member("Eve", EVE, { rank = "Member", rankIndex = 5 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function record(A, t, signups, seen)
	local rec = A.NewCheck({ id = "R:" .. t, raid = "barrow", at = t }, BOB, t)
	local su = {}
	for g, s in pairs(signups) do su[g] = { s = s } end
	A.AddCheck(rec, t, seen or {}, { [CAT] = { name = "Cat" }, [DAN] = { name = "Durth Durth" } }, su)
	return rec
end

describe("v0.19.9 raid days", function()
	it("only Monday and Thursday raids count by themselves", function()
		local SK = setup()
		local A = SK.Attendance
		for t, counts in pairs({ [THU17] = true, [MON21] = true, [THU24] = true, [SAT26] = false, [MON28] = true,
			[at(2026, 12, 30)] = false }) do
			assert.equal(not counts, A.NotCounted(record(A, t, {})), os.date("%A", t))
		end
	end)

	it("an officer can still count a raid on another day, or leave out a Monday", function()
		local SK, W = setup()
		local A = SK.Attendance
		local store = A:Store()
		local sat, mon = record(A, SAT26, { [CAT] = "y" }, { [CAT] = true }), record(A, MON28, { [CAT] = "y" })
		store[sat.id], store[mon.id] = sat, mon
		assert.is_true(A:SetCounts(sat.id, true))
		assert.is_false(A.NotCounted(sat))
		assert.is_true(A:SetCounts(mon.id, false))
		assert.is_true(A.NotCounted(mon))
		-- Shared like before: the mark survives the trip.
		assert.is_false(A.NotCounted(A.Copy(sat)))
		assert.is_true(A.ValidRecord(A.Copy(sat), W.now))
	end)

	it("a Saturday raid changes nobody's percentage, in every view", function()
		local SK, W = setup()
		local A = SK.Attendance
		local recs = { record(A, MON28, { [CAT] = "y" }, { [CAT] = true }), record(A, SAT26, { [CAT] = "y" }) }
		assert.same({ attended = 1, raids = 1, pct = 100 }, A.Rates(recs, { [CAT] = { CAT } })[CAT])
		local t = A.Totals(recs)[1]
		assert.same({ 1, 100, 0 }, { t.counted, t.pct, t.missed })
		local p = A.PlayerRows(recs, { { guid = CAT, name = "Cat", chars = { CAT } } }, W.now)[1]
		assert.same({ 1, 1, 0 }, { p.recent.raids, p.all.raids, p.missed })
		assert.equal(1, #SK.Promotion.Raids(recs, W.now))
	end)

	it("the soft reserve bonus isn't tied to the day, only to Doesn't count", function()
		local SK, W = setup()
		local A = SK.Attendance
		local sat = record(A, SAT26, { [CAT] = "y" }, { [CAT] = true })
		local ev = { id = sat.id, raid = "barrow", at = SAT26 }
		local where, kind = SK.LootNight.WhoGets(ev, nil, nil, sat, W.now)
		assert.same({ "raid", "credit" }, { where(CAT), kind })
		sat.nc = { v = true, u = W.now }
		assert.equal("nocredit", (SK.LootNight.WhoGets(ev, nil, nil, sat, W.now))(CAT))
	end)

	it("the hover on a raid that doesn't count never says yes", function()
		local SK = setup()
		local A = SK.Attendance
		local row = A.Rows(record(A, SAT26, { [CAT] = "y" }, { [CAT] = true }))[1]
		assert.equal("Attendance credit: no (this raid doesn't count)", A.CreditText(row, true))
		assert.equal("Attendance credit: yes", A.CreditText(row))
	end)
end)

describe("v0.19.9 only raids since they joined", function()
	local function four(A)
		local seen = { [CAT] = true, [DAN] = true }
		return { record(A, MON28, { [CAT] = "y", [DAN] = "y" }, seen), record(A, THU24, { [CAT] = "y", [DAN] = "y" }, seen),
			record(A, MON21, { [CAT] = "y" }, seen), record(A, THU17, { [CAT] = "y" }) }
	end

	it("someone who joined a week ago is measured on the raids since", function()
		local SK, W = setup()
		local A = SK.Attendance
		local recs, joined = four(A), { [DAN] = at(2026, 12, 22) }
		local r = A.Rates(recs, { [CAT] = { CAT }, [DAN] = { DAN } }, joined)
		assert.same({ 2, 2, 100 }, { r[DAN].attended, r[DAN].raids, r[DAN].pct })
		assert.same({ 3, 4, 75 }, { r[CAT].attended, r[CAT].raids, r[CAT].pct })
		local rows = A.PlayerRows(recs, { { guid = DAN, name = "Durth Durth", chars = { DAN } } }, W.now, joined)
		assert.same({ 2, 2, joined[DAN] }, { rows[1].recent.raids, rows[1].all.raids, rows[1].joined })
		for _, t in ipairs(A.Totals(recs, joined)) do
			assert.same(t.guid == DAN and { 2, 100 } or { 4, 75 }, { t.counted, t.pct })
		end
	end)

	it("an alt that joined later doesn't shorten its player's history", function()
		local SK = setup()
		local A = SK.Attendance
		local recs = four(A)
		-- Cat's join is older than the log (unknown): everything counts.
		assert.equal(4, A.Rates(recs, { [CAT] = { CAT, DAN } }, { [DAN] = MON28 })[CAT].raids)
		-- Both known: the earliest.
		assert.equal(3, A.Rates(recs, { [CAT] = { CAT, DAN } }, { [DAN] = MON28, [CAT] = at(2026, 12, 20) })[CAT].raids)
	end)

	it("joined after the last raid: no percentage yet, not 0%", function()
		local SK, W = setup()
		local A = SK.Attendance
		local joined = { [EVE] = MON28 + 3600 }
		local r = A.Rates(four(A), { [EVE] = { EVE } }, joined)[EVE]
		assert.equal(0, r.raids)
		assert.is_nil(r.pct)
		assert.equal(0, A.PlayerRows(four(A), { { guid = EVE, name = "Eve", chars = { EVE } } }, W.now, joined)[1].missed)
	end)

	it("joined within the hour before a raid they earned credit in: it counts (the log is by the hour)", function()
		local SK = setup()
		local A = SK.Attendance
		local r = A.Rates(four(A), { [DAN] = { DAN } }, { [DAN] = THU24 + 1800 })[DAN]
		assert.same({ 2, 2 }, { r.attended, r.raids })
	end)

	it("the two-month rule still needs two months in the guild", function()
		local SK, W = setup()
		local A, Pr = SK.Attendance, SK.Promotion
		local recs = {}
		local t = MON28
		for _ = 1, 9 do -- nine weeks of Mondays and Thursdays
			for _, x in ipairs({ t, t - 4 * DAY }) do
				recs[#recs + 1] = record(A, x, { [CAT] = "y", [DAN] = "y" }, { [DAN] = x > MON28 - 30 * DAY, [CAT] = true })
			end
			t = t - 7 * DAY
		end
		local joined = { [DAN] = MON28 - 30 * DAY }
		local c = Pr.Check(recs, W.now, { [CAT] = { CAT }, [DAN] = { DAN } }, joined)
		assert.is_true(c[CAT].ready)
		assert.equal(100, c[DAN].pct)
		assert.is_true(c[DAN].raids >= Pr.MIN_RAIDS)
		assert.is_false(c[DAN].ready)
		assert.is_false(c[DAN].low)
		assert.truthy(Pr.Text(c[DAN]):find("in the guild less than two months", 1, true))
	end)

	it("the planner rows take the date from the member list", function()
		local SK, W = setup()
		local A = SK.Attendance
		SK.DBM:Guild().members[DAN].joinedAt = at(2026, 12, 22)
		local rows = { { guid = DAN, name = "Durth Durth", chars = { DAN } } }
		SK.Promotion.Annotate(rows, four(A), W.now, SK.DBM:Guild().members, {})
		assert.equal(2, rows[1].promo.raids)
		assert.same({ [DAN] = at(2026, 12, 22) }, A.Joined(SK.DBM:Guild().members))
	end)
end)

describe("v0.19.9 the guild log", function()
	-- { type, player1, player2, rank, year, month, day, hour } like the game.
	local function log(events)
		_G.GetNumGuildEvents = function() return #events end
		_G.GetGuildEventInfo = function(i) return unpack(events[i], 1, 8) end
	end
	after_each(function()
		_G.GetNumGuildEvents, _G.GetGuildEventInfo, _G.QueryGuildEventLog = nil, nil, nil
	end)

	it("reads who joined and when; the newest join wins", function()
		local SK, W = setup()
		log({ { "join", "Durth Durth", nil, nil, 0, 1, 2, 0 }, { "quit", "Durth Durth", nil, nil, 0, 0, 20, 0 },
			{ "invite", "Pip", "Durth Durth", nil, 0, 0, 7, 3 }, { "join", "Durth Durth", nil, nil, 0, 0, 7, 2 },
			{ "promote", "Pip", "Cat", "Raider", 0, 0, 1, 0 }, { "join", "Gone Already", nil, nil, 0, 0, 3, 0 } })
		SK.GuildLog:Read()
		local members = SK.DBM:Guild().members
		assert.equal(W.now - 7 * DAY - 2 * 3600, members[DAN].joinedAt)
		assert.is_nil(members[CAT].joinedAt)
		assert.same({ 6, 3, 1 }, { SK.GuildLog.events, SK.GuildLog.joins, SK.GuildLog.known })
	end)

	it("keeps the date steady between reads, and once the log has moved on", function()
		local SK, W = setup()
		log({ { "join", "Durth Durth", nil, nil, 0, 0, 7, 2 } })
		SK.GuildLog:Read()
		local first = SK.DBM:Guild().members[DAN].joinedAt
		W.now = W.now + 1800 -- still "2 hours ago"
		SK.GuildLog:Read()
		assert.equal(first, SK.DBM:Guild().members[DAN].joinedAt)
		W.now = first + 33 * DAY
		log({ { "join", "Durth Durth", nil, nil, 0, 1, 2, 0 } }) -- a month is 28 to 31 days
		SK.GuildLog:Read()
		assert.equal(first, SK.DBM:Guild().members[DAN].joinedAt)
		log({})
		SK.GuildLog:Read()
		assert.equal(first, SK.DBM:Guild().members[DAN].joinedAt)
	end)

	it("officers' games ask for it once the roster is in, then every half hour; members' don't", function()
		for _, rank in ipairs({ "Officer", "Member" }) do
			local SK, W = setup(rank == "Member" and "Member" or nil)
			local asked = 0
			_G.QueryGuildEventLog = function() asked = asked + 1 end
			SK.GuildLog:OnLogin()
			SK:Fire("ROSTER_UPDATED")
			SK:Fire("ROSTER_UPDATED")
			assert.equal(rank == "Officer" and 1 or 0, asked)
			W.now = W.now + 1801
			SK:Fire("ROSTER_UPDATED")
			assert.equal(rank == "Officer" and 2 or 0, asked)
		end
	end)

	it("does nothing on a game without the log, or with broken rows", function()
		local SK = setup()
		assert.has_no.errors(function() SK.GuildLog:Ask(); SK.GuildLog:Read() end)
		log({ { "join" }, { "join", "Durth Durth", nil, nil, nil, nil, nil, nil }, {} })
		assert.has_no.errors(function() SK.GuildLog:Read() end)
		assert.is_nil(SK.DBM:Guild().members[DAN].joinedAt)
	end)
end)

describe("v0.19.9 the pages", function()
	local function ui(rank)
		local SK, W = setup(rank)
		H.loadUI(SK)
		SK.MainFrame:OnInit()
		SK.MainFrame:Open("raids")
		return SK, W, SK.RaidsTab
	end

	it("only the officer view says what the raid is missing", function()
		local SK = ui()
		local RT = SK.RaidsTab
		local measure = function(t) return #t * 7 end
		local inv = { key = "barrow", runs = 2, missing = { "1 DPS who can tank", "1 more Rogue" }, list = {} }
		assert.truthy(RT.InviteText(inv, 454, measure, true):find("^Missing: "))
		assert.equal("Listed in invite order.", RT.InviteText(inv, 454, measure, false))
		local full = { key = "barrow", runs = 2, missing = { "1 more Rogue" }, full = true, picked = 20, list = {} }
		assert.equal("Raid full after 20.", RT.InviteText(full, 454, measure, false))
		assert.equal("Listed in invite order.", RT.InviteText({ key = "barrow", runs = 2, missing = {}, list = {} }, 454, measure, false))
		assert.truthy(table.concat(RT.InviteTip(inv, true, true), " "):find("Missing:", 1, true))
		assert.is_nil(table.concat(RT.InviteTip(inv, false, false), " "):find("Missing:", 1, true))
	end)

	it("on the page: the line follows /sr officer", function()
		local SK, W, RT = ui()
		W.now = MON28 - DAY
		SK.DB.officer[W.player.guid] = true
		local ev = SK.RaidBoard:Create({ "barrow" }, MON28)
		SK.RaidBoard:SignUp(ev.id, "y", "DPS")
		SK.DB.settings.raidsView = "upcoming"
		RT.selected = ev.id
		RT:Refresh()
		assert.truthy(RT.inviteText:GetText():find("Missing: ", 1, true))
		SK.DB.officer[W.player.guid] = nil
		RT:Refresh()
		assert.equal("Listed in invite order.", RT.inviteText:GetText())
	end)

	it("a raid on another day says why it doesn't count", function()
		local SK, W, RT = ui()
		local sat = record(SK.Attendance, SAT26, { [CAT] = "y" })
		assert.truthy(RT.RecordingText(nil, W.now, sat):find("doesn't count (not a Monday or Thursday)", 1, true))
		sat.nc = { v = true, u = W.now }
		assert.is_nil(RT.RecordingText(nil, W.now, sat):find("not a Monday", 1, true))
		assert.truthy(RT.RecordingText(nil, W.now):find("Monday and Thursday raids", 1, true))
	end)
end)
