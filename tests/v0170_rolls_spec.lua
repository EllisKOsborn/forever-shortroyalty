-- v0.17.0 (not released): roll-outs the officers' way (their "How I use
-- Gargul" document, 25 Nov; owner's answers 3 Dec): /roll = MS, /roll 99
-- = OS; MS + reserve, MS, OS + reserve, OS; points on MS rolls only; a
-- second roll shows as [2]; a roll timer; raid chat "Bob rolls 90 + 40 =
-- 130 (MS, SR)"; the rolls kept with the win (History, Copy); Alt-click.
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN, EVE = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E"
local DEATHBRINGER, SHARD = 17068, 17064

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	W.member("Eve Ning", EVE, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function raidTonight(SK, W)
	local board = SK.RaidBoard:Get()
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(board, e, W.now, function() return true end))
	return e.id
end

local function roll(g, n, max) return { guid = g, roll = n, min = 1, max = max or 100 } end

describe("v0.17.0 Reserves.Rank: MS and OS", function()
	local R, st
	before_each(function()
		local SK = setup()
		R = SK.Reserves
		assert.is_truthy(R:Adjust(CAT, DEATHBRINGER, 40, "seed"))
		assert.is_truthy(R:Adjust(DAN, DEATHBRINGER, 60, "seed"))
		st = R:State()
	end)

	it("the officers' order: MS + reserve, MS, OS + reserve, OS", function()
		local picks = { [CAT] = { [DEATHBRINGER] = true }, [DAN] = { [DEATHBRINGER] = true } }
		-- Dan reserved but rolls OS; Bob has no reserve and rolls MS; Eve OS no reserve.
		local rows = R.Rank(DEATHBRINGER, { roll(DAN, 99, 99), roll(BOB, 2), roll(EVE, 98, 99), roll(CAT, 1) }, picks, st)
		assert.same({ CAT, BOB, DAN, EVE }, { rows[1].guid, rows[2].guid, rows[3].guid, rows[4].guid })
		assert.same({ 1, 2, 3, 4 }, { rows[1].tier, rows[2].tier, rows[3].tier, rows[4].tier })
		assert.equal("MS", rows[1].spec)
		assert.equal("OS", rows[3].spec)
	end)

	it("points count on MS rolls only (owner, 3 Dec)", function()
		local picks = { [CAT] = { [DEATHBRINGER] = true }, [DAN] = { [DEATHBRINGER] = true } }
		local rows = R.Rank(DEATHBRINGER, { roll(CAT, 50), roll(DAN, 70, 99) }, picks, st)
		assert.equal(40, rows[1].bonus)
		assert.equal(90, rows[1].total)
		assert.equal(0, rows[2].bonus) -- 60 points, but an OS roll
		assert.equal(70, rows[2].total)
	end)

	it("two OS reservers: the higher roll wins, ties are marked", function()
		local picks = { [CAT] = { [DEATHBRINGER] = true }, [DAN] = { [DEATHBRINGER] = true } }
		local rows = R.Rank(DEATHBRINGER, { roll(CAT, 50, 99), roll(DAN, 50, 99) }, picks, st)
		assert.is_true(rows[1].tie)
		assert.is_true(rows[2].tie)
	end)

	it("a second roll and odd ranges don't count, and say why", function()
		local rows, ignored = R.Rank(SHARD, { roll(BOB, 10), roll(BOB, 99, 99), roll(BOB, 80), roll(DAN, 50, 50),
			{ guid = EVE, roll = 90, min = 1, max = 100, late = true } }, {}, st)
		assert.equal(1, #rows)
		assert.equal(10, rows[1].roll) -- the first roll counts (owner: OK)
		assert.equal(4, #ignored)
		assert.same({ "again", 2 }, { ignored[1].why, ignored[1].n })
		assert.same({ "again", 3 }, { ignored[2].why, ignored[2].n })
		assert.equal("odd", ignored[3].why)
		assert.equal("late", ignored[4].why)
	end)
end)

describe("v0.17.0 raid chat lines", function()
	local LN
	before_each(function() LN = setup().LootNight end)

	it("Name rolls 90 + 40 = 130 (MS, SR): the roll, the points, the total", function()
		assert.equal("Bob rolls 90 + 40 = 130 (MS, SR)",
			LN.RollText("Bob", { roll = 90, bonus = 40, total = 130, spec = "MS", reserved = true }))
		assert.equal("Dan rolls 85 + 0 = 85 (MS)", LN.RollText("Dan", { roll = 85, bonus = 0, total = 85, spec = "MS" }))
		assert.equal("Deathbringer goes to Dan (OS 85).",
			LN.AwardText("Deathbringer", "Dan", { roll = 85, bonus = 0, total = 85, spec = "OS" }))
		assert.equal("Eve rolls 70 + 0 = 70 (OS, SR)",
			LN.RollText("Eve", { roll = 70, bonus = 0, total = 70, spec = "OS", reserved = true }))
		assert.equal("Roll for Deathbringer: /roll for MS or /roll 99 for OS. 10 seconds.", LN.StartText("Deathbringer", 10))
		assert.equal("Deathbringer goes to Bob (MS 130: 90+40 SR).",
			LN.AwardText("Deathbringer", "Bob", { roll = 90, bonus = 40, total = 130, spec = "MS", reserved = true }))
	end)

	-- v0.19.2 (owner, 27 Dec, the game's own Need Roll lines: "Can we display
	-- it like this once the timer runs out?"): a line per roll, and only the
	-- rolls that decide the item.
	local function row(g, r, spec, reserved, bonus)
		return { guid = g, roll = r, bonus = bonus or 0, total = r + (bonus or 0), spec = spec, reserved = reserved or false }
	end
	local function results(rows, max) return LN.ResultMessages("[Orb]", rows, function(g) return g end, max) end

	it("a reserved item: only the reservers' rolls, a line each, best first", function()
		assert.same({ "SR Roll - 106 (86+20) for [Orb] by Bob", "SR Roll - 92 for [Orb] by Cat", "SR Roll - 45 (50-5) for [Orb] by Fay" },
			results({ row("Bob", 86, "MS", true, 20), row("Cat", 92, "MS", true), row("Fay", 50, "MS", true, -5),
				row("Dan", 97, "MS"), row("Eve", 99, "OS", true), row("Gil", 91, "OS") }))
	end)

	it("nobody reserved it: only the MS rolls", function()
		assert.same({ "MS Roll - 89 for [Orb] by Bob", "MS Roll - 9 for [Orb] by Dan" },
			results({ row("Bob", 89, "MS"), row("Dan", 9, "MS"), row("Gil", 91, "OS") }))
	end)

	it("the winner is always listed: no reserver rolled = MS rolls, no MS rolls = OS rolls", function()
		assert.same({ "OS Roll - 91 for [Orb] by Gil", "OS Roll - 12 for [Orb] by Hal" },
			results({ row("Gil", 91, "OS"), row("Hal", 12, "OS") }))
		assert.same({ "OS Roll - 70 (SR) for [Orb] by Eve" }, results({ row("Eve", 70, "OS", true), row("Gil", 91, "OS") }))
		assert.same({ "[Orb]: nobody rolled." }, results({}))
	end)

	it("ties say who re-rolls; top 10, then how many more", function()
		local a, b = row("Ann", 50, "MS"), row("Bob", 50, "MS")
		a.tie, b.tie = true, true
		assert.same({ "MS Roll - 50 for [Orb] by Ann", "MS Roll - 50 for [Orb] by Bob", "MS Roll - 9 for [Orb] by Cat",
			"Tie for [Orb]: Ann, Bob. Re-roll." }, results({ a, b, row("Cat", 9, "MS") }))
		local many = {}
		for n = 1, 14 do many[n] = row("P" .. n, 100 - n, "MS") end
		many[15] = row("Off", 99, "OS")
		local msgs = results(many)
		assert.equal(11, #msgs)
		assert.equal("MS Roll - 90 for [Orb] by P10", msgs[10])
		assert.equal("+4 more MS rolls for [Orb].", msgs[11])
		assert.equal("+1 more MS roll for [Orb].", results(many, 13)[14])
		-- Everyone tied: too many names for one chat message.
		local long = {}
		for n = 1, 20 do long[n] = row("Averylongname Withsurname" .. n, 50, "MS"); long[n].tie = true end
		msgs = results(long)
		assert.equal("Tie for [Orb]: re-roll.", msgs[#msgs])
		for _, m in ipairs(msgs) do assert.is_true(#m <= 255) end
	end)
end)

describe("v0.17.0 wins keep their rolls", function()
	local SK, W, R, LN
	before_each(function()
		SK, W = setup()
		R, LN = SK.Reserves, SK.LootNight
	end)

	it("WinRecord and the win entry; bad roll details are refused", function()
		local rows = { { guid = BOB, roll = 90, bonus = 40, total = 130, spec = "MS", reserved = true },
			{ guid = CAT, roll = 99, bonus = 0, total = 99, spec = "OS" } }
		local how = LN.WinRecord(BOB, rows, function(g) return g == BOB and "Bob|cffStout" or "Cat Nip" end)
		assert.same({ sp = "MS", ro = 90, bo = 40, rr = { { n = "BobcffStout", r = 90, b = 40, s = "MS" },
			{ n = "Cat Nip", r = 99, b = 0, s = "OS" } } }, how)
		local e = R:Won(BOB, DEATHBRINGER, nil, how)
		assert.is_truthy(e)
		assert.equal(90, e.ro)
		assert.equal(2, #e.rr)
		local now = W.now
		local base = { id = BOB .. ":" .. now, by = BOB, c = now, k = "w", g = CAT, i = SHARD }
		local function with(extra)
			local t = {}
			for k, v in pairs(base) do t[k] = v end
			for k, v in pairs(extra) do t[k] = v end
			return t
		end
		assert.is_true((R.ValidEntry(base, now))) -- v0.16 wins (no details) still fine
		assert.is_false((R.ValidEntry(with({ sp = "DE" }), now)))
		assert.is_false((R.ValidEntry(with({ ro = 101 }), now)))
		assert.is_false((R.ValidEntry(with({ rr = { { n = "|Hitem:1|h", r = 5, b = 0, s = "MS" } } }), now)))
		local many = {}
		for n = 1, 11 do many[n] = { n = "A", r = 5, b = 0, s = "MS" } end
		assert.is_false((R.ValidEntry(with({ rr = many }), now)))
		assert.is_false((R.ValidEntry(with({ rr = { [2] = { n = "A", r = 5, b = 0, s = "MS" } } }), now)))
	end)
end)

describe("v0.17.0 the Loot night page", function()
	local SK, W, R, LN, LT, id, sent
	before_each(function()
		SK, W = setup()
		R, LN = SK.Reserves, SK.LootNight
		H.loadUI(SK)
		LT = SK.LootTab
		id = raidTonight(SK, W)
		sent = {}
		_G.C_ChatInfo.SendChatMessage = function(text, kind) sent[#sent + 1] = { kind, text } end
		_G.UnitIsGroupLeader = function(u) return u == "player" end
		SK.DB.officer[ME] = true
		W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT },
			{ name = "Dan Dee", guid = DAN } }
		local ctx = { now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }
		assert(R.MergePick(R:Get(), { e = id, g = CAT, i = { DEATHBRINGER }, u = W.now }, ctx))
		assert.is_truthy(R:Adjust(CAT, DEATHBRINGER, 40, "seed"))
		SK.LootTab:Show("night")
		SK.MainFrame:Open("loot")
	end)
	after_each(function()
		_G.C_ChatInfo.SendChatMessage = nil
		_G.UnitIsGroupLeader = nil
	end)

	it("Start: raid warning + who reserved it; timer; Stop posts results; Award keeps the rolls", function()
		LN:AddItem(id, DEATHBRINGER)
		LT:Refresh()
		LT:StartStop()
		assert.same({ "RAID_WARNING", "Roll for [Deathbringer], reservers only: /roll for MS or /roll 99 for OS. 10 seconds." }, sent[1])
		assert.same({ "RAID", "[Deathbringer]: reserved by Cat Nip (40). Points count on MS rolls." }, sent[2])
		assert.equal(10, LN.TimeLeft(LT.night, W.now))
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 90 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Bob Stout rolls 95 (1-100)")
		W.fire("CHAT_MSG_SYSTEM", "Dan Dee rolls 99 (1-99)")
		W.fire("CHAT_MSG_SYSTEM", "Bob Stout rolls 3 (1-99)")
		W.advance(3)
		LT:Refresh()
		assert.equal("STOP (7 S)", LT.startBtn.label:GetText())
		LT:StartStop() -- Stop: ends the timer and posts the results
		assert.is_nil(LN.TimeLeft(LT.night, W.now))
		assert.same({ "RAID", "SR Roll - 130 (90+40) for [Deathbringer] by Cat Nip" }, sent[3])
		assert.equal(3, #sent) -- she reserved it: not Bob's MS or Dan's OS roll
		W.fire("CHAT_MSG_SYSTEM", "Eve Ning rolls 100 (1-100)") -- not in the raid: no GUID, not kept
		W.raid[5] = { name = "Eve Ning", guid = EVE }
		W.fire("CHAT_MSG_SYSTEM", "Eve Ning rolls 100 (1-100)") -- too late
		LT:Refresh()
		local items = LT.rollList.items
		assert.equal(CAT, items[1].guid)
		local extras = {}
		for _, r in ipairs(items) do if r.extra then extras[#extras + 1] = r.why end end
		assert.same({ "out", "out", "out", "out" }, extras) -- v0.19.12: she reserved it, they didn't
		assert.equal(CAT, LT.winner)
		LT:Award()
		assert.same({ "RAID", "[Deathbringer] goes to Cat Nip (MS 130: 90+40 SR)." }, sent[4])
		-- v0.18.49 (owner: "why doesn't it link the item"): the game's item
		-- link goes in the line when the game has it.
		local link = "|cffa335ee|Hitem:" .. DEATHBRINGER .. "::::::::60:::::|h[Deathbringer]|h|r"
		local was = SK.Compat.ItemLink
		SK.Compat.ItemLink = function() return link end
		LT:PostResults()
		assert.equal("SR Roll - 90 for " .. link .. " by Cat Nip", sent[#sent][2]) -- points reset by the win
		SK.Compat.ItemLink = was
		-- The win keeps the rolls: History "Loot", search and Copy.
		local rows = LT.HistoryRows(R:Get(), R:State(), ME, "loot")
		assert.equal(1, #rows)
		assert.equal("MS 90 + 40 = 130, SR", LT.WinHow(rows[1].e))
		assert.equal(1, #rows[1].e.rr)
		local nameOf = function(g) return SK.Identity:Name(g) end
		assert.equal(1, #LT.HistoryRows(R:Get(), R:State(), ME, "loot", "cat", function() return "Cat Nip" end, tostring))
		assert.equal(0, #LT.HistoryRows(R:Get(), R:State(), ME, "loot", "zzz", function() return "Cat Nip" end, tostring))
		local text = LT.LootText(rows, function() return "Cat Nip" end, function() return "Deathbringer" end, function() return "Onyxia" end)
		assert.truthy(text:find("\tOnyxia\tDeathbringer\tCat Nip\tMS 90 + 40 = 130, SR", 1, true))
		SK.DB.settings.lootView = "history"
		SK.DB.settings.lootHistory = "loot"
		LT:Refresh()
		LT:CopyLoot()
		assert.is_function(nameOf)
		assert.equal(0, #SK.errors)
	end)

	it("the timer running out ends the rolling; later rolls don't count", function()
		LN:AddItem(id, SHARD) -- nobody reserved it: everyone rolls (v0.19.12)
		SK.DB.settings.lootTimer = 5
		LT:StartStop()
		W.fire("CHAT_MSG_SYSTEM", "Bob Stout rolls 40 (1-100)")
		W.advance(6)
		assert.is_nil(LN.TimeLeft(LT.night, W.now))
		W.fire("CHAT_MSG_SYSTEM", "Cat Nip rolls 100 (1-100)")
		LT:Refresh()
		assert.equal(BOB, LT.rankRows[1].guid)
		assert.equal(1, #LT.rankRows)
		assert.equal(0, #SK.errors)
	end)

	it("chat lines are typed into the chat box when sending is off, blocked or locked down", function()
		LN:AddItem(id, DEATHBRINGER)
		SK.DB.settings.lootChatDirect = false
		LT:StartStop()
		assert.equal(0, #sent)
		assert.same({ "open", "/rw Roll for [Deathbringer], reservers only: /roll for MS or /roll 99 for OS. 10 seconds." }, W.chat[#W.chat])
		LT:Refresh()
		assert.equal("NEXT CHAT LINE (1)", LT.postBtn.label:GetText())
		LT:PostResults() -- the next queued line
		assert.same({ "open", "/ra [Deathbringer]: reserved by Cat Nip (40). Points count on MS rolls." }, W.chat[#W.chat])
		-- Allowed again, but the game blocked it once: typed in from then on.
		SK.DB.settings.lootChatDirect = true
		W.fire("ADDON_ACTION_BLOCKED", SK.ADDON_NAME, "C_ChatInfo.SendChatMessage()")
		assert.is_true(SK.Compat.chat.blocked)
		LT:PostResults()
		assert.equal(0, #sent)
		assert.truthy(W.chat[#W.chat][2]:find("^/ra %[Deathbringer%]: nobody who reserved it rolled"))
		SK.Compat.chat.blocked = false
		W.lockdown = true -- boss fight: never sent
		assert.is_false(SK.Compat.SendChat("hi", "RAID"))
		W.lockdown = nil
		assert.is_false(SK.Compat.SendChat("a|cffbad", "RAID") and false or SK.Compat.SendChat("line\nbreak", "RAID"))
	end)

	it("chat kinds: raid warning only for lead/assist; party; alone = printed", function()
		assert.same({ "RAID_WARNING", "/rw " }, { LT.ChatKind("raid", true, true) })
		assert.same({ "RAID", "/ra " }, { LT.ChatKind("raid", true, false) })
		assert.same({ "PARTY", "/p " }, { LT.ChatKind("party", true, true) })
		assert.is_nil(LT.ChatKind("none", false, true))
	end)

	it("Alt-click an item: officers on a raid night roll it out", function()
		local hooked
		_G.hooksecurefunc = function(name, fn) if name == "HandleModifiedItemClick" then hooked = fn end end
		_G.HandleModifiedItemClick = function() end
		local alt, shift = true, false
		_G.IsAltKeyDown = function() return alt end
		_G.IsShiftKeyDown = function() return shift end
		assert.is_true(SK.Compat.OnItemAltClick(function(i) LN:AltClick(i) end))
		SK.DB.settings.lootView = "reserves"
		hooked("|cffa335ee|Hitem:" .. SHARD .. "::::|h[Shard]|h|r")
		local night = LN:Night(id)
		assert.equal(SHARD, night.current)
		assert.is_true(SK.LootWindow.frame:IsShown()) -- v0.18.12
		assert.equal("reserves", SK.DB.settings.lootView)
		shift = true -- Shift+Alt: not ours
		hooked("|cffa335ee|Hitem:" .. DEATHBRINGER .. "::::|h[Deathbringer]|h|r")
		assert.equal(SHARD, night.current)
		shift = false
		SK.DB.officer[ME] = nil -- officer tools off: ignored
		assert.is_false(LN:AltClick(DEATHBRINGER))
		_G.hooksecurefunc, _G.HandleModifiedItemClick, _G.IsAltKeyDown = nil, nil, nil
		assert.equal(0, #SK.errors)
	end)
end)
