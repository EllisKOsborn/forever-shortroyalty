-- v0.19.17 (owner, 31 Dec): "Remove the 'raid' column that displays 'In' on
-- the raids tab, it's not needed. We don't want people seeing 'in' either
-- until we've 'locked' the groups." Officers included: they arrange on Groups.
local H = require("tests.helpers.load")

local BOB, CAT, DAN = "Player-1-B", "Player-1-C", "Player-1-D"

-- An officer (tools on) with a Barrow night of one run: me In (group 1),
-- Cat on the bench, Dan not placed.
local function setup(lk, extra)
	local SK, W = H.load()
	H.loadUI(SK)
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stone", BOB, { rank = "Officer", rankIndex = 1, class = "WARRIOR" })
	W.member("Cat Fern", CAT, { rank = "Member", rankIndex = 4, class = "PRIEST" })
	W.member("Dan Reed", DAN, { rank = "Member", rankIndex = 4, class = "MAGE" })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[W.player.guid] = true
	local board, now, me = SK.RaidBoard:Get(), W.now, W.player.guid
	local e = { id = BOB .. ":1", by = BOB, c = 1, raid = "barrow", at = now + 86400, u = now, lk = lk }
	for k, v in pairs(extra or {}) do e[k] = v end
	board.events[e.id] = e
	board.signups[e.id] = {}
	for _, g in ipairs({ me, CAT, DAN }) do board.signups[e.id][g] = { s = "y", r = "DPS", u = now } end
	board.places[e.id] = { [me] = { v = "i", u = now, by = BOB }, [CAT] = { v = "b", u = now, by = BOB } }
	board.slots[e.id] = { [me] = { n = 1, m = "", u = now, by = BOB } }
	SK.RaidsTab.selected = e.id
	SK.DB.settings.raidsView = "upcoming"
	SK.MainFrame:Open("raids")
	SK.RaidsTab:Refresh()
	return SK, W, e, board
end

-- Everything the raid's page says about In and Bench: figures and hovers.
local function said(RT)
	local figures, hovers = {}, {}
	RT.counts.SetStats = function(_, stats) for _, s in ipairs(stats) do figures[s.caption] = s.figure end end
	RT:Refresh()
	for _, r in ipairs(RT.lineup.items) do hovers[r.guid] = RT.RowStatus(r) end
	return figures, hovers
end

describe("v0.19.17 the Raids page", function()
	it("has no Raid column", function()
		local SK = setup()
		local keys, w = {}, 0
		for _, c in ipairs(SK.RaidsTab.INVITE_COLUMNS) do keys[#keys + 1], w = c.key, w + c.width end
		assert.same({ "n", "name", "status", "role", "rank", "signed" }, keys)
		assert.equal(SK.RaidsTab.RIGHT_W - SK.Theme.SPACE.m, w) -- the names got its room
	end)

	it("says nothing about In or Bench before the lock, for officers too", function()
		local SK, W, e = setup()
		local RT = SK.RaidsTab
		local figures, hovers = said(RT)
		assert.equal("3", figures.Coming)
		assert.is_nil(figures.In)
		assert.is_nil(figures.Bench)
		for _, text in pairs(hovers) do assert.equal("Signed up as DPS", text) end
		assert.equal(3, #RT.lineup.items)

		-- locked: In and Bench, on the figures and the hover
		SK.RaidGroups:SetLock(e.id, "barrow", 1, true)
		figures, hovers = said(RT)
		assert.equal("1", figures.In)
		assert.equal("1", figures.Bench)
		assert.equal("Signed up as DPS  ·  In", hovers[W.player.guid])
		assert.equal("Signed up as DPS  ·  Bench", hovers[CAT])
		assert.equal("Signed up as DPS", hovers[DAN])
		assert.equal(0, #SK.errors)
	end)

	it("officers still see and arrange everything on Groups before the lock", function()
		local SK, W, e = setup()
		local RT = SK.RaidsTab
		SK.DB.settings.raidsView = "groups"
		RT:Refresh()
		assert.equal(W.player.guid, RT.grpBoxes[1].slots[1].item.guid)
		assert.is_true(SK.RaidGroups:Move(e.id, DAN, { kind = "group", n = 1 }))
		assert.equal("i", SK.RaidBoard.PlaceOf(SK.RaidBoard:Get(), e.id, DAN))
	end)

	it("clicking a name opens their character and never places them", function()
		local SK, _, e, board = setup()
		local RT = SK.RaidsTab
		RT.lineup.opts.onClick({ guid = DAN }, "LeftButton")
		assert.is_nil(SK.RaidBoard.PlaceOf(board, e.id, DAN))
		assert.equal("character", SK.MainFrame.current)
	end)

	it("the copied line-up says In only once it's locked", function()
		local SK, _, e = setup()
		local RT, text = SK.RaidsTab, nil
		SK.DebugWindow.ShowText = function(_, _, t) text = t end
		RT:CopyLineUp()
		assert.is_nil(text:find("· In", 1, true), text)
		assert.is_nil(text:find("Bench", 1, true), text)
		SK.RaidGroups:SetLock(e.id, "barrow", 1, true)
		RT:CopyLineUp()
		assert.truthy(text:find("Pip Hocus · Signed up · In", 1, true), text)
	end)
end)
