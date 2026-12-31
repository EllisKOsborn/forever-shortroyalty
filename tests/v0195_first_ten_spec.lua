-- v0.19.5 (an officer, 28 Dec, tomorrow's Barrow Deeps: "both Dawn and
-- Mazhoka should be higher in the list than Etay"; the document now says:
-- one of each class in the first 10, two of each among the first 20).
local H = require("tests.helpers.load")

local AT, HOUR = 20000000, 3600
local function row(name, class, role, h, tier, extra)
	local r = { guid = "g-" .. name, player = "g-" .. name, name = name, class = class, role = role, status = "y",
		rankTier = tier or 2, signedAt = AT - h * HOUR }
	for k, v in pairs(extra or {}) do r[k] = v end
	return r
end
local function byName(list) local out = {} for _, r in ipairs(list) do out[r.name] = r end return out end
-- The screenshot: 13 signed up, two tanks, three healers.
local function night()
	return {
		row("Maintank", "WARRIOR", "TANK", 700, 1), row("Mainheal", "PRIEST", "HEALER", 690, 1), row("Rogue", "ROGUE", "DPS", 680, 1),
		row("Mage", "MAGE", "DPS", 670, 1), row("Ret", "PALADIN", "DPS", 660, 1), row("Minter", "HUNTER", "DPS", 860),
		row("Etay", "PRIEST", "HEALER", 540), row("Alana", "HUNTER", "DPS", 340), row("Joe", "WARRIOR", "DPS", 330),
		row("Durth", "WARLOCK", "DPS", 300), row("Dawn", "DRUID", "HEALER", 240), row("Mazhoka", "WARRIOR", "TANK", 56, 1),
		row("Mase", "PRIEST", "DPS", 870),
	}
end

describe("v0.19.5 the first 10 make a whole group", function()
	local SK, IO
	before_each(function() SK = H.load(); IO = SK.InviteOrder end)
	local function build(rows, plan, runs, seeds) return IO.Build(rows, IO.Needs("barrow", runs or 2), AT, plan, seeds) end

	it("the only Druid and the second tank come before a spare healer", function()
		local out = build(night())
		local r = byName(out.list)
		assert.is_true(r.Dawn.invite.n <= 10, "Dawn " .. r.Dawn.invite.n)
		assert.is_true(r.Mazhoka.invite.n <= 10, "Mazhoka " .. r.Mazhoka.invite.n)
		assert.is_true(r.Etay.invite.n > 10, "Etay " .. r.Etay.invite.n)
		assert.is_true(r.Etay.invite.picked) -- still has a spot in the 20
		assert.equal("OFFTANK", r.Mazhoka.invite.spot)
	end)

	it("one of each class in the first 10, two of each in the first 20", function()
		local rows = {}
		for i, c in ipairs(IO.CLASSES) do
			-- Rogues signed up first and rank highest; Druids last.
			for k = 1, 4 do rows[#rows + 1] = row(c .. k, c, "DPS", 1000 - i * 10 - k, c == "ROGUE" and 1 or 2) end
		end
		for k = 1, 5 do rows[#rows + 1] = row("Tank" .. k, "WARRIOR", "TANK", 200 - k) end
		for k = 1, 5 do rows[#rows + 1] = row("Heal" .. k, k % 2 == 1 and "PRIEST" or "SHAMAN", "HEALER", 200 - k) end
		local out = build(rows)
		local seen, spots = {}, {}
		for i = 1, 20 do
			local r = out.list[i]
			assert.is_true(r.invite.picked)
			seen[r.class] = (seen[r.class] or 0) + 1
			spots[r.invite.spot] = (spots[r.invite.spot] or 0) + 1
			if i == 10 then
				assert.equal(9, SK.Count(seen))
				assert.same({ TANK = 1, OFFTANK = 1, HEALER = 2, DPS = 6 }, spots)
			end
		end
		for _, c in ipairs(IO.CLASSES) do assert.is_true(seen[c] >= 2, c) end
		assert.same({ TANK = 2, OFFTANK = 2, HEALER = 4, DPS = 12 }, spots)
		assert.is_true(out.full)
		-- Only Priests and Shamans heal here: a DPS Priest would cost another class (v0.19.8).
		assert.same({ "no DPS Priest" }, out.missing)
	end)

	it("a DPS main marked Tank: Off takes the first group's second tank spot, and the hover says so", function()
		local r = byName(build(night(), { ["g-Joe"] = { tiers = { DPS = "m", TANK = "b" } } }).list)
		assert.equal("OFFTANK", r.Joe.invite.spot)
		assert.is_true(r.Joe.invite.n <= 10)
		assert.is_true(r.Mazhoka.invite.n > 10)
		local why = table.concat(IO.Why(r.Joe), "\n")
		assert.truthy(why:find("Tank is Off in the roster planner", 1, true), why)
		-- Mazhoka tanks without that mark, and Joe is plain DPS without it.
		r = byName(build(night()).list)
		assert.is_nil(table.concat(IO.Why(r.Mazhoka), "\n"):find("planner", 1, true))
		assert.is_nil(table.concat(IO.Why(r.Joe), "\n"):find("planner", 1, true))
	end)

	it("the hover says which part of the list someone is needed for", function()
		local r = byName(build(night()).list)
		assert.equal("The only Druid signed up", IO.Why(r.Dawn)[1])
		assert.equal("The first 10 need: DPS who can tank", IO.Why(r.Mazhoka)[1])
		assert.equal("The first 20 need: healer", IO.Why(r.Etay)[1])
		-- One group: as before.
		r = byName(build(night(), nil, 1).list)
		assert.equal("The raid needs: DPS who can tank", IO.Why(r.Mazhoka)[1])
	end)

	it("players already In count towards the first 10", function()
		local rows, seeds = night(), {}
		local open = { Etay = true, Dawn = true, Alana = true, Joe = true, Mase = true } -- 8 are In: 2 spots left in the first 10
		for i = #rows, 1, -1 do
			if not open[rows[i].name] then table.insert(seeds, 1, table.remove(rows, i)) end
		end
		local r = byName(build(rows, nil, 2, seeds).list)
		assert.is_true(r.Dawn.invite.n < r.Etay.invite.n)
		assert.is_true(r.Dawn.invite.picked and r.Etay.invite.picked)
	end)

	it("Tentative fills what's left, after everyone signed up", function()
		local rows = night()
		rows[#rows + 1] = row("Maybe", "DRUID", "DPS", 900, 0, { status = "t" })
		local out = build(rows)
		assert.equal("Maybe", out.list[14].name)
		assert.is_true(out.list[14].invite.picked)
	end)

	it("the page's hover explains it", function()
		assert.truthy(IO.NeedsText("barrow", 2):find("The first 10 in the list make a whole group.", 1, true))
		assert.is_nil(IO.NeedsText("barrow", 1):find("first 10", 1, true))
		assert.is_nil(IO.NeedsText("hyjal", 1):find("first", 1, true))
	end)
end)

describe("v0.19.5 roster planner marks reach every officer", function()
	local BOB = "Player-1-BOB"
	local CAT = "Player-1-CAT"
	local SK, W, sent
	local function deliver(t, body)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, body, BOB), "WHISPER", "Bob Stone")
	end
	local function asked()
		SK.Sync:Flush()
		local n = 0
		for _, m in ipairs(sent) do if m.msg.t == "OQ" then n = n + 1; assert.equal("Bob Stone", m.target) end end
		return n
	end
	before_each(function()
		SK, W = H.load()
		W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
		W.member("Bob Stone", BOB, { rank = "Officer", rankIndex = 1 })
		W.member("Cat Fern", CAT, { rank = "Member", rankIndex = 5 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		sent = H.captureSends(SK)
	end)

	it("an officer who logs in later with newer marks is asked for them", function()
		SK.OfficerDir:SetTier(CAT, "TANK", "b")
		local u = SK.OfficerDir:Get()["t:" .. CAT].u
		deliver("OQ", { k = { ["t:" .. CAT] = u + 60 } })
		assert.equal(1, asked())
		-- Bob answers: Tank is off again.
		W.advance(120)
		deliver("OR", { d = { ["t:" .. CAT] = { v = "---", u = u + 60, by = BOB } } })
		assert.same({}, SK.OfficerDir.TiersOf(SK.OfficerDir:Get(), CAT))
	end)

	it("asks for marks we don't have at all", function()
		deliver("OQ", { k = { ["t:" .. CAT] = W.now - 5 } })
		assert.equal(1, asked())
	end)

	it("doesn't ask when we hold everything, or again and again", function()
		SK.OfficerDir:SetTier(CAT, "TANK", "b")
		deliver("OQ", { k = { ["t:" .. CAT] = SK.OfficerDir:Get()["t:" .. CAT].u } })
		assert.equal(0, asked())
		for _ = 1, 3 do deliver("OQ", { k = { ["t:" .. CAT] = W.now + 60 } }) end
		assert.equal(1, asked())
	end)

	it("ignores marks it would refuse anyway", function()
		deliver("OQ", { k = { ["t:Player-1-GONE"] = W.now, junk = W.now, ["t:" .. CAT] = W.now + 1e6 } })
		assert.equal(0, asked())
	end)
end)
