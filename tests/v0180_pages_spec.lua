-- v0.18.0 step 2: the per-page layouts. Figures on the right of a page's
-- head, the planner's words instead of pills and its group lines, the
-- Raids line-up as figures, the Loot night winner in the accent.
local H = require("tests.helpers.load")

describe("v0.18.0 page layouts", function()
	local SK, W
	before_each(function()
		SK, W = H.load()
		H.loadUI(SK)
		W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
		W.member("Bob", "Player-1-B")
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
	end)

	describe("head figures", function()
		it("lays out up to three figures from the right and hides with none", function()
			local f = SK.Widgets.HeadFigures(UIParent)
			f:SetFigures({ { figure = "46", caption = "Players" }, { figure = "2", caption = "Ready", tone = "accent" } })
			assert.is_true(f:IsShown())
			assert.is_true(f.cells[1]:IsShown())
			assert.is_true(f.cells[2]:IsShown())
			assert.is_false(f.cells[3]:IsShown())
			assert.equal("46", f.cells[1].figure:GetText())
			assert.equal("Ready", f.cells[2].caption:GetText())
			assert.is_true(f.width >= 0)
			f:SetFigures(nil)
			assert.is_false(f:IsShown())
			assert.equal(0, f.width)
		end)

		it("the page head shows a page's figures", function()
			local Main = SK.MainFrame
			Main:Open("loot", true)
			local figs = Main.frame.figs
			assert.is_true(figs:IsShown())
			assert.equal("+" .. SK.Reserves:State().bonus, figs.cells[1].figure:GetText())
			Main:Select("overview")
			assert.is_false(figs:IsShown())
			assert.equal(0, #SK.errors)
		end)
	end)

	describe("roster", function()
		local R
		before_each(function() R = SK.RosterTab end)

		it("figures for each view, red or accent only when it matters", function()
			local f = R.ListFigures(20, 12, 0)
			assert.equal("20", f[1].figure)
			assert.equal("text", f[3].tone)
			assert.equal("spark", R.ListFigures(20, 12, 3)[3].tone)
			local p = R.PlanFigures(46, 2, 9)
			assert.equal("accent", p[2].tone)
			assert.equal("spark", p[3].tone)
			assert.equal("text", R.PlanFigures(46, 0, 0)[2].tone)
			local a = R.AttFigures({ yes = 5, no = 1, unknown = 2 })
			assert.equal("Attuned", a[1].caption)
			assert.equal("spark", a[2].tone)
		end)

		it("planner cells are words: Main strong, Off quiet, a dash for no, Ready in the accent", function()
			local r = { tiers = { TANK = "m", HEALER = "b" }, status = "r" }
			assert.same({ "Main", "smallStrong", "text" }, { R.CellLook(r, "TANK") })
			assert.same({ "Off", "small", "dim" }, { R.CellLook(r, "HEALER") })
			assert.same({ "-", "small", "faint" }, { R.CellLook(r, "DPS") })
			assert.same({ "Raider", "small", "text" }, { R.CellLook(r, "status") })
			r.promo = { next = "promote" }
			assert.same({ "Ready", "smallStrong", "accent" }, { R.CellLook(r, "status") })
			assert.same({ "Not set", "small", "dim" }, { R.CellLook({ tiers = {} }, "status") })
		end)

		it("group lines read like sentences", function()
			local RP = SK.RosterPlan
			assert.equal("All at 60 and attuned.", RP.GroupDetail(2, 2, 2))
			assert.equal("1 at 60, all attuned.", RP.GroupDetail(2, 1, 2))
			assert.equal("All at 60, 0 attuned.", RP.GroupDetail(3, 3, 0))
			assert.equal("None yet.", RP.GroupDetail(0, 0, 0))
			assert.is_nil(RP.AwayLine({}))
			assert.equal("Bob is away this week.", RP.AwayLine({ "Bob" }))
			assert.equal("Bob and Cat are away this week.", RP.AwayLine({ "Bob", "Cat" }))
			assert.equal("Bob, Cat and Dog are away this week.", RP.AwayLine({ "Bob", "Cat", "Dog" }))
			assert.equal("Bob, Cat, Dog and 2 more are away this week.", RP.AwayLine({ "Bob", "Cat", "Dog", "Eve", "Fay" }))
		end)
	end)

	describe("raids", function()
		local RT
		before_each(function() RT = SK.RaidsTab end)
		local function sum(t)
			local s = { size = 40, coming = 18, maybe = 3, placedIn = 0, placedBench = 0,
				roles = { TANK = 2, HEALER = 4, DPS = 12, unknown = 0 },
				inRoles = { TANK = 2, HEALER = 3, DPS = 10, unknown = 1 },
				missing = {}, away = 0, notAttuned = 0, noItem = 0, enchants = 0, stale = 0, guesses = 0, duplicates = {} }
			for k, v in pairs(t or {}) do s[k] = v end
			return s
		end

		it("before anyone is placed: Coming and Tentative", function()
			local f = RT.LineUpFigures(sum())
			assert.equal("18", f[1].figure)
			assert.equal("/40", f[1].suffix)
			assert.equal("Coming", f[1].caption)
			assert.equal("Tentative", f[5].caption)
			assert.equal("3", f[5].figure)
			assert.equal("12", f[4].figure)
		end)

		it("once placed: In and Bench, and the in-raid roles", function()
			local f = RT.LineUpFigures(sum({ placedIn = 15, placedBench = 2 }))
			assert.equal("In", f[1].caption)
			assert.equal("15", f[1].figure)
			assert.equal("3", f[3].figure)
			assert.equal("Bench", f[5].caption)
			assert.equal("spark", RT.LineUpFigures(sum({ coming = 42 }))[1].tone)
		end)

		it("the line under the figures says what else matters, once", function()
			local text = RT.LineUpCaption(sum(), {})
			assert.truthy(text:find("0 can't come", 1, true))
			assert.is_nil(text:find("tentative", 1, true)) -- it's a figure
			local placed = RT.LineUpCaption(sum({ placedIn = 15 }), {})
			assert.truthy(placed:find("^3 tentative"))
			assert.truthy(placed:find("1 role unknown", 1, true))
		end)
	end)

	describe("loot night", function()
		it("the chosen winner's total is the accent", function()
			local LT = SK.LootTab
			assert.equal("accent", LT.TotalTone({ guid = "a", tier = 1 }, "a"))
			assert.equal("text", LT.TotalTone({ guid = "b", tier = 1 }, "a"))
			assert.equal("dim", LT.TotalTone({ guid = "b", tier = 3 }, "a"))
			assert.equal("accent", LT.TotalTone({ guid = "b", tier = 1, first = true }, nil))
		end)
	end)

	describe("professions", function()
		it("the Guild view's figures", function()
			local f = SK.ProfessionsTab.BoardFigures({ total = 412, single = 37 }, 1)
			assert.equal("412", f[1].figure)
			assert.equal("spark", f[2].tone)
			assert.equal("spark", f[3].tone)
			assert.equal("text", SK.ProfessionsTab.BoardFigures({ total = 5, single = 0 }, 0)[3].tone)
		end)
	end)
end)
