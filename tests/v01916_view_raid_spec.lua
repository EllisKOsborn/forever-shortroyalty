-- v0.19.16 (a guildmate's request via the owner, 30 Dec): "if we get pop-ups
-- for 'sign up to X raid' there should be a button to take them to that
-- event".
local H = require("tests.helpers.load")

local BOB = "Player-1-B"
local DAY = 86400

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 30, hour = 15 })
	W.member("Pip", W.player.guid, { rank = "Raider", rankIndex = 4 })
	W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true -- a closed box is gone at once
	return SK, W
end

local function raid(SK, c, at, key)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. c, by = BOB, c = c, raid = key or "ony", at = at, u = c }
	board.events[e.id] = e
	return e
end

local function press(b) b:GetScript("OnClick")(b) end

describe("v0.19.16 View raid on the sign-up reminder", function()
	it("opens the window on the raid the box is about, and closes the box", function()
		local SK, W = setup()
		local SR, RT, Main = SK.SignupReminder, SK.RaidsTab, SK.MainFrame
		local a = raid(SK, 1, W.now + 2 * DAY)
		local b = raid(SK, 2, W.now + 5 * DAY, "hyjal")
		SR.ready = true
		SR:Check("login")
		SR:Answer("t") -- the first raid: the box moves on to the second
		assert.equal(b.id, SR.raidID)
		SK.DB.settings.raidsView = "calendar"
		RT.selected = a.id
		assert.is_false(Main.frame ~= nil and Main.frame:IsShown() == true) -- the window is closed

		press(SR.box.view)

		assert.is_true(Main.frame:IsShown())
		assert.equal("raids", Main.current)
		assert.equal("upcoming", SK.DB.settings.raidsView)
		assert.equal(b.id, RT.selected)
		assert.is_false(SR.box:IsShown()) -- it would lie over the page
		-- Looking isn't answering.
		assert.is_nil(SK.RaidBoard.SignupOf(SK.RaidBoard:Get(), b.id, W.player.guid))
		assert.equal(0, #SK.errors)
	end)

	it("has room for the words beside all four buttons", function()
		local SK, W = setup()
		local SR = SK.SignupReminder
		raid(SK, 1, W.now + 2 * DAY, "barrow")
		raid(SK, 2, W.now + 5 * DAY, "hyjal")
		SR.ready = true
		SR:Check("login")
		local f = SR.box
		assert.equal("VIEW RAID", f.view.label:GetText())
		local used = f.close:GetWidth() + f.view:GetWidth()
		for _, b in ipairs(f.buttons) do used = used + b:GetWidth() end
		local room = f:GetWidth() - used
		assert.is_true(f.title:GetWidth() < room)
		assert.is_true(f.text:GetWidth() < room)
		assert.is_true(f.fitWrap or SK.Widgets.TextWidth(f.text) <= f.text:GetWidth())
		assert.is_true(f:GetWidth() <= SK.Theme.SIZES.popupMax)
	end)
end)
