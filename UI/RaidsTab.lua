-- Raids page (v0.8.0). Everyone: upcoming guild raids, who's coming, and
-- Sign up / Tentative / Can't come with a role. Officers and raid leaders
-- who typed /sr officer also make raids on the Calendar (v0.14.0: the New
-- raid tab is gone), Cancel and Attendance (shared
-- between officers; v0.8.1: no spreadsheet, it all stays in the addon). The rules live in Core/RaidBoard.lua and
-- Core/Attendance.lua.
local _, SK = ...

local RT = SK:NewModule("RaidsTab")
local Theme, W, Compat = SK.Theme, SK.Widgets, SK.Compat
local Board, Att = SK.RaidBoard, SK.Attendance
local S, SP = Theme.SIZES, Theme.SPACE

RT.VIEWS = { { "upcoming", "Raids" }, { "groups", "Groups" }, { "assign", "Assignments" }, { "calendar", "Calendar" },
	{ "attendance", "Attendance" } }
RT.OFFICER_VIEWS = { attendance = true }
-- v0.19.8 (an officer's screenshot, Normal window: "Heal…", "25 Nov, 00:…",
-- "Wed 30 Dec 20:…"): the Raids view's widths are measured from the real
-- fonts, 11 % wider (the game draws text about 10 % wider than the font file
-- says); tests/v0198_raid_columns_spec.lua checks every word. The gap is
-- small because the left list already keeps its scroll bar's room free.
RT.LEFT_W = 276
RT.GAP = SP.xs
RT.RIGHT_W = S.contentW - RT.LEFT_W - RT.GAP
RT.ATT_LEFT_W = 270
RT.ATT_RIGHT_W = S.contentW - RT.ATT_LEFT_W - RT.GAP
RT.DAYS = { { 30, "30 days" }, { 60, "60 days" }, { 90, "90 days" }, { 0, "All" } }

RT.EVENT_PAD = SP.xs
RT.EVENT_COLUMNS = {
	{ key = "when", title = "When", width = 129, sort = function(a, b) return a.at < b.at end },
	{ key = "raid", title = "Raid", width = 88 },
	-- v0.18.16 (owner's screenshot: "signed is cut off"): room for "40/40".
	{ key = "signed", title = "Signed", width = RT.LEFT_W - 129 - 88 - SP.m, align = "RIGHT" },
}
-- v0.18.14 (owner: "add date and time a person signed to a raid", then
-- "we don't need ilvl or attune in this part, also only need role not
-- spec", "move the rank to be in that view instead of mouseover"): Name,
-- Status, Raid, Role, Rank, Signed. Item level and attunement stay in the
-- readiness line above.
-- v0.19.0 (the officers' document): the sign-ups numbered in invite order
-- (Core/InviteOrder.lua); v0.19.4 (owner): for everyone, not only officers.
-- Narrower cell sides (INVITE_PAD), so the number fits and every word still
-- reads in full.
RT.INVITE_PAD = SP.xs
local function inviteRank(r) return r.invite and r.invite.n or 999 end
RT.INVITE_COLUMNS = {
	{ key = "n", title = "#", width = 26, align = "RIGHT", sort = function(a, b) return inviteRank(a) < inviteRank(b) end },
	{ key = "name", title = "Name", width = RT.RIGHT_W - 26 - 73 - 49 - 41 - 63 - 56 - SP.m,
		sort = function(a, b) return a.name:lower() < b.name:lower() end },
	{ key = "status", title = "Status", width = 73, sort = function(a, b) return a.statusName < b.statusName end },
	{ key = "place", title = "Raid", width = 49, sort = function(a, b) return (a.place or "z") > (b.place or "z") end },
	{ key = "role", title = "Role", width = 41, sort = function(a, b) return (a.role or "") > (b.role or "") end },
	{ key = "rank", title = "Rank", width = 63, sort = function(a, b)
		local ta, tb = SK.InviteOrder.Tier(a), SK.InviteOrder.Tier(b)
		if ta ~= tb then return ta < tb end
		return (a.signedAt or math.huge) < (b.signedAt or math.huge)
	end },
	{ key = "signed", title = "Signed", width = 56,
		sort = function(a, b) return (a.signedAt or math.huge) < (b.signedAt or math.huge) end },
}
-- The Rank column: the picking tier (Board.RankTier), not the rank's own name.
RT.TIER_SHORT = { "Raider", "Trial", "Member" }
RT.TIER_TONE = { "text", "dim", "faint" }
-- v0.19.8: the list's short words; the hover says them in full.
RT.ROLE_SHORT = { HEALER = "Heal" }
RT.STATUS_SHORT = { n = "Can't", q = "No reply" }
-- When they signed up, in the list: "4 Dec", and in a wider window
-- (RT.signedTime) "4 Dec, 19:42".
function RT.SignedDay(at, time)
	return at and (tonumber(date("%d", at)) .. date(time and " %b, %H:%M" or " %b", at)) or nil
end
-- v0.18.46 (owner, 21 Dec: "why does it say 20 ppl for BD … when we had to
-- take 2 pugs?"): "Came" was signed up and online at the start; it's now
-- called Online, and Group = who was in the raid group (pugs included).
-- v0.19.8: the attendance lists' widths are measured like the Raids view's
-- (tests/v0198_raid_columns_spec.lua); tight cell sides give names the room.
RT.ATT_PAD, RT.PLAYER_PAD = SP.xs, SP.s
RT.RECORD_COLUMNS = {
	{ key = "date", title = "Date", width = 56 },
	{ key = "raid", title = "Raid", width = RT.ATT_LEFT_W - 56 - 51 - 50 - SP.m },
	{ key = "online", title = "Online", width = 51, align = "RIGHT" },
	{ key = "group", title = "Group", width = 50, align = "RIGHT" },
}
-- v0.14.0: "Changed" = when they moved from Signed up to Tentative or
-- Can't come (v0.8.0 group records show minutes in the group there).
-- v0.18.46: Group = in the raid group (yes), on the Bench, online but not
-- in it (no), or not seen (–); it took the Bench column's place (click
-- still ticks Bench) so every word fits. Order: –, no, Bench, yes.
function RT.GroupRank(r) return r.inGroup and 3 or r.bench and 2 or r.inGroup == false and 1 or 0 end
RT.PEOPLE_COLUMNS = {
	{ key = "name", title = "Name", width = RT.ATT_RIGHT_W - 81 - 91 - 48 - 98 - SP.m,
		sort = function(a, b) return a.name:lower() < b.name:lower() end },
	{ key = "signed", title = "Signed up", width = 81 },
	{ key = "result", title = "Result", width = 91 },
	{ key = "group", title = "Group", width = 48, align = "CENTER",
		sort = function(a, b) return RT.GroupRank(a) < RT.GroupRank(b) end },
	{ key = "mins", title = "Changed", width = 98, align = "RIGHT",
		sort = function(a, b) return (a.changed or a.inS) < (b.changed or b.inS) end },
}
local function pctSort(a, b) return (a.pct or -1) < (b.pct or -1) end
local function by(k) return function(a, b) return (a[k] or 0) < (b[k] or 0) end end
-- v0.18.45 (owner, 20 Dec: "how can someone have signed for 3 raids …
-- turned up to 1, but not have another reason in the other columns?"):
-- Tentative and Can't come have their own columns, so On time + Late +
-- No-show + Tentative + Can't come = Raids on every row. Each header fits
-- with its sort arrow; the name gets the rest (v0.19.8).
RT.TOTAL_COLUMNS = {
	{ key = "name", title = "Name", width = 0, sort = function(a, b) return a.name:lower() < b.name:lower() end },
	{ key = "raids", title = "Raids", width = 46, align = "RIGHT", sort = by("raids") },
	{ key = "full", title = "On time", width = 61, align = "RIGHT", sort = by("full") },
	{ key = "late", title = "Late", width = 40, align = "RIGHT", sort = by("late") },
	{ key = "missed", title = "No-show", width = 66, align = "RIGHT", sort = by("missed") },
	{ key = "maybe", title = "Tentative", width = 71, align = "RIGHT", sort = by("maybe") },
	{ key = "declined", title = "Can't come", width = 81, align = "RIGHT", sort = by("declined") },
	{ key = "bench", title = "Bench", width = 51, align = "RIGHT", sort = by("bench") },
	{ key = "changed", title = "Changed", width = 67, align = "RIGHT", sort = by("changed") },
	{ key = "late24", title = "<24h", width = 43, align = "RIGHT", sort = by("changedLate") },
	{ key = "pct", title = "Attended", width = 69, align = "RIGHT", sort = pctSort },
}
-- The name takes what's left of the page.
RT.TOTAL_COLUMNS[1].width = Theme.BASE_CONTENT_W - SP.m
	- 46 - 61 - 40 - 66 - 71 - 81 - 51 - 67 - 43 - 69

-- v0.19.0 (the officers' document: "a table of all players' attendance …
-- both in the last two months and of all time"): one row per player, their
-- alts folded in, out of every counted raid.
local function rateSort(k)
	return function(a, b)
		local x, y = a[k], b[k]
		if (x.pct or -1) ~= (y.pct or -1) then return (x.pct or -1) < (y.pct or -1) end
		return x.attended < y.attended
	end
end
RT.PLAYER_COLUMNS = {
	{ key = "name", title = "Name", width = 170, sort = function(a, b) return a.name:lower() < b.name:lower() end },
	{ key = "rank", title = "Rank", width = 130, sort = by("rankIndex") },
	{ key = "recent", title = "Last 2 months", width = 140, align = "RIGHT", sort = rateSort("recent") },
	{ key = "all", title = "All time", width = 140, align = "RIGHT", sort = rateSort("all") },
	-- Step 2: the rank change it means; lates and no-shows moved to the tooltip.
	{ key = "next", title = "Next step", width = Theme.BASE_CONTENT_W - SP.m - 170 - 130 - 140 - 140, align = "RIGHT",
		sort = function(a, b) return RT.STEP_ORDER[a.promo and a.promo.next or ""] < RT.STEP_ORDER[b.promo and b.promo.next or ""] end },
}
RT.STEP_ORDER = { promote = 1, demote = 2, [""] = 3 }

local STATUS_TONE = { y = "good", t = "text", n = "faint", a = "bad", q = "spark" }
-- Short names in the list; the full ones are in the tooltip and the spreadsheet.
RT.RESULT_SHORT = { full = "On time", late = "Late / part", missed = "Didn't attend", declined = "Can't come" }
local RESULT_TONE = { full = "good", late = "spark", missed = "bad", maybe = "dim", declined = "faint" }

---------------------------------------------------------------------------
-- Pure helpers (tested)
---------------------------------------------------------------------------
-- v0.16.8: can I change the selected raid or dungeon group (officers, or
-- the dungeon group's maker)?
function RT.Manage()
	local board = Board:Get()
	return Board.ManageView(board and RT.selected and board.events[RT.selected] or nil)
end

-- Which page tab to show: officer tabs fall back to Raids for everyone else.
function RT.View(officer)
	local v = SK.DB.settings.raidsView
	if v == "new" then return "calendar" end -- v0.14.0: raids are made on the Calendar
	if RT.OFFICER_VIEWS[v] and not officer then return "upcoming" end
	if v ~= "attendance" and v ~= "calendar" and v ~= "groups" and v ~= "assign" then return "upcoming" end
	return v
end

---------------------------------------------------------------------------
-- Calendar (v0.10.2): a month grid, weeks from Monday, raids on their days
-- (cancelled ones left out). Pure apart from the clock; tested.
---------------------------------------------------------------------------
RT.CAL_PER_DAY = 3 -- raids shown in a day; more says "+N more"
RT.WEEKDAYS = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }

-- { title = "December 2026", cells = 42 x { at (local noon), day, inMonth,
-- today, past, raids = { { id, at, text, mine, place } } } }.
-- v0.11.0: mine = my absences, guild = for how many are away each day.
function RT.MonthGrid(year, month, board, now, me, mine, guild)
	local first = time({ year = year, month = month, day = 1, hour = 12 })
	local t = date("*t", first)
	local back = (t.wday + 5) % 7 -- days since Monday
	local byDay = {}
	for _, e in pairs(board and board.events or {}) do
		if not e.x then
			local k = date("%Y-%m-%d", e.at)
			byDay[k] = byDay[k] or {}
			table.insert(byDay[k], e)
		end
	end
	local todayKey = date("%Y-%m-%d", now)
	local todayStart = Board.DayStart(now, 0)
	local players = guild and SK.Absences.Players(guild) -- v0.16.2: count players, not characters
	local cells = {}
	for i = 1, 42 do
		local at = time({ year = year, month = month, day = 1 - back + (i - 1), hour = 12 })
		local d = date("*t", at)
		local key = date("%Y-%m-%d", at)
		local raids = {}
		local list = byDay[key] or {}
		table.sort(list, function(a, b) return a.at < b.at end)
		for _, e in ipairs(list) do
			local su = Board.SignupOf(board, e.id, me)
			raids[#raids + 1] = { id = e.id, at = e.at, text = date("%H:%M", e.at) .. " " .. Board.EventName(e, true),
				mine = su and su.s or nil, place = SK.RaidGroups.SeenPlace(board, e, me or ""), vo = Board.IsVoluntary(e),
				moved = Board.MovedText(e) }
		end
		cells[i] = { at = at, day = d.day, inMonth = d.month == month, today = key == todayKey,
			past = at < todayStart, raids = raids, away = SK.Absences.IsAway(mine, at),
			awayCount = guild and at >= todayStart and #SK.Absences.AwayOn(guild, at, players) or 0 }
	end
	return { title = date("%B %Y", first), cells = cells }
end

-- The month shown, moved by delta months.
function RT.ShiftMonth(year, month, delta)
	local m = month + delta
	return year + math.floor((m - 1) / 12), (m - 1) % 12 + 1
end

-- Rows for the left list of raids.
function RT.EventRows(board, now, me)
	local rows = {}
	for _, e in ipairs(Board.Upcoming(board, now)) do
		local mine = Board.SignupOf(board, e.id, me)
		rows[#rows + 1] = { id = e.id, at = e.at, when = Board.ShortWhen(e.at, now), raidName = Board.EventName(e, true),
			size = Board.EventSize(e), counts = Board.Counts(board, e.id, SK.DBM:Guild()), mine = mine and mine.s, ev = e,
			vo = Board.IsVoluntary(e) }
	end
	return rows
end

-- v0.18.16: a raid row's hover lines (its full name, when, the counts),
-- so a name cut off in a narrow window can still be read. Pure.
function RT.EventTipLines(r)
	local c = r.counts or {}
	local lines = { Board.EventName(r.ev), Board.When(r.at) }
	-- v0.18.37: and where it was before it moved.
	if r.ev and r.ev.mv then lines[#lines + 1] = "Moved from " .. Board.When(r.ev.mv) end
	local n = (c.y or 0) .. " signed up" .. (r.size and (" for " .. r.size .. " places") or "")
	if (c.t or 0) > 0 then n = n .. ", " .. c.t .. " tentative" end
	if (c.n or 0) > 0 then n = n .. ", " .. c.n .. " can't come" end
	lines[#lines + 1] = n
	-- v0.18.21: voluntary or mandatory.
	if r.ev then lines[#lines + 1] = Board.IsVoluntary(r.ev) and Board.VOLUNTARY_TEXT or Board.MANDATORY_TEXT end
	if r.ev and Board.ReservesOff(r.ev) then lines[#lines + 1] = "Soft reserves off (rolls only)" end
	return lines
end

-- "You: Signed up as Healer  ·  You're in" / "You haven't answered yet".
-- place = "i" | "b" | nil (v0.10.0: officers' pick, shown to everyone);
-- group = 1..8 when they're In with a group (v0.11.0), or RT.RunWords'
-- text on a night with several runs (v0.19.15).
RT.PLACE_TEXT = { i = Theme.Paint("good", "You're in"), b = Theme.Paint("accent", "You're on the bench") }
-- vo (v0.18.21) = a voluntary raid: no red "haven't answered" nag.
function RT.RunWords(n, per, runs)
	if (n or 0) < 1 or (runs or 1) <= 1 then return n end
	local run, g = SK.RaidGroups.RunOf(n, per)
	return "run " .. run .. ", group " .. g
end

-- v0.19.15: my jobs on a raid, once I'm shown as In (a job gives it away).
function RT.SeenJobs(board, ev, me)
	if not RT.Everything(ev) and SK.RaidGroups.SeenPlace(board, ev, me) ~= "i" then return {} end
	return SK.RaidAssign.JobsOf(board, ev.id, me)
end

-- v0.19.15: every run is locked (or needs no lock): nothing to hide.
function RT.Everything(ev) return SK.RaidGroups.AllShown(ev) end

function RT.MineText(su, place, group, jobs, vo)
	local tail = ""
	if place == "i" and type(group) == "string" then
		tail = "  ·  " .. Theme.Paint("good", "In " .. group)
	elseif place then
		tail = "  ·  " .. RT.PLACE_TEXT[place] ..
			((place == "i" and group and group > 0) and Theme.Paint("good", ", group " .. group) or "")
	end
	if jobs and #jobs > 0 then
		tail = tail .. "  ·  " .. Theme.Paint("accent", jobs[1] .. (#jobs > 1 and (" +" .. (#jobs - 1)) or ""))
	end
	if not su then
		if vo then return Theme.Paint("dim", Board.VOLUNTARY_TEXT .. ". Sign up if you're coming.") .. tail end
		return Theme.Paint("spark", "You haven't answered yet") .. tail
	end
	local role = su.r and SK.Data.ROLE_NAMES[su.r]
	return "You: " .. Theme.Paint(STATUS_TONE[su.s], Board.STATUS_NAME[su.s]) .. (role and su.s ~= "n" and (" as " .. role) or "")
		.. (su.b and Theme.Paint("faint", " (added by an officer)") or "") .. tail
end

-- The line at the top of Attendance: the raid being checked, else who
-- recorded the raid picked below (v0.8.1: records come from every officer).
-- v0.14.0: signed up and online at the start = attended; no raid group.
function RT.RecordingText(rec, now, shown)
	if rec and not rec.ended and now <= rec.at + Att.LATE_FOR then
		return string.format("%s %s (%s)  ·  online at the start = credit, by %s = late  ·  be in the raid group so " ..
			"Tentative counts", Theme.Paint("good", "Checking"),
			Board.EventName(rec), Board.ShortWhen(rec.at, now), date("%H:%M", rec.at + Att.LATE_FOR))
	end
	if shown then
		local who = SK.Identity:Member(shown.by)
		local how = shown.v == 2 and ("checked from " .. date("%H:%M", shown.began)) or Theme.Count(shown.snaps, "check")
		local c = Att.GroupCounts(shown)
		local group = shown.v ~= 2 and "" or c.has and string.format("  ·  in the group: %d%s", c.total,
			c.pugs > 0 and (" (" .. Theme.Count(c.pugs, "pug") .. ")") or "") or "  ·  no raid group seen"
		-- v0.19.0: a raid officers took out, or one nobody checked at the start.
		group = group .. (Att.NotCounted(shown) and ("  ·  " .. Theme.Paint("spark", "doesn't count" ..
			(Att.MarkedOut(shown) and "" or " (not a " .. Att.RAID_DAYS_TEXT .. ")"))) or "")
			.. (shown.v == 2 and not Att.StartSeen(shown) and ("  ·  " .. Theme.Paint("spark", "start not seen")) or "")
		return string.format("%s, %s  ·  recorded by %s  ·  %s%s", Board.EventName(shown), Board.When(shown.at),
			who and Theme.ClassText(who.name, who.class) or "an officer", how, group)
	end
	return "Credit = signed up and online at the start (Tentative: also in the group). Monday and Thursday raids since joining."
end

-- v0.18.46: a person's Group cell: yes (in the raid group), Bench, no
-- (online and signed up but not in it), – (no group seen, or not online). Pure.
function RT.GroupCell(r)
	if r.inGroup then return Theme.Paint("good", "yes") end
	if r.bench then return Theme.Paint("accent", "Bench") end
	if r.inGroup == false and (r.result == "full" or r.result == "late") then return Theme.Paint("spark", "no") end
	return Theme.Paint("faint", Theme.DASH)
end

-- v0.18.46: the record's group numbers in words (tooltip and top line). Pure.
function RT.GroupLines(c)
	if not c.has then
		return { "Online at the start: " .. c.online, "No raid group seen: no checking officer was in this raid's group." }
	end
	local out = {
		"Online at the start: " .. c.online,
		"In the raid group: " .. c.total .. " (" .. Theme.Count(c.guild, "guild member") ..
			(c.pugs > 0 and (", " .. Theme.Count(c.pugs, "pug")) or "") .. ")",
	}
	if c.notIn > 0 then out[#out + 1] = "Online but not in the group: " .. c.notIn end
	if c.noSignup > 0 then out[#out + 1] = "In the group without signing up: " .. c.noSignup end
	if c.pugs > 0 then out[#out + 1] = "Pugs: " .. table.concat(c.pugNames, ", ") end
	return out
end

-- "2d before", "5h before", "40m before" (the start). Pure.
function RT.BeforeText(at, w)
	local d = at - w
	if d >= 86400 then return math.floor(d / 86400) .. "d before" end
	if d >= 3600 then return math.floor(d / 3600) .. "h before" end
	if d >= 0 then return math.floor(d / 60) .. "m before" end
	return "after the start"
end

---------------------------------------------------------------------------
-- Cells
---------------------------------------------------------------------------
local C = Theme.Code

-- "11/10" (signed up / raid size), the size faint. Pure.
function RT.SignedCount(n, size)
	return tostring(n) .. (size and (C("faint") .. "/" .. size .. "|r") or "")
end

-- v0.19.8: the first wording that fits the cell, else the last one.
local function fitCell(fs, words)
	for i, text in ipairs(words) do
		fs:SetText(text)
		if i == #words or W.TextWidth(fs) <= fs:GetWidth() then return end
	end
end

-- "Hyjal +1" for a night with several raids, else nil. Pure.
function RT.ShortRaids(ev)
	local raids = ev and not ev.tt and Board.Raids(ev) or {}
	if #raids < 2 then return nil end
	return (raids[1].short or raids[1].name) .. " +" .. (#raids - 1)
end

-- "Mazhoka Plainstrider" → "Mazhoka P." (owner, 28 Dec): the surname's first
-- letter, a whole UTF-8 character. A single name stays as it is. Pure.
function RT.ShortName(name)
	local first, letter = name:match("^(%S+)%s+([%z\1-\127\194-\244][\128-\191]*)")
	return first and (first .. " " .. letter .. ".") or name
end

-- A name in an attendance list, short when it doesn't fit (the hover has it
-- in full).
function RT.SetName(fs, r)
	fitCell(fs, { Theme.ClassText(r.name, r.class), Theme.ClassText(RT.ShortName(r.name), r.class) })
end

-- The raid's name with "vol" (v0.18.21: voluntary, come if you want) and a
-- dot for my answer, longest first. A night with several raids can read
-- "Hyjal +1". Pure.
function RT.RaidWords(r)
	local vol = r.vo and Theme.Paint("faint", " vol") or ""
	local mine = r.mine and (" " .. Theme.Paint(STATUS_TONE[r.mine], "•")) or ""
	local out = { r.raidName .. vol .. mine }
	local short = RT.ShortRaids(r.ev)
	if short then out[2], out[3] = short .. vol .. mine, short .. mine end
	return out
end

-- An attendance record's raid, the same way; faint when it doesn't count,
-- a green dot while it's being checked. Pure.
function RT.RecordWords(rec, checking)
	local dot = checking and (" " .. Theme.Paint("good", "•")) or ""
	local out = {}
	for _, name in ipairs({ Board.EventName(rec, true), RT.ShortRaids(rec) }) do
		out[#out + 1] = (Att.NotCounted(rec) and Theme.Paint("faint", name) or name) .. dot
	end
	return out
end

local function setEventCell(fs, r, col)
	if col.key == "when" then
		fs:SetText(r.when)
	elseif col.key == "raid" then
		fitCell(fs, RT.RaidWords(r))
	elseif col.key == "signed" then
		fs:SetText(RT.SignedCount(r.counts.y, r.size))
	end
end

local function setLineUpCell(fs, r, col)
	local k = col.key
	if k == "n" then
		-- Bright = has a spot, faint = would wait.
		local bright = r.invite and (r.invite.picked or not (RT.invite and RT.invite.needs))
		fs:SetText(r.invite and r.invite.n and Theme.Paint(bright and "text" or "faint", tostring(r.invite.n)) or "")
	elseif k == "name" then
		local dot = r.online and (SK.RosterTab.DOT.addon .. " ") or ""
		local marks = (r.duplicateOf and (" " .. C("spark") .. "2x|r") or "") .. (r.away and (" " .. C("bad") .. "away|r") or "")
		-- The full name is on the hover; both marks can leave room for the first name only.
		local words = { r.name, RT.ShortName(r.name), marks ~= "" and r.name:match("^%S+") or nil }
		for i, name in ipairs(words) do words[i] = dot .. Theme.ClassText(name, r.class) .. marks end
		fitCell(fs, words)
	elseif k == "status" then
		fs:SetText(Theme.Paint(STATUS_TONE[r.status], RT.STATUS_SHORT[r.status] or r.statusName))
	elseif k == "place" then
		fs:SetText(r.place == "i" and Theme.Paint("good", "In") or r.place == "b" and Theme.Paint("accent", "Bench") or Theme.DASH)
	elseif k == "role" then
		fs:SetText(r.role and Theme.Paint(r.roleGuess and "faint" or "text",
			RT.ROLE_SHORT[r.role] or SK.Data.ROLE_NAMES[r.role]) or Theme.DASH)
	elseif k == "rank" and r.invite and r.lead then
		fs:SetText("Officer")
	elseif k == "rank" then
		fs:SetText(r.rankTier and Theme.Paint(RT.TIER_TONE[r.rankTier], RT.TIER_SHORT[r.rankTier]) or Theme.DASH)
	elseif k == "signed" then
		fs:SetText(r.signedAt and Theme.Paint(r.signedExact and "text" or "faint",
			RT.SignedDay(r.signedAt, RT.signedTime)) or Theme.DASH)
	end
end
RT.SetEventCell, RT.SetLineUpCell = setEventCell, setLineUpCell -- for the tests

-- v0.19.8: the hover's first line: the answer and the role in full, In or
-- Bench, and away that day. Pure.
function RT.RowStatus(r)
	if r.noAnswer then return "Hasn't answered yet (" .. (r.rank or "?") .. ")" end
	if r.awayOnly then return "Away that day (marked away, not signed up)" end
	return r.statusName .. (r.role and r.status ~= "n" and (" as " .. SK.Data.ROLE_NAMES[r.role]) or "") ..
		(r.place and Board.PLACE_NAME[r.place] and ("  ·  " .. Board.PLACE_NAME[r.place]) or "") ..
		(r.away and "  ·  away that day" or "") .. (r.byOfficer and "  ·  added by an officer" or "")
end

-- v0.18.14: the hover lines under the status: their guild rank only when
-- its name isn't the Rank column's word (Officer, Alt: "counts as Raider"),
-- and when they signed up with the weekday. Pure.
function RT.RowTipLines(r)
	local out = {}
	if r.noAnswer or r.awayOnly then return out end
	-- v0.19.0: in invite order, why they're where they are.
	for _, line in ipairs(SK.InviteOrder.Why(r)) do out[#out + 1] = line end
	local tier = r.rankTier and Board.RANK_TIER_NAME[r.rankTier]
	if r.invite and r.lead then tier = nil end
	if tier and r.rank and r.rank ~= tier then
		out[#out + 1] = "Guild rank: " .. r.rank .. ", counts as " .. tier
	end
	if r.signedAt then
		out[#out + 1] = (r.signedExact and "Signed up " or "Last answered ") .. Board.When(r.signedAt) ..
			(r.signedExact and "" or "  (signed up before v0.18.14)")
	end
	return out
end

local function setRecordCell(fs, r, col)
	if col.key == "date" then
		fs:SetText(tonumber(date("%d", r.at)) .. date(" %b", r.at))
	elseif col.key == "raid" then
		fitCell(fs, RT.RecordWords(r, Att.checking == r and not r.ended))
	elseif col.key == "online" then
		fs:SetText(tostring(Att.GroupCounts(r).online))
	elseif col.key == "group" then
		local c = Att.GroupCounts(r)
		fs:SetText(c.has and tostring(c.total) or Theme.Paint("faint", Theme.DASH))
	end
end

local function setPersonCell(fs, r, col)
	local k = col.key
	if k == "name" then
		RT.SetName(fs, r)
	elseif k == "signed" then
		fs:SetText(Theme.Paint(r.signed and STATUS_TONE[r.signed] or "faint", r.signedName))
	elseif k == "result" then
		local short = r.v == 2 and Att.RESULT_SHORT2 or RT.RESULT_SHORT
		fs:SetText(Theme.Paint(RESULT_TONE[r.result], short[r.result]))
	elseif k == "group" then
		fs:SetText(RT.GroupCell(r))
	elseif k == "mins" then
		if r.v ~= 2 then
			fs:SetText(string.format("%d min", math.floor(r.inS / 60 + 0.5)))
		elseif r.changed and r.recAt then
			fs:SetText(Theme.Paint(r.changedLate and "spark" or "dim", RT.BeforeText(r.recAt, r.changed)))
		else
			fs:SetText(Theme.DASH)
		end
	end
end

-- v0.19.0: "14 of 17  82%" on the Players view.
function RT.RateText(c)
	if not c or not c.pct then return Theme.DASH end
	return string.format("%s  %s", Theme.Paint("faint", c.attended .. " of " .. c.raids),
		c.pct >= SK.Promotion.PCT and Theme.Paint("good", c.pct .. "%") or c.pct .. "%")
end

local function setPlayerCell(fs, r, col)
	local k = col.key
	if k == "name" then
		RT.SetName(fs, r)
	elseif k == "rank" then
		fs:SetText(Theme.Paint("dim", r.rank))
	elseif k == "recent" or k == "all" then
		fs:SetText(RT.RateText(r[k]))
	elseif k == "next" then
		local step = r.promo and r.promo.next
		fs:SetText(step and Theme.Paint(step == "promote" and "accent" or "spark", SK.Promotion.STEP_TEXT[step]) or "")
	end
end

-- The Players table's click menu for someone with a next step.
function RT.PlayerItems(r, anchor)
	local items = {}
	items[1] = SK.RankNotice.StepItem(r, RT.playerMenu, anchor)
	items[#items + 1] = { text = "Open their character", onClick = function() SK.CharacterTab:ShowCharacter(r.guid) end }
	return items
end

local function setTotalCell(fs, r, col)
	local k = col.key
	if k == "name" then
		RT.SetName(fs, r)
	elseif k == "pct" then
		fs:SetText(r.pct and (r.pct .. "%") or Theme.DASH)
	elseif k == "missed" then
		fs:SetText(r.missed > 0 and Theme.Paint("bad", tostring(r.missed)) or "0")
	elseif k == "changed" then
		fs:SetText(r.changed > 0 and (r.changed .. Theme.Paint("faint", " / " .. r.signedUp)) or "0")
	elseif k == "late24" then
		fs:SetText(r.changedLate > 0 and Theme.Paint("spark", tostring(r.changedLate)) or "0")
	else
		fs:SetText(tostring(r[k] or 0))
	end
end

-- v0.19.8: a Totals row's hover: the full name and what Attended counts. Pure.
function RT.TotalTipLines(r)
	return { Theme.ClassText(r.name, r.class),
		string.format("Attendance credit for %d of %s (%d%%)", r.credit, Theme.Count(r.counted, "raid"), r.pct) }
end

RT.SetRecordCell, RT.SetPersonCell = setRecordCell, setPersonCell -- for the tests
RT.SetPlayerCell, RT.SetTotalCell = setPlayerCell, setTotalCell

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------
-- v0.16.5 (a guild officer thought the Sign up / Tentative / Can't come
-- buttons were tabs filtering the list): "Your answer" above them and
-- "Officers" beside the instance chips, so the two are clearly apart
-- (v0.18.0: sentence case, like every label).
RT.SIGN_LABEL_H = 18
RT.SIGN_Y = 44 + SP.xs + RT.SIGN_LABEL_H
-- v0.19.8 (owner: no text may ever be cut off): the officers' instance
-- chips sit on the "Your answer" row, just above the buttons, so the line
-- under the title has the whole width.
RT.CHIPS_Y = RT.SIGN_Y - SP.xs - (S.controlSmall + 2)
-- v0.18.0: where the line-up starts: your answer, your line, the figures,
-- one line of what else matters (two at most).
RT.INVITE_H = S.controlSmall + SP.xs -- v0.19.0: the "Missing" line above the officers' list
RT.LINEUP_Y = RT.SIGN_Y + S.control + SP.s + 18 + SP.s + S.statHM + SP.s + 32 + SP.s

function RT:Build(page)
	self.page = page
	local s = SK.DB.settings
	self.views = W.SubTabs(page, RT.VIEWS, function(k)
		s.raidsView = k
		RT:Refresh()
	end)
	self.views:SetPoint("TOPLEFT", 0, 0)
	self.views:SetPoint("TOPRIGHT", 0, 0)
	local top = -(S.subTabs + SP.m)

	-------------------------------------------------------------------------
	-- Raids: the list on the left, the selected raid on the right
	-------------------------------------------------------------------------
	local up = CreateFrame("Frame", nil, page)
	up:SetPoint("TOPLEFT", 0, top)
	up:SetPoint("BOTTOMRIGHT")
	self.upcoming = up
	self.events = W.List(up, {
		columns = RT.EVENT_COLUMNS, setCell = setEventCell, pad = RT.EVENT_PAD,
		onClick = function(r) RT.selected = r.id; RT:Refresh() end,
		onEnter = function(row, r)
			if not r or not r.ev then return end
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			for i, line in ipairs(RT.EventTipLines(r)) do Theme.TipLine(GameTooltip, line, i > 1 and "dim" or nil) end
			GameTooltip:Show()
		end,
	})
	self.events:SetPoint("TOPLEFT")
	self.events:SetPoint("BOTTOMLEFT")
	self.events:SetWidth(RT.LEFT_W)
	self.events.sortCol = 1

	local d = CreateFrame("Frame", nil, up)
	d:SetPoint("TOPLEFT", RT.LEFT_W + RT.GAP, 0)
	d:SetPoint("BOTTOMRIGHT")
	self.detail = d
	self.title = Theme.Text(d, "displayS", "text") -- v0.18.0: the display face, in capitals
	self.title:SetPoint("TOPLEFT", 0, -SP.xxs)
	self.sub = Theme.Text(d, "small", "dim")
	self.sub:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, -SP.xs)
	self.sub:SetJustifyH("LEFT")
	self.sub:SetWordWrap(false)
	self.sub:SetWidth(RT.RIGHT_W)
	-- v0.19.8: "Moved from …" on a line of its own when the line above is full.
	self.movedText = Theme.Text(d, "small", "spark")
	self.movedText:SetPoint("TOPLEFT", self.sub, "BOTTOMLEFT", 0, 0)
	self.movedText:SetWordWrap(false)
	self.options = W.OptionsButton(d, function() return RT:DetailOptions() end, "Copy the line-up, cancel the raid")
	self.options:SetPoint("TOPRIGHT", 0, 0)
	self.title:SetPoint("RIGHT", self.options, "LEFT", -SP.s, 0)
	self.title:SetJustifyH("LEFT")
	self.title:SetWordWrap(false)
	-- v0.14.0 officers: which instances this night is (none = to be decided).
	self.keyChips = {}
	local kprev
	-- v0.16.8: raids, then dungeons (UBRS); v0.18.8: not "Other group" (no
	-- room on the title line; it's picked when the group is made).
	local avail = {}
	for _, r in ipairs(Board.Instances()) do if not r.noLoot then avail[#avail + 1] = r end end
	for i = #avail, 1, -1 do
		local r = avail[i]
		local c = W.Chip(d, r.short or r.name, function()
			local board = Board:Get()
			local ev = board and RT.selected and board.events[RT.selected]
			if not ev then return end
			local ok, why = Board:SetRaids(ev.id, RT.ToggleKey(Board.Keys(ev), r.key))
			if not ok then SK:Print("Couldn't change it: %s.", tostring(why)) end
			-- v0.19.4: the invite order for the raid just added.
			if ok then RT.grpKey = r.key end
			RT:Refresh()
		end)
		c.value = r.key
		c.tooltip = r.dungeon and ("Officers: make this a " .. r.name .. " dungeon group (no attendance, no reserves).")
			or ("Officers: is this night " .. r.name .. "? Pick one or more; none = to be decided.")
		if kprev then c:SetPoint("RIGHT", kprev, "LEFT", -SP.xxs, 0) else c:SetPoint("TOPRIGHT", 0, -RT.CHIPS_Y) end
		self.keyChips[#self.keyChips + 1] = c
		kprev = c
	end

	self.answerLabel = Theme.Text(d, "label", "dim")
	self.answerLabel:SetText("Your answer")
	self.answerLabel:SetPoint("TOPLEFT", 0, -(RT.SIGN_Y - RT.SIGN_LABEL_H + 2))
	self.officerLabel = Theme.Text(d, "label", "dim")
	self.officerLabel:SetText("Officers")
	self.officerLabel:SetPoint("RIGHT", self.keyChips[#self.keyChips], "LEFT", -SP.s, 0)
	self.signButtons = {}
	local prev
	for _, b in ipairs({ { "y", "Sign up" }, { "t", "Tentative" }, { "n", "Can't come" } }) do
		local btn = W.Button(d, b[2], nil, S.control, function() RT:SignUp(b[1]) end)
		btn.status = b[1]
		-- Your answer stays marked, like a picked chip.
		local paint = btn.Paint
		function btn:Paint(state)
			paint(self, state)
			if self.active and not self.disabled then
				Theme.Solid(self.bg, "accent", Theme.ALPHA.selected)
				Theme.SetBorderColor(self, "accent")
			end
		end
		if prev then btn:SetPoint("LEFT", prev, "RIGHT", SP.s, 0) else btn:SetPoint("TOPLEFT", 0, -(RT.SIGN_Y)) end
		self.signButtons[#self.signButtons + 1] = btn
		prev = btn
	end
	self.role = W.Menu(d, {
		width = 110,
		items = function()
			local out = {}
			for _, r in ipairs(SK.Data.ROLES) do out[#out + 1] = { value = r, text = SK.Data.ROLE_NAMES[r] } end
			return out
		end,
		get = function() return (Board.MyRole()) end,
		set = function(v)
			local guid = Compat.PlayerGUID()
			if guid then SK.DB.raidRole[guid] = v end
			local board = Board:Get()
			local mine = RT.selected and board and Board.SignupOf(board, RT.selected, guid)
			if mine then Board:SignUp(RT.selected, mine.s, v) end
			RT:Refresh()
		end,
	})
	self.role:SetPoint("LEFT", prev, "RIGHT", SP.m, 0)
	self.role.tooltip = "Your role for raids (remembered). Until you pick one, it's a guess from your talents."
	-- v0.16.0 (owner: "after signing up and the raid is no longer TBD" I
	-- should be able to go to the soft reserves): opens the Loot page on it.
	self.reserveBtn = W.Button(d, "Reserve loot", 140, S.controlSmall + 2, function()
		if RT.selected then SK.LootTab:ShowRaid(RT.selected) end
	end, "primary")
	self.reserveBtn:SetPoint("TOPRIGHT", 0, -(RT.SIGN_Y + S.control + SP.s - 3))
	self.reserveBtn.tooltip = "Pick your soft reserves for this raid on the Loot page."
	self.mine = Theme.Text(d, "body", "text")
	self.mine:SetPoint("TOPLEFT", 0, -(RT.SIGN_Y + S.control + SP.s))
	self.mine:SetPoint("RIGHT", self.reserveBtn, "LEFT", -SP.s, 0)
	self.mine:SetJustifyH("LEFT")
	self.mine:SetWordWrap(false)
	-- v0.18.0: the line-up as spec figures (In or Coming, Tanks, Healers,
	-- DPS, Bench or Tentative), then one quiet line with the rest.
	self.counts = W.StatStrip(d, RT.RIGHT_W, 5, "mid")
	self.counts:SetPoint("TOPLEFT", self.mine, "BOTTOMLEFT", 0, -SP.s)
	self.ready = Theme.Text(d, "small", "dim")
	self.ready:SetPoint("TOPLEFT", self.counts, "BOTTOMLEFT", 0, -SP.s)
	self.ready:SetPoint("RIGHT", 0, 0)
	self.ready:SetJustifyH("LEFT")
	self.ready:SetJustifyV("TOP")
	self.ready:SetWordWrap(true)
	self.ready:SetHeight(32)
	local function lineList(columns, more)
		local opts = {
			columns = columns, setCell = setLineUpCell,
			-- Officers: click = In, Bench, undecided in turn; right-click = their
			-- character. Everyone else: click = their character.
			onClick = function(r, button, row)
				-- v0.16.4: right-click = a small menu (their character; remove from
				-- this raid for officers and for your own characters).
				if button == "RightButton" and row then return RT.rowMenu:Open(row, RT.RowItems(r)) end
				if RT.Manage() then return RT:CyclePlace(r) end
				SK.CharacterTab:ShowCharacter(r.guid)
			end,
			onEnter = function(row, r)
				GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
				Theme.TipLine(GameTooltip, Theme.ClassText(r.name, r.class))
				Theme.TipLine(GameTooltip, RT.RowStatus(r), r.awayOnly and "bad" or "dim")
				for _, line in ipairs(RT.RowTipLines(r)) do Theme.TipLine(GameTooltip, line, "dim") end
				if RT.Manage() and not r.awayOnly and not r.noAnswer then
					Theme.TipLine(GameTooltip, "Click: In, then Bench, then undecided. Right-click: their character, or remove them.",
						"accent", true)
				else
					Theme.TipLine(GameTooltip, "Click to open their character. Right-click for more.", "accent", true)
				end
				GameTooltip:Show()
			end,
		}
		for k, v in pairs(more or {}) do opts[k] = v end
		local l = W.List(d, opts)
		l:SetPoint("BOTTOMRIGHT")
		l:SetEmptyText("Nobody has answered yet.")
		return l
	end
	self.rowMenu = W.PopMenu(d, 190)
	-- v0.19.0: in invite order, with what's missing above it (v0.19.4: for
	-- everyone; members had a plain list).
	self.lineup = lineList(RT.INVITE_COLUMNS, {
		pad = RT.INVITE_PAD,
		-- A line under the last player with a spot, when the raid is full.
		decorate = function(row)
			row.fullRule = Theme.Rule(row, "accent", "ARTWORK")
			row.fullRule:SetPoint("BOTTOMLEFT")
			row.fullRule:SetPoint("BOTTOMRIGHT")
			row.fullRule:Hide()
		end,
		update = function(row, r)
			row.fullRule:SetShown(RT.fullAt ~= nil and not RT.lineup.sortCol and r.guid == RT.fullAt)
		end,
		onSorted = function(_, col)
			RT.inviteBtn:SetShown(col ~= nil and RT.lineup:IsShown())
			RT:PlaceInvite()
		end,
	})
	self.lineup:SetPoint("TOPLEFT", 0, -(RT.LINEUP_Y + RT.INVITE_H))
	self.inviteBtn = W.Button(d, "Invite order", nil, S.controlSmall, function()
		RT.lineup.sortCol = nil
		RT:Refresh()
	end)
	self.inviteBtn:SetPoint("TOPRIGHT", 0, -RT.LINEUP_Y)
	self.inviteBtn.tooltip = "Back to the invite order: what the raid needs first, then guild rank (sign-ups at least 72 hours " ..
		"before the start), then who signed up first."
	-- v0.19.4: a night with several raids: whose rules the order follows
	-- (the same choice as on Groups).
	self.inviteKeys = {}
	for _, r in ipairs(Board.Instances()) do
		if not r.noLoot then
			local c = W.Chip(d, r.short or r.name, function()
				RT.grpKey = r.key
				RT:CancelCarry()
				RT:Refresh()
			end)
			c.value = r.key
			c.tooltip = "Show the invite order for " .. r.name .. " (this night has more than one raid)."
			c:Hide()
			self.inviteKeys[#self.inviteKeys + 1] = c
		end
	end
	self.inviteText = Theme.Text(d, "small", "dim")
	self.inviteText:SetPoint("TOPLEFT", 0, -(RT.LINEUP_Y + 4))
	self.inviteText:SetJustifyH("LEFT")
	self.inviteText:SetWordWrap(false)
	self.inviteHover = CreateFrame("Frame", nil, d)
	self.inviteHover:SetAllPoints(self.inviteText)
	self.inviteHover:EnableMouse(true)
	self.inviteHover:SetScript("OnEnter", function(f)
		GameTooltip:SetOwner(f, "ANCHOR_TOP")
		Theme.TipLine(GameTooltip, "Invite order")
		local lines = RT.InviteTip(RT.invite, Board.IsLeadSelf(), Board.OfficerView())
		for _, line in ipairs(lines) do Theme.TipLine(GameTooltip, line, "dim", true) end
		GameTooltip:Show()
	end)
	self.inviteHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.empty = Theme.Text(d, "body", "dim")
	self.empty:SetPoint("TOPLEFT", 0, -SP.xxs)
	self.empty:SetPoint("RIGHT", 0, 0)
	self.empty:SetJustifyH("LEFT")
	self.empty:SetWordWrap(true)

	self:BuildCalendar(page, top)
	self:BuildGroups(page, top)
	self:BuildAssign(page, top)

	-------------------------------------------------------------------------
	-- Attendance (officers)
	-------------------------------------------------------------------------
	local at = CreateFrame("Frame", nil, page)
	at:SetPoint("TOPLEFT", 0, top)
	at:SetPoint("BOTTOMRIGHT")
	self.attPage = at
	self.recording = Theme.Text(at, "small", "dim")
	self.recording:SetPoint("TOPLEFT", 0, -SP.xs)
	self.recording:SetPoint("RIGHT", 0, 0)
	self.recording:SetJustifyH("LEFT")
	self.recording:SetWordWrap(true)

	local chipsY = -(S.control + SP.m)
	self.modeChips = {}
	prev = nil
	for _, m in ipairs({ { "players", "Players" }, { "raids", "By raid" }, { "totals", "Totals" } }) do
		local c = W.Chip(at, m[2], function() s.attView = m[1]; RT:Refresh() end)
		c.value = m[1]
		if prev then c:SetPoint("LEFT", prev, "RIGHT", SP.xs, 0) else c:SetPoint("TOPLEFT", 0, chipsY) end
		self.modeChips[#self.modeChips + 1] = c
		prev = c
	end
	self.dayChips = {}
	local dprev = nil
	for _, dd in ipairs(RT.DAYS) do
		local c = W.Chip(at, dd[2], function() s.attDays = dd[1]; RT:Refresh() end)
		c.value = dd[1]
		if dprev then c:SetPoint("LEFT", dprev, "RIGHT", SP.xs, 0) else c:SetPoint("LEFT", prev, "RIGHT", SP.l, 0) end
		self.dayChips[#self.dayChips + 1] = c
		dprev = c
	end
	-- v0.19.0: a raid that was called off or a test doesn't count.
	self.countChip = W.Chip(at, "Doesn't count", function()
		local rec = RT.record and (Att:Store() or {})[RT.record]
		if not rec then return end
		local ok, why = Att:SetCounts(rec.id, Att.NotCounted(rec))
		if not ok then SK:Print("Not changed: %s.", tostring(why)) end
	end)
	self.countChip.tooltip = "Leaves this raid out of everyone's attendance (called off, a test…). Raids that aren't on a " ..
		Att.RAID_DAYS_TEXT .. " are left out by themselves. Click it off to count one. Officers share it."
	self.countChip:SetPoint("LEFT", prev, "RIGHT", SP.l, 0)
	local listTop = chipsY - (S.controlSmall + 2) - SP.m
	self.records = W.List(at, {
		columns = RT.RECORD_COLUMNS, setCell = setRecordCell, pad = RT.ATT_PAD,
		onClick = function(r) RT.record = r.id; RT:Refresh() end,
		onEnter = function(row, r)
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			Theme.TipLine(GameTooltip, Board.EventName(r) .. ", " .. date("%a %d %b", r.at))
			if r.v == 2 then
				for _, line in ipairs(RT.GroupLines(Att.GroupCounts(r))) do Theme.TipLine(GameTooltip, line, "dim", true) end
			end
			GameTooltip:Show()
		end,
	})
	self.records:SetPoint("TOPLEFT", 0, listTop)
	self.records:SetPoint("BOTTOMLEFT")
	self.records:SetWidth(RT.ATT_LEFT_W)
	self.records:SetEmptyText("No raids recorded yet.")
	self.people = W.List(at, {
		columns = RT.PEOPLE_COLUMNS, setCell = setPersonCell, pad = RT.ATT_PAD,
		onClick = function(r) if RT.record and not r.noSignup then Att:ToggleBench(RT.record, r.guid) end end,
		onEnter = function(row, r)
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			Theme.TipLine(GameTooltip, Theme.ClassText(r.name, r.class))
			Theme.TipLine(GameTooltip, r.otherChar and Att.OTHER_CHAR or r.resultName, RESULT_TONE[r.result])
			Theme.TipLine(GameTooltip, Att.CreditText(r, r.out), r.credit and not r.out and "good" or "dim", true)
			if r.noSignup then Theme.TipLine(GameTooltip, "In the raid group without signing up.", "dim", true) end
			if r.inGroup == false and r.online and r.signed ~= "n" then
				Theme.TipLine(GameTooltip, "Online, but not in the raid group.", "spark", true)
			end
			if r.v == 2 then
				if r.changed then
					Theme.TipLine(GameTooltip, "Changed from Signed up to " .. r.signedName .. " on " ..
						date("%a %d %b, %H:%M", r.changed) .. " (" .. RT.BeforeText(r.recAt, r.changed) .. ")",
						r.changedLate and "spark" or "dim", true)
				end
				Theme.TipLine(GameTooltip, r.benchAuto and "Bench ticked: officers had them on the Bench." or
					"Bench is ticked by itself for people on the Bench who were online.", "faint", true)
			else
				Theme.TipDouble(GameTooltip, "In the raid group", math.floor(r.inS / 60 + 0.5) .. " min", "dim", "text")
				Theme.TipDouble(GameTooltip, "Online, not in the group", math.floor(r.bnS / 60 + 0.5) .. " min", "dim", "text")
				Theme.TipLine(GameTooltip, r.benchAuto and "Bench was ticked automatically." or "Bench wasn't ticked automatically.", "faint")
			end
			if not r.noSignup then Theme.TipLine(GameTooltip, "Click to tick or untick Bench", "accent") end
			GameTooltip:Show()
		end,
	})
	self.people:SetPoint("TOPLEFT", RT.ATT_LEFT_W + RT.GAP, listTop)
	self.people:SetPoint("BOTTOMRIGHT")
	self.people:SetEmptyText("Pick a raid on the left.")
	self.players = W.List(at, { columns = RT.PLAYER_COLUMNS, setCell = setPlayerCell, pad = RT.PLAYER_PAD,
		onClick = function(r, _, row)
			if r.promo and r.promo.next and row then return RT.playerMenu:Open(row, RT.PlayerItems(r, row)) end
			SK.CharacterTab:ShowCharacter(r.guid)
		end,
		onEnter = function(row, r)
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			Theme.TipLine(GameTooltip, Theme.ClassText(r.name, r.class))
			if r.joined then Theme.TipLine(GameTooltip, "Joined the guild " .. date("%d %b", r.joined):gsub("^0", "") ..
				": only raids since then count.", "dim", true) end
			Theme.TipLine(GameTooltip, "In the last two months, no credit because:", "dim")
			Theme.TipDouble(GameTooltip, "Late", tostring(r.late), "dim", "text")
			Theme.TipDouble(GameTooltip, "No-show", tostring(r.missed), "dim", r.missed > 0 and "bad" or "text")
			Theme.TipDouble(GameTooltip, "Can't come, Tentative or no sign-up",
				tostring(math.max(0, r.recent.raids - r.recent.attended - r.late - r.missed)), "dim", "text")
			if r.promo then Theme.TipLine(GameTooltip, "Raider check: " .. SK.Promotion.Text(r.promo), "dim", true) end
			Theme.TipLine(GameTooltip, r.promo and r.promo.next and "Click to change their rank or open their character."
				or "Click: their character page.", "accent", true)
			GameTooltip:Show()
		end })
	RT.playerMenu = W.PopMenu(at, 190, true)
	self.players:SetPoint("TOPLEFT", 0, listTop)
	self.players:SetPoint("BOTTOMRIGHT")
	self.players:SetEmptyText("No raids recorded yet.")
	self.players.sortCol = 1
	self.totals = W.List(at, { columns = RT.TOTAL_COLUMNS, setCell = setTotalCell, pad = RT.ATT_PAD,
		onEnter = function(row, r)
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			for i, line in ipairs(RT.TotalTipLines(r)) do Theme.TipLine(GameTooltip, line, i > 1 and "dim" or nil, true) end
			GameTooltip:Show()
		end })
	self.totals:SetPoint("TOPLEFT", 0, listTop)
	self.totals:SetPoint("BOTTOMRIGHT")
	self.totals:SetEmptyText("No raids recorded in this period.")
	self.totals.sortCol = 1

	-- v0.19.14: not under a drag (letting go redraws): other officers' moves
	-- come in faster now, and the name you're aiming for has to stay put.
	SK:On("RAIDS_UPDATED", function() if page:IsShown() and not RT.dragging then RT:Refresh() end end)
	SK:On("ATTENDANCE_UPDATED", function() if page:IsShown() then RT:Refresh() end end)
	SK:On("ROSTER_UPDATED", function() if page:IsShown() then SK:Debounce("raidstab", 1, function() RT:Refresh() end) end end)
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------
function RT:SignUp(status)
	if not RT.selected then return end
	local ok, why = Board:SignUp(RT.selected, status, Board.MyRole())
	if not ok then SK:Print("Couldn't answer: %s.", tostring(why)) end
	RT:Refresh()
end

-- v0.14.0: officers make a raid from a Calendar day (the day box). The
-- form remembers the time and instances: settings.newRaid = { minutes,
-- keys = { "ony", ... } } (no instance = to be decided). Returns the event
-- or nil and why.
function RT:CreateRaid(dayAt)
	local form = RT.NewRaidForm()
	local at = Board.StartAt(Board.DayStart(dayAt or Compat.Now(), 0), form.minutes or 20 * 60)
	-- v0.16.0: form.weeks > 1 = a weekly series. Returns the first raid,
	-- or nil and why; and how many were made.
	-- v0.18.8: the name typed in the day box (optional).
	local title = RT.dayBox and RT.dayBox.name and RT.dayBox.name:GetText() or nil
	local officer = Board.OfficerView()
	local list, why = Board:CreateSeries(RT.FormKeys(officer), at, form.weeks or 1, title, officer and form.vo == true)
	local e = list and list[1]
	if e then
		RT.selected = e.id
		if RT.dayBox and RT.dayBox.name then RT.dayBox.name:SetText("") end
	end
	RT:Refresh()
	return e, why, list and #list or 0
end

-- "Just this day", "Weekly, 4 raids" ... (the day box's Repeat menu).
function RT.RepeatItems()
	local out = { { value = 1, text = "Just this day" } }
	for n = 2, Board.MAX_WEEKS do out[#out + 1] = { value = n, text = "Weekly, " .. n .. " raids" } end
	return out
end

function RT.NewRaidForm()
	local s = SK.DB.settings
	s.newRaid = type(s.newRaid) == "table" and s.newRaid or {}
	local form = s.newRaid
	if type(form.keys) ~= "table" then form.keys = { form.raid or "ony" } end
	return form
end

-- v0.16.8: the keys the day box makes. Officers: what they picked (none =
-- to be decided). Everyone else (v0.18.8: any instance, or Other): what
-- they picked, and the first dungeon when none is picked.
-- Members keep their own pick (form.groupKeys): form.keys starts as Onyxia,
-- an officer's default, and members' saved forms have it.
function RT.FormKeys(officer)
	local form = RT.NewRaidForm()
	if officer then return form.keys end
	local keys = type(form.groupKeys) == "table" and Board.ParseKeys(table.concat(form.groupKeys, ",")) or {}
	if #keys > 0 then return keys end
	local d = SK.Data.DUNGEONS and SK.Data.DUNGEONS[1]
	return d and { d.key } or {}
end

function RT.SetFormKeys(officer, keys)
	local form = RT.NewRaidForm()
	if officer then form.keys = keys else form.groupKeys = keys end
end

-- v0.18.8: what the day box is about to make, in a few words. Pure:
-- keys = the instances, officer = Board.OfficerView().
function RT.FormWhat(keys, officer, vo)
	if #keys == 0 then return "No instance picked: the raid is \"to be decided\". Pick them later on the Raids page." end
	local probe = { raid = keys[1], rs = #keys ~= 1 and table.concat(keys, ",") or nil }
	local dungeon = Board.IsDungeon(probe)
	probe.g = (not officer and not dungeon) or nil
	if officer then probe.ru = Board.DefaultRuns(keys) end -- v0.19.0: Barrow Deeps starts with two groups
	local name = Board.EventName(probe) .. " (" .. Board.SizeText(probe) .. ")"
	-- v0.18.21: vo = the officer picked Voluntary.
	if officer and not dungeon then return vo and (name .. ": voluntary, come if you want (no pop-ups).") or name end
	if not Board.HasLoot(probe) then
		return name .. ": a group, not a guild raid. No attendance or soft reserves. Give it a name."
	end
	return name .. ": a group, not a guild raid. No attendance; soft reserves are on."
end

-- Officers: the night's instances, toggled one at a time. v0.16.8: a
-- night is raids or a dungeon group, never both (picking one kind drops
-- the other).
function RT.ToggleKey(keys, key)
	local out, had = {}, false
	local dungeon = Board.IsDungeonKey(key)
	for _, k in ipairs(keys) do
		if k == key then had = true elseif Board.IsDungeonKey(k) == dungeon then out[#out + 1] = k end
	end
	if not had then out[#out + 1] = key end
	return Board.ParseKeys(table.concat(out, ",")) or {}
end

-- Officers: undecided -> In -> Bench -> undecided.
RT.NEXT_PLACE = { i = "b", b = "-" }
-- v0.16.2 (owner: keep Away and Can't come separate, count them together):
-- "3 can't come (1 away)". Away = no answer but marked away that day, or
-- answered Can't come and marked away. Pure.
function RT.OutText(rows)
	local out, away = 0, 0
	for _, r in ipairs(rows) do
		if r.awayOnly then
			out, away = out + 1, away + 1
		elseif r.group == "out" then
			out = out + 1
			if r.away then away = away + 1 end
		end
	end
	local text = out .. " can't come" .. (away > 0 and (" (" .. Theme.Paint("bad", away .. " away") .. ")") or "")
	-- v0.18.1 (officers): raiders who haven't answered yet.
	local none = 0
	for _, r in ipairs(rows) do if r.noAnswer then none = none + 1 end end
	if none > 0 then text = text .. ", " .. Theme.Paint("spark", none .. " raider" .. (none == 1 and "" or "s") .. " not answered") end
	return text
end

-- v0.18.0: the line-up as spec figures. Placed In = "In 18/40" and Bench;
-- before anyone is placed, "Coming" and Tentative. Pure; tested.
function RT.LineUpFigures(sum)
	local placed = (sum.placedIn or 0) > 0
	local roles = placed and sum.inRoles or sum.roles
	local n = placed and sum.placedIn or sum.coming
	local over = sum.size and n > sum.size
	return {
		{ figure = tostring(n), suffix = sum.size and ("/" .. sum.size) or nil, caption = placed and "In" or "Coming",
			tone = over and "spark" or "text" },
		{ figure = tostring(roles.TANK), caption = "Tanks" },
		{ figure = tostring(roles.HEALER), caption = "Healers" },
		{ figure = tostring(roles.DPS), caption = "DPS" },
		(placed and not sum.partly) and { figure = tostring(sum.placedBench or 0), caption = "Bench" }
			or { figure = tostring(sum.maybe or 0), caption = "Tentative" },
	}
end

-- The quiet line under the figures: tentative (when Bench takes the
-- figure), can't come, roles nobody knows, then readiness. Pure; tested.
function RT.LineUpCaption(sum, rows)
	local placed = (sum.placedIn or 0) > 0
	local roles = placed and sum.inRoles or sum.roles
	local parts = {}
	if placed and not sum.partly and (sum.maybe or 0) > 0 then parts[#parts + 1] = sum.maybe .. " tentative" end
	parts[#parts + 1] = RT.OutText(rows)
	if (roles.unknown or 0) > 0 then parts[#parts + 1] = roles.unknown .. " role unknown" end
	local shown = 0
	for _, r in ipairs(Board.Readiness(sum)) do
		-- Tentative is already a figure or the first part.
		if not r.text:find("^%d+ tentative$") and shown < 4 then
			shown = shown + 1
			parts[#parts + 1] = Theme.Paint(r.tone, r.text)
		end
	end
	return table.concat(parts, ", ") .. "."
end

-- v0.19.0: which of the night's instances the invite order is for: the one
-- picked on the Groups page, else the first. Pure.
function RT.InviteKey(keys, picked)
	for _, k in ipairs(keys) do if k == picked then return k end end
	return keys[1]
end

-- The line above the officers' list: "Missing: 1 healer, no Mage, +2" or
-- "Raid full after 20, 5 more would wait." measure(text) = its width.
-- v0.19.9: what's missing is for the officer view only. Pure.
function RT.InviteText(inv, room, measure, officer)
	if not inv then return "" end
	if not inv.key then return "Invite order: by rank and sign-up time until the instance is picked." end
	if Board.Raid(inv.key).noLoot then return "Invite order: by rank and sign-up time." end
	-- v0.19.4: the longest wording that fits (the buttons beside it take
	-- room on a night with several raids).
	local function fit(...)
		local n = select("#", ...)
		for i = 1, n do
			local t = select(i, ...)
			if i == n or measure(t) <= room then return t end
		end
	end
	local waiting = 0
	for _, r in ipairs(inv.list) do if r.invite and r.invite.n and not r.invite.picked then waiting = waiting + 1 end end
	if officer and #inv.missing > 0 then
		local head = inv.full and "Raid full. Missing: " or "Missing: "
		return head .. Theme.Paint("spark", SK.LootTab.FitNames(inv.missing, room - measure(head) - 4, measure)) .. "."
	end
	if inv.full and waiting > 0 then
		return fit("Raid full after " .. inv.picked .. ", " .. waiting .. " more would wait.",
			"Raid full after " .. inv.picked .. ", " .. waiting .. " waiting.", "Raid full: " .. inv.picked .. " (+" .. waiting .. ")")
	end
	if inv.full then return "Raid full after " .. inv.picked .. "." end
	if not officer then return "Listed in invite order." end
	return fit("Everything the raid needs is there.", "Nothing missing.")
end

-- Its hover: the raid's rules (v0.19.4), everything missing, then the
-- order. lead = officers' games, which have the roster planner's marks;
-- officer = the officer view (what's missing, v0.19.9).
function RT.InviteTip(inv, lead, officer)
	local out = {}
	local raid = inv and inv.key and Board.Raid(inv.key)
	if raid and not raid.noLoot then out[1] = SK.InviteOrder.NeedsText(inv.key, inv.runs or 1) end
	if officer and inv and #inv.missing > 0 then out[#out + 1] = "Missing: " .. table.concat(inv.missing, ", ") .. "." end
	out[#out + 1] = "1. What the raid needs: tanks, healers, DPS and classes. " ..
		(lead and "Main spec first (the roster planner's marks)." or
		"By the role everyone signed up as; officers also use main and off specs, so the officers' numbers can differ.")
	out[#out + 1] = "2. Guild rank, for sign-ups at least 72 hours before the start: Officer, Raider, Trial Raider, Member."
	out[#out + 1] = "3. Who signed up first. Later sign-ups go by time alone, tentative last."
	out[#out + 1] = "A bright number has a spot, a faint one would wait. Hover a name for why."
	return out
end

-- v0.16.4: the line-up's right-click menu. Remove = officers, or one of
-- your own characters; not for "Away" rows (nothing to remove).
function RT.RowItems(r)
	local items = { { text = "Open their character", onClick = function() SK.CharacterTab:ShowCharacter(r.guid) end } }
	local own = SK.DB.account[r.guid] ~= nil or r.guid == Compat.PlayerGUID()
	if not r.awayOnly and not r.noAnswer and (own or RT.Manage()) then
		items[#items + 1] = { text = "Remove from this raid", onClick = function() RT:RemoveRow(r) end }
	end
	return items
end

function RT:RemoveRow(r)
	if not RT.selected then return end
	local ok, why = Board:RemoveSignup(RT.selected, r.guid)
	if ok then SK:Print("%s was taken off this raid.", r.name)
	else SK:Print("Couldn't remove them: %s.", tostring(why)) end
	RT:Refresh()
end

function RT:CyclePlace(r)
	if not RT.selected then return end
	-- Not signed up (away, or v0.18.1 no answer): nothing to place.
	if r.awayOnly or r.noAnswer then return SK.CharacterTab:ShowCharacter(r.guid) end
	local ok, why = Board:SetPlace(RT.selected, r.guid, RT.NEXT_PLACE[r.place or ""] or "i")
	if not ok then SK:Print("Couldn't change it: %s.", tostring(why)) end
	RT:Refresh()
end

function RT:CopyDiscord()
	local board = Board:Get()
	local ev = board and RT.selected and board.events[RT.selected]
	if not ev then return end
	-- v0.19.15: Discord is for everyone, so only what's locked.
	local rows, sum = Board.LineUp(board, ev, RT.Ctx(ev, true))
	SK.DebugWindow:ShowText("Copy for Discord", Board.DiscordText(ev, rows, sum))
end

-- Officers (v0.12.0): the code for Short Royalty's Discord bot.
function RT:CopyBot()
	local board = Board:Get()
	local ev = board and RT.selected and board.events[RT.selected]
	if not ev then return end
	local rows = Board.LineUp(board, ev, RT.Ctx(ev, true)) -- v0.19.15
	SK.DebugWindow:ShowText("Post with the Discord bot", Board.BotCode(ev, rows, board.signups[ev.id], Compat.Now()))
end

-- Officers: paste sign-ups from Discord.
function RT:ImportDiscord()
	local id = RT.selected
	if not id then return end
	SK.DebugWindow:AskText("Import sign-ups from Discord",
		"Paste the sign-up list from Discord (the bot's Copy for the addon, or any list), then press Import. " ..
			"Names must match characters in the guild.",
		"Import", function(text) return RT.DoImport(id, text) end)
end

-- Returns the line shown under the paste box. Pure apart from the board.
function RT.DoImport(id, text)
	local guild = SK.DBM:Guild()
	local members = {}
	for guid, m in pairs(guild and guild.members or {}) do
		if not m.leftAt then members[guid] = { name = m.name } end
	end
	local parsed = Board.ParseImport(text, members)
	local added, updated, kept = Board:Import(id, parsed.entries)
	if not added then return Theme.Paint("bad", "Not imported: " .. tostring(updated)) end
	local msg = string.format("Added %d, updated %d, kept %d (signed up in game themselves).", added, updated, kept)
	if #parsed.unmatched > 0 then
		msg = msg .. " Not matched: " .. table.concat(parsed.unmatched, "; ", 1, math.min(#parsed.unmatched, 6)) ..
			(#parsed.unmatched > 6 and (" and " .. (#parsed.unmatched - 6) .. " more") or "")
	end
	RT:Refresh()
	return msg
end

-- v0.18.21: "Mandatory" / "Voluntary", for the raid's line under its
-- title (short: the answer line says "come if you want"). Pure apart
-- from Theme.
function RT.KindText(ev)
	-- v0.18.23: and "SR off" when soft reserves are off for the raid.
	local off = Board.ReservesOff(ev) and ("  ·  " .. Theme.Paint("dim", "SR off")) or ""
	if Board.IsVoluntary(ev) then return Theme.Paint("dim", "Voluntary") .. off end
	return Theme.Paint("accent", "Mandatory") .. off
end

-- v0.18.21: the officers' ··· entries that switch a raid (and the rest of
-- its series) between mandatory and voluntary. Pure: ev, later = how many
-- raids of the series from this one on (SeriesFrom).
function RT.KindItems(ev, later)
	if not ev or ev.x or Board.IsGroup(ev) then return {} end
	local vo = not Board.IsVoluntary(ev)
	local word = vo and "voluntary (no sign-up or reserve pop-ups)" or "mandatory (sign-up and reserve pop-ups)"
	local out = { { text = "Make this raid " .. word, vo = vo, series = false } }
	if later > 1 then
		out[#out + 1] = { text = "Make this and the " .. (later - 1) .. " later " .. (vo and "voluntary" or "mandatory"),
			vo = vo, series = true }
	end
	return out
end

-- v0.18.23: the officers' ··· entries that turn soft reserves off (or
-- back on) for a raid and the rest of its series. Pure: ev, later as in
-- KindItems. Not for members' groups (they have no reserves).
function RT.ReserveItems(ev, later)
	if not ev or ev.x or ev.g then return {} end
	local on = Board.ReservesOff(ev)
	local out = { { text = on and "Turn soft reserves back on for this raid"
		or "Turn soft reserves off for this raid (rolls only)", on = on, series = false } }
	if later > 1 then
		out[#out + 1] = { text = "Turn soft reserves " .. (on and "on" or "off") .. " for this and the " .. (later - 1) .. " later",
			on = on, series = true }
	end
	return out
end

-- v0.18.37: the ··· entries that move a raid, until it starts. Pure: ev,
-- later as in KindItems, now.
function RT.MoveItems(ev, later, now)
	if not ev or ev.x or now >= ev.at then return {} end
	local out = { { text = "Move to another day or time", series = false } }
	if later > 1 then
		out[#out + 1] = { text = "Move this and the " .. (later - 1) .. " later (same change)", series = true }
	end
	return out
end

-- Start moving: the Calendar on the raid's month, its day box open with
-- the raid's own time; click another day to move it there.
-- RT.moving = { id, series }; RT.moveMinutes = the start time picked.
function RT:StartMove(id, series)
	local board = Board:Get()
	local ev = board and board.events[id]
	if not ev then return end
	RT.moving = { id = id, series = series == true }
	RT.moveMinutes = tonumber(date("%H", ev.at)) * 60 + tonumber(date("%M", ev.at))
	RT.calMonth = { year = tonumber(date("%Y", ev.at)), month = tonumber(date("%m", ev.at)) }
	SK.DB.settings.raidsView = "calendar"
	RT:Refresh()
	local day = date("%Y-%m-%d", ev.at)
	for i, c in ipairs(self.calCells or {}) do
		if c.cell and not c.cell.past and date("%Y-%m-%d", c.cell.at) == day then
			self:CalendarDay(c.cell, c, i)
			break
		end
	end
end

function RT:StopMove()
	RT.moving, RT.moveMinutes = nil, nil
	RT:CloseDay()
	RT:Refresh()
end

-- Move the raid being moved to `dayAt`'s day at RT.moveMinutes. Returns
-- how many moved, or nil and why (shown in the day box).
function RT:DoMove(dayAt)
	local mv = RT.moving
	if not mv or not dayAt then return nil, "nothing to move" end
	local at = Board.StartAt(Board.DayStart(dayAt, 0), RT.moveMinutes or 20 * 60)
	local n, why = Board:Reschedule(mv.id, at, mv.series)
	if not n then
		RT.dayResult = Theme.Paint("bad", "Not moved: " .. tostring(why))
		RT:DrawDay()
		return nil, why
	end
	local ev = Board:Get().events[mv.id]
	SK:Print("Moved %s to %s%s.", Board.EventName(ev, true), Board.When(ev.at),
		n > 1 and (" and " .. (n - 1) .. " later " .. (n == 2 and "one" or "ones") .. " by the same") or "")
	RT.moving, RT.moveMinutes = nil, nil
	RT:CloseDay()
	RT:ShowRaid(mv.id)
	RT:Refresh()
	return n
end

-- The words under the time while moving. Pure apart from date().
function RT.MoveWhat(ev, series, later)
	local out = "Now " .. Board.When(ev.at) .. ". Sign-ups, In / Bench, groups and reserves stay; everyone sees it moved."
	if series and later > 1 then
		out = out .. " The " .. (later - 1) .. " later raids of the series move by the same number of days, to the same time."
	end
	return out
end

-- Start times for the day box's menu, every half hour; `extra` (minutes,
-- a moved raid's own time like 20:15) is added in its place. Pure.
function RT.TimeItems(extra)
	local out = {}
	for m = 0, 23 * 60 + 30, 30 do
		if extra and extra > m - 30 and extra < m and extra % 30 ~= 0 then
			out[#out + 1] = { value = extra, text = string.format("%02d:%02d", math.floor(extra / 60), extra % 60) }
		end
		out[#out + 1] = { value = m, text = string.format("%02d:%02d", math.floor(m / 60), m % 60) }
	end
	if extra and extra > 23 * 60 + 30 then
		out[#out + 1] = { value = extra, text = string.format("%02d:%02d", math.floor(extra / 60), extra % 60) }
	end
	return out
end

function RT:SetSR(on, series)
	local n, why = Board:SetReserves(RT.selected, on, series)
	if not n then SK:Print("Couldn't change it: %s.", tostring(why))
	else SK:Print("Soft reserves are now %s for %d %s.", on and "on" or "off", n, n == 1 and "raid" or "raids") end
	RT:Refresh()
end

function RT:SetKind(vo, series)
	local n, why = Board:SetVoluntary(RT.selected, vo, series)
	if not n then SK:Print("Couldn't change it: %s.", tostring(why))
	else SK:Print("%d %s now %s.", n, n == 1 and "raid is" or "raids are", vo and "voluntary" or "mandatory") end
	RT:Refresh()
end

function RT:DetailOptions()
	local items = {
		{ text = "Copy the line-up as text", onClick = function() RT:CopyLineUp() end },
		{ text = "Copy for Discord", onClick = function() RT:CopyDiscord() end },
	}
	if Board.OfficerView() and RT.selected then
		items[#items + 1] = { text = "Post with the Discord bot", onClick = function() RT:CopyBot() end }
		items[#items + 1] = { text = "Import sign-ups from Discord", onClick = function() RT:ImportDiscord() end }
	end
	if RT.Manage() and RT.selected then
		local board0 = Board:Get()
		local ev0 = board0 and board0.events[RT.selected]
		-- v0.16.0: a weekly series.
		local later = board0 and #Board.SeriesFrom(board0, RT.selected) or 0
		-- v0.18.21: mandatory or voluntary (officers' raids).
		if Board.OfficerView() then
			for _, it in ipairs(RT.KindItems(ev0, later)) do
				items[#items + 1] = { text = it.text, onClick = function() RT:SetKind(it.vo, it.series) end }
			end
			-- v0.18.23: soft reserves on or off.
			for _, it in ipairs(RT.ReserveItems(ev0, later)) do
				items[#items + 1] = { text = it.text, onClick = function() RT:SetSR(it.on, it.series) end }
			end
		end
		-- v0.18.37: move it (and the rest of its series) before it starts.
		for _, it in ipairs(RT.MoveItems(ev0, later, Compat.Now())) do
			items[#items + 1] = { text = it.text, onClick = function() RT:StartMove(RT.selected, it.series) end }
		end
		items[#items + 1] = { text = "Cancel this " .. Board.Kind(ev0), onClick = function()
			local ok, why = Board:Cancel(RT.selected)
			if not ok then SK:Print("Couldn't cancel: %s.", tostring(why)) end
			RT.selected = nil
			RT:Refresh()
		end }
		if later > 1 then
			items[#items + 1] = { text = "Cancel this and the " .. (later - 1) .. " later in the series", onClick = function()
				local n = Board:CancelSeries(RT.selected)
				SK:Print("Cancelled %d raids.", n)
				RT.selected = nil
				RT:Refresh()
			end }
		end
	end
	return items
end

function RT:CopyLineUp()
	local board = Board:Get()
	local ev = board and RT.selected and board.events[RT.selected]
	if not ev then return end
	local rows, sum = Board.LineUp(board, ev, RT.Ctx(ev))
	SK.DebugWindow:ShowText("Raid line-up", Board.Text(ev, rows, sum))
end

-- v0.19.16: Open, not Select: Select only switches pages, so from a pop-up
-- with the window closed nothing would show.
function RT:ShowRaid(id)
	RT.selected = id
	SK.DB.settings.raidsView = "upcoming"
	SK.MainFrame:Open("raids")
end

-- v0.19.15: ev = the raid a line-up is for: whoever can't arrange it (or
-- anyone, with public) gets In and Bench only once they're locked.
function RT.Ctx(ev, public)
	local ctx = Board.Ctx()
	ctx.hide = ev ~= nil and (public or not Board.ManageView(ev)) or false
	return ctx
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
function RT:Description()
	if RT.View(Board.OfficerView()) == "calendar" then
		-- v0.18.37: moving a raid.
		local board = RT.moving and Board:Get()
		local ev = board and board.events[RT.moving.id]
		if ev then
			return "Moving " .. Board.EventName(ev, true) .. " (" .. Board.When(ev.at) ..
				"): click its new day, pick the time, then Move here."
		end
		return Board.OfficerView() and "Click a day to make a raid or a group on it, or to mark yourself away."
			or "Click a day to mark yourself away, or to make a group on it (an alt run, UBRS, a world tour…)."
	end
	if Board.OfficerView() then return "Guild raids, sign-ups and attendance (officer tools on: /sr officer turns them off)" end
	return "Guild raids made by officers, and dungeon groups anyone can make. Sign up so they know who's coming."
end

function RT:RefreshUpcoming(board, now, me)
	local rows = RT.EventRows(board or Board.New(), now, me)
	local found = false
	for _, r in ipairs(rows) do if r.id == RT.selected then found = true end end
	if not found then RT.selected = rows[1] and rows[1].id or nil end
	self.events:SetItems(rows)
	self.events:SetSelected(function(r) return r.id == RT.selected end)
	self.events:SetEmptyText(Board.OfficerView() and "No raids yet. Make one on the Calendar: click a day."
		or "No raids yet. Officers make raids; anyone can make a dungeon group on the Calendar.")

	local ev = board and RT.selected and board.events[RT.selected]
	local shown = ev ~= nil
	for _, f in ipairs({ self.title, self.sub, self.options, self.role, self.mine, self.counts, self.ready, self.lineup,
		self.answerLabel, self.inviteText, self.inviteHover }) do
		f:SetShown(shown)
	end
	local officer = Board.OfficerView()
	self.movedText:SetShown(false)
	self.inviteBtn:SetShown(false)
	for _, c in ipairs(self.inviteKeys) do c:SetShown(false) end
	for _, c in ipairs(self.keyChips) do c:SetShown(shown and officer) end
	self.officerLabel:SetShown(shown and officer)
	self.reserveBtn:SetShown(false)
	for _, b in ipairs(self.signButtons) do b:SetShown(shown) end
	self.empty:SetShown(not shown)
	if not shown then
		self.empty:SetText(#rows == 0 and "When a raid is made it shows here, and you can sign up with one click." or "")
		return
	end
	local creator = SK.Identity:Member(ev.by)
	local keys = Board.Keys(ev)
	local size = Board.SizeText(ev)
	self.title:SetText((Board.EventName(ev, #keys > 1) .. (size and (" (" .. size .. ")") or "")):upper())
	local on = {}
	for _, k in ipairs(keys) do on[k] = true end
	for _, c in ipairs(self.keyChips) do c:SetActive(on[c.value] == true) end
	-- v0.18.21: mandatory or voluntary, for everyone to see.
	-- v0.18.37: "moved from …" so nobody misses a moved raid.
	-- v0.19.8: on its own line when they don't all fit on one.
	local moved = Board.MovedText(ev)
	local rest = "  ·  " .. RT.KindText(ev) ..
		(creator and ("  ·  made by " .. Theme.ClassText(creator.name, creator.class)) or "")
	self.sub:SetText(Board.When(ev.at) .. (moved and Theme.Paint("spark", "  ·  " .. moved) or "") .. rest)
	local two = moved ~= nil and W.TextWidth(self.sub) > RT.RIGHT_W
	-- Two lines start right under the title, so they end above "Your answer".
	self.sub:ClearAllPoints()
	self.sub:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, two and 0 or -SP.xs)
	if two then
		self.sub:SetText(Board.When(ev.at) .. rest)
		self.movedText:SetText((moved:gsub("^m", "M")))
		self.movedText:SetShown(true)
	end
	local mine = Board.SignupOf(board, ev.id, me)
	for _, b in ipairs(self.signButtons) do
		b.active = mine ~= nil and mine.s == b.status
		b:Paint("rest")
	end
	self.role:Refresh()
	-- Reserve loot: signed up or tentative, and the instances are decided.
	-- v0.18.23: not while soft reserves are off for the raid.
	local canReserve = mine ~= nil and (mine.s == "y" or mine.s == "t") and #keys > 0 and not ev.x
		and not Board.ReservesOff(ev) and SK.Reserves.EventPicks(SK.Reserves:State(), ev) > 0 -- v0.18.33
	self.reserveBtn:SetShown(canReserve)
	if canReserve then
		local R = SK.Reserves
		local picks = #R:MyPicks(ev.id)
		self.reserveBtn:SetText(string.format("Reserve loot  %d/%d", picks, R.EventPicks(R:State(), ev)))
	end
	-- v0.19.15: my own line is what everyone sees, for officers too.
	local myGroup, myKey = SK.RaidGroups.SeenGroup(board, ev, me or "")
	if myKey then myGroup = RT.RunWords(myGroup, SK.RaidGroups.Groups(myKey), SK.RaidGroups.Runs(ev, myKey)) end
	self.mine:SetText(RT.MineText(mine, SK.RaidGroups.SeenPlace(board, ev, me or ""), myGroup,
		RT.SeenJobs(board, ev, me or ""), Board.IsVoluntary(ev)))
	local rows2, sum = Board.LineUp(board, ev, RT.Ctx(ev))
	-- v0.19.0: numbered in invite order, by the rules for the raid picked;
	-- another raid (v0.19.4: or the night's other one) starts unsorted.
	local IO, G = SK.InviteOrder, SK.RaidGroups
	local key = RT.InviteKey(keys, RT.grpKey)
	local runs = key and G.Runs(ev, key) or 1
	-- "Other group": any size, so no fixed needs.
	local needs = key and not Board.Raid(key).noLoot and IO.Needs(key, runs) or nil
	local inv = IO.Build(rows2, needs, ev.at, G.PlanFor(rows2))
	inv.key, inv.runs, inv.needs, inv.several = key, runs, needs, #keys > 1
	rows2, RT.invite, RT.fullAt = inv.list, inv, nil
	for i = 1, inv.full and #rows2 or 0 do if rows2[i].invite.picked then RT.fullAt = rows2[i].guid end end
	local for_ = ev.id .. "@" .. (key or "")
	if RT.inviteFor ~= for_ then RT.inviteFor, self.lineup.sortCol = for_, nil end
	for _, c in ipairs(self.inviteKeys) do
		c:SetShown(#keys > 1 and on[c.value] == true)
		c:SetActive(c.value == key)
	end
	-- v0.16.2: players away that day who didn't answer, after everyone else.
	local awayRows = Board.AwayRows(board, ev, RT.Ctx(), rows2, Board.OfficerView() and SK.OfficerDir:Get() or nil)
	for _, r in ipairs(awayRows) do rows2[#rows2 + 1] = r end
	-- v0.18.1 (officers: "which people with Trial Raider rank haven't signed
	-- yet"): Raider and Trial Raider ranks with no answer, last.
	if Board.OfficerView() then
		for _, r in ipairs(Board.NoAnswerRows(board, ev, RT.Ctx(), rows2)) do rows2[#rows2 + 1] = r end
	end
	self.counts:SetStats(RT.LineUpFigures(sum))
	self.ready:SetText(RT.LineUpCaption(sum, rows2))
	self.lineup:SetItems(rows2) -- sorting it also places the line above it
end

-- The line above the list: what's missing on the left; on the right the
-- night's raids (several only) and Invite order (sorted by a column only).
-- The text gets the room that's left.
function RT:PlaceInvite()
	if not RT.invite or not self.lineup:IsShown() then return end
	local used, prev = 0, nil
	local function put(b)
		b:ClearAllPoints()
		if prev then b:SetPoint("RIGHT", prev, "LEFT", -SP.xs, 0) else b:SetPoint("TOPRIGHT", 0, -RT.LINEUP_Y) end
		used, prev = used + b:GetWidth() + SP.xs, b
	end
	if self.inviteBtn:IsShown() then put(self.inviteBtn) end
	for i = #self.inviteKeys, 1, -1 do
		if self.inviteKeys[i]:IsShown() then put(self.inviteKeys[i]) end
	end
	local room = RT.RIGHT_W - used - (prev and SP.xs or 0)
	self.inviteText:SetWidth(room)
	self.inviteText:SetText(RT.InviteText(RT.invite, room, function(t)
		self.inviteText:SetText(t)
		return W.TextWidth(self.inviteText)
	end, Board.OfficerView()))
end

function RT:RefreshAttendance(now)
	local s = SK.DB.settings
	local mode = (s.attView == "totals" or s.attView == "raids") and s.attView or "players"
	local days = s.attDays or 30
	local store = Att:Store() or {}
	local list = Att.Sorted(store)
	local guild = SK.DBM:Guild()
	local joined = Att.Joined(guild and guild.members)
	if not RT.record or not store[RT.record] then RT.record = Att.checking and Att.checking.id or (list[1] and list[1].id) end
	local rec = RT.record and store[RT.record]
	self.recording:SetText(RT.RecordingText(Att.checking, now, mode == "raids" and rec or nil))
	for _, c in ipairs(self.modeChips) do c:SetActive(c.value == mode) end
	for _, c in ipairs(self.dayChips) do
		c:SetShown(mode == "totals")
		c:SetActive(c.value == days)
	end
	self.countChip:SetShown(mode == "raids" and rec ~= nil)
	self.countChip:SetActive(rec ~= nil and Att.NotCounted(rec))
	self.players:SetShown(mode == "players")
	self.records:SetShown(mode == "raids")
	self.people:SetShown(mode == "raids")
	self.totals:SetShown(mode == "totals")
	if mode == "raids" then
		self.records:SetItems(list)
		self.records:SetSelected(function(r) return r.id == RT.record end)
		local rows = rec and Att.Rows(rec) or {}
		for _, r in ipairs(rows) do r.recAt, r.out = rec.at, Att.NotCounted(rec) end
		self.people:SetItems(rows)
	elseif mode == "players" then
		self.players:SetItems(#list > 0 and Att.PlayerRows(list, (SK.RosterTab:PlanRows()), now, joined) or {})
	else
		self.totals:SetItems(Att.Totals(Att.Sorted(store, days > 0 and (now - days * 86400) or nil), joined))
	end
end

function RT:Refresh()
	if not self.page then return end
	local officer = Board.OfficerView()
	for _, t in ipairs(self.views.tabs) do t:SetShown(not RT.OFFICER_VIEWS[t.key] or officer) end
	local view = RT.View(officer)
	self.views:SetActive(view)
	self.upcoming:SetShown(view == "upcoming")
	self.attPage:SetShown(view == "attendance")
	self.calPage:SetShown(view == "calendar")
	self.grpPage:SetShown(view == "groups")
	self.asgPage:SetShown(view == "assign")
	if view ~= "groups" then RT:CancelCarry() end
	if view ~= "calendar" then
		RT:CloseDay()
		RT.moving = nil -- v0.18.37
	end
	if SK.MainFrame.current == "raids" then SK.MainFrame:UpdateHeader() end
	local now = Compat.Now()
	if view == "upcoming" then
		self:RefreshUpcoming(Board:Get(), now, Compat.PlayerGUID())
	elseif view == "groups" then
		self:RefreshGroups(now)
	elseif view == "assign" then
		self:RefreshAssign(now)
	elseif view == "calendar" then
		self:RefreshCalendar(now)
	else
		self:RefreshAttendance(now)
	end
end

---------------------------------------------------------------------------
-- Groups page (v0.11.0): the raid's groups of five. Officers drag a name
-- (or click it, then click where it goes) into a group, onto the Bench or
-- back to Available; dropping on someone swaps the two. Right-click marks
-- late, leaving early, absent. Everyone else sees it read-only.
---------------------------------------------------------------------------
RT.GRP_SIDE_W = 220 -- v0.19.4: was 200; room for name, role and answer
RT.GRP_W = S.contentW - RT.GRP_SIDE_W - SP.s
RT.GRP_COLS = 4
RT.GRP_ROW = 18
RT.GRP_BOX_H = RT.GRP_ROW * (SK.RaidGroups.SIZE + 1) + SP.xs
RT.GRP_LOCK_H = S.controlSmall + 2 -- v0.19.15: the lock line under a run
local ROLE_LETTER = { TANK = "T", HEALER = "H", DPS = "D" }
local MARK_TONE = { l = "spark", e = "spark", a = "bad" }

-- One player's line: name in class colour, role letter, mark. Pure.
function RT.SlotText(r)
	if not r then return Theme.Paint("faint", "empty") end
	local mark = r.mark and r.mark ~= "" and (" " .. Theme.Paint(MARK_TONE[r.mark], SK.RaidGroups.MARK_SHORT[r.mark])) or ""
	if r.away then mark = mark .. " " .. Theme.Paint("bad", "away") end
	return Theme.ClassText(r.name, r.class) .. " " .. Theme.Paint(r.roleGuess and "faint" or "dim", ROLE_LETTER[r.role or ""] or "?") .. mark
end

-- v0.19.15: where the group boxes go, and under each run its lock line
-- (locks). per = groups per run. Offsets from the first box. Pure.
function RT.GroupSpots(per, runs, locks)
	local colW, y, out = math.floor(RT.GRP_W / RT.GRP_COLS), 0, { boxes = {}, locks = {} }
	local count, first = per * runs, 1
	while first <= count do
		local last = math.min(count, first + RT.GRP_COLS - 1)
		for g = first, last do out.boxes[g] = { x = (g - first) * colW, y = y } end
		y = y + RT.GRP_BOX_H + SP.xs
		local ends = false
		for g = first, last do
			if locks and g % per == 0 then
				local from = math.max(first, g - per + 1)
				out.locks[g / per] = { x = (from - first) * colW, y = y, w = (g - from + 1) * colW - SP.xs }
				ends = true
			end
		end
		y = y + (ends and RT.GRP_LOCK_H or 0) + SP.xs
		first = last + 1
	end
	return out
end

-- The lock's button and the words beside it. Pure.
function RT.LockText(run, runs, locked)
	local what = runs > 1 and ("run " .. run) or "raid"
	return (locked and "Unlock " or "Lock ") .. what,
		locked and Theme.Paint("good", "Everyone sees it") or Theme.Paint("spark", "Only officers see it")
end

-- What the line under the menu says. per/runs (v0.18.15): groups per run.
-- shown (v0.19.15) = every run is locked.
function RT.GroupsHint(officer, mine, per, runs, shown)
	if officer then
		-- v0.19.4: shorter (it was cut off in game).
		return "Drag a name to where it goes, or click it and then the place. Right-click: late, leaving early, absent."
	end
	if mine and mine > 0 and (runs or 1) > 1 then
		local run, g = SK.RaidGroups.RunOf(mine, per)
		return "You're in run " .. run .. ", group " .. g .. "."
	end
	if mine and mine > 0 then return "You're in group " .. mine .. "." end
	if shown == false then return "The groups aren't final yet. You'll see yours here once the officers lock it." end
	return "Officers and raid leaders arrange the groups; you'll see yours here."
end

-- v0.19.0: what Auto-fill or Reset did. Pure.
function RT.FillText(what, placed, benched, out)
	if not placed then return tostring(benched) end
	local short = out and #out.missing > 0 and ("  Missing: " .. table.concat(out.missing, ", ", 1, math.min(3, #out.missing)) ..
		(#out.missing > 3 and (", +" .. (#out.missing - 3)) or "") .. ".") or ""
	return string.format("%s: %s placed%s.%s", what, Theme.Count(placed, "player"),
		benched > 0 and (", " .. benched .. " on the bench") or "", short)
end

-- v0.19.4: the right-hand text on an Available or Bench row: role letter,
-- the player's answer (or "No group": In, but not in a group) and a late /
-- away mark. Pure.
function RT.SideText(r)
	local mark = r.mark and r.mark ~= "" and (" " .. Theme.Paint(MARK_TONE[r.mark], SK.RaidGroups.MARK_SHORT[r.mark])) or ""
	if r.away then mark = mark .. " " .. Theme.Paint("bad", "away") end
	local answer = r.place == "i" and Theme.Paint("spark", "No group")
		or Theme.Paint(STATUS_TONE[r.status] or "dim", Board.STATUS_NAME[r.status] or "")
	return Theme.Paint(r.roleGuess and "faint" or "dim", ROLE_LETTER[r.role or ""] or "?") .. "  " .. answer .. mark
end

-- v0.19.4: rows by answer (In without a group, signed up, tentative, can't
-- come), otherwise in the order they came. Pure.
function RT.ByAnswer(...)
	local parts, out = { i = {}, y = {}, t = {}, n = {} }, {}
	for _, rows in ipairs({ ... }) do
		for _, r in ipairs(rows) do table.insert(r.place == "i" and parts.i or parts[r.status] or parts.n, r) end
	end
	for _, k in ipairs({ "i", "y", "t", "n" }) do
		for _, r in ipairs(parts[k]) do out[#out + 1] = r end
	end
	return out
end

-- v0.18.15: a group box's title. Pure. "Grp" since v0.19.4: "Run 1 ·
-- Group 1" was cut off in game.
function RT.GroupTitle(g, L)
	if (L.runs or 1) > 1 then
		local run, n = SK.RaidGroups.RunOf(g, L.per)
		return "Run " .. run .. " · Grp " .. n
	end
	return "Group " .. g
end

-- v0.18.15: the Runs menu (officers): how many runs, and which one I lead
-- for Invite & arrange. Pure apart from the callbacks.
function RT.RunItems(ev, key, lead, setRuns, setLead)
	local G = SK.RaidGroups
	local raid = Board.Raid(key)
	local runs, out = G.Runs(ev, key), {}
	for n = 1, G.MaxRuns(key) do
		out[#out + 1] = { text = n == 1 and "One run" or (n .. " runs, " .. n * (raid and raid.size or G.Groups(key) * G.SIZE) ..
			" players"), checked = n == runs, onClick = function() setRuns(n) end }
	end
	if runs > 1 then
		for k = 1, runs do
			out[#out + 1] = { text = "I lead run " .. k .. " (Invite & arrange)", checked = lead == k, onClick = function() setLead(k) end }
		end
	end
	return out
end

-- The run Invite & arrange works on: the one picked, else the one I'm in.
function RT:LeadRun(sid)
	local pick = RT.grpLead and RT.grpLead[sid]
	return pick or SK.RaidGroups:MyRun(RT.selected, RT.grpKey)
end

-- The upcoming raids, for the Groups and Assignments menus.
function RT.RaidItems()
	local out, now = {}, Compat.Now()
	for _, e in ipairs(Board.Upcoming(Board:Get() or Board.New(), now)) do
		out[#out + 1] = { value = e.id, text = Board.ShortWhen(e.at, now) .. "  " .. Board.EventName(e, true) }
	end
	return out
end

local function dropTarget(frame, target)
	frame.drop = target
	RT.dropTargets[#RT.dropTargets + 1] = frame
end

function RT:BuildGroups(page, top)
	local gp = CreateFrame("Frame", nil, page)
	gp:SetPoint("TOPLEFT", 0, top)
	gp:SetPoint("BOTTOMRIGHT")
	gp:Hide()
	self.grpPage = gp
	RT.dropTargets = {}
	self.grpMenu = W.Menu(gp, {
		width = 260,
		items = RT.RaidItems,
		get = function() return RT.selected end,
		set = function(v) RT.selected, RT.setupMsg = v, nil; RT:Refresh() end,
	})
	self.grpMenu:SetPoint("TOPLEFT", 0, 0)
	-- Officers: set the game's group up from the plan, one step per press.
	self.grpSetup = W.Button(gp, "Invite & arrange", nil, S.control, function(b)
		-- v0.18.15: with several runs, the run I lead (ask once).
		local L = RT.grpLayout
		if L and L.runs > 1 then
			local run = RT:LeadRun(L.sid)
			if not run then
				local items = {}
				for k = 1, L.runs do
					items[#items + 1] = { text = "I lead run " .. k, onClick = function()
						RT.grpLead = RT.grpLead or {}
						RT.grpLead[L.sid] = k
						RT.setupMsg = SK.RaidGroups:Setup(RT.selected, RT.grpKey, k)
						RT:Refresh()
					end }
				end
				return RT.runMenu:Open(b or RT.grpSetup, items)
			end
			RT.setupMsg = SK.RaidGroups:Setup(RT.selected, RT.grpKey, run)
			return RT:Refresh()
		end
		RT.setupMsg = SK.RaidGroups:Setup(RT.selected, RT.grpKey)
		RT:Refresh()
	end, "primary")
	self.grpSetup:SetPoint("TOPRIGHT", 0, 0)
	self.grpFill = W.Button(gp, "Auto-fill", nil, S.control, function()
		RT.setupMsg = RT.FillText("Auto-fill", SK.RaidGroups:Fill(RT.selected, RT.grpKey))
		RT:Refresh()
	end)
	self.grpFill:SetPoint("RIGHT", self.grpSetup, "LEFT", -SP.s, 0)
	self.grpFill.tooltip = "Fills the empty spots in invite order: what the raid needs first (tanks, healers, one of each class, " ..
		"a DPS Priest; main spec first), then guild rank for sign-ups at least 72 hours ahead, then who signed up first. Nobody marked away. " ..
		"What you've placed stays."
	-- v0.19.0: undo moves by hand.
	self.grpReset = W.Button(gp, "Reset order", nil, S.control, function(b)
		RT.runMenu:Open(b or RT.grpReset, {
			{ text = "Clear and fill in invite order", onClick = function()
				RT.setupMsg = RT.FillText("Reset", SK.RaidGroups:Reset(RT.selected, RT.grpKey))
				RT:Refresh()
			end },
			{ text = "Cancel", onClick = function() end },
		})
	end)
	self.grpReset:SetPoint("RIGHT", self.grpFill, "LEFT", -SP.s, 0)
	self.grpReset.tooltip = "Undoes every move made by hand: clears these groups and the Bench, then fills them in invite order. Asks first."
	self.grpSetup.tooltip = "Invites everyone in these groups who is online (not the Bench or Available), " ..
		"makes it a raid, then moves everyone into their group. " ..
		"Press it again after each step (the game asks for a press to make a raid)."
	self.grpCounts = Theme.Text(gp, "small", "dim")
	-- v0.19.0: on its own line, left of the chips (it was cut off).
	self.grpCounts:SetPoint("TOPLEFT", 0, -(S.control + SP.s))
	self.grpCounts:SetJustifyH("LEFT")
	self.grpCounts:SetWordWrap(false)
	-- v0.14.0: a night with several instances has groups per instance.
	self.grpKeys = {}
	local kprev
	local avail = {}
	for _, r in ipairs(Board.Instances()) do if not r.noLoot then avail[#avail + 1] = r end end -- v0.18.8
	for i = #avail, 1, -1 do
		local r = avail[i]
		local c = W.Chip(gp, r.short or r.name, function()
			RT.grpKey = r.key
			RT:CancelCarry()
			RT:Refresh()
		end)
		c.value = r.key
		c.tooltip = "Groups for " .. r.name .. " (this night has more than one raid)."
		if kprev then c:SetPoint("RIGHT", kprev, "LEFT", -SP.xxs, 0) else c:SetPoint("TOPRIGHT", 0, -(S.control + SP.xs)) end
		self.grpKeys[#self.grpKeys + 1] = c
		kprev = c
	end
	self.grpKeysLeft = kprev
	-- v0.18.15: Runs (officers): a second team for the same instance.
	RT.runMenu = W.PopMenu(gp, 250)
	self.grpRuns = W.Chip(gp, "+ Run", function(c)
		local L, ev = RT.grpLayout, RT.selected and (Board:Get() or Board.New()).events[RT.selected]
		if not L or not ev then return end
		RT.runMenu:Open(c or self.grpRuns, RT.RunItems(ev, L.key, RT:LeadRun(L.sid), function(n)
			local ok, why = SK.RaidGroups:SetRuns(RT.selected, L.key, n)
			RT.setupMsg = not ok and why or nil
			RT:Refresh()
		end, function(k)
			RT.grpLead = RT.grpLead or {}
			RT.grpLead[L.sid] = k
			RT:Refresh()
		end))
	end)
	self.grpRuns.tooltip = "Run this instance with more than one team tonight (two Barrow Deeps tens, say). " ..
		"Each run gets its own groups; Auto-fill shares tanks and healers between them."
	self.grpHint = Theme.Text(gp, "small", "faint")
	self.grpHint:SetPoint("TOPLEFT", 0, -(S.control + SP.s + 20))
	self.grpHint:SetPoint("RIGHT", 0, 0)
	self.grpHint:SetJustifyH("LEFT")
	self.grpHint:SetWordWrap(false)
	local y0 = S.control + SP.s + 20 + 16 + SP.s
	local colW = math.floor(RT.GRP_W / RT.GRP_COLS)
	RT.grpTop = y0
	self.grpBoxes = {}
	for g = 1, SK.RaidGroups.MAX_GROUPS do
		local box = CreateFrame("Frame", nil, gp)
		box:SetSize(colW - SP.xs, RT.GRP_BOX_H) -- placed by RefreshGroups
		Theme.Panel(box, { bg = "surface", border = "line" })
		box:EnableMouse(true)
		box.count = Theme.Text(box, "label", "dim")
		box.count:SetPoint("TOPRIGHT", -SP.s, -SP.xxs - 1)
		box.title = Theme.Text(box, "label", "dim")
		box.title:SetPoint("TOPLEFT", SP.s, -SP.xxs - 1)
		box.title:SetPoint("TOPRIGHT", box.count, "TOPLEFT", -SP.xs, 0)
		box.title:SetJustifyH("LEFT")
		box.title:SetWordWrap(false)
		box.title:SetText("Group " .. g)
		box:SetScript("OnMouseUp", function(selfBox, button)
			if button == "LeftButton" and RT.carry then RT:DropOn(selfBox.drop) end
		end)
		dropTarget(box, { kind = "group", n = g })
		box.slots = {}
		for i = 1, SK.RaidGroups.SIZE do
			local b = CreateFrame("Button", nil, box)
			b:SetHeight(RT.GRP_ROW)
			-- v0.18.16: top corners only, so each row is its own strip
			-- (a side point would pin it to the box's middle too).
			b:SetPoint("TOPLEFT", SP.xs, -(RT.GRP_ROW * i))
			b:SetPoint("TOPRIGHT", -SP.xs, -(RT.GRP_ROW * i))
			b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			b:RegisterForDrag("LeftButton")
			b.hl = b:CreateTexture(nil, "BACKGROUND")
			b.hl:SetAllPoints()
			Theme.Solid(b.hl, "accent", Theme.ALPHA.selected)
			b.hl:Hide()
			b.text = Theme.Text(b, "small", "text")
			b.text:SetPoint("LEFT", SP.xs, 0)
			b.text:SetPoint("RIGHT", -SP.xxs, 0)
			b.text:SetJustifyH("LEFT")
			b.text:SetWordWrap(false)
			b:SetScript("OnClick", function(selfB, button) RT:SlotClick(selfB.item, selfB.drop, button) end)
			b:SetScript("OnDragStart", function(selfB) if selfB.item then RT:StartCarry(selfB.item, true) end end)
			b:SetScript("OnDragStop", function() RT:StopDrag() end)
			b:SetScript("OnEnter", function(selfB) RT:SlotTip(selfB, selfB.item) end)
			b:SetScript("OnLeave", function() GameTooltip:Hide() end)
			b.item = false
			dropTarget(b, { kind = "group", n = g, slot = true })
			box.slots[i] = b
		end
		self.grpBoxes[g] = box
	end
	-- v0.19.15: a lock under each run's groups.
	self.grpLocks = {}
	for run = 1, SK.RaidGroups.MAX_RUNS do
		local lock = { chip = W.Chip(gp, "Lock", function()
			local L = RT.grpLayout
			if not L then return end
			RT:CancelCarry()
			local ok, why = SK.RaidGroups:SetLock(RT.selected, L.key, run, not L.locked[run])
			if not ok then SK:Print("Couldn't change the lock: %s.", tostring(why)) end
			RT:Refresh()
		end), text = Theme.Text(gp, "small", "faint") }
		lock.chip.tooltip = "Members see who's In (and their group) only once it's locked, and who's on the Bench once " ..
			"everything is. Officers can still move people in a locked group: everyone sees it at once. " ..
			"Auto-fill and Reset order leave it alone."
		lock.text:SetWordWrap(false)
		lock.chip:Hide()
		self.grpLocks[run] = lock
	end
	-- Right side: Available (signed up, not placed) and Bench.
	local side = CreateFrame("Frame", nil, gp)
	side:SetPoint("TOPLEFT", RT.GRP_W + SP.s, -y0)
	side:SetPoint("BOTTOMRIGHT")
	local function sideList(title, kind)
		local l = W.List(side, {
			columns = { { key = "name", title = title, width = RT.GRP_SIDE_W - SP.m } },
			setCell = function(fs, r) fs:SetText(Theme.ClassText(r.name, r.class)) end,
			onClick = function(r, button) RT:SlotClick(r, { kind = kind }, button) end,
			onEnter = function(row, r) RT:SlotTip(row, r) end,
			decorate = function(row)
				row:RegisterForDrag("LeftButton")
				row:SetScript("OnDragStart", function(selfRow) if selfRow.item then RT:StartCarry(selfRow.item, true) end end)
				row:SetScript("OnDragStop", function() RT:StopDrag() end)
				-- v0.19.4: the answer on the right; the name gets the rest.
				row.stat = Theme.Text(row, "micro", "dim")
				row.stat:SetPoint("RIGHT", -SP.xs, 0)
				row.stat:SetWordWrap(false)
				local name = row.cells[1]
				Theme.Font(name, "small", "text")
				name:ClearAllPoints()
				name:SetPoint("LEFT", SP.s, 0)
				name:SetPoint("RIGHT", row.stat, "LEFT", -SP.xs, 0)
			end,
			update = function(row, r) row.stat:SetText(RT.SideText(r)) end,
		})
		l:EnableMouse(true)
		l:SetScript("OnMouseUp", function(selfL, button) if button == "LeftButton" and RT.carry then RT:DropOn(selfL.drop) end end)
		dropTarget(l, { kind = kind })
		return l
	end
	self.grpAvail = sideList("Available", "available")
	self.grpAvail:SetPoint("TOPLEFT")
	self.grpAvail:SetPoint("TOPRIGHT")
	self.grpAvail:SetHeight(230)
	self.grpBench = sideList("Bench", "bench")
	self.grpBench:SetPoint("TOPLEFT", self.grpAvail, "BOTTOMLEFT", 0, -SP.s)
	self.grpBench:SetPoint("BOTTOMRIGHT")
	self.grpEmpty = Theme.Text(gp, "body", "dim")
	self.grpEmpty:SetPoint("TOPLEFT", 0, -y0)
	self.grpEmpty:SetWidth(RT.GRP_W)
	self.grpEmpty:SetJustifyH("LEFT")
	self.grpEmpty:SetWordWrap(true)
	-- The name that follows the cursor while dragging.
	local drag = CreateFrame("Frame", nil, UIParent)
	drag:SetSize(160, RT.GRP_ROW)
	drag:SetFrameStrata("TOOLTIP")
	Theme.Panel(drag, { bg = "raised", border = "accent" })
	drag.text = Theme.Text(drag, "small", "text")
	drag.text:SetPoint("LEFT", SP.xs, 0)
	drag:Hide()
	drag:SetScript("OnUpdate", function(selfD)
		local x, y = GetCursorPosition()
		local sc = UIParent:GetEffectiveScale()
		selfD:ClearAllPoints()
		selfD:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / sc + 12, y / sc - 8)
	end)
	self.grpDrag = drag
	gp:SetScript("OnHide", function() RT:CancelCarry() end)
end

function RT:SlotTip(owner, r)
	if not r then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	Theme.TipLine(GameTooltip, Theme.ClassText(r.name, r.class))
	Theme.TipLine(GameTooltip, r.statusName .. (r.role and ("  ·  " .. SK.Data.ROLE_NAMES[r.role]) or "") ..
		(r.mark and r.mark ~= "" and ("  ·  " .. SK.RaidGroups.MARK_NAME[r.mark]) or ""), "dim")
	if r.ilvl then Theme.TipLine(GameTooltip, string.format("Item level %.0f%s", r.ilvl, r.tree and ("  ·  " .. r.tree) or ""), "dim") end
	if RT.Manage() then
		Theme.TipLine(GameTooltip, "Drag (or click) to move. Right-click: late, leaving early, absent.", "accent", true)
	end
	GameTooltip:Show()
end

-- Officers: pick a player up (drag, or a click), put them down on a click.
function RT:StartCarry(r, dragging)
	if not RT.Manage() or not RT.selected then return end
	RT.carry = { guid = r.guid, name = r.name }
	RT.dragging = dragging and true or false
	if dragging then
		self.grpDrag.text:SetText(RT.SlotText(r))
		self.grpDrag:Show()
	end
	RT:Refresh()
end

function RT:CancelCarry()
	RT.carry, RT.dragging = nil, false
	if self.grpDrag then self.grpDrag:Hide() end
end

-- Drag ended: drop on whatever is under the cursor (a filled slot first,
-- so dropping on a player swaps), else nothing.
function RT:StopDrag()
	if not RT.carry then return end
	self.grpDrag:Hide()
	local best
	for _, f in ipairs(RT.dropTargets) do
		if f:IsVisible() and f:IsMouseOver() and (not best or (f.drop.slot and not best.drop.slot)) then best = f end
	end
	if best then
		local onto = type(best.item) == "table" and best.item.guid or nil
		if best.drop.kind == "group" and not best.drop.slot and type(best.slots) == "table" then
			-- v0.18.16: on a group but not on a row: the row level with the
			-- cursor, so letting go over a player swaps with them.
			local i = RT.RowAt(best:GetTop(), RT.CursorY(best), RT.GRP_ROW, #best.slots)
			local r = i and best.slots[i].item
			if type(r) == "table" then onto = r.guid end
		end
		RT:DropOn(best.drop, onto)
	else
		RT:CancelCarry()
		RT:Refresh()
	end
end

-- v0.18.16: which row of a group box is level with y (screen units, the
-- box's top at `top`, rows of `row` from one row below the top), or nil.
-- Pure.
function RT.RowAt(top, y, row, size)
	if type(top) ~= "number" or type(y) ~= "number" or not row or row <= 0 then return nil end
	local i = math.floor((top - y) / row)
	if i < 1 then return nil end
	return math.min(i, size)
end

-- The cursor's height in `frame`'s units (the window may be scaled).
function RT.CursorY(frame)
	local _, y = GetCursorPosition()
	local sc = frame:GetEffectiveScale()
	return y and sc and sc > 0 and y / sc or nil
end

function RT:DropOn(target, onto)
	local carry = RT.carry
	RT:CancelCarry()
	if not carry or not target or not RT.selected then return RT:Refresh() end
	local t = { kind = target.kind, n = target.n }
	local ok, why = SK.RaidGroups:Move(RT.selected, carry.guid, t, onto ~= carry.guid and onto or nil, RT.grpKey)
	if ok then return end -- the move itself redrew the page (RAIDS_UPDATED)
	SK:Print("Couldn't move %s: %s.", tostring(carry.name), tostring(why))
	RT:Refresh()
end

-- A click on a player or a slot.
function RT:SlotClick(r, target, button)
	if button == "RightButton" then
		if r and RT.Manage() and RT.selected then
			local ok, why = SK.RaidGroups:CycleMark(RT.selected, r.guid, RT.grpKey)
			if not ok then SK:Print("Couldn't mark them: %s.", tostring(why)) end
			RT:Refresh()
		elseif r then
			SK.CharacterTab:ShowCharacter(r.guid)
		end
		return
	end
	if not RT.Manage() then
		if r then SK.CharacterTab:ShowCharacter(r.guid) end
		return
	end
	if RT.carry then
		if r and r.guid == RT.carry.guid then RT:CancelCarry(); return RT:Refresh() end
		return RT:DropOn(target, r and r.guid or nil)
	end
	if r then RT:StartCarry(r, false) end
end

function RT:RefreshGroups(now)
	local board = Board:Get() or Board.New()
	local me = Compat.PlayerGUID()
	local up = Board.Upcoming(board, now)
	local found = false
	for _, e in ipairs(up) do if e.id == RT.selected then found = true end end
	if not found then RT.selected = up[1] and up[1].id or nil end
	self.grpMenu:Refresh()
	local ev = RT.selected and board.events[RT.selected]
	local officer = Board.ManageView(ev) -- v0.16.8: or this dungeon group's maker
	for _, box in ipairs(self.grpBoxes) do box:Hide() end
	for _, lock in ipairs(self.grpLocks) do lock.chip:Hide(); lock.text:SetText("") end
	self.grpAvail:SetShown(ev ~= nil)
	self.grpBench:SetShown(ev ~= nil)
	self.grpEmpty:SetShown(ev == nil)
	local keys = ev and Board.Keys(ev) or {}
	local want = {}
	for _, k in ipairs(keys) do want[k] = true end
	if not want[RT.grpKey or ""] then RT.grpKey = keys[1] end
	for _, c in ipairs(self.grpKeys) do
		c:SetShown(#keys > 1 and want[c.value] == true)
		c:SetActive(c.value == RT.grpKey)
	end
	-- v0.18.15: the Runs chip sits left of the instance chips.
	local G = SK.RaidGroups
	local showRuns = ev ~= nil and officer and RT.grpKey ~= nil and G.MaxRuns(RT.grpKey) > 1
	self.grpRuns:ClearAllPoints()
	if #keys > 1 then self.grpRuns:SetPoint("RIGHT", self.grpKeysLeft, "LEFT", -SP.s, 0)
	else self.grpRuns:SetPoint("TOPRIGHT", 0, -(S.control + SP.xs)) end
	self.grpRuns:SetShown(showRuns)
	if showRuns then
		local runs = G.Runs(ev, RT.grpKey)
		self.grpRuns:SetText(runs > 1 and ("Runs: " .. runs) or "+ Run")
		self.grpRuns:SetActive(runs > 1)
	end
	self.grpCounts:ClearAllPoints()
	self.grpCounts:SetPoint("TOPLEFT", 0, -(S.control + SP.s))
	if showRuns then self.grpCounts:SetPoint("RIGHT", self.grpRuns, "LEFT", -SP.s, 0)
	elseif #keys > 1 then self.grpCounts:SetPoint("RIGHT", self.grpKeysLeft, "LEFT", -SP.s, 0)
	else self.grpCounts:SetPoint("RIGHT", 0, 0) end
	if ev and #keys == 0 then
		-- To be decided: groups come once the night's instances are picked.
		self.grpAvail:Hide()
		self.grpBench:Hide()
		self.grpEmpty:Show()
		ev = nil
		self.grpEmptyText = officer and "This raid is still to be decided. Pick its instance(s) on the Raids page " ..
			"(the chips next to its title), then arrange the groups here."
			or "This raid is still to be decided. Groups come once the officers pick the instance(s)."
	else
		self.grpEmptyText = nil
	end
	if not ev then
		RT.grpLayout = nil
		self.grpSetup:Hide()
		self.grpFill:Hide()
		self.grpReset:Hide()
		self.grpCounts:SetText("")
		self.grpHint:SetText("")
		self.grpEmpty:SetText(self.grpEmptyText or "No raids yet. When one is made, its groups show here.")
		return
	end
	local rows, sum = Board.LineUp(board, ev, RT.Ctx(ev))
	local L = SK.RaidGroups.Layout(board, ev, rows, RT.grpKey, not officer)
	RT.grpLayout = L
	if L.runs > 1 then
		-- v0.18.15: room for every run of this instance.
		local raid = Board.Raid(L.key)
		sum.size = (raid and raid.size or L.per * G.SIZE) * L.runs
	end
	local marks = {}
	for _, k in ipairs({ "l", "e", "a" }) do
		if L.marks[k] > 0 then marks[#marks + 1] = SK.RaidGroups.MARK_NAME[k] .. " " .. L.marks[k] end
	end
	if (sum.away or 0) > 0 then marks[#marks + 1] = Theme.Paint("bad", "Away " .. sum.away) end
	self.grpCounts:SetText(Board.CountsText(sum) .. (#marks > 0 and ("  ·  " .. table.concat(marks, "  ·  ")) or ""))
	-- v0.19.15: officers see their own group before it's locked too.
	local mine = 0
	for g, list in ipairs(L.groups) do for _, r in ipairs(list) do if r.guid == me then mine = g end end end
	self.grpSetup:SetShown(officer)
	self.grpFill:SetShown(officer)
	self.grpReset:SetShown(officer)
	local lead = L.runs > 1 and RT:LeadRun(L.sid)
	self.grpSetup:SetText(lead and ("Invite & arrange run " .. lead) or "Invite & arrange")
	self.grpHint:SetText(RT.carry and Theme.Paint("accent", "Moving " .. RT.carry.name ..
		": click a group, the Bench or Available. Click them again to stop.")
		or (officer and RT.setupMsg and Theme.Paint("text", RT.setupMsg)) or RT.GroupsHint(officer, mine, L.per, L.runs, G.AllShown(ev)))
	local locks = G.NeedsLock(ev)
	local spots = RT.GroupSpots(L.per, L.runs, locks)
	for run, at in ipairs(spots.locks) do
		local lock = self.grpLocks[run]
		local button, words = RT.LockText(run, L.runs, L.locked[run])
		lock.chip:SetShown(officer)
		lock.chip:SetText(button)
		lock.chip:SetActive(L.locked[run] == true)
		lock.chip:ClearAllPoints()
		lock.chip:SetPoint("TOPLEFT", at.x, -(RT.grpTop + at.y))
		lock.text:ClearAllPoints()
		if officer then lock.text:SetPoint("LEFT", lock.chip, "RIGHT", SP.s, 0)
		else lock.text:SetPoint("TOPLEFT", at.x + SP.xs, -(RT.grpTop + at.y + SP.xs)) end
		lock.text:SetText(officer and words or not L.locked[run] and "Not final yet" or "")
	end
	for g = 1, L.count do
		local box = self.grpBoxes[g]
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", spots.boxes[g].x, -(RT.grpTop + spots.boxes[g].y))
		-- A run members can't see yet: no "0/5", no "empty".
		local hidden = not officer and locks and not L.locked[G.RunOf(g, L.per)]
		box:Show()
		local list = L.groups[g]
		box.title:SetText(RT.GroupTitle(g, L))
		box.count:SetText(hidden and "" or #list .. "/" .. SK.RaidGroups.SIZE)
		Theme.SetBorderColor(box, (g == mine) and "accent" or "line")
		for i, b in ipairs(box.slots) do
			local r = list[i]
			b.item = r or false -- false, not nil: an empty slot
			b.text:SetText(hidden and "" or RT.SlotText(r))
			b.hl:SetShown(r ~= nil and RT.carry ~= nil and r.guid == RT.carry.guid)
		end
	end
	self.grpAvail:SetItems(RT.ByAnswer(L.unplaced, L.available))
	self.grpAvail:SetEmptyText(#rows == 0 and "Nobody has signed up yet." or "Everyone signed up is placed.")
	self.grpAvail:SetSelected(function(r) return RT.carry ~= nil and r.guid == RT.carry.guid end)
	self.grpBench:SetItems(RT.ByAnswer(L.bench))
	self.grpBench:SetEmptyText((officer or G.AllShown(ev)) and "Nobody on the bench." or "Not final yet.")
	self.grpBench:SetSelected(function(r) return RT.carry ~= nil and r.guid == RT.carry.guid end)
end

---------------------------------------------------------------------------
-- Assignments page (v0.11.0): bosses on the left, the picked boss's jobs
-- in the middle, the players In on the right. Officers: type a boss name
-- and Add boss, add a task line, click a line then click names to put
-- them on it (click again to take them off). Right-click deletes.
---------------------------------------------------------------------------
RT.ASG_BOSS_W = 190
RT.ASG_IN_W = 190
RT.ASG_MID_W = S.contentW - RT.ASG_BOSS_W - RT.ASG_IN_W - 2 * SP.l

-- A line's players as text. board and ev (v0.19.15) = only players shown
-- as In to everyone. Pure apart from the roster.
function RT.LinePlayers(l, guild, board, ev)
	local names, hidden = {}, false
	for _, g in ipairs(l.g) do
		local m = guild and guild.members[g]
		if ev and not RT.Everything(ev) and SK.RaidGroups.SeenPlace(board, ev, g) ~= "i" then hidden = true
		else names[#names + 1] = m and Theme.ClassText(m.name, m.class) or "?" end
	end
	if hidden then names[#names + 1] = Theme.Paint("faint", "not final yet") end
	return #names > 0 and table.concat(names, ", ") or Theme.Paint("faint", "nobody yet")
end

function RT:BuildAssign(page, top)
	local ap = CreateFrame("Frame", nil, page)
	ap:SetPoint("TOPLEFT", 0, top)
	ap:SetPoint("BOTTOMRIGHT")
	ap:Hide()
	self.asgPage = ap
	self.asgMenu = W.Menu(ap, {
		width = 240,
		items = RT.RaidItems,
		get = function() return RT.selected end,
		set = function(v) RT.selected, RT.asgBlock, RT.asgLine = v, nil, nil; RT:Refresh() end,
	})
	self.asgMenu:SetPoint("TOPLEFT", 0, 0)
	-- Officers: boss name box, Add boss, Copy from last raid.
	local box = CreateFrame("EditBox", nil, ap)
	box:SetSize(150, S.control)
	box:SetAutoFocus(false)
	box:SetMaxLetters(SK.RaidAssign.NAME_MAX)
	box:SetTextInsets(SP.s, SP.s, 0, 0)
	Theme.Font(box, "body", "text")
	Theme.Panel(box, { bg = "surface", border = "lineStrong" })
	box:SetPoint("LEFT", self.asgMenu, "RIGHT", SP.m, 0)
	box:SetScript("OnEnterPressed", function() RT:AddBoss() end)
	box:SetScript("OnEscapePressed", function(selfB) selfB:ClearFocus() end)
	self.asgName = box
	self.asgAdd = W.Button(ap, "Add boss", nil, S.control, function() RT:AddBoss() end, "primary")
	self.asgAdd:SetPoint("LEFT", box, "RIGHT", SP.s, 0)
	self.asgAdd.tooltip = "Type the boss's name (or Trash) in the box, then Add boss."
	self.asgCopy = W.Button(ap, "Copy last raid", nil, S.control, function()
		local n, why = SK.RaidAssign:CopyLast(RT.selected)
		RT.asgMsg = n > 0 and ("Copied " .. Theme.Count(n, "boss", "bosses") .. " from the last raid.") or tostring(why)
		RT:Refresh()
	end)
	self.asgCopy:SetPoint("LEFT", self.asgAdd, "RIGHT", SP.s, 0)
	self.asgCopy.tooltip = "Copies the bosses and jobs from the last raid of the same kind. " ..
		"Players stay on a job only if they're In this raid."
	self.asgHint = Theme.Text(ap, "small", "faint")
	self.asgHint:SetPoint("TOPLEFT", 0, -(S.control + SP.s))
	self.asgHint:SetPoint("RIGHT", 0, 0)
	self.asgHint:SetJustifyH("LEFT")
	self.asgHint:SetWordWrap(false)
	local y0 = S.control + SP.s + 16 + SP.s
	self.asgBosses = W.List(ap, {
		columns = { { key = "name", title = "Bosses", width = RT.ASG_BOSS_W - SP.m } },
		setCell = function(fs, b) fs:SetText(b.name .. Theme.Paint("faint", "  " .. #b.lines)) end,
		onClick = function(b, button)
			if button == "RightButton" and RT.Manage() then
				SK.RaidAssign:DeleteBlock(RT.selected, b.key)
				RT.asgBlock = nil
			else
				RT.asgBlock, RT.asgLine = b.key, nil
			end
			RT:Refresh()
		end,
	})
	self.asgBosses:SetPoint("TOPLEFT", 0, -y0)
	self.asgBosses:SetPoint("BOTTOMLEFT")
	self.asgBosses:SetWidth(RT.ASG_BOSS_W)
	local mid = CreateFrame("Frame", nil, ap)
	mid:SetPoint("TOPLEFT", RT.ASG_BOSS_W + SP.l, -y0)
	mid:SetSize(RT.ASG_MID_W, 10)
	mid:SetPoint("BOTTOM")
	self.asgTask = W.Menu(mid, {
		width = 170,
		items = function()
			local out = { { value = "", text = "Add a job…" } }
			for _, t in ipairs(SK.RaidAssign.TASKS) do out[#out + 1] = { value = t[1], text = t[2] } end
			return out
		end,
		get = function() return "" end,
		set = function(v)
			if v ~= "" and RT.asgBlock then
				local ok, why = SK.RaidAssign:AddLine(RT.selected, RT.asgBlock, v)
				if not ok then SK:Print("Couldn't add it: %s.", tostring(why)) end
				RT:Refresh()
			end
		end,
	})
	self.asgTask:SetPoint("TOPLEFT")
	self.asgLines = W.List(mid, {
		columns = { { key = "task", title = "Job", width = 100 }, { key = "who", title = "Who", width = RT.ASG_MID_W - 100 - SP.m } },
		setCell = function(fs, l, col)
			if col.key == "task" then fs:SetText(SK.RaidAssign.TASK_NAME[l.t]) else
				local board = Board:Get()
				local ev = board and board.events[RT.selected or ""]
				fs:SetText(RT.LinePlayers(l, SK.DBM:Guild(), board, not Board.ManageView(ev) and ev or nil))
			end
		end,
		onClick = function(l, button)
			if not RT.Manage() then return end
			if button == "RightButton" then
				SK.RaidAssign:RemoveLine(RT.selected, RT.asgBlock, l.index)
				RT.asgLine = nil
			else
				RT.asgLine = (RT.asgLine ~= l.index) and l.index or nil
			end
			RT:Refresh()
		end,
	})
	self.asgLines:SetPoint("TOPLEFT", 0, -(S.control + SP.s))
	self.asgLines:SetPoint("BOTTOMRIGHT")
	self.asgIn = W.List(ap, {
		columns = { { key = "name", title = "In this raid", width = RT.ASG_IN_W - SP.m } },
		setCell = function(fs, r) fs:SetText(RT.SlotText(r)) end,
		onClick = function(r)
			if not (RT.Manage() and RT.asgBlock and RT.asgLine) then return end
			local ok, why = SK.RaidAssign:TogglePlayer(RT.selected, RT.asgBlock, RT.asgLine, r.guid)
			if not ok then SK:Print("Couldn't change it: %s.", tostring(why)) end
			RT:Refresh()
		end,
	})
	self.asgIn:SetPoint("TOPRIGHT", 0, -y0)
	self.asgIn:SetPoint("BOTTOMRIGHT")
	self.asgIn:SetWidth(RT.ASG_IN_W)
end

function RT:AddBoss()
	local key, why = SK.RaidAssign:AddBlock(RT.selected, self.asgName:GetText() or "")
	if key then
		RT.asgBlock, RT.asgLine = key, nil
		self.asgName:SetText("")
		self.asgName:ClearFocus()
		RT.asgMsg = nil
	else
		RT.asgMsg = tostring(why)
	end
	RT:Refresh()
end

function RT:RefreshAssign(now)
	local board = Board:Get() or Board.New()
	local up = Board.Upcoming(board, now)
	local found = false
	for _, e in ipairs(up) do if e.id == RT.selected then found = true end end
	if not found then RT.selected = up[1] and up[1].id or nil end
	self.asgMenu:Refresh()
	local ev = RT.selected and board.events[RT.selected]
	local officer = ev ~= nil and Board.ManageView(ev)
	for _, f in ipairs({ self.asgName, self.asgAdd, self.asgCopy, self.asgTask }) do f:SetShown(officer) end
	local blocks = ev and SK.RaidAssign.Blocks(board, ev.id) or {}
	local block
	for _, b in ipairs(blocks) do if b.key == RT.asgBlock then block = b end end
	if not block then block = blocks[1]; RT.asgBlock = block and block.key or nil; RT.asgLine = nil end
	self.asgBosses:SetItems(blocks)
	self.asgBosses:SetSelected(function(b) return b.key == RT.asgBlock end)
	self.asgBosses:SetEmptyText(not ev and "No raids yet." or officer and "Type a boss name above and press Add boss."
		or "No assignments yet.")
	local lines = {}
	for i, l in ipairs(block and block.lines or {}) do lines[i] = { t = l.t, g = l.g, index = i } end
	if RT.asgLine and not lines[RT.asgLine] then RT.asgLine = nil end
	self.asgLines:SetItems(lines)
	self.asgLines:SetSelected(function(l) return l.index == RT.asgLine end)
	self.asgLines:SetEmptyText(block and (officer and "Add a job with the menu above." or "No jobs for this boss yet.") or "")
	self.asgTask:SetShown(officer and block ~= nil)
	self.asgTask:Refresh()
	local inRows = {}
	if ev then
		local rows = Board.LineUp(board, ev, RT.Ctx(ev))
		for _, r in ipairs(rows) do if r.place == "i" then inRows[#inRows + 1] = r end end
	end
	self.asgIn:SetItems(inRows)
	self.asgIn:SetEmptyText((not ev or officer or RT.Everything(ev)) and "Nobody is In yet (Groups or the Raids tab)."
		or "The groups aren't final yet.")
	local onLine = {}
	if block and RT.asgLine and block.lines[RT.asgLine] then
		for _, g in ipairs(block.lines[RT.asgLine].g) do onLine[g] = true end
	end
	self.asgIn:SetSelected(function(r) return onLine[r.guid] == true end)
	local jobs = ev and RT.SeenJobs(board, ev, Compat.PlayerGUID() or "") or {}
	local hint
	if RT.asgMsg then hint = Theme.Paint("text", RT.asgMsg)
	elseif officer and RT.asgLine then
		hint = Theme.Paint("accent", "Click names on the right to put them on this job (click again to take them off).")
	elseif officer then hint = "Click a job, then names on the right. Right-click a job or a boss to delete it."
	elseif #jobs > 0 then hint = "Your jobs: " .. table.concat(jobs, ", ")
	else hint = ev and "You have no jobs in this raid." or "" end
	self.asgHint:SetText(hint)
end

---------------------------------------------------------------------------
-- Calendar page
---------------------------------------------------------------------------
local RAID_TONE = { y = "good", t = "text", n = "faint" }

function RT:BuildCalendar(page, top)
	local cal = CreateFrame("Frame", nil, page)
	cal:SetPoint("TOPLEFT", 0, top)
	cal:SetPoint("BOTTOMRIGHT")
	cal:Hide()
	self.calPage = cal
	self.calPrev = W.Button(cal, "<", S.control + SP.s, S.control, function() RT:MoveMonth(-1) end)
	self.calPrev:SetPoint("TOPLEFT", 0, 0)
	self.calNext = W.Button(cal, ">", S.control + SP.s, S.control, function() RT:MoveMonth(1) end)
	self.calNext:SetPoint("LEFT", self.calPrev, "RIGHT", SP.xs, 0)
	self.calTitle = Theme.Text(cal, "title", "text")
	self.calTitle:SetPoint("LEFT", self.calNext, "RIGHT", SP.m, 0)
	self.calToday = W.Button(cal, "Today", nil, S.control, function() RT.calMonth = nil; RT:Refresh() end)
	self.calToday:SetPoint("TOPRIGHT", 0, 0)
	-- (v0.16.0: the "Away every" weekday chips were removed, owner; away
	-- dates are entered as a range in the day box.)
	local cw = math.floor(S.contentW / 7)
	local headY = S.control + SP.s
	for i, name in ipairs(RT.WEEKDAYS) do
		local l = Theme.Text(cal, "label", "dim")
		l:SetPoint("TOPLEFT", (i - 1) * cw + SP.xs, -headY)
		l:SetText(name)
	end
	local gridY = headY + W.CARD_LABEL_H
	local ch = math.floor((S.window[2] - S.pageHead - SP.xs - SP.l - S.subTabs - SP.m - gridY) / 6)
	self.calCells = {}
	for i = 1, 42 do
		local c = CreateFrame("Button", nil, cal)
		c:SetSize(cw - SP.xxs, ch - SP.xxs)
		c:SetPoint("TOPLEFT", ((i - 1) % 7) * cw, -(gridY + math.floor((i - 1) / 7) * ch))
		c.bg = c:CreateTexture(nil, "BACKGROUND")
		c.bg:SetAllPoints()
		Theme.Border(c, "line")
		c.dayText = Theme.Text(c, "small", "dim")
		c.dayText:SetPoint("TOPLEFT", SP.xs, -SP.xxs)
		c.awayText = Theme.Text(c, "micro", "faint")
		c.awayText:SetPoint("BOTTOMRIGHT", -SP.xs, SP.xxs)
		c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		c:SetScript("OnEnter", function(selfC)
			local cell = selfC.cell
			if not cell then return end
			GameTooltip:SetOwner(selfC, "ANCHOR_RIGHT")
			Theme.TipLine(GameTooltip, date("%A %d %B", cell.at))
			if cell.away then Theme.TipLine(GameTooltip, "You're away", "bad") end
			if cell.awayCount > 0 then Theme.TipLine(GameTooltip, Theme.Count(cell.awayCount, "player") .. " away", "dim") end
			if not cell.past then
				Theme.TipLine(GameTooltip, Board.OfficerView() and "Click: mark yourself away, or make a raid on this day."
					or "Click: mark yourself away, or make a dungeon group on this day.", "accent")
			end
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		c.lines = {}
		for j = 1, RT.CAL_PER_DAY + 1 do
			local b = CreateFrame("Button", nil, c)
			b:SetHeight(14)
			b:SetPoint("TOPLEFT", SP.xs, -(SP.xxs + 15 + (j - 1) * 14))
			b:SetPoint("TOPRIGHT", -SP.xxs, -(SP.xxs + 15 + (j - 1) * 14))
			b.text = Theme.Text(b, "micro", "text")
			b.text:SetPoint("LEFT")
			b.text:SetPoint("RIGHT")
			b.text:SetJustifyH("LEFT")
			b.text:SetWordWrap(false)
			b:SetScript("OnClick", function(selfB) if selfB.id then RT:ShowRaid(selfB.id) end end)
			b:SetScript("OnEnter", function(selfB)
				if not selfB.tip then return end
				GameTooltip:SetOwner(selfB, "ANCHOR_RIGHT")
				Theme.TipLine(GameTooltip, selfB.tip)
				Theme.TipLine(GameTooltip, "Click to open the raid", "accent")
				GameTooltip:Show()
			end)
			b:SetScript("OnLeave", function() GameTooltip:Hide() end)
			c.lines[j] = b
		end
		-- v0.14.0: click = the day box (away for everyone; officers make a
		-- raid there). Right-click still toggles away straight away.
		c:SetScript("OnClick", function(selfC, button)
			if button == "RightButton" then
				if selfC.cell and not selfC.cell.past then SK.Absences:ToggleDay(selfC.cell.at) end
				return RT:Refresh()
			end
			RT:CalendarDay(selfC.cell, selfC, i)
		end)
		self.calCells[i] = c
	end
	self:BuildDay(cal)
end

---------------------------------------------------------------------------
-- v0.16.0: the away menu: "Just this day", then "Until Mon 14 Dec" for
-- up to Absences.RANGE_DAYS days. Pure apart from date().
function RT.AwayItems(fromAt)
	local A = SK.Absences
	local out = { { value = 1, text = "Just this day" } }
	if not fromAt then return out end
	for n = 2, A.RANGE_DAYS do
		local at = A.DayAt(fromAt, n - 1)
		out[#out + 1] = { value = n, text = "Until " .. date("%a ", at) .. (date("%d %b", at):gsub("^0", "")) }
	end
	return out
end

---------------------------------------------------------------------------
-- The day box (v0.14.0): click a Calendar day. Everyone: that day's raids
-- and "I'm away this day". Officers: New raid there, with the start time
-- and the night's instances (none picked = to be decided), any day up to
-- a year ahead (Board.AHEAD; v0.15.1, was 60 days).
---------------------------------------------------------------------------
RT.DAY_W = 300
RT.AWAY_MENU_W = 170
RT.DAY_LINES = 4

function RT:BuildDay(cal)
	local box = CreateFrame("Frame", nil, cal)
	box:SetSize(RT.DAY_W, 100)
	box:SetFrameStrata("FULLSCREEN_DIALOG")
	box:EnableMouse(true)
	Theme.Panel(box, { bg = "raised", border = "accent" })
	box:Hide()
	self.dayBox = box
	box.title = Theme.Text(box, "body", "text")
	box.title:SetPoint("TOPLEFT", SP.m, -SP.s)
	box.close = W.CloseButton(box, function() RT:CloseDay() end)
	box.close:SetPoint("TOPRIGHT", -SP.xs, -SP.xs)
	box.lines = {}
	for j = 1, RT.DAY_LINES do
		local b = CreateFrame("Button", nil, box)
		b:SetHeight(16)
		b:SetPoint("LEFT", SP.m, 0)
		b:SetPoint("RIGHT", -SP.m, 0)
		b.text = Theme.Text(b, "small", "text")
		b.text:SetAllPoints()
		b.text:SetJustifyH("LEFT")
		b.text:SetWordWrap(false)
		b:SetScript("OnClick", function(selfB) if selfB.id then RT:CloseDay(); RT:ShowRaid(selfB.id) end end)
		b:SetScript("OnEnter", function(selfB)
			GameTooltip:SetOwner(selfB, "ANCHOR_RIGHT")
			Theme.TipLine(GameTooltip, "Click to open the raid", "accent")
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		box.lines[j] = b
	end
	-- v0.16.0 (owner): away for a range of days, e.g. 10-14 Dec: the day
	-- clicked is the first, the menu picks the last.
	box.awayUntil = W.Menu(box, {
		width = RT.AWAY_MENU_W,
		items = function() return RT.AwayItems(RT.dayCell and RT.dayCell.at) end,
		get = function() return RT.awayDays or 1 end,
		set = function(v)
			RT.awayDays = v
			RT:DrawDay()
		end,
	})
	box.awayUntil.tooltip = "The last day you're away. The day you clicked is the first."
	box.away = W.Button(box, "I'm away", nil, S.control, function()
		local cell = RT.dayCell
		if not cell then return end
		local A = SK.Absences
		if A.Run(A:Saved(), cell.at) then A:ClearRun(cell.at) else A:SetRange(cell.at, RT.awayDays or 1) end
		RT.awayDays = nil
		RT:Refresh()
		RT:DrawDay()
	end)
	box.away.tooltip = "Officers and guildmates see it, and raids you'd signed up for on those days are answered Can't come."
	-- Officers: New raid.
	box.newLabel = Theme.Text(box, "label", "dim")
	box.newLabel:SetText("New raid")
	box.time = W.Menu(box, {
		width = 90,
		items = function() return RT.TimeItems(RT.moving and RT.moveMinutes or nil) end,
		get = function()
			if RT.moving then return RT.moveMinutes or 20 * 60 end
			return RT.NewRaidForm().minutes or 20 * 60
		end,
		set = function(v)
			if RT.moving then RT.moveMinutes = v else RT.NewRaidForm().minutes = v end
			RT:DrawDay()
		end,
	})
	box.time.tooltip = "Start time, in your own time zone (everyone sees it in theirs)."
	box.keys = {}
	local prev = box.time
	for _, r in ipairs(SK.Data.ShownAttunements()) do
		local c = W.Chip(box, r.short or r.name, function()
			local officer = Board.OfficerView()
			RT.SetFormKeys(officer, RT.ToggleKey(RT.FormKeys(officer), r.key))
			RT:DrawDay()
		end)
		c.value = r.key
		c.tooltip = r.name .. " (" .. (r.size or "?") .. "). Pick one or more, or none: to be decided."
		c:SetPoint("LEFT", prev, "RIGHT", prev == box.time and SP.s or SP.xxs, 0)
		box.keys[#box.keys + 1] = c
		prev = c
	end
	-- v0.16.8: dungeon groups (UBRS); v0.18.8: Other (a world tour, a quest
	-- run…). Anyone can make one; placed in DrawDay.
	box.dkeys = {}
	for _, r in ipairs(SK.Data.DUNGEONS or {}) do
		local c = W.Chip(box, r.short or r.name, function()
			local officer = Board.OfficerView()
			RT.SetFormKeys(officer, RT.ToggleKey(RT.FormKeys(officer), r.key))
			RT:DrawDay()
		end)
		c.value = r.key
		c.tooltip = r.noLoot and (r.name .. ": any other group, e.g. a dungeon world tour or a quest run. Give it a " ..
			"name. No attendance or soft reserves.") or (r.name .. " (" .. (r.size or "?") .. "): a dungeon group. " ..
			"Anyone can make one; it doesn't count for attendance. Soft reserves are on.")
		box.dkeys[#box.dkeys + 1] = c
	end
	-- v0.18.8: the event's own name (optional), e.g. "Alt Ony".
	box.name = W.SearchBox(box, RT.DAY_W - 2 * SP.m, "Name (optional), e.g. Alt Ony", function() end)
	box.name:SetMaxLetters(Board.TITLE_MAX)
	-- v0.16.0: repeat weekly.
	box.repeatMenu = W.Menu(box, {
		width = 170,
		items = RT.RepeatItems,
		get = function() return RT.NewRaidForm().weeks or 1 end,
		set = function(v)
			RT.NewRaidForm().weeks = v
			RT:DrawDay()
		end,
	})
	box.repeatMenu.tooltip = "Make the same raid every week (same day and time), up to " .. Board.MAX_WEEKS ..
		" at once. Each one can be changed or cancelled on its own; the ··· menu cancels the rest of a series."
	-- v0.18.21: officers' raids are mandatory (sign-up and reserve
	-- pop-ups) or voluntary (come if you want, no pop-ups).
	box.kinds = {}
	for _, k in ipairs({ { false, "Mandatory", "Raiders get the sign-up and reserve pop-ups, and it counts for attendance." },
		{ true, "Voluntary", "Come if you want: no pop-ups, and it doesn't count for attendance." } }) do
		local c = W.Chip(box, k[2], function()
			RT.NewRaidForm().vo = k[1] or nil
			RT:DrawDay()
		end)
		c.value, c.tooltip = k[1], k[3]
		box.kinds[#box.kinds + 1] = c
	end
	box.create = W.Button(box, "Create raid", nil, S.control, function()
		local e, why, n = RT:CreateRaid(RT.dayCell and RT.dayCell.at)
		if e and n > 1 then
			RT.dayResult = Theme.Paint("good", "Made " .. n .. (Board.IsGroup(e) and " groups: " or " raids: ")) ..
				Board.EventName(e, true) .. ", " ..
				date("%As %H:%M", e.at) .. ", until " .. date("%d %b", Board.WeeklyStarts(e.at, n)[n])
		elseif e then
			RT.dayResult = Theme.Paint("good", "Made: ") .. Board.EventName(e, true) .. ", " .. date("%H:%M", e.at)
		else
			RT.dayResult = Theme.Paint("bad", "Not made: " .. tostring(why))
		end
		RT:DrawDay()
	end, "primary")
	-- v0.18.37: moving a raid (RT.moving).
	box.moveBtn = W.Button(box, "Move here", nil, S.control, function()
		RT:DoMove(RT.dayCell and RT.dayCell.at)
	end, "primary")
	box.moveBtn.tooltip = "Move the raid to this day at the time picked. Everyone's sign-ups stay."
	box.stopMove = W.Button(box, "Don't move", nil, S.control, function() RT:StopMove() end)
	box.what = Theme.Text(box, "small", "dim")
	box.what:SetJustifyH("LEFT")
	box.what:SetWordWrap(true)
	box.result = Theme.Text(box, "small", "text")
	box.result:SetJustifyH("LEFT")
	box.result:SetJustifyV("TOP")
	box.result:SetWordWrap(true)
end

-- Click on a day: the day box next to it (nothing for days before today).
function RT:CalendarDay(cell, frame, index)
	if not cell or cell.past then return self:CloseDay() end
	if self.dayCell and self.dayCell.at == cell.at and self.dayBox:IsShown() then return self:CloseDay() end
	self.dayCell, self.dayResult, self.awayDays = cell, nil, nil
	local box = self.dayBox
	box:ClearAllPoints()
	if frame then
		local col, row = ((index or 1) - 1) % 7, math.floor(((index or 1) - 1) / 7)
		local h = col >= 4 and "RIGHT" or "LEFT"
		local v = row >= 3 and "BOTTOM" or "TOP"
		box:SetPoint(v .. h, frame, v .. (h == "RIGHT" and "LEFT" or "RIGHT"), h == "RIGHT" and -SP.xxs or SP.xxs, 0)
	else
		box:SetPoint("CENTER")
	end
	box:Show()
	self:DrawDay()
end

function RT:CloseDay()
	if self.dayBox then self.dayBox:Hide() end
	self.dayCell = nil
end

function RT:DrawDay()
	local box, cell = self.dayBox, self.dayCell
	if not box or not cell then return end
	local now = Compat.Now()
	local board = Board:Get() or Board.New()
	-- The cell may be from before a change: find the day's raids again.
	local key = date("%Y-%m-%d", cell.at)
	local raids = {}
	for _, e in pairs(board.events) do
		if not e.x and date("%Y-%m-%d", e.at) == key then raids[#raids + 1] = e end
	end
	table.sort(raids, function(a, b) return a.at < b.at end)
	box.title:SetText(date("%A %d %B", cell.at))
	local y = SP.s + 20
	for j, b in ipairs(box.lines) do
		local e = raids[j]
		if e then
			local me = Compat.PlayerGUID() or ""
			local su = Board.SignupOf(board, e.id, me)
			b.id = e.id
			b.text:SetText(date("%H:%M", e.at) .. "  " .. Board.EventName(e, true) .. Theme.Paint("dim", "  ·  " ..
				(su and Board.STATUS_NAME[su.s] or "not signed up")))
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", SP.m, -y)
			b:SetPoint("RIGHT", -SP.m, 0)
			b:Show()
			y = y + 16
		else
			b.id = nil
			b:Hide()
		end
	end
	if #raids == 0 then y = y + SP.xxs end
	box.moveBtn:Hide()
	box.stopMove:Hide()
	if RT.moving then return self:DrawMove(box, board, y) end
	local A = SK.Absences
	local first, last = A.Run(A:Saved(), cell.at)
	box.awayUntil:SetShown(first == nil)
	box.away:ClearAllPoints()
	if first then
		-- Away already: one button clears the whole run (e.g. 10-14 Dec).
		box.away:SetText("Not away " .. A.RangeText(first, last) .. " after all")
		-- v0.16.2: buttons don't resize with their text, so set the width
		-- (the label ran out of the button and the box).
		box.away:SetWidth(RT.DAY_W - 2 * SP.m)
		box.away:SetPoint("TOPLEFT", SP.m, -(y + SP.xs))
	else
		box.away:SetText("I'm away")
		box.away:SetWidth(RT.DAY_W - 2 * SP.m - RT.AWAY_MENU_W - SP.xs)
		box.awayUntil:ClearAllPoints()
		box.awayUntil:SetPoint("TOPLEFT", SP.m, -(y + SP.xs))
		box.awayUntil:Refresh()
		box.away:SetPoint("LEFT", box.awayUntil, "RIGHT", SP.xs, 0)
	end
	y = y + SP.xs + S.control
	local officer = Board.OfficerView()
	-- The start time counts, not the day (v0.15.1: the last day was offered,
	-- then refused).
	local startAt = Board.StartAt(Board.DayStart(cell.at, 0), RT.NewRaidForm().minutes or 20 * 60)
	-- v0.16.8: everyone can make a dungeon group; v0.18.8: any instance (a
	-- member's raid-instance event is a group: an alt run), or Other.
	local canMake = startAt <= now + Board.AHEAD
	for _, f in ipairs({ box.newLabel, box.time, box.repeatMenu, box.create, box.what, box.result, box.name }) do
		f:SetShown(canMake)
	end
	for _, c in ipairs(box.keys) do c:SetShown(canMake) end
	for _, c in ipairs(box.dkeys) do c:SetShown(canMake) end
	for _, c in ipairs(box.kinds) do c:Hide() end
	if canMake then
		local keys = RT.FormKeys(officer)
		local probe = { raid = (keys[1] or Board.TBD), rs = #keys == 1 and nil or table.concat(keys, ",") }
		local group = Board.IsDungeon(probe) or not officer
		box.newLabel:SetText(officer and "New raid or group" or "New group")
		box.create:SetText(group and "Create group" or "Create raid")
		box.newLabel:ClearAllPoints()
		box.newLabel:SetPoint("TOPLEFT", SP.m, -(y + SP.m))
		y = y + SP.m + W.CARD_LABEL_H
		box.time:ClearAllPoints()
		box.time:SetPoint("TOPLEFT", SP.m, -y)
		box.time:Refresh()
		local on = {}
		for _, k in ipairs(keys) do on[k] = true end
		for _, c in ipairs(box.keys) do c:SetActive(on[c.value] == true) end
		for _, c in ipairs(box.dkeys) do c:SetActive(on[c.value] == true) end
		y = y + S.control + SP.xs
		-- Dungeon chips (UBRS, Other) on their own row (v0.18.8: beside
		-- Repeat they ran out of the box).
		local dprev
		for _, c in ipairs(box.dkeys) do
			c:ClearAllPoints()
			if dprev then c:SetPoint("LEFT", dprev, "RIGHT", SP.xxs, 0) else c:SetPoint("TOPLEFT", SP.m, -y) end
			dprev = c
		end
		if dprev then y = y + S.controlSmall + 2 + SP.xs end
		box.repeatMenu:ClearAllPoints()
		box.repeatMenu:SetPoint("TOPLEFT", SP.m, -y)
		box.repeatMenu:Refresh()
		y = y + S.control + SP.xs
		-- v0.18.21: Mandatory / Voluntary (officers' raids; groups always
		-- are voluntary).
		if officer and not group then
			local vo, kprev = RT.NewRaidForm().vo == true, nil
			for _, c in ipairs(box.kinds) do
				c:ClearAllPoints()
				if kprev then c:SetPoint("LEFT", kprev, "RIGHT", SP.xxs, 0) else c:SetPoint("TOPLEFT", SP.m, -y) end
				c:SetActive(c.value == vo)
				c:Show()
				kprev = c
			end
			y = y + S.controlSmall + 2 + SP.xs
		end
		box.name:ClearAllPoints()
		box.name:SetPoint("TOPLEFT", SP.m, -y)
		y = y + S.control + SP.xs
		box.what:ClearAllPoints()
		box.what:SetPoint("TOPLEFT", SP.m, -y)
		box.what:SetPoint("RIGHT", -SP.m, 0)
		box.what:SetWidth(RT.DAY_W - 2 * SP.m)
		box.what:SetText(RT.FormWhat(keys, officer, RT.NewRaidForm().vo == true))
		y = y + math.max(28, W.TextHeight(box.what, RT.DAY_W - 2 * SP.m))
		box.create:ClearAllPoints()
		box.create:SetPoint("TOPLEFT", SP.m, -y)
		y = y + S.control
		-- v0.15.1: the result on its own lines under the button (it was cut off).
		box.result:ClearAllPoints()
		box.result:SetPoint("TOPLEFT", SP.m, -(y + SP.xs))
		box.result:SetPoint("RIGHT", -SP.m, 0)
		box.result:SetText(RT.dayResult or "")
		box.result:SetShown(RT.dayResult ~= nil)
		if RT.dayResult then y = y + SP.xs + 28 end
	elseif officer then
		y = y + SP.s
		box.what:Show()
		box.what:ClearAllPoints()
		box.what:SetPoint("TOPLEFT", SP.m, -y)
		box.what:SetPoint("RIGHT", -SP.m, 0)
		box.what:SetText("Raids can be made up to a year ahead.")
		y = y + 16
	end
	box:SetHeight(y + SP.m)
end

-- v0.18.37: the day box while moving a raid: its time, Move here, Don't
-- move. The rest of the box (away, New raid) is hidden.
function RT:DrawMove(box, board, y)
	local ev = board.events[RT.moving.id]
	for _, f in ipairs({ box.away, box.awayUntil, box.repeatMenu, box.create, box.name }) do f:Hide() end
	for _, list in ipairs({ box.keys, box.dkeys, box.kinds }) do
		for _, c in ipairs(list) do c:Hide() end
	end
	if not ev then
		RT.moving = nil
		return self:CloseDay()
	end
	local later = #Board.SeriesFrom(board, ev.id)
	box.newLabel:Show()
	box.newLabel:SetText("Move " .. Board.EventName(ev, true) .. " here")
	box.newLabel:ClearAllPoints()
	box.newLabel:SetPoint("TOPLEFT", SP.m, -(y + SP.m))
	y = y + SP.m + W.CARD_LABEL_H
	box.time:Show()
	box.time:ClearAllPoints()
	box.time:SetPoint("TOPLEFT", SP.m, -y)
	box.time:Refresh()
	y = y + S.control + SP.xs
	box.what:Show()
	box.what:ClearAllPoints()
	box.what:SetPoint("TOPLEFT", SP.m, -y)
	box.what:SetPoint("RIGHT", -SP.m, 0)
	box.what:SetWidth(RT.DAY_W - 2 * SP.m)
	box.what:SetText(RT.MoveWhat(ev, RT.moving.series, later))
	y = y + math.max(28, W.TextHeight(box.what, RT.DAY_W - 2 * SP.m)) + SP.xs
	box.moveBtn:Show()
	box.moveBtn:ClearAllPoints()
	box.moveBtn:SetPoint("TOPLEFT", SP.m, -y)
	box.stopMove:Show()
	box.stopMove:ClearAllPoints()
	box.stopMove:SetPoint("LEFT", box.moveBtn, "RIGHT", SP.xs, 0)
	y = y + S.control
	box.result:ClearAllPoints()
	box.result:SetPoint("TOPLEFT", SP.m, -(y + SP.xs))
	box.result:SetPoint("RIGHT", -SP.m, 0)
	box.result:SetText(RT.dayResult or "")
	box.result:SetShown(RT.dayResult ~= nil)
	if RT.dayResult then y = y + SP.xs + 28 end
	box:SetHeight(y + SP.m)
end

function RT:MoveMonth(delta)
	local now = Compat.Now()
	local cur = RT.calMonth or { year = tonumber(date("%Y", now)), month = tonumber(date("%m", now)) }
	local y, m = RT.ShiftMonth(cur.year, cur.month, delta)
	RT.calMonth = { year = y, month = m }
	RT:Refresh()
end

function RT:RefreshCalendar(now)
	local cur = RT.calMonth or { year = tonumber(date("%Y", now)), month = tonumber(date("%m", now)) }
	local grid = RT.MonthGrid(cur.year, cur.month, Board:Get() or Board.New(), now, Compat.PlayerGUID(),
		SK.Absences:Mine(now), SK.DBM:Guild())
	self.calTitle:SetText(grid.title)
	for i, c in ipairs(self.calCells) do
		local cell = grid.cells[i]
		c.cell = cell
		if cell.today then
			Theme.Solid(c.bg, "accent", Theme.ALPHA.selected)
			Theme.SetBorderColor(c, "accent")
		else
			Theme.Solid(c.bg, cell.inMonth and "surface" or "void")
			Theme.SetBorderColor(c, "line")
		end
		c.dayText:SetText(tostring(cell.day) .. (cell.away and ("  " .. Theme.Paint("bad", "away")) or ""))
		c.awayText:SetText(cell.awayCount > 0 and (cell.awayCount .. " away") or "")
		c.dayText:SetTextColor(Theme.RGB(cell.today and "text" or (cell.inMonth and not cell.past) and "dim" or "faint"))
		for j, b in ipairs(c.lines) do
			local r = cell.raids[j]
			if j > RT.CAL_PER_DAY and #cell.raids > RT.CAL_PER_DAY then
				b.id, b.tip = cell.raids[RT.CAL_PER_DAY + 1].id, nil
				b.text:SetText(Theme.Paint("dim", "+" .. (#cell.raids - RT.CAL_PER_DAY) .. " more"))
				b:Show()
			elseif r and j <= RT.CAL_PER_DAY then
				b.id = r.id
				local status = r.place == "i" and "You're in" or r.place == "b" and "You're on the bench"
					or r.mine and Board.STATUS_NAME[r.mine] or "Not signed up"
				b.tip = r.text .. "  ·  " .. status .. (r.vo and ("  ·  " .. Board.VOLUNTARY_TEXT) or "") ..
					(r.moved and ("  ·  " .. r.moved) or "")
				-- v0.18.21: a voluntary raid you haven't answered is dim.
				local tone = r.place == "i" and "good" or r.place == "b" and "accent" or r.mine and RAID_TONE[r.mine]
					or (r.vo and "dim" or "text")
				b.text:SetText(Theme.Paint(cell.past and "faint" or tone, r.text))
				b:Show()
			else
				b.id, b.tip = nil, nil
				b:Hide()
			end
		end
	end
end

-- v0.15.0: a wider window (Theme.SetWidth) gives the lists room: a third
-- to the raid lists on the left, the rest to names.
Theme.OnWidth(function()
	local extra = S.contentW - Theme.BASE_CONTENT_W
	local left = math.floor(extra / 3)
	RT.LEFT_W = 276 + left
	RT.RIGHT_W = S.contentW - RT.LEFT_W - RT.GAP
	RT.signedTime = extra > 0 -- v0.19.8: room for the sign-up's time too
	local timeW = RT.signedTime and 46 or 0
	RT.ATT_LEFT_W = 270 + left
	RT.ATT_RIGHT_W = S.contentW - RT.ATT_LEFT_W - RT.GAP
	Theme.Grow(RT.EVENT_COLUMNS, "raid", left)
	Theme.Grow(RT.INVITE_COLUMNS, { name = extra - left - timeW, signed = timeW })
	Theme.Grow(RT.RECORD_COLUMNS, "raid", left)
	Theme.Grow(RT.PEOPLE_COLUMNS, "name", extra - left)
	Theme.Grow(RT.TOTAL_COLUMNS, "name", extra)
	Theme.Grow(RT.PLAYER_COLUMNS, "name", extra)
	RT.GRP_SIDE_W = 220 + math.floor(extra / 4)
	RT.GRP_W = S.contentW - RT.GRP_SIDE_W - SP.s
	RT.ASG_BOSS_W = 190 + math.floor(extra / 4)
	RT.ASG_IN_W = 190 + math.floor(extra / 4)
	RT.ASG_MID_W = S.contentW - RT.ASG_BOSS_W - RT.ASG_IN_W - 2 * SP.l
end)

SK.MainFrame:AddTab("raids", "Raids", RT, { group = "guild", icon = Theme.TEX.raids })
