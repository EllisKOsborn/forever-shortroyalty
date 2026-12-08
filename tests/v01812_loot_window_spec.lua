-- v0.18.12 (owner, 8 Dec): "Now if we could just get the loot awarding
-- tools in its separate window I am happy. Doesn't need to be a separate
-- addon, just a separate window."
local H = require("tests.helpers.load")

local ME
local CAT = "Player-1-C"
local DEATHBRINGER = 17068

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	return SK, W
end

local function raidTonight(SK, W)
	local e = { id = ME .. ":" .. W.now, by = ME, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(SK.RaidBoard:Get(), e, W.now, function() return true end))
	return e.id
end

describe("v0.18.12 the loot window", function()
	it("is as wide as a page and as tall as the Loot page's content was", function()
		local SK = setup()
		local S, SP = SK.Theme.SIZES, SK.Theme.SPACE
		local w, h, body = SK.LootWindow.Size()
		assert.equal(S.contentW + SP.l * 2, w)
		assert.equal(S.window[2] - S.pageHead - SP.xs - SP.l - S.subTabs - SP.m, body)
		assert.equal(SK.LootWindow.HEAD + body + SP.l, h)
	end)

	it("shrinks to fit a small screen, never above the chosen scale", function()
		local LW = setup().LootWindow
		assert.equal(1, LW.FitScale(1, 776, 542, 1920, 1080))
		assert.equal(0.8, LW.FitScale(0.8, 776, 542, 1920, 1080))
		assert.is_true(LW.FitScale(1, 776, 542, 700, 500) < 1)
		assert.equal(0.5, LW.FitScale(1, 776, 542, 100, 100))
	end)

	it("officers: the Loot night tab opens it; the main window stays where it was", function()
		local SK, W = setup()
		local LT = SK.LootTab
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		SK.DB.settings.lootView = "points"
		SK.MainFrame:Open("loot")
		assert.is_falsy(SK.LootWindow.frame)
		LT.views.tabs[4]:GetScript("OnClick")(LT.views.tabs[4])
		assert.is_true(SK.LootWindow.frame:IsShown())
		assert.equal("points", SK.DB.settings.lootView)
		assert.is_true(LT.ptsPage:IsShown())
		-- Loot night lives in the window: drops, Start, the roll list.
		SK.LootNight:AddItem(LT.night.e, DEATHBRINGER)
		LT:Refresh()
		assert.is_true(LT.startBtn:IsShown())
		assert.is_false(LT.startBtn.disabled == true)
		assert.equal(SK.LootWindow.frame.body, LT.nightPage)
		-- An old saved "night" reads as Reserves on the page.
		SK.DB.settings.lootView = "night"
		assert.equal("reserves", LT.View(true))
		assert.equal(0, #SK.errors)
	end)

	it("works with the main window closed; Loot page button opens it; Esc list; close", function()
		local SK, W = setup()
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		assert.is_true(SK.LootWindow:Open())
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		local f = SK.LootWindow.frame
		local found = false
		for _, n in ipairs(_G.UISpecialFrames) do if n == SK.LootWindow.FRAME_NAME then found = true end end
		assert.is_true(found)
		f.page:GetScript("OnClick")(f.page)
		assert.is_true(SK.MainFrame.frame:IsShown())
		assert.equal("loot", SK.MainFrame.current)
		SK.LootWindow:Close()
		assert.is_false(f:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("/sr lm toggles it; members are told it's for officers; /sr reset centres it", function()
		local SK, W = setup()
		SK.Commands.Run("lm")
		assert.is_falsy(SK.LootWindow.frame)
		local said = false
		for _, p in ipairs(W.prints) do if tostring(p):find("/sr officer", 1, true) then said = true end end
		assert.is_true(said)
		SK.DB.officer[ME] = true
		SK.Commands.Run("lm")
		assert.is_true(SK.LootWindow.frame:IsShown())
		SK.DB.settings.lootWindow = { point = "TOPLEFT", relPoint = "TOPLEFT", x = 10, y = -10 }
		SK.Commands.Run("reset")
		assert.is_nil(SK.DB.settings.lootWindow)
		SK.Commands.Run("lm")
		assert.is_false(SK.LootWindow.frame:IsShown())
		assert.equal(0, #SK.errors)
	end)
end)
