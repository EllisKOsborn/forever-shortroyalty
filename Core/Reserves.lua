-- Reserve+ (v0.9.0, not released): soft reserves with bonus points, the
-- guild's TBC system. Plan and the owner's rules:
-- docs/proposals/loot-addon-plan.md.
--
-- Points belong to ONE character and ONE item. Each raid night you reserve
-- a few items (how many is set per raid by officers: 1 by default, e.g. 2
-- in Hyjal, 4 in a big raid); several may go on the same item for a double
-- bonus (still one roll). Every reserved item you didn't get that night
-- gains the bonus (no cap) if you were in the raid, or on the bench and
-- online when reserves were locked. Whether its boss died doesn't matter
-- (owner, 16 Nov: people reserving from the last bosses mustn't fall
-- behind). Winning an item sets its points to 0. Points on other items wait
-- until you reserve them again, and only tonight's reserves' points count.
--
-- Points are never stored as plain numbers. They are added up from a
-- HISTORY of changes ("ledger") that only officers and raid leaders write,
-- so every number can be explained and any change undone:
--
--   entry = { id = by .. ":" .. c, by = officer GUID, c = time made, k = kind, ... }
--     k = "n"  night bonus: e = raid id, b = bonus, g = { [guid] = { itemID, ... } }
--     k = "w"  won:         g = guid, i = itemID, e = raid id (optional)
--     k = "a"  adjust:      g = guid, i = itemID, d = +/- points, r = reason
--     k = "m"  move:        g, i (from) -> g2, i2 (to), d = points or all = true, r
--     k = "s"  settings:    b = bonus per night
--     k = "p"  settings:    raid = raid key, n = reserves per player there
--     k = "l"  loot list:   raid = raid key, i = itemID (an item officers added,
--                           or one the officer's addon saw drop; undo removes it)
--     k = "x"  undo:        x = id of the entry undone, r = reason
--
-- Entries never change once made (an undo is a new entry). Every player's
-- game replays them in the same order (time, then id), so everyone gets
-- the same points. Received entries are untrusted: ValidEntry checks the
-- shape, Merge checks against OUR OWN roster that the author is an officer
-- or raid leader (RaidBoard.IsLeadRank).
--
-- Stored per guild in guild.reserves = {
--   ledger = { [id] = entry },
--   picks  = { [raid id] = { [guid] = { i = { itemID, ... }, u = time } } },
--            tonight's reserves, written by each player for themselves
--   locks  = { [raid id] = { by, u, x = true when unlocked, b = { [guid] =
--            "bench" | "offline" }, s = { [guid] = { itemID, ... } } } },
--            written by officers: who was on the bench at the lock, and a
--            copy of everyone's reserves at that moment
-- }
-- Raid ids are the v0.8.0 raid board's events (Core/RaidBoard.lua).
-- Pure parts (tested): ValidEntry, Merge, Replay, PointsOf, ItemsOf,
-- Rank, NightGrants, BenchAtLock, PicksFor, LootList, ValidPick, MergePick,
-- ValidLock, MergeLock, PicksOf, RaidCheck, PruneNights, Count.
local _, SK = ...

local R = SK:NewModule("Reserves")
local Compat = SK.Compat

R.DEFAULT_BONUS = 10      -- points per night until an officer changes it
R.MAX_BONUS = 1000        -- the bonus setting can't be set above this
R.MAX_ADJUST = 100000     -- one manual change can't move more than this
R.MAX_ENTRIES = 20000     -- about 10 years of weekly raids with room to spare
R.MAX_GRANTS = 80         -- characters in one night bonus (40-player raid + bench)
R.MAX_REASON = 80         -- characters in a reason
R.MAX_FUTURE = 300        -- an entry dated more than 5 minutes ahead is refused
R.ROLL_MAX = 100          -- /roll (1-100) = main spec (MS)
R.ROLL_OS = 99            -- v0.17.0: /roll 99 (1-99) = off spec (OS)
R.MAX_ROLLS_KEPT = 10     -- v0.17.0: rolls saved with a win (History, Copy)
R.MAX_NAME = 40           -- a roller's name saved with a win
R.MAX_PICKS = 8           -- reserves per player per raid can be set up to this

-- v0.18.17 (owner, 8 Dec: "Clear the soft reserves, loot history and
-- points so far so we start fresh on Thursday night raid night"): every
-- game forgets the points history, reserves and locks made before this
-- time, and refuses copies of them from games not updated yet. Kept: the
-- raids' loot lists (kind l), the bonus and reserves-per-raid settings
-- (s, p) and undos of those. A time in the code, not a History entry, so
-- nobody can undo it or send it. 8 Dec 2026 22:48 UTC.
R.FRESH_FROM = 1796770117
R.FRESH_KEEP = { s = true, p = true, l = true }
R.FRESH_WHY = "from before the fresh start"

R.KIND_NAME = { n = "Night bonus", w = "Won", a = "Changed by hand", m = "Moved", s = "Bonus changed",
	p = "Reserves changed", l = "Loot list", x = "Undone" }

---------------------------------------------------------------------------
-- Checks for anything received (untrusted)
---------------------------------------------------------------------------
local function int(v) return type(v) == "number" and v == v and v == math.floor(v) and v > -math.huge and v < math.huge end
local function str(v, max) return type(v) == "string" and #v > 0 and #v <= max end
local function item(v) return int(v) and v > 0 and v < 10000000 end
local function guid(v) return str(v, 64) end
-- Reasons are shown in the window and History: no colour codes, links or
-- textures ("|"), no line breaks.
local function reason(v) return v == nil or (type(v) == "string" and #v <= R.MAX_REASON and not v:find("[|%c]")) end

R.IsItem = item

-- v0.17.0: a win may carry how it was won (all optional; v0.16.x games
-- keep them as extra fields): sp = "MS" | "OS", ro = the roll, bo = the
-- points added, rr = up to MAX_ROLLS_KEPT rolls { n = name, r, b, s }.
local function spec(v) return v == "MS" or v == "OS" end
local function rollN(v) return int(v) and v >= 1 and v <= R.ROLL_MAX end
local function points(v) return int(v) and v >= 0 and v <= 10000000 end
local function rname(v) return str(v, R.MAX_NAME) and not v:find("[|%c]") end
function R.ValidWinRolls(e)
	if e.sp ~= nil and not spec(e.sp) then return false end
	if e.ro ~= nil and not rollN(e.ro) then return false end
	if e.bo ~= nil and not points(e.bo) then return false end
	if e.rr ~= nil then
		if type(e.rr) ~= "table" then return false end
		local n = 0
		for k2, r in pairs(e.rr) do
			n = n + 1
			if n > R.MAX_ROLLS_KEPT or not int(k2) or k2 < 1 or k2 > R.MAX_ROLLS_KEPT or type(r) ~= "table" then return false end
			if not rname(r.n) or not rollN(r.r) or not points(r.b) or not spec(r.s) then return false end
		end
		if n ~= #e.rr then return false end
	end
	return true
end

-- Returns ok, why.
function R.ValidEntry(e, now)
	if type(e) ~= "table" then return false, "not a table" end
	if not guid(e.by) or not int(e.c) or e.id ~= e.by .. ":" .. string.format("%d", e.c) then return false, "bad id" end
	if e.c > now + R.MAX_FUTURE then return false, "from the future" end
	if not reason(e.r) then return false, "bad reason" end
	local k = e.k
	if k == "n" then
		if not str(e.e, 80) or not int(e.b) or e.b < 0 or e.b > R.MAX_BONUS then return false, "bad night" end
		if type(e.g) ~= "table" then return false, "bad night" end
		local n = 0
		for g, items in pairs(e.g) do
			n = n + 1
			if n > R.MAX_GRANTS or not guid(g) or type(items) ~= "table" then return false, "bad night" end
			local c = 0
			for k2, i in pairs(items) do -- the same item twice = two reserves on it (double bonus)
				c = c + 1
				if c > R.MAX_PICKS or not int(k2) or k2 < 1 or k2 > R.MAX_PICKS or not item(i) then return false, "bad night" end
			end
			if c == 0 then return false, "bad night" end
		end
	elseif k == "w" then
		if not guid(e.g) or not item(e.i) or (e.e ~= nil and not str(e.e, 80)) then return false, "bad win" end
		if not R.ValidWinRolls(e) then return false, "bad win" end
	elseif k == "a" then
		if not guid(e.g) or not item(e.i) or not int(e.d) or e.d == 0 or math.abs(e.d) > R.MAX_ADJUST then
			return false, "bad change"
		end
	elseif k == "m" then
		if not guid(e.g) or not item(e.i) or not guid(e.g2) or not item(e.i2) then return false, "bad move" end
		if e.g == e.g2 and e.i == e.i2 then return false, "bad move" end
		if e.all == true then
			if e.d ~= nil then return false, "bad move" end
		elseif e.all ~= nil or not int(e.d) or e.d <= 0 or e.d > R.MAX_ADJUST then
			return false, "bad move"
		end
	elseif k == "s" then
		if not int(e.b) or e.b < 0 or e.b > R.MAX_BONUS then return false, "bad setting" end
	elseif k == "p" then
		-- v0.18.33 (owner, 13 Dec: "Make it so I can go to 0 on soft
		-- reserves in the rules tab"): 0 = no reserves for that instance.
		if not str(e.raid, 20) or not int(e.n) or e.n < 0 or e.n > R.MAX_PICKS then return false, "bad setting" end
	elseif k == "l" then
		if not str(e.raid, 20) or not item(e.i) or not reason(e.r) then return false, "bad loot item" end
	elseif k == "x" then
		if not str(e.x, 80) or e.x == e.id then return false, "bad undo" end
	else
		return false, "unknown kind"
	end
	return true
end

-- Copies only the fields its kind uses (nothing extra is stored or passed on).
local FIELDS = {
	n = { "e", "b", "g" }, w = { "g", "i", "e", "sp", "ro", "bo", "rr" }, a = { "g", "i", "d", "r" },
	m = { "g", "i", "g2", "i2", "d", "all", "r" }, s = { "b" }, p = { "raid", "n" }, l = { "raid", "i", "r" }, x = { "x", "r" },
}
local function deep(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for a, b in pairs(v) do t[a] = deep(b) end
	return t
end
local function copy(e)
	local out = { id = e.id, by = e.by, c = e.c, k = e.k }
	for _, f in ipairs(FIELDS[e.k]) do
		out[f] = deep(e[f])
	end
	return out
end

---------------------------------------------------------------------------
-- Merging (pure: ledger, entry, now, isLead(guid) -> bool)
---------------------------------------------------------------------------
function R.New() return { ledger = {}, picks = {}, locks = {} } end

function R.Count(store)
	return SK.Count(store.ledger)
end

-- v0.18.17: does this history entry belong to the cleared past? Pure.
-- An undo is kept unless what it undoes is known and cleared.
function R.BeforeFresh(e, ledger)
	if type(e) ~= "table" or type(e.c) ~= "number" or e.c >= R.FRESH_FROM then return false end
	if R.FRESH_KEEP[e.k] then return false end
	if e.k == "x" then
		local t = ledger and ledger[e.x]
		return t ~= nil and R.BeforeFresh(t, nil)
	end
	return true
end

-- v0.18.17: drops everything from before R.FRESH_FROM (once per store;
-- `fresh` remembers it). Returns how many history entries, reserves and
-- locks went. Pure.
function R.Freshen(store)
	if store.fresh == R.FRESH_FROM then return 0, 0, 0 end
	local gone, picks, locks = {}, 0, 0
	for id, e in pairs(store.ledger or {}) do
		if R.BeforeFresh(e, store.ledger) then gone[#gone + 1] = id end
	end
	for _, id in ipairs(gone) do store.ledger[id] = nil end
	for id, list in pairs(store.picks or {}) do
		for g, p in pairs(list) do
			if type(p) ~= "table" or (p.u or 0) < R.FRESH_FROM then list[g] = nil; picks = picks + 1 end
		end
		if not next(list) then store.picks[id] = nil end
	end
	for id, l in pairs(store.locks or {}) do
		if type(l) ~= "table" or (l.u or 0) < R.FRESH_FROM then store.locks[id] = nil; locks = locks + 1 end
	end
	store.fresh = R.FRESH_FROM
	return #gone, picks, locks
end

-- Returns accepted, why. Entries never change, so a known id is skipped.
function R.Merge(store, e, now, isLead)
	local ok, why = R.ValidEntry(e, now)
	if not ok then return false, why end
	if R.BeforeFresh(e, store.ledger) then return false, R.FRESH_WHY end
	if not isLead(e.by) then return false, "not an officer or raid leader" end
	if store.ledger[e.id] then return false, "already have it" end
	if R.Count(store) >= R.MAX_ENTRIES then return false, "history full" end
	store.ledger[e.id] = copy(e)
	return true
end

---------------------------------------------------------------------------
-- Adding up (pure)
---------------------------------------------------------------------------
local function ordered(store)
	local list = {}
	for _, e in pairs(store.ledger) do list[#list + 1] = e end
	table.sort(list, function(a, b)
		if a.c ~= b.c then return a.c < b.c end
		return a.id < b.id
	end)
	return list
end
R.Ordered = ordered

-- Replays the history. Returns state = {
--   points = { [guid] = { [itemID] = points } },
--   bonus  = bonus per night now,
--   picks  = { [raid key] = reserves per player } (PicksFor gives the default),
--   undone = { [id] = id of the undo },
--   lines  = { [guid] = { [itemID] = { { id, c, k, d, r, by } ... } } } (why each number is what it is),
-- }
-- Undo entries are applied first (an undo can arrive before or after what
-- it undoes; undoing an undo isn't allowed).
function R.Replay(store)
	local list = ordered(store)
	local undone = {}
	for _, e in ipairs(list) do
		local t = e.k == "x" and store.ledger[e.x]
		if t and t.k ~= "x" then undone[e.x] = e.id end
	end
	local st = { points = {}, bonus = R.DEFAULT_BONUS, picks = {}, loot = {}, undone = undone, lines = {} }
	local function add(g, i, d, e)
		local p = st.points[g] or {}
		st.points[g] = p
		local before = p[i] or 0
		local after = d == "reset" and 0 or before + d
		p[i] = after
		local l = st.lines[g] or {}
		st.lines[g] = l
		l[i] = l[i] or {}
		local list2 = l[i]
		list2[#list2 + 1] = { id = e.id, c = e.c, k = e.k, d = after - before, r = e.r, by = e.by }
	end
	for _, e in ipairs(list) do
		if not undone[e.id] then
			if e.k == "n" then
				for g, items in pairs(e.g) do
					for _, i in ipairs(items) do add(g, i, e.b, e) end
				end
			elseif e.k == "w" then
				add(e.g, e.i, "reset", e)
			elseif e.k == "a" then
				add(e.g, e.i, e.d, e)
			elseif e.k == "m" then
				local have = st.points[e.g] and st.points[e.g][e.i] or 0
				local d = e.all and have or e.d
				if d ~= 0 then
					add(e.g, e.i, -d, e)
					add(e.g2, e.i2, d, e)
				end
			elseif e.k == "s" then
				st.bonus = e.b
			elseif e.k == "p" then
				st.picks[e.raid] = e.n
			elseif e.k == "l" then
				st.loot[e.raid] = st.loot[e.raid] or {}
				st.loot[e.raid][e.i] = e.id
			end
		end
	end
	return st
end

-- A raid's loot list, from three places, so nobody has to type it in:
--   1. the game's own Encounter Journal, if Forever turns it on for its
--      raids (read on every player's game: R.journal, see ReadJournal);
--   2. the bundled list (Data/Loot.lua, generated by tools/loot.js from
--      warcraft.wiki.gg and checked against Forever's item data);
--   3. items the officer's addon saw drop, or officers added (ledger kind l).
-- Returns a sorted list of item IDs and a set of the ones that came from
-- the guild ({ [itemID] = entry id }).
R.journal = {}  -- [raid key] = { itemID, ... } from the Encounter Journal (this session)
-- v0.18.34 (owner, 14 Dec: "Codex's and books, grimoires, tomes etcetc
-- should be removed from the loot list"): class spell books (the game's
-- item class 9 Recipe, subclass 0 Book) are never on a loot list, whoever
-- added or learned them. Profession plans and off-hands called "Grimoire"
-- or "Tome" stay. An item the game doesn't know yet: by its listed name,
-- when the list gives it no slot. tools/loot.js leaves them out too.
R.BOOK_NAME = { "^Book%f[%A]", "^Codex%f[%A]", "^Grimoire%f[%A]", "^Tome%f[%A]", "^Tablet%f[%A]", "^Libram%f[%A]" }
function R.IsSpellBook(id)
	local _, classID, subClassID = Compat.ItemEquipInfo(id)
	if classID then return classID == 9 and subClassID == 0 end
	local data = SK.Data.LOOT_ITEMS and SK.Data.LOOT_ITEMS[id]
	if data and data.slot then return false end
	local name = SK.CraftIndex.ItemName(id) or (data and data.name)
	if type(name) ~= "string" then return false end
	for _, pat in ipairs(R.BOOK_NAME) do
		if name:find(pat) then return true end
	end
	return false
end

function R.LootList(st, raidKey, journal)
	local seen, out = {}, {}
	for _, i in ipairs((journal or R.journal)[raidKey] or {}) do
		if not seen[i] then seen[i] = true; out[#out + 1] = i end
	end
	local data = SK.Data.LOOT and SK.Data.LOOT[raidKey]
	for _, i in ipairs(data and data.items or {}) do
		if not seen[i] then seen[i] = true; out[#out + 1] = i end
	end
	local added = st and st.loot[raidKey] or {}
	for i in pairs(added) do
		if not seen[i] then seen[i] = true; out[#out + 1] = i end
	end
	local kept = {}
	for _, i in ipairs(out) do
		if not R.IsSpellBook(i) then kept[#kept + 1] = i end
	end
	table.sort(kept)
	return kept, added
end

-- What an item looks like (v0.14.1): { name, q (quality), icon (texture),
-- slot, type, listed }. The game names only items its own data holds, and
-- Forever holds raid loot back until the raid opens, so the page showed
-- "item 17068". The game's name, quality and icon win once it knows the
-- item; until then Data/Loot.lua's look (from the item's wiki tooltip,
-- tools/loot.js). Slot and type come only from the list. nil name = not
-- known anywhere (an item learned from a drop on another player's game
-- still loading here).
R.ICON_PATH = "Interface\\Icons\\"
function R.ItemLook(id)
	local data = SK.Data.LOOT_ITEMS and SK.Data.LOOT_ITEMS[id]
	-- v0.18.28: an item that left the lists keeps its name (old = true).
	local old = not data and SK.Data.LOOT_OLD and SK.Data.LOOT_OLD[id]
	data = data or old or nil
	local name = SK.CraftIndex.ItemName(id)
	local look = { listed = data ~= nil and not old, old = old and true or nil, slot = data and data.slot, type = data and data.type }
	if name then
		look.name, look.q, look.icon = name, Compat.ItemQuality(id), Compat.ItemIcon(id)
	end
	if data then
		look.name = look.name or data.name
		if look.q == nil then look.q = data.q end
		-- The game's icon for an item it doesn't know is a question mark: use
		-- the listed one unless the game knows the item.
		-- v0.18.22: a number is the game's own file ID (from Forever's Item
		-- table, for softres.it's lists), used as it is.
		if (not name or not look.icon) and data.icon then
			look.icon = type(data.icon) == "number" and data.icon or R.ICON_PATH .. data.icon
		end
	end
	return look
end

-- "Head, Cloth" / "One-Hand Axe" / "Trinket" / nil.
function R.SlotText(look)
	local slot, kind = look and look.slot, look and look.type
	if slot and kind then
		if slot:find("Hand$") then return slot .. " " .. kind end
		return slot .. ", " .. kind
	end
	return slot or kind
end

-- Reserves per player in a raid (1 until officers set it for that raid).
function R.PicksFor(st, raidKey)
	return st and st.picks[raidKey] or 1
end

-- v0.14.0 (owner: "One list for the night"): a night with several
-- instances has one list with all their loot. v0.18.29 (owner, 13 Dec: a
-- Barrow Deeps + Onyxia night "only giving 1 SR"): each instance keeps its
-- own reserves: 1 for Barrow + 1 for Onyxia = 2, at most 1 from each one's
-- loot (it was the largest of the two). A night still to be decided: no
-- loot yet, 1 reserve. v0.18.23: 0 when soft reserves are off for the raid
-- (Board.ReservesOff), so nobody's reserves count, the night gives no bonus
-- and nothing is reserved.
-- EventLimits = { [instance key] = reserves }; EventPicks = their total.
function R.EventLimits(st, ev)
	local out, off = {}, SK.RaidBoard.ReservesOff(ev)
	for _, k in ipairs(SK.RaidBoard.Keys(ev)) do out[k] = off and 0 or R.PicksFor(st, k) end
	return out
end

function R.EventPicks(st, ev)
	if SK.RaidBoard.ReservesOff(ev) then return 0 end
	local n
	for _, v in pairs(R.EventLimits(st, ev)) do n = (n or 0) + v end
	return n or 1
end

function R.EventLoot(st, ev, journal)
	local seen, out = {}, {}
	for _, k in ipairs(SK.RaidBoard.Keys(ev)) do
		for _, i in ipairs((R.LootList(st, k, journal))) do
			if not seen[i] then seen[i] = true; out[#out + 1] = i end
		end
	end
	table.sort(out)
	return out
end

-- v0.18.16: the night's loot list as a set; v0.18.29: { [itemID] =
-- instance key } (the first of the night's instances that drops it), so
-- reserves count against that instance's limit.
function R.EventLootSet(st, ev, journal)
	local set = {}
	for _, k in ipairs(SK.RaidBoard.Keys(ev)) do
		for _, i in ipairs((R.LootList(st, k, journal))) do
			if not set[i] then set[i] = k end
		end
	end
	return set
end

-- v0.18.29: the first instance whose limit `items` goes over, and its
-- limit; nil when every instance is within its own. allowed = EventLootSet,
-- limits = EventLimits (a number = one limit for everything). Pure.
function R.OverLimit(items, allowed, limits)
	if type(limits) ~= "table" then
		if #(items or {}) > (limits or 1) then return "*", limits or 1 end
		return nil
	end
	local n, order = {}, {}
	for _, i in ipairs(items or {}) do
		local k = allowed and allowed[i]
		if type(k) ~= "string" then k = "*" end
		if not n[k] then order[#order + 1] = k end
		n[k] = (n[k] or 0) + 1
	end
	for _, k in ipairs(order) do
		if n[k] > (limits[k] or 0) then return k, limits[k] or 0 end
	end
	return nil
end

-- v0.18.16: the items of `items` that aren't on the night's loot list.
-- Pure.
function R.NotFromRaid(items, allowed)
	local out = {}
	for _, i in ipairs(items or {}) do
		if not allowed[i] then out[#out + 1] = i end
	end
	return out
end

-- v0.18.34 (owner, 14 Dec: a reserve made before Onyxia was set to 0
-- still showed; "This should remove any SRs that are already there if we
-- change the reserves to 0 for that raid"): a list cut down to each
-- instance's limit, in the order reserved (the same reserves PicksOf
-- counts). Items not on the night's loot list are kept as they are (they
-- never count). Returns kept, dropped. Pure.
function R.TrimToLimits(items, allowed, limits)
	local kept, dropped, used = {}, {}, {}
	for _, i in ipairs(items or {}) do
		local k = allowed and allowed[i]
		if type(k) ~= "string" then
			kept[#kept + 1] = i
		elseif (used[k] or 0) < ((limits or {})[k] or 0) then
			used[k] = (used[k] or 0) + 1
			kept[#kept + 1] = i
		else
			dropped[#dropped + 1] = i
		end
	end
	return kept, dropped
end

function R.PointsOf(st, g, i)
	return st.points[g] and st.points[g][i] or 0
end

-- One character's items with points (or a history), most points first.
function R.ItemsOf(st, g)
	local out = {}
	for i, p in pairs(st.points[g] or {}) do out[#out + 1] = { item = i, points = p } end
	table.sort(out, function(a, b)
		if a.points ~= b.points then return a.points > b.points end
		return a.item < b.item
	end)
	return out
end

---------------------------------------------------------------------------
-- The night (pure)
---------------------------------------------------------------------------
-- Who wins an item. rolls = list of { guid, roll, min, max, late } in the
-- order they were rolled; picks = { [guid] = { [itemID] = reserves on it
-- (or true = 1) } }; st = Replay state.
-- v0.17.0 (the officers' Gargul rules, 3 Dec): /roll (1-100) is main spec,
-- /roll 99 (1-99) off spec. Order: MS with a reserve on this item, MS,
-- OS with a reserve, OS. Points count on MS rolls only (owner, 3 Dec);
-- within a group the highest roll + points wins; equal totals: more
-- points; equal totals and points: tie (re-roll). Each character's first
-- MS/OS roll counts; a later one is shown as [2] and doesn't (owner: OK).
-- Returns rows (best first), each { guid, roll, bonus, total, reserved,
-- spec = "MS" | "OS", tier 1-4, tie }, and the rolls that don't count,
-- each { guid, roll, min, max, why = "again" | "late" | "odd" | "out", n =
-- which roll of theirs (2, 3, ...) }. v0.19.12: a roll with out = true was
-- by someone the roll wasn't for (LootNight.AddRoll); used = true: their
-- reserve already got them a copy, so it's a roll without one.
function R.RollSpec(lo, hi)
	if lo ~= 1 then return nil end
	if hi == R.ROLL_MAX then return "MS" elseif hi == R.ROLL_OS then return "OS" end
	return nil
end

function R.Rank(itemID, rolls, picks, st)
	local rows, seen, ignored, count = {}, {}, {}, {}
	for _, r in ipairs(rolls) do
		if type(r) == "table" and guid(r.guid) then count[r.guid] = (count[r.guid] or 0) + 1 end
		local sp = type(r) == "table" and R.RollSpec(r.min, r.max)
		local ok = sp and guid(r.guid) and int(r.roll) and r.roll >= 1 and r.roll <= r.max
		if ok and not seen[r.guid] and not r.late and not r.out then
			seen[r.guid] = true
			local n = picks[r.guid] and picks[r.guid][itemID]
			local reserved = not r.used and (n == true or (type(n) == "number" and n > 0))
			local bonus = (reserved and sp == "MS") and R.PointsOf(st, r.guid, itemID) or 0
			local tier = (sp == "MS" and 1 or 3) + (reserved and 0 or 1)
			rows[#rows + 1] = { guid = r.guid, roll = r.roll, bonus = bonus, total = r.roll + bonus, reserved = reserved,
				spec = sp, tier = tier, order = #rows + 1 }
		elseif type(r) == "table" then
			local why = not ok and "odd" or (seen[r.guid] and "again") or (r.out and "out") or "late"
			ignored[#ignored + 1] = { guid = r.guid, roll = r.roll, min = r.min, max = r.max, why = why,
				n = guid(r.guid) and count[r.guid] or 1 }
		end
	end
	table.sort(rows, function(a, b)
		if a.tier ~= b.tier then return a.tier < b.tier end
		if a.total ~= b.total then return a.total > b.total end
		if a.bonus ~= b.bonus then return a.bonus > b.bonus end
		return a.order < b.order
	end)
	local top = rows[1]
	for _, r in ipairs(rows) do
		r.tie = top ~= nil and r ~= top and r.tier == top.tier and r.total == top.total and r.bonus == top.bonus or nil
		if r.tie then top.tie = true end
	end
	return rows, ignored
end

-- Who was on the bench when reserves were locked. picks = tonight's
-- reserves; inRaid(guid), online(guid) -> bool. Returns { [guid] =
-- "bench" (online, not in the raid) | "offline" }; people in the raid
-- aren't listed. Officers see this when they lock reserves.
function R.BenchAtLock(picks, inRaid, online)
	local out = {}
	for g in pairs(picks) do
		if not inRaid(g) then out[g] = online(g) and "bench" or "offline" end
	end
	return out
end

-- The end-of-night bonus. picks = { [guid] = { [itemID] = reserves on it
-- (or true = 1) } }: two reserves on one item get the bonus twice (owner,
-- 16 Nov, as in Kerath Raidcheck), still one roll;
-- where(guid) -> "raid" (was in the raid tonight), "bench" (online on the
-- bench when reserves were locked), "offline" (on the bench but offline
-- then) or nil (not there); won = { [guid] = { [itemID] = true } } (items
-- given tonight). Whether the item's boss died doesn't matter (owner, 16
-- Nov). Returns grants { [guid] = { itemID, ... } (sorted) } and, for the
-- officer's check, skipped { [guid] = reason } for people who get nothing
-- and wonItems { [guid] = { itemID, ... } } for reserves they won.
function R.NightGrants(picks, where, won)
	local grants, skipped, wonItems = {}, {}, {}
	for g, set in pairs(picks) do
		local w = where(g)
		if w ~= "raid" and w ~= "bench" then
			skipped[g] = w == "offline" and "on the bench but offline at the lock"
				or (w == "nocredit" or w == "voluntary" or w == "wait") and w or "not there" -- v0.19.0 LN.WhoGets
		else
			local items, got = {}, {}
			for i, n in pairs(set) do
				if won[g] and won[g][i] then
					got[#got + 1] = i
				else
					for _ = 1, (n == true and 1 or n) do items[#items + 1] = i end
				end
			end
			table.sort(items)
			table.sort(got)
			if #items > 0 then grants[g] = items end
			if #got > 0 then wonItems[g] = got end
			if #items == 0 then skipped[g] = "won it" end
		end
	end
	return grants, skipped, wonItems
end

---------------------------------------------------------------------------
-- Tonight's reserves and the officer's lock (pure)
---------------------------------------------------------------------------
-- A player's reserves for one raid night, as received. i = list of item
-- IDs (the same one twice = two reserves on it); an empty list = no reserve.
function R.ValidPick(p, now)
	if type(p) ~= "table" then return false, "not a table" end
	if not str(p.e, 80) or not guid(p.g) then return false, "bad id" end
	if type(p.i) ~= "table" then return false, "bad items" end
	local n = 0
	for k, i in pairs(p.i) do
		n = n + 1
		if n > R.MAX_PICKS or not int(k) or k < 1 or k > R.MAX_PICKS or not item(i) then return false, "bad items" end
	end
	if n ~= #p.i then return false, "bad items" end
	if not int(p.u) or p.u > now + R.MAX_FUTURE then return false, "bad time" end
	-- v0.18.29: b = the officer who changed it (optional).
	if p.b ~= nil and not guid(p.b) then return false, "bad officer" end
	return true
end

-- ctx = { now, canWrite(guid) -> bool (the sender is that player, or an
-- officer), raidExists(id) -> bool, officer = sender is an officer }.
-- After an officer locks a raid only officers can change its reserves.
-- Newest wins. Returns accepted, why.
function R.MergePick(store, p, ctx)
	local ok, why = R.ValidPick(p, ctx.now)
	if not ok then return false, why end
	if not ctx.canWrite(p.g) then return false, "not their reserve" end
	if not ctx.raidExists(p.e) then return false, "unknown raid" end
	if p.u < R.FRESH_FROM then return false, R.FRESH_WHY end -- v0.18.17
	store.picks = store.picks or {}
	local lock = store.locks and store.locks[p.e]
	if lock and not lock.x and p.u > lock.u and not ctx.officer then return false, "locked" end
	local list = store.picks[p.e] or {}
	local have = list[p.g]
	if have and have.u >= p.u then return false, "not newer" end
	if not have and SK.Count(list) >= SK.RaidBoard.MAX_SIGNUPS then return false, "too many reserves" end
	local items = {}
	for k, i in ipairs(p.i) do items[k] = i end
	-- v0.18.29: b (the officer who changed it) is kept only when an officer
	-- sent it, so a member can't make their own reserve look like an
	-- officer's change (which would get past the lock, see PicksOf).
	list[p.g] = { i = items, u = p.u, b = ctx.officer and p.b or nil }
	store.picks[p.e] = list
	return true
end

function R.ValidLock(l, now)
	if type(l) ~= "table" then return false, "not a table" end
	if not str(l.e, 80) or not guid(l.by) then return false, "bad id" end
	if not int(l.u) or l.u > now + R.MAX_FUTURE then return false, "bad time" end
	if l.x ~= nil and l.x ~= true then return false, "bad unlock" end
	local n = 0
	for g, v in pairs(type(l.b) == "table" and l.b or {}) do
		n = n + 1
		if n > SK.RaidBoard.MAX_SIGNUPS or not guid(g) or (v ~= "bench" and v ~= "offline") then return false, "bad bench" end
	end
	n = 0
	for g, items in pairs(type(l.s) == "table" and l.s or {}) do
		n = n + 1
		if n > SK.RaidBoard.MAX_SIGNUPS or not guid(g) or type(items) ~= "table" then return false, "bad copy" end
		local c = 0
		for k, i in pairs(items) do
			c = c + 1
			if c > R.MAX_PICKS or not int(k) or k < 1 or k > R.MAX_PICKS or not item(i) then return false, "bad copy" end
		end
	end
	if (l.b ~= nil and type(l.b) ~= "table") or (l.s ~= nil and type(l.s) ~= "table") then return false, "bad lock" end
	return true
end

-- isLead(guid) -> bool for the SENDER (and l.by). Newest wins.
function R.MergeLock(store, l, now, isLead, raidExists)
	local ok, why = R.ValidLock(l, now)
	if not ok then return false, why end
	if not isLead(l.by) then return false, "not an officer or raid leader" end
	if not raidExists(l.e) then return false, "unknown raid" end
	if l.u < R.FRESH_FROM then return false, R.FRESH_WHY end -- v0.18.17
	store.locks = store.locks or {}
	local have = store.locks[l.e]
	if have and have.u >= l.u then return false, "not newer" end
	local c = { e = l.e, by = l.by, u = l.u, x = l.x, b = {}, s = {} }
	for g, v in pairs(l.b or {}) do c.b[g] = v end
	for g, items in pairs(l.s or {}) do
		local t = {}
		for k, i in ipairs(items) do t[k] = i end
		c.s[g] = t
	end
	store.locks[l.e] = c
	return true
end

-- Tonight's reserves as { [guid] = { [itemID] = count } }: the copy taken
-- at the lock when the raid is locked, else the live picks. `limit` (the
-- raid's reserves per player) keeps only the first `limit` of each.
-- allowed (v0.18.16; owner: reserves on items not from the raid
-- "shouldn't be reservable full stop") = the night's loot list as a set
-- (R.EventLootSet): items outside it are left out and don't use up a
-- reserve. nil = no check (tests of the old rules). Reserves are kept as
-- received (another game may know a drop this one hasn't heard of yet)
-- and only checked here, where they count.
function R.PicksOf(store, raidID, limit, allowed)
	local lock = store.locks and store.locks[raidID]
	local src = {}
	if lock and not lock.x then
		for g, items in pairs(lock.s or {}) do src[g] = items end
		-- v0.18.29: an officer's change made after the lock counts (removed
		-- or changed reserves), without a new lock: inside an instance only
		-- reserves reach the group, locks wait for the guild channel.
		for g, p in pairs(store.picks and store.picks[raidID] or {}) do
			if p.b and p.u > lock.u then src[g] = p.i end
		end
	else
		for g, p in pairs(store.picks and store.picks[raidID] or {}) do src[g] = p.i end
	end
	-- v0.18.29: limit may be { [instance key] = n } (R.EventLimits): each
	-- reserve counts against its item's instance (allowed[i] = key).
	local perKey = type(limit) == "table"
	local out = {}
	for g, items in pairs(src) do
		local set, n, used = {}, 0, {}
		for _, i in ipairs(items) do
			if not perKey and limit and n >= limit then break end
			if not allowed or allowed[i] then
				local k = perKey and (type(allowed and allowed[i]) == "string" and allowed[i] or "*")
				if not perKey or (used[k] or 0) < (limit[k] or 0) then
					if k then used[k] = (used[k] or 0) + 1 end
					n = n + 1
					set[i] = (set[i] or 0) + 1
				end
			end
		end
		if n > 0 then out[g] = set end
	end
	return out
end

-- Who reserved one item: { { guid, count } }, most reserves first.
function R.ReservedBy(picks, itemID)
	local out = {}
	for g, set in pairs(picks) do
		if set[itemID] then out[#out + 1] = { guid = g, count = set[itemID] } end
	end
	table.sort(out, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.guid < b.guid
	end)
	return out
end

-- Raid check (as in Kerath Raidcheck): reservers who aren't in the raid,
-- and raid members without a reserve. inRaid = { [guid] = true }.
function R.RaidCheck(picks, inRaid)
	local missing, noReserve = {}, {}
	for g in pairs(picks) do
		if not inRaid[g] then missing[#missing + 1] = g end
	end
	for g in pairs(inRaid) do
		if not picks[g] then noReserve[#noReserve + 1] = g end
	end
	table.sort(missing)
	table.sort(noReserve)
	return missing, noReserve
end

-- Reserves and locks of raids the raid board no longer holds (it deletes
-- raids a week after they start). Returns how many raids were dropped.
function R.PruneNights(store, raidExists)
	local n = 0
	for id in pairs(store.picks or {}) do
		if not raidExists(id) then store.picks[id] = nil; n = n + 1 end
	end
	for id in pairs(store.locks or {}) do
		if not raidExists(id) then store.locks[id] = nil end
	end
	return n
end

---------------------------------------------------------------------------
-- The stored history and local actions (officers and raid leaders)
---------------------------------------------------------------------------
function R:Get(guild)
	guild = guild or SK.DBM:Guild()
	if not guild then return nil end
	guild.reserves = guild.reserves or R.New()
	guild.reserves.ledger = guild.reserves.ledger or {}
	guild.reserves.picks = guild.reserves.picks or {}
	guild.reserves.locks = guild.reserves.locks or {}
	R.Freshen(guild.reserves) -- v0.18.17 fresh start (once)
	return guild.reserves
end

local cache -- { n = entries, st = state }; replaying 20 000 entries on every redraw would be slow

function R:State()
	local store = self:Get()
	if not store then return nil end
	local n = R.Count(store)
	if not cache or cache.store ~= store or cache.n ~= n then
		cache = { store = store, n = n, st = R.Replay(store) }
	end
	return cache.st
end

local function me() return Compat.PlayerGUID() end
local function canLead(g) return SK.RaidBoard.CanLead(g) end

-- Makes, stores and shares one entry. Returns the entry, or nil and why.
function R:Add(fields)
	local store, by, now = self:Get(), me(), Compat.Now()
	if not store or not by then return nil, "no guild" end
	if not canLead(by) then return nil, "only officers and raid leaders can change points" end
	local e = { by = by, c = now }
	for k, v in pairs(fields) do e[k] = v end
	e.id = by .. ":" .. string.format("%d", e.c)
	while store.ledger[e.id] do -- two changes in the same second
		e.c = e.c + 1
		e.id = by .. ":" .. string.format("%d", e.c)
	end
	local ok, why = R.Merge(store, e, now, canLead)
	if not ok then return nil, why end
	SK:Fire("RESERVES_UPDATED")
	if SK.ReserveSync then SK.ReserveSync:Queue({ e.id }) end
	return store.ledger[e.id]
end

function R:Adjust(g, i, d, why) return self:Add({ k = "a", g = g, i = i, d = d, r = why }) end
function R:Move(g, i, g2, i2, d, why)
	if d == "all" then return self:Add({ k = "m", g = g, i = i, g2 = g2, i2 = i2, all = true, r = why }) end
	return self:Add({ k = "m", g = g, i = i, g2 = g2, i2 = i2, d = d, r = why })
end
function R:SetBonus(b) return self:Add({ k = "s", b = b }) end
function R:SetPicks(raidKey, n) return self:Add({ k = "p", raid = raidKey, n = n }) end
-- how (v0.17.0, optional) = { sp, ro, bo, rr }: the winning roll and the
-- best rolls, kept in the History for everyone.
function R:Won(g, i, raidID, how)
	local e = { k = "w", g = g, i = i, e = raidID }
	if how and R.ValidWinRolls(how) then
		e.sp, e.ro, e.bo, e.rr = how.sp, how.ro, how.bo, how.rr
	end
	return self:Add(e)
end
function R:Night(raidID, grants)
	local st = self:State()
	return self:Add({ k = "n", e = raidID, b = st and st.bonus or R.DEFAULT_BONUS, g = grants })
end
-- v0.18.17: the Night bonus entry saved for a raid (not undone), or nil.
-- Pure.
function R.NightSaved(store, st, raidID)
	for _, e in pairs(store and store.ledger or {}) do
		if e.k == "n" and e.e == raidID and not (st and st.undone[e.id]) then return e end
	end
	return nil
end
-- v0.18.32 (owner, 13 Dec: "they want points to be added straight away,
-- not at end of night … just change it to be as soon as the reserves are
-- locked"): the night bonus goes into the History when an officer locks
-- reserves, so tonight's rolls already count it.
--
-- v0.19.0: who gets it is attendance credit (LootNight's LN.WhoGets).

-- What a raid's Night bonus entries already gave (pure): { [guid] =
-- { [itemID] = copies } }, undone entries left out.
function R.Granted(store, st, raidID)
	local out = {}
	for _, e in pairs(store and store.ledger or {}) do
		if e.k == "n" and e.e == raidID and not (st and st.undone[e.id]) then
			for g, items in pairs(e.g) do
				out[g] = out[g] or {}
				for _, i in ipairs(items) do out[g][i] = (out[g][i] or 0) + 1 end
			end
		end
	end
	return out
end

-- The grants not given yet (pure): grants { [guid] = { itemID, ... } }
-- minus granted (R.Granted). Returns { [guid] = { itemID, ... } } or nil.
function R.NewGrants(grants, granted)
	local out, any = {}, false
	for g, items in pairs(grants or {}) do
		local had = {}
		for i, n in pairs(granted and granted[g] or {}) do had[i] = n end
		local list = {}
		for _, i in ipairs(items) do
			if (had[i] or 0) > 0 then had[i] = had[i] - 1 else list[#list + 1] = i end
		end
		if #list > 0 then
			table.sort(list)
			out[g], any = list, true
		end
	end
	return any and out or nil
end

-- Officers: add the bonus for a locked raid (at the lock, and again for a
-- reserve an officer adds or changes after it; only what wasn't given yet,
-- so locking twice never pays twice). Returns the History entry and how
-- many people got it, or nil, 0, why nobody: "voluntary", "wait" (before
-- the start: R:GrantWaiting adds it then) or "none" (no attendance here).
-- v0.19.0: who gets it = attendance credit (LN.WhoGets).
function R:GrantLocked(raidID)
	local store, st = self:Get(), self:State()
	local lock = store and store.locks[raidID]
	if not lock or lock.x or not st then return nil end
	local ev = R.Event(raidID)
	if not ev then return nil end
	local LN = SK.LootNight
	local night = LN:Night(raidID, false)
	local att = SK.Attendance:Store()
	local where, kind = LN.WhoGets(ev, night, lock, att and att[raidID], Compat.Now())
	if kind ~= "credit" then return nil, 0, kind end
	local picks = R.PicksOf(store, raidID, R.EventLimits(st, ev), R.EventLootSet(st, ev))
	local grants = R.NightGrants(picks, where, night and night.won or {})
	local extra = R.NewGrants(grants, R.Granted(store, st, raidID))
	if not extra then return nil end
	local e = self:Night(raidID, extra)
	if not e then return nil end
	if night and not night.saved then night.saved = e.id end
	return e, SK.Count(extra)
end

-- v0.19.0: reserves locked before the start: the bonus goes in once the
-- start has been checked, and again when the check ends (15 minutes in) for
-- anyone who only then has credit (Tentative, invited late); nobody gets it
-- twice (R.NewGrants). Only on the game that locked them
-- (SK.DB.bonusWaiting); undoing the bonus by hand ends it.
R.WAIT_CHECK = 20 -- seconds after the start check's window
function R:GrantWaiting(raidID)
	local store = self:Get()
	if not store or not SK.DB.bonusWaiting[raidID] then return end -- (no guild for a moment: try again later)
	local ev, lock = R.Event(raidID), store.locks[raidID]
	-- Unlocked, or locked again by another officer (whose game adds it).
	if not ev or ev.x or not lock or lock.x or lock.by ~= Compat.PlayerGUID() then SK.DB.bonusWaiting[raidID] = nil return end
	local e, n, why = self:GrantLocked(raidID)
	local over = Compat.Now() > ev.at + SK.Attendance.LATE_FOR
	if over then SK.DB.bonusWaiting[raidID] = nil end
	if e then
		SK:Print("Tonight's bonus: +%d added for %d more %s with a reserve.", e.b, n, n == 1 and "player" or "players")
	elseif over and why then
		R.SayGranted(nil, 0, why)
	end
end

function R:WatchWaiting()
	if not next(SK.DB.bonusWaiting) then return end
	if not self:Get() then SK.After(30, function() self:WatchWaiting() end) return end -- guild not known yet
	local now = Compat.Now()
	for id in pairs(SK.DB.bonusWaiting) do
		local ev = R.Event(id)
		if not ev then
			SK.DB.bonusWaiting[id] = nil
		else
			for _, at in ipairs({ ev.at + SK.Attendance.ON_TIME, ev.at + SK.Attendance.LATE_FOR }) do
				SK.After(math.max(1, at + R.WAIT_CHECK - now), function() self:GrantWaiting(id) end)
			end
		end
	end
end

-- The chat line after a lock or a waiting bonus.
function R.SayGranted(e, n, why, started)
	if e then
		SK:Print("Reserves locked: +%d added for %d %s with a reserve (signed up and online at the start).",
			e.b, n, n == 1 and "player" or "players")
	elseif why == "wait" and started then
		SK:Print("Reserves locked. Your game missed the raid's start, so the bonus is added when attendance closes, 15 minutes in.")
	elseif why == "wait" then
		SK:Print("Reserves locked. Tonight's bonus is added just after the start, for everyone who signed up and is online then.")
	elseif why == "voluntary" then
		SK:Print("Reserves locked. Voluntary raids add no bonus.")
	elseif why == "none" then
		SK:Print("No attendance for this raid on your game, so no bonus was added. " ..
			"Loot > Loot night > End of night lets you check the list and save it.")
	end
end

-- v0.18.32 (owner, 13 Dec, to "unlocking takes tonight's bonus back off,
-- locking again adds it fresh": "yes"): a raid's Night bonus entries, not
-- undone, oldest first. Pure.
R.UNLOCK_REASON = "Reserves unlocked: tonight's bonus comes back at the next lock"
function R.NightEntries(store, st, raidID)
	local out = {}
	for _, e in pairs(store and store.ledger or {}) do
		if e.k == "n" and e.e == raidID and not (st and st.undone[e.id]) then out[#out + 1] = e end
	end
	table.sort(out, function(a, b)
		if a.c ~= b.c then return (a.c or 0) < (b.c or 0) end
		return a.id < b.id
	end)
	return out
end

-- Officers, on unlock: take tonight's bonus back off (undo its History
-- entries), so the next lock adds it fresh for the reserves as they are
-- then (a reserve swapped while unlocked never keeps two bonuses).
-- Returns how many entries were undone and how many players they covered.
function R:TakeBackNight(raidID)
	local store, st = self:Get(), self:State()
	local undone, players = 0, {}
	for _, e in ipairs(R.NightEntries(store, st, raidID)) do
		if self:Undo(e.id, R.UNLOCK_REASON) then
			undone = undone + 1
			for g in pairs(e.g or {}) do players[g] = true end
		end
	end
	if undone > 0 then
		local LN = SK.LootNight
		local night = LN and LN:Night(raidID, false)
		if night and night.saved then
			night.saved = nil
			if LN.Changed then LN:Changed() end
		end
	end
	return undone, SK.Count(players)
end

function R:Undo(id, why)
	local store = self:Get()
	local t = store and store.ledger[id]
	if not t then return nil, "unknown change" end
	if t.k == "x" then return nil, "an undo can't be undone" end
	local st = self:State()
	if st and st.undone[id] then return nil, "already undone" end
	-- v0.19.0: a bonus undone by hand isn't added again by the start check.
	if t.k == "n" and t.e then SK.DB.bonusWaiting[t.e] = nil end
	return self:Add({ k = "x", x = id, r = why })
end
-- v0.19.11 (owner, 28 Dec: "on loot, why is it showing UBRS loot in
-- hyjal?"): an officer's UBRS run on a Hyjal evening filed its drops under
-- Hyjal. Every entry now says where it came from (r): LEARN_REASON = seen
-- in the raid's own loot window, HAND_REASON = an officer added it. An
-- entry with no reason was learned (or added) by an older version.
R.LEARN_REASON = "Dropped in the raid"
R.HAND_REASON = "Added by an officer"
function R:AddLoot(raidKey, itemID, why)
	return self:Add({ k = "l", raid = raidKey, i = itemID, r = why or R.HAND_REASON })
end

-- Does an item seen in a loot window belong on this raid's list? Never one
-- on another instance's list; and a raid with a full Forever list only
-- takes epics (its rares are listed, other rares are dungeon and world
-- drops). true / false, nil = quality not known yet. Pure.
R.LEARN_QUALITY = 4
function R.Belongs(raidKey, itemID, quality, data)
	local own, elsewhere = false, false
	for key, d in pairs(data or {}) do
		for _, i in ipairs(d.items or {}) do
			if i == itemID then
				if key == raidKey then own = true else elsewhere = true end
			end
		end
	end
	if own then return true end
	if elsewhere then return false end
	local d = data and data[raidKey]
	if not (d and d.status == "forever" and d.items and #d.items > 0) then return true end
	if type(quality) ~= "number" then return nil end
	return quality >= R.LEARN_QUALITY
end

-- v0.18.3 (owner, 7 Dec: "I don't want to be pasting lines in every time
-- they add new items to the game. You need to find a way of automating
-- this."): the loot-list job releases a new version by itself when a list
-- changes (.github/workflows/loot.yml), and an officer's addon on that
-- version shares its bundled items through the History (kind l, reason
-- AUTO_REASON), so players on an older version get them too. Only items
-- the History has never had (added or taken off) are shared. Pure part:
R.AUTO_REASON = "From the addon's loot list"
R.PUBLISH_DELAY = 240
function R.ToPublish(store, data, keys)
	local had = {}
	for _, e in pairs(store and store.ledger or {}) do
		if e.k == "l" then had[e.raid .. ":" .. e.i] = true end
	end
	local out = {}
	for _, key in ipairs(keys) do
		for _, i in ipairs(data and data[key] and data[key].items or {}) do
			if not had[key .. ":" .. i] and #out < R.MAX_PASTE then
				had[key .. ":" .. i] = true
				out[#out + 1] = { raid = key, i = i }
			end
		end
	end
	return out
end

-- Officers (lead rank) only; never in combat. Returns how many were shared.
-- v0.18.28 (owner, 13 Dec, screenshot: "item 16914", "item 16939" in Who
-- reserved what): items an officer's addon shared from an older bundled
-- list stay reservable after the list drops them (Onyxia's Classic tier
-- helms left with softres.it's Forever list in v0.18.22). So the shared
-- entries (AUTO_REASON, not undone) of items no longer in a raid's
-- bundled list are undone, for raids whose list is Forever's own (status
-- "forever", not empty). Drops learned in game and officers' pastes stay.
-- Their reserves then stop counting (R.PicksOf), so those players get the
-- reserve reminder again. Pure: entry ids, oldest first, ≤ max.
-- v0.19.11: and entries with no reason (learned by versions that didn't
-- check where the officer was) that don't belong to that raid
-- (R.Belongs). qualityOf(item) -> number or nil; second result = how many
-- wait for their quality.
R.RETIRE_REASON = "No longer on the raid's loot list"
R.RETIRE_AGAIN = 20 -- s until a second look at items the game was still loading
function R.ToRetire(store, st, data, keys, max, qualityOf)
	local want = {}
	for _, key in ipairs(keys) do
		local d = data and data[key]
		if d and d.status == "forever" and d.items and #d.items > 0 then
			local set = {}
			for _, i in ipairs(d.items) do set[i] = true end
			want[key] = set
		end
	end
	local out, unknown = {}, 0
	for _, e in pairs(store and store.ledger or {}) do
		if e.k == "l" and want[e.raid] and not want[e.raid][e.i] and not (st and st.undone[e.id]) then
			if e.r == R.AUTO_REASON then
				out[#out + 1] = e
			elseif e.r == nil and qualityOf then
				local fits = R.Belongs(e.raid, e.i, qualityOf(e.i), data)
				if fits == false then out[#out + 1] = e
				elseif fits == nil then unknown = unknown + 1 end
			end
		end
	end
	table.sort(out, function(a, b) if a.c ~= b.c then return a.c < b.c end return a.id < b.id end)
	local ids = {}
	for n = 1, math.min(#out, max or R.MAX_PASTE) do ids[n] = out[n].id end
	return ids, unknown
end

function R:PublishBundled()
	if SK.LootMaster.Off() then return 0 end -- v0.18.16 Loot off
	local g = me()
	if not g or not canLead(g) or Compat.InCombat() then return 0 end
	local keys = {}
	for _, r in ipairs(SK.RaidBoard.Instances(true)) do keys[#keys + 1] = r.key end
	local n = 0
	for _, x in ipairs(R.ToPublish(self:Get(), SK.Data.LOOT, keys)) do
		if not self:Add({ k = "l", raid = x.raid, i = x.i, r = R.AUTO_REASON }) then break end
		n = n + 1
	end
	-- v0.18.28: and take off what the lists dropped (same budget per login).
	local ids, unknown = R.ToRetire(self:Get(), self:State(), SK.Data.LOOT, keys, R.MAX_PASTE - n,
		function(i) return R.ItemLook(i).q end) -- asking for the look also loads the item
	for _, id in ipairs(ids) do
		if not self:Add({ k = "x", x = id, r = R.RETIRE_REASON }) then break end
		n = n + 1
	end
	if unknown > 0 and not R.retireAgain then
		R.retireAgain = true -- once per session
		SK.After(R.RETIRE_AGAIN, function() R:PublishBundled() end)
	end
	return n
end

-- v0.18.3 (owner, 7 Dec: the raid's drops must be in the addon on raid
-- night, before any release): item IDs from pasted text. Links
-- ("item:123"), web addresses ("item=123") or, if there are none, plain
-- numbers of 3 to 7 digits. Each ID once, in order, at most MAX_PASTE. Pure.
R.MAX_PASTE = 150 -- each one is a History entry dated a second apart (MAX_FUTURE 300)
function R.ParseItemIDs(text)
	local out, seen = {}, {}
	if type(text) ~= "string" then return out end
	local function add(v)
		local id = tonumber(v)
		if item(id) and not seen[id] and #out < R.MAX_PASTE then seen[id] = true; out[#out + 1] = id end
	end
	for v in text:gmatch("[Ii]tem[=:](%d+)") do add(v) end
	if #out == 0 then
		for v in text:gmatch("%f[%d](%d%d%d%d?%d?%d?%d?)%f[%D]") do add(v) end
	end
	return out
end

-- Officers: adds every new item in a pasted list to a raid's loot list.
-- Returns added, already (counts), or nil and why.
function R:AddLootList(raidKey, text)
	local ids = R.ParseItemIDs(text)
	if #ids == 0 then return nil, "no item IDs in that text" end
	local have = {}
	for _, i in ipairs((R.LootList(self:State(), raidKey))) do have[i] = true end
	local added, already = 0, 0
	for _, id in ipairs(ids) do
		if have[id] then
			already = already + 1
		else
			local e, why = self:AddLoot(raidKey, id)
			if not e then return (added > 0 and added or nil), why end
			added = added + 1
		end
	end
	return added, already
end

local function raidExists(id)
	local board = SK.RaidBoard:Get()
	return board ~= nil and board.events[id] ~= nil
end
R.RaidExists = raidExists

-- The raid a night belongs to (its raid board event), or nil.
function R.Event(raidID)
	local board = SK.RaidBoard:Get()
	return board and board.events[raidID]
end

-- My reserves for a raid night: a list of item IDs (may be empty).
-- v0.18.16: only items on the night's loot list.
function R:MyPicks(raidID)
	local store, g = self:Get(), me()
	local p = store and g and store.picks[raidID] and store.picks[raidID][g]
	local ev = R.Event(raidID)
	if not p or not ev then return {} end
	local st = self:State()
	local allowed, out = R.EventLootSet(st, ev), {}
	-- v0.18.34: and within each instance's number (0 = none).
	local kept = R.TrimToLimits(p.i, allowed, R.EventLimits(st, ev))
	for _, i in ipairs(kept) do if allowed[i] then out[#out + 1] = i end end
	return out
end

-- v0.18.34: my game takes my reserves over an instance's number off (an
-- officer lowered it, e.g. to 0, after I reserved), so they don't come back
-- if the number goes up again. Only my logged-in character (others' games
-- do theirs), only raids still to come or tonight, not locked (the lock's
-- copy is counted within the limits anyway), not with soft reserves
-- switched off (those reserves stay, v0.18.23). Returns how many removed.
R.TRIM_DELAY = 3
function R:TrimMine()
	local store, g, now = self:Get(), me(), Compat.Now()
	if not store or not g then return 0 end
	local st, removed = self:State(), 0
	for raidID, byG in pairs(store.picks) do
		local p, ev = byG[g], R.Event(raidID)
		local lock = store.locks[raidID]
		if p and ev and not ev.x and ev.at + 8 * 3600 > now
			and not SK.RaidBoard.ReservesOff(ev) and not (lock and not lock.x) then
			local allowed = R.EventLootSet(st, ev)
			local kept, dropped = R.TrimToLimits(p.i, allowed, R.EventLimits(st, ev))
			local send = {}
			for _, i in ipairs(kept) do if allowed[i] then send[#send + 1] = i end end
			if #dropped > 0 and self:SetPicksFor(raidID, g, send) then
				removed = removed + #dropped
				for _, i in ipairs(dropped) do
					local raid = SK.RaidBoard.Raid(allowed[i])
					local name = raid and raid.name or allowed[i]
					local n = R.EventLimits(st, ev)[allowed[i]] or 0
					SK:Print("Your reserve on %s was taken off: officers set %s to %d %s.",
						SK.CraftIndex.ItemName(i) or ("item " .. i), name, n, n == 1 and "reserve" or "reserves")
				end
			end
		end
	end
	return removed
end

-- Sets my reserves for a raid night. items = list of item IDs (the same one
-- twice = two reserves on it). Returns true, or nil and why.
function R:SetMyPicks(raidID, items)
	return self:SetPicksFor(raidID, me(), items)
end

-- v0.18.29 (Nuhra, officer: "Give me the option as officer to remove/change
-- someone's SR"): one list with one item taken out (to = nil) or swapped for
-- another (to = itemID). Only the first copy of the item changes (two
-- reserves on one item = remove one of them). Pure.
function R.ChangePick(items, itemID, to)
	local out, done = {}, false
	for _, i in ipairs(items or {}) do
		if i == itemID and not done then
			done = true
			if to then out[#out + 1] = to end
		else
			out[#out + 1] = i
		end
	end
	return out, done
end

-- v0.18.29: the officer who last changed someone's reserves for a raid
-- (nil when they set them themselves).
function R.PickBy(store, raidID, g)
	local p = store and store.picks and store.picks[raidID] and store.picks[raidID][g]
	if p and p.b and p.b ~= g then return p.b end
end

-- Sets someone's reserves for a raid night: their own (g = me), or anyone's
-- for officers (v0.18.29), also after the lock. Returns true, or nil and why.
function R:SetPicksFor(raidID, g, items)
	local store, by, now = self:Get(), me(), Compat.Now()
	local ev = R.Event(raidID)
	if not store or not g or not by or not ev or ev.x then return nil, "unknown raid" end
	local officer = canLead(by)
	if g ~= by and not officer then return nil, "only officers and raid leaders can change someone else's reserves" end
	local limit = R.EventPicks(self:State(), ev)
	if #items > 0 and SK.RaidBoard.ReservesOff(ev) then return nil, "soft reserves are off for this raid" end
	if #items > limit then return nil, "this raid allows " .. limit .. (limit == 1 and " reserve" or " reserves") end
	-- v0.18.29: and each instance of the night its own number.
	local overKey, overN = R.OverLimit(items, R.EventLootSet(self:State(), ev), R.EventLimits(self:State(), ev))
	if overKey and overKey ~= "*" then
		local raid = SK.RaidBoard.Raid(overKey)
		return nil, string.format("%s allows %d %s", raid and raid.name or overKey, overN, overN == 1 and "reserve" or "reserves")
	end
	-- v0.18.16 (owner: "they shouldn't be reservable full stop"): only the
	-- night's loot list, whatever item ID is typed or scripted in.
	local bad = R.NotFromRaid(items, R.EventLootSet(self:State(), ev))
	if #bad > 0 then
		local name = SK.CraftIndex.ItemName(bad[1]) or ("item " .. bad[1])
		return nil, name .. " doesn't drop in this raid, so it can't be reserved"
	end
	local lock = store.locks[raidID]
	if lock and not lock.x and not officer then return nil, "reserves are locked" end
	local have = store.picks[raidID] and store.picks[raidID][g]
	-- An officer's change carries b (also on their own reserves, so a change
	-- after the lock counts: see PicksOf); changed after the lock = newer than it.
	local u = math.max(now, have and have.u + 1 or 0, (officer and lock and not lock.x) and lock.u + 1 or 0)
	local p = { e = raidID, g = g, i = items, u = u, b = officer and by or nil }
	local ok, why = R.MergePick(store, p, { now = now, canWrite = function() return true end,
		raidExists = raidExists, officer = officer })
	if not ok then return nil, why end
	SK:Fire("RESERVES_UPDATED")
	if SK.ReserveSync then SK.ReserveSync:QueuePick(raidID, g) end
	-- v0.18.32: changed after the lock: the new reserve gets tonight's bonus
	-- too (the bonus already on a reserve taken away stays; Points → Change
	-- points takes it off).
	if officer and lock and not lock.x then
		local e = self:GrantLocked(raidID)
		if e then SK:Print("Tonight's +%d added to the changed reserve.", e.b) end
	end
	return true
end

-- Officers: lock (or unlock) a raid night's reserves. The lock remembers
-- who on the bench (signed up, not in the raid group) was online, and a
-- copy of everyone's reserves. inRaid/online: guid -> bool.
function R:Lock(raidID, unlock, inRaid, online)
	local store, by, now = self:Get(), me(), Compat.Now()
	if not store or not by then return nil, "no guild" end
	if not canLead(by) then return nil, "only officers and raid leaders can lock reserves" end
	if not raidExists(raidID) then return nil, "unknown raid" end
	local have = store.locks[raidID]
	local l = { e = raidID, by = by, u = math.max(now, have and have.u + 1 or 0), b = {}, s = {} }
	if unlock then
		l.x = true
	else
		local picks = store.picks[raidID] or {}
		-- v0.18.16: the lock keeps only reserves on the night's loot list.
		local ev = R.Event(raidID)
		local allowed = ev and R.EventLootSet(self:State(), ev) or {}
		for g, p in pairs(picks) do
			local items = {}
			for _, i in ipairs(p.i) do if allowed[i] then items[#items + 1] = i end end
			if #items > 0 then l.s[g] = items end
		end
		-- Bench: signed up (or reserved), not in the raid group.
		local board = SK.RaidBoard:Get()
		local signed = {}
		for g, su in pairs(board and board.signups[raidID] or {}) do
			if su.s == "y" or su.s == "t" then signed[g] = true end
		end
		for g in pairs(l.s) do signed[g] = true end
		for g, state in pairs(R.BenchAtLock(signed, inRaid, online)) do l.b[g] = state end
	end
	local ok, why = R.MergeLock(store, l, now, canLead, raidExists)
	if not ok then return nil, why end
	-- v0.18.36: this game ran the loot (the bonus reminder is only for it).
	local night = SK.LootNight and SK.LootNight:Night(raidID, false)
	if night then night.ran = true end
	SK:Fire("RESERVES_UPDATED")
	if SK.ReserveSync then SK.ReserveSync:QueueLock(raidID) end
	-- v0.18.32: tonight's bonus at once; unlocking takes it back off.
	SK.DB.bonusWaiting[raidID] = nil
	if unlock then
		local undone, n = self:TakeBackNight(raidID)
		if undone > 0 then
			SK:Print("Reserves unlocked: tonight's bonus taken back off for %d %s. Lock again to add it for the reserves as they are then.",
				n, n == 1 and "player" or "players")
		end
	else
		local e, n, kind = self:GrantLocked(raidID)
		local ev = R.Event(raidID)
		R.SayGranted(e, n, kind, ev and Compat.Now() > ev.at + SK.Attendance.ON_TIME)
		if kind ~= "voluntary" and ev and Compat.Now() <= ev.at + SK.Attendance.LATE_FOR then
			SK.DB.bonusWaiting[raidID] = true
			self:WatchWaiting()
		end
	end
	return store.locks[raidID]
end

-- Reads the Encounter Journal's loot for our raids (once per session, and
-- again on request). Never in combat.
function R:ReadJournal()
	if Compat.InCombat() then return end
	local names = {}
	for _, raid in ipairs(SK.RaidBoard.Instances()) do names[raid.key] = raid.name end
	local found, seen = Compat.JournalRaidLoot(names)
	R.journalSeen = seen
	for key, list in pairs(found) do
		if #list > 0 then R.journal[key] = list end
	end
	if next(found) then SK:Fire("RESERVES_UPDATED") end
end

function R:OnLogin()
	SK.After(35, function() self:WatchWaiting() end) -- v0.19.0: a reload between the lock and the start
	SK.After(35, function()
		local store = self:Get()
		if store then R.PruneNights(store, raidExists) end
		R:ReadJournal()
	end)
	-- v0.18.3: after the History has come in from other officers (LQ at
	-- about 100-120 s), so the same items aren't shared twice.
	SK.After(R.PUBLISH_DELAY, function() R:PublishBundled() end)
	-- v0.18.34: reserves over an instance's number come off.
	local function trimSoon() SK:Debounce("trimpicks", R.TRIM_DELAY, function() R:TrimMine() end) end
	SK:On("RESERVES_UPDATED", trimSoon)
	SK:On("RAIDS_UPDATED", trimSoon)
	SK.After(40, trimSoon)
end
