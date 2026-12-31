-- v0.19.8 (owner, 28 Dec: "Add DPS Priest spot to it all"): every raid keeps
-- a DPS spot for a Shadow Priest, as Hyjal did. Healer Priests can't use it up.
local H = require("tests.helpers.load")

local AT, HOUR = 20000000, 3600
local function row(name, class, role, h, tier)
	return { guid = "g-" .. name, player = "g-" .. name, name = name, class = class, role = role, status = "y",
		rankTier = tier or 2, signedAt = AT - h * HOUR }
end
local function byName(list) local out = {} for _, r in ipairs(list) do out[r.name] = r end return out end
-- Everyone but the Shadow Priests signed up earlier and ranks higher.
local function night(extraDps)
	local rows = {
		row("War", "WARRIOR", "TANK", 900, 1), row("Pal", "PALADIN", "TANK", 890, 1), row("Holy1", "PRIEST", "HEALER", 880, 1),
		row("Holy2", "PRIEST", "HEALER", 870, 1), row("Tree", "DRUID", "HEALER", 860, 1), row("Light", "PALADIN", "HEALER", 850, 1),
	}
	for k = 1, extraDps or 5 do
		for i, c in ipairs({ "MAGE", "WARLOCK", "ROGUE", "HUNTER", "WARRIOR" }) do
			rows[#rows + 1] = row(c .. k, c, "DPS", 800 - k * 10 - i, 1)
		end
	end
	rows[#rows + 1] = row("Shadow1", "PRIEST", "DPS", 100, 3)
	rows[#rows + 1] = row("Shadow2", "PRIEST", "DPS", 90, 3)
	return rows
end

describe("v0.19.8 a DPS Priest spot in every raid", function()
	local SK, IO
	before_each(function() SK = H.load(); IO = SK.InviteOrder end)
	local function build(rows, key, runs, plan) return IO.Build(rows, IO.Needs(key, runs or 1), AT, plan) end

	it("one per group, whatever the raid size", function()
		assert.equal(1, IO.Needs("barrow", 1).dps.PRIEST)
		assert.equal(2, IO.Needs("barrow", 2).dps.PRIEST)
		assert.equal(1, IO.Needs("barrow", 2).stages[1].dps.PRIEST)
		assert.equal(1, IO.Needs("ubrs", 1).dps.PRIEST)
		assert.equal(1, IO.Needs("hyjal", 1).dps.PRIEST)
		assert.equal(1, IO.Needs("ony", 1).dps.PRIEST)
	end)

	it("one group of 10: the Shadow Priest is in, with every class still there", function()
		local out = build(night(), "barrow")
		local r, seen = byName(out.list), {}
		assert.is_true(r.Shadow1.invite.picked)
		assert.equal("DPS", r.Shadow1.invite.spot)
		assert.equal("The raid needs: DPS Priest", IO.Why(r.Shadow1)[1])
		assert.is_false(r.Shadow2.invite.picked)
		for i = 1, 10 do seen[out.list[i].class] = true end
		assert.equal(8, SK.Count(seen))
	end)

	it("two groups of 10: one in the first 10, the second in the first 20", function()
		local r = byName(build(night(), "barrow", 2).list)
		assert.is_true(r.Shadow1.invite.n <= 10, "Shadow1 " .. r.Shadow1.invite.n)
		assert.is_true(r.Shadow2.invite.n > 10 and r.Shadow2.invite.n <= 20, "Shadow2 " .. r.Shadow2.invite.n)
		assert.equal("The first 20 need: DPS Priest", IO.Why(r.Shadow2)[1])
	end)

	it("Onyxia (40) keeps one too", function()
		local r = byName(build(night(9), "ony").list)
		assert.is_true(r.Shadow1.invite.picked)
		assert.is_false(r.Shadow2.invite.picked)
	end)

	it("a healer Priest doesn't count as one, and the page says it's missing", function()
		local rows = {}
		for _, r in ipairs(night(1)) do if not r.name:find("Shadow") then rows[#rows + 1] = r end end
		local out = build(rows, "barrow", 2)
		assert.truthy(table.concat(out.missing, ", "):find("no DPS Priest", 1, true), table.concat(out.missing, ", "))
	end)

	it("a main healer the officers marked DPS: Off isn't pulled off healing while a healer is needed", function()
		local rows = {}
		for _, r in ipairs(night()) do if not (r.name:find("Shadow") or r.name == "Holy2") then rows[#rows + 1] = r end end
		local r = byName(build(rows, "barrow", 1, { ["g-Holy1"] = { tiers = { HEALER = "m", DPS = "b" } } }).list)
		assert.is_true(r.Holy1.invite.picked)
		assert.equal("HEALER", r.Holy1.invite.spot)
	end)

	it("the rules in words name it", function()
		assert.truthy(IO.NeedsText("barrow", 1):find("with one of every class and a DPS Priest.", 1, true), IO.NeedsText("barrow", 1))
		assert.equal("Onyxia's Lair, 40 players: 4 tanks, 10 healers and 26 DPS, with a DPS Priest.", IO.NeedsText("ony", 1))
	end)

	it("Auto-fill puts one Shadow Priest in each group of 10, whoever heals", function()
		local heals = { { "PRIEST", "DRUID", "PALADIN", "DRUID" }, { "PRIEST", "PRIEST", "DRUID", "PALADIN" },
			{ "PALADIN", "DRUID", "PRIEST", "DRUID" }, { "DRUID", "PALADIN", "DRUID", "PALADIN" } }
		for v, cls in ipairs(heals) do
			for _, melee in ipairs({ "ROGUE", "WARRIOR", "HUNTER", "MAGE" }) do
				local rows = { row("Shadow1", "PRIEST", "DPS", 100, 3), row("Shadow2", "PRIEST", "DPS", 90, 3) }
				for i = 1, 4 do rows[#rows + 1] = row("Tank" .. i, "WARRIOR", "TANK", 500 - i) end
				for i, c in ipairs(cls) do rows[#rows + 1] = row("Heal" .. i, c, "HEALER", 400 - i) end
				for i, c in ipairs({ "MAGE", "WARLOCK", "ROGUE", "HUNTER", melee, melee, melee }) do
					rows[#rows + 1] = row("D" .. i, c, "DPS", 300 - i)
				end
				local L = { runs = 2, per = 2, count = 4, groups = { {}, {}, {}, {} }, unplaced = {}, available = rows, bench = {} }
				local run = {}
				for _, m in ipairs((SK.RaidGroups.AutoFill(L, "barrow", AT, {}))) do
					if m.kind == "group" then run[m.guid] = SK.RaidGroups.RunOf(m.n, 2) end
				end
				assert.truthy(run["g-Shadow1"])
				assert.truthy(run["g-Shadow2"])
				assert.not_equal(run["g-Shadow1"], run["g-Shadow2"], v .. " " .. melee)
			end
		end
	end)

	it("Auto-fill never puts both in one group, over many sign-up lists", function()
		math.randomseed(3)
		local roles = { WARRIOR = { "TANK", "TANK", "DPS" }, PALADIN = { "HEALER", "DPS", "TANK" }, PRIEST = { "HEALER", "DPS", "DPS" },
			DRUID = { "HEALER", "TANK", "DPS" } }
		for t = 1, 300 do
			local rows, by = {}, {}
			for i = 1, math.random(14, 30) do
				local c = IO.CLASSES[math.random(#IO.CLASSES)]
				local rs = roles[c] or { "DPS" }
				rows[i] = row("P" .. i, c, rs[math.random(#rs)], math.random(1, 600), math.random(3))
				by[rows[i].guid] = rows[i]
			end
			local L = { runs = 2, per = 2, count = 4, groups = { {}, {}, {}, {} }, unplaced = {}, available = rows, bench = {} }
			local moves, out = SK.RaidGroups.AutoFill(L, "barrow", AT, {})
			local have = { 0, 0 }
			for _, m in ipairs(moves) do
				if m.kind == "group" and by[m.guid].class == "PRIEST" and out.spots[m.guid] == "DPS" then
					local k = SK.RaidGroups.RunOf(m.n, 2)
					have[k] = have[k] + 1
				end
			end
			if have[1] + have[2] > 1 then assert.is_true(have[1] > 0 and have[2] > 0, "list " .. t) end
		end
	end)

	it("one of each class still comes first: no DPS Priest when that costs a class", function()
		-- A Priest and a Shaman heal and only Warriors tank: six other classes, six DPS spots.
		local rows = { row("T1", "WARRIOR", "TANK", 500), row("T2", "WARRIOR", "TANK", 490), row("H1", "PRIEST", "HEALER", 480),
			row("H2", "SHAMAN", "HEALER", 470), row("Shadow", "PRIEST", "DPS", 900, 1) }
		for i, c in ipairs({ "PALADIN", "HUNTER", "ROGUE", "MAGE", "WARLOCK", "DRUID" }) do rows[#rows + 1] = row(c, c, "DPS", 100 - i) end
		local out = build(rows, "barrow")
		assert.is_false(byName(out.list).Shadow.invite.picked)
		assert.same({ "no DPS Priest" }, out.missing)
		-- With a Druid who can tank there's room.
		rows[2] = row("T2", "DRUID", "TANK", 490)
		out = build(rows, "barrow")
		assert.is_true(byName(out.list).Shadow.invite.picked)
		assert.same({}, out.missing)
	end)

	it("a DPS main isn't taken from healing when nobody else can", function()
		local rows = { row("Shadow", "PRIEST", "HEALER", 300), row("H1", "PALADIN", "HEALER", 200) }
		local plan = { ["g-Shadow"] = { tiers = { DPS = "m", HEALER = "b" } } }
		assert.equal("HEALER", byName(build(rows, "barrow", 1, plan).list).Shadow.invite.spot)
		rows[3] = row("H2", "DRUID", "HEALER", 100)
		assert.equal("DPS", byName(build(rows, "barrow", 1, plan).list).Shadow.invite.spot)
	end)
end)
