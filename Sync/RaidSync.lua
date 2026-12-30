-- Raid sync (v0.8.0): sharing the raid board (Core/RaidBoard.lua) over the
-- guild addon channel, on top of Sync's queue, pause rules and limits.
--
--   RB  GUILD  raids and sign-ups { e = {event...}, su = {signup...},
--              pk = {In/Bench choice...} (v0.10.0; older versions ignore pk),
--              gs = {group and mark...} (v0.11.0; older versions ignore gs),
--              as = {boss assignment block...} (v0.11.0) }
--              sent right after a change (v0.19.14), and in answer to RD
--   RD  GUILD  "the raids I hold" { d = { [id] = fingerprint } }, once per
--              session after login. Anyone holding a raid that differs
--              answers with an RB after a random 2-8 s delay; anyone missing
--              one of the listed raids sends its own RD the same way.
--
-- Nobody sends what someone else has just sent: `heard` remembers the
-- newest copy of each raid and sign-up seen on the channel this session.
-- Older versions ignore both message types.
local _, SK = ...

local RS = SK:NewModule("RaidSync")
local Compat = SK.Compat
local Board = SK.RaidBoard

RS.DIGEST_DELAY = 75       -- RD this long after login (after Sync's SQ)
RS.ANSWER_MIN, RS.ANSWER_MAX = 2, 8
-- v0.19.14 (owner, 30 Dec: moves in the groups "need to update quicker"):
-- our own change goes out CHANGE_DELAY after it (long enough to take in the
-- rest of a swap or an Auto-fill), then at most one RB per SEND_GAP with
-- everything since. Before, it waited for 3 quiet seconds, and every
-- further move started that wait again. The gap keeps us at 30 messages a
-- minute: other games drop a sender's messages beyond Sync.RATE_MAX (60),
-- and the game itself lets an addon send about one a second.
RS.CHANGE_DELAY = 0.3
RS.SEND_GAP = 2
RS.SHOW_DELAY = 0.2        -- redraw this long after someone else's change
RS.MAX_ITEMS = 120         -- raids + sign-ups per RB
RS.MAX_DIGEST = 150        -- raids per RD (v0.16.2: was 60; a player can hold Board.MAX_STORED 150)
RS.DIGEST_AGAIN = 300      -- an RD in answer to someone else's, at most every 5 minutes
-- v0.18.36 (owner, 14 Dec: a player still saw an officer's group change
-- an hour later; "yes add them obviously"): a change goes out once, so a
-- game that missed it (loading screen, a lost message) only caught up at
-- its next login. Now an RD every RECHECK_EVERY, and after combat or an
-- instance ends when the last one is RECHECK_GAP old.
RS.RECHECK_EVERY = 900
RS.RECHECK_GAP = 300
RS.RECHECK_WAIT = 5        -- after combat / a loading screen, before checking

RS.heard = {}              -- item key -> newest `u` seen on the channel
RS.pending = {}            -- item keys waiting to be sent as an answer
RS.mine = {}               -- item keys we changed ourselves, waiting to be sent
RS.resting = false         -- true for SEND_GAP after sending our own changes
RS.stats = { sentRB = 0, sentRD = 0, gotRB = 0, gotRD = 0, accepted = 0, rejected = 0, rechecks = 0, prunedLeft = 0 }
RS.lastReject = nil
RS.digestAt = nil

local function eventKey(id) return "E:" .. id end
local function signupKey(id, guid) return "S:" .. id .. "|" .. guid end

-- The stored item for a key, as it goes on the wire, or nil.
local function wireItem(board, key)
	local id = key:match("^E:(.+)$")
	if id then
		local e = board.events[id]
		return e and "e", e and { id = e.id, by = e.by, c = e.c, raid = e.raid, rs = e.rs, at = e.at, u = e.u, x = e.x, eb = e.eb,
			sr = e.sr, g = e.g, tt = e.tt, ru = Board.CopyRuns(e.ru), vo = e.vo, ns = e.ns, mv = e.mv,
			lk = Board.CopyRuns(e.lk) }
	end
	local aid, akey = key:match("^A:(.+)|(.+)$")
	if aid then
		local b = board.assign and board.assign[aid] and board.assign[aid][akey]
		return b and "as", b and { e = aid, k = akey, name = b.name, o = b.o, lines = SK.RaidAssign.CopyLines(b.lines),
			u = b.u, by = b.by, x = b.x }
	end
	local gid, gguid = key:match("^G:(.+)|(.+)$")
	if gid then
		local s = board.slots and board.slots[gid] and board.slots[gid][gguid]
		return s and "gs", s and { e = gid, g = gguid, n = s.n, m = s.m, u = s.u, by = s.by }
	end
	local pid, pguid = key:match("^P:(.+)|(.+)$")
	if pid then
		local p = board.places and board.places[pid] and board.places[pid][pguid]
		return p and "pk", p and { e = pid, g = pguid, v = p.v, u = p.u, by = p.by }
	end
	local sid, guid = key:match("^S:(.+)|(.+)$")
	local su = sid and board.signups[sid] and board.signups[sid][guid]
	return su and "su", su and { e = sid, g = guid, s = su.s, r = su.r, u = su.u, b = su.b, w = su.w, f = su.f }
end

-- Every key of one raid (the raid first, then its sign-ups).
local function raidKeys(board, id)
	local keys = { eventKey(id) }
	for guid in pairs(board.signups[id] or {}) do keys[#keys + 1] = signupKey(id, guid) end
	for guid in pairs(board.places and board.places[id] or {}) do keys[#keys + 1] = "P:" .. id .. "|" .. guid end
	for _, sid in ipairs(SK.RaidGroups.SlotIds(board, id)) do
		for guid in pairs(board.slots[sid]) do keys[#keys + 1] = "G:" .. sid .. "|" .. guid end
	end
	for k in pairs(board.assign and board.assign[id] or {}) do keys[#keys + 1] = "A:" .. id .. "|" .. k end
	return keys
end
RS.raidKeys = raidKeys

-- Mark keys to send. delay = nil: our own change (right away);
-- "answer": a random 2-8 s so only one of many answers goes out.
function RS:Queue(keys, delay)
	local list = delay == "answer" and self.pending or self.mine
	for _, k in ipairs(keys or {}) do list[k] = true end
	if delay == "answer" then
		SK.After(RS.ANSWER_MIN + math.random() * (RS.ANSWER_MAX - RS.ANSWER_MIN), function() self:SendPending() end)
	else
		SK:Soon("raidsync", RS.CHANGE_DELAY, function() self:SendMine() end)
	end
end

-- Our own changes, unless some went out less than SEND_GAP ago (they go
-- together when it's over) or sync is paused (OnLogin's ticker sends them
-- when it isn't, as they are by then).
function RS:SendMine()
	if self.resting or not next(self.mine) or SK.Sync:IsPaused() then return end
	self.resting = true
	SK.After(RS.SEND_GAP, function()
		self.resting = false
		self:SendMine()
	end)
	self:SendPending(true)
end

-- Send what's waiting and newer than anything heard: our own changes, and
-- the answers unless mineOnly. Returns messages queued.
function RS:SendPending(mineOnly)
	local board = Board:Get()
	if not board then return 0 end
	local keys = {}
	for k in pairs(self.mine) do keys[#keys + 1] = k end
	self.mine = {}
	if not mineOnly then
		for k in pairs(self.pending) do keys[#keys + 1] = k end
		self.pending = {}
	end
	table.sort(keys) -- raids ("E:") before sign-ups ("S:")
	local msg, count, sentMsgs = { t = "RB", e = {}, su = {}, pk = {}, gs = {}, as = {} }, 0, 0
	local function flush()
		if count == 0 then return end
		sentMsgs = sentMsgs + 1
		self.stats.sentRB = self.stats.sentRB + 1
		local item = SK.Sync:Enqueue("RB:" .. tostring(Compat.Now()) .. ":" .. sentMsgs .. ":" .. math.random(1e6), "GUILD", nil,
			"NORMAL", msg)
		if mineOnly and item then SK.Sync:FlushNow(item) end
		msg, count = { t = "RB", e = {}, su = {}, pk = {}, gs = {}, as = {} }, 0
	end
	for _, k in ipairs(keys) do
		local kind, item = wireItem(board, k)
		if item and (self.heard[k] or -1) < item.u then
			table.insert(msg[kind], item)
			self.heard[k] = item.u
			count = count + 1
			if count >= RS.MAX_ITEMS then flush() end
		end
	end
	flush()
	return sentMsgs
end

function RS:SendDigest()
	local board = Board:Get()
	if not board then return end
	Board.Prune(board, Compat.Now())
	-- v0.18.36: players no longer in the guild (only once the roster is read).
	if SK.Identity.loaded then
		local gone = Board.PruneLeft(board, SK.DBM:Guild())
		self.stats.prunedLeft = self.stats.prunedLeft + gone
		if gone > 0 then SK:Soon("raidsui", RS.SHOW_DELAY, function() SK:Fire("RAIDS_UPDATED") end) end
	end
	local d, n = {}, 0
	for id, h in pairs(Board.Digest(board)) do
		n = n + 1
		if n > RS.MAX_DIGEST then break end
		d[id] = h
	end
	self.digestAt = Compat.Now()
	self.stats.sentRD = self.stats.sentRD + 1
	SK.Sync:Enqueue("RD", "GUILD", nil, "NORMAL", { t = "RD", d = d })
end

---------------------------------------------------------------------------
-- Receiving
---------------------------------------------------------------------------
-- v0.18.37: one chat line when a raid my character answered Signed up or
-- Tentative moves to another time (Board.MovedNotice).
function RS:TellMoved(board, ev, oldAt, now)
	local me = Compat.PlayerGUID()
	local text = me and Board.MovedNotice(ev, oldAt, Board.SignupOf(board, ev.id, me), now)
	if text then SK:Print("%s", text) end
end

function RS:HandleRB(msg, from)
	local board = Board:Get()
	if not board then return end
	self.stats.gotRB = self.stats.gotRB + 1
	local now = Compat.Now()
	local guild = SK.DBM:Guild()
	local isLead = function(g) return Board.CanLead(g, guild) end
	local isMember = function(g) return SK.Identity:IsMember(g) end
	local changed, ours = false, {}
	local function note(key, u, mine)
		if type(u) == "number" and (self.heard[key] or -1) < u then self.heard[key] = u end
		-- We hold something newer than what was just sent: answer with it.
		if mine and type(u) == "number" and mine.u > u then ours[#ours + 1] = key end
	end
	local n = 0
	for _, e in ipairs(type(msg.e) == "table" and msg.e or {}) do
		n = n + 1
		if n > RS.MAX_ITEMS then break end
		local before = type(e) == "table" and type(e.id) == "string" and board.events[e.id] or nil
		local beforeAt = before and before.at
		local ok, why = Board.MergeEvent(board, e, now, isLead, isMember)
		-- v0.18.37: a raid I'm signed up for moved: say so in chat.
		if ok and beforeAt then self:TellMoved(board, board.events[e.id], beforeAt, now) end
		if ok then changed = true; self.stats.accepted = self.stats.accepted + 1
		elseif why ~= "not newer" then self.stats.rejected = self.stats.rejected + 1; self.lastReject = why end
		if type(e) == "table" and type(e.id) == "string" and (ok or why == "not newer") then
			local have = board.events[e.id]
			if have and have.u == e.u and ((have.ru and e.ru == nil) or (have.vo and e.vo == nil) or (have.ns and e.ns == nil)
				or (have.mv and e.mv == nil) or (have.lk and e.lk == nil)) then
				-- v0.18.16: an older version's copy without the runs: answer
				-- with ours, even though the times are equal (v0.18.21: or
				-- without the voluntary mark; v0.18.23: or reserves off;
				-- v0.18.37: or the "moved from" time; v0.19.15: or the locks).
				self.heard[eventKey(e.id)] = nil
				ours[#ours + 1] = eventKey(e.id)
			else
				note(eventKey(e.id), e.u, have)
			end
		end
	end
	for _, s in ipairs(type(msg.su) == "table" and msg.su or {}) do
		n = n + 1
		if n > RS.MAX_ITEMS then break end
		local ok, why = Board.MergeSignup(board, s, now, isMember, isLead)
		if ok then changed = true; self.stats.accepted = self.stats.accepted + 1
		elseif why ~= "not newer" then self.stats.rejected = self.stats.rejected + 1; self.lastReject = why end
		if type(s) == "table" and type(s.e) == "string" and type(s.g) == "string" and (ok or why == "not newer") then
			note(signupKey(s.e, s.g), s.u, board.signups[s.e] and board.signups[s.e][s.g])
		end
	end
	for _, p in ipairs(type(msg.pk) == "table" and msg.pk or {}) do
		n = n + 1
		if n > RS.MAX_ITEMS then break end
		local ok, why = Board.MergePlace(board, p, now, isMember, isLead)
		if ok then changed = true; self.stats.accepted = self.stats.accepted + 1
		elseif why ~= "not newer" then self.stats.rejected = self.stats.rejected + 1; self.lastReject = why end
		if type(p) == "table" and type(p.e) == "string" and type(p.g) == "string" and (ok or why == "not newer") then
			note("P:" .. p.e .. "|" .. p.g, p.u, board.places[p.e] and board.places[p.e][p.g])
		end
	end
	for _, s in ipairs(type(msg.gs) == "table" and msg.gs or {}) do
		n = n + 1
		if n > RS.MAX_ITEMS then break end
		local ok, why = SK.RaidGroups.MergeSlot(board, s, now, isMember, isLead)
		if ok then changed = true; self.stats.accepted = self.stats.accepted + 1
		elseif why ~= "not newer" then self.stats.rejected = self.stats.rejected + 1; self.lastReject = why end
		if type(s) == "table" and type(s.e) == "string" and type(s.g) == "string" and (ok or why == "not newer") then
			note("G:" .. s.e .. "|" .. s.g, s.u, board.slots[s.e] and board.slots[s.e][s.g])
		end
	end
	for _, b in ipairs(type(msg.as) == "table" and msg.as or {}) do
		n = n + 1
		if n > RS.MAX_ITEMS then break end
		local ok, why = SK.RaidAssign.MergeBlock(board, b, now, isLead, isMember)
		if ok then changed = true; self.stats.accepted = self.stats.accepted + 1
		elseif why ~= "not newer" then self.stats.rejected = self.stats.rejected + 1; self.lastReject = why end
		if type(b) == "table" and type(b.e) == "string" and type(b.k) == "string" and (ok or why == "not newer") then
			note("A:" .. b.e .. "|" .. b.k, b.u, board.assign[b.e] and board.assign[b.e][b.k])
		end
	end
	if #ours > 0 then self:Queue(ours, "answer") end
	if changed then
		SK:Soon("raidsui", RS.SHOW_DELAY, function() SK:Fire("RAIDS_UPDATED") end)
	end
	SK:Debug("raids from %s: %s", tostring(from), changed and "changed" or "nothing new")
end

function RS:HandleRD(msg, from)
	local board = Board:Get()
	if not board or type(msg.d) ~= "table" then return end
	self.stats.gotRD = self.stats.gotRD + 1
	local mine = Board.Digest(board)
	local send, lacking, n = {}, {}, 0
	for id, h in pairs(mine) do
		-- They differ, or lack it (a cancelled raid they never had can stay that way).
		if msg.d[id] ~= h and (msg.d[id] ~= nil or not board.events[id].x) then
			for _, k in ipairs(raidKeys(board, id)) do send[#send + 1] = k end
		end
	end
	for id, h in pairs(msg.d) do
		n = n + 1
		if n > RS.MAX_DIGEST then break end
		if type(id) == "string" and #id <= 80 and type(h) == "string" and not mine[id] then lacking[#lacking + 1] = id end
	end
	-- The asker hears our copies; heard makes sure they go out only once.
	for _, k in ipairs(send) do self.heard[k] = nil end
	if #send > 0 then self:Queue(send, "answer") end
	if #lacking > 0 and (not self.digestAt or Compat.Now() - self.digestAt >= RS.DIGEST_AGAIN) then
		self.digestAt = Compat.Now()
		SK.After(RS.ANSWER_MIN + math.random() * (RS.ANSWER_MAX - RS.ANSWER_MIN), function()
			for _, id in ipairs(lacking) do
				if not board.events[id] then return self:SendDigest() end
			end
		end)
	end
	SK:Debug("raid digest from %s: %d to send, %d missing here", tostring(from), #send, #lacking)
end

SK.Sync.handlers.RB = function(_, msg, from, dist)
	if dist == "GUILD" then RS:HandleRB(msg, from) end
end
SK.Sync.handlers.RD = function(_, msg, from, dist)
	if dist == "GUILD" then RS:HandleRD(msg, from) end
end

-- v0.18.36: an RD unless one went out less than `gap` ago, or sync is
-- paused (in combat or an instance: the next check catches up). Returns
-- true when sent.
function RS:Recheck(gap)
	if SK.Sync:IsPaused() then return false end
	if self.digestAt and Compat.Now() - self.digestAt < (gap or RS.RECHECK_GAP) then return false end
	self.stats.rechecks = self.stats.rechecks + 1
	self:SendDigest()
	return true
end

function RS:OnLogin()
	SK.After(RS.DIGEST_DELAY + math.random() * 15, function() self:SendDigest() end)
	-- A little under RECHECK_EVERY, so the gap check never skips a tick.
	SK.NewTicker(RS.RECHECK_EVERY, function() RS:Recheck() end)
	SK.NewTicker(RS.SEND_GAP, function() RS:SendMine() end) -- v0.19.14: made while sync was paused
end

local function recheckSoon()
	-- Not before the login RD has gone out.
	if not RS.digestAt then return end
	SK:Debounce("raidrecheck", RS.RECHECK_WAIT, function() RS:Recheck() end)
end
SK:RegisterEvent("PLAYER_REGEN_ENABLED", recheckSoon)
SK:RegisterEvent("PLAYER_ENTERING_WORLD", recheckSoon)
