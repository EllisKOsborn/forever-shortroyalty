-- Attendance (v0.8.0): recorded on an officer's or raid leader's own game
-- while they're in the raid group. Stored per guild in guild.attendance =
-- { [raid id] = record }. v0.8.1: shared with the other officers and raid
-- leaders by whisper (Sync/AttendanceSync.lua), never with members, and
-- seen only in the addon (owner, 15 Nov: "We didn't want anything in a
-- spreadsheet anymore").
--
-- Every EVERY seconds (and after each boss), outside combat and chat
-- lockdown, a snapshot notes who is in the raid group and who in the guild
-- is online. Each snapshot stands for the time since the one before it
-- (at most MAX_GAP), counted from the raid's start. After the raid:
--
--   full    "On time, whole raid": in the group within GRACE of the start
--           and missed at most GRACE of the recorded time
--   late    "Late / not the whole raid": in the group, but joined later or
--           left earlier than that (owner: left early goes here too)
--   missed  "Didn't attend": signed up or tentative, never in the group
--   bench   a separate tick: signed up or tentative, and online but not in
--           the group for at least BENCH_MIN (or half the raid if it was
--           shorter). Suggested automatically; officers can change it.
--
-- People who said "Can't come" are listed without a tick. People in the
-- raid who didn't sign up are listed as attended, marked "No".
--
-- v0.14.0 (officer, 21 Nov: "if you signed to a calendar event and are
-- online at the scheduled start time"): no raid group needed. Every
-- officer's or raid leader's game that's online at a raid's start looks at
-- the guild roster: signed up (or tentative) and online at the start =
-- on time; online within LATE_FOR = late (owner's choice); signed up and
-- not online by then = no-show. Sign-ups changed from Signed up to
-- Tentative or Can't come are kept with when (Board.ChangedAt). These
-- records have v = 2; the v0.8.0 group records above still show.
--
--   record v2 = { v = 2, id, by, raid, rs, at, began (first check), last,
--                 snaps (checks), ended (window closed), u,
--                 people = { [guid] = { name, class } }, signed = { [guid] = s },
--                 o = { [guid] = "s" on time | "l" late }, w = { [guid] = changed at },
--                 pb = { [guid] = true (officers had them on the Bench) }, bench,
--                 gs = { [guid] = "s" | "l" } (v0.18.46, optional),
--                 pn = { [name] = true } (v0.18.46, optional) }
--
-- v0.18.46 (owner, 21 Dec: "why does it say 20 ppl for BD last week when
-- we had to take 2 pugs?"): the online check never looked at the raid
-- group, so pugs never counted and everyone signed up and online counted
-- as there. Now a checking officer who is in a raid group also notes who
-- is in it: guild members in `gs` (an alt counts for the linked character
-- that signed up; someone in the group without a sign-up is listed too)
-- and pugs by name in `pn` (names, so two officers in the same group
-- don't count them twice). "Online" stays the attendance rule (Totals and
-- % unchanged); "Group" is who was actually in the raid. Only the groups
-- of officers whose game checks are seen (a second run without one shows
-- its people as not in the group). Older clients drop gs / pn (Att.Copy).
--
-- v0.19.0 (the officers' document and the owner's answers, 22 Dec):
-- attendance is all or nothing. Credit (Att.Credit) = signed up and online
-- at the start on the character that signed up; Tentative needs the raid
-- group too. Late, no-show, the raid group alone and a Bench tick give
-- none. The sign-up is the one held at the start. A game that logged in
-- after the start (StartSeen false) can't overrule one that saw it.
-- Officers can mark a raid as not counting: `nc` = { v = true|false, u, by }.
-- Percentages are out of all counted raids, per player (Att.Rates).
-- Promotions, the reserve bonus and every percentage use Att.Credit.
--
-- v0.19.9 (officers, 28 Dec): only raids on the guild's raid days (RAID_DAYS:
-- Monday and Thursday) count by themselves; `nc` = { v = false } counts one
-- on another day anyway. And a raid only counts for a player since they
-- joined the guild (`joined` = Att.Joined(members), from Core/GuildLog.lua).
-- The reserve bonus follows Att.Credit, so not the day, only the mark.
--
-- Pure parts (tested): NewRecord, AddSnapshot, NewCheck, AddCheck, Rows,
-- Totals, Credit, Rates, StartSeen, NotCounted, BenchOf, ValidRecord, Merge.
local _, SK = ...

local Att = SK:NewModule("Attendance")
local Compat = SK.Compat

Att.TICK = 15              -- how often we check
Att.MAX_GAP = 10 * 60      -- one snapshot counts for at most this long
Att.GRACE = 10 * 60        -- late / missed time allowed for "on time, whole raid"
Att.BENCH_MIN = 30 * 60
Att.LONGEST = 6 * 3600     -- an open check is closed up to this long after the start
Att.MAX_RECORDS = 200
Att.LATE_FOR = 15 * 60     -- v0.14.0: online this soon after the start = late
Att.ON_TIME = 2 * 60       -- a check this soon after the start counts as "at the start"
Att.ROSTER_BEFORE = 90     -- ask the game for a fresh guild roster this long before
Att.RAID_DAYS = { [2] = true, [5] = true } -- v0.19.9: Monday, Thursday (date("*t").wday)
Att.RAID_DAYS_TEXT = "Monday or Thursday"
Att.JOIN_SLACK = 2 * 3600  -- the guild log is by the hour: credit this soon before "joined" still counts
Att.CHANGED_LATE = 86400   -- a sign-up changed less than this before the start

Att.RESULT_NAME = { full = "On time, whole raid", late = "Late / not the whole raid", missed = "Didn't attend",
	declined = "Said can't come" }
-- v0.14.0 records (online at the start).
Att.RESULT_NAME2 = { full = "On time (online at the start)", late = "Late (online within 15 minutes)",
	missed = "No-show (signed up, not online)", maybe = "Tentative", declined = "Said can't come" }
Att.OTHER_CHAR = "In the raid on a different character than they signed up with"
Att.RESULT_SHORT2 = { full = "On time", late = "Late", missed = "No-show", maybe = "Tentative", declined = "Can't come" }
local RESULT_ORDER = { full = 1, late = 2, missed = 3, maybe = 4, declined = 5 }
Att.MAX_PUGS = 40       -- v0.18.46: pug names kept in one record
Att.GROUP_SHARE = 0.5   -- the group counts for a raid when this share of its guild members signed up for it
local SIGNED_NAME = { y = "Yes", t = "Tentative", n = "Can't come" }

---------------------------------------------------------------------------
-- Records (pure)
---------------------------------------------------------------------------
-- An officer's Bench choice for one person: true, false, or nil (automatic).
-- Stored as { v = true|false|nil, u = when } so choices merge between
-- officers (newest wins); a plain boolean is a v0.8.0 record.
function Att.BenchOf(rec, guid)
	local b = rec.bench and rec.bench[guid]
	if type(b) == "boolean" then return b end
	if type(b) == "table" then return b.v end
	return nil
end

function Att.NewRecord(ev, by, now)
	return { id = ev.id, raid = ev.raid, at = ev.at, by = by, began = now, last = nil, ended = nil,
		total = 0, snaps = 0, people = {}, signed = {}, bench = {}, u = now }
end

-- inGroup / online = { [guid] = true }; names = { [guid] = { name, class } };
-- signups = the raid's sign-ups { [guid] = { s, r } } at that moment.
-- v0.16.4: sign-ups without the removed ones ("x"). Pure.
function Att.Counted(signups)
	local out = {}
	for guid, su in pairs(signups or {}) do
		if su.s ~= "x" then out[guid] = su end
	end
	return out
end

function Att.AddSnapshot(rec, t, inGroup, online, names, signups)
	signups = Att.Counted(signups)
	local from = math.max(rec.last or rec.at, rec.at)
	local dt = 0
	if t > rec.at then dt = math.max(0, math.min(t - from, Att.MAX_GAP)) end
	rec.total = rec.total + dt
	local function person(guid)
		local p = rec.people[guid]
		if not p then
			p = { inS = 0, bnS = 0 }
			rec.people[guid] = p
		end
		local n = names and names[guid]
		if n then p.name, p.class = n.name or p.name, n.class or p.class end
		return p
	end
	for guid, su in pairs(signups or {}) do
		rec.signed[guid] = su.s
		person(guid)
	end
	for guid in pairs(inGroup) do
		local p = person(guid)
		p.first = p.first or t
		p.last = t
		p.inS = p.inS + dt
	end
	for guid in pairs(online) do
		if not inGroup[guid] and rec.signed[guid] then
			local p = person(guid)
			p.bnS = p.bnS + dt
		end
	end
	rec.last = t
	rec.snaps = rec.snaps + 1
	rec.u = math.max(rec.u or 0, t)
	return dt
end

-- v0.14.0: a record of who's online at a raid's start.
function Att.NewCheck(ev, by, now)
	return { v = 2, id = ev.id, raid = ev.raid, rs = ev.rs, at = ev.at, by = by, began = now, snaps = 0,
		people = {}, signed = {}, o = {}, w = {}, pb = {}, bench = {}, u = now }
end

-- One check at time t. online = { [guid] = true }; names = { [guid] =
-- { name, class } }; signups = the raid's sign-ups now; places = the
-- raid's In / Bench ({ [guid] = { v } }). The first check counts as "at
-- the start" when it's late too (an officer who logged in after the start
-- can't tell who was online before them; another officer's record from
-- the start wins when they merge).
--
-- v0.18.46: group = { guild = { [guid] = true }, pugs = { [name] = true } }
-- (Att.ReadGroup) when the checking officer is in this raid's group, else nil.
function Att.AddCheck(rec, t, online, names, signups, places, group)
	signups = Att.Counted(signups)
	local first = rec.snaps == 0
	local startBy = rec.at + Att.ON_TIME
	local mark = (first or t <= startBy) and "s" or "l"
	rec.began = math.min(rec.began or t, t)
	for guid, su in pairs(signups or {}) do
		-- v0.19.0: the answer they had at the start. Signing up later doesn't
		-- count; changing away from Signed up later doesn't either.
		local signedAt = SK.RaidBoard.SignedAt(su)
		if (rec.signed[guid] == nil or t <= startBy) and not (signedAt and signedAt > startBy) then
			local changedAfter = su.w ~= nil and su.w > startBy
			rec.signed[guid] = changedAfter and "y" or su.s
			rec.w[guid] = su.s ~= "y" and not changedAfter and su.w or nil
		end
		local p = rec.people[guid] or {}
		rec.people[guid] = p
		local n = names and names[guid]
		if n then p.name, p.class = n.name or p.name, n.class or p.class end
		local pl = places and places[guid]
		rec.pb[guid] = (pl and pl.v == "b") or nil
	end
	for guid in pairs(online) do
		if rec.signed[guid] and not rec.o[guid] then rec.o[guid] = mark end
	end
	if group then
		rec.gs, rec.pn = rec.gs or {}, rec.pn or {}
		for guid in pairs(group.guild or {}) do
			if not rec.gs[guid] then rec.gs[guid] = mark end
			if not rec.people[guid] then
				local n = names and names[guid]
				rec.people[guid] = { name = n and n.name, class = n and n.class }
			end
		end
		local n = 0
		for _ in pairs(rec.pn) do n = n + 1 end
		for name in pairs(group.pugs or {}) do
			if not rec.pn[name] and n < Att.MAX_PUGS then rec.pn[name] = true; n = n + 1 end
		end
	end
	rec.last = math.max(rec.last or t, t)
	rec.snaps = rec.snaps + 1
	rec.u = math.max(rec.u or 0, t)
end

-- v0.18.46: who is in my raid group, for one raid's record. Pure.
-- raidMembers = Compat.RaidMembers() rows { name, guid }; members =
-- guild.members; signups = the raid's counted sign-ups; groupOf =
-- Absences.Players (linked characters; an alt in the group counts for the
-- character that signed up); resolve(name) = a guild member's guid or nil.
-- Returns group or nil, why. Not this raid's group (two raids at once):
-- fewer than GROUP_SHARE of its guild members signed up for it.
function Att.ReadGroup(raidMembers, members, signups, groupOf, resolve)
	if not raidMembers or #raidMembers == 0 then return nil, "not in a raid group" end
	members, signups, groupOf = members or {}, signups or {}, groupOf or {}
	local signedByMain = {}
	for guid, su in pairs(signups) do
		local g = groupOf[guid]
		local main = g and g.main or guid
		if su.s == "y" or su.s == "t" or not signedByMain[main] then signedByMain[main] = guid end
	end
	local group = { guild = {}, pugs = {} }
	local inGuild, forRaid = 0, 0
	for _, r in ipairs(raidMembers) do
		local guid = r.guid
		if (not guid or not members[guid]) and r.name and resolve then guid = resolve(r.name) or guid end
		local m = guid and members[guid]
		if m and not m.leftAt then
			if not signups[guid] then
				local g = groupOf[guid]
				guid = signedByMain[g and g.main or guid] or guid
			end
			if not group.guild[guid] then
				group.guild[guid] = true
				inGuild = inGuild + 1
				local su = signups[guid]
				if su and (su.s == "y" or su.s == "t") then forRaid = forRaid + 1 end
			end
		elseif type(r.name) == "string" and r.name ~= "" then
			group.pugs[(r.name:gsub("|", ""))] = true
		end
	end
	if inGuild == 0 or forRaid < inGuild * Att.GROUP_SHARE then return nil, "another raid's group" end
	return group
end

-- v0.19.0: officers marked this raid as not counting. Pure.
function Att.MarkedOut(rec)
	return type(rec.nc) == "table" and rec.nc.v == true
end

-- v0.19.9: is this one of the guild's raid days (by its start)? Pure.
function Att.IsRaidDay(at)
	return Att.RAID_DAYS[date("*t", at).wday] == true
end

-- Left out of everyone's attendance: what officers said, else any raid
-- that isn't on a raid day (v0.19.9). Pure.
function Att.NotCounted(rec)
	if type(rec.nc) == "table" then return rec.nc.v == true end
	return not Att.IsRaidDay(rec.at)
end

-- v0.19.9: { [guid] = when they joined the guild }, where known. Pure.
function Att.Joined(members)
	local out = {}
	for guid, m in pairs(members or {}) do out[guid] = m.joinedAt end
	return out
end

-- When a player (their characters) joined: the first of them, or nil when
-- one's date isn't known (from before the guild log starts). Pure.
function Att.JoinedFirst(chars, joined)
	local first
	for _, g in ipairs(chars) do
		local at = joined and joined[g]
		if not at then return nil end
		if not first or at < first then first = at end
	end
	return first
end

-- Does a raid at `at` count for someone who joined then? credit = they
-- earned it there. Pure.
local function sinceJoined(at, joined, credit)
	return not joined or at >= joined or (credit and at >= joined - Att.JOIN_SLACK) or false
end

-- v0.19.0: did a game look at the guild roster at the start (not only
-- after it, by an officer who logged in later)? Pure.
function Att.StartSeen(rec)
	return (rec.began or math.huge) <= rec.at + Att.ON_TIME
end

-- v0.19.0: who gets attendance credit for this raid, { [guid] = true }
-- (the character that signed up). Pure.
function Att.Credit(rec)
	local out = {}
	if Att.MarkedOut(rec) then return out end
	if rec.v == 2 then
		for guid, signed in pairs(rec.signed) do
			if rec.o[guid] == "s" and (signed == "y" or (signed == "t" and rec.gs ~= nil and rec.gs[guid] ~= nil)) then
				out[guid] = true
			end
		end
		return out
	end
	-- v0.8.0 group records: in the group at the start, or signed up and
	-- online outside it for most of the raid (the automatic Bench).
	local benchNeed = math.min(Att.BENCH_MIN, rec.total / 2)
	for guid, p in pairs(rec.people) do
		local signed = rec.signed[guid]
		local there = p.first ~= nil and p.first <= rec.at + Att.ON_TIME
		local bench = signed == "y" and rec.total > 0 and p.bnS > 0 and p.bnS >= benchNeed
		if (signed == "y" or signed == "t") and (there or bench) then out[guid] = true end
	end
	return out
end

local function rows2(rec)
	local rows = {}
	local credit = Att.Credit(rec)
	local gs = rec.gs or {}
	local hasGroup = next(gs) ~= nil
	for guid, signed in pairs(rec.signed) do
		local p = rec.people[guid] or {}
		local o = rec.o[guid]
		local g = gs[guid]
		-- v0.19.0: Can't come stays Can't come, and Tentative only came if
		-- they were in the raid group, online or not.
		local result
		if signed == "n" then result = "declined"
		elseif signed == "t" and not (o and g) then result = "maybe"
		else result = o == "s" and "full" or o == "l" and "late" or "missed" end
		local auto = o ~= nil and rec.pb[guid] == true
		local bench = auto
		local set = Att.BenchOf(rec, guid)
		if set ~= nil then bench = set end
		local w = rec.w[guid]
		rows[#rows + 1] = { guid = guid, name = p.name or "?", class = p.class, signed = signed,
			signedName = SIGNED_NAME[signed] or "No", result = result, resultName = Att.RESULT_NAME2[result],
			bench = bench and true or false, benchAuto = auto, inS = 0, bnS = 0, changed = w,
			changedLate = w ~= nil and rec.at - w < Att.CHANGED_LATE, v = 2, credit = credit[guid] == true,
			online = o ~= nil, otherChar = (g ~= nil and o == nil and signed ~= "n") or nil }
		if hasGroup then rows[#rows].inGroup = g ~= nil end
	end
	-- v0.18.46: in the raid group without a sign-up: they came.
	for guid, g in pairs(gs) do
		if not rec.signed[guid] then
			local p = rec.people[guid] or {}
			local result = g == "s" and "full" or "late"
			rows[#rows + 1] = { guid = guid, name = p.name or "?", class = p.class, signedName = "No",
				result = result, resultName = Att.RESULT_NAME2[result], bench = false, benchAuto = false,
				inS = 0, bnS = 0, v = 2, inGroup = true, noSignup = true, credit = false, online = true }
		end
	end
	table.sort(rows, function(a, b)
		if a.result ~= b.result then return RESULT_ORDER[a.result] < RESULT_ORDER[b.result] end
		return a.name:lower() < b.name:lower()
	end)
	return rows
end

-- One row per person: { guid, name, class, signed, result, bench, benchAuto,
-- inS, bnS }. Sorted by result, then name.
function Att.Rows(rec)
	if rec.v == 2 then return rows2(rec) end
	local rows = {}
	local credit = Att.Credit(rec)
	local benchNeed = math.min(Att.BENCH_MIN, rec.total / 2)
	for guid, p in pairs(rec.people) do
		local signed = rec.signed[guid]
		local present = p.first ~= nil
		local result
		if present then
			local missed = rec.total - p.inS
			result = (p.first <= rec.at + Att.GRACE and missed <= Att.GRACE) and "full" or "late"
		elseif signed == "y" or signed == "t" then
			result = "missed"
		elseif signed == "n" then
			result = "declined"
		end
		if result then
			local auto = (signed == "y" or signed == "t") and rec.total > 0 and p.bnS > 0 and p.bnS >= benchNeed
			local bench = auto
			local set = Att.BenchOf(rec, guid)
			if set ~= nil then bench = set end
			rows[#rows + 1] = { guid = guid, name = p.name or "?", class = p.class, signed = signed,
				signedName = SIGNED_NAME[signed] or "No", result = result, resultName = Att.RESULT_NAME[result],
				bench = bench and true or false, benchAuto = auto and true or false, inS = p.inS, bnS = p.bnS,
				first = p.first, credit = credit[guid] == true }
		end
	end
	table.sort(rows, function(a, b)
		if a.result ~= b.result then return RESULT_ORDER[a.result] < RESULT_ORDER[b.result] end
		return a.name:lower() < b.name:lower()
	end)
	return rows
end

-- Counts for a record: { full, late, missed, declined, bench }.
function Att.Summary(rows)
	local s = { full = 0, late = 0, missed = 0, maybe = 0, declined = 0, bench = 0, changed = 0 }
	for _, r in ipairs(rows) do
		s[r.result] = s[r.result] + 1
		if r.bench then s.bench = s.bench + 1 end
		if r.changed then s.changed = s.changed + 1 end
	end
	return s
end

-- v0.18.46: the raid group numbers for one record. Pure.
-- { has (group data), guild, pugs, total, online (on time + late),
--   notIn (online, signed up, not in the group), noSignup, pugNames }
function Att.GroupCounts(rec, rows)
	rows = rows or Att.Rows(rec)
	local c = { has = rec.v == 2 and rec.gs ~= nil and next(rec.gs) ~= nil, guild = 0, pugs = 0, online = 0,
		notIn = 0, noSignup = 0, pugNames = {} }
	for _, r in ipairs(rows) do
		if (r.online or (r.v ~= 2 and (r.result == "full" or r.result == "late"))) and r.signed ~= "n"
			and not r.noSignup then c.online = c.online + 1 end
		if r.inGroup then c.guild = c.guild + 1 end
		if r.noSignup then c.noSignup = c.noSignup + 1 end
		if r.inGroup == false and r.online and r.signed ~= "n" then c.notIn = c.notIn + 1 end
	end
	for name in pairs(rec.pn or {}) do c.pugNames[#c.pugNames + 1] = name end
	table.sort(c.pugNames)
	c.pugs = #c.pugNames
	if rec.v ~= 2 then c.has, c.guild = true, c.online end
	c.total = c.guild + c.pugs
	return c
end

-- Records, newest first. `since` (time) leaves older ones out.
function Att.Sorted(store, since)
	local out = {}
	for _, rec in pairs(store or {}) do
		if not since or rec.at >= since then out[#out + 1] = rec end
	end
	table.sort(out, function(a, b) return a.at > b.at end)
	return out
end

-- v0.19.0: attendance per player. records = a list; players = { [main] =
-- { guid, ... } } (their characters). Out of every counted raid in the
-- list, signed up or not, since they joined the guild (v0.19.9: joined =
-- Att.Joined); a raid counts once per player. Returns { [main] =
-- { attended, raids, pct (nil without raids) } }. Pure.
function Att.Rates(records, players, joined)
	local sets = {}
	for _, rec in ipairs(records) do
		if not Att.NotCounted(rec) then sets[#sets + 1] = { at = rec.at, credit = Att.Credit(rec) } end
	end
	local out = {}
	for main, chars in pairs(players or {}) do
		local n, raids, from = 0, 0, Att.JoinedFirst(chars, joined)
		for _, set in ipairs(sets) do
			local got = false
			for _, g in ipairs(chars) do got = got or set.credit[g] == true end
			if sinceJoined(set.at, from, got) then
				raids = raids + 1
				if got then n = n + 1 end
			end
		end
		out[main] = { attended = n, raids = raids, pct = raids > 0 and math.floor(n / raids * 100 + 0.5) or nil }
	end
	return out
end

-- v0.19.0: the Players view. players = RosterPlan rows (guid, name, class,
-- rank, rankIndex, chars). Adds nothing to them; returns new rows with
-- `recent` and `all` (Att.Rates over RECENT_DAYS and everything saved) and
-- late / missed: raids in RECENT_DAYS they got no credit for because they
-- came late, or signed up and weren't there. v0.19.9: joined = Att.Joined;
-- `joined` on a row = when the player joined, if known. Pure.
Att.RECENT_DAYS = 60 -- the same two months as the Raider check
function Att.PlayerRows(records, players, now, joined)
	local chars, recent = {}, {}
	for _, p in ipairs(players) do chars[p.guid] = p.chars or { p.guid } end
	for _, rec in ipairs(records) do
		if rec.at >= now - Att.RECENT_DAYS * 86400 then recent[#recent + 1] = rec end
	end
	local r60, all = Att.Rates(recent, chars, joined), Att.Rates(records, chars, joined)
	local results = {}
	for i, rec in ipairs(recent) do
		results[i] = {}
		if not Att.NotCounted(rec) then
			for _, r in ipairs(Att.Rows(rec)) do results[i][r.guid] = r.credit and "credit" or not r.noSignup and r.result or nil end
		end
	end
	local out = {}
	for _, p in ipairs(players) do
		local row = { guid = p.guid, name = p.name, class = p.class, rank = p.rank or "", rankIndex = p.rankIndex or 99,
			status = p.status, promo = p.promo, joined = Att.JoinedFirst(chars[p.guid], joined),
			recent = r60[p.guid], all = all[p.guid], late = 0, missed = 0 }
		for i, by in ipairs(results) do
			local got, late, missed
			for _, g in ipairs(chars[p.guid]) do
				got = got or by[g] == "credit"
				late = late or by[g] == "late" or by[g] == "full"
				missed = missed or by[g] == "missed"
			end
			if not got and sinceJoined(recent[i].at, row.joined) then
				if late then row.late = row.late + 1 elseif missed then row.missed = row.missed + 1 end
			end
		end
		out[#out + 1] = row
	end
	return out
end

-- v0.19.0: why this row of Att.Rows has credit or not, for the tooltip.
-- out = the raid doesn't count (Att.NotCounted).
function Att.CreditText(r, out)
	if out then return "Attendance credit: no (this raid doesn't count)" end
	if r.credit then return "Attendance credit: yes" end
	local why = r.noSignup and "didn't sign up"
		or r.signed == "n" and "said can't come"
		or r.otherChar and "wasn't on the character that signed up"
		or r.result == "late" and "wasn't online at the start"
		or r.result == "maybe" and (r.online and "tentative and not in the raid group" or "tentative, not online")
		or r.result == "missed" and "wasn't online"
		or "this raid doesn't count"
	return "Attendance credit: no (" .. why .. ")"
end

-- Per person over the given records: { guid, name, class, raids, full, late,
-- missed, bench, declined }. "raids" counts every raid they're listed in.
-- v0.19.0: pct = credit out of all `counted` raids in the list (it left out
-- raids they didn't sign up for); raids that don't count are left out, and
-- so is coming without a sign-up. v0.19.9: joined = Att.Joined; only the
-- raids since this character joined.
function Att.Totals(records, joined)
	local by, counted = {}, {}
	joined = joined or {}
	for _, rec in ipairs(records) do
		local skip = Att.NotCounted(rec)
		if not skip then counted[#counted + 1] = rec.at end
		for _, r in ipairs(skip and {} or Att.Rows(rec)) do if not r.noSignup and sinceJoined(rec.at, joined[r.guid], r.credit) then
			local t = by[r.guid]
			if not t then
				t = { guid = r.guid, name = r.name, class = r.class, raids = 0, full = 0, late = 0, missed = 0,
					bench = 0, declined = 0, maybe = 0, changed = 0, changedLate = 0, signedUp = 0, credit = 0, early = 0 }
				by[r.guid] = t
			end
			t.raids = t.raids + 1
			t[r.result] = t[r.result] + 1
			if r.credit then t.credit = t.credit + 1 end
			-- Credit from just before the date in the log (JOIN_SLACK).
			if not sinceJoined(rec.at, joined[r.guid]) then t.early = t.early + 1 end
			if r.bench then t.bench = t.bench + 1 end
			-- v0.14.0: signed up at some point (now, or before a change).
			if r.signed == "y" or r.changed then t.signedUp = t.signedUp + 1 end
			if r.changed then t.changed = t.changed + 1 end
			if r.changedLate then t.changedLate = t.changedLate + 1 end
		end end
	end
	local out = {}
	for _, t in pairs(by) do
		t.counted = t.early
		for _, at in ipairs(counted) do if sinceJoined(at, joined[t.guid]) then t.counted = t.counted + 1 end end
		t.pct = math.floor(t.credit / t.counted * 100 + 0.5)
		out[#out + 1] = t
	end
	table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
	return out
end

---------------------------------------------------------------------------
-- Sharing between officers (v0.8.1): checks and merging (pure)
---------------------------------------------------------------------------
Att.MAX_PEOPLE = 120 -- people in one record
local function finite(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
local function str(v, max) return type(v) == "string" and #v > 0 and #v <= max end
local function optFinite(v) return v == nil or (finite(v) and v >= 0) end
local SIGNED = { y = true, t = true, n = true }

-- v0.19.0: the "doesn't count" mark (optional).
local function validNC(nc, now)
	return nc == nil or (type(nc) == "table" and type(nc.v) == "boolean" and finite(nc.u) and nc.u >= 0 and nc.u <= now + 300
		and (nc.by == nil or str(nc.by, 64)))
end
local function copyNC(nc) return nc and { v = nc.v, u = nc.u, by = nc.by } or nil end

-- Is a received record well formed? Everything received is untrusted.
local function validV2(r, now)
	if not str(r.id, 80) or not str(r.by, 64) or not str(r.raid, 20) then return false, "bad id" end
	if r.rs ~= nil and not SK.RaidBoard.ParseKeys(r.rs) then return false, "bad raids" end
	for _, k in ipairs({ "at", "began", "snaps", "u" }) do
		if not finite(r[k]) or r[k] < 0 then return false, "bad " .. k end
	end
	if r.u > now + 300 then return false, "from the future" end
	if not optFinite(r.last) or not optFinite(r.ended) then return false, "bad time" end
	for _, k in ipairs({ "people", "signed", "o", "w", "pb", "bench" }) do
		if type(r[k]) ~= "table" then return false, "bad lists" end
	end
	local function each(list, check)
		local n = 0
		for guid, v in pairs(list) do
			n = n + 1
			if n > Att.MAX_PEOPLE or not str(guid, 64) or not check(v) then return false end
		end
		return true
	end
	if not each(r.people, function(p)
		return type(p) == "table" and (p.name == nil or str(p.name, 64)) and (p.class == nil or str(p.class, 20))
	end) then return false, "bad person" end
	if not each(r.signed, function(v) return SIGNED[v] end) then return false, "bad sign-up" end
	if not each(r.o, function(v) return v == "s" or v == "l" end) then return false, "bad online" end
	if not each(r.w, function(v) return finite(v) and v >= 0 end) then return false, "bad change" end
	if not each(r.pb, function(v) return v == true end) then return false, "bad bench" end
	-- v0.18.46 (optional)
	if r.gs ~= nil and (type(r.gs) ~= "table" or not each(r.gs, function(v) return v == "s" or v == "l" end)) then
		return false, "bad group"
	end
	if r.pn ~= nil then
		if type(r.pn) ~= "table" then return false, "bad pugs" end
		local n = 0
		for name, v in pairs(r.pn) do
			n = n + 1
			if n > Att.MAX_PUGS or not str(name, 64) or name:find("|", 1, true) or v ~= true then return false, "bad pugs" end
		end
	end
	if not each(r.bench, function(b) return type(b) == "table" and finite(b.u) and (b.v == nil or type(b.v) == "boolean") end) then
		return false, "bad bench"
	end
	return true
end

function Att.ValidRecord(r, now)
	if type(r) ~= "table" then return false, "not a table" end
	if not validNC(r.nc, now) then return false, "bad count mark" end
	if r.v == 2 then return validV2(r, now) end
	if r.v ~= nil then return false, "unknown kind" end
	if not str(r.id, 80) or not str(r.by, 64) or not SK.RaidBoard.Raid(r.raid) then return false, "bad id" end
	for _, k in ipairs({ "at", "began", "total", "snaps", "u" }) do
		if not finite(r[k]) or r[k] < 0 then return false, "bad " .. k end
	end
	if r.u > now + 300 then return false, "from the future" end
	if not optFinite(r.last) or not optFinite(r.ended) then return false, "bad time" end
	local n = 0
	if type(r.people) ~= "table" or type(r.signed) ~= "table" or type(r.bench) ~= "table" then return false, "bad lists" end
	for guid, p in pairs(r.people) do
		n = n + 1
		if n > Att.MAX_PEOPLE or not str(guid, 64) or type(p) ~= "table" then return false, "bad person" end
		if not finite(p.inS) or not finite(p.bnS) or p.inS < 0 or p.bnS < 0 then return false, "bad minutes" end
		if not optFinite(p.first) or not optFinite(p.last) then return false, "bad person time" end
		if p.name ~= nil and not str(p.name, 64) then return false, "bad name" end
		if p.class ~= nil and not str(p.class, 20) then return false, "bad class" end
	end
	n = 0
	for guid, v in pairs(r.signed) do
		n = n + 1
		if n > Att.MAX_PEOPLE or not str(guid, 64) or not SIGNED[v] then return false, "bad sign-up" end
	end
	n = 0
	for guid, b in pairs(r.bench) do
		n = n + 1
		if n > Att.MAX_PEOPLE or not str(guid, 64) or type(b) ~= "table" or not finite(b.u)
			or (b.v ~= nil and type(b.v) ~= "boolean") then return false, "bad bench" end
	end
	return true
end

-- A clean copy with only the fields we know (what goes on the wire, and
-- what is stored from it).
function Att.Copy(r)
	if r.v == 2 then
		local out = { v = 2, id = r.id, by = r.by, raid = r.raid, rs = r.rs, at = r.at, began = r.began, last = r.last,
			ended = r.ended, snaps = r.snaps, u = r.u, people = {}, signed = {}, o = {}, w = {}, pb = {}, bench = {},
			nc = copyNC(r.nc) }
		for guid, p in pairs(r.people) do out.people[guid] = { name = p.name, class = p.class } end
		for _, k in ipairs({ "signed", "o", "w", "pb" }) do
			for guid, v in pairs(r[k]) do out[k][guid] = v end
		end
		for guid, b in pairs(r.bench) do out.bench[guid] = { v = b.v, u = b.u } end
		if r.gs then
			out.gs = {}
			for guid, v in pairs(r.gs) do out.gs[guid] = v end
		end
		if r.pn then
			out.pn = {}
			for name in pairs(r.pn) do out.pn[name] = true end
		end
		return out
	end
	local out = { id = r.id, by = r.by, raid = r.raid, at = r.at, began = r.began, last = r.last, ended = r.ended,
		total = r.total, snaps = r.snaps, u = r.u, people = {}, signed = {}, bench = {}, nc = copyNC(r.nc) }
	for guid, p in pairs(r.people) do
		out.people[guid] = { name = p.name, class = p.class, inS = p.inS, bnS = p.bnS, first = p.first, last = p.last }
	end
	for guid, v in pairs(r.signed) do out.signed[guid] = v end
	for guid, b in pairs(r.bench) do
		if type(b) == "boolean" then out.bench[guid] = { v = b, u = 0 } else out.bench[guid] = { v = b.v, u = b.u } end
	end
	return out
end

-- Merge a received record into what we hold. The recording with more checks
-- wins (two officers may record the same raid; an ended copy beats a
-- running one with as many); Bench choices merge per person, newest wins.
-- `recording` = we are writing this record right now (keep our body).
-- Returns the record to store (or nil to keep ours unchanged), changed.
local function merge2(have, inc)
	local changed = false
	-- v0.19.0: only a game that saw the start can say "online at the start".
	-- One that logged in later marks everyone online by then "s": next to a
	-- copy that saw it, that means late, and its sign-ups don't count.
	local haveSeen, incSeen = Att.StartSeen(have), Att.StartSeen(inc)
	if incSeen and not haveSeen then
		for guid, v in pairs(have.o) do if v == "s" then have.o[guid] = "l" end end
		changed = true
	end
	-- Online at the start beats late beats not seen, from either copy.
	for guid, v in pairs(inc.o) do
		if haveSeen and not incSeen then v = "l" end
		local mine = have.o[guid]
		if inc.signed[guid] and (not mine or (mine == "l" and v == "s")) then have.o[guid] = v; changed = true end
	end
	-- The copy that saw the start knows the sign-ups; else the newest one.
	if (haveSeen == incSeen and inc.u > have.u) or (incSeen and not haveSeen) then
		for _, k in ipairs({ "signed", "w", "pb" }) do
			have[k] = {}
			for guid, v in pairs(inc[k]) do have[k][guid] = v end
		end
		changed = true
	end
	for guid, p in pairs(inc.people) do
		if not have.people[guid] then have.people[guid] = { name = p.name, class = p.class }; changed = true end
	end
	-- v0.18.46: every officer's group sightings add up (on time beats late).
	for guid, v in pairs(inc.gs or {}) do
		have.gs = have.gs or {}
		local mine = have.gs[guid]
		if not mine or (mine == "l" and v == "s") then have.gs[guid] = v; changed = true end
	end
	if inc.pn then
		have.pn = have.pn or {}
		local n = 0
		for _ in pairs(have.pn) do n = n + 1 end
		for name in pairs(inc.pn) do
			if not have.pn[name] and n < Att.MAX_PUGS then have.pn[name] = true; n = n + 1; changed = true end
		end
	end
	if inc.began < have.began then have.began = inc.began; changed = true end
	if inc.ended and not have.ended then have.ended = inc.ended; changed = true end
	if inc.snaps > have.snaps then have.snaps = inc.snaps; changed = true end
	return changed
end

function Att.Merge(have, inc, recording)
	if not have then return Att.Copy(inc), true end
	if (have.v == 2) ~= (inc.v == 2) then
		-- A v0.8.0 group record and a v0.14.0 one for the same raid: keep ours.
		return have, false
	end
	local changed = false
	local out = have
	local nc = have.nc
	if inc.nc and (not nc or inc.nc.u > nc.u) then nc, changed = copyNC(inc.nc), true end
	local marked = changed
	if have.v == 2 then
		changed = merge2(have, inc) or marked
		recording = true -- the body was merged above
	end
	if not recording and (inc.snaps > have.snaps or (inc.snaps == have.snaps and inc.ended and not have.ended)) then
		out = Att.Copy(inc)
		for guid, b in pairs(have.bench or {}) do out.bench[guid] = type(b) == "boolean" and { v = b, u = 0 } or b end
		changed = true
	end
	out.nc = nc
	for guid, b in pairs(inc.bench) do
		local mine = out.bench[guid]
		local mineU = type(mine) == "table" and mine.u or (mine ~= nil and 0 or -1)
		if b.u > mineU then
			out.bench[guid] = { v = b.v, u = b.u }
			changed = true
		end
	end
	if changed then out.u = math.max(out.u or 0, inc.u) end
	return out, changed
end

---------------------------------------------------------------------------
-- Checking (stateful, v0.14.0)
---------------------------------------------------------------------------
Att.lastWhy = nil       -- why the last check was skipped (debug)
Att.checking = nil      -- the raid being checked right now (debug, UI)

function Att:Store(guild)
	guild = guild or SK.DBM:Guild()
	if not guild then return nil end
	guild.attendance = guild.attendance or {}
	return guild.attendance
end

-- Every officer's and raid leader's game checks (no /sr officer needed):
-- the more of them online at the start, the surer the result.
function Att.Enabled()
	return SK.RaidBoard.IsLeadSelf()
end

-- The raids to look at now: not cancelled, from ROSTER_BEFORE before the
-- start until LONGEST after it (to close what's still open). Pure.
function Att.EventsNow(board, now)
	local out = {}
	for _, e in pairs(board and board.events or {}) do
		-- v0.16.8: dungeon groups aren't checked (owner: "raids only");
		-- v0.18.21: nor voluntary raids (come if you want).
		if not e.x and not SK.RaidBoard.IsVoluntary(e) and now >= e.at - Att.ROSTER_BEFORE and now <= e.at + Att.LONGEST then
			out[#out + 1] = e
		end
	end
	table.sort(out, function(a, b) return a.at < b.at end)
	return out
end

local function trim(store)
	local list = Att.Sorted(store)
	for i = Att.MAX_RECORDS + 1, #list do store[list[i].id] = nil end
end

function Att:Check(ev, now)
	local store = self:Store()
	local guild = SK.DBM:Guild()
	local board = SK.RaidBoard:Get(guild)
	if not store or not board then return false end
	local signups = board.signups[ev.id] or {}
	if not next(signups) then Att.lastWhy = "nobody signed up"; return false end
	if Compat.InChatLockdown() then Att.lastWhy = "chat lockdown"; return false end
	local rec = store[ev.id]
	if rec and rec.v ~= 2 then Att.lastWhy = "an older record"; return false end
	if not rec then
		rec = Att.NewCheck(ev, Compat.PlayerGUID(), now)
		store[ev.id] = rec
		trim(store)
		Compat.RequestRoster() -- v0.19.0: a fresh list for the next check, still "at the start"
	end
	local online, names = {}, {}
	for guid, m in pairs(guild.members or {}) do
		if not m.leftAt then
			if m.online then online[guid] = true end
			names[guid] = { name = m.name, class = m.class }
		end
	end
	local group, why = Att.ReadGroup(Compat.RaidMembers(), guild.members, Att.Counted(signups),
		SK.Absences.Players(guild), function(name) return SK.Identity:ResolveSender(name) end)
	Att.lastGroupWhy = why
	Att.AddCheck(rec, now, online, names, signups, board.places and board.places[ev.id], group)
	Att.checking, Att.lastWhy = rec, nil
	SK:Fire("ATTENDANCE_UPDATED")
	return true
end

-- The window has closed: save it and share it with the other officers.
function Att:Close(rec, at)
	rec.ended = at
	rec.u = math.max(rec.u or 0, at)
	if Att.checking == rec then Att.checking = nil end
	local rows = Att.Rows(rec)
	local s = Att.Summary(rows)
	SK:Print("Attendance for %s: %d on time, %d late, %d no-show%s. Raids > Attendance shows it.%s",
		SK.RaidBoard.EventName(rec), s.full, s.late, s.missed, s.missed == 1 and "" or "s",
		Att.NotCounted(rec) and not Att.MarkedOut(rec) and
			(" It isn't on a " .. Att.RAID_DAYS_TEXT .. ", so it doesn't count unless an officer counts it there.") or "")
	if SK.AttendanceSync then SK.AttendanceSync:Share(rec.id) end
	SK:Fire("ATTENDANCE_UPDATED")
end

function Att:Tick(now)
	now = now or Compat.Now()
	if not Att.Enabled() then return end
	local store = self:Store()
	for _, ev in ipairs(Att.EventsNow(SK.RaidBoard:Get(), now)) do
		local rec = store and store[ev.id]
		if now < ev.at then
			-- A fresh roster for the start (the game's copy can be minutes old).
			if not self.asked or self.asked ~= ev.id then
				self.asked = ev.id
				Compat.RequestRoster()
			end
		elseif now <= ev.at + Att.LATE_FOR then
			if not (rec and rec.ended) then self:Check(ev, now) end
		elseif rec and rec.v == 2 and not rec.ended then
			self:Close(rec, ev.at + Att.LATE_FOR)
		end
	end
end

-- v0.19.0: officers say whether a recorded raid counts (called off, a
-- test, a voluntary night), shared with the others. Returns true or nil, why.
function Att:SetCounts(id, counts)
	local store = self:Store()
	local rec = store and store[id]
	if not rec then return nil, "unknown raid" end
	if not Att.Enabled() then return nil, "only officers and raid leaders can change attendance" end
	local now = Compat.Now()
	rec.nc = { v = not counts, u = math.max(now, rec.nc and rec.nc.u + 1 or 0), by = Compat.PlayerGUID() }
	rec.u = math.max(rec.u or 0, now)
	if SK.AttendanceSync then SK.AttendanceSync:Share(id) end
	SK:Fire("ATTENDANCE_UPDATED")
	return true
end

-- A bench tick an officer changed by hand (shared with the others).
function Att:ToggleBench(id, guid)
	local store = self:Store()
	local rec = store and store[id]
	if not rec then return end
	for _, r in ipairs(Att.Rows(rec)) do
		if r.guid == guid then
			local want = not r.bench
			local now = Compat.Now()
			rec.bench[guid] = { v = (want ~= r.benchAuto) and want or nil, u = now }
			rec.u = math.max(rec.u or 0, now)
			if SK.AttendanceSync then SK.AttendanceSync:Share(id) end
		end
	end
	SK:Fire("ATTENDANCE_UPDATED")
end

function Att:OnLogin()
	SK.NewTicker(Att.TICK, function() self:Tick() end)
end
