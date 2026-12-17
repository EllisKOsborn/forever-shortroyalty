-- v0.18.40 (owner, 17 Dec: "Everyone's names are all over the place in the
-- soft reserves. How can we make this clearer? Sorting by name instead?").
-- Who reserved what sorts by player, each player's reserves together, the
-- name written once; every header sorts.
local H = require("tests.helpers.load")

local CAT = "Player-1-C"
local ZED = "Player-1-Z"

local function setup()
	local SK, W = H.load()
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Zed Zap", ZED, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

describe("v0.18.40 Who reserved what by player", function()
	it("pure: sorts and repeated names", function()
		local SK = setup()
		H.loadUI(SK)
		local LT = SK.LootTab
		local look = SK.Reserves.ItemLook
		SK.Reserves.ItemLook = function(i) return { name = ({ [1] = "Apple", [2] = "Bone", [3] = "Claw" })[i] } end
		local rows = {
			{ guid = ZED, name = "Zed Zap", item = 1, points = 0 },
			{ guid = CAT, name = "Cat Nip", item = 3, points = 20 },
			{ guid = CAT, name = "Cat Nip", item = 2, points = 0 },
			{ guid = ZED, name = "Zed Zap", item = 3, points = 40 },
		}
		local function order(fn)
			table.sort(rows, fn)
			local out = {}
			for _, r in ipairs(rows) do out[#out + 1] = r.name:sub(1, 1) .. r.item end
			return table.concat(out, " ")
		end
		assert.equal("C2 C3 Z1 Z3", order(LT.WhoByPlayer))
		assert.equal("Z1 C2 Z3 C3", order(LT.WhoByItem))
		assert.equal("Z3 C3 C2 Z1", order(LT.WhoByPoints))
		table.sort(rows, LT.WhoByPlayer)
		LT.MarkRepeats(rows, true)
		assert.same({ false, true, false, true }, {
			rows[1].repeatName == true, rows[2].repeatName == true, rows[3].repeatName == true, rows[4].repeatName == true })
		LT.MarkRepeats(rows, false)
		for _, r in ipairs(rows) do assert.is_nil(r.repeatName) end
		SK.Reserves.ItemLook = look
	end)

	it("on the page: by player first, Reserve header sorts by item", function()
		local SK, W = setup()
		local R = SK.Reserves
		local ony = SK.Data.LOOT.ony.items
		local ev = SK.RaidBoard:Create({ "ony" }, W.now + 3 * 86400)
		assert(ev)
		assert(R:SetPicks("ony", 2))
		local ctx = { now = W.now + 10, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(R:Get(), { e = ev.id, g = ZED, i = { ony[1], ony[2] }, u = W.now }, ctx))
		assert(R.MergePick(R:Get(), { e = ev.id, g = CAT, i = { ony[2], ony[3] }, u = W.now }, ctx))
		H.loadUI(SK)
		local LT = SK.LootTab
		SK.MainFrame:Open("loot")
		LT:Show("reserves")
		LT.raidID = ev.id
		LT:Refresh()
		local items = LT.whoList.items
		assert.equal(4, #items)
		assert.same({ CAT, CAT, ZED, ZED }, { items[1].guid, items[2].guid, items[3].guid, items[4].guid })
		assert.is_nil(items[1].repeatName)
		assert.is_true(items[2].repeatName)
		-- Reserve header: grouped by item, every name written.
		LT.whoList.sortCol = 2
		LT.whoList:Sort()
		for n = 2, #LT.whoList.items do
			local a, b = LT.whoList.items[n - 1], LT.whoList.items[n]
			assert.is_false(LT.WhoByItem(b, a))
			assert.is_nil(b.repeatName)
		end
		-- A refresh keeps the header the officer chose.
		LT:Refresh()
		assert.equal(2, LT.whoList.sortCol)
		assert.is_nil(LT.whoList.items[2].repeatName)
	end)
end)
