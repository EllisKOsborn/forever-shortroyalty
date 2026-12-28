-- v0.18.45 (owner, 20 Dec, Attendance → Totals screenshot: "how can someone
-- have signed for 3 raids according to this, turned up to 1, but not have
-- another reason in the other columns for why?"): Tentative and Can't come
-- get their own columns, so every row adds up to Raids.
local H = require("tests.helpers.load")

local CAT, DAN, EVE = "Player-1-C", "Player-1-D", "Player-1-E"

describe("v0.18.45 attendance totals add up", function()
	it("counts every answer in a column of its own", function()
		local SK = H.load()
		local A = SK.Attendance
		local recs = {}
		-- Cat: Yes and there, then Can't come, then Tentative and not online.
		-- Dan: Yes and not online, then Yes and late. Eve: Tentative, online,
		-- but nobody saw her in the raid group. pct (v0.19.0) = out of all 3.
		local answers = {
			{ [CAT] = "y", [DAN] = "y", [EVE] = "t" },
			{ [CAT] = "n", [DAN] = "y" },
			{ [CAT] = "t" },
		}
		local online = { { [CAT] = true, [EVE] = true }, {}, {} }
		for i, a in ipairs(answers) do
			local at = 1000 * i * 10
			local ev = { id = "B:" .. i, raid = "ony", at = at }
			local rec = A.NewCheck(ev, "Player-1-B", at)
			local signups = {}
			for g, s in pairs(a) do signups[g] = { s = s, u = at - 100 } end
			A.AddCheck(rec, at, online[i], {}, signups)
			if i == 2 then A.AddCheck(rec, at + 300, { [DAN] = true }, {}, signups) end
			recs[#recs + 1] = rec
		end
		local by = {}
		for _, t in ipairs(A.Totals(recs)) do by[t.guid] = t end
		for _, t in pairs(by) do
			assert.equal(t.raids, t.full + t.late + t.missed + t.maybe + t.declined)
		end
		assert.same({ 3, 1, 0, 0, 1, 1, 33 },
			{ by[CAT].raids, by[CAT].full, by[CAT].late, by[CAT].missed, by[CAT].maybe, by[CAT].declined, by[CAT].pct })
		assert.same({ 2, 0, 1, 1, 0, 0, 0 },
			{ by[DAN].raids, by[DAN].full, by[DAN].late, by[DAN].missed, by[DAN].maybe, by[DAN].declined, by[DAN].pct })
		assert.same({ 0, 1 }, { by[EVE].full, by[EVE].maybe })
	end)

	it("shows both columns, with every header fitting at every window width", function()
		local SK, W = H.load()
		H.loadUI(SK)
		local Theme, RT = SK.Theme, SK.RaidsTab
		local keys = {}
		for _, c in ipairs(RT.TOTAL_COLUMNS) do keys[#keys + 1] = c.key end
		assert.same({ "name", "raids", "full", "late", "missed", "maybe", "declined", "bench", "changed",
			"late24", "pct" }, keys)
		for _, w in ipairs({ "normal", "wide", "wider" }) do
			Theme.SetWidth(w)
			local total = 0
			for _, c in ipairs(RT.TOTAL_COLUMNS) do
				total = total + c.width
				-- List cells are narrower than their column (v0.19.8: 8, was 16).
				assert.is_true(c.width - 2 * RT.ATT_PAD >= #c.title * W.STUB_CHAR_W, w .. " " .. c.title)
			end
			assert.equal(Theme.SIZES.contentW - Theme.SPACE.m, total, w)
		end
		Theme.SetWidth("normal")
	end)
end)
