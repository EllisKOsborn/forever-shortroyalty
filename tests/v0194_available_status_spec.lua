-- v0.19.4 (owner, 28 Dec: "it would be nice to see in the available list
-- who signed up and who clicked tentative"): then "It should show the status of
-- them in the available/bench"): each row on Groups -> Available and Bench
-- says the player's answer.
local H = require("tests.helpers.load")

local BOB, CAT, DOT = "Player-1-B", "Player-1-C", "Player-1-D"

describe("v0.19.4 Available and Bench say each answer", function()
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

	local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

	-- what each row of a list says, as "name / right-hand text"
	local function shown(list)
		local out = {}
		for i in ipairs(list.items) do
			local row = list.rows[i]
			out[i] = plain(row.cells[1]:GetText()) .. " / " .. plain(row.stat:GetText())
		end
		return out
	end

	it("Available says who signed up and who is tentative, signed up first", function()
		SK.MainFrame:Open("raids")
		assert.same({ "Cat Fern / H  Signed up", "Dot Moss / D  Signed up", "Bob Stone / T  Tentative" }, shown(RT.grpAvail))
		assert.equal(0, #SK.errors)
	end)

	it("the Bench says it too, also for someone who can't come any more", function()
		for _, g in ipairs({ BOB, CAT, DOT }) do B:SetPlace(e.id, g, "b") end
		B:Get().signups[e.id][DOT].s = "n"
		SK.MainFrame:Open("raids")
		RT.grpBench:SetHeight(200) -- the stub has no anchored heights
		RT.grpBench:Draw()
		assert.same({ "Cat Fern / H  Signed up", "Bob Stone / T  Tentative", "Dot Moss / D  Can't come" }, shown(RT.grpBench))
		assert.same({}, shown(RT.grpAvail))
	end)

	it("players who are In without a group come first and say so", function()
		B:SetPlace(e.id, BOB, "i")
		SK.MainFrame:Open("raids")
		assert.equal("Bob Stone / T  No group", shown(RT.grpAvail)[1])
		assert.equal(3, #RT.grpAvail.items)
	end)

	it("keeps the late and away marks", function()
		assert.equal("H  Signed up late", plain(RT.SideText({ role = "HEALER", status = "y", mark = "l" })))
		assert.equal("D  Tentative away", plain(RT.SideText({ role = "DPS", status = "t", away = true })))
		assert.equal("?  Signed up", plain(RT.SideText({ status = "y" })))
	end)

	it("clicking and dragging a name still works", function()
		SK.MainFrame:Open("raids")
		local row = RT.grpAvail.rows[1]
		row:GetScript("OnDragStart")(row)
		assert.equal(CAT, RT.carry.guid)
		RT:DropOn({ kind = "group", n = 1 })
		assert.equal(1, (RG.SlotOf(B:Get(), e.id, CAT)))
		assert.equal(0, #SK.errors)
	end)

	it("the group titles and the hint are short enough for the page", function()
		assert.equal("Run 2 · Grp 1", RT.GroupTitle(3, { runs = 2, per = 2 }))
		assert.equal("Group 3", RT.GroupTitle(3, { runs = 1, per = 8 }))
		assert.is_true(#RT.GroupsHint(true) * 7 <= SK.Theme.SIZES.contentW)
	end)
end)
