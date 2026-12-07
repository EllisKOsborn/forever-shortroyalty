-- v0.18.5 (owner, 7 Dec, a screenshot of the reserve reminder: "the text
-- is all cramped and cut off. fix that - should never happen on any window
-- or pop-up."). The test stub measures text by length (W.STUB_CHAR_W per
-- letter), so these fail whenever a pop-up would cut its words.
local H = require("tests.helpers.load")

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 7, hour = 12 })
	W.member("Pip", W.player.guid, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	return SK, W
end

-- Every word fits: on one line inside the room it has, or wrapped with the
-- box tall enough for the lines; and the box never goes past S.popupMax.
local function assertFits(SK, f, label)
	local Wg, S = SK.Widgets, SK.Theme.SIZES
	assert.is_truthy(f.fitW, label .. " was never fitted")
	assert.is_true(f.fitW <= S.popupMax, label .. " wider than popupMax")
	for _, key in ipairs({ "title", "text" }) do
		local fs = f[key]
		local room = fs:GetWidth()
		local need = Wg.TextWidth(fs)
		if not f.fitWrap then
			assert.is_true(need <= room, string.format("%s %s cut: needs %d, has %d", label, key, need, room))
		else
			assert.is_true(f.fitH >= Wg.TextHeight(fs, room), label .. " " .. key .. " taller than the box")
		end
	end
end

describe("v0.18.5 pop-ups fit their words", function()
	it("the reserve reminder grows for a long raid name and keeps every word", function()
		local SK = setup()
		local Rem, S = SK.ReserveReminder, SK.Theme.SIZES
		local f = Rem:Build()
		Rem:ShowBox({ kind = "day", ev = { id = "x" }, title = "Raid today: Upper Blackrock Spire, 20:00",
			text = "Nothing reserved yet." })
		assertFits(SK, f, "reserve reminder")
		assert.is_false(f.fitWrap)
		assert.is_true(f.fitW > S.reminderBox[1]) -- it used to stay 400 px and cut the title
		-- A short title keeps the usual size.
		Rem:SetWords({ title = "Onyxia's Lair, Fri 20:00", text = "Signed up, nothing reserved yet." })
		assertFits(SK, f, "reserve reminder")
		assert.is_false(f.fitWrap)
		assert.is_true(f.fitW < S.reminderBox[1] + 20) -- about the usual size
		assert.equal(S.reminderBox[2], f.fitH)
		Rem:SetWords({ title = "Ony, Fri", text = "Signed up." })
		assert.equal(S.reminderBox[1], f.fitW) -- never smaller than the usual box
	end)

	it("words longer than the widest box wrap onto more lines and the box grows taller", function()
		local SK = setup()
		local Rem, S = SK.ReserveReminder, SK.Theme.SIZES
		local f = Rem:Build()
		Rem:ShowBox({ kind = "login", ev = { id = "x" }, title = string.rep("Upper Blackrock Spire and Onyxia's Lair, ", 4),
			text = string.rep("Signed up, nothing reserved yet. ", 6) })
		assertFits(SK, f, "reserve reminder")
		assert.is_true(f.fitWrap)
		assert.equal(S.popupMax, f.fitW)
		assert.is_true(f.fitH > S.reminderBox[2])
	end)

	it("the sign-up reminder, the flight box and the roll window fit long words too", function()
		local SK, W = setup()
		local SR, Flight, Bar = SK.SignupReminder, SK.FlightWords, SK.RollBar
		SR:ShowBox({ ev = { id = "x" }, title = "Sign up: Upper Blackrock Spire, Thursday 11 December 20:00",
			text = "12 raiders have answered. Answer now so officers can plan the groups." })
		assertFits(SK, SR.box, "sign-up reminder")
		Flight:ShowBox({ text = "Today's word is waiting: six tries, the guild's leaderboard and your streak." })
		assertFits(SK, Flight.box, "flight box")
		Bar:ShowBar({ e = "x", i = 22342, at = W.now, d = 30 })
		assertFits(SK, Bar.box, "roll window")
		assert.equal(0, #SK.errors)
	end)

	it("a button without a set width fits new words; one with a set width keeps it", function()
		local SK = setup()
		local Wg = SK.Widgets
		local b = Wg.Button(UIParent, "Go", nil, 24)
		local short = b:GetWidth()
		b:SetText("Reserve loot 2 of 2 for Upper Blackrock Spire")
		assert.is_true(b:GetWidth() > short)
		assert.is_true(b:GetWidth() >= Wg.TextWidth(b.label))
		b:SetWidth(90)
		b:SetText("Something much longer than ninety pixels")
		assert.equal(90, b:GetWidth())
	end)

	it("/sr debug lists texts the game cut short, but not list cells cut on purpose", function()
		local SK = setup()
		local Wg = SK.Widgets
		local function fs(text, cut, mayCut)
			return { GetText = function() return text end, IsTruncated = function() return cut end,
				IsVisible = function() return true end, mayCut = mayCut }
		end
		local child = { IsVisible = function() return true end,
			GetRegions = function() return fs("Raid today: Upper Blackrock…", true) end,
			GetChildren = function() end }
		local root = { IsVisible = function() return true end,
			GetRegions = function() return fs("fits", false), fs("A long roster name", true, true) end,
			GetChildren = function() return child end }
		assert.same({ "Cut-off text: none seen (pages and pop-ups opened this session)" }, SK.Commands.CutLines())
		assert.is_true(Wg.ScanCut(root, "loot"))
		assert.equal(1, Wg.cutCount)
		local lines = SK.Commands.CutLines()
		assert.equal(2, #lines)
		assert.truthy(lines[2]:find("on loot: Raid today", 1, true))
		-- A broken frame never errors.
		assert.is_true(Wg.ScanCut({ GetRegions = function() error("boom") end }, "x") == false)
	end)
end)
