-- v0.19.7 (owner, 28 Dec: "Plopparn isn't actually a tank, I don't know why
-- he's showing as tank. He's feral - DPS."). The addon guessed Tank for
-- every Feral druid, saved the guess as if they'd picked it, and an
-- officer's "DPS: Main" didn't stop it from counting as an off-tank.
local H = require("tests.helpers.load")

local FERAL = { trees = { { n = "Balance", p = 5 }, { n = "Feral", p = 40 }, { n = "Restoration", p = 6 } } }
local RESTO = { trees = { { n = "Balance", p = 5 }, { n = "Feral", p = 6 }, { n = "Restoration", p = 40 } } }
local AT = 2e7

local function world(talents)
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1, class = "DRUID" })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	local function wear(t)
		local own = SK.Profile:Own()
		own.class, own.talents = "DRUID", t
		SK.DBM:Guild().profiles[W.player.guid] = SK.Profile.Public(own, SK.DB.settings.share)
	end
	wear(talents)
	local B = SK.RaidBoard
	local e = B:Create("barrow", W.now + 5 * 86400)
	local function mine()
		for _, r in ipairs((B.LineUp(B:Get(), e, B.Ctx()))) do if r.guid == W.player.guid then return r end end
	end
	return SK, W, B, e, mine, wear
end

describe("v0.19.7 a Feral druid isn't taken for a tank", function()
	it("the guess is DPS; Restoration is still a healer", function()
		local SK = H.load()
		assert.equal("DPS", (SK.Data.GuessRole("DRUID", FERAL)))
		assert.equal("HEALER", (SK.Data.GuessRole("DRUID", RESTO)))
		assert.equal("TANK", (SK.Data.GuessRole("WARRIOR", { trees = { { p = 1 }, { p = 2 }, { p = 30 } } })))
	end)

	it("signing up without picking a role stays a guess, and follows a respec", function()
		local SK, W, B, e, mine, wear = world(FERAL)
		assert.is_true(B:SignUp(e.id, "y", B.MyRole()))
		assert.is_nil(B:Get().signups[e.id][W.player.guid].r)
		assert.is_nil(SK.DB.raidRole[W.player.guid])
		assert.equal("DPS", mine().role)
		assert.is_true(mine().roleGuess)
		wear(RESTO)
		assert.equal("HEALER", mine().role)
	end)

	it("a role someone picks is kept and shared as before", function()
		local SK, W, B, e, mine = world(FERAL)
		assert.is_true(B:SignUp(e.id, "y", "TANK")) -- a bear
		assert.equal("TANK", mine().role)
		assert.is_false(mine().roleGuess)
		assert.equal("TANK", SK.DB.raidRole[W.player.guid])
		assert.is_true(B:SignUp(e.id, "t", B.MyRole()))
		assert.equal("TANK", B:Get().signups[e.id][W.player.guid].r)
	end)

	it("the page's Sign up button sends a guess as a guess", function()
		local SK, W, B, e, mine = world(FERAL)
		H.loadUI(SK)
		SK.MainFrame:Open("raids")
		SK.RaidsTab.selected = e.id
		SK.RaidsTab:SignUp("y")
		assert.is_nil(B:Get().signups[e.id][W.player.guid].r)
		assert.is_true(mine().roleGuess)
		assert.equal(0, #SK.errors)
	end)

	it("someone who hides their talents still sends the guess: nobody else could make it", function()
		local SK, W, B, e = world(RESTO)
		SK.DB.settings.share.gear = false
		assert.is_true(B:SignUp(e.id, "y", B.MyRole()))
		assert.equal("HEALER", B:Get().signups[e.id][W.player.guid].r)
		assert.is_nil(SK.DB.raidRole[W.player.guid])
	end)
end)

describe("v0.19.7 officers decide who can tank", function()
	local SK, IO
	before_each(function() SK = H.load(); IO = SK.InviteOrder end)
	local function row(name, class, role, h)
		return { guid = "g-" .. name, player = "g-" .. name, name = name, class = class, role = role, status = "y", rankTier = 2,
			signedAt = AT - h * 3600 }
	end
	local function spot(plan, extra)
		local rows = { row("Cat", "DRUID", "TANK", 500), row("Bear", "WARRIOR", "TANK", 400) }
		for _, r in ipairs(extra or {}) do rows[#rows + 1] = r end
		IO.Build(rows, IO.Needs("barrow", 1), AT, plan)
		return rows[1].invite.spot, rows[1]
	end

	it("DPS: Main and Tank: No is DPS, also when they signed up as Tank", function()
		local s, r = spot({ ["g-Cat"] = { tiers = { DPS = "m" } } })
		assert.equal("DPS", s)
		assert.truthy(table.concat(IO.Why(r), "\n"):find("signed up as Tank", 1, true))
	end)

	it("Tank: Off still makes them the second tank; no marks = what they signed up as", function()
		assert.equal("OFFTANK", (spot({ ["g-Cat"] = { tiers = { DPS = "m", TANK = "b" } } })))
		assert.equal("TANK", (spot({})))
	end)

	it("a DPS main who signs up as Healer still counts as a backup healer", function()
		local rows = { row("Shadow", "PRIEST", "HEALER", 300) }
		IO.Build(rows, IO.Needs("barrow", 1), AT, { ["g-Shadow"] = { tiers = { DPS = "m" } } })
		assert.equal("HEALER", rows[1].invite.spot)
	end)
end)
