-- v0.19.4 (owner, 28 Dec: "it would be nice to see in the available list
-- who signed up and who clicked tentative"): Groups -> Available has a
-- heading per answer.
local H = require("tests.helpers.load")

local BOB, CAT, DOT = "Player-1-B", "Player-1-C", "Player-1-D"

describe("v0.19.4 Available: signed up and tentative", function()
	local SK, W, B, RG, RT, e
	before_each(function()
		SK, W = H.load()
		W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
		W.member("Bob Stone", BOB, { class = "WARRIOR" })
		W.member("Cat Fern", CAT, { class = "PRIEST" })
		W.member("Dot Moss", DOT, { class = "MAGE" })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		H.loadUI(SK)
		B, RG, RT = SK.RaidBoard, SK.RaidGroups, SK.RaidsTab
		e = B:Create("barrow", W.now + 3600)
		B:Get().signups[e.id] = {
			[BOB] = { s = "t", r = "TANK", u = W.now },
			[CAT] = { s = "y", r = "HEALER", u = W.now },
			[DOT] = { s = "y", r = "DPS", u = W.now },
		}
		SK.DB.officer[W.player.guid] = true
		SK.DB.settings.raidsView = "groups"
	end)

	-- the list as short words: headings as text, players as names
	local function shown()
		local out = {}
		for _, r in ipairs(RT.grpAvail.items) do out[#out + 1] = r.section and r.text or r.name end
		return out
	end

	it("puts signed-up players first and tentative ones under their own heading", function()
		SK.MainFrame:Open("raids")
		assert.same({ "Signed up (2)", "Cat Fern", "Dot Moss", "Tentative (1)", "Bob Stone" }, shown())
		assert.equal(0, #SK.errors)
	end)

	it("leaves out a heading with nobody under it, and is empty with everyone placed", function()
		B:Get().signups[e.id][BOB] = nil
		SK.MainFrame:Open("raids")
		assert.same({ "Signed up (2)", "Cat Fern", "Dot Moss" }, shown())
		RG:Move(e.id, CAT, { kind = "group", n = 1 })
		RG:Move(e.id, DOT, { kind = "group", n = 1 })
		RT:Refresh()
		assert.same({}, shown())
	end)

	it("keeps players who are In without a group apart, at the top", function()
		B:SetPlace(e.id, BOB, "i")
		SK.MainFrame:Open("raids")
		assert.same({ "In, no group yet (1)", "Bob Stone", "Signed up (2)", "Cat Fern", "Dot Moss" }, shown())
	end)

	it("a heading can't be picked up, marked or opened, but a name can be put down on it", function()
		SK.MainFrame:Open("raids")
		RG:Move(e.id, CAT, { kind = "group", n = 1 })
		RT:Refresh()
		local head = RT.grpAvail.items[1]
		assert.is_true(head.section)
		local click = RT.grpAvail.opts.onClick
		click(head, "LeftButton")
		assert.is_nil(RT.carry)
		click(head, "RightButton")
		RT.grpAvail.opts.onEnter(RT.grpAvail.rows[1], head)
		local row = RT.grpAvail.rows[1]
		row.item = head
		row:GetScript("OnDragStart")(row)
		assert.is_nil(RT.carry)
		RT:StartCarry({ guid = CAT, name = "Cat Fern" }, false)
		click(head, "LeftButton")
		assert.is_nil(RT.carry)
		assert.is_nil(B.PlaceOf(B:Get(), e.id, CAT))
		-- a member's click on a heading opens nobody
		SK.DB.officer[W.player.guid] = nil
		click(head, "LeftButton")
		click(head, "RightButton")
		assert.equal(0, #SK.errors)
	end)

	it("the group titles and the hint are short enough for the page", function()
		assert.equal("Run 2 · Grp 1", RT.GroupTitle(3, { runs = 2, per = 2 }))
		assert.equal("Group 3", RT.GroupTitle(3, { runs = 1, per = 8 }))
		assert.is_true(#RT.GroupsHint(true) * 7 <= SK.Theme.SIZES.contentW)
	end)
end)
