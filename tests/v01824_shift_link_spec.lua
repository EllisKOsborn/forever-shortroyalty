-- v0.18.24 (owner, 10 Dec: "if I shift-click an item into chat it should
-- link it as well"): Shift-click an item row in the addon's lists puts the
-- item's link in chat.
local H = require("tests.helpers.load")

local GRASP = 278209 -- Bandalar's Grasp, on the softres.it Hyjal list

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 10, hour = 12 })
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	local e = SK.RaidBoard:Create("hyjal", W.now + 3600)
	return SK, W, e.id
end

describe("v0.18.24 Shift-click links items", function()
	it("pure: a row's item", function()
		local SK = setup()
		H.loadUI(SK)
		local W2 = SK.Widgets
		assert.equal(5, W2.RowItem({ item = 5 }))
		assert.equal(7, W2.RowItem({ e = { i = 7 } }))
		assert.is_nil(W2.RowItem({ guid = "x" }))
		assert.is_nil(W2.RowItem(nil))
	end)

	it("a loaded item goes into the open chat box, else opens chat with it", function()
		local SK, W = setup()
		H.loadUI(SK)
		W.itemNames[100], W.itemCached[100] = "Shiny Ring", true
		W.chatBoxOpen = true
		assert.equal("link", SK.Widgets.LinkItem(100))
		assert.equal("insert", W.chat[#W.chat][1])
		assert.truthy(W.chat[#W.chat][2]:find("|Hitem:100:", 1, true))
		W.chatBoxOpen = false
		SK.Widgets.LinkItem(100)
		assert.equal("open", W.chat[#W.chat][1])
		assert.truthy(W.chat[#W.chat][2]:find("[Shiny Ring]", 1, true))
	end)

	it("an item not loaded yet is asked for, then linked; one the game never gives is plain text", function()
		local SK, W = setup()
		H.loadUI(SK)
		W.itemNames[200] = "Late Ring"
		assert.equal("waiting", SK.Widgets.LinkItem(200))
		assert.equal(0, #W.chat)
		W.advance(1)
		assert.equal(1, #W.chat)
		assert.truthy(W.chat[1][2]:find("|Hitem:200:", 1, true))
		-- unknown to the game: after the tries, its name from the loot list
		SK.Widgets.LinkItem(GRASP)
		W.advance(SK.Widgets.LINK_WAIT * (SK.Widgets.LINK_TRIES + 1))
		local last = W.chat[#W.chat][2]
		assert.is_nil(last:find("|", 1, true))
		assert.equal("[" .. SK.Reserves.ItemLook(GRASP).name .. "]", last)
	end)

	it("Shift-click on the Reserves list links instead of choosing", function()
		local SK, W, id = setup()
		H.loadUI(SK)
		local LT = SK.LootTab
		SK.DB.settings.lootView = "reserves"
		SK.MainFrame:Open("loot")
		LT.raidID = id
		LT:Refresh()
		local second = LT.itemList.rows[1]
		local item = second.item.item
		W.itemNames[item], W.itemCached[item] = "Second Thing", true
		LT.item = 0
		local chosen = LT.item
		local shift = true
		_G.IsShiftKeyDown = function() return shift end
		second:GetScript("OnClick")(second, "LeftButton")
		assert.equal(chosen, LT.item)
		assert.truthy(W.chat[#W.chat][2]:find("|Hitem:" .. item .. ":", 1, true))
		shift = false
		second:GetScript("OnClick")(second, "LeftButton")
		assert.equal(item, LT.item)
		assert.equal(0, #SK.errors)
	end)
end)
