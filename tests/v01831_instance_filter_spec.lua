-- v0.18.31 (owner, 13 Dec: "add a filter to the soft reserves so we can
-- choose e.g. Barrow Deeps or Onyxia and choose reserves on that
-- specifically"). Loot -> Reserves gets an instance menu on nights with
-- several instances.
local H = require("tests.helpers.load")

local CAT = "Player-1-C"

local function setup()
	local SK, W = H.load()
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

describe("v0.18.31 the Reserves instance filter", function()
	it("pure: menu rows, the chosen instance, reserves used", function()
		local SK = setup()
		H.loadUI(SK)
		local LT = SK.LootTab
		local lists = { barrow = { [1] = true, [2] = true }, ony = { [3] = true } }
		local items = LT.InstanceItems({ "barrow", "ony" }, { 1, 2, 3 },
			function(k, i) return lists[k][i] == true end,
			function(k) return k == "barrow" and "Barrow Deeps" or "Onyxia's Lair" end)
		assert.same({ "All instances (3)", "Barrow Deeps (2)", "Onyxia's Lair (1)" },
			{ items[1].text, items[2].text, items[3].text })
		assert.equal("all", LT.ResInst({ "ony" }, "ony")) -- one instance: no filter
		assert.equal("ony", LT.ResInst({ "barrow", "ony" }, "ony"))
		assert.equal("all", LT.ResInst({ "barrow", "ony" }, "hyjal")) -- another night's choice
		assert.equal("all", LT.ResInst(nil, "ony"))
		assert.equal(2, LT.UsedIn({ 3, 1, 3 }, { [1] = "barrow", [3] = "ony" }, "ony"))
	end)

	it("on the page: shows one instance's items and reserves", function()
		local SK, W = setup()
		local R = SK.Reserves
		SK.Data.LOOT.barrow.items = { 900001, 900002 }
		local ony = SK.Data.LOOT.ony.items
		local ev = SK.RaidBoard:Create({ "barrow", "ony" }, W.now + 3 * 86400)
		assert(ev)
		assert(R:SetPicks("barrow", 1))
		assert(R:SetPicks("ony", 1))
		assert(R.MergePick(R:Get(), { e = ev.id, g = CAT, i = { 900001, ony[1] }, u = W.now },
			{ now = W.now + 10, raidExists = R.RaidExists, canWrite = function(g) return g == CAT end }))
		H.loadUI(SK)
		local LT = SK.LootTab
		SK.MainFrame:Open("loot")
		LT:Show("reserves")
		LT.raidID = ev.id
		LT:Refresh()
		assert.is_true(LT.instMenu:IsShown())
		local function itemsShown()
			local out = {}
			for _, r in ipairs(LT.itemList.items or {}) do out[r.item] = true end
			return out
		end
		local function whoItems()
			local out = {}
			for _, r in ipairs(LT.whoList.items or {}) do out[#out + 1] = r.item end
			table.sort(out)
			return out
		end
		assert.is_true(itemsShown()[900001] and itemsShown()[ony[1]])
		assert.equal(2, #whoItems())

		LT.instMenu:Choose("barrow")
		local shown = itemsShown()
		assert.is_true(shown[900001] and shown[900002])
		assert.is_nil(shown[ony[1]])
		assert.same({ 900001 }, whoItems())
		assert.truthy(LT.resNote:GetText():find("Barrow: 0 of 1", 1, true))

		-- Reserve the Barrow item: Barrow is full, the button greys out there…
		LT.item = 900002
		LT:Reserve()
		LT:Refresh()
		assert.same({ 900002 }, R:MyPicks(ev.id))
		assert.truthy(LT.resNote:GetText():find("Barrow: 1 of 1", 1, true))
		assert.is_true(LT.reserveBtn.disabled)
		-- …but not on Onyxia.
		LT.instMenu:Choose("ony")
		assert.is_nil(itemsShown()[900002])
		assert.same({ ony[1] }, whoItems())
		assert.truthy(LT.resNote:GetText():find("Onyxia: 0 of 1", 1, true))
		assert.is_false(LT.reserveBtn.disabled)

		-- Back to all.
		LT.instMenu:Choose("all")
		assert.equal(3, #whoItems())
	end)

	it("hidden on a night with one instance", function()
		local SK, W = setup()
		local ev = SK.RaidBoard:Create("ony", W.now + 3 * 86400)
		H.loadUI(SK)
		local LT = SK.LootTab
		SK.MainFrame:Open("loot")
		LT:Show("reserves")
		LT.raidID = ev.id
		LT.resInst = "barrow"
		LT:Refresh()
		assert.is_false(LT.instMenu:IsShown())
		assert.is_true(#(LT.itemList.items or {}) > 0)
	end)
end)
