-- v0.19.10 (owner, 28 Dec: "on the loot reserves, the ones with points that
-- I've reserved before should be at the top, then alphabetical").
local H = require("tests.helpers.load")
local ttf = require("tests.helpers.ttf")
local GAME = 1.11 -- the game draws text wider than the font file (v0198 spec)

local CAT = "Player-1-C"

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 28, hour = 19 })
	W.member("Pip", W.player.guid, { rank = "Member", rankIndex = 4 })
	W.member("Cat Nip", CAT, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	local board = SK.RaidBoard:Get()
	local e = { id = CAT .. ":" .. W.now, by = CAT, c = W.now, raid = "hyjal", rs = "hyjal", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end, function() return true end))
	H.loadUI(SK)
	return SK, W, e.id
end

local function names(SK, rows)
	local out = {}
	for i, r in ipairs(rows) do out[i] = SK.Reserves.ItemLook(r.item).name:lower() end
	return out
end

describe("v0.19.10 Loot > Reserves: my points first", function()
	local SK, W, id, LT, R, points
	before_each(function()
		SK, W, id = setup()
		LT, R = SK.LootTab, SK.Reserves
		points = {}
		-- Points as the History would give them, per character.
		R.PointsOf = function(_, g, i) return points[g] and points[g][i] or 0 end
		SK.DB.settings.lootView = "reserves"
		SK.MainFrame:Open("loot")
		LT.raidID = id
		LT.item = nil
		LT:Refresh()
	end)
	after_each(function() SK.Theme.SetWidth("normal") end)

	it("with no points it's the whole list A-Z", function()
		local got = names(SK, LT.itemList.items)
		local want = { unpack(got) }
		table.sort(want)
		assert.is_true(#got > 50)
		assert.same(want, got)
	end)

	it("items I have points on come first, most points first, then the rest A-Z", function()
		local all = LT.itemList.items
		local n = #all
		local a, b, c, d = all[5].item, all[20].item, all[40].item, all[n].item
		points[W.player.guid] = { [a] = 20, [b] = 40, [c] = 20, [d] = -10 }
		points[CAT] = { [all[30].item] = 90 } -- someone else's points don't move anything
		LT:Refresh()
		local rows = LT.itemList.items
		assert.equal(n, #rows)
		assert.same({ b, a, c }, { rows[1].item, rows[2].item, rows[3].item })
		local rest = names(SK, rows)
		for _ = 1, 3 do table.remove(rest, 1) end
		local want = { unpack(rest) }
		table.sort(want)
		assert.same(want, rest)
		assert.equal(d, rows[n].item) -- a penalty isn't "reserved before"
	end)

	it("picks the top item when the page opens, and Item / Points headers switch the order", function()
		local last = LT.itemList.items[#LT.itemList.items].item
		points[W.player.guid] = { [last] = 20 }
		LT.item = nil
		LT:Refresh()
		assert.equal(last, LT.item)
		LT.itemList.headerButtons[1]:GetScript("OnClick")(LT.itemList.headerButtons[1])
		assert.are_not.equal(last, LT.itemList.items[1].item)
		LT.itemList.headerButtons[2]:GetScript("OnClick")(LT.itemList.headerButtons[2])
		assert.equal(last, LT.itemList.items[1].item)
	end)

	it("a search keeps my points on top of its matches", function()
		LT.resQuery = "ring"
		LT:Refresh()
		local rows = LT.itemList.items
		assert.is_true(#rows > 2)
		local last = rows[#rows].item
		points[W.player.guid] = { [last] = 20 }
		LT:Refresh()
		assert.equal(last, LT.itemList.items[1].item)
		LT.resQuery = ""
	end)

	it("the headings fit their columns (with the sort arrow) at every width", function()
		for font, path in pairs({ hanken = "HankenGrotesk-Regular", inter = "Inter-Regular" }) do
			local width = ttf.load("Media/Fonts/" .. path .. ".ttf")
			local size = font == "inter" and SK.Theme.INTER_SIZE[12] or 12
			for _, choice in ipairs({ "normal", "wide", "wider" }) do
				SK.Theme.SetWidth(choice)
				local total = 0
				for _, col in ipairs(LT.ITEM_COLUMNS) do
					total = total + col.width
					local need = width(col.title, size) * GAME + 2 * LT.ITEM_PAD + (col.sort and 12 or 0)
					assert.is_true(need <= col.width, string.format("%s %s: %s needs %.1f, has %d", font, choice, col.title, need, col.width))
				end
				assert.equal(LT.LEFT_W - SK.Theme.SPACE.m, total)
				-- Item names keep at least the room they had (200 - 2 x 8).
				assert.is_true(LT.ITEM_COLUMNS[1].width - 2 * LT.ITEM_PAD >= 184)
			end
		end
		assert.equal(LT.ITEM_PAD, LT.itemList.opts.pad)
	end)
end)
