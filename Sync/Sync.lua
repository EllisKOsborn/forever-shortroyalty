-- Sync: hash-then-fetch over the guild addon channel.
--
--   HI  GUILD    my account's characters {g = guid, u = updated, h = hash}
--   RQ  WHISPER  "please send me these profiles" { w = {guid, ...} }
--   PR  WHISPER  one profile { prof = Profile }
--   SQ  GUILD    once per session: { k = {[guid] = updated}, a = {guid...} } what I hold, who has the addon (a: v0.3.6)
--   SO  GUILD    "I have newer copies for <to>" { to = guid, g = {guid, ...} }
--                (sent after a random delay; others cancel theirs on seeing it)
--
-- Sending pauses in combat, in instances, during chat lockdown and when
-- sync is turned off; messages wait in a queue. Incoming messages received
-- while paused are buffered and handled later.
local _, SK = ...

local Sync = SK:NewModule("Sync")
local Compat = SK.Compat

Sync.HELLO_INTERVAL = 600      -- seconds between HI broadcasts
Sync.HELLO_DEBOUNCE = 30       -- after own data changes
Sync.QUERY_DELAY = 60          -- SQ this long after the first HI
Sync.OFFER_DELAY_MIN = 2
Sync.OFFER_DELAY_MAX = 8
Sync.MAX_WANT = 60             -- profiles per RQ / SO
Sync.MAX_BUFFER = 200          -- buffered incoming messages
Sync.SENDS_PER_FLUSH = 4
Sync.MAX_TRIES = 5
Sync.RATE_WINDOW = 60          -- incoming messages per sender are limited per window
Sync.RATE_MAX = 60             -- a full backfill (SO -> up to 60 PRs) still fits
Sync.FRESH_INTERVAL = 30        -- "Ask for latest": at most one request per target per 30 s
Sync.REBUILD_INTERVAL = 10      -- an RQ for our own character rebuilds it at most every 10 s
Sync.MAX_STRIKES = 3            -- undecodable/oversized messages before a sender is ignored for the session
Sync.MAX_RATE_KEYS = 200        -- forget idle senders in the rate table beyond this many
Sync.CHANNELS = { GUILD = true, WHISPER = true } -- profiles and everything else: only these
-- v0.17.0: the one exception. The officer's roll window message (LR,
-- Sync/RollSync.lua) goes to the raid (or party) and is handled at once,
-- inside instances too: a roll-out is only worth anything right now.
-- v0.18.3 (owner, 7 Dec: "Reserve should work inside the dungeon too"):
-- a player's own reserve (LP, one piece, Sync/ReserveSync.lua) goes the
-- same way, so the officer in the group has it inside the instance.
-- No other message type is accepted on these channels.
Sync.GROUP_CHANNELS = { RAID = true, PARTY = true }
Sync.GROUP_TYPES = { LR = true, LP = true }
Sync.PIECE_RATE_MAX = 1500     -- raw pieces per sender per window (a full backfill is ~1000)
-- Whispers to players who have logged off (v0.8.2). Each one made the game
-- print "No player named X is currently playing." in the chat.
Sync.WHISPER_HIDE = 30         -- hide that message this long after our last whisper to X
Sync.GONE_HOLD = 120           -- then don't whisper X for this long (the roster refresh period)
Sync.whisperedAt = {}          -- name key -> time our last whisper to them went out
Sync.goneAt = {}               -- name key -> time we learned they're offline

Sync.queue = {}
Sync.queued = {}               -- key -> queue item
Sync.buffer = {}
Sync.pendingOffers = {}        -- requester guid -> true while our SO waits
Sync.offerAcceptedAt = nil
Sync.stats = { sent = 0, received = 0, dropped = 0, accepted = 0, rejected = 0, limited = 0, blocked = 0 }
Sync.rate = {}                 -- sender -> { start, count }
Sync.rateKeys = 0
Sync.strikes = {}              -- sender -> bad messages this session
Sync.blocked = {}              -- sender -> true once MAX_STRIKES is reached
Sync.lastReject = nil
Sync.lastSender = nil          -- raw sender string of the last message (debug)
Sync.freshAt = {}              -- guid -> time of our last "Ask for latest"
Sync.lastRebuild = nil         -- time we last rebuilt our profile for an RQ

local LOCKDOWN = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.AddOnMessageLockdown or 11

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
function Sync:Enabled()
	return SK.DB and SK.DB.settings.sync
end

-- Returns paused, reason
function Sync:IsPaused()
	if not self:Enabled() then return true, "sync off" end
	if Compat.InCombat() then return true, "combat" end
	local inInstance, kind = Compat.InInstance()
	if inInstance then return true, "instance (" .. tostring(kind) .. ")" end
	if Compat.InChatLockdown() then return true, "chat lockdown" end
	if not SK.Identity.loaded then return true, "roster not loaded" end
	if not SK.DBM:Guild() then return true, "no guild" end
	return false
end

function Sync:CanSend()
	return Compat.CanSendAddonMessages()
end

local function myGUID() return Compat.PlayerGUID() end

---------------------------------------------------------------------------
-- Transport (replaced in tests)
---------------------------------------------------------------------------
-- Every wire is one complete addon message (Frames.lua), so it goes straight
-- to ChatThrottleLib, exactly as AceComm would send a single-part message
-- (same prefix, text and queue), but with Blizzard's result code: AceComm's
-- callback only passes "did it send", which made a whisper to someone who
-- had just logged off look like a failure (v0.4.2). Receiving stays on AceComm.
function Sync.transport(text, dist, target, prio, callback, arg)
	local CTL = _G.ChatThrottleLib
	if CTL and CTL.SendAddonMessage then
		CTL:SendAddonMessage(prio or "NORMAL", SK.PREFIX, text, dist, target, SK.PREFIX, function(a, didSend, code)
			if callback then callback(a, nil, nil, code == nil and didSend or code) end
		end, arg)
	else
		Sync:SendCommMessage(SK.PREFIX, text, dist, target, prio, callback, arg)
	end
end

---------------------------------------------------------------------------
-- Players who have logged off (v0.8.2)
---------------------------------------------------------------------------
-- Names compare without case or a realm suffix ("First Surname-Realm").
function Sync.NameKey(name)
	if type(name) ~= "string" or name == "" then return nil end
	return (name:gsub("%-.*$", "")):lower()
end

function Sync:IsGone(name, now)
	local key = self.NameKey(name)
	local t = key and self.goneAt[key]
	return t ~= nil and (now or Compat.Now()) - t < self.GONE_HOLD
end

-- X is offline: forget the whispers still waiting for them. Pieces already
-- handed to ChatThrottleLib can't be taken back; SystemFilter hides the
-- game's message for those.
function Sync:MarkGone(name, now)
	local key = self.NameKey(name)
	if not key then return 0 end
	self.goneAt[key] = now or Compat.Now()
	local dropped, keep = 0, {}
	for _, item in ipairs(self.queue) do
		if item.dist == "WHISPER" and self.NameKey(item.target) == key then
			dropped = dropped + 1
			if item.key then self.queued[item.key] = nil end
		else
			keep[#keep + 1] = item
		end
	end
	self.queue = keep
	self.stats.skippedOffline = (self.stats.skippedOffline or 0) + dropped
	return dropped
end

-- A message from X: they're online (again).
function Sync:MarkBack(name)
	local key = self.NameKey(name)
	if key then self.goneAt[key] = nil end
end

function Sync:NoteWhisper(name, now)
	local key = self.NameKey(name)
	if key then self.whisperedAt[key] = now or Compat.Now() end
end

-- CHAT_MSG_SYSTEM filter. Hides "No player named X is currently playing."
-- only when our addon whispered X in the last WHISPER_HIDE seconds, so a
-- whisper the player typed still gets its message. "X has gone offline."
-- is shown as usual; we just stop whispering X.
function Sync.SystemFilter(_, _, msg)
	local name = Compat.NotFoundName(msg)
	if name then
		local key = Sync.NameKey(name)
		local t = key and Sync.whisperedAt[key]
		local now = Compat.Now()
		if t and now - t <= Sync.WHISPER_HIDE then
			Sync:MarkGone(name, now)
			Sync.stats.hiddenNotFound = (Sync.stats.hiddenNotFound or 0) + 1
			return true
		end
		return false
	end
	local gone = Compat.WentOfflineName(msg)
	if gone then Sync:MarkGone(gone) end
	return false
end

---------------------------------------------------------------------------
-- Outgoing queue
---------------------------------------------------------------------------
function Sync:Enqueue(key, dist, target, prio, msg)
	if not self:CanSend() then return end
	msg.p, msg.s, msg.v = SK.PROTOCOL, myGUID(), SK.VERSION
	local existing = key and self.queued[key]
	if existing then
		existing.msg = msg
		return existing
	end
	local item = { key = key, dist = dist, target = target, prio = prio or "NORMAL", msg = msg, tries = 0 }
	self.queue[#self.queue + 1] = item
	if key then self.queued[key] = item end
	return item
end

local SUCCESS = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success or 0
local THROTTLE = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.AddonMessageThrottle or 3
local OFFLINE = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.TargetOffline or 12
Sync.SEND_FAIL_WARN = 5 -- tell the player after this many failures in a row
-- v0.9.3: results that don't count towards that warning. "GeneralError" is
-- the game's catch-all with no reason; a player's report (18 Nov, 71 of
-- them) couldn't say what failed. /sr debug now breaks failures down
-- (Sync.failures) so the next report can; until then, don't nag about it.
Sync.QUIET_FAILS = { GeneralError = true }
Sync.FAIL_KEYS = 20      -- kinds of failure remembered
Sync.FAIL_RECENT = 5     -- last failures remembered (newest first)
Sync.failures = {}       -- "WHISPER PR GeneralError" -> count
Sync.recentFails = {}    -- { { at, t, dist, target, reason } }

-- Remember one failed piece for /sr debug. Pure apart from the tables given.
function Sync.NoteFailure(failures, recent, item, reason, now)
	local t = item and item.msg and item.msg.t or "?"
	local dist = item and item.dist or "?"
	local key = dist .. " " .. tostring(t) .. " " .. tostring(reason)
	local n = 0
	for _ in pairs(failures) do n = n + 1 end
	if failures[key] or n < Sync.FAIL_KEYS then failures[key] = (failures[key] or 0) + 1 end
	table.insert(recent, 1, { at = now, t = t, dist = dist, target = item and item.target, reason = reason })
	while #recent > Sync.FAIL_RECENT do table.remove(recent) end
	return key
end

-- What happened to one sent chunk. AceComm calls us with
-- (item, sentBytes, totalBytes, didSend): ChatThrottleLib passes AceComm
-- "didSend" (true/false) and AceComm drops Blizzard's numeric result code.
-- Numbers are handled too, in case a library version passes the code.
--   "ok" | "lockdown" | "throttle" | "offline" | "failed", plus a reason for /sr debug
-- "offline": a whisper to someone who has logged off. Normal, not an error.
function Sync.SendOutcome(result, dist)
	if result == true or result == SUCCESS then return "ok" end
	if result == nil then return "ok" end -- older libraries: no information
	if result == LOCKDOWN then return "lockdown" end
	if result == THROTTLE then return "throttle" end
	if result == OFFLINE then return "offline" end
	if result == false then
		-- No reason given; chat lockdown is by far the likeliest cause, then
		-- (for whispers) the other player having logged off.
		if Compat.InChatLockdown() then return "lockdown" end
		if dist == "WHISPER" then return "offline" end
		return "failed", "not sent"
	end
	return "failed", SK.Compat.SendResultName(result)
end

local function onChunkSent(item, _, _, result)
	local outcome, reason = Sync.SendOutcome(result, item and item.dist)
	-- Pieces can wait a while in ChatThrottleLib: time the hide window from
	-- when each one really went out.
	if item and item.dist == "WHISPER" then Sync:NoteWhisper(item.target) end
	if outcome == "ok" then
		Sync.failStreak = 0
	elseif outcome == "offline" then
		Sync.stats.targetOffline = (Sync.stats.targetOffline or 0) + 1
		if item then Sync:MarkGone(item.target) end
	elseif outcome == "failed" then
		Sync.stats.sendErrors = (Sync.stats.sendErrors or 0) + 1
		Sync.lastSendError = reason
		Sync.NoteFailure(Sync.failures, Sync.recentFails, item, reason, Compat.Now())
		if not Sync.QUIET_FAILS[reason] then
			Sync.failStreak = (Sync.failStreak or 0) + 1
			if Sync.failStreak == Sync.SEND_FAIL_WARN then
				SK:Print("Sending to guildmates is failing (%s). Please send the /sr debug text.", reason)
			end
		end
	end
	if outcome == "lockdown" and not item.requeued then
		item.requeued = true
		item.tries = item.tries + 1
		if item.tries < Sync.MAX_TRIES then
			table.insert(Sync.queue, 1, item)
			if item.key then Sync.queued[item.key] = item end
		end
	end
end

function Sync:SendItem(item, now)
	local ok, text = pcall(SK.Codec.Encode, item.msg)
	if ok and #text > SK.Codec.MAX_ENCODED then
		-- Receivers would drop it anyway; say so instead of failing silently.
		SK:RecordError("send " .. tostring(item.msg.t), "message too large (" .. #text .. " bytes)")
	elseif ok then
		if item.dist == "WHISPER" then self:NoteWhisper(item.target, now) end
		-- Our own numbered pieces, each one complete addon message (Frames.lua).
		for _, wire in ipairs(SK.Frames.Split(text)) do
			self.transport(wire, item.dist, item.target, item.prio, onChunkSent, item)
		end
		self.stats.sent = self.stats.sent + 1
	else
		SK:Debug("encode failed: %s", tostring(text))
	end
end

-- v0.17.0: one small message straight to the raid or party, outside the
-- queue and the instance pause (Sync/RollSync.lua checks combat and chat
-- lockdown first). Returns true if handed to the game.
Sync.GROUP_MAX = 255 -- one piece (an addon message): nothing to reassemble
function Sync:SendGroup(dist, msg)
	if not self.GROUP_CHANNELS[dist] or not self.GROUP_TYPES[msg.t] then return false, "not allowed" end
	if not self:Enabled() then return false, "sync off" end
	if not self:CanSend() then return false, "can't send addon messages" end
	msg.p, msg.s, msg.v = SK.PROTOCOL, myGUID(), SK.VERSION
	local ok, text = pcall(SK.Codec.Encode, msg)
	if not ok then return false, "encode failed" end
	local wires = SK.Frames.Split(text)
	if #wires ~= 1 or #wires[1] > self.GROUP_MAX then return false, "too long" end
	local sent = pcall(self.transport, wires[1], dist, nil, "ALERT", function(_, _, _, result)
		local outcome = Sync.SendOutcome(result, dist)
		if outcome ~= "ok" then Sync.groupFailed = (Sync.groupFailed or 0) + 1 end
	end)
	if not sent then return false, "send failed" end
	self.stats.sent = self.stats.sent + 1
	return true
end

-- v0.19.14: a queued message goes out now instead of at the next tick
-- (raid changes, Sync/RaidSync.lua). While paused it stays in the queue.
function Sync:FlushNow(item)
	if self:IsPaused() or not self:CanSend() then return false end
	for i, x in ipairs(self.queue) do
		if x == item then
			table.remove(self.queue, i)
			if item.key then self.queued[item.key] = nil end
			item.requeued = false
			self:SendItem(item, Compat.Now())
			return true
		end
	end
	return false
end

function Sync:Flush()
	if #self.queue == 0 then return end
	if self:IsPaused() or not self:CanSend() then return end
	local n = 0
	local now = Compat.Now()
	while self.queue[1] and n < self.SENDS_PER_FLUSH do
		local item = table.remove(self.queue, 1)
		if item.key then self.queued[item.key] = nil end
		item.requeued = false
		if item.dist == "WHISPER" and self:IsGone(item.target, now) then
			-- Logged off: don't whisper them (the game would print "No player named …").
			self.stats.skippedOffline = (self.stats.skippedOffline or 0) + 1
		else
			self:SendItem(item, now)
		end
		n = n + 1
	end
end

---------------------------------------------------------------------------
-- Outgoing messages
---------------------------------------------------------------------------
function Sync:SendHello()
	local guild = SK.DBM:Guild()
	if not guild then return end
	local entries = {}
	for guid in pairs(SK.DB.account) do
		local p = guild.profiles[guid]
		if p and guild.members[guid] then
			entries[#entries + 1] = { g = guid, u = p.updated, h = p.hash }
		end
	end
	if #entries == 0 then return end
	self:Enqueue("HI", "GUILD", nil, "NORMAL", { t = "HI", c = entries })
end

function Sync:SendQuery()
	local guild = SK.DBM:Guild()
	if not guild then return end
	local k = {}
	for guid, p in pairs(guild.profiles) do
		if not SK.DB.account[guid] then k[guid] = p.updated end
	end
	self:Enqueue("SQ", "GUILD", nil, "NORMAL", { t = "SQ", k = k, a = Sync.KnownUsers() })
end

local function request(self, ownerGUID, wantList)
	if #wantList == 0 then return end
	local target = SK.Identity:WhisperTarget(ownerGUID)
	if not target then return end
	local key = "RQ:" .. ownerGUID
	local existing = self.queued[key]
	if existing then
		local seen = {}
		for _, g in ipairs(existing.msg.w) do seen[g] = true end
		for _, g in ipairs(wantList) do
			if not seen[g] and #existing.msg.w < self.MAX_WANT then existing.msg.w[#existing.msg.w + 1] = g end
		end
		return
	end
	local w = {}
	for i = 1, math.min(#wantList, self.MAX_WANT) do w[i] = wantList[i] end
	self:Enqueue(key, "WHISPER", target, "NORMAL", { t = "RQ", w = w })
end

-- The character to whisper for a fresh copy of `guid`: the character itself
-- when it is online with the addon, otherwise one of its linked alts that is.
function Sync:FreshSource(guid, now)
	local guild = SK.DBM:Guild()
	if not guild or not guid or SK.DB.account[guid] then return nil end
	now = now or Compat.Now()
	local function reachable(g)
		local m = guild.members[g]
		return m and not m.leftAt and SK.Identity.Status(m, false, now) == "addon"
	end
	if reachable(guid) then return guid end
	local groupOf = SK.Alts.Groups(guild.profiles, function(g) return SK.Identity:IsMember(g) end)
	local group = groupOf[guid]
	if group then
		for _, g in ipairs(group.members) do
			if g ~= guid and reachable(g) and not SK.DB.account[g] then return g end
		end
	end
	return nil
end

-- "Ask for latest": whisper an RQ for one character. Returns ok, reason
-- ("offline" = nobody to ask, "wait" = asked less than 30 s ago).
function Sync:RequestFresh(guid)
	local now = Compat.Now()
	local source = self:FreshSource(guid, now)
	if not source then return false, "offline" end
	local last = self.freshAt[guid]
	if last and now - last < self.FRESH_INTERVAL then return false, "wait" end
	self.freshAt[guid] = now
	request(self, source, { guid })
	return true
end

---------------------------------------------------------------------------
-- Handlers
---------------------------------------------------------------------------
local handlers = {}

-- Owner if the entry is the sender itself, or the stored owner copy lists
-- the sender as family.
local function isOwnerEntry(from, guid, stored)
	return SK.Merge.IsOwnerCopy(from, { guid = guid }, stored)
end

handlers.HI = function(self, msg, from)
	if type(msg.c) ~= "table" then return end
	local guild = SK.DBM:Guild()
	local want = {}
	for _, e in ipairs(msg.c) do
		if type(e) == "table" and type(e.g) == "string" and type(e.u) == "number"
			and SK.Identity:IsMember(e.g) and not SK.DB.account[e.g] then
			local m = guild.members[e.g]
			m.addon, m.addonSeen = msg.v or m.addon, Compat.Now()
			local stored = guild.profiles[e.g]
			local owner = isOwnerEntry(from, e.g, stored)
			if not stored then
				want[#want + 1] = e.g
			elseif stored.hash ~= e.h then
				if (owner and (stored.source ~= "owner" or e.u >= stored.updated)) or e.u > stored.updated then
					want[#want + 1] = e.g
				end
			end
		end
	end
	request(self, from, want)
end

-- Someone asked for the character we're logged in as: rebuild it first so
-- the answer is fresh (not in combat, at most once per REBUILD_INTERVAL).
function Sync:RefreshOwnFor(wanted)
	local me = myGUID()
	local asked = false
	for i = 1, math.min(#wanted, self.MAX_WANT) do
		if wanted[i] == me then asked = true end
	end
	if not asked or Compat.InCombat() then return false end
	local now = Compat.Now()
	if self.lastRebuild and now - self.lastRebuild < self.REBUILD_INTERVAL then return false end
	self.lastRebuild = now
	local ok, err = pcall(SK.Profile.BuildSelf, SK.Profile)
	if not ok then SK:RecordError("rebuild for RQ", err) end
	return ok
end

handlers.RQ = function(self, msg, from)
	if type(msg.w) ~= "table" then return end
	self:RefreshOwnFor(msg.w)
	local guild = SK.DBM:Guild()
	local target = SK.Identity:WhisperTarget(from)
	for i = 1, math.min(#msg.w, self.MAX_WANT) do
		local guid = msg.w[i]
		local p = type(guid) == "string" and guild.profiles[guid]
		if p and SK.Identity:IsMember(guid) then
			local copy = SK.CopyTable(p)
			copy.source, copy.received = nil, nil
			self:Enqueue("PR:" .. from .. ":" .. guid, "WHISPER", target, "BULK", { t = "PR", prof = copy })
		end
	end
end

handlers.PR = function(self, msg, from)
	local prof = msg.prof
	local ok, why = SK.Merge.Validate(prof)
	if not ok then
		self.lastReject = why
		self.stats.rejected = self.stats.rejected + 1
		return
	end
	local guild = SK.DBM:Guild()
	local stored = guild.profiles[prof.guid]
	if SK.DB.account[prof.guid] then return end
	-- Tell the UI an answer arrived, even when it changes nothing ("Ask for latest").
	SK:Fire("PROFILE_ANSWERED", prof.guid)
	local isOwner = SK.Merge.IsOwnerCopy(from, prof, stored)
	local accept, reason = SK.Merge.Decide(stored, prof, isOwner, Compat.Now(), SK.Identity:IsMember(prof.guid))
	if accept then
		prof.source = isOwner and "owner" or "relay"
		prof.received = Compat.Now()
		guild.profiles[prof.guid] = prof
		SK.Feed:Note(prof.guid, stored, prof, Compat.Now())
		self.stats.accepted = self.stats.accepted + 1
		SK:Fire("PROFILE_UPDATED", prof.guid)
	else
		self.stats.rejected = self.stats.rejected + 1
		self.lastReject = reason
	end
	SK:Debug("profile %s from %s: %s", tostring(prof.name), tostring(from), reason)
end

-- v0.3.6: who we know runs Short Royalty (heard from them, have their data,
-- or our own characters), passed on in SQ and SO so guildmates who were
-- never online together still learn it. A list of GUIDs, nothing else.
Sync.MAX_KNOWN = 200
function Sync.KnownUsers()
	local guild = SK.DBM:Guild()
	local out = {}
	if not guild then return out end
	for guid, m in pairs(guild.members) do
		if not m.leftAt and (SK.DB.account[guid] or m.addon or m.oldAddon or guild.profiles[guid]) then
			out[#out + 1] = guid
		end
	end
	table.sort(out)
	while #out > Sync.MAX_KNOWN do table.remove(out) end
	return out
end

-- Mark relayed users. Only fills a gap (a direct sighting always wins) and
-- never sets a version: a relayed claim can't change "newest version" notices.
-- Returns how many were new to us.
function Sync.NoteKnownUsers(list)
	if type(list) ~= "table" then return 0 end
	local guild = SK.DBM:Guild()
	if not guild then return 0 end
	local now, added = Compat.Now(), 0
	for i, guid in ipairs(list) do
		if i > Sync.MAX_KNOWN then break end
		local m = type(guid) == "string" and guild.members[guid]
		if m and not m.leftAt and not SK.DB.account[guid] then
			if not SK.Identity.HasAddon(guid, m, guild.profiles[guid]) then added = added + 1 end
			m.addonRelay = now
		end
	end
	return added
end

handlers.SQ = function(self, msg, from)
	if type(msg.k) ~= "table" then return end
	Sync.NoteKnownUsers(msg.a)
	local guild = SK.DBM:Guild()
	local offer = {}
	for guid, p in pairs(guild.profiles) do
		if guid ~= from and SK.Identity:IsMember(guid) then
			local theirs = msg.k[guid]
			if type(theirs) ~= "number" or (p.updated or 0) > theirs then
				offer[#offer + 1] = guid
				if #offer >= self.MAX_WANT then break end
			end
		end
	end
	-- v0.3.6: a sender that sends `a` understands an SO that only carries
	-- `a` (who has the addon), so offer that even with no profiles to offer.
	local theyKnow = {}
	for _, g in ipairs(type(msg.a) == "table" and msg.a or {}) do theyKnow[g] = true end
	local news = false
	if type(msg.a) == "table" then
		for _, g in ipairs(Sync.KnownUsers()) do
			if g ~= from and not theyKnow[g] then news = true; break end
		end
	end
	if #offer == 0 and not news then return end
	self.pendingOffers[from] = true
	local delay = self.OFFER_DELAY_MIN + math.random() * (self.OFFER_DELAY_MAX - self.OFFER_DELAY_MIN)
	SK.After(delay, function()
		if not self.pendingOffers[from] then return end -- someone else offered first
		self.pendingOffers[from] = nil
		self:Enqueue("SO:" .. from, "GUILD", nil, "NORMAL", { t = "SO", to = from, g = offer, a = Sync.KnownUsers() })
	end)
end

handlers.SO = function(self, msg, from)
	Sync.NoteKnownUsers(msg.a) -- everyone hearing an offer learns who has the addon
	if type(msg.to) ~= "string" or type(msg.g) ~= "table" then return end
	if msg.to ~= myGUID() then
		self.pendingOffers[msg.to] = nil
		return
	end
	if #msg.g == 0 then return end -- only "who has the addon" (v0.3.6)
	local now = Compat.Now()
	if self.offerAcceptedAt and now - self.offerAcceptedAt < 300 then return end
	self.offerAcceptedAt = now
	local want = {}
	for _, g in ipairs(msg.g) do
		if type(g) == "string" and SK.Identity:IsMember(g) and not SK.DB.account[g] then want[#want + 1] = g end
	end
	request(self, from, want)
end

Sync.handlers = handlers

---------------------------------------------------------------------------
-- Incoming
---------------------------------------------------------------------------
local versionWarned = false

-- Only real release versions ("0.2.0", "v1.0.1-beta") are compared; test
-- builds named after a commit hash are ignored.
local function versionNewer(a, b)
	if not tostring(a):match("^v?%d+%.%d+") or not tostring(b):match("^v?%d+%.%d+") then return false end
	local function parts(v)
		local out = {}
		for n in tostring(v):gmatch("%d+") do out[#out + 1] = tonumber(n) end
		return out
	end
	local pa, pb = parts(a), parts(b)
	if #pa == 0 or #pb == 0 then return false end
	for i = 1, math.max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then return x > y end
	end
	return false
end
Sync.versionNewer = versionNewer

-- A sender whose messages can't be decoded (or are far too big) costs us
-- CPU each time; after MAX_STRIKES they are ignored until the next /reload.
function Sync:Strike(sender, why)
	local n = (self.strikes[sender] or 0) + 1
	self.strikes[sender] = n
	if n >= self.MAX_STRIKES and not self.blocked[sender] then
		self.blocked[sender] = true
		SK:Debug("ignoring %s for this session (%s)", tostring(sender), tostring(why))
	end
end

function Sync:Handle(text, dist, sender)
	-- Cheap checks first: nothing is decompressed for strangers, for other
	-- channels (party, raid, custom) or for a sender already ignored.
	if not (self.CHANNELS[dist] or self.GROUP_CHANNELS[dist]) or self.blocked[sender] or not SK.Identity:KnownSender(sender) then
		self.stats.dropped = self.stats.dropped + 1
		if self.blocked[sender] then self.stats.blocked = self.stats.blocked + 1 end
		return
	end
	-- No guild data to merge into (the game said "no guild" for a moment):
	-- drop instead of failing in a handler.
	if not SK.DBM:Guild() then
		self.stats.dropped = self.stats.dropped + 1
		self.lastReject = "no guild"
		return
	end
	local msg, bad = SK.Codec.Decode(text)
	if not msg or type(msg.t) ~= "string" then
		self.stats.dropped = self.stats.dropped + 1
		self.lastReject = bad or "no type"
		self:Strike(sender, bad)
		return
	end
	if type(msg.p) ~= "number" or msg.p > SK.PROTOCOL then
		self.stats.dropped = self.stats.dropped + 1
		return
	end
	if self.GROUP_CHANNELS[dist] and not self.GROUP_TYPES[msg.t] then
		self.stats.dropped = self.stats.dropped + 1
		self.lastReject = "not allowed on " .. dist
		return
	end
	if not SK.Merge.IsVersion(msg.v) then msg.v = nil end
	local from, why = SK.Identity:SenderGUID(sender, type(msg.s) == "string" and msg.s or nil, dist)
	if not from then
		self.stats.dropped = self.stats.dropped + 1
		self.lastReject = why
		SK:Debug("dropped %s from %s: %s", msg.t, tostring(sender), tostring(why))
		return
	end
	if from == myGUID() or SK.DB.account[from] then return end -- our own echo
	if not versionWarned and msg.v and SK.VERSION ~= "dev" and versionNewer(msg.v, SK.VERSION) then
		versionWarned = true
		SK:Print("A guildmate has Short Royalty %s (you have %s). Please update.", msg.v, SK.VERSION)
	end
	SK.Identity:NoteSender(from, sender)
	-- Any message proves the sender runs the addon (status dots, version column).
	local m = SK.Identity:Member(from)
	if m and msg.v then
		m.addon, m.addonSeen = msg.v, Compat.Now()
	end
	local h = handlers[msg.t]
	if h then h(self, msg, from, dist) end
end

-- At most RATE_MAX whole messages (or PIECE_RATE_MAX raw pieces, with
-- `pieces`) per sender per RATE_WINDOW seconds, checked
-- before any decoding. Returns false when the message should be dropped.
function Sync:AllowFrom(sender, now, pieces)
	local key = (pieces and "#" or "") .. tostring(sender)
	local max = pieces and self.PIECE_RATE_MAX or self.RATE_MAX
	local r = self.rate[key]
	if not r or now - r.start >= self.RATE_WINDOW then
		if not r then
			self.rateKeys = self.rateKeys + 1
			if self.rateKeys > self.MAX_RATE_KEYS then
				-- Forget senders whose window has ended.
				self.rateKeys = 0
				for k, x in pairs(self.rate) do
					if now - x.start >= self.RATE_WINDOW then self.rate[k] = nil else self.rateKeys = self.rateKeys + 1 end
				end
				self.rateKeys = self.rateKeys + 1
			end
		end
		r = { start = now, count = 0 }
		self.rate[key] = r
	end
	r.count = r.count + 1
	if r.count > max then
		if r.count == max + 1 then SK:Debug("rate limit: dropping messages from %s", key) end
		return false
	end
	return true
end

Sync.assembler = nil -- SK.Frames assembler, created on first use

function Sync:OnCommReceived(prefix, wire, dist, sender)
	if prefix ~= SK.PREFIX or not self:Enabled() then return end
	local now = Compat.Now()
	self.lastSender = sender
	self:MarkBack(sender)
	-- Strangers, other channels and ignored senders are dropped before any
	-- piece is stored (the same checks Handle makes before decoding).
	if not (self.CHANNELS[dist] or self.GROUP_CHANNELS[dist]) or self.blocked[sender] or not SK.Identity:KnownSender(sender) then
		self.stats.dropped = self.stats.dropped + 1
		if self.blocked[sender] then self.stats.blocked = self.stats.blocked + 1 end
		return
	end
	if not self:AllowFrom(sender, now, true) then
		self.stats.limited = self.stats.limited + 1
		return
	end
	self.assembler = self.assembler or SK.Frames.NewAssembler()
	local text, why = SK.Frames.Add(self.assembler, sender, wire, now)
	if not text then
		if why == "old protocol" then
			self.stats.dropped = self.stats.dropped + 1
			self.lastReject = "sent by an older Short Royalty (before v0.3.3): they need to update"
			-- It still proves they run Short Royalty (our prefix), just an old
			-- one: note it so the Overview and Roster don't count them as
			-- "doesn't have it" (v0.3.6). Exact roster names only.
			local guid = SK.Identity:ResolveSender(sender)
			local m = guid and SK.Identity:Member(guid)
			if m then m.oldAddon = now end
		elseif why == "bad frame" then
			self.stats.dropped = self.stats.dropped + 1
			self.lastReject = why
		end
		return -- or just a piece of a message still arriving
	end
	self.stats.received = self.stats.received + 1
	if not self:AllowFrom(sender, now) then
		self.stats.limited = self.stats.limited + 1
		return
	end
	if self.GROUP_CHANNELS[dist] then
		-- v0.17.0 roll window: now or never (never buffered, never paused).
		local ok, err = pcall(self.Handle, self, text, dist, sender)
		if not ok then SK:RecordError("sync message", err) end
		return
	end
	if self:IsPaused() then
		if #self.buffer >= self.MAX_BUFFER then table.remove(self.buffer, 1) end
		self.buffer[#self.buffer + 1] = { text, dist, sender }
		return
	end
	local ok, err = pcall(self.Handle, self, text, dist, sender)
	if not ok then SK:RecordError("sync message", err) end
end

function Sync:DrainBuffer()
	if #self.buffer == 0 or self:IsPaused() then return end
	local batch = self.buffer
	self.buffer = {}
	for _, m in ipairs(batch) do
		local ok, err = pcall(self.Handle, self, m[1], m[2], m[3])
		if not ok then SK:RecordError("sync message", err) end
	end
end

---------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------
function Sync:Start()
	if self.started then return end
	self.started = true
	local delay = 10 + math.random() * 10
	SK.After(delay, function()
		self:SendHello()
		SK.After(self.QUERY_DELAY, function() self:SendQuery() end)
	end)
	SK.NewTicker(self.HELLO_INTERVAL, function() self:SendHello() end)
end

function Sync:OnLogin()
	local AceComm = LibStub("AceComm-3.0")
	AceComm:Embed(self)
	self:RegisterComm(SK.PREFIX, "OnCommReceived")
	self.chatFilter = Compat.AddChatFilter("CHAT_MSG_SYSTEM", Sync.SystemFilter)

	local canSend, why = self:CanSend()
	if not canSend then
		SK:Print("This account can't send addon messages (%s). You'll see your own characters, " ..
			"but guildmates won't receive your data and sync will be limited.", tostring(why))
	end

	SK:On("SELF_UPDATED", function()
		if SK.Identity.loaded then self:Start() end
		SK:Debounce("hello", self.HELLO_DEBOUNCE, function() self:SendHello() end)
	end)
	SK:On("ROSTER_UPDATED", function()
		self:DrainBuffer()
		if SK.Profile:Own() then self:Start() end
	end)
	SK.NewTicker(2, function()
		self:DrainBuffer()
		self:Flush()
	end)
end
