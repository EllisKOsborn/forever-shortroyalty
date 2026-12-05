-- v0.18.1 (officers, 5 Dec): see which Raider / Trial Raider ranks haven't
-- answered a raid, and remind those players in their own game until they
-- answer any raid in the next 10 days.
local H = require("tests.helpers.load")

local BOB, CAT, DAN, EVE, FAY = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E", "Player-1-F"
local DAY = 86400

local function setup(myRank)
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 5, hour = 15 })
	W.member("Pip", W.player.guid, myRank or { rank = "Trial Raider", rankIndex = 5 })
	W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
	W.member("Cat", CAT, { rank = "Raider", rankIndex = 4 })
	W.member("Dan", DAN, { rank = "Trial Raider", rankIndex = 5 })
	W.member("Eve", EVE, { rank = "Member", rankIndex = 6 })
	W.member("Fay", FAY, { rank = "Raider", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function raid(SK, c, at, key)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. c, by = BOB, c = c, raid = key or "ony", at = at, u = c }
	board.events[e.id] = e
	return e
end

describe("v0.18.1 raider ranks and who hasn't answered", function()
	it("knows raider ranks (not officers, not members)", function()
		local SK = setup()
		local B = SK.RaidBoard
		assert.is_true(B.IsRaiderRank({ rank = "Raider", rankIndex = 4 }))
		assert.is_true(B.IsRaiderRank({ rank = "Trial Raider", rankIndex = 5 }))
		assert.is_true(B.IsRaiderRank({ rank = "Core Raiders", rankIndex = 3 }))
		assert.is_false(B.IsRaiderRank({ rank = "Raid Leader", rankIndex = 2 }))
		assert.is_false(B.IsRaiderRank({ rank = "Member", rankIndex = 6 }))
		assert.is_false(B.IsRaiderRank({ rank = "Raider", rankIndex = 4, leftAt = 5 }))
	end)

	it("lists raider ranks without an answer, trials first, not away, not for dungeon groups", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = raid(SK, 1, W.now + 3 * DAY)
		B:Get().signups[e.id] = { [CAT] = { s = "t", u = 1 } }
		SK.Absences.Of = function(_, guid) return guid == FAY and { d = { date("%Y-%m-%d", e.at) } } or nil end
		local ctx = B.Ctx()
		local rows = B.LineUp(B:Get(), e, ctx)
		local away = B.AwayRows(B:Get(), e, ctx, rows)
		local none = B.NoAnswerRows(B:Get(), e, ctx, rows, away)
		local names = {}
		for _, r in ipairs(none) do names[#names + 1] = r.name end
		assert.same({ "Dan", "Pip" }, names) -- Cat answered, Fay is away, Bob/Eve aren't raider ranks
		assert.same({ "No answer", "Trial Raider", true }, { none[1].statusName, none[1].rank, none[1].noAnswer })
		assert.same({}, B.NoAnswerRows(B:Get(), raid(SK, 2, W.now + DAY, "ubrs"), ctx, {}))
	end)

	it("shows them to officers at the end of a raid's list", function()
		local SK, W = setup({ rank = "Officer", rankIndex = 1 })
		H.loadUI(SK)
		SK.DB.officer[W.player.guid] = true
		local e = raid(SK, 1, W.now + 3 * DAY)
		SK.RaidBoard:Get().signups[e.id] = { [CAT] = { s = "y", u = 1, r = "DPS" } }
		local RT = SK.RaidsTab
		RT:ShowRaid(e.id)
		RT:Refresh()
		local last = RT.lineup.items[#RT.lineup.items]
		assert.is_true(last.noAnswer)
		assert.truthy(RT.ready:GetText():find("2 raiders not answered", 1, true))
		-- Members don't see the list.
		SK.DB.officer[W.player.guid] = nil
		RT:Refresh()
		for _, r in ipairs(RT.lineup.items) do assert.is_nil(r.noAnswer) end
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.1 sign-up reminder", function()
	it("picks the first unanswered raid within 10 days, raids only, raiders only", function()
		local SK, W = setup()
		H.loadUI(SK)
		local SR, now = SK.SignupReminder, W.now
		local soon = { id = "a", raid = "ony", at = now + 2 * DAY }
		local later = { id = "b", raid = "hyjal", at = now + 9 * DAY }
		local far = { id = "c", raid = "ony", at = now + 12 * DAY }
		local ubrs = { id = "d", raid = "ubrs", at = now + DAY }
		local raids = { { ev = ubrs }, { ev = soon }, { ev = later }, { ev = far } }
		local say = SR.Pick(raids, now, true)
		assert.equal("a", say.ev.id)
		assert.equal(2, say.count)
		assert.truthy(say.title:find("Sign up: Onyxia", 1, true))
		assert.truthy(say.text:find("2 raids to answer", 1, true))
		assert.truthy(say.text:find("Tentative", 1, true))
		raids[2].answered = true
		assert.equal("b", SR.Pick(raids, now, true).ev.id)
		assert.is_nil(SR.Pick(raids, now, false))          -- not a raider rank
		assert.is_nil(SR.Pick(raids, now, true, true))     -- in combat
		assert.is_nil(SR.Pick(raids, now, true, false, true)) -- in an instance
		raids[3].answered = true
		assert.is_nil(SR.Pick(raids, now, true))           -- only the far one and a dungeon group left
	end)

	it("shows the box after login, answers with one press, then the next raid, then hides", function()
		local SK, W = setup()
		H.loadUI(SK)
		local SR, B = SK.SignupReminder, SK.RaidBoard
		local a = raid(SK, 1, W.now + 2 * DAY)
		local b = raid(SK, 2, W.now + 5 * DAY, "hyjal")
		SR:Check("login") -- before the login delay: nothing
		assert.is_nil(SR.box)
		SR.ready = true
		SR:Check("login")
		assert.is_true(SR.box:IsShown())
		assert.equal(a.id, SR.raidID)
		local tentative
		for _, btn in ipairs(SR.box.buttons) do if btn.status == "t" then tentative = btn end end
		tentative:GetScript("OnClick")(tentative)
		assert.equal("t", B.SignupOf(B:Get(), a.id, W.player.guid).s)
		assert.equal(b.id, SR.raidID)
		SR:Answer("y")
		assert.equal("y", B.SignupOf(B:Get(), b.id, W.player.guid).s)
		assert.is_nil(SR.Now()) -- nothing left to answer: the box goes
		assert.equal(0, #SK.errors)
	end)

	it("counts an answer on another of my characters, and shows once per login only", function()
		local SK, W = setup()
		H.loadUI(SK)
		local SR, B = SK.SignupReminder, SK.RaidBoard
		local a = raid(SK, 1, W.now + 2 * DAY)
		SK.DB.account[DAN] = true -- Dan is my alt and answered already
		B:Get().signups[a.id] = { [DAN] = { s = "n", u = 1 } }
		SR.ready = true
		SR:Check("login")
		assert.is_nil(SR.box)
		B:Get().signups[a.id] = nil
		SR:Check("login")
		assert.is_true(SR.box:IsShown())
		SR:HideBox()
		SR.box:Hide()
		SR:Check("tick")
		assert.is_false(SR.box:IsShown()) -- once per login (owner)
		W.now = W.now + 3600
		SR:Check("tick")
		assert.is_false(SR.box:IsShown())
		-- In combat at login: it waits, then shows once out of combat.
		SR.shown = false
		_G.InCombatLockdown = function() return true end
		SR:Check("login")
		assert.is_false(SR.box:IsShown())
		_G.InCombatLockdown = function() return false end
		SR:Check("tick")
		assert.is_true(SR.box:IsShown())
	end)
end)
