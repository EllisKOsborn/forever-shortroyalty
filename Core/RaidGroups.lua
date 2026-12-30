-- Raid groups (v0.11.0, "split roster"; idea from OXM, our own build):
-- officers put signed-up players into the raid's groups of five, and mark
-- them late, leaving early or absent. Everyone sees it.
--
-- Stored next to the raid board: board.slots[id][guid] = { n, m, u, by }
--   n   group 1..Groups(raid) (0 = not in a group)
--   m   mark: "l" late, "e" leaving early, "a" absent, "" none
--   u   last change, by = the officer
-- In a group always means In (board.places, v0.10.0); the Bench and the
-- Available list are places "b" and undecided. Shared in RB as `gs`
-- (Sync/RaidSync.lua); older versions ignore it.
--
-- v0.14.0: a night with several instances (or one still to be decided)
-- keeps groups per instance in board.slots[id .. "@" .. key]; a night with
-- one instance in the v0.8.0 shape (no ev.rs) keeps board.slots[id]. In /
-- Bench stay per night.
--
-- v0.18.15: runs. An instance can be run by more than one team the same
-- night (two Barrow Deeps tens): the event's `ru[key]` = runs, and run k
-- uses groups (k-1)*Groups+1 .. k*Groups of the same slot list (Barrow run
-- 2 = groups 3-4), so it stays within MAX_GROUPS and older clients keep
-- the slots (they show run 2's players as In without a group).
--
-- v0.19.15 (owner, 30 Dec: "members don't see themselves as being in the
-- raid group until we select lock the raid ... PER GROUP"): the event's
-- `lk[key]` = the locked runs' numbers ("1", "12", "" = none). Until a run
-- is locked only those who can arrange it see who's in it (SeenPlace,
-- SeenGroup, Board.LineUp with ctx.hide); once locked everyone does, and
-- it can't be changed until it's unlocked. Members' dungeon groups have no
-- lock. It hides, it doesn't keep secret: the groups are still sent to
-- everyone's game, and versions before v0.19.15 show them at once.
--
-- Pure parts (tested): Groups, SlotId, ValidSlot, MergeSlot, SlotOf, Layout,
-- MaxRuns, Runs, RunOf, RunLayout.
local _, SK = ...

local RG = SK:NewModule("RaidGroups")
local Compat = SK.Compat

RG.SIZE = 5               -- players per group
RG.MAX_GROUPS = 8
RG.MARK_NAME = { l = "Late", e = "Leaving early", a = "Absent" }
RG.MARK_SHORT = { l = "late", e = "early", a = "absent" }
RG.NEXT_MARK = { [""] = "l", l = "e", e = "a", a = "" }

local function finite(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
local function str(v, max) return type(v) == "string" and #v > 0 and #v <= max end

-- Groups for a raid: its size / 5 (Barrow Deeps 2, Hyjal Summit 4, Onyxia 8).
function RG.Groups(raidKey)
	local raid = SK.RaidBoard.Raid(raidKey)
	local n = raid and raid.size and math.floor(raid.size / RG.SIZE) or RG.MAX_GROUPS
	return math.max(1, math.min(RG.MAX_GROUPS, n))
end

-- v0.18.15: how many runs an instance can have on one night (its groups
-- times runs within MAX_GROUPS; Barrow 4, Hyjal 2, Onyxia 1).
RG.MAX_RUNS = 4
function RG.MaxRuns(raidKey)
	return math.max(1, math.min(RG.MAX_RUNS, math.floor(RG.MAX_GROUPS / RG.Groups(raidKey))))
end

-- Runs of an instance on this night (1 unless officers added one).
function RG.Runs(ev, key)
	key = key or SK.RaidBoard.Keys(ev)[1]
	local n = key and type(ev.ru) == "table" and ev.ru[key]
	if type(n) ~= "number" then return 1 end
	return math.max(1, math.min(RG.MaxRuns(key), math.floor(n)))
end

-- Group number n (1..) -> run, group within the run.
function RG.RunOf(n, per)
	if not n or n < 1 then return nil, nil end
	return math.floor((n - 1) / per) + 1, (n - 1) % per + 1
end

---------------------------------------------------------------------------
-- Locks (v0.19.15)
---------------------------------------------------------------------------
-- Officers' raids have one; members' dungeon groups are open as they fill.
function RG.NeedsLock(ev) return not SK.RaidBoard.IsGroup(ev) end

function RG.IsLocked(ev, key, run)
	key = key or SK.RaidBoard.Keys(ev)[1]
	local s = key and type(ev.lk) == "table" and ev.lk[key]
	return type(s) == "string" and s:find(tostring(run or 1), 1, true) ~= nil
end

-- Does everyone see this run's groups?
function RG.RunShown(ev, key, run) return not RG.NeedsLock(ev) or RG.IsLocked(ev, key, run) end

-- Every run of every raid of the night: then the Bench is final too.
function RG.AllShown(ev)
	if not RG.NeedsLock(ev) then return true end
	local keys = SK.RaidBoard.Keys(ev)
	for _, key in ipairs(keys) do
		for run = 1, RG.Runs(ev, key) do if not RG.IsLocked(ev, key, run) then return false end end
	end
	return #keys > 0
end

-- "run 2", or "the raid" when there's only one.
function RG.RunName(ev, key, run) return RG.Runs(ev, key) > 1 and ("run " .. run) or "the raid" end

-- Checked on arrival: only the night's raids, run numbers that can exist.
function RG.ValidLocks(lk, ev)
	if type(lk) ~= "table" then return false end
	local keys, n = {}, 0
	for _, k in ipairs(SK.RaidBoard.Keys(ev)) do keys[k] = true end
	for k, v in pairs(lk) do
		n = n + 1
		if type(k) ~= "string" or not keys[k] or type(v) ~= "string" or #v > RG.MAX_RUNS or v:find("[^1-4]") then return false end
		for d in v:gmatch("%d") do if tonumber(d) > RG.MaxRuns(k) then return false end end
	end
	return n > 0
end

-- The locks of the raids the night (still) has, or nil.
function RG.KeepLocks(lk, ev)
	local out = {}
	for _, k in ipairs(SK.RaidBoard.Keys(ev)) do out[k] = lk and lk[k] end
	return next(out) and out or nil
end

-- Where one instance's groups live. key = nil: the night's first instance.
function RG.SlotId(ev, key)
	key = key or SK.RaidBoard.Keys(ev)[1]
	if ev.rs == nil or not key then return ev.id end
	return ev.id .. "@" .. key
end

-- "id@key" -> id, key (key nil for a plain id).
function RG.SplitId(sid)
	local id, key = sid:match("^(.+)@([a-z]+)$")
	if id then return id, key end
	return sid, nil
end

-- Every slot list id of a night: plain and per instance.
function RG.SlotIds(board, id)
	local out = {}
	for sid in pairs(board.slots or {}) do
		if RG.SplitId(sid) == id then out[#out + 1] = sid end
	end
	table.sort(out)
	return out
end

function RG.ValidSlot(s, now)
	if type(s) ~= "table" then return false, "not a table" end
	if not str(s.e, 80) or not str(s.g, 64) or not str(s.by, 64) then return false, "bad id" end
	if type(s.n) ~= "number" or s.n ~= math.floor(s.n) or s.n < 0 or s.n > RG.MAX_GROUPS then return false, "bad group" end
	if s.m ~= "" and not RG.MARK_NAME[s.m] then return false, "bad mark" end
	if not finite(s.u) or s.u > now + SK.RaidBoard.MAX_FUTURE then return false, "bad time" end
	return true
end

function RG.MergeSlot(board, s, now, isMember, isLead)
	local ok, why = RG.ValidSlot(s, now)
	if not ok then return false, why end
	local id, key = RG.SplitId(s.e)
	if not board.events[id] or (key and not SK.RaidBoard.Raid(key)) then return false, "unknown raid" end
	-- v0.16.8: officers, or a dungeon group's maker.
	if not SK.RaidBoard.MayManage(board, id, s.by, isLead, isMember) then return false, "not an officer or raid leader" end
	if not isMember(s.g) then return false, "not a member" end
	board.slots = board.slots or {}
	local list = board.slots[s.e]
	if not list then
		list = {}
		board.slots[s.e] = list
	end
	local have = list[s.g]
	if have and have.u >= s.u then return false, "not newer" end
	if not have and SK.Count(list) >= SK.RaidBoard.MAX_SIGNUPS then return false, "too many" end
	list[s.g] = { n = s.n, m = s.m, u = s.u, by = s.by }
	return true
end

-- group (0 = none), mark ("" = none).
function RG.SlotOf(board, id, guid)
	local s = board.slots and board.slots[id] and board.slots[id][guid]
	if not s then return 0, "" end
	return s.n, s.m
end

-- v0.19.15: the locked run this player is in: key, run (nil = none).
function RG.LockedIn(board, ev, guid)
	if SK.RaidBoard.PlaceOf(board, ev.id, guid) ~= "i" then return nil end
	for _, key in ipairs(SK.RaidBoard.Keys(ev)) do
		local run = RG.RunOf(RG.SlotOf(board, RG.SlotId(ev, key), guid), RG.Groups(key))
		if run and RG.IsLocked(ev, key, run) then return key, run end
	end
	return nil
end

-- v0.19.15: "i" / "b" / nil as every member sees it: In once the player's
-- run is locked, the Bench once every run is (they could still go in one).
function RG.SeenPlace(board, ev, guid)
	local p = SK.RaidBoard.PlaceOf(board, ev.id, guid)
	if not p or RG.AllShown(ev) then return p end
	return RG.LockedIn(board, ev, guid) and "i" or nil
end

-- The group everyone sees this player in: number (0 = none), instance.
function RG.SeenGroup(board, ev, guid)
	if SK.RaidBoard.PlaceOf(board, ev.id, guid) == "i" then
		for _, key in ipairs(SK.RaidBoard.Keys(ev)) do
			local n = RG.SlotOf(board, RG.SlotId(ev, key), guid)
			if n > 0 and RG.RunShown(ev, key, (RG.RunOf(n, RG.Groups(key)))) then return n, key end
		end
	end
	return 0
end

-- The page's layout from the line-up rows (Board.LineUp): groups[1..n] =
-- rows (In with that group), unplaced = In without a group, bench, and
-- available = signed up or tentative, not yet In or Bench. Rows get
-- .group and .mark. A group over five (two officers at once) keeps all.
-- key = which instance (nil: the first). hide (v0.19.15) = as members see
-- it: players of a run that isn't locked are listed by their answer.
function RG.Layout(board, ev, rows, key, hide)
	key = key or SK.RaidBoard.Keys(ev)[1]
	local sid = RG.SlotId(ev, key)
	local per, runs = RG.Groups(key), RG.Runs(ev, key)
	local count = per * runs
	local out = { count = count, per = per, runs = runs, key = key, sid = sid, groups = {}, unplaced = {}, bench = {},
		available = {}, declined = {}, marks = { l = 0, e = 0, a = 0 }, locked = {} }
	for i = 1, count do out.groups[i] = {} end
	for run = 1, runs do out.locked[run] = key ~= nil and RG.IsLocked(ev, key, run) or nil end
	for _, r in ipairs(rows) do
		r.group, r.mark = RG.SlotOf(board, sid, r.guid)
		if r.mark ~= "" then out.marks[r.mark] = out.marks[r.mark] + 1 end
		if hide and r.place == "i" and r.group > 0 and not RG.RunShown(ev, key, (RG.RunOf(r.group, per))) then
			r.place, r.group = nil, 0
		end
		if r.place == "i" then
			local g = out.groups[r.group]
			table.insert(g or out.unplaced, r)
		elseif r.place == "b" then
			table.insert(out.bench, r)
		elseif r.status == "y" or r.status == "t" then
			table.insert(out.available, r)
		else
			table.insert(out.declined, r)
		end
	end
	return out
end

-- v0.18.15: one run's part of a layout, for Invite & arrange (the game's
-- raid holds one run: run 2's groups become the game's groups 1..per).
-- With one run it's the layout itself. Pure.
function RG.RunLayout(L, run)
	if (L.runs or 1) <= 1 then return L end
	run = math.max(1, math.min(L.runs, run or 1))
	local out = { count = L.per, per = L.per, runs = 1, run = run, key = L.key, sid = L.sid, groups = {}, unplaced = {},
		bench = L.bench, available = L.available, declined = L.declined, marks = L.marks }
	for g = 1, L.per do out.groups[g] = L.groups[(run - 1) * L.per + g] or {} end
	return out
end

---------------------------------------------------------------------------
-- Officers' moves
---------------------------------------------------------------------------
local function setSlot(board, id, guid, n, m, officer, now)
	board.slots = board.slots or {}
	local list = board.slots[id] or {}
	board.slots[id] = list
	local have = list[guid]
	list[guid] = { n = n, m = m or (have and have.m) or "", u = math.max(now, have and have.u + 1 or 0), by = officer }
	return "G:" .. id .. "|" .. guid
end

-- v0.14.0: when a night's instances change between one (groups under id)
-- and several (id@key), the kept instance's groups move with it. Returns
-- the sync keys written.
function RG.Rehome(board, before, after, officer, now)
	local out = {}
	for _, key in ipairs(SK.RaidBoard.Keys(after)) do
		local from, to = RG.SlotId(before, key), RG.SlotId(after, key)
		local had = false
		for _, k in ipairs(SK.RaidBoard.Keys(before)) do if k == key then had = true end end
		if had and from ~= to and board.slots and board.slots[from] then
			for guid, s in pairs(board.slots[from]) do
				if s.n > 0 or s.m ~= "" then
					board.slots = board.slots or {}
					local list = board.slots[to] or {}
					board.slots[to] = list
					local have = list[guid]
					list[guid] = { n = s.n, m = s.m, u = math.max(now, have and have.u + 1 or 0), by = officer }
					out[#out + 1] = "G:" .. to .. "|" .. guid
				end
			end
		end
	end
	return out
end

-- target = { kind = "group", n = 1..8 } | { kind = "bench" } | { kind = "available" };
-- with swap = guid, the player already in that spot trades places.
-- key = the instance (v0.14.0; nil = the first). Returns ok, why.
-- v0.19.14: everything a move changes is one RAIDS_UPDATED (SK:Batch).
local function move(id, guid, target, swap, key)
	local B = SK.RaidBoard
	local board, officer, now = B:Get(), Compat.PlayerGUID(), Compat.Now()
	local ev = board and board.events[id]
	if not ev or ev.x then return false, "unknown raid" end
	if not B.CanManage(id, officer) then return false, "only officers and raid leaders can arrange the raid" end
	key = key or B.Keys(ev)[1]
	local sid = RG.SlotId(ev, key)
	local fromN = RG.SlotOf(board, sid, guid)
	local fromPlace = B.PlaceOf(board, id, guid)
	-- v0.19.15: a locked run stays as it is, whoever would leave or join it.
	local function lockedText(k, run)
		return RG.RunName(ev, k, run) .. " is locked (unlock it on the Groups page to change it)"
	end
	local function leaves(g)
		local k, run = RG.LockedIn(board, ev, g)
		return k and lockedText(k, run) or nil
	end
	if target.kind == "group" then
		local per = RG.Groups(key)
		for _, n in ipairs({ target.n, fromPlace == "i" and fromN or 0 }) do
			local run = RG.RunOf(n, per)
			if run and RG.IsLocked(ev, key, run) then return false, lockedText(key, run) end
		end
		-- Trading places with someone who isn't In puts the other one out.
		local why = swap and swap ~= guid and fromPlace ~= "i" and leaves(swap)
		if why then return false, why end
	else
		local why = leaves(guid)
		if why then return false, why end
	end
	if target.kind == "group" then
		if target.n < 1 or target.n > RG.Groups(key) * RG.Runs(ev, key) then return false, "no such group" end
		if not swap then
			local inGroup = 0
			for g, s in pairs(board.slots and board.slots[sid] or {}) do
				if g ~= guid and s.n == target.n and B.PlaceOf(board, id, g) == "i" then inGroup = inGroup + 1 end
			end
			if inGroup >= RG.SIZE then return false, "group " .. target.n .. " is full" end
		end
	end
	local keys = {}
	local function place(g, v) if B.PlaceOf(board, id, g) ~= (v ~= "-" and v or nil) then B:SetPlace(id, g, v) end end
	if target.kind == "group" then
		place(guid, "i")
		keys[#keys + 1] = setSlot(board, sid, guid, target.n, nil, officer, now)
		if swap and swap ~= guid then
			-- The other player goes where this one came from.
			if fromPlace == "i" and fromN > 0 then
				keys[#keys + 1] = setSlot(board, sid, swap, fromN, nil, officer, now)
			else
				place(swap, fromPlace or "-")
				keys[#keys + 1] = setSlot(board, sid, swap, 0, nil, officer, now)
			end
		end
	else
		-- Bench and Available are for the whole night: out of every
		-- instance's groups.
		place(guid, target.kind == "bench" and "b" or "-")
		for _, s in ipairs(RG.SlotIds(board, id)) do
			if s ~= sid and RG.SlotOf(board, s, guid) > 0 then keys[#keys + 1] = setSlot(board, s, guid, 0, nil, officer, now) end
		end
		keys[#keys + 1] = setSlot(board, sid, guid, 0, nil, officer, now)
	end
	SK:Fire("RAIDS_UPDATED")
	if SK.RaidSync then SK.RaidSync:Queue(keys) end
	return true
end

function RG:Move(...) return SK:Batch("RAIDS_UPDATED", move, ...) end

-- v0.18.15: officers set how many runs an instance has tonight. Fewer
-- runs: the players of the runs taken away go back to In without a group.
-- Returns ok, why.
function RG:SetRuns(id, key, runs)
	local B = SK.RaidBoard
	local board, officer, now = B:Get(), Compat.PlayerGUID(), Compat.Now()
	local ev = board and board.events[id]
	if not ev or ev.x then return false, "unknown raid" end
	if not B.CanManage(id, officer) then return false, "only officers and raid leaders can add runs" end
	key = key or B.Keys(ev)[1]
	local found = false
	for _, k in ipairs(B.Keys(ev)) do if k == key then found = true end end
	if not found then return false, "pick the night's instance first" end
	if type(runs) ~= "number" or runs < 1 or runs > RG.MaxRuns(key) then return false, "no room for that many runs" end
	runs = math.floor(runs)
	for run = runs + 1, RG.Runs(ev, key) do -- v0.19.15
		if RG.IsLocked(ev, key, run) then return false, "run " .. run .. " is locked (unlock it first)" end
	end
	local ru = B.CopyRuns(ev.ru) or {}
	ru[key] = runs > 1 and runs or nil
	ev.ru = next(ru) and ru or nil
	ev.eb, ev.u = officer, math.max(now, ev.u + 1)
	local keys = { "E:" .. id }
	local sid, last = RG.SlotId(ev, key), RG.Groups(key) * runs
	for guid, s in pairs(board.slots and board.slots[sid] or {}) do
		if s.n > last then keys[#keys + 1] = setSlot(board, sid, guid, 0, nil, officer, now) end
	end
	SK:Fire("RAIDS_UPDATED")
	if SK.RaidSync then SK.RaidSync:Queue(keys) end
	return true
end

-- v0.19.15: officers lock a run (everyone sees who's in it, nobody can
-- change it) or unlock it. Returns ok, why.
function RG:SetLock(id, key, run, on)
	local B = SK.RaidBoard
	local board, officer, now = B:Get(), Compat.PlayerGUID(), Compat.Now()
	local ev = board and board.events[id]
	if not ev or ev.x then return false, "unknown raid" end
	if not B.CanManage(id, officer) then return false, "only officers and raid leaders can lock the raid" end
	if not RG.NeedsLock(ev) then return false, "a dungeon group has no lock" end
	local found = false
	for _, k in ipairs(B.Keys(ev)) do if k == key then found = true end end
	if not found or type(run) ~= "number" or run < 1 or run > RG.Runs(ev, key) then return false, "no such run" end
	local s = ""
	for k = 1, RG.MaxRuns(key) do
		local locked
		if k == run then locked = on else locked = RG.IsLocked(ev, key, k) end
		if locked then s = s .. k end
	end
	-- Unlocked is written down too (""), so it isn't taken for a copy from
	-- a version that doesn't know about locks.
	local lk = RG.KeepLocks(ev.lk, ev) or {}
	lk[key] = s
	ev.lk = lk
	ev.eb, ev.u = officer, math.max(now, ev.u + 1)
	SK:Fire("RAIDS_UPDATED")
	if SK.RaidSync then SK.RaidSync:Queue({ "E:" .. id }) end
	return true
end

-- Next mark in turn: none, late, leaving early, absent.
function RG:CycleMark(id, guid, raidKey)
	local B = SK.RaidBoard
	local board, officer, now = B:Get(), Compat.PlayerGUID(), Compat.Now()
	if not board or not board.events[id] then return false, "unknown raid" end
	if not B.CanManage(id, officer) then return false, "only officers and raid leaders can mark players" end
	local sid = RG.SlotId(board.events[id], raidKey)
	local n, m = RG.SlotOf(board, sid, guid)
	local key = setSlot(board, sid, guid, n, RG.NEXT_MARK[m] or "", officer, now)
	SK:Fire("RAIDS_UPDATED")
	if SK.RaidSync then SK.RaidSync:Queue({ key }) end
	return true
end

---------------------------------------------------------------------------
-- Invite & arrange (v0.11.0): an officer leading the raid sets the game's
-- group up from the plan. One step per button press, because the game only
-- lets a party become a raid from a press: invite the first four, make it
-- a raid, invite the rest; then players are moved into their groups one
-- move at a time as the game confirms each (GROUP_ROSTER_UPDATE).
---------------------------------------------------------------------------
RG.ARRANGE_FOR = 30   -- seconds an arrangement may take
RG.ARRANGE_MOVES = 80 -- moves at most

-- want = { [guid] = group } for everyone In with a group. Pure.
function RG.Want(L)
	local want = {}
	for n, list in ipairs(L.groups) do
		for _, r in ipairs(list) do want[r.guid] = n end
	end
	return want
end

-- Who to invite: everyone in the groups who is online, not already in the
-- game's group, not me; in group order. Since v0.19.4 (owner) nobody else:
-- not the Bench, not Available, not In without a group; those last come
-- back as a count, to say so. Pure. inGroup/online = { [guid] = true }.
function RG.InvitePlan(L, inGroup, online, me)
	local out, without = {}, 0
	local function free(r) return r.guid ~= me and online[r.guid] and not inGroup[r.guid] end
	for _, list in ipairs(L.groups) do
		for _, r in ipairs(list) do if free(r) then out[#out + 1] = r end end
	end
	for _, r in ipairs(L.unplaced) do if free(r) then without = without + 1 end end
	return out, without
end

-- The next move to bring the raid closer to the plan, or nil when done.
-- members = { { index, guid, subgroup } }. Pure.
function RG.NextMove(members, want)
	local count = {}
	for _, m in ipairs(members) do if m.subgroup then count[m.subgroup] = (count[m.subgroup] or 0) + 1 end end
	for _, m in ipairs(members) do
		local g = m.guid and want[m.guid]
		if g and m.subgroup ~= g then
			if (count[g] or 0) < RG.SIZE then return { op = "set", index = m.index, group = g } end
			for _, o in ipairs(members) do
				if o.subgroup == g and want[o.guid or ""] ~= g then return { op = "swap", a = m.index, b = o.index } end
			end
		end
	end
	return nil
end

-- The raid's members with GUIDs (by name when the game hides them).
function RG.Members()
	local out = {}
	for _, m in ipairs(Compat.RaidMembers()) do
		m.guid = m.guid or (m.name and SK.Identity:ResolveSender(m.name))
		out[#out + 1] = m
	end
	return out
end

-- run (v0.18.15): which run's groups (nil = run 1).
function RG:Plan(id, key, run)
	local B = SK.RaidBoard
	local board = B:Get()
	local ev = board and board.events[id]
	if not ev then return nil end
	return RG.RunLayout(RG.Layout(board, ev, B.LineUp(board, ev, B.Ctx()), key), run)
end

-- v0.18.15: the run I'm placed in (nil when not in one, or one run only).
function RG:MyRun(id, key)
	local B = SK.RaidBoard
	local board, me = B:Get(), Compat.PlayerGUID()
	local ev = board and board.events[id]
	if not ev or not me or RG.Runs(ev, key) <= 1 or B.PlaceOf(board, id, me) ~= "i" then return nil end
	return (RG.RunOf(RG.SlotOf(board, RG.SlotId(ev, key), me), RG.Groups(key or B.Keys(ev)[1])))
end

-- The button. Returns the sentence to show. run (v0.18.15): the run I lead.
function RG:Setup(id, key, run)
	local B = SK.RaidBoard
	if not B.CanManage(id, Compat.PlayerGUID()) then return "Only officers and raid leaders can set the raid up." end
	if Compat.InCombat() then return "Not in combat." end
	local L = self:Plan(id, key, run)
	if not L then return "Pick a raid first." end
	local state = Compat.GroupState()
	if state ~= "none" and not Compat.IsLeaderOrAssist() then return "You need to lead the group (or be an assistant)." end
	local inGroup, online = {}, {}
	if state == "raid" then
		for _, m in ipairs(RG.Members()) do if m.guid then inGroup[m.guid] = true end end
	else
		for _, name in ipairs(Compat.PartyNames()) do
			local g = SK.Identity:ResolveSender(name)
			if g then inGroup[g] = true end
		end
	end
	local guild = SK.DBM:Guild()
	for guid, m in pairs(guild and guild.members or {}) do if m.online and not m.leftAt then online[guid] = true end end
	local todo, without = RG.InvitePlan(L, inGroup, online, Compat.PlayerGUID())
	local note = without == 0 and "" or (" " .. without .. (without == 1 and " player In has no group and wasn't invited."
		or " players In have no group and weren't invited."))
	local partySize = state == "none" and 1 or (#Compat.PartyNames() + 1)
	if state == "party" and partySize + #todo > RG.SIZE then
		local ok = Compat.ConvertToRaid()
		return ok and "Made it a raid. Press again to invite the rest and arrange the groups."
			or "Couldn't make it a raid. Use the game's Convert to Raid, then press again."
	end
	local room = state == "raid" and (40 - #RG.Members()) or (RG.SIZE - partySize)
	local invited = 0
	for i = 1, math.min(#todo, room) do
		if Compat.InviteUnit(todo[i].name) then invited = invited + 1 end
	end
	if state == "none" then
		return (invited > 0 and ("Invited " .. invited .. ". When one has joined, press again.")
			or "Nobody in the groups is online to invite.") .. note
	end
	if state == "party" then return "Invited " .. invited .. "." .. note end
	self:StartArrange(id, key, run)
	return (invited > 0 and ("Invited " .. invited .. ". ") or "") .. "Arranging the groups…" .. note
end

function RG:StartArrange(id, key, run)
	self.arranging = { id = id, key = key, run = run, moves = 0, until_ = Compat.Now() + RG.ARRANGE_FOR }
	self:ArrangeStep()
end

-- One move; the next comes when the game reports the change.
function RG:ArrangeStep()
	local a = self.arranging
	if not a then return end
	if Compat.InCombat() or Compat.Now() > a.until_ or a.moves >= RG.ARRANGE_MOVES then
		self.arranging = nil
		return SK:Print("Stopped arranging the groups (combat or it took too long). Press Invite & arrange again.")
	end
	local L = self:Plan(a.id, a.key, a.run)
	local op = L and RG.NextMove(RG.Members(), RG.Want(L))
	if not op then
		self.arranging = nil
		SK:Fire("RAIDS_UPDATED")
		return SK:Print("Raid groups arranged.")
	end
	a.moves = a.moves + 1
	if op.op == "set" then Compat.SetRaidSubgroup(op.index, op.group) else Compat.SwapRaidSubgroup(op.a, op.b) end
end

function RG:OnLogin()
	SK:RegisterEvent("GROUP_ROSTER_UPDATE", function()
		if self.arranging then SK:Debounce("arrange", 0.3, function() self:ArrangeStep() end) end
	end)
end

---------------------------------------------------------------------------
-- Auto-fill (v0.11.0; since v0.19.0 it picks by Core/InviteOrder.lua, the
-- officers' order): fill the empty spots from the sign-ups. Keeps what
-- officers already placed. Healers one per group first, tanks in the first
-- groups, then melee, ranged and casters together. With several runs, each
-- gets its share of every spot and class. Raid full: the rest go on the
-- Bench; while there's room they stay Available.
---------------------------------------------------------------------------
local MELEE = { WARRIOR = true, ROGUE = true, PALADIN = true }
local RANGED = { HUNTER = true }
local HYBRID_MELEE = { Feral = true, ["Feral Combat"] = true, Enhancement = true }

-- "melee" | "ranged" | "caster" for a DPS row. Pure.
function RG.DpsKind(r)
	if MELEE[r.class or ""] then return "melee" end
	if RANGED[r.class or ""] then return "ranged" end
	if (r.class == "DRUID" or r.class == "SHAMAN") and HYBRID_MELEE[r.tree or ""] then return "melee" end
	return "caster"
end

-- L = Layout(…); at = the raid's start; plan = { [guid] = { tiers = { TANK
-- = "m" | "b" } } } from the roster planner.
-- Returns moves = { { guid, kind = "group", n } | { guid, kind = "bench" } }
-- and InviteOrder.Build's result. Pure.
function RG.AutoFill(L, raidKey, at, plan)
	local IO = SK.InviteOrder
	local runs = L.runs or 1
	local per = L.per or L.count
	local needs = IO.Needs(raidKey, runs)
	-- What officers already decided: In with a group, then In without one.
	local filled, seeds, room = {}, {}, 0
	for n = 1, L.count do
		-- v0.19.15: a locked run counts as full.
		filled[n] = L.locked and L.locked[RG.RunOf(n, per)] and RG.SIZE or #L.groups[n]
		room = room + math.max(0, RG.SIZE - filled[n])
		for _, r in ipairs(L.groups[n]) do seeds[#seeds + 1] = r end
	end
	local moves, place, held = {}, {}, {}
	for _, r in ipairs(L.unplaced) do held[#held + 1] = r end
	table.sort(held, function(a, b) return IO.Before(a, b, at) end)
	-- No room for one: still In (maybe in a group of the night's other raid).
	for i = 1, math.min(room, #held) do seeds[#seeds + 1], place[#place + 1] = held[i], held[i] end
	local out = IO.Build(L.available, needs, at, plan, seeds)
	for _, r in ipairs(out.list) do
		if r.invite.picked then place[#place + 1] = r
		elseif out.full and r.invite.n then moves[#moves + 1] = { guid = r.guid, kind = "bench" } end
	end
	-- Each run's spots and classes so far.
	local have = {}
	for k = 1, runs do have[k] = { spot = {}, class = {}, dps = {} } end
	local function add(k, r)
		local spot, c = out.spots[r.guid] or "DPS", r.class or ""
		have[k].spot[spot] = (have[k].spot[spot] or 0) + 1
		have[k].class[c] = (have[k].class[c] or 0) + 1
		if spot == "DPS" then have[k].dps[c] = (have[k].dps[c] or 0) + 1 end
	end
	local heals = {}
	for n = 1, L.count do
		heals[n] = 0
		for _, r in ipairs(L.groups[n]) do
			add(RG.RunOf(n, per), r)
			if out.spots[r.guid] == "HEALER" then heals[n] = heals[n] + 1 end
		end
	end
	-- The run that needs them most: a spot open there, then its DPS Priest
	-- (v0.19.8), then fewest of their class, then fewest in that spot.
	local kept, fixed = {}, {} -- DPS Priests' runs are picked before other DPS
	local function runFor(r)
		local spot, c = out.spots[r.guid] or "DPS", r.class or ""
		local best, bk
		for k = 1, runs do
			local free = -(kept[k] or 0)
			for n = (k - 1) * per + 1, k * per do free = free + math.max(0, RG.SIZE - filled[n]) end
			if free > 0 then
				local s = have[k].spot[spot] or 0
				local over = needs and s >= needs.spots[spot] / runs and 1 or 0
				local want = needs and spot == "DPS" and needs.dps[c]
				local got = want and (have[k].dps[c] or 0) >= want / runs and 1 or 0
				local score = over * 100000 + got * 10000 + (have[k].class[c] or 0) * 100 + s
				if not best or score < best then best, bk = score, k end
			end
		end
		return bk
	end
	local function put(r, spread)
		local k = fixed[r] or runFor(r)
		if not k then return end
		if fixed[r] then kept[k] = kept[k] - 1 end
		local n
		for g = (k - 1) * per + 1, k * per do
			if filled[g] < RG.SIZE and (not n or (spread and heals[g] < heals[n])) then n = g end
		end
		filled[n] = filled[n] + 1
		if spread then heals[n] = heals[n] + 1 end
		if not fixed[r] then add(k, r) end
		moves[#moves + 1] = { guid = r.guid, kind = "group", n = n }
	end
	local order = { melee = 1, ranged = 2, caster = 3 }
	local function part(want)
		local list = {}
		for _, r in ipairs(place) do if (out.spots[r.guid] or "DPS") == want then list[#list + 1] = r end end
		return list
	end
	for _, r in ipairs(part("HEALER")) do put(r, true) end
	for _, r in ipairs(part("TANK")) do put(r) end
	for _, r in ipairs(part("OFFTANK")) do put(r) end
	local dps = part("DPS")
	table.sort(dps, function(a, b)
		local ka, kb = order[RG.DpsKind(a)], order[RG.DpsKind(b)]
		if ka ~= kb then return ka < kb end
		if a.class ~= b.class then return (a.class or "") < (b.class or "") end
		return IO.Before(a, b, at)
	end)
	for _, r in ipairs(dps) do
		local k = runs > 1 and needs and needs.dps[r.class or ""] and runFor(r)
		if k then
			fixed[r], kept[k] = k, (kept[k] or 0) + 1
			add(k, r)
		end
	end
	for _, r in ipairs(dps) do put(r) end
	return moves, out
end

-- The roster planner's marks for everyone on the raid. {} for anyone who
-- isn't an officer (v0.19.4: a former officer's game may still have some).
function RG.PlanFor(rows)
	if not SK.RaidBoard.IsLeadSelf() then return {} end
	local plan, dir = {}, SK.OfficerDir:Get()
	for _, r in ipairs(rows) do plan[r.guid] = { tiers = SK.OfficerDir.TiersOf(dir, r.guid) } end
	return plan
end

local function ready(id, what)
	local B = SK.RaidBoard
	if not B.CanManage(id, Compat.PlayerGUID()) then return nil, "only officers and raid leaders can " .. what end
	local board = B:Get()
	local ev = board and board.events[id]
	if not ev or ev.x then return nil, "unknown raid" end
	return board, ev, (B.LineUp(board, ev, B.Ctx()))
end

-- The button. Returns how many players it placed and benched, and
-- InviteOrder's result (what's missing).
local function fill(id, key)
	local board, ev, rows = ready(id, "fill the raid")
	if not board then return nil, ev end
	local L = RG.Layout(board, ev, rows, key)
	local moves, out = RG.AutoFill(L, L.key, ev.at, RG.PlanFor(rows))
	local placed, benched = 0, 0
	for _, m in ipairs(moves) do
		if RG:Move(id, m.guid, { kind = m.kind, n = m.n }, nil, L.key) then
			if m.kind == "bench" then benched = benched + 1 else placed = placed + 1 end
		end
	end
	return placed, benched, out
end

function RG:Fill(...) return SK:Batch("RAIDS_UPDATED", fill, ...) end

-- v0.19.0 "Reset order": the groups of this instance as if nobody had been
-- moved by hand, filled in invite order. Marks (late, …) stay, and so do
-- players in a group of the night's other instance. Only what's different
-- is changed. Returns the same as Fill.
local function reset(id, key)
	local board, ev, rows = ready(id, "reset the groups")
	if not board then return nil, ev end
	local L = RG.Layout(board, ev, rows, key)
	local V = { count = L.count, per = L.per, runs = L.runs, groups = {}, unplaced = {}, available = {}, locked = L.locked }
	-- v0.19.15: players in a locked run stay where they are.
	local stays = {}
	for n = 1, L.count do
		V.groups[n] = L.locked[RG.RunOf(n, L.per)] and L.groups[n] or {}
		for _, r in ipairs(V.groups[n]) do stays[r.guid] = true end
	end
	local free = {}
	for _, r in ipairs(rows) do if not stays[r.guid] then free[#free + 1] = r end end
	for _, r in ipairs(free) do
		local elsewhere = false
		for _, s in ipairs(r.place == "i" and RG.SlotIds(board, id) or {}) do
			if s ~= L.sid and RG.SlotOf(board, s, r.guid) > 0 then elsewhere = true end
		end
		table.insert(elsewhere and V.unplaced or V.available, r)
	end
	local moves, out = RG.AutoFill(V, L.key, ev.at, RG.PlanFor(rows))
	local want = {}
	for _, m in ipairs(moves) do want[m.guid] = m end
	local placed, benched, officer, now, keys = 0, 0, Compat.PlayerGUID(), Compat.Now(), {}
	-- Out of their old group first, so no group is full on the way.
	for _, r in ipairs(free) do
		local n, w = RG.SlotOf(board, L.sid, r.guid), want[r.guid]
		if n > 0 and not (w and w.n == n) then keys[#keys + 1] = setSlot(board, L.sid, r.guid, 0, nil, officer, now) end
	end
	if #keys > 0 and SK.RaidSync then SK.RaidSync:Queue(keys) end
	for _, r in ipairs(free) do
		local w = want[r.guid]
		if not w then
			if r.place then RG:Move(id, r.guid, { kind = "available" }, nil, L.key) end
		else
			if w.kind == "bench" then benched = benched + 1 else placed = placed + 1 end
			local same = w.kind == "bench" and r.place == "b"
				or w.kind == "group" and r.place == "i" and RG.SlotOf(board, L.sid, r.guid) == w.n
			if not same then RG:Move(id, r.guid, { kind = w.kind, n = w.n }, nil, L.key) end
		end
	end
	SK:Fire("RAIDS_UPDATED")
	return placed, benched, out
end

function RG:Reset(...) return SK:Batch("RAIDS_UPDATED", reset, ...) end
