-- Raider check (v0.16.7, the guild's rule: "will be automatically promoted
-- to Raider when they have had at least 80% attendance over a two-month
-- period"; owner, 23 Nov: "signed and been available at raid start … for
-- 80% of the raids in a 2 month window. Basically check if they've
-- attended 13 out of the last 16 raids. Bench counts as attending. Raider
-- in both areas" = the planner's status and the guild rank).
--
-- Counted from the officers' attendance records (Core/Attendance.lua):
--   a raid   = one attendance record (one raid night) that started in the
--              last DAYS days and whose start check is over;
--   attended = attendance credit (Att.Credit, v0.19.0: signed up and online
--              at the start) on any of the player's characters; raids that
--              officers marked as not counting are left out;
--   judged   = at least MIN_RAIDS raids in the window, and records going
--              back FULL_DAYS days (so nobody moves after two weeks of
--              4 out of 4).
--
-- v0.19.9 (officers, 28 Dec): only raids since the player joined the guild,
-- and nobody is judged before they've been in it FULL_DAYS days (so a new
-- Trial Raider isn't promoted after a month of full attendance).
--
-- v0.19.0 (the officers' document, 22 Dec), by the guild rank of their main:
--   Trial Raider with at least PCT % of ALL those raids -> promote to Raider;
--   Raider with less                                    -> demote to Member.
-- A player with a character in an officer rank is never judged.
-- Nothing moves on its own: officers are told (UI/RankNotice.lua), see it on
-- Attendance > Players and in the roster planner, and press Make Raider or
-- Make Member: the planner status, and one guild rank per press via
-- C_GuildInfo.Promote / Demote, which the game's docs don't restrict.
local _, SK = ...

local Pr = SK:NewModule("Promotion")
local Compat = SK.Compat

Pr.DAYS = 60         -- the window ("two months")
Pr.PCT = 80          -- attended this share of the raids in it
Pr.MIN_RAIDS = 8     -- at least this many raids in the window
Pr.FULL_DAYS = 56    -- records must reach back this far (8 weeks)
Pr.PROMOTE_WAIT = 15 -- seconds before another rank change of the same person
Pr.MOVE_DAYS = 7     -- a change that needs two presses stays listed this long
Pr.STEP_TEXT = { promote = "Promote to Raider", demote = "Demote to Member" }

---------------------------------------------------------------------------
-- Counting (pure)
---------------------------------------------------------------------------
-- The raids that count at `now`, newest first.
function Pr.Raids(records, now)
	local from, Att = now - Pr.DAYS * 86400, SK.Attendance
	local out = {}
	for _, rec in pairs(records or {}) do
		if type(rec) == "table" and type(rec.at) == "number" and rec.at >= from
			and rec.at + Att.LATE_FOR <= now and not Att.NotCounted(rec) then
			out[#out + 1] = rec
		end
	end
	table.sort(out, function(a, b) return a.at > b.at end)
	return out
end

-- Do the records reach back far enough to judge two months?
function Pr.Covered(records, now)
	local oldest
	for _, rec in pairs(records or {}) do
		if type(rec) == "table" and type(rec.at) == "number" and not SK.Attendance.NotCounted(rec)
			and (not oldest or rec.at < oldest) then oldest = rec.at end
	end
	return oldest ~= nil and oldest <= now - Pr.FULL_DAYS * 86400
end

-- players = { [mainGuid] = { guid, guid, … } } (their characters).
-- joined = Att.Joined(members). Returns { [mainGuid] = { attended, raids, pct,
-- covered, new, ready, low } }: ready = PCT or more, low = less, neither while
-- it's too early to judge; new = in the guild less than two months.
function Pr.Check(records, now, players, joined)
	local raids = Pr.Raids(records, now)
	local covered = Pr.Covered(records, now)
	local out = SK.Attendance.Rates(raids, players, joined)
	for main, c in pairs(out) do
		local first = SK.Attendance.JoinedFirst(players[main], joined)
		c.new = first ~= nil and first > now - Pr.FULL_DAYS * 86400
		local judged = covered and not c.new and c.raids >= Pr.MIN_RAIDS
		local enough = c.raids > 0 and c.attended / c.raids * 100 >= Pr.PCT
		c.covered = covered
		c.ready = judged and enough
		c.low = judged and not enough
	end
	return out
end

local function count(c)
	return string.format("%d of %d raids (%d%%)", c.attended, c.raids, c.pct or 0)
end

-- "13 of 16 raids (81%)", plus the rank change it means, or why it's too
-- early to say.
function Pr.Text(c)
	if not c or c.raids == 0 then
		return c and c.new and "no recorded raids since they joined" or "no recorded raids in the last two months"
	end
	local s = count(c)
	if c.next == "promote" then return s .. ": ready for Raider" end
	if c.next == "demote" then return s .. ": below " .. Pr.PCT .. "%, back to Member" end
	if c.new then return s .. ": in the guild less than two months" end
	if not c.covered then return s .. ": not two months of records yet" end
	if c.raids < Pr.MIN_RAIDS then return s .. ": fewer than " .. Pr.MIN_RAIDS .. " raids recorded" end
	return s
end

-- "Promote Bob to Raider: 14 of 17 raids (82%)". r = a row from Annotate.
function Pr.ChangeText(r)
	return string.format(r.promo.next == "promote" and "Promote %s to Raider: %s" or "Demote %s to Member: %s",
		r.name, count(r.promo))
end

---------------------------------------------------------------------------
-- The guild rank (pure)
---------------------------------------------------------------------------
local function words(name)
	return " " .. (name:lower():gsub("[%p%c]", " "):gsub("%s+", " ")) .. " "
end

-- A rank's index (0 = Guild Master), read from the ranks members hold. A
-- rank named exactly the word ("Raider" or "Raiders") wins; otherwise the
-- highest rank with that word that isn't a trial or alt rank. nil when none
-- is seen.
local function rankIndex(members, word)
	local exact, loose
	for _, m in pairs(members or {}) do
		if type(m) == "table" and not m.leftAt and type(m.rank) == "string" and type(m.rankIndex) == "number" then
			local w = words(m.rank)
			if w == " " .. word .. " " or w == " " .. word .. "s " then
				if not exact or m.rankIndex < exact then exact = m.rankIndex end
			elseif w:find(" " .. word .. "s? ") and not w:find(" trials? ") and not w:find(" alts? ") then
				if not loose or m.rankIndex < loose then loose = m.rankIndex end
			end
		end
	end
	return exact or loose
end
function Pr.RaiderRank(members) return rankIndex(members, "raider") end
function Pr.MemberRank(members) return rankIndex(members, "member") end

-- How many ranks they are below Raider (0 = Raider or higher, nil = unknown).
function Pr.StepsToRaider(m, raiderIndex)
	if not raiderIndex or type(m) ~= "table" or type(m.rankIndex) ~= "number" then return nil end
	return math.max(0, m.rankIndex - raiderIndex)
end

-- Can I (my member entry) promote someone up to the Raider rank? The game
-- lets you give ranks below your own only.
function Pr.CanPromoteTo(me, raiderIndex)
	return type(me) == "table" and type(me.rankIndex) == "number" and raiderIndex ~= nil
		and raiderIndex > me.rankIndex
end

-- The rank change a player's attendance means: "promote", "demote" or nil.
-- c = their Pr.Check, m = their main's member entry, officer = one of their
-- characters has an officer rank, ranks = { raider, member } (indexes), move =
-- a change an officer here started that isn't finished ({ to, from, at }).
function Pr.NextStep(c, m, officer, ranks, move, now)
	if officer or type(m) ~= "table" then return nil end
	local tier = SK.RaidBoard.IsRaiderRank(m) and SK.RaidBoard.RankTier(m) or nil
	if tier == 2 and c.ready then return "promote" end
	if tier == 1 and c.low then return "demote" end
	-- Halfway: they're on a rank between where they were and where they're going.
	local to = move and (move.to == "promote" and ranks.raider or move.to == "demote" and ranks.member) or nil
	if to and now - move.at < Pr.MOVE_DAYS * 86400
		and m.rankIndex > math.min(to, move.from) and m.rankIndex < math.max(to, move.from) then
		return move.to
	end
	return nil
end

---------------------------------------------------------------------------
-- Rows for the planner: adds r.promo (Pr.Check + next, steps) to each
-- RosterPlan row. moves = SK.DB.rankMoves; finished ones are removed from it.
-- Returns the rows with a rank change, promotions first, then by name.
---------------------------------------------------------------------------
function Pr.Annotate(rows, records, now, members, moves)
	members, moves = members or {}, moves or {}
	local players = {}
	for _, r in ipairs(rows) do players[r.guid] = r.chars or { r.guid } end
	local checks = Pr.Check(records, now, players, SK.Attendance.Joined(members))
	local ranks = { raider = Pr.RaiderRank(members), member = Pr.MemberRank(members) }
	local changes = {}
	for _, r in ipairs(rows) do
		local c, m, officer = checks[r.guid], members[r.guid], false
		for _, g in ipairs(players[r.guid]) do
			officer = officer or SK.RaidBoard.IsLeadRank(members[g]) or SK.RaidBoard.CREATORS[g] == true
		end
		local move = moves[r.guid]
		c.next = Pr.NextStep(c, m, officer, ranks, move, now)
		if move and (now - move.at >= Pr.MOVE_DAYS * 86400 or m and m.rankIndex ~= move.from and c.next ~= move.to) then
			moves[r.guid] = nil
		end
		if c.next == "promote" then
			c.steps = Pr.StepsToRaider(m, ranks.raider)
		elseif c.next == "demote" and ranks.member then
			c.steps = math.max(0, ranks.member - m.rankIndex)
		end
		r.promo = c
		if c.next then changes[#changes + 1] = r end
	end
	table.sort(changes, function(a, b)
		if a.promo.next ~= b.promo.next then return a.promo.next == "promote" end
		return a.name:lower() < b.name:lower()
	end)
	return changes
end

---------------------------------------------------------------------------
-- Actions (officers)
---------------------------------------------------------------------------
Pr.pending = {} -- guid -> { at, from } a rank change we asked the game for

function Pr:Records(guild)
	local store = SK.Attendance:Store(guild)
	return store or {}
end

-- One guild rank towards `target` (its index; nil = no such rank seen).
-- to = "promote" | "demote". Returns what to tell the officer, or nil when
-- they're already there.
local function moveRank(guild, r, to, target)
	local up, name = to == "promote", to == "promote" and "Raider" or "Member"
	local m = guild.members[r.guid]
	if not target then return "no guild rank called " .. name .. " seen, so their rank wasn't changed" end
	local steps = m and type(m.rankIndex) == "number" and (up and m.rankIndex - target or target - m.rankIndex) or 0
	if steps <= 0 then return nil end
	local me, now = guild.members[Compat.PlayerGUID() or ""], Compat.Now()
	local wait = Pr.pending[r.guid]
	if wait and wait.from == m.rankIndex and now - wait.at < Pr.PROMOTE_WAIT then
		return "still waiting for the game to show their new rank"
	end
	local allowed
	if up then
		allowed = Pr.CanPromoteTo(me, target) and Compat.CanGuildPromote()
	else -- the game lets you demote ranks below your own only
		allowed = me and type(me.rankIndex) == "number" and me.rankIndex < m.rankIndex and Compat.CanGuildDemote()
	end
	if not allowed then return "your guild rank can't " .. to .. " to " .. name .. ", so their rank wasn't changed" end
	if not (up and Compat.GuildPromote or Compat.GuildDemote)(m.name) then
		return "the game didn't take it; use the guild window"
	end
	Pr.pending[r.guid] = { at = now, from = m.rankIndex }
	SK.DB.rankMoves[r.guid] = { to = to, from = m.rankIndex, at = now }
	Compat.RequestRoster()
	return steps == 1 and ("asked the game to " .. to .. " them to " .. name)
		or string.format("asked the game to %s them one rank (%d more to %s: press again)", to, steps - 1, name)
end

-- Planner status Raider, then one guild rank up (if below Raider). Returns
-- ok, message.
function Pr:MakeRaider(r)
	local guild = SK.DBM:Guild()
	if not guild then return false, "not in a guild" end
	local said = {}
	if r.status ~= "r" then
		local ok, why = SK.OfficerDir:SetStatus(r.guid, "r")
		if not ok then return false, tostring(why) end
		said[#said + 1] = "status set to Raider"
	end
	said[#said + 1] = moveRank(guild, r, "promote", Pr.RaiderRank(guild.members))
	if #said == 0 then said[1] = "already Raider" end
	return true, table.concat(said, "; ")
end

-- v0.19.0: takes the planner status Raider off (Backup and Social stay),
-- then one guild rank down (if above Member). Returns ok, message.
function Pr:MakeMember(r)
	local guild = SK.DBM:Guild()
	if not guild then return false, "not in a guild" end
	local said = {}
	if SK.OfficerDir.StatusOf(SK.OfficerDir:Get(guild) or {}, r.guid) == "r" then
		local ok, why = SK.OfficerDir:SetStatus(r.guid, nil)
		if not ok then return false, tostring(why) end
		said[#said + 1] = "no longer Raider in the planner"
	end
	said[#said + 1] = moveRank(guild, r, "demote", Pr.MemberRank(guild.members))
	if #said == 0 then said[1] = "already Member" end
	return true, table.concat(said, "; ")
end
