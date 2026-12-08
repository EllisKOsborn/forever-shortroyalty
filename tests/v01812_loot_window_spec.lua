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
	it("is small: 340 wide, fits a 6-roll list, shrinks to fit the screen", function()
		local SK = setup()
		local LW = SK.LootWindow
		local w, h, inner = LW.Size()
		assert.equal(340, w)
		assert.is_true(h <= 420)
		assert.equal(w - SK.Theme.SPACE.m * 2, inner)
		local sum = 0
		for _, c in ipairs(LW.COLUMNS) do sum = sum + c.width end
		assert.is_true(sum <= inner)
		assert.equal(1, LW.FitScale(1, w, h, 1920, 1080))
		assert.equal(0.8, LW.FitScale(0.8, w, h, 1920, 1080))
		assert.equal(0.5, LW.FitScale(1, w, h, 100, 100))
	end)

	it("status line: no raid, no item, waiting, time's up", function()
		local LW = setup().LootWindow
		assert.truthy(LW.StatusText({}):find("No raid tonight", 1, true))
		assert.truthy(LW.StatusText({ night = {} }):find("Alt-click", 1, true))
		assert.equal("Reserved by 2  ·  waiting for Bob, Cat", LW.StatusText({ night = {}, cur = 1,
			reservers = { {}, {} }, rows = {}, waiting = { "Bob", "Cat" } }))
		assert.equal("Nobody reserved it", LW.StatusText({ night = {}, cur = 1, reservers = {}, rows = {}, waiting = {} }))
		assert.truthy(LW.StatusText({ night = {}, cur = 1, reservers = {}, rows = {}, waiting = {}, timeUp = true })
			:find("time's up", 1, true))
	end)

	it("Alt-click opens it alone; Start, pick a roll, Award; Full view opens Loot night on the Loot page", function()
		local SK, W = setup()
		local LT, LN = SK.LootTab, SK.LootNight
		SK.DB.officer[ME] = true
		local id = raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		assert.is_true(LN:AltClick(DEATHBRINGER))
		local f = SK.LootWindow.frame
		assert.is_true(f:IsShown())
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		assert.equal(DEATHBRINGER, LT.night.current)
		assert.is_false(f.start.disabled)
		f.start:GetScript("OnClick")(f.start)
		assert.is_truthy(LN.TimeLeft(LN:Night(id), W.now))
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 70 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 20 (1-100)")
		SK.LootWindow:Refresh()
		assert.equal(2, #f.list.items)
		assert.equal(CAT, LT.winner)
		assert.equal("AWARD TO CAT NIP", f.award.label:GetText())
		f.list.opts.onClick(f.list.items[2])
		assert.equal(ME, LT.winner)
		f.list.opts.onClick(f.list.items[1])
		f.award:GetScript("OnClick")(f.award)
		assert.is_truthy(LN:Night(id).won[CAT])
		-- Full view: the main window on Loot night (the small window stays).
		f.full:GetScript("OnClick")(f.full)
		assert.is_true(SK.MainFrame.frame:IsShown())
		assert.equal("loot", SK.MainFrame.current)
		assert.equal("night", SK.DB.settings.lootView)
		assert.is_true(LT.nightPage:IsShown())
		assert.is_true(f:IsShown())
		-- Hand out goes straight to the Hand out list.
		f.hand:GetScript("OnClick")(f.hand)
		assert.is_true(LT.giveMode)
		local found = false
		for _, n in ipairs(_G.UISpecialFrames) do if n == SK.LootWindow.FRAME_NAME then found = true end end
		assert.is_true(found)
		SK.LootWindow:Close()
		assert.is_false(f:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("Disenchant asks who, from the small window, then sends it there", function()
		local SK, W = setup()
		local LT, LN = SK.LootTab, SK.LootNight
		SK.DB.officer[ME] = true
		local id = raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		assert.is_true(LN:AltClick(DEATHBRINGER))
		local f = SK.LootWindow.frame
		f.de:GetScript("OnClick")(f.de)
		assert.is_true(f.dePick:IsShown())
		f.dePick.items[1].onClick()
		local night = LN:Night(id)
		assert.is_truthy(night.de)
		assert.equal("de", night.give[#night.give].k)
		assert.equal(0, #SK.errors)
		assert.is_truthy(LT.night)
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
