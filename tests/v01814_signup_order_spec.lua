-- v0.18.14: when each player signed up, and the guild's roster rule
-- (owner's screenshot of the guild's rules, 8 Dec: "1. Raid composition and
-- performance ... 2. Guild rank: Raiders will have priority over Trial
-- Raiders, and Trial Raiders will have priority over Members ... 3. Sign-up
-- date: ... we will always pick the one who signed up first").
local H = require("tests.helpers.load")

local RAIDER, TRIAL, MEMBER, RAIDER2, ALT = "Player-1-R", "Player-1-T", "Player-1-M", "Player-1-R2", "Player-1-A"

local function setup()
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1, class = "WARRIOR" })
	W.member("Rae Der", RAIDER, { rank = "Raider", rankIndex = 2, class = "MAGE" })
	W.member("Tri Al", TRIAL, { rank = "Trial Raider", rankIndex = 3, class = "ROGUE" })
	W.member("Mem Ber", MEMBER, { rank = "Member", rankIndex = 4, class = "HUNTER" })
	W.member("Rob Raid", RAIDER2, { rank = "Raider", rankIndex = 2, class = "WARLOCK" })
	W.member("Alt Ber", ALT, { rank = "Alt", rankIndex = 5, class = "PRIEST" })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[W.player.guid] = true
	return SK, W
end

local function deliver(SK, t, fields, sender, guid)
	SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, guid), "GUILD", sender)
end

describe("v0.18.14 sign-up time", function()
	it("keeps the first Signed up / Tentative time; Can't come starts again", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", W.now + 86400)
		local mine = function() return B:Get().signups[e.id][W.player.guid] end
		local t0 = W.now
		assert.is_true(B:SignUp(e.id, "y", "TANK"))
		assert.equal(t0, mine().f)
		W.advance(600)
		assert.is_true(B:SignUp(e.id, "t", "TANK")) -- tentative keeps the place in the queue
		assert.equal(t0, mine().f)
		W.advance(600)
		assert.is_true(B:SignUp(e.id, "y", "DPS")) -- a role change too
		assert.equal(t0, mine().f)
		W.advance(600)
		assert.is_true(B:SignUp(e.id, "n", "DPS"))
		assert.is_nil(mine().f)
		W.advance(600)
		assert.is_true(B:SignUp(e.id, "y", "DPS"))
		assert.equal(W.now, mine().f)
		assert.same({ W.now, true }, { B.SignedAt(mine()) })
		assert.equal(0, #SK.errors)
	end)

	it("a sign-up from before v0.18.14 uses its last change, and keeps it from then on", function()
		local SK = setup()
		local B = SK.RaidBoard
		assert.equal(500, B.FirstAt({ s = "y", u = 500 }, "y", 900))
		assert.equal(400, B.FirstAt({ s = "t", u = 500, f = 400 }, "y", 900))
		assert.equal(900, B.FirstAt({ s = "n", u = 500 }, "t", 900))
		assert.equal(900, B.FirstAt(nil, "y", 900))
		assert.is_nil(B.FirstAt({ s = "y", u = 500, f = 400 }, "n", 900))
		assert.same({ 500, false }, { B.SignedAt({ s = "y", u = 500 }) })
		assert.same({ nil, false }, { B.SignedAt({ s = "n", u = 500 }) })
	end)

	it("checks the time it receives and passes it on", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local e = B:Create("ony", W.now + 86400)
		local now = W.now
		local function su(t) t.e, t.g = e.id, t.g or RAIDER return t end
		assert.is_true(B.ValidSignup(su({ s = "y", u = now, f = now - 60 }), now))
		assert.is_false(B.ValidSignup(su({ s = "y", u = now, f = now + 60 }), now)) -- after the last change
		assert.is_false(B.ValidSignup(su({ s = "n", u = now, f = now - 60 }), now)) -- not with Can't come
		assert.is_false(B.ValidSignup(su({ s = "t", u = now, f = "soon" }), now))
		-- from the player who signed up
		deliver(SK, "RB", { su = { su({ s = "t", r = "DPS", u = now, f = now - 300 }) } }, "Rae Der", RAIDER)
		local got = B:Get().signups[e.id][RAIDER]
		assert.truthy(got, tostring(SK.errors[1]))
		assert.equal(now - 300, got.f)
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.14 the guild's picking order", function()
	local SK, W, B, e
	before_each(function()
		SK, W = setup()
		B = SK.RaidBoard
		e = B:Create("barrow", W.now + 5 * 86400) -- v0.19.0: rank counts for sign-ups 72 hours ahead
		e.ru = nil -- one group (v0.19.0 starts Barrow Deeps with two)
		local now = W.now
		-- The Member signed up first, the Raiders last.
		B:Get().signups[e.id] = {
			[MEMBER] = { s = "y", r = "DPS", u = now - 400, f = now - 500 },
			[TRIAL] = { s = "y", r = "DPS", u = now - 300, f = now - 400 },
			[RAIDER2] = { s = "y", r = "DPS", u = now - 100, f = now - 100 },
			[RAIDER] = { s = "y", r = "DPS", u = now - 200, f = now - 200 },
		}
	end)

	it("ranks Raider, Trial Raider, Member, and officers with the Raiders", function()
		assert.equal(1, B.RankTier({ rank = "Raider" }))
		assert.equal(1, B.RankTier({ rank = "Core Raiders" }))
		assert.equal(2, B.RankTier({ rank = "Trial Raider" }))
		assert.equal(3, B.RankTier({ rank = "Member" }))
		assert.equal(3, B.RankTier({ rank = "Alt" }))
		assert.equal(1, B.RankTier({ rank = "Officer" }))
		assert.equal(1, B.RankTier({ rank = "Whatever", rankIndex = 0 })) -- the Guild Master
		assert.equal(3, B.RankTier({ rank = "Raider", leftAt = 1 }))
		assert.equal(3, B.RankTier(nil))
		-- a Raider signed up on a character in the Alt rank still counts as a Raider
		local guild = SK.DBM:Guild()
		assert.equal(3, B.PlayerRankTier(guild, ALT))
		assert.equal(1, B.PlayerRankTier(guild, ALT, { [ALT] = { main = RAIDER, members = { RAIDER, ALT } } }))
	end)

	it("lists each role by rank, then who signed up first", function()
		local rows = B.LineUp(B:Get(), e, B.Ctx())
		local names = {}
		for _, r in ipairs(rows) do names[#names + 1] = r.name end
		assert.same({ "Rae Der", "Rob Raid", "Tri Al", "Mem Ber" }, names)
		assert.equal(W.now - 200, rows[1].signedAt)
		assert.is_true(rows[1].signedExact)
		assert.equal("Raider", rows[1].rank)
		assert.equal(2, rows[3].rankTier)
	end)

	it("Auto-fill takes Raiders first, then the earliest sign-up", function()
		local RG = SK.RaidGroups
		local rows = B.LineUp(B:Get(), e, B.Ctx())
		local L = { count = 2, groups = { {}, {} }, unplaced = {}, bench = {}, available = rows }
		-- The officer took 8 of the 10 spots already: room for two DPS.
		local roles = { "TANK", "TANK", "HEALER", "HEALER", "DPS", "DPS", "DPS", "DPS" }
		for i, role in ipairs(roles) do table.insert(L.groups[i > 4 and 2 or 1], { guid = "s" .. i, role = role }) end
		local moves = RG.AutoFill(L, "barrow", e.at, {})
		local benched, placed = {}, {}
		for _, m in ipairs(moves) do
			if m.kind == "bench" then benched[m.guid] = true else placed[m.guid] = true end
		end
		assert.is_true(placed[RAIDER] and placed[RAIDER2])
		assert.is_true(benched[TRIAL] and benched[MEMBER])
		-- room for three: the Trial Raider beats the Member who signed up first
		table.remove(L.groups[2])
		local rows2 = B.LineUp(B:Get(), e, B.Ctx())
		L.available = rows2
		benched = {}
		for _, m in ipairs(RG.AutoFill(L, "barrow", e.at, {})) do if m.kind == "bench" then benched[m.guid] = true end end
		assert.is_nil(benched[TRIAL])
		assert.is_true(benched[MEMBER])
	end)

	it("shows the day in the line-up and the time and rank on hover", function()
		H.loadUI(SK)
		local RT = SK.RaidsTab
		SK.DB.settings.raidsView = "upcoming"
		SK.MainFrame:Open("raids")
		RT:Refresh()
		assert.equal(0, #SK.errors, tostring(SK.errors[1] and SK.errors[1].msg))
		local rows = B.LineUp(B:Get(), e, B.Ctx())
		local tip = RT.RowTipLines(rows[3])
		assert.same({ "Signed up " .. B.When(W.now - 400) }, tip) -- the rank is in the list now
		-- v0.19.5: the day in the list, with the time in a wider window
		assert.equal(tonumber(date("%d", W.now - 400)) .. date(" %b", W.now - 400), RT.SignedDay(W.now - 400))
		assert.equal(tonumber(date("%d", W.now - 400)) .. date(" %b, %H:%M", W.now - 400), RT.SignedDay(W.now - 400, true))
		-- the number, then Name, Status, Raid, Role, Rank, Signed (no item level, attunement or spec)
		local keys = {}
		for _, c in ipairs(RT.INVITE_COLUMNS) do keys[#keys + 1] = c.key end
		assert.same({ "n", "name", "status", "place", "role", "rank", "signed" }, keys)
		assert.same({ "Raider", "Trial", "Member" }, RT.TIER_SHORT)
		-- an Alt-rank character counted as a Raider says so; an old sign-up says it's the last answer
		local alt = { rank = "Alt", rankTier = 1, signedAt = W.now, signedExact = false }
		local lines = RT.RowTipLines(alt)
		assert.equal("Guild rank: Alt, counts as Raider", lines[1])
		assert.truthy(lines[2]:find("^Last answered "))
		assert.same({}, RT.RowTipLines({ noAnswer = true }))
	end)
end)
