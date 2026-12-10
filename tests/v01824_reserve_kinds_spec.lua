-- v0.18.24 (owner, 10 Dec: "on the SR, maybe we need to split out into
-- people being able to filter to ring, cloth, mail, etc"): Loot →
-- Reserves has a kind menu beside the search box.
local H = require("tests.helpers.load")

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 10, hour = 12 })
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	local e = SK.RaidBoard:Create("hyjal", W.now + 3600)
	return SK, W, e.id
end

describe("v0.18.24 Reserves: filter by kind", function()
	it("pure: sorts looks and the game's slots into kinds", function()
		local SK = setup()
		H.loadUI(SK)
		local K = SK.LootTab.ItemKind
		assert.equal("ring", K({ slot = "Finger" }))
		assert.equal("neck", K({ slot = "Neck" }))
		assert.equal("back", K({ slot = "Back", type = "Cloth" })) -- a cloak, not cloth armour
		assert.equal("trinket", K({ slot = "Trinket" }))
		assert.equal("relic", K({ slot = "Relic", type = "Totem" }))
		assert.equal("cloth", K({ slot = "Head", type = "Cloth" }))
		assert.equal("leather", K({ slot = "Chest", type = "Leather" }))
		assert.equal("mail", K({ slot = "Legs", type = "Mail" }))
		assert.equal("plate", K({ slot = "Feet", type = "Plate" }))
		assert.equal("weapon", K({ slot = "Two-Hand", type = "Staff" }))
		assert.equal("weapon", K({ slot = "Off Hand", type = "Sword" }))
		assert.equal("weapon", K({ slot = "Ranged", type = "Bow" }))
		assert.equal("offhand", K({ slot = "Off Hand", type = "Shield" }))
		assert.equal("offhand", K({ slot = "Held In Off-hand" }))
		assert.equal("other", K({ type = "Bag" }))
		assert.equal("other", K({}))
		-- nothing in the list: the game's own slot and armour type
		assert.equal("ring", K({}, "INVTYPE_FINGER", 4, 0))
		assert.equal("mail", K({}, "INVTYPE_CHEST", 4, 3))
		assert.equal("offhand", K({}, "INVTYPE_SHIELD", 4, 6))
		assert.equal("weapon", K({}, "INVTYPE_2HWEAPON", 2, 10))
		assert.equal("other", K({}, "", 15, 0)) -- a token
	end)

	it("the menu lists only kinds the raid has, with counts", function()
		local SK = setup()
		H.loadUI(SK)
		local LT = SK.LootTab
		local kinds = { [1] = "ring", [2] = "ring", [3] = "cloth" }
		local items = LT.KindItems({ 1, 2, 3 }, function(i) return kinds[i] end)
		assert.same({ { value = "all", text = "All items" }, { value = "cloth", text = "Cloth (1)" },
			{ value = "ring", text = "Rings (2)" } }, items)
	end)

	it("the Reserves list shows only the chosen kind, and remembers it", function()
		local SK, _, id = setup()
		H.loadUI(SK)
		local LT = SK.LootTab
		SK.DB.settings.lootView = "reserves"
		SK.MainFrame:Open("loot")
		LT.raidID = id
		LT:Refresh()
		local all = #LT.itemList.items
		assert.is_true(all >= 100)
		LT.kindMenu:Choose("ring")
		assert.equal("ring", SK.DB.settings.reserveKind)
		local rings = #LT.itemList.items
		assert.is_true(rings >= 1 and rings < all)
		for _, r in ipairs(LT.itemList.items) do assert.equal("ring", LT.KindOf(r.item)) end
		assert.equal(LT.item, LT.itemList.items[1].item) -- a shown item stays chosen
		assert.truthy(LT.kindMenu.label:GetText():upper():find("RINGS", 1, true))
		-- with the search too
		LT.kindMenu:Choose("cloth")
		LT.resQuery = "head"
		LT:Refresh()
		for _, r in ipairs(LT.itemList.items) do
			assert.equal("cloth", LT.KindOf(r.item))
			assert.is_true(LT.MatchItem(r.item, "head", SK.Reserves.ItemLook))
		end
		LT.resQuery = ""
		LT.kindMenu:Choose("all")
		assert.equal(all, #LT.itemList.items)
		-- every Hyjal item fits a kind the menu offers
		local offered = {}
		for _, it in ipairs(LT.KindItems(SK.Reserves.EventLoot(SK.Reserves:State(), SK.Reserves.Event(id)), LT.KindOf)) do
			offered[it.value] = true
		end
		assert.is_true(offered.cloth and offered.plate and offered.weapon and offered.ring and true or false)
		assert.equal(0, #SK.errors)
	end)
end)
