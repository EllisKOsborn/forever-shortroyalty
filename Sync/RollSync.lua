-- The raiders' roll window (v0.17.0, step 2 of
-- docs/proposals/gargul-officers-review.md). When the loot officer presses
-- Start on Loot night, one small message goes to the raid (or the party, in
-- a 5-player test run); raiders with Short Royalty get a bar with the item,
-- MS / OS / Pass and a countdown (UI/RollBar.lua). Raiders without it /roll
-- as before.
--
--   LR  RAID or PARTY  { e = raid id, i = itemID, d = seconds, n = roll number,
--                        x = true when the officer stopped it early,
--                        r = who it's for (v0.19.12): nil everyone, a list of
--                        the reservers (GUIDs without "Player-"), or true =
--                        whoever reserved it (too many to name) }
--
-- The one message allowed on the group channels and inside instances
-- (Sync.GROUP_CHANNELS / GROUP_TYPES; everything else stays paused there).
-- Sent only from the officer's button press, never in combat or chat
-- lockdown. Accepted only from a sender with an officer or raid leader rank
-- on OUR roster who is in our group, and only newer roll numbers.
local _, SK = ...

local RO = SK:NewModule("RollSync")
local Compat = SK.Compat
local R, LN, Board = SK.Reserves, SK.LootNight, SK.RaidBoard

RO.MAX_N = 1e10
RO.MAX_NAMED = 8             -- reservers named in the message (it must fit one piece)
RO.lastN = 0                 -- the last roll number we sent
RO.current = nil             -- { e, i, d, n } of the roll-out we announced
RO.lastFrom = {}             -- sender guid -> newest roll number seen
RO.stats = { sent = 0, refused = 0, got = 0, accepted = 0, rejected = 0 }
RO.lastRefused, RO.lastReject = nil, nil

---------------------------------------------------------------------------
-- Pure
---------------------------------------------------------------------------
function RO.Valid(msg)
	if type(msg) ~= "table" then return false, "not a table" end
	if type(msg.e) ~= "string" or msg.e == "" or #msg.e > 80 or msg.e:find("[%c|]") then return false, "bad raid id" end
	if not R.IsItem(msg.i) then return false, "bad item" end
	local d = msg.d
	if type(d) ~= "number" or d % 1 ~= 0 or d < LN.TIMER_MIN or d > LN.TIMER_MAX then return false, "bad seconds" end
	local n = msg.n
	if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > RO.MAX_N then return false, "bad roll number" end
	if msg.x ~= nil and msg.x ~= true then return false, "bad stop flag" end
	if msg.r ~= nil and msg.r ~= true then
		if type(msg.r) ~= "table" or #msg.r < 1 or #msg.r > RO.MAX_NAMED then return false, "bad reservers" end
		for k, v in pairs(msg.r) do
			if type(k) ~= "number" or k < 1 or k > #msg.r or k % 1 ~= 0 then return false, "bad reservers" end
			if type(v) ~= "string" or #v > 40 or not v:find("^[%w%-]+$") then return false, "bad reservers" end
		end
	end
	return true
end

-- v0.19.12: who a roll is for, as sent. only = { [guid] = true } or nil.
function RO.Short(guid) return (guid:gsub("^Player%-", "")) end
function RO.Named(only)
	if not only then return nil end
	local out = {}
	for g in pairs(only) do out[#out + 1] = RO.Short(g) end
	if #out > RO.MAX_NAMED then return true end
	table.sort(out)
	return out
end

-- Where the officer's message goes now, or nil and why.
-- state = { inCombat, lockdown, group = "raid" | "party" | "none" }.
function RO.Dist(state)
	if state.inCombat then return nil, "in combat" end
	if state.lockdown then return nil, "chat lockdown" end
	if state.group == "raid" then return "RAID" end
	if state.group == "party" then return "PARTY" end
	return nil, "not in a group"
end

-- A roll number that only grows (also across a /reload): the clock, or
-- one more than the last.
function RO.NextN(last, now)
	return math.max(math.floor(now), (last or 0) + 1)
end

---------------------------------------------------------------------------
-- Sending (officer)
---------------------------------------------------------------------------
local function refuse(why)
	RO.stats.refused = RO.stats.refused + 1
	RO.lastRefused = why
	return false, why
end

local function send(msg)
	local dist, why = RO.Dist({ inCombat = Compat.InCombat(), lockdown = Compat.InChatLockdown(), group = Compat.GroupState() })
	if not dist then return refuse(why) end
	local ok, why2 = SK.Sync:SendGroup(dist, msg)
	if not ok then return refuse(why2) end
	RO.stats.sent = RO.stats.sent + 1
	return true
end

-- Start pressed: raiders' bars open with this item and timer. only
-- (v0.19.12) = LN.RollFor(...): just theirs.
function RO:Announce(raidID, itemID, seconds, only)
	if not Board.OfficerView() then return false, "officer tools off" end
	if SK.LootMaster.Off() then return false, "loot is off" end -- v0.18.16
	RO.lastN = RO.NextN(RO.lastN, Compat.Now())
	RO.current = { e = raidID, i = itemID, d = seconds, n = RO.lastN }
	-- v0.18.8 (owner, UBRS 7 Dec: "the Loot Master was the only one that
	-- didn't get the pop-up"): Sync drops our own echo, so the officer who
	-- presses Start gets their roll window here.
	local me, named = Compat.PlayerGUID(), RO.Named(only)
	if me then
		RO.lastFrom[me] = RO.lastN
		SK:Fire("ROLLBAR_SHOW", { from = me, e = raidID, i = itemID, d = seconds, n = RO.lastN, r = named, at = Compat.Now() })
	end
	return send({ t = "LR", e = raidID, i = itemID, d = seconds, n = RO.lastN, r = named })
end

-- Stop pressed (or Award / Re-roll): raiders' bars close.
function RO:Close()
	local c = RO.current
	RO.current = nil
	if not c or not Board.OfficerView() then return false end
	local me = Compat.PlayerGUID()
	if me then SK:Fire("ROLLBAR_STOP", me, c.n) end
	return send({ t = "LR", e = c.e, i = c.i, d = c.d, n = c.n, x = true })
end

---------------------------------------------------------------------------
-- Receiving (everyone)
---------------------------------------------------------------------------
local function reject(why)
	RO.stats.rejected = RO.stats.rejected + 1
	RO.lastReject = why
end

-- ctx (tests) = { isLead(guid), inGroup(guid), now }.
function RO:Handle(msg, from, ctx)
	ctx = ctx or {}
	RO.stats.got = RO.stats.got + 1
	local ok, why = RO.Valid(msg)
	if not ok then return reject(why) end
	if not (ctx.isLead or Board.CanLead)(from) then return reject("not from an officer") end
	if not (ctx.inGroup or Compat.UnitForGUID)(from) then return reject("not in your group") end
	local last = RO.lastFrom[from] or 0
	if msg.x then
		if msg.n < last then return reject("old") end
		RO.stats.accepted = RO.stats.accepted + 1
		SK:Fire("ROLLBAR_STOP", from, msg.n)
		return true
	end
	if msg.n <= last then return reject("old") end
	RO.lastFrom[from] = msg.n
	RO.stats.accepted = RO.stats.accepted + 1
	SK:Fire("ROLLBAR_SHOW", { from = from, e = msg.e, i = msg.i, d = msg.d, n = msg.n, r = msg.r, at = ctx.now or Compat.Now() })
	return true
end

SK.Sync.handlers.LR = function(_, msg, from, dist)
	if SK.Sync.GROUP_CHANNELS[dist] then RO:Handle(msg, from) end
end
