-- v0.18.30 (owner, 13 Dec: "loot > points - why can't I just type someone's
-- name in and select rather than only having a drop-down list?"). The Points
-- form's Character / Item menus get a box at the top: type part of a name,
-- the list narrows, Enter picks the first match.
local H = require("tests.helpers.load")

describe("v0.18.30 type to search in menus", function()
	it("MenuMatch keeps rows with every typed word, any case", function()
		local SK = H.load()
		H.loadUI(SK)
		local W = SK.Widgets
		local items = { { value = 1, text = "Cat Nip" }, { value = 2, text = "Nuhra Moon" }, { value = 3, text = "Catrin Hale" } }
		assert.equal(items, W.MenuMatch(items, ""))
		assert.equal(items, W.MenuMatch(items, "   "))
		local got = W.MenuMatch(items, "cat")
		assert.equal(2, #got)
		assert.equal(1, got[1].value)
		assert.equal(3, got[2].value)
		assert.equal(3, W.MenuMatch(items, "CAT hal")[1].value)
		assert.equal(0, #W.MenuMatch(items, "zed"))
		-- Typed text is plain, never a pattern.
		assert.equal(0, #W.MenuMatch(items, "c.t"))
	end)

	it("a search menu narrows as you type and Enter picks the first", function()
		local SK = H.load()
		H.loadUI(SK)
		local W = SK.Widgets
		local picked
		local items = { { value = "a", text = "Cat Nip" }, { value = "b", text = "Nuhra Moon" }, { value = "c", text = "Pip" } }
		local m = W.Menu(UIParent, { width = 200, search = true, searchHint = "Type a name",
			items = function() return items end, get = function() return picked end, set = function(v) picked = v end })
		m:Open()
		assert.truthy(m.pop.search)
		assert.equal(3, m.pop.count)
		m:Search("nuh")
		assert.equal(1, m.pop.count)
		assert.is_true(m:PickFirst())
		assert.equal("b", picked)
		assert.is_false(m.pop:IsShown())
		-- Opening again starts with the full list.
		m:Open()
		assert.equal("", m.pop.query)
		assert.equal(3, m.pop.count)
		m:Search("nobody")
		assert.equal(0, m.pop.count)
		assert.is_false(m:PickFirst())
		assert.equal("b", picked)
		-- Menus without search are unchanged.
		local plain = W.Menu(UIParent, { items = function() return items end, get = function() end, set = function() end })
		assert.is_false(plain.pop.search)
	end)

	it("the Points form's menus search by name", function()
		local SK, Wo = H.load()
		local ME = Wo.player.guid
		Wo.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
		Wo.member("Cat Nip", "Player-1-C", { rank = "Member", rankIndex = 4 })
		Wo.member("Nuhra Moon", "Player-1-N", { rank = "Officer", rankIndex = 1 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		SK.DB.officer[ME] = true
		H.loadUI(SK)
		local LT = SK.LootTab
		SK.MainFrame:Open("loot")
		LT:Show("points")
		LT:Refresh()
		for _, m in ipairs({ LT.fWho, LT.fItem, LT.fWho2, LT.fItem2 }) do assert.truthy(m.pop.search) end
		LT.fWho:Open()
		LT.fWho:Search("nuhra")
		assert.is_true(LT.fWho:PickFirst())
		assert.equal("Player-1-N", LT.form.g)
	end)

	-- v0.18.30 (owner, 13 Dec, History screenshot: "super messy, just
	-- including all my UBRS runs. It shouldn't do this - should only do it
	-- for our raid events").
	it("History hides drops learned in UBRS groups; raid ones stay", function()
		local SK, Wo = H.load()
		local ME = Wo.player.guid
		Wo.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		local R = SK.Reserves
		assert.is_truthy(R:AddLoot("ubrs", 290002))
		Wo.advance(1)
		assert.is_truthy(R:AddLoot("hyjal", 290003))
		H.loadUI(SK)
		local LT = SK.LootTab
		local rows = LT.HistoryRows(R:Get(), R:State(), ME, "all", nil)
		local items = {}
		for _, r in ipairs(rows) do items[#items + 1] = r.e.i end
		assert.same({ 290003 }, items)
		-- Searching still finds it.
		local found = LT.HistoryRows(R:Get(), R:State(), ME, "all", "zz", nil, function(i) return i == 290002 and "zz item" or "" end)
		assert.equal(1, #found)
		assert.equal(290002, found[1].e.i)
		-- And it's still on UBRS's list (reserves for UBRS keep working).
		assert.is_truthy(R:State().loot.ubrs[290002])
	end)
end)
