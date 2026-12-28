-- v0.19.3 (owner, 28 Dec: "Add a drop-down option for "tier tokens" into
-- the soft reserves section on Loot > Reserves").
local H = require("tests.helpers.load")

local SETS = { Warden = true, Sentinel = true, Harbinger = true }

local function setup(raid)
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 28, hour = 12 })
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	local e = SK.RaidBoard:Create(raid, W.now + 3600)
	H.loadUI(SK)
	return SK, W, e.id
end

describe("v0.19.3 Reserves: tier tokens", function()
	it("pure: a tier token by its name", function()
		local SK = setup("ony")
		local T = SK.LootTab.IsTierToken
		assert.is_true(T("Corrupted Helm of the Warden"))
		assert.is_true(T("Corrupted Gloves of the Sentinel"))
		assert.is_true(T("Corrupted Chestguard of the Harbinger"))
		assert.is_false(T("Corrupted Chillhowl Shard"))
		assert.is_false(T("Crown of the Harbinger")) -- worn as it is
		assert.is_false(T("Corrupted Ashbringer"))
		assert.is_false(T(nil))
	end)

	it("every token on the raid lists counts, nothing else does", function()
		local SK = setup("ony")
		local LT = SK.LootTab
		local n = {}
		for key, list in pairs(SK.Data.LOOT) do
			for _, id in ipairs(list.items) do
				local name = SK.Data.LOOT_ITEMS[id] and SK.Data.LOOT_ITEMS[id].name or ""
				local set = name:match("^Corrupted .+ of the (%a+)$")
				assert.equal(SETS[set] == true, LT.KindOf(id) == "tier", name)
				if SETS[set] then n[key] = (n[key] or 0) + 1 end
			end
		end
		assert.is_true(n.barrow >= 6 and n.hyjal >= 9 and n.ony >= 3)
	end)

	it("counts whatever language the game names the item in", function()
		local SK = setup("ony")
		SK.CraftIndex.ItemName = function() return "Verderbter Helm" end
		assert.equal("tier", SK.LootTab.KindOf(279031))
	end)

	it("the menu offers Tier tokens first, and the list shows only them", function()
		local SK, _, id = setup("hyjal")
		local LT = SK.LootTab
		SK.DB.settings.lootView = "reserves"
		SK.MainFrame:Open("loot")
		LT.raidID = id
		LT:Refresh()
		local rows = LT.KindItems(SK.Reserves.EventLoot(SK.Reserves:State(), SK.Reserves.Event(id)), LT.KindOf)
		assert.equal("all", rows[1].value)
		assert.equal("tier", rows[2].value)
		assert.truthy(rows[2].text:find("^Tier tokens %(%d+%)$"))
		LT.kindMenu:Choose("tier")
		assert.is_true(#LT.itemList.items >= 9)
		for _, r in ipairs(LT.itemList.items) do assert.equal("tier", LT.KindOf(r.item)) end
		assert.equal("tier", SK.DB.settings.reserveKind)
		assert.equal(0, #SK.errors)
	end)

	it("the open menu shows every kind at once, without scrolling", function()
		local SK, _, id = setup("hyjal")
		local LT = SK.LootTab
		SK.DB.settings.lootView = "reserves"
		SK.MainFrame:Open("loot")
		LT.raidID = id
		LT:Refresh()
		LT.kindMenu:Open()
		local rows = LT.KindItems(SK.Reserves.EventLoot(SK.Reserves:State(), SK.Reserves.Event(id)), LT.KindOf)
		assert.is_true(#rows > SK.Widgets.MENU_ROWS)
		local shown = 0
		for _, e in ipairs(LT.kindMenu.pop.entries) do if e:IsShown() then shown = shown + 1 end end
		assert.equal(#rows, shown)
		assert.is_false(LT.kindMenu.pop.more)
	end)
end)
