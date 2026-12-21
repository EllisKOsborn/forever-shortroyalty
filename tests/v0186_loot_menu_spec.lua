-- v0.18.6 (an officer, 7 Dec, UBRS: clicked an item in the loot window,
-- got the game's "Master Looter / Assign Loot / Request Roll" popup, chose
-- Request Roll: everyone got the game's Need/Greed roll and nothing came
-- through Short Royalty). The popup now has "Roll with Short Royalty".
local H = require("tests.helpers.load")

local ME
local BOB, CAT = "Player-1-B", "Player-1-C"
local DEATHBRINGER = 17068
local LINK = "|cffa335ee|Hitem:" .. DEATHBRINGER .. "::::::::60:::::|h[Deathbringer]|h|r"

local function setup(rank)
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, rank or { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	return SK, W
end

local function raidTonight(SK, W)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

-- The game's menu, as far as we use it: Menu.ModifyMenu(tag, fn) and a
-- root description with CreateDivider / CreateButton.
local function fakeMenu()
	local m = { callbacks = {} }
	_G.Menu = { ModifyMenu = function(tag, fn) m.callbacks[tag] = fn; return {} end }
	function m.open(link)
		_G.LootFrame = { selectedItemLink = link, selectedSlot = 2 }
		local root = { items = {} }
		function root:CreateDivider() self.items[#self.items + 1] = { divider = true } end
		function root:CreateButton(text, onClick)
			local b = { text = text, onClick = onClick, enabled = true }
			function b:SetEnabled(v) self.enabled = v end
			function b:SetTooltip(fn) self.tip = fn end
			self.items[#self.items + 1] = b
			return b
		end
		m.callbacks.MENU_GROUP_LOOT(nil, root)
		return root.items
	end
	return m
end

describe("v0.18.6 the game's master-loot popup", function()
	after_each(function()
		_G.Menu, _G.LootFrame, _G.C_ChatInfo.SendChatMessage, _G.UnitIsGroupLeader = nil, nil, nil, nil
	end)

	it("pure: which entry to show", function()
		local SK = setup()
		local LN = SK.LootNight
		assert.is_nil(LN.MenuEntry(false, { id = "x" }, false))
		local e = LN.MenuEntry(true, nil, false)
		assert.is_true(e.disabled)
		assert.equal("No raid or group tonight", e.title)
		assert.is_true(LN.MenuEntry(true, { id = "x" }, true).disabled)
		e = LN.MenuEntry(true, { id = "x" }, false)
		assert.is_nil(e.disabled)
		assert.equal("Roll with Short Royalty", e.text)
		assert.truthy(e.tip:find("Request Roll", 1, true))
	end)

	it("the entry starts the roll on Loot night: raid chat, the raiders' window, the window opens", function()
		local SK, W = setup()
		local m = fakeMenu()
		local id = raidTonight(SK, W)
		local sent = {}
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		_G.UnitIsGroupLeader = function(u) return u == "player" end
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		SK.LootNight:OnLogin()
		assert.is_true(SK.Compat.lootMenuHooked)
		-- Officer rank without /sr officer: the entry still shows and turns the tools on.
		assert.is_nil(SK.DB.officer[ME])
		local items = m.open(LINK)
		assert.is_true(items[1].divider)
		local b = items[2]
		assert.equal("Roll with Short Royalty", b.text)
		assert.is_true(b.enabled)
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		b.onClick()
		assert.is_true(SK.DB.officer[ME])
		local night = SK.LootNight:Night(id)
		assert.equal(DEATHBRINGER, night.current)
		assert.is_truthy(SK.LootNight.TimeLeft(night, W.now))
		assert.truthy(sent[1] and sent[1][2]:find("^Roll for %[Deathbringer%]"))
		-- v0.18.12: in the loot window, not the main window.
		assert.is_true(SK.LootWindow.frame:IsShown())
		assert.is_falsy(SK.MainFrame.frame and SK.MainFrame.frame:IsShown())
		-- While it runs, the entry is greyed out (a second item would stop it).
		items = m.open(LINK)
		assert.is_false(items[2].enabled)
		assert.equal(0, #SK.errors)
	end)

	it("no raid tonight: greyed out with the reason; a member master looting gets only Take all", function()
		local SK, W = setup()
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		local m = fakeMenu()
		SK.LootNight:OnLogin()
		local items = m.open(LINK)
		assert.is_false(items[2].enabled)
		local SK2, W2 = setup({ rank = "Member", rankIndex = 4 })
		W2.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		m = fakeMenu()
		SK2.LootNight:OnLogin()
		-- v0.18.25: the popup only opens for the master looter, so Take all
		-- shows for any rank; the roll entry stays officers only.
		items = m.open(LINK)
		assert.equal(2, #items)
		assert.equal("Take all to my bags", items[2].text)
		assert.equal("not an officer or raid leader rank", SK2.LootNight.menuLast.roll)
		-- No item link (money, a secret value): Take all still, no error.
		items = m.open(nil)
		assert.equal("Take all to my bags", items[2].text)
		assert.equal("none", SK2.Compat.lootMenu.link)
		assert.equal(0, #SK.errors + #SK2.errors)
	end)

	it("without the game's menu system it reports not hooked", function()
		local SK = setup()
		_G.Menu = nil
		assert.is_false(SK.Compat.OnMasterLootMenu(function() end))
	end)
end)

-- v0.18.7 (7 Dec, UBRS with master loot: "They alt click the item and
-- nothing happens"): Alt-click no longer fails without a word.
describe("v0.18.7 Alt-click says why it wasn't taken", function()
	local saved
	before_each(function() saved = _G.C_PartyInfo end)
	after_each(function() _G.C_PartyInfo = saved end)
	local function masterLooter(on)
		_G.C_PartyInfo = setmetatable({ GetLootMethod = function() return on and 2 or 0, 0, nil end }, { __index = saved })
	end
	local function printed(W, text)
		for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
		return false
	end

	it("pure: the reasons, and silence for members' own bags", function()
		local SK = setup()
		local LN = SK.LootNight
		assert.is_nil(LN.AltClickWhy(false, false, true, false))
		assert.truthy(LN.AltClickWhy(false, false, true, true):find("Only officers", 1, true))
		assert.truthy(LN.AltClickWhy(true, false, true, false):find("/sr officer", 1, true))
		assert.truthy(LN.AltClickWhy(true, true, false, false):find("No raid or dungeon group", 1, true))
		assert.is_nil(LN.AltClickWhy(true, true, true, false))
	end)

	-- v0.18.10: not master looter = not ours: nothing taken, nothing said.
	it("officer tools off: quiet unless master looter; as master looter they switch on and it works", function()
		local SK, W = setup()
		local LN = SK.LootNight
		local id = raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		masterLooter(false)
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.is_false(printed(W, "/sr officer"))
		masterLooter(true)
		assert.is_true(LN:AltClick(DEATHBRINGER, true))
		assert.is_true(SK.DB.officer[ME])
		assert.equal(DEATHBRINGER, LN:Night(id).current)
		assert.is_nil(LN.lastAltWhy)
		assert.is_true(SK.LootWindow.frame:IsShown())
		assert.equal(0, #SK.errors)
	end)

	it("no raid or group for now: says to make one (once every few seconds, not on every click)", function()
		local SK, W = setup()
		local LN = SK.LootNight
		SK.DB.officer[ME] = true
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		masterLooter(true)
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		local n = #W.prints
		assert.is_true(printed(W, "No raid or dungeon group"))
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.equal(n, #W.prints)
		-- A raid starting later today (within 3 hours) counts.
		local board = SK.RaidBoard:Get()
		local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 2 * 3600, u = W.now }
		assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
		assert.is_true(LN:AltClick(DEATHBRINGER, true))
	end)

	it("a member: quiet in their bags; told who can run it when master looter", function()
		local SK, W = setup({ rank = "Member", rankIndex = 4 })
		local LN = SK.LootNight
		raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		masterLooter(false)
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.is_false(printed(W, "Loot night"))
		masterLooter(true)
		assert.is_false(LN:AltClick(DEATHBRINGER, true))
		assert.is_true(printed(W, "Only officers and raid leaders"))
		assert.is_nil(SK.DB.officer[ME])
	end)
end)

-- v0.18.7 (7 Dec, an officer's screenshot: "The start isn't there?"): the
-- Loot night page was still on Hand out, which hides Start.
describe("v0.18.7 Alt-click always shows Start", function()
	local saved
	before_each(function() saved = _G.C_PartyInfo end)
	after_each(function() _G.C_PartyInfo = saved end)
	it("leaves Hand out / End of night for the roll view; their buttons say Back to rolls", function()
		local SK, W = setup()
		local LT, LN = SK.LootTab, SK.LootNight
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Cat Nip", guid = CAT } }
		_G.C_PartyInfo = setmetatable({ GetLootMethod = function() return 2, 0, nil end }, { __index = saved })
		LT:Show("night")
		LT.giveMode = true
		LT:Refresh()
		assert.is_false(LT.startBtn:IsShown())
		assert.equal("BACK TO ROLLS", LT.handBtn.label:GetText())
		assert.is_true(LN:AltClick(DEATHBRINGER, true))
		assert.is_false(LT.giveMode)
		assert.is_true(LT.startBtn:IsShown())
		assert.equal("HAND OUT", LT.handBtn.label:GetText())
		LT.endMode = true
		LT:Refresh()
		assert.equal("BACK TO ROLLS", LT.endBtn.label:GetText())
		assert.is_false(LT.startBtn:IsShown())
		assert.is_true(LN:AltClick(DEATHBRINGER, true))
		assert.is_true(LT.startBtn:IsShown())
		assert.equal("END OF NIGHT", LT.endBtn.label:GetText())
		assert.equal(0, #SK.errors)
	end)
end)

-- v0.18.7 (officer's screenshot, 7 Dec: the raid check's names ran into its
-- heading and button, the rules line into Start): every line fits its room.
describe("v0.18.7 Loot night words fit", function()
	it("the raid check and the item line keep to their space with long names", function()
		local SK, W = setup()
		local LT, LN, Wg = SK.LootTab, SK.LootNight, SK.Widgets
		SK.DB.officer[ME] = true
		local id = raidTonight(SK, W)
		local raid, ctx = {}, { now = W.now, raidExists = SK.Reserves.RaidExists, canWrite = function() return true end }
		for n = 1, 9 do
			local g = "Player-1-R" .. n
			W.member("Longername Surnamington" .. n, g, { rank = "Member", rankIndex = 4 })
			if n <= 5 then raid[#raid + 1] = { name = "Longername Surnamington" .. n, guid = g }
			else assert(SK.Reserves.MergePick(SK.Reserves:Get(), { e = id, g = g, i = { DEATHBRINGER }, u = W.now }, ctx)) end
		end
		SK.Identity:ReadRoster()
		W.raid = raid
		LT:Show("night")
		LN:AddItem(id, DEATHBRINGER)
		LT:Refresh()
		-- Each line of the raid check, wrapped at the column's width, fits its height.
		local room, lines = LT.check:GetWidth(), 0
		local probe = UIParent:CreateFontString()
		for part in (LT.check:GetText() .. "\n"):gmatch("(.-)\n") do
			probe:SetText(part)
			lines = lines + math.max(1, math.ceil(Wg.TextWidth(probe) / room))
		end
		local lineH = math.ceil(SK.Theme.SIZE.body * 1.25)
		assert.is_true(lines * lineH <= LT.check:GetHeight(), lines .. " lines in " .. LT.check:GetHeight() .. " px")
		assert.truthy(LT.check:GetText():find(", %+%d"), LT.check:GetText()) -- not every name fits: "+N"
		assert.equal(5, #LT.checkFull[2][2]) -- hover lists them all
		assert.equal("nobody", LT.FitNames({}, 100, string.len))
		assert.equal("Ann, Bob", LT.FitNames({ "Ann", "Bob" }, 100, string.len))
		assert.equal("Ann, +2", LT.FitNames({ "Ann", "Bob", "Cat" }, 9, string.len))
		assert.equal("+1", LT.FitNames({ "Annabelle" }, 3, string.len))
		assert.equal("Reserved by 4", LT.curSub:GetText())
		assert.is_true(Wg.TextWidth(LT.curSub) <= LT.NIGHT_RIGHT_W)
		assert.equal(0, #SK.errors)
	end)
end)

-- v0.18.7 (owner: "Only some people are getting the pop up to roll, not
-- everyone"): Loot night lists who can't get it.
describe("v0.18.7 who gets no roll pop-up", function()
	it("pure: no addon seen, or older than v0.17.0; me and dev builds are fine", function()
		local SK = setup()
		local LT = SK.LootTab
		local v = { A = "0.18.6", B = "0.16.8", D = "dev", E = "v0.17.0" }
		local out = LT.NoRollWindow({ { guid = "ME" }, { guid = "A" }, { guid = "B", name = "Bee" }, { guid = "C" }, { guid = "D" },
			{ guid = "E" } }, function(g) return v[g] end, "ME")
		assert.equal(2, #out)
		assert.same({ "B", "has 0.16.8" }, { out[1].guid, out[1].why })
		assert.same({ "C", "no addon seen" }, { out[2].guid, out[2].why })
	end)

	it("the raid check names them; hover says why", function()
		local SK, W = setup()
		local LT, LN = SK.LootTab, SK.LootNight
		SK.DB.officer[ME] = true
		raidTonight(SK, W)
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT } }
		SK.Identity:Member(BOB).addon = "0.18.6"
		SK.Identity:Member(CAT).addon = "0.16.8"
		LT:Show("night")
		LN:AddItem(LN.Tonight(SK.RaidBoard:Get(), W.now).id, DEATHBRINGER)
		LT:Refresh()
		local text = LT.check:GetText()
		assert.truthy(text:find("No roll pop-up", 1, true))
		text = text:sub((text:find("No roll pop-up", 1, true)))
		assert.truthy(text:find("Cat Nip", 1, true), text .. " / " .. tostring(LT.checkFull[3][2][1]))
		assert.is_falsy(text:find("Bob Stout", 1, true))
		assert.same({ "Cat Nip (has 0.16.8)" }, LT.checkFull[3][2])
		assert.equal(0, #SK.errors)
	end)
end)
