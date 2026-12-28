-- v0.19.8 (an officer's screenshot, 28 Dec, Normal window): "Heal…",
-- "25 Nov, 00:…", "Etay Summe…" and "Wed 30 Dec 20:…" cut off on the Raids
-- page. Words are measured with the real fonts and made GAME times wider:
-- in that screenshot "Healer" (38.6 px in the font file) didn't fit 42 px
-- and "25 Nov, 00:" with its dots did fit 80, so the game draws text about
-- 1.09-1.10 times as wide; 1.11 leaves a little to spare.
local H = require("tests.helpers.load")
local ttf = require("tests.helpers.ttf")
local GAME = 1.11
local DOT = 8 -- the online dot in front of a name (Theme.Dot)

local fonts = {
	hanken = ttf.load("Media/Fonts/HankenGrotesk-Regular.ttf"),
	inter = ttf.load("Media/Fonts/Inter-Regular.ttf"),
}

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 28, hour = 12 })
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	return SK, W
end

local function plain(t) return (t:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- How wide the words are in game, in the wider of the two body fonts.
local function wide(SK, text)
	local w = 0
	for name, width in pairs(fonts) do
		local size = name == "inter" and SK.Theme.INTER_SIZE[13] or 13
		w = math.max(w, width(plain(text), size) * GAME)
	end
	return w
end

local function column(columns, key)
	for _, c in ipairs(columns) do if c.key == key then return c end end
end

local function assertFits(SK, col, pad, text, extra)
	local need, room = wide(SK, text) + (extra or 0), col.width - 2 * pad
	assert.is_true(need <= room, string.format("%s: \"%s\" needs %.1f, has %d", col.key, plain(text), need, room))
end

-- A list cell that remembers its text, at its column's width.
local function cell(SK, col, pad)
	local fs = SK.Theme.Text(CreateFrame("Frame"), "body", "text")
	fs:SetWidth(col.width - 2 * pad)
	return fs
end

local WIDTHS = { "normal", "wide", "wider" }

describe("v0.19.8 the sign-up list's columns", function()
	local SK, RT
	before_each(function()
		SK = setup()
		RT = SK.RaidsTab
	end)
	after_each(function() SK.Theme.SetWidth("normal") end)

	local function shown(row, key)
		local col = column(RT.INVITE_COLUMNS, key)
		local fs = cell(SK, col, RT.INVITE_PAD)
		RT.SetLineUpCell(fs, row, col)
		return fs:GetText(), col
	end

	it("fits every role, status, place, rank and number", function()
		for _, width in ipairs(WIDTHS) do
			SK.Theme.SetWidth(width)
			for role in pairs(SK.Data.ROLE_NAMES) do
				local text, col = shown({ role = role }, "role")
				assertFits(SK, col, RT.INVITE_PAD, text)
			end
			for _, s in ipairs({ { "y", "Signed up" }, { "t", "Tentative" }, { "n", "Can't come" }, { "a", "Away" }, { "q", "No answer" } }) do
				local text, col = shown({ status = s[1], statusName = s[2] }, "status")
				assert.is_truthy(plain(text):find("%a"))
				assertFits(SK, col, RT.INVITE_PAD, text)
			end
			for _, place in ipairs({ "i", "b" }) do
				local text, col = shown({ place = place }, "place")
				assertFits(SK, col, RT.INVITE_PAD, text)
			end
			for tier = 1, 3 do
				local text, col = shown({ rankTier = tier }, "rank")
				assertFits(SK, col, RT.INVITE_PAD, text)
			end
			local text, col = shown({ lead = true, invite = { n = 25, picked = true } }, "rank")
			assert.equal("Officer", text)
			assertFits(SK, col, RT.INVITE_PAD, text)
			text, col = shown({ lead = true, invite = { n = 40, picked = true } }, "n")
			assertFits(SK, col, RT.INVITE_PAD, text)
		end
	end)

	it("reads Heal, Can't and No reply in the list", function()
		assert.equal("Heal", plain((shown({ role = "HEALER" }, "role"))))
		assert.equal("Tank", plain((shown({ role = "TANK" }, "role"))))
		assert.equal("DPS", plain((shown({ role = "DPS" }, "role"))))
		assert.equal("Can't", plain((shown({ status = "n", statusName = "Can't come" }, "status"))))
		assert.equal("No reply", plain((shown({ status = "q", statusName = "No answer" }, "status"))))
	end)

	it("says the short words in full on hover, and that they're away", function()
		assert.equal("Signed up as Healer  ·  In", RT.RowStatus({ status = "y", statusName = "Signed up", role = "HEALER", place = "i" }))
		assert.equal("Can't come", RT.RowStatus({ status = "n", statusName = "Can't come", role = "DPS" }))
		assert.equal("Tentative as Tank  ·  away that day", RT.RowStatus({ status = "t", statusName = "Tentative", role = "TANK", away = true }))
		assert.equal("Hasn't answered yet (Raider)", RT.RowStatus({ noAnswer = true, rank = "Raider" }))
	end)

	it("shows the sign-up day at Normal width, day and time in a wider window, every day of the year", function()
		local at = os.time({ year = 2026, month = 11, day = 25, hour = 0, min = 12 })
		assert.equal("25 Nov", plain((shown({ signedAt = at, signedExact = true }, "signed"))))
		for _, width in ipairs(WIDTHS) do
			SK.Theme.SetWidth(width)
			for d = 0, 364 do
				local text, col = shown({ signedAt = at + d * 86400 + 20 * 3600, signedExact = true }, "signed")
				assertFits(SK, col, RT.INVITE_PAD, text)
			end
		end
		SK.Theme.SetWidth("wide")
		assert.equal("25 Nov, 00:12", plain((shown({ signedAt = at, signedExact = true }, "signed"))))
	end)

	it("has room for a name like Etay Summermoon with the online dot", function()
		local col = column(RT.INVITE_COLUMNS, "name")
		assertFits(SK, col, RT.INVITE_PAD, " Etay Summermoon", DOT)
	end)

	-- The wording picked for a name, measured with the real font and the dot.
	local function name(row)
		local col = column(RT.INVITE_COLUMNS, "name")
		local fs = cell(SK, col, RT.INVITE_PAD)
		fs.GetUnboundedStringWidth = function(f)
			return wide(SK, f:GetText()) + (f:GetText():find("|T") and DOT or 0)
		end
		RT.SetLineUpCell(fs, row, col)
		local text = fs:GetText()
		return (plain(text):gsub("^ ", "")), fs:GetUnboundedStringWidth() <= fs:GetWidth(), text
	end

	it("shortens a name that doesn't fit to the surname's first letter (owner, 28 Dec)", function()
		assert.equal("Etay Summermoon", (name({ name = "Etay Summermoon", class = "WARLOCK", online = true })))
		local text, fits, raw = name({ name = "Mazhoka Plainstrider", class = "DRUID", online = true })
		assert.equal("Mazhoka P.", text)
		assert.is_true(fits)
		assert.is_truthy(raw:find("|T")) -- the online dot stays
		-- A wider window has the room.
		SK.Theme.SetWidth("wider")
		assert.equal("Mazhoka Plainstrider", (name({ name = "Mazhoka Plainstrider", class = "DRUID", online = true })))
	end)

	it("keeps \"2x\" and \"away\" beside a shortened name", function()
		local text, fits = name({ name = "Etay Summermoon", class = "WARLOCK", online = true, duplicateOf = "x", away = true })
		assert.equal("Etay S. 2x away", text)
		assert.is_true(fits)
		text, fits = name({ name = "Mazhoka Plainstrider", class = "DRUID", online = true, duplicateOf = "x", away = true })
		assert.equal("Mazhoka 2x away", text) -- both marks: the first name alone
		assert.is_true(fits)
	end)

	it("shortens any name: accents, one word, three words", function()
		assert.equal("Mazhoka P.", RT.ShortName("Mazhoka Plainstrider"))
		assert.equal("Åsa É.", RT.ShortName("Åsa Émeraude"))
		assert.equal("Pip", RT.ShortName("Pip"))
		assert.equal("Anna v.", RT.ShortName("Anna van Dyke"))
	end)

	it("keeps every header and the columns inside the list", function()
		for _, width in ipairs(WIDTHS) do
			SK.Theme.SetWidth(width)
			local total = 0
			for _, c in ipairs(RT.INVITE_COLUMNS) do
				total = total + c.width
				assert.is_true(fonts.hanken(c.title, 12) * GAME <= c.width - 2 * RT.INVITE_PAD, c.title)
			end
			assert.is_true(total <= RT.RIGHT_W - SK.Theme.SPACE.m, width) -- the scroll bar's room
			assert.is_true(RT.LEFT_W + RT.RIGHT_W < SK.Theme.SIZES.contentW, width)
		end
	end)
end)

describe("v0.19.8 the raid list's columns", function()
	local SK, W, RT
	before_each(function()
		SK, W = setup()
		RT = SK.RaidsTab
	end)
	after_each(function() SK.Theme.SetWidth("normal") end)

	it("fits every date and time, today, tomorrow and the biggest count", function()
		local when, signed = column(RT.EVENT_COLUMNS, "when"), column(RT.EVENT_COLUMNS, "signed")
		for d = 0, 364 do
			for _, hour in ipairs({ 0, 20 }) do
				assertFits(SK, when, RT.EVENT_PAD, SK.RaidBoard.ShortWhen(W.now + d * 86400 + hour * 3600, W.now))
			end
		end
		assertFits(SK, signed, RT.EVENT_PAD, RT.SignedCount(40, 40))
	end)

	it("keeps its columns clear of the scroll bar at every width", function()
		for _, width in ipairs(WIDTHS) do
			SK.Theme.SetWidth(width)
			local total = 0
			for _, c in ipairs(RT.EVENT_COLUMNS) do total = total + c.width end
			assert.is_true(total <= RT.LEFT_W - SK.Theme.SPACE.m, width)
		end
	end)

	-- The wording picked for a raid's cell, measured with the real font.
	local function words(keys, vo, mine)
		local ev = { rs = table.concat(keys, ","), raid = keys[1] }
		local r = { ev = ev, raidName = SK.RaidBoard.EventName(ev, true), vo = vo, mine = mine }
		local col = column(RT.EVENT_COLUMNS, "raid")
		local fs = cell(SK, col, RT.EVENT_PAD)
		fs.GetUnboundedStringWidth = function(f) return wide(SK, f:GetText()) end
		RT.SetEventCell(fs, r, col)
		return plain(fs:GetText()), col
	end

	it("one raid reads in full, voluntary and answered", function()
		for _, key in ipairs({ "barrow", "hyjal", "ony", "ubrs" }) do
			local text, col = words({ key }, true, "y")
			assert.equal(SK.RaidBoard.Raid(key).short .. " vol •", text)
			assertFits(SK, col, RT.EVENT_PAD, text)
		end
	end)

	it("a night with several raids reads \"Hyjal +1\" when both names don't fit", function()
		local text, col = words({ "hyjal", "ony" }, false, "y")
		assert.equal("Hyjal +1 •", text)
		assertFits(SK, col, RT.EVENT_PAD, text)
		-- The longest of all: my answer stays, "vol" is on the hover.
		text, col = words({ "barrow", "hyjal", "ony" }, true, "y")
		assert.equal("Barrow +2 •", text)
		assertFits(SK, col, RT.EVENT_PAD, text)
		SK.Theme.SetWidth("wider")
		assert.equal("Hyjal + Onyxia •", (words({ "hyjal", "ony" }, false, "y")))
	end)
end)

describe("v0.19.8 the page itself", function()
	it("opens without errors, both lists drawn with their own cell sides", function()
		local SK, W = setup()
		local e = SK.RaidBoard:Create({ "barrow" }, W.now + 2 * 86400)
		SK.RaidBoard:SignUp(e.id, "y", "HEALER")
		SK.DB.settings.raidsView = "upcoming"
		SK.MainFrame:Open("raids")
		SK.RaidsTab:Refresh()
		assert.equal(0, #SK.errors, tostring(SK.errors[1] and SK.errors[1].msg))
		local RT = SK.RaidsTab
		assert.equal(RT.EVENT_PAD, RT.events.opts.pad)
		assert.equal(RT.INVITE_PAD, RT.lineup.opts.pad)
	end)
end)
