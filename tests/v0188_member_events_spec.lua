-- v0.18.8 (owner, 7 Dec): "non-officers should be able to create events in
-- the addon calendar for e.g. alt runs or world tours for dungeons etc".
-- Also from the UBRS night: the roll window had no item picture, and the
-- Loot Master (who pressed Start) was the only one without it.
local H = require("tests.helpers.load")

local BOB, CAT = "Player-1-B", "Player-1-C"

local function setup(rank)
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 2, hour = 15 })
	W.member("Pip", W.player.guid, rank or { rank = "Member", rankIndex = 4 })
	W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
	W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

describe("v0.18.8 members' events", function()
	it("names: cleaned, checked, shown", function()
		local SK = setup()
		local B = SK.RaidBoard
		assert.equal("Alt Ony", B.CleanTitle("  Alt   Ony "))
		assert.equal("Deadmines tour", B.CleanTitle("Deadmines|cff tour\n"):gsub("cff ", ""))
		assert.is_nil(B.CleanTitle("   "))
		assert.is_nil(B.CleanTitle(5))
		assert.equal(B.TITLE_MAX, #B.CleanTitle(string.rep("a", 60)))
		local e = { id = "x:1", by = "x", c = 1, raid = "other", at = 2, u = 1, tt = "World tour" }
		assert.is_true((B.ValidEvent(e, 1)))
		assert.equal("World tour", B.EventName(e))
		e.tt = "bad|Hlink"
		assert.is_false((B.ValidEvent(e, 1)))
		e.tt, e.g = nil, "yes"
		assert.is_false((B.ValidEvent(e, 1)))
	end)

	it("a member's alt Ony run and an Other group: made, but not guild raids", function()
		local SK, W = setup()
		local B, LN, Att = SK.RaidBoard, SK.LootNight, SK.Attendance
		assert.is_nil((B:Create({}, W.now + 3600)))
		local alt = assert(B:Create({ "ony" }, W.now + 3600, nil, "Alt Ony"))
		assert.is_true(alt.g)
		assert.equal("Alt Ony", B.EventName(alt))
		assert.equal("group", B.Kind(alt))
		assert.is_true(B.IsGroup(alt))
		assert.is_false(B.HasLoot(alt))
		local tour = assert(B:Create({ "other" }, W.now + 7200, nil, "Dungeon world tour"))
		assert.is_nil(tour.g) -- "other" is a group kind already
		assert.is_false(B.HasLoot(tour))
		local ubrs = assert(B:Create({ "ubrs" }, W.now + 9000))
		assert.is_true(B.HasLoot(ubrs)) -- members' UBRS groups keep reserves
		-- The cap of 3 coming up still holds.
		assert.is_nil((B:Create({ "other" }, W.now + 10000)))
		local board = B:Get()
		local reserves = {}
		for _, e in ipairs(B.ReserveRaids(board, W.now)) do reserves[e.id] = true end
		assert.same({ [ubrs.id] = true }, reserves)
		assert.is_not.equal(alt.id, (LN.Tonight(board, alt.at) or {}).id)
		assert.is_not.equal(tour.id, (LN.Tonight(board, tour.at) or {}).id)
		assert.same({}, B.NoAnswerRows(board, alt, {}, {}))
		for _, e in ipairs(Att.EventsNow(board, alt.at)) do assert.is_not.equal(alt.id, e.id) end
		-- The maker manages it; another member can't.
		assert.is_true(B.MayManage(board, alt.id, W.player.guid, function() return false end))
		assert.is_false(B.MayManage(board, alt.id, CAT, function() return false end))
		assert.equal(0, #SK.errors)
	end)

	it("travels in RB with its name; a member's raid without g is still refused", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local function send(fields, sender, guid)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", fields, guid), "GUILD", sender)
		end
		local e = { id = CAT .. ":" .. W.now, by = CAT, c = W.now, raid = "ony", at = W.now + 3600, u = W.now,
			g = true, tt = "Alt Ony" }
		send({ e = { e } }, "Cat", CAT)
		local got = B:Get().events[e.id]
		assert.is_truthy(got)
		assert.same({ true, "Alt Ony" }, { got.g, got.tt })
		local raid = { id = CAT .. ":" .. (W.now + 1), by = CAT, c = W.now + 1, raid = "ony", at = W.now + 3600, u = W.now }
		send({ e = { raid } }, "Cat", CAT)
		assert.is_nil(B:Get().events[raid.id])
		assert.equal(0, #SK.errors)
	end)

	it("the day box: a member picks Ony and names it; Other is offered, not in loot lists", function()
		local SK = setup()
		H.loadUI(SK)
		local B, RT = SK.RaidBoard, SK.RaidsTab
		SK.DB.settings.newRaid = { minutes = 20 * 60, keys = { "hyjal" } } -- an officer's old form: not used
		SK.DB.settings.raidsView = "calendar"
		SK.MainFrame:Open("raids")
		local c = RT.calCells[10]
		RT:CalendarDay(c.cell, c, 10)
		local box = RT.dayBox
		assert.truthy(box.what:GetText():find("Upper Blackrock Spire", 1, true)) -- members default to UBRS
		local ony, other
		for _, k in ipairs(box.keys) do if k.value == "ony" then ony = k end end
		for _, k in ipairs(box.dkeys) do if k.value == "other" then other = k end end
		assert.is_true(ony:IsShown() and other:IsShown())
		ony:GetScript("OnClick")(ony)
		assert.same({ "ony" }, SK.DB.settings.newRaid.groupKeys)
		assert.same({ "hyjal" }, SK.DB.settings.newRaid.keys)
		assert.truthy(box.what:GetText():find("not a guild raid", 1, true))
		assert.equal("CREATE GROUP", box.create.label:GetText())
		box.name:SetText("Alt Ony")
		box.create:GetScript("OnClick")(box.create)
		local e = B:Get().events[RT.selected]
		assert.same({ true, "Alt Ony" }, { e.g, e.tt })
		assert.equal("", box.name:GetText())
		-- Everything in the box fits inside it.
		for _, f in ipairs({ box.name, box.repeatMenu, box.create }) do
			assert.is_true(f:GetWidth() <= box:GetWidth())
		end
		for _, r in ipairs(B.Instances(true)) do assert.is_not.equal("other", r.key) end
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.18.8 roll window fixes", function()
	it("shows the item's picture: the game's icon as it is", function()
		local SK, W = setup({ rank = "Officer", rankIndex = 1 })
		H.loadUI(SK)
		local item = 16900
		SK.Data.LOOT_ITEMS[item] = SK.Data.LOOT_ITEMS[item] or { name = "Test Item", icon = "inv_test" }
		_G.C_Item.GetItemIconByID = function() return 132644 end
		SK.CraftIndex.ItemName = function() return "Shadowcraft Tunic" end
		local got
		SK.RollBar:Build().icon.SetTexture = function(_, t) got = t end
		SK:Fire("ROLLBAR_SHOW", { from = BOB, e = "a:1", i = item, d = 10, n = 1, at = W.now })
		assert.equal(132644, got) -- was "Interface\\Icons\\132644": no picture
		-- An item the game doesn't know: the listed icon's full path, once.
		SK.CraftIndex.ItemName = function() return nil end
		SK:Fire("ROLLBAR_SHOW", { from = BOB, e = "a:1", i = item, d = 10, n = 2, at = W.now })
		assert.equal(SK.Reserves.ICON_PATH .. SK.Data.LOOT_ITEMS[item].icon, got)
		_G.C_Item.GetItemIconByID = nil
	end)

	it("the officer who presses Start gets the roll window too (their own echo is dropped)", function()
		local SK, W = setup({ rank = "Officer", rankIndex = 1 })
		H.loadUI(SK)
		SK.DB.officer[W.player.guid] = true
		W.raid = { { name = "Pip", guid = W.player.guid }, { name = "Bob", guid = BOB } }
		W.instance = "raid"
		local RO = SK.RollSync
		RO:Announce("a:1", 16900, 10)
		assert.is_truthy(SK.RollBar.info)
		assert.equal(W.player.guid, SK.RollBar.info.from)
		RO:Close()
		assert.is_nil(SK.RollBar.info)
		assert.equal(0, #SK.errors)
	end)
end)
