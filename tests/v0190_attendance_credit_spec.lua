-- v0.19.0 (the officers' document, 22 Dec; owner's answers): attendance is
-- all or nothing. Credit = signed up and online at the start on the
-- character you signed up with; Tentative only counts in the raid group;
-- voluntary raids give no credit and no bonus; percentages are out of all
-- counted raids. The reserve bonus follows the credit.
local H = require("tests.helpers.load")

local BOB, CAT, DAN, EVE, FAY = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E", "Player-1-F"
local DEATHBRINGER = 17068
local DAY = 86400

local function setup()
	local SK, W = H.load()
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Bob", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat", CAT, { rank = "Raider", rankIndex = 3 })
	W.member("Dan", DAN, { rank = "Trial Raider", rankIndex = 4 })
	W.member("Eve", EVE, { rank = "Member", rankIndex = 5 })
	W.member("Fay", FAY, { rank = "Alt", rankIndex = 6 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function online(SK, W, guid, on)
	for _, x in ipairs(W.roster) do if x.guid == guid then x.online = on end end
	SK.Identity:ReadRoster()
end

local function rowOf(rows, guid)
	for _, r in ipairs(rows) do if r.guid == guid then return r end end
end

local function printed(W, text)
	for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
	return false
end

-- One record: signups { [guid] = "y" }, seen { [guid] = true } online at t.
local function record(A, id, at, signups, seen, t, group)
	local rec = A.NewCheck({ id = id, raid = "ony", at = at }, BOB, t or at)
	local su = {}
	for g, s in pairs(signups) do su[g] = { s = s } end
	A.AddCheck(rec, t or at, seen, {}, su, nil, group)
	return rec
end

describe("v0.19.0 attendance credit", function()
	it("signed up and online at the start: credit; late, offline, can't come, no sign-up: none", function()
		local SK = setup()
		local A = SK.Attendance
		local rec = record(A, "R:1", 1000, { [BOB] = "y", [CAT] = "y", [DAN] = "n", [EVE] = "y" },
			{ [BOB] = true, [DAN] = true, [FAY] = true }, 1000,
			{ guild = { [BOB] = true, [FAY] = true, [EVE] = true }, pugs = {} })
		A.AddCheck(rec, 1300, { [CAT] = true }, {}, { [CAT] = { s = "y" } })
		assert.same({ [BOB] = true }, A.Credit(rec))
		local rows = A.Rows(rec)
		assert.is_true(rowOf(rows, BOB).credit)
		assert.is_false(rowOf(rows, CAT).credit)
		assert.equal("late", rowOf(rows, CAT).result)
		assert.equal("declined", rowOf(rows, DAN).result) -- was "on time" before v0.19.0
		assert.equal("missed", rowOf(rows, EVE).result)   -- in the group on another character
		assert.is_true(rowOf(rows, EVE).otherChar)
		assert.is_false(rowOf(rows, FAY).credit)          -- never signed up
	end)

	it("Tentative counts only online at the start and in the raid group", function()
		local SK = setup()
		local A = SK.Attendance
		local group = { guild = { [CAT] = true, [EVE] = true }, pugs = {} }
		local rec = record(A, "R:1", 1000, { [CAT] = "t", [DAN] = "t", [EVE] = "t" },
			{ [CAT] = true, [DAN] = true }, 1000, group)
		assert.same({ [CAT] = true }, A.Credit(rec))
		local rows = A.Rows(rec)
		assert.equal("full", rowOf(rows, CAT).result)
		assert.equal("maybe", rowOf(rows, DAN).result)
		assert.equal("maybe", rowOf(rows, EVE).result)
		-- Invited a few minutes later, online since the start: counts.
		A.AddCheck(rec, 1400, { [DAN] = true }, {}, { [DAN] = { s = "t" } }, nil,
			{ guild = { [DAN] = true }, pugs = {} })
		assert.is_true(A.Credit(rec)[DAN])
	end)

	it("a Bench tick alone gives no credit; a benched player online at the start has it anyway", function()
		local SK = setup()
		local A = SK.Attendance
		local rec = record(A, "R:1", 1000, { [CAT] = "y", [DAN] = "y" }, { [CAT] = true })
		rec.pb[CAT] = true
		rec.bench[DAN] = { v = true, u = 1000 }
		assert.same({ [CAT] = true }, A.Credit(rec))
	end)

	it("the sign-up counts as it was at the start", function()
		local SK = setup()
		local A = SK.Attendance
		local rec = record(A, "R:1", 1000, { [CAT] = "y" }, { [CAT] = true })
		-- 5 minutes in: Cat can't come after all, Dan signs up.
		local after = { [CAT] = { s = "n", w = 1290, u = 1290 }, [DAN] = { s = "y", f = 1295, u = 1295 } }
		A.AddCheck(rec, 1300, { [CAT] = true, [DAN] = true }, {}, after)
		assert.same({ [CAT] = true }, A.Credit(rec))
		assert.is_nil(rec.signed[DAN])
		-- The same for a game that only starts looking then.
		local late = A.NewCheck({ id = "R:1", raid = "ony", at = 1000 }, BOB, 1300)
		A.AddCheck(late, 1300, { [CAT] = true, [DAN] = true }, {}, after)
		assert.equal("y", late.signed[CAT])
		assert.is_nil(late.signed[DAN])
	end)

	it("a game that missed the start never overrules one that saw it", function()
		local SK = setup()
		local A = SK.Attendance
		local function both()
			local seen = record(A, "R:1", 1000, { [BOB] = "y", [CAT] = "y" }, { [BOB] = true })
			local late = record(A, "R:1", 1000, { [BOB] = "y", [CAT] = "y" }, { [CAT] = true }, 1360)
			return seen, late
		end
		assert.is_true(A.StartSeen(both()))
		local seen, late = both()
		assert.is_false(A.StartSeen(late))
		assert.is_true(A.Credit(late)[CAT]) -- the best we know, on its own
		local out = A.Merge(seen, A.Copy(late))
		assert.same({ [BOB] = true }, A.Credit(out))
		assert.equal("l", out.o[CAT])
		seen, late = both()
		out = A.Merge(late, A.Copy(seen)) -- the other way round
		assert.same({ [BOB] = true }, A.Credit(out))
		assert.is_true(A.StartSeen(out))
	end)

	it("Doesn't count: shared, newest wins, and out of every percentage", function()
		local SK, W = setup()
		local A = SK.Attendance
		local store = A:Store()
		store["R:1"] = record(A, "R:1", W.now - DAY, { [CAT] = "y" }, {})
		store["R:2"] = record(A, "R:2", W.now - 2 * DAY, { [CAT] = "y" }, { [CAT] = true })
		local players = { [CAT] = { CAT } }
		assert.same({ attended = 1, raids = 2, pct = 50 }, A.Rates(A.Sorted(store), players)[CAT])
		assert.is_true(A:SetCounts("R:1", false))
		assert.is_true(A.NotCounted(store["R:1"]))
		assert.same({}, A.Credit(store["R:1"]))
		assert.same({ attended = 1, raids = 1, pct = 100 }, A.Rates(A.Sorted(store), players)[CAT])
		-- Over the wire and merged by who changed it last.
		local copy = A.Copy(store["R:1"])
		assert.is_true(A.ValidRecord(copy, W.now))
		local mine = record(A, "R:1", W.now - DAY, { [CAT] = "y" }, {})
		local out, changed = A.Merge(mine, copy)
		assert.is_true(changed)
		assert.is_true(A.NotCounted(out))
		W.advance(5)
		assert.is_true(A:SetCounts("R:1", true))
		out = A.Merge(out, A.Copy(store["R:1"]))
		assert.is_false(A.NotCounted(out))
		copy.nc = { v = true, u = W.now + 86400 } -- would win for ever
		assert.is_false((A.ValidRecord(copy, W.now)))
		copy.nc = { v = "yes", u = 1 }
		assert.is_false((A.ValidRecord(copy, W.now)))
	end)

	it("only officers can say a raid doesn't count", function()
		local SK, W = setup()
		local A = SK.Attendance
		A:Store()["R:1"] = record(A, "R:1", W.now - DAY, { [CAT] = "y" }, {})
		SK.DBM:Guild().members[W.player.guid].rank = "Member"
		SK.DBM:Guild().members[W.player.guid].rankIndex = 5
		assert.is_nil((A:SetCounts("R:1", false)))
		assert.is_false(A.NotCounted(A:Store()["R:1"]))
	end)

	it("percentages are out of all counted raids, once per player whichever character", function()
		local SK, W = setup()
		local A = SK.Attendance
		local recs = {
			record(A, "R:1", W.now - DAY, { [EVE] = "y" }, { [EVE] = true }),
			record(A, "R:2", W.now - 2 * DAY, { [FAY] = "y" }, { [FAY] = true }),
			record(A, "R:3", W.now - 3 * DAY, { [EVE] = "y", [FAY] = "y" }, { [EVE] = true, [FAY] = true }),
			record(A, "R:4", W.now - 4 * DAY, { [CAT] = "y" }, { [CAT] = true }),
		}
		local r = A.Rates(recs, { [EVE] = { EVE, FAY }, [DAN] = { DAN } })
		assert.same({ attended = 3, raids = 4, pct = 75 }, r[EVE])
		assert.same({ attended = 0, raids = 4, pct = 0 }, r[DAN])
		assert.is_nil(A.Rates({}, { [DAN] = { DAN } })[DAN].pct)
		-- The old totals use the same share.
		for _, t in ipairs(A.Totals(recs)) do
			if t.guid == CAT then assert.same({ 1, 4, 25 }, { t.credit, t.counted, t.pct }) end
		end
	end)

	it("officers hand each other everything saved, not just 90 days", function()
		local SK, W = setup()
		local A = SK.Attendance
		local old = record(A, "R:old", W.now - 200 * DAY, { [CAT] = "y" }, { [CAT] = true })
		assert.is_table(SK.AttendanceSync.Summary({ ["R:old"] = old }, W.now)["R:old"])
	end)
end)

describe("v0.19.0 the reserve bonus follows attendance credit", function()
	local SK, W, R, LN, id, at

	local function pick(g, item)
		assert(R.MergePick(R:Get(), { e = id, g = g, i = { item }, u = W.now },
			{ now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }))
	end
	local function sign(g, s) SK.RaidBoard:Get().signups[id][g] = { s = s, u = W.now, f = W.now } end
	local function lock() return R:Lock(id, false, function() return false end, function() return true end) end
	local function points(g, item) return R.PointsOf(R:State(), g, item) end

	before_each(function()
		SK, W = setup()
		R, LN = SK.Reserves, SK.LootNight
		at = W.now + 1800
		local e = SK.RaidBoard:Create("ony", at)
		id = e.id
		SK.RaidBoard:Get().signups[id] = {}
		for _, g in ipairs({ CAT, DAN, EVE }) do pick(g, DEATHBRINGER) end
		sign(CAT, "y"); sign(DAN, "y")
		online(SK, W, DAN, false)
	end)

	it("locked before the start: added just after it, to everyone with credit, once", function()
		assert.is_truthy(lock())
		assert.is_true(printed(W, "just after the start"))
		assert.equal(0, points(CAT, DEATHBRINGER))
		SK.Attendance:OnLogin()
		W.advance(1800 + 200)
		assert.equal(10, points(CAT, DEATHBRINGER)) -- not in the raid group: still gets it
		assert.equal(0, points(DAN, DEATHBRINGER))  -- offline at the start
		assert.equal(0, points(EVE, DEATHBRINGER))  -- never signed up
		online(SK, W, DAN, true)
		W.advance(1200)
		assert.equal(10, points(CAT, DEATHBRINGER))
		assert.equal(0, points(DAN, DEATHBRINGER))  -- late
	end)

	it("locked after the start: added at once", function()
		W.advance(1800)
		SK.Attendance:Tick(W.now)
		W.advance(180)
		assert.is_truthy(lock())
		assert.equal(10, points(CAT, DEATHBRINGER))
		assert.equal(0, points(DAN, DEATHBRINGER))
	end)

	it("someone Tentative who's invited after the lock is topped up when the check ends", function()
		sign(DAN, "t")
		online(SK, W, DAN, true)
		W.advance(1800)
		W.raid = { { name = "Pip", guid = W.player.guid }, { name = "Cat", guid = CAT } }
		SK.Attendance:Tick(W.now)
		W.advance(180)
		assert.is_truthy(lock())
		assert.equal(0, points(DAN, DEATHBRINGER))
		table.insert(W.raid, { name = "Dan", guid = DAN })
		SK.Attendance:Tick(W.now + 60)
		W.advance(900)
		assert.equal(10, points(CAT, DEATHBRINGER)) -- once
		assert.equal(10, points(DAN, DEATHBRINGER))
		assert.is_nil(SK.DB.bonusWaiting[id])
	end)

	it("a game that logged in after the start waits for the check to end, so others' records count", function()
		online(SK, W, DAN, false)
		W.advance(1800 + 300)
		online(SK, W, DAN, true)
		SK.Attendance:Tick(W.now) -- sees Dan online, 5 minutes late
		assert.is_truthy(lock())
		assert.is_true(printed(W, "missed the raid's start"))
		assert.equal(0, points(CAT, DEATHBRINGER))
		local seen = record(SK.Attendance, id, at, { [CAT] = "y", [DAN] = "y" }, { [CAT] = true })
		SK.Attendance.Merge(SK.Attendance:Store()[id], seen)
		W.advance(900)
		assert.equal(10, points(CAT, DEATHBRINGER))
		assert.equal(0, points(DAN, DEATHBRINGER))
	end)

	it("only the officer who holds the lock adds a waiting bonus", function()
		assert.is_truthy(lock())
		local l = R:Get().locks[id]
		l.by = BOB -- Bob unlocked and locked again
		SK.Attendance:OnLogin()
		W.advance(1800 + 1200)
		assert.equal(0, points(CAT, DEATHBRINGER))
		assert.is_nil(SK.DB.bonusWaiting[id])
	end)

	it("a waiting bonus survives a login where the guild isn't known yet", function()
		assert.is_truthy(lock())
		local key = SK.guildKey
		SK.guildKey = nil
		R:WatchWaiting()
		R:GrantWaiting(id)
		assert.is_true(SK.DB.bonusWaiting[id])
		SK.guildKey = key
		SK.Attendance:OnLogin()
		W.advance(1800 + 200)
		assert.equal(10, points(CAT, DEATHBRINGER))
	end)

	it("unlocking before the start calls it off; an undone bonus doesn't come back by itself", function()
		assert.is_truthy(lock())
		assert.is_truthy(R:Lock(id, true))
		SK.Attendance:OnLogin()
		W.advance(1800 + 200)
		assert.equal(0, points(CAT, DEATHBRINGER))
		assert.is_truthy(lock())
		assert.equal(10, points(CAT, DEATHBRINGER))
		local n = R.NightEntries(R:Get(), R:State(), id)[1]
		assert.is_truthy(R:Undo(n.id, "wrong"))
		W.advance(600)
		assert.equal(0, points(CAT, DEATHBRINGER))
	end)

	it("a lock survives a reload before the start", function()
		assert.is_truthy(lock())
		assert.is_true(SK.DB.bonusWaiting[id])
		W.timers = {}
		R:OnLogin()
		SK.Attendance:OnLogin()
		W.advance(1800 + 200)
		assert.equal(10, points(CAT, DEATHBRINGER))
		W.advance(900)
		assert.equal(10, points(CAT, DEATHBRINGER))
		assert.is_nil(SK.DB.bonusWaiting[id])
	end)

	it("no attendance on this game: the lock adds nothing and says so; End of night still can", function()
		W.advance(1800 + 1200)
		assert.is_truthy(lock())
		assert.is_true(printed(W, "No attendance for this raid"))
		assert.equal(0, points(CAT, DEATHBRINGER))
		local night = LN:Night(id, true)
		night.seen[CAT] = true
		assert.is_truthy(LN:SaveNight(id))
		assert.equal(10, points(CAT, DEATHBRINGER))
	end)

	it("End of night uses the credit too, whoever was in the group", function()
		W.advance(1800)
		SK.Attendance:Tick(W.now)
		W.advance(300)
		local night = LN:Night(id, true)
		night.seen[EVE], night.seen[DAN] = true, true
		local rows, grants = LN:NightRows(id)
		assert.same({ [CAT] = { DEATHBRINGER } }, grants)
		for _, r in ipairs(rows) do
			if r.guid == EVE then assert.same({ "nothing", "No attendance credit" }, { r.result, r.why }) end
		end
	end)

	it("a voluntary raid adds no bonus, and points already there stay", function()
		assert.is_truthy(R:Adjust(CAT, DEATHBRINGER, 30))
		assert.is_truthy(SK.RaidBoard:SetVoluntary(id, true))
		W.advance(1800 + 300)
		assert.is_truthy(lock())
		assert.is_true(printed(W, "Voluntary raids add no bonus"))
		assert.equal(30, points(CAT, DEATHBRINGER))
		LN:Night(id, true).seen[CAT] = true
		assert.same({}, (select(2, LN:NightRows(id))))
		local ok, why = LN:SaveNight(id)
		assert.is_nil(ok)
		assert.equal("voluntary raids add no bonus", why)
	end)
end)

describe("v0.19.0 the Attendance page", function()
	local SK, W, A, RT
	before_each(function()
		SK, W = setup()
		A = SK.Attendance
		SK.DB.officer[W.player.guid] = true
		SK.OfficerDir:Set("a", FAY, EVE) -- Fay is Eve's alt
		local s = A:Store()
		s["R:1"] = record(A, "R:1", W.now - DAY, { [EVE] = "y", [CAT] = "y", [DAN] = "t" }, { [CAT] = true, [DAN] = true })
		s["R:2"] = record(A, "R:2", W.now - 2 * DAY, { [FAY] = "y", [CAT] = "y" }, { [FAY] = true })
		A.AddCheck(s["R:2"], s["R:2"].at + 300, { [CAT] = true }, {}, { [CAT] = { s = "y" } })
		s["R:3"] = record(A, "R:3", W.now - 100 * DAY, { [CAT] = "y" }, { [CAT] = true })
		H.loadUI(SK)
		RT = SK.RaidsTab
		SK.DB.settings.raidsView = "attendance"
		SK.MainFrame:Open("raids")
	end)

	it("opens on one row per player: two months and all time, late and no-shows", function()
		assert.is_true(RT.players:IsShown())
		assert.is_false(RT.records:IsShown())
		local by = {}
		for _, r in ipairs(A.PlayerRows(A.Sorted(A:Store()), (SK.RosterTab:PlanRows()), W.now)) do by[r.guid] = r end
		assert.is_nil(by[FAY]) -- under Eve
		assert.same({ attended = 1, raids = 2, pct = 50 }, by[EVE].recent)
		assert.same({ attended = 1, raids = 3, pct = 33 }, by[EVE].all)
		assert.same({ 0, 1 }, { by[EVE].late, by[EVE].missed })
		assert.same({ attended = 1, raids = 2, pct = 50 }, by[CAT].recent)
		assert.same({ attended = 2, raids = 3, pct = 67 }, by[CAT].all)
		assert.same({ 1, 0 }, { by[CAT].late, by[CAT].missed })
		assert.equal(0, by[DAN].recent.pct) -- tentative, not in the raid
		assert.truthy(RT.RateText(by[CAT].all):find("2 of 3", 1, true))
		assert.equal(SK.Theme.DASH, RT.RateText({ attended = 0, raids = 0 }))
	end)

	it("Doesn't count takes the raid out for everyone, and puts it back", function()
		SK.DB.settings.attView = "raids"
		RT.record = "R:1"
		RT:Refresh()
		assert.is_true(RT.countChip:IsShown())
		RT.countChip:GetScript("OnClick")(RT.countChip)
		assert.is_true(A.NotCounted(A:Store()["R:1"]))
		assert.truthy(RT.RecordingText(nil, W.now, A:Store()["R:1"]):find("doesn't count", 1, true))
		RT.countChip:GetScript("OnClick")(RT.countChip)
		assert.is_false(A.NotCounted(A:Store()["R:1"]))
		assert.equal(0, #SK.errors)
	end)

	it("says why someone has no credit", function()
		local rows = A.Rows(A:Store()["R:1"])
		assert.equal("Attendance credit: yes", A.CreditText(rowOf(rows, CAT)))
		assert.equal("Attendance credit: no (tentative and not in the raid group)", A.CreditText(rowOf(rows, DAN)))
		assert.equal("Attendance credit: no (wasn't online)", A.CreditText(rowOf(rows, EVE)))
	end)

	it("columns fill the page exactly", function()
		local w = 0
		for _, c in ipairs(RT.PLAYER_COLUMNS) do w = w + c.width end
		assert.equal(SK.Theme.SIZES.contentW - SK.Theme.SPACE.m, w)
	end)
end)
