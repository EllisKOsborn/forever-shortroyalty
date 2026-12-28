-- Reserve+ loot night (v0.9.0): what the loot officer's addon does during
-- a raid. Only with the officer tools on (/sr officer, Officer or Raid
-- Leader rank). Local to the officer's game (SK.DB.lootNight); what matters
-- for everyone (wins, the end-of-night bonus, learned loot) goes into the
-- shared points history through Core/Reserves.lua.
--
--   night = { e = raid id, raid = raid key, started,
--             kills  = { { id, name, at } },          boss kills (ENCOUNTER_END)
--             drops  = { { i = itemID, at, k = kill index } }, seen in loot windows
--             rolls  = { [itemID] = { { guid, name, roll, min, max, at } } },
--             current = itemID being rolled for,
--             timer  = { i = itemID, at, ends, stopped }  v0.17.0 roll timer
--             won    = { [guid] = { [itemID] = true } },
--             awards = { { i, g, at, id = history entry } },
--             seen   = { [guid] = true },           in the raid group at some point
--             out    = { [guid] = true },           left out of the bonus by the officer
--             saved  = history entry id once the bonus is saved }
--
-- Pure parts (tested): Tonight, MatchName, AddRoll, AddDrops, Where,
-- EndRows, PostText, AwardText, RollText, ResultLine, ResultMessages, StartText.
local _, SK = ...

local LN = SK:NewModule("LootNight")
local Compat = SK.Compat
local R, Board = SK.Reserves, SK.RaidBoard

LN.BEFORE = 3 * 3600       -- a raid counts as "tonight" from 3 h before its start
LN.AFTER = 8 * 3600        -- until 8 h after
LN.MIN_QUALITY = 3         -- rare and better drops are listed and learned
LN.KEEP = 10               -- nights kept on this computer
LN.TIMER = 10              -- v0.17.0: default roll timer in seconds (officers can change it)
LN.TIMER_MIN, LN.TIMER_MAX = 5, 60
LN.CHAT_MAX = 255          -- one chat message
LN.RESULTS_SHOWN = 10      -- roll lines posted after a roll-out; the rest as "+N more"
LN.NOTE = "/roll for MS or /roll 99 for OS"

---------------------------------------------------------------------------
-- Pure helpers
---------------------------------------------------------------------------
-- Tonight's raid: not cancelled, starting within BEFORE..AFTER of now; the
-- one closest to its start wins. v0.18.3: a dungeon group counts too.
function LN.Tonight(board, now)
	local best, bestD
	for _, e in pairs(board and board.events or {}) do
		-- v0.18.8: never a member's alt run or an "Other group".
		if not e.x and SK.RaidBoard.HasLoot(e) and e.at - LN.BEFORE <= now and now <= e.at + LN.AFTER then
			local d = math.abs(now - e.at)
			if not bestD or d < bestD or (d == bestD and e.id < best.id) then best, bestD = e, d end
		end
	end
	return best
end

-- A name from chat ("First Surname", or just "First") -> a raid member's
-- GUID. members = { { name, guid } }. Exact name first, then a first name
-- that only one member has.
function LN.MatchName(name, members)
	if type(name) ~= "string" then return nil end
	local lower = name:lower()
	for _, m in ipairs(members) do
		if m.guid and m.name and m.name:lower() == lower then return m.guid end
	end
	local first = lower:match("^(%S+)")
	local found
	for _, m in ipairs(members) do
		if m.guid and m.name and m.name:lower():match("^(%S+)") == first then
			if found then return nil end
			found = m.guid
		end
	end
	return found
end

-- Records a roll for the item being rolled for. Returns true if kept.
function LN.AddRoll(night, guid, name, roll, lo, hi, at)
	if not night.current or not guid then return false end
	night.rolls[night.current] = night.rolls[night.current] or {}
	local list = night.rolls[night.current]
	if #list >= 80 then return false end
	-- v0.17.0: after the roll timer for this item ran out (or Stop), a roll
	-- is shown as too late and doesn't count.
	local t = night.timer
	local late = t and t.i == night.current and (at > t.ends or (t.stopped and at >= t.ends)) or nil
	-- v0.19.12: a roll for the reservers only: anyone else's is shown and
	-- doesn't count. used = their reserve already got them a copy tonight.
	local mine = t and t.i == night.current
	local out = mine and t.only and not t.only[guid] or nil
	local used = mine and t.used and t.used[guid] or nil
	list[#list + 1] = { guid = guid, name = name, roll = roll, min = lo, max = hi, at = at, late = late, out = out, used = used }
	return true
end

-- Adds the items of one loot window. The same corpse can be opened many
-- times, so per kill only the most copies seen at once are kept.
-- items = { { itemID, quality } }. Returns the item IDs that are new drops.
function LN.AddDrops(night, items, at)
	local k = #night.kills
	local inWindow, have = {}, {}
	for _, it in ipairs(items) do
		if (it.quality or 0) >= LN.MIN_QUALITY then inWindow[it.itemID] = (inWindow[it.itemID] or 0) + 1 end
	end
	for _, d in ipairs(night.drops) do
		if d.k == k then have[d.i] = (have[d.i] or 0) + 1 end
	end
	local new = {}
	for i, n in pairs(inWindow) do
		for _ = (have[i] or 0) + 1, n do
			night.drops[#night.drops + 1] = { i = i, at = at, k = k }
			new[#new + 1] = i
		end
	end
	table.sort(new)
	return new
end

-- Where someone was tonight, for NightGrants: "raid" if seen in the raid
-- group, else what the lock recorded ("bench" / "offline"), else nil.
function LN.Where(night, lock)
	return function(g)
		if night.seen[g] then return "raid" end
		return lock and not lock.x and lock.b and lock.b[g] or nil
	end
end

-- v0.19.0 (the officers' document: "If you earn attendance credit for a
-- raid, you're eligible for a bonus … even if you weren't invited"; owner:
-- voluntary raids "should not give bonus points"): who gets the bonus.
-- rec = this game's attendance record of the raid (or nil). Returns
-- where(guid) for R.NightGrants and why (kind):
--   "voluntary"  nobody
--   "wait"       the start hasn't been checked yet, or our game missed it
--                and the check still runs: nobody so far
--   "credit"     everyone with attendance credit
--   "none"       no attendance on this game: the old rule (in the raid, or
--                online on the bench), only used by End of night. Pure.
function LN.WhoGets(ev, night, lock, rec, now)
	if ev and Board.IsVoluntary(ev) then return function() return "voluntary" end, "voluntary" end
	if ev and now < ev.at + SK.Attendance.ON_TIME then return function() return "wait" end, "wait" end
	-- Our game came online after the start: it can't tell late from on time,
	-- so it waits for the check to end (another officer's copy may arrive).
	if rec and not SK.Attendance.StartSeen(rec) and now <= ev.at + SK.Attendance.LATE_FOR then
		return function() return "wait" end, "wait"
	end
	if rec and rec.snaps > 0 then
		local credit = SK.Attendance.Credit(rec)
		return function(g) return credit[g] and "raid" or "nocredit" end, "credit"
	end
	return LN.Where(night or { seen = {} }, lock), "none"
end

local WHY_NOT = { ["not there"] = "Not there", nocredit = "No attendance credit",
	voluntary = "Voluntary raid: no bonus", wait = "The start hasn't been checked yet" }

-- The end-of-night list for the officer's check: one row per reserver,
-- { guid, items, result = "bonus" | "won" | "nothing" | "out", why }.
-- grants exclude anyone the officer left out. where, kind: LN.WhoGets
-- (without them: the rule before v0.19.0).
function LN.EndRows(night, picks, lock, where, kind)
	local grants, skipped, wonItems = R.NightGrants(picks, where or LN.Where(night, lock), night.won)
	local rows = {}
	for g, set in pairs(picks) do
		local items = {}
		for i, n in pairs(set) do for _ = 1, n do items[#items + 1] = i end end
		table.sort(items)
		local row = { guid = g, items = items, won = wonItems[g] }
		if grants[g] then
			row.result = night.out[g] and "out" or "bonus"
			row.bonusItems = grants[g]
			row.why = kind == "credit" and "Signed up and online at the start"
				or night.seen[g] and "In the raid" or "On the bench, online at the lock"
		elseif skipped[g] == "won it" then
			row.result, row.why = "won", "Won it: points go to 0"
		else
			row.result = "nothing"
			row.why = WHY_NOT[skipped[g]] or "On the bench, offline at the lock"
		end
		rows[#rows + 1] = row
	end
	local final = {}
	for g, items in pairs(grants) do
		if not night.out[g] then final[g] = items end
	end
	return rows, final
end

-- Text for raid chat: who reserved the item, with their points.
function LN.PostText(name, reservers)
	if #reservers == 0 then return string.format("%s: nobody reserved it.", name) end
	local parts = {}
	for _, r in ipairs(reservers) do
		parts[#parts + 1] = r.name .. ((r.count or 1) > 1 and (" ×" .. r.count) or "")
			.. (r.points and r.points ~= 0 and (" (" .. r.points .. ")") or "")
	end
	return string.format("%s: reserved by %s. Points count on MS rolls.", name, table.concat(parts, ", "))
end

-- v0.17.0: the raid warning when a roll-out starts. only (v0.19.12): just
-- the players who reserved it roll.
function LN.StartText(name, seconds, note, only)
	return string.format("Roll for %s%s: %s. %d seconds.", name, only and ", reservers only" or "", note or LN.NOTE, seconds)
end

-- v0.19.12: someone reserved it, but everyone may roll now.
function LN.OpenText(name)
	return string.format("%s: nobody who reserved it is rolling, so everyone can.", name)
end

-- v0.19.12 (owner, 28 Dec: "why can people roll on the item as MS if
-- someone has soft reserved it?"): who a roll-out is for. reservers = {
-- { guid, count } } (R.ReservedBy); here = { [guid] = true }, the group;
-- awards = night.awards; undone = the ledger's undone ids. Returns only =
-- { [guid] = true }, the reservers in the group who didn't get their copies
-- yet, or nil when there's nobody (everyone rolls), and used = { [guid] =
-- true }, whose reserve is used up (their roll is a normal one). Pure.
function LN.RollFor(reservers, here, awards, itemID, undone)
	local got, only, used = {}, {}, {}
	for _, a in ipairs(awards or {}) do
		if a.i == itemID and not (undone and a.id and undone[a.id]) then got[a.g] = (got[a.g] or 0) + 1 end
	end
	for _, r in ipairs(reservers) do
		if (got[r.guid] or 0) >= (r.count or 1) then used[r.guid] = true
		elseif here[r.guid] then only[r.guid] = true end
	end
	return next(only) and only or nil, used
end

-- v0.19.12: a roll for the reservers is over and none of them rolled, so the
-- next Start opens it to everyone. Pure.
function LN.Unanswered(night)
	local t = night and night.timer
	if not (t and t.only and t.stopped and t.i == night.current) then return false end
	for _, r in ipairs(night.rolls[night.current] or {}) do
		if not r.out and not r.late and R.RollSpec(r.min, r.max) then return false end
	end
	return true
end

-- v0.17.0 (owner, 3 Dec): "Bob rolls 90 + 40 = 130 (MS, SR)": the real
-- roll, the bonus points, the total. Without points: "+ 0" so every line
-- reads the same.
function LN.RollText(name, row)
	return string.format("%s rolls %d + %d = %d (%s%s)", name, row.roll, row.bonus or 0, row.total or row.roll,
		row.spec or "MS", row.reserved and ", SR" or "")
end

-- v0.18.49 (owner, 21 Dec, raid chat screenshot: "this is a cluster fuck
-- to read"): the total and the detail in brackets: 106, "86+20 SR" with
-- reserve points; 86, "SR" reserved without points; 86, nil otherwise.
function LN.ScoreParts(row)
	local total = row.total or row.roll
	local bonus = row.bonus or 0
	if bonus ~= 0 then
		return total, string.format("%d%+d%s", row.roll, bonus, row.reserved and " SR" or "")
	end
	return total, row.reserved and "SR" or nil
end

-- v0.19.2 (owner, 27 Dec, the game's own "Need Roll - 89 for [item] by Bob"
-- lines): the rolls that decide the item, i.e. everyone in the winner's
-- group of R.Rank: the reservers' MS rolls when one of them rolled, else
-- the MS rolls, else (nobody rolled MS) the OS rolls.
function LN.DecidingRolls(rows)
	local out, top = {}, rows[1]
	for _, r in ipairs(rows) do
		if (r.spec or "MS") == (top.spec or "MS") and (r.reserved or false) == (top.reserved or false) then
			out[#out + 1] = r
		end
	end
	return out
end

-- "SR Roll - 106 (86+20) for [Item] by Bob", "MS Roll - 89 for [Item] by
-- Cat"; a reserver's OS roll says "(SR)".
function LN.ResultLine(item, name, row)
	local ms = (row.spec or "MS") == "MS"
	local total, detail = LN.ScoreParts(row)
	if ms and detail then
		detail = detail ~= "SR" and detail:gsub(" SR$", "") or nil
	end
	return string.format("%s Roll - %d%s for %s by %s", ms and row.reserved and "SR" or row.spec or "MS", total,
		detail and (" (" .. detail .. ")") or "", item, name)
end

-- The results for raid chat: a line per deciding roll, best first, at most
-- `max`, then how many more; a tie at the top names who re-rolls. `item`
-- is the item's chat link (or "[Name]"). only (v0.19.12): the roll was for
-- its reservers.
function LN.ResultMessages(item, rows, nameFn, max, only)
	max = max or LN.RESULTS_SHOWN
	if #rows == 0 then return { string.format("%s: nobody %srolled.", item, only and "who reserved it " or "") } end
	local msgs, tied = {}, {}
	local shown = LN.DecidingRolls(rows)
	for i, r in ipairs(shown) do
		if i <= max then msgs[i] = LN.ResultLine(item, nameFn(r.guid), r) end
		if r.tie then tied[#tied + 1] = nameFn(r.guid) end
	end
	local more = #shown - max
	if more > 0 then
		local r = shown[1]
		local spec = r.spec or "MS"
		msgs[#msgs + 1] = string.format("+%d more %s roll%s for %s.", more, spec == "MS" and r.reserved and "SR" or spec,
			more == 1 and "" or "s", item)
	end
	if #tied > 0 then
		local text = string.format("Tie for %s: %s. Re-roll.", item, table.concat(tied, ", "))
		msgs[#msgs + 1] = #text <= LN.CHAT_MAX and text or string.format("Tie for %s: re-roll.", item)
	end
	return msgs
end

-- The item tooltip line on a raid night (as Gargul shows): "Reserved by
-- 3: Cat 120, Bob 30, Dan" with each reserver's points on it, most points
-- first, at most `max` names. nil when nobody reserved it.
function LN.TooltipText(st, picks, itemID, nameFn, max)
	local list = {}
	for _, r in ipairs(R.ReservedBy(picks, itemID)) do
		list[#list + 1] = { name = nameFn(r.guid), points = R.PointsOf(st, r.guid, itemID), count = r.count }
	end
	if #list == 0 then return nil end
	table.sort(list, function(a, b)
		if a.points ~= b.points then return a.points > b.points end
		return a.name < b.name
	end)
	local parts = {}
	for i, r in ipairs(list) do
		if i > (max or 5) then parts[#parts + 1] = "+" .. (#list - (max or 5)); break end
		parts[#parts + 1] = r.name .. (r.points ~= 0 and (" " .. r.points) or "") .. (r.count > 1 and (" ×" .. r.count) or "")
	end
	return string.format("Reserved by %d: %s", #list, table.concat(parts, ", "))
end

-- row = the winner's roll (nil when given without a roll).
-- v0.18.49: "[Item] goes to Bob (MS 106: 86+20 SR)." / "(MS 86)".
function LN.AwardText(name, winner, row)
	if not row then return string.format("%s goes to %s.", name, winner) end
	local total, detail = LN.ScoreParts(row)
	return string.format("%s goes to %s (%s %d%s).", name, winner, row.spec or "MS", total,
		detail and (": " .. detail) or "")
end

-- What a win keeps (Reserves.Won `how`): the winning roll and the best
-- rolls with names. rows from Reserves.Rank.
function LN.WinRecord(winnerGUID, rows, nameFn)
	local how, rr = {}, {}
	for _, r in ipairs(rows) do
		if #rr < R.MAX_ROLLS_KEPT then
			local n = tostring(nameFn(r.guid) or "?"):gsub("[|%c]", ""):sub(1, R.MAX_NAME)
			if n == "" then n = "?" end
			rr[#rr + 1] = { n = n, r = r.roll, b = r.bonus or 0, s = r.spec or "MS" }
		end
		if r.guid == winnerGUID then how.sp, how.ro, how.bo = r.spec or "MS", r.roll, r.bonus or 0 end
	end
	if #rr > 0 then how.rr = rr end
	return how
end

---------------------------------------------------------------------------
-- The stored nights and actions (officer)
---------------------------------------------------------------------------
local function store()
	SK.DB.lootNight = SK.DB.lootNight or {}
	-- v0.18.17 fresh start: nights from before it go (once).
	if SK.DB.lootNightFresh ~= R.FRESH_FROM then
		for id, n in pairs(SK.DB.lootNight) do
			if type(n) ~= "table" or (n.started or 0) < R.FRESH_FROM then SK.DB.lootNight[id] = nil end
		end
		SK.DB.lootNightFresh = R.FRESH_FROM
	end
	return SK.DB.lootNight
end

function LN.New(ev, now)
	return { e = ev.id, raid = ev.raid, started = now, kills = {}, drops = {}, rolls = {}, won = {},
		awards = {}, seen = {}, out = {} }
end

-- The night for a raid id; create = make it if missing (officers only).
function LN:Night(raidID, create)
	local nights = store()
	local n = nights[raidID]
	if not n and create then
		local ev = R.Event(raidID)
		if not ev then return nil end
		n = LN.New(ev, Compat.Now())
		nights[raidID] = n
		-- Keep the newest few.
		local list = {}
		for id, x in pairs(nights) do list[#list + 1] = { id = id, at = x.started or 0 } end
		table.sort(list, function(a, b) return a.at > b.at end)
		for i = LN.KEEP + 1, #list do nights[list[i].id] = nil end
	end
	return n
end

-- v0.18.3: any group, not just a raid group (a UBRS run may be a party).
-- v0.18.10: a raid group again (owner, 8 Dec: windows popped up in a
-- Stratholme party the evening of a UBRS group, and Stratholme drops were
-- learned into UBRS's loot list). UBRS is a 10-player raid group.
function LN.Active()
	return Board.OfficerView() and Compat.GroupState() == "raid" and not SK.LootMaster.Off() -- v0.18.16 Loot off
end

-- v0.18.3: who's in the group: { { guid, name } } (raid, else you and the
-- party: party names are matched to guild members by name).
function LN.GroupMembers()
	local out = {}
	for _, m in ipairs(Compat.RaidMembers()) do
		if m.guid then out[#out + 1] = { guid = m.guid, name = m.name } end
	end
	if #out > 0 then return out end
	local me = Compat.PlayerGUID()
	if me then
		local m = SK.Identity:Member(me)
		out[1] = { guid = me, name = m and m.name or Compat.PlayerFullName() }
	end
	for _, n in ipairs(Compat.PartyNames()) do
		local g = SK.Identity:ResolveSender(n)
		if g then out[#out + 1] = { guid = g, name = n } end
	end
	return out
end

-- The raid running now (for the officer), and its night.
function LN:Current(create)
	local ev = LN.Tonight(Board:Get(), Compat.Now())
	if not ev then return nil end
	return ev, self:Night(ev.id, create)
end

-- Everyone in the raid group counts as "seen" tonight.
function LN:NoteRaid(night)
	for _, m in ipairs(LN.GroupMembers()) do
		if m.guid then night.seen[m.guid] = true end
	end
end

function LN:Changed()
	SK:Debounce("lootnightui", 0.5, function() SK:Fire("LOOTNIGHT_UPDATED") end)
end

function LN:OnRoll(msg)
	if not LN.Active() then return end
	local name, roll, lo, hi = Compat.ParseRoll(msg)
	if not name then return end
	local _, night = self:Current(false)
	if not night or not night.current then return end
	local guid = LN.MatchName(name, LN.GroupMembers())
	if LN.AddRoll(night, guid, name, roll, lo, hi, Compat.Now()) then self:Changed() end
end

-- v0.19.11 (owner, 28 Dec: "why is it showing UBRS loot in hyjal?"): a
-- raid is "tonight" for hours before and after its start, so an officer in
-- a dungeon or battleground then isn't in that raid: nothing there counts.
function LN.Elsewhere(ev)
	return not Board.IsGroup(ev) and Compat.InInstance() and not Compat.InRaidInstance()
end

function LN:OnLootOpened()
	if not LN.Active() then return end
	local ev = self:Current(false)
	if not ev or LN.Elsewhere(ev) then return end
	local night = self:Night(ev.id, true)
	if not night then return end
	self:NoteRaid(night)
	local items, quality = Compat.LootItems(), {}
	for _, it in ipairs(items) do quality[it.itemID] = it.quality end
	local new = LN.AddDrops(night, items, Compat.Now())
	if #new > 0 then
		-- Learn items the raid's list doesn't have yet (shared with everyone).
		local list = {}
		for _, i in ipairs(R.EventLoot(R:State(), ev)) do list[i] = true end
		-- v0.14.0: on a night with several instances a new item is filed
		-- under the first; a night still to be decided learns nothing.
		-- v0.18.30 (owner, 13 Dec: History was "super messy, just including
		-- all my UBRS runs … should only do it for our raid events"): dungeon
		-- groups and members' groups learn nothing (they still roll).
		-- v0.19.11: only inside a raid, and only what belongs to it.
		local learn = ev.raid ~= SK.RaidBoard.TBD and not SK.RaidBoard.IsGroup(ev) and Compat.InRaidInstance()
		for _, i in ipairs(new) do
			if not list[i] and learn and R.Belongs(ev.raid, i, quality[i], SK.Data.LOOT) then
				R:AddLoot(ev.raid, i, R.LEARN_REASON)
			end
			list[i] = true
		end
		if not night.current then night.current = new[1] end
		self:Changed()
	end
end

function LN:OnEncounterEnd(id, name, success)
	if not LN.Active() or not (success == 1 or success == true) then return end
	local ev = self:Current(false)
	if not ev or LN.Elsewhere(ev) then return end
	local night = self:Night(ev.id, true)
	if not night then return end
	night.kills[#night.kills + 1] = { id = id, name = name, at = Compat.Now() }
	self:NoteRaid(night)
	self:Changed()
end

-- Officer picks the item to roll for (also an item added by hand).
function LN:Select(raidID, itemID)
	local night = self:Night(raidID, true)
	if not night then return end
	night.current = itemID
	self:Changed()
end

-- Adds an item by hand (it dropped, but the loot window wasn't read).
function LN:AddItem(raidID, itemID)
	local night = self:Night(raidID, true)
	if not night or not R.IsItem(itemID) then return end
	night.drops[#night.drops + 1] = { i = itemID, at = Compat.Now(), k = #night.kills, hand = true }
	night.current = itemID
	self:Changed()
end

-- v0.17.0: the roll timer. Start: the item is rolled for, rolls count
-- until `seconds` from now; Stop (or the time running out) ends it.
-- only, used (v0.19.12) = LN.RollFor(...).
function LN:Start(raidID, itemID, seconds, only, used)
	local night = self:Night(raidID, true)
	if not night or not R.IsItem(itemID) then return nil end
	local now = Compat.Now()
	night.current = itemID
	local t = { i = itemID, at = now, ends = now + seconds, only = only, used = used }
	night.timer = t
	night.ran = true
	SK:Debounce("loottimer", seconds, function()
		if night.timer == t and not t.stopped then
			t.stopped = true
			self:Changed()
			SK:Fire("LOOTNIGHT_TIMEUP", itemID)
		end
	end)
	self:Changed()
	return t
end

function LN:Stop(raidID)
	local night = self:Night(raidID, false)
	local t = night and night.timer
	if not t or t.stopped then return nil end
	t.stopped = true
	t.ends = math.min(t.ends, Compat.Now())
	self:Changed()
	return t
end

-- Seconds left on the running timer for this night's current item, or nil.
function LN.TimeLeft(night, now)
	local t = night and night.timer
	if not t or t.stopped or t.i ~= night.current then return nil end
	return math.max(0, t.ends - now)
end

-- v0.18.7: why an Alt-click isn't taken, as a chat line, or nil to stay
-- quiet. Before this it did nothing without a word (7 Dec, UBRS, master
-- loot on: "They alt click the item and nothing happens"). Pure; tested.
--   isLead = an officer rank; officerView = /sr officer on;
--   tonight = a raid or group counts now; masterLooter = I'm master looter.
function LN.AltClickWhy(isLead, officerView, tonight, masterLooter)
	if not isLead then
		if masterLooter then
			return "Only officers and raid leaders (or a Loot Master rank) can run Loot night. Hand this out with the game's " ..
				"popup (click the item) or ask an officer to be master looter."
		end
		return nil -- a member Alt-clicking in their bags: not for us, say nothing
	end
	if not officerView then
		return "Officer tools are off on this character: type /sr officer, then Alt-click the item again."
	end
	if not tonight then
		return "No raid or dungeon group for now in Short Royalty. Make it on Raids > Calendar (it counts from 3 hours " ..
			"before its start time), then Alt-click the item again."
	end
	return nil
end

LN.EXPLAIN_EVERY = 5 -- seconds between the same explanation in chat
local explained = {}
function LN:Explain(text)
	local now = Compat.Now()
	if explained[text] and now - explained[text] < LN.EXPLAIN_EVERY then return end
	explained[text] = now
	LN.lastAltWhy = text
	SK:Print("%s", text)
end

-- v0.17.0: an officer Alt-clicks an item (bags, loot window, a chat link):
-- tonight's Loot night rolls for it. Returns true if it was taken.
-- v0.18.7: fromHook = a real Alt-click: say why when it isn't taken, and a
-- lead rank who is master looter gets the officer tools switched on.
-- v0.18.10: a real Alt-click only counts for a master looter in a raid
-- with the loot master tools on (SK.LootMaster); anywhere else it does
-- nothing and says nothing.
function LN:AltClick(itemID, fromHook)
	if not R.IsItem(itemID) then return false end
	if SK.LootMaster.Off() then -- v0.18.16 Loot off: silent from the hook
		if not fromHook then SK.LootMaster:Refuse() end
		return false
	end
	if fromHook and not (SK.LootMaster.On() and Compat.GroupState() == "raid") then return false end
	local ev = LN.Tonight(Board:Get(), Compat.Now())
	if fromHook then
		local me, isLead = Compat.PlayerGUID(), Board.IsLeadSelf()
		local ml = Compat.MasterLoot().me
		if not ml then return false end
		if me and isLead and ml and not Board.OfficerView() then
			SK.DB.officer[me] = true
			SK:Print("Officer tools are on for this character (the same as /sr officer).")
		end
		local why = LN.AltClickWhy(isLead, Board.OfficerView(), ev ~= nil, ml)
		if why then self:Explain(why) end
	end
	if not Board.OfficerView() then return false end
	local night = ev and self:Night(ev.id, true)
	if not night then return false end
	LN.lastAltWhy = nil
	local known = false
	for _, d in ipairs(night.drops) do if d.i == itemID then known = true end end
	if known then self:Select(ev.id, itemID) else self:AddItem(ev.id, itemID) end
	SK:Fire("LOOTNIGHT_SHOW", itemID)
	return true
end

-- v0.18.6: the game's own master-loot popup (Master Looter / Assign Loot /
-- Request Roll) gets "Roll with Short Royalty". An officer clicked "Request
-- Roll" on 7 Dec: that's the game's Need/Greed roll, which knows nothing of
-- reserves or points, and no /roll lines came for us to read. Which entry
-- to show, or nil for none. Pure; tested.
--   isLead = an officer or raid leader rank; tonight = LN.Tonight(...);
--   rolling = a roll-out is running now.
LN.MENU_TEXT = "Roll with Short Royalty"
LN.TAKE_TEXT = "Take all to my bags"
function LN.MenuEntry(isLead, tonight, rolling)
	if not isLead then return nil end
	if not tonight then
		return { text = LN.MENU_TEXT, disabled = true, title = "No raid or group tonight",
			tip = "Make tonight's raid or dungeon group on the Raids page first. Then this starts a roll with reserves and points." }
	end
	if rolling then
		return { text = LN.MENU_TEXT, disabled = true, title = "A roll is already running",
			tip = "Stop it on the Loot page (Loot night) first." }
	end
	return { text = LN.MENU_TEXT, title = "Roll with reserves and points",
		tip = "Starts the roll on Loot night: the raid-chat message, the raiders' MS / OS / Pass window, reserves and bonus points. " ..
			"(Request Roll is the game's own Need/Greed roll: it ignores reserves and points.) Hand the item out with Assign Loot after." }
end

-- v0.18.25: why each entry was or wasn't in the last popup (/sr debug).
LN.menuLast = nil

function LN:OnLogin()
	-- v0.18.25: each hook on its own, so one failing can't stop the other.
	SK:Safe("alt-click hook", Compat.OnItemAltClick, function(itemID) LN:AltClick(itemID, true) end)
	if not LN:HookMenu() then
		-- The game's menu code wasn't there at login: try again when a loot
		-- window opens (the popup only comes from one).
		SK:RegisterEvent("LOOT_OPENED", function()
			if not Compat.lootMenuHooked then LN:HookMenu() end
		end)
	end
end

function LN:HookMenu()
	if Compat.lootMenuHooked then return true end
	return Compat.OnMasterLootMenu(function(add, itemID)
		local seen = { at = Compat.Now() }
		LN.menuLast = seen
		-- The game only opens this popup for the master looter, so being here
		-- is the check. v0.18.25 (owner, 11 Dec, raid night: "Take all" was
		-- missing): Take all no longer needs an officer rank, a raid (not a
		-- party) or an item link we can read; only the Loot master switch.
		if not SK.LootMaster.On() then
			seen.roll, seen.take = "Loot master tools off or Loot off", "Loot master tools off or Loot off"
			return
		end
		if not R.IsItem(itemID) then
			seen.roll = "the item's link couldn't be read"
		elseif Compat.GroupState() ~= "raid" then
			seen.roll = "not in a raid group"
		else
			local now = Compat.Now()
			local ev = LN.Tonight(Board:Get(), now)
			local night = ev and LN:Night(ev.id, false)
			local e = LN.MenuEntry(Board.IsLeadSelf(), ev, night ~= nil and LN.TimeLeft(night, now) ~= nil)
			if e then
				add(e.text, function() SK.LootTab:RollFromMenu(itemID) end, e.title, e.tip, e.disabled)
				seen.roll = e.disabled and ("greyed: " .. e.title) or "shown"
			else
				seen.roll = "not an officer or raid leader rank"
			end
		end
		-- v0.18.11: everything in the loot window to my bags, rolled out later.
		add(LN.TAKE_TEXT, function() SK.Handout:TakeAll() end, "Every item to your bags",
			"Assigns everything in this loot window to you. Roll them out later from your bags (Alt-click), " ..
			"then trade them before their trade time runs out: the trade timers show who each is for.")
		seen.take = "shown"
	end)
end

-- Gives an item: records the win (points to 0) for everyone to see.
-- how (v0.17.0, optional) = LN.WinRecord(...): the rolls kept with it.
function LN:Award(raidID, itemID, guid, how)
	local night = self:Night(raidID, true)
	if not night then return nil, "no raid" end
	local e, why = R:Won(guid, itemID, raidID, how)
	if not e then return nil, why end
	night.won[guid] = night.won[guid] or {}
	night.won[guid][itemID] = true
	night.ran = true
	night.awards[#night.awards + 1] = { i = itemID, g = guid, at = Compat.Now(), id = e.id }
	night.seen[guid] = true
	self:NoteRaid(night)
	self:Changed()
	return e
end

function LN:ToggleOut(raidID, guid)
	local night = self:Night(raidID, true)
	if not night then return end
	night.out[guid] = not night.out[guid] or nil
	self:Changed()
end

-- v0.18.17 (owner, 8 Dec: "I've reserved an item yesterday, didn't get
-- it - but now my points are nowhere to be seen"): the bonus only exists
-- once an officer presses Save the bonus, and the Loot night page stopped
-- offering it AFTER hours past the start. Now the officer whose game kept
-- the night can save it for SAVE_FOR after the start, and is reminded
-- (UI/BonusReminder.lua).
LN.SAVE_FOR = 7 * 86400

-- Loot nights on this game whose bonus isn't saved: the raid exists, isn't
-- cancelled, started within SAVE_FOR, isn't `skipID` (tonight's, shown
-- the usual way), someone was seen in the raid group, and saved(raidID)
-- (a Night bonus for it in the History, from any officer) is false.
-- Returns { { ev, night } }, newest first. Pure.
function LN.Unsaved(nights, board, now, saved, skipID)
	local out = {}
	for id, night in pairs(nights or {}) do
		local ev = board and board.events and board.events[id]
		if type(night) == "table" and not night.saved and ev and not ev.x and id ~= skipID
			and ev.at <= now and now - ev.at <= LN.SAVE_FOR and next(night.seen or {}) and not saved(id) then
			out[#out + 1] = { ev = ev, night = night }
		end
	end
	table.sort(out, function(a, b)
		if a.ev.at ~= b.ev.at then return a.ev.at > b.ev.at end
		return a.ev.id < b.ev.id
	end)
	return out
end

-- v0.18.36 (owner, 14 Dec: the GM got the bonus pop-up for a raid he was
-- only in; "only appears for the officer who ran loot"): did this game run
-- the loot that night? Pressed Start, awarded an item or locked reserves
-- (night.ran; older nights: a win, a roll timer, or the lock is ours). Pure.
function LN.RanLoot(night, lock, me)
	if type(night) ~= "table" then return false end
	if night.ran or night.timer or next(night.won or {}) then return true end
	return lock ~= nil and me ~= nil and lock.by == me
end

-- The same for this officer now, leaving out nights where nobody would
-- get a bonus. skipID as above. ranOnly (v0.18.36): only nights this game
-- ran the loot for (the reminder pop-up); the Loot page lists them all.
function LN:UnsavedNights(skipID, ranOnly)
	local st, rs, board = R:State(), R:Get(), Board:Get()
	if not st or not rs or not board then return {} end
	local out = {}
	for _, r in ipairs(LN.Unsaved(store(), board, Compat.Now(), function(id) return R.NightSaved(rs, st, id) ~= nil end, skipID)) do
		local _, grants = self:NightRows(r.ev.id)
		if next(grants) and (not ranOnly or LN.RanLoot(r.night, rs.locks[r.ev.id], Compat.PlayerGUID())) then
			out[#out + 1] = r
		end
	end
	return out
end

-- v0.19.0: the end-of-night list for one raid as this game knows it.
-- Returns rows, grants, kind (LN.WhoGets).
function LN:NightRows(raidID)
	local night, st, rs, ev = self:Night(raidID, false), R:State(), R:Get(), R.Event(raidID)
	if not night or not st or not rs then return {}, {}, nil end
	local lock = rs.locks[raidID]
	local att = SK.Attendance:Store()
	local where, kind = LN.WhoGets(ev, night, lock, att and att[raidID], Compat.Now())
	local picks = R.PicksOf(rs, raidID, ev and R.EventLimits(st, ev), ev and R.EventLootSet(st, ev))
	local rows, grants = LN.EndRows(night, picks, lock, where, kind)
	return rows, grants, kind
end

-- Saves the end-of-night bonus once. Returns the history entry or nil, why.
function LN:SaveNight(raidID)
	local night = self:Night(raidID, false)
	if not night then return nil, "no loot night for this raid" end
	if night.saved then return nil, "already saved" end
	local st, rs = R:State(), R:Get()
	-- v0.18.17: once per raid, whoever saved it (two officers both ran it).
	local done = R.NightSaved(rs, st, raidID)
	if done then
		night.saved = done.id
		self:Changed()
		return nil, "already saved (see the History)"
	end
	-- v0.18.17: only the raid group of THIS raid counts (saving last
	-- night's bonus from tonight's raid group mustn't add tonight's people).
	local tonight = LN.Tonight(Board:Get(), Compat.Now())
	if LN.Active() and tonight and tonight.id == raidID then self:NoteRaid(night) end
	local _, grants, kind = self:NightRows(raidID)
	if kind == "voluntary" then return nil, "voluntary raids add no bonus" end
	if kind == "wait" then return nil, "the raid's start hasn't been checked yet" end
	if not next(grants) then return nil, "nobody gets a bonus" end
	local e, why = R:Night(raidID, grants)
	if not e then return nil, why end
	night.saved = e.id
	self:Changed()
	return e
end

SK:RegisterEvent("CHAT_MSG_SYSTEM", function(_, msg) LN:OnRoll(msg) end)
SK:RegisterEvent("LOOT_OPENED", function() LN:OnLootOpened() end)
SK:RegisterEvent("ENCOUNTER_END", function(_, id, name, _, _, success) LN:OnEncounterEnd(id, name, success) end)

-- v0.17.0: if the game ever blocks our raid chat lines, type them into the
-- chat box for the rest of the session (Compat.SendChat checks the flag).
local function blocked(_, addon, fnName)
	if addon ~= SK.ADDON_NAME then return end
	local how = Compat.ChatBlocked(fnName)
	if how == "auto" then
		SK:Print("The game blocked Short Royalty's automatic raid chat line (the epic loot announcement). Button lines still go out.")
	elseif how then
		SK:Print("The game blocked Short Royalty's raid chat line: from now on lines are typed into the chat box for you to send.")
	end
end
SK:RegisterEvent("ADDON_ACTION_BLOCKED", blocked)
SK:RegisterEvent("ADDON_ACTION_FORBIDDEN", blocked)
