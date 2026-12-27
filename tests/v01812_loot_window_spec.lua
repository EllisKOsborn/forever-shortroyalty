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

-- v0.18.13 (owner, 8 Dec, Gargul screenshot): "The re-roll button could be
-- removed, honestly all that's needed is start and stop (start triggers a
-- reroll if I click it after the rolling is done), post results should
-- come automatically", Clear like Gargul's, "always have up on my screen".
describe("v0.18.13 the loot window, Gargul's way", function()
	local sent
	local function ready()
		local SK, W = setup()
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		sent = {}
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		assert.is_true(SK.LootNight:AltClick(DEATHBRINGER))
		SK.DB.settings.lootTimer = 10
		return SK, W, SK.LootWindow.frame
	end
	after_each(function() _G.C_ChatInfo.SendChatMessage = nil end)

	local function said(pattern)
		for _, s in ipairs(sent) do if s[2]:find(pattern) then return true end end
		return false
	end

	it("Start's words: Start, Stop (n s), Re-roll once it's over", function()
		local LT = setup().LootTab
		assert.equal("Start", LT.StartLabel(nil, false))
		assert.equal("Stop (8 s)", LT.StartLabel(7.2, false))
		assert.equal("Re-roll", LT.StartLabel(nil, true))
		assert.is_false(LT.RollDone(nil))
		assert.is_false(LT.RollDone({ current = 1, timer = { i = 1 } }))
		assert.is_false(LT.RollDone({ current = 2, timer = { i = 1, stopped = true } }))
		assert.is_true(LT.RollDone({ current = 1, timer = { i = 1, stopped = true } }))
	end)

	it("no Post results or Re-roll buttons; Start, Clear, Award, Disenchant, Close", function()
		local _, _, f = ready()
		assert.is_nil(rawget(f, "post"))
		assert.is_nil(rawget(f, "reroll"))
		assert.is_truthy(rawget(f, "clear"))
		assert.is_truthy(rawget(f, "close"))
		assert.is_false(f.next:IsShown()) -- only while a chat line waits
	end)

	it("the results go to raid chat by themselves when the timer runs out", function()
		local SK, W, f = ready()
		f.start:GetScript("OnClick")(f.start)
		assert.equal(2, #sent) -- the raid warning and who reserved it
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 70 (1-100)")
		W.advance(11)
		assert.equal(3, #sent)
		assert.truthy(said("Roll %- 70 for %[Deathbringer%] by Cat Nip"))
		assert.equal("RE-ROLL", f.start.label:GetText())
		assert.truthy(f.status:GetText():find("time's up", 1, true))
		-- Stop posts them on the press, and not a second time when the timer would have run out.
		f.start:GetScript("OnClick")(f.start) -- Re-roll
		W.advance(2)
		f.start:GetScript("OnClick")(f.start) -- Stop
		local n = #sent
		assert.truthy(sent[n][2]:find("nobody rolled", 1, true))
		W.advance(20)
		assert.equal(n, #sent)
		assert.equal(0, #SK.errors)
	end)

	it("Start after the roll is over rolls again: the old rolls are gone", function()
		local SK, W, f = ready()
		local LT, LN = SK.LootTab, SK.LootNight
		f.start:GetScript("OnClick")(f.start)
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 70 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 70 (1-100)")
		W.advance(11)
		SK.LootWindow:Refresh()
		assert.equal(2, #f.list.items)
		f.start:GetScript("OnClick")(f.start)
		assert.is_truthy(LN.TimeLeft(LT.night, W.now))
		SK.LootWindow:Refresh()
		assert.equal(0, #f.list.items)
		assert.truthy(sent[#sent - 1][2]:find("^Roll for %[Deathbringer%]"))
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 30 (1-100)")
		SK.LootWindow:Refresh()
		assert.equal(1, #f.list.items)
		assert.equal(ME, LT.winner)
		assert.equal(0, #SK.errors)
	end)

	it("Clear stops the roll and forgets the item and its rolls", function()
		local SK, W, f = ready()
		local LT, LN = SK.LootTab, SK.LootNight
		f.start:GetScript("OnClick")(f.start)
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 70 (1-100)")
		f.clear:GetScript("OnClick")(f.clear)
		assert.is_nil(LT.night.current)
		assert.is_nil(LT.winner)
		assert.is_nil(LN.TimeLeft(LT.night, W.now))
		assert.equal(0, #f.list.items)
		assert.is_true(f.start.disabled)
		assert.is_true(f.clear.disabled)
		W.advance(20)
		assert.equal(2, #sent) -- nothing posted for a cleared roll
		assert.equal(0, #SK.errors)
	end)

	it("Award ends a running roll, posts the winner and opens the trade (item in my bags)", function()
		local SK, W, f = ready()
		local LT, LN = SK.LootTab, SK.LootNight
		f.start:GetScript("OnClick")(f.start)
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 70 (1-100)")
		SK.LootWindow:Refresh()
		f.award:GetScript("OnClick")(f.award)
		assert.is_nil(LN.TimeLeft(LT.night, W.now))
		assert.truthy(said("^%[Deathbringer%] goes to Cat Nip"))
		local n = #sent
		W.advance(20)
		assert.equal(n, #sent) -- no results after the award
		assert.equal(0, #SK.errors)
	end)

	it("automatic lines the game refuses wait for Next line; one press sends them all", function()
		local SK, W, f = ready()
		f.start:GetScript("OnClick")(f.start)
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 70 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 40 (1-100)")
		SK.Compat.chat.autoBlocked = true
		local opened = #W.chat
		W.advance(11)
		assert.equal(2, #sent)
		assert.equal(opened, #W.chat)
		SK.LootWindow:Refresh()
		assert.is_true(f.next:IsShown())
		assert.equal("NEXT LINE (2)", f.next.label:GetText())
		f.next:GetScript("OnClick")(f.next)
		assert.equal(4, #sent) -- a button press: the game takes these
		assert.same({ "RAID", "MS Roll - 70 for [Deathbringer] by Pip" }, sent[3])
		assert.same({ "RAID", "MS Roll - 40 for [Deathbringer] by Cat Nip" }, sent[4])
		assert.equal(opened, #W.chat)
		SK.LootWindow:Refresh()
		assert.is_false(f.next:IsShown())
		local told = false
		for _, p in ipairs(W.prints) do if tostring(p):find("press Next line", 1, true) then told = true end end
		assert.is_true(told)
		SK.Compat.chat.autoBlocked = false
	end)

	it("Loot off while lines wait: they're forgotten, also once loot is back on", function()
		local SK, W, f = ready()
		f.start:GetScript("OnClick")(f.start)
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 70 (1-100)")
		SK.Compat.chat.autoBlocked = true
		W.advance(11)
		SK.LootMaster:SetOff(true)
		SK.LootMaster:SetOff(false)
		SK.LootTab:NextLine()
		assert.equal(2, #sent)
		SK.Compat.chat.autoBlocked = false
	end)

	it("refused on the press too: typed into the chat box, a line per press", function()
		local SK, W, f = ready()
		f.start:GetScript("OnClick")(f.start)
		W.fire("CHAT_MSG_SYSTEM", "Pip rolls 70 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 40 (1-100)")
		SK.Compat.chat.blocked = true
		W.advance(11)
		f.next:GetScript("OnClick")(f.next)
		assert.same({ "open", "/ra MS Roll - 70 for [Deathbringer] by Pip" }, W.chat[#W.chat])
		f.next:GetScript("OnClick")(f.next)
		assert.same({ "open", "/ra MS Roll - 40 for [Deathbringer] by Cat Nip" }, W.chat[#W.chat])
		assert.equal(2, #sent)
		SK.LootWindow:Refresh()
		assert.is_false(f.next:IsShown())
		SK.Compat.chat.blocked = false
	end)

	it("it opens again after a reload if it was open; not once you close it", function()
		local SK, W, f = ready()
		assert.is_true(SK.DB.settings.lootWindowOpen)
		-- Reload: the window frame is gone; OnLogin opens it again.
		f:Hide()
		SK.DB.settings.lootWindowOpen = true
		SK.LootWindow:OnLogin()
		W.advance(SK.LootWindow.REOPEN_DELAY + 1)
		assert.is_true(f:IsShown())
		SK.LootWindow:Close()
		W.advance(1)
		assert.is_false(f:IsShown())
		assert.is_nil(SK.DB.settings.lootWindowOpen)
		SK.LootWindow:OnLogin()
		W.advance(SK.LootWindow.REOPEN_DELAY + 1)
		assert.is_false(f:IsShown())
		-- Esc hides it (OnHide): closed by you too.
		SK.LootWindow:Open()
		f:Hide(); f:GetScript("OnHide")(f)
		assert.is_nil(SK.DB.settings.lootWindowOpen)
		-- Logging out with it open keeps it for next time.
		SK.LootWindow:Open()
		W.fire("PLAYER_LOGOUT")
		f:Hide(); f:GetScript("OnHide")(f)
		assert.is_true(SK.DB.settings.lootWindowOpen)
		SK.LootWindow.loggingOut = nil
		assert.equal(0, #SK.errors)
	end)
end)
