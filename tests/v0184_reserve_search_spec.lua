-- v0.18.4 (owner, 7 Dec: "There should be a way to search for items
-- specifically when reserving, rather than scrolling through the list.").
local H = require("tests.helpers.load")

local CAT = "Player-1-C"
local FELSTRIKER, TOOTH = 12590, 13141

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 7, hour = 19 })
	W.member("Pip", W.player.guid, { rank = "Member", rankIndex = 4 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	local board = SK.RaidBoard:Get()
	local e = { id = CAT .. ":" .. W.now, by = CAT, c = W.now, raid = "ubrs", rs = "ubrs", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return false end, function() return true end))
	return SK, W, e.id
end

describe("v0.18.4 Reserves: search the item list", function()
	it("pure: every word must be in the name, slot and type, or the item ID", function()
		local SK = setup()
		H.loadUI(SK)
		local LT, R = SK.LootTab, SK.Reserves
		assert.is_true(LT.MatchItem(FELSTRIKER, nil, R.ItemLook))
		assert.is_true(LT.MatchItem(FELSTRIKER, "   ", R.ItemLook))
		assert.is_true(LT.MatchItem(FELSTRIKER, "FELST", R.ItemLook))
		assert.is_true(LT.MatchItem(FELSTRIKER, "dagger", R.ItemLook))
		assert.is_true(LT.MatchItem(FELSTRIKER, "one-hand dagger", R.ItemLook))
		assert.is_true(LT.MatchItem(FELSTRIKER, "12590", R.ItemLook))
		assert.is_false(LT.MatchItem(FELSTRIKER, "neck", R.ItemLook))
		assert.is_false(LT.MatchItem(FELSTRIKER, "felstriker neck", R.ItemLook))
		assert.is_true(LT.MatchItem(TOOTH, "neck", R.ItemLook))
		-- Text that looks like a pattern is read as plain letters.
		assert.is_false(LT.MatchItem(FELSTRIKER, "f.l", R.ItemLook))
		assert.is_true(LT.MatchItem(FELSTRIKER, "[", function() return { name = "[odd" } end))
	end)

	it("the Reserves list shows only matches, keeps a visible item chosen, and reserves it", function()
		local SK, _, id = setup()
		H.loadUI(SK)
		local LT, R = SK.LootTab, SK.Reserves
		SK.DB.settings.lootView = "reserves"
		SK.MainFrame:Open("loot")
		LT.raidID = id
		LT:Refresh()
		local all = #LT.itemList.items
		assert.is_true(all >= 40)
		assert.is_not_nil(LT.resSearch)

		LT.resQuery = "felstriker"
		LT:Refresh()
		assert.equal(1, #LT.itemList.items)
		assert.equal(FELSTRIKER, LT.itemList.items[1].item)
		assert.equal(FELSTRIKER, LT.item)
		LT:Reserve()
		assert.same({ FELSTRIKER }, R:MyPicks(id))

		LT.resQuery = "neck"
		LT:Refresh()
		for _, r in ipairs(LT.itemList.items) do
			assert.is_true(LT.MatchItem(r.item, "neck", R.ItemLook))
		end
		assert.is_true(#LT.itemList.items >= 1)
		assert.is_true(#LT.itemList.items < all)

		LT.resQuery = "zzzz"
		LT:Refresh()
		assert.equal(0, #LT.itemList.items)
		assert.is_nil(LT.item)
		assert.equal("No items match your search or filter.", LT.itemList.emptyText)

		LT.resQuery = ""
		LT:Refresh()
		assert.equal(all, #LT.itemList.items)
		assert.is_not_nil(LT.item)
	end)
end)

-- v0.18.4 (owner: "make sure this doesn't happen for any other item"): the
-- bundled lists themselves, checked on every build.
describe("v0.18.4 the bundled loot lists", function()
	it("each item once, named, and one name per item unless the game holds both", function()
		local SK = setup()
		local LOOT, LOOK = SK.Data.LOOT, SK.Data.LOOT_ITEMS
		for key, list in pairs(LOOT) do
			local seen, byName = {}, {}
			for _, id in ipairs(list.items) do
				assert.is_nil(seen[id], key .. ": " .. id .. " twice")
				seen[id] = true
				local look = LOOK[id]
				assert.is_truthy(look and look.name, key .. ": " .. id .. " has no name")
				local n = look.name:lower()
				if byName[n] then
					assert.is_true(look.f and LOOK[byName[n]].f and true, key .. ": two items named " .. look.name)
				end
				byName[n] = id
			end
		end
	end)

	it("UBRS has every boss's loot, Lord Valthalak's too", function()
		local SK = setup()
		local set = {}
		for _, id in ipairs(SK.Data.LOOT.ubrs.items) do set[SK.Data.LOOT_ITEMS[id].name] = id end
		assert.equal(22342, set["Leggings of Torment"])
		assert.equal(22343, set["Handguards of Savagery"])
		assert.equal(22337, set["Shroud of Domination"])
		assert.equal(22336, set["Draconian Aegis of the Legion"])
		for _, n in ipairs({ "Truestrike Shoulders", "Devout Mantle", "Starfire Tiara", "Flame Walkers", "Felstriker",
			"Pip's Skinner", "Blackblade of Shahram", "Tooth of Gnarr" }) do
			assert.is_truthy(set[n], n)
		end
		assert.is_true(#SK.Data.LOOT.ubrs.items >= 80) -- v0.18.34: spell books taken out
	end)
end)
