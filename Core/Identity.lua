-- Identity: who is in the guild, and which character sent a message.
--
-- Forever has no realms and uses two-part names (first name + surname), so
-- characters are keyed by player GUID. The exact `sender` format in
-- CHAT_MSG_ADDON is not documented for Forever, so a sender is matched
-- against the roster in several forms (exact, without "-Realm", lower case).
local _, SK = ...

local Identity = SK:NewModule("Identity")
local Compat = SK.Compat

Identity.loaded = false      -- true after the first complete roster read
Identity.byKey = {}          -- normalised name -> guid (or false if ambiguous)
Identity.lastSender = {}     -- guid -> sender string exactly as received (for whispers)
Identity.byFirst = {}        -- first word of each member's name -> true (loose-match candidates)
Identity.confirmed = {}      -- sender string -> guid, loose matches seen on the GUILD channel
Identity.rosterSource = "none"
Identity.rosterSample = nil  -- first raw roster name, for /sr debug

local function normalise(name)
	if type(name) ~= "string" then return nil end
	return (name:gsub("%s+$", ""):gsub("^%s+", "")):lower()
end

-- All the keys a name may be looked up by.
local function keysFor(name)
	local keys = {}
	local n = normalise(name)
	if not n then return keys end
	keys[#keys + 1] = n
	local base = n:match("^(.-)%-[^%-]+$")
	if base and base ~= "" then keys[#keys + 1] = base end
	return keys
end
Identity.keysFor = keysFor

-- Weaker check used when the exact formats differ (e.g. sender "Bob-Ruleset"
-- vs roster "Bob Smith"): the first word of both names must match.
local function firstWord(name)
	local n = normalise(name)
	return n and n:match("^([^%s%-]+)")
end

function Identity:Rebuild(entries)
	local byKey, byFirst = {}, {}
	for _, e in ipairs(entries) do
		local w = firstWord(e.name)
		if w then byFirst[w] = true end
		for _, k in ipairs(keysFor(e.name)) do
			if byKey[k] == nil then
				byKey[k] = e.guid
			elseif byKey[k] ~= e.guid then
				byKey[k] = false -- two members share this short form: ambiguous
			end
		end
	end
	self.byKey = byKey
	self.byFirst = byFirst
end

-- Returns the GUID of a guild member for a sender name, or nil.
function Identity:ResolveSender(sender)
	for _, k in ipairs(keysFor(sender)) do
		local guid = self.byKey[k]
		if guid then return guid end
	end
	return nil
end

function Identity:LooseMatch(guid, sender)
	local m = self:Member(guid)
	if not m then return false end
	local a, b = firstWord(m.name), firstWord(sender)
	return a ~= nil and a == b
end

-- Could this sender be a guild member at all? Cheap, checked before a
-- message is decoded so strangers can't make us decompress anything.
function Identity:KnownSender(sender)
	if self:ResolveSender(sender) then return true end
	local w = firstWord(sender)
	return w ~= nil and self.byFirst[w] == true
end

-- Resolve a message's sender to a member GUID. `claimed` is the GUID the
-- message says it is from; it is only trusted if the name agrees.
--
-- An exact roster match is safe on any channel: the game sets `sender`.
-- A loose (first word) match is weaker, because first names aren't unique:
-- a stranger called "Bob Jones" could whisper us claiming to be our "Bob
-- Smith". Only guild members can send on the GUILD channel, so a loose
-- match is accepted there and remembered; a whisper is accepted only from a
-- sender already confirmed that way this session.
function Identity:SenderGUID(sender, claimed, dist)
	local guid = self:ResolveSender(sender)
	if guid then
		if claimed and claimed ~= guid then return nil, "guid mismatch" end
		return guid
	end
	if not (claimed and self:IsMember(claimed) and self:LooseMatch(claimed, sender)) then
		return nil, "unknown sender"
	end
	local seen = self.confirmed[sender]
	if seen and seen ~= claimed then return nil, "guid mismatch" end
	if dist == "GUILD" then
		self.confirmed[sender] = claimed
		return claimed
	end
	if seen == claimed then return claimed end
	return nil, "unconfirmed sender"
end

Identity.ADDON_FRESH = 25 * 60 -- a HI arrives every 10 min; allow two misses

-- "addon" = online with Short Royalty, "online" = online without it, "offline".
function Identity.Status(m, isSelf, now)
	if not m or not m.online then return "offline" end
	if isSelf or (m.addonSeen and now - m.addonSeen < Identity.ADDON_FRESH) then return "addon" end
	return "online"
end

-- Has this member ever run Short Royalty? One of our own characters, a
-- version we heard from them (HI), or a profile of theirs (from them or
-- relayed by someone else) means yes. Trial accounts can't send, so they
-- read as "no" even with the addon installed.
function Identity.HasAddon(guid, m, profile)
	if SK.DB.account[guid] then return true end
	if m and (m.addon or m.oldAddon or m.addonRelay) then return true end
	return profile ~= nil
end

-- Is this member in the guild's alt rank (v0.4.0)? Any rank whose name has
-- the word "alt" or "alts" ("Alt", "Alts", "Alt rank"), any case. Ranks come
-- from Blizzard's roster, so they're the same for everyone.
function Identity.IsAltRank(m)
	if not m or type(m.rank) ~= "string" then return false end
	for w in m.rank:lower():gsub("[%p%c]", " "):gmatch("%S+") do
		if w == "alt" or w == "alts" then return true end
	end
	return false
end

function Identity:IsMember(guid)
	local g = SK.DBM:Guild()
	local m = g and guid and g.members[guid]
	return m ~= nil and m.leftAt == nil
end

function Identity:Member(guid)
	local g = SK.DBM:Guild()
	return g and g.members[guid]
end

-- Name to whisper a member: the last sender string we saw from them works
-- best; otherwise the roster name.
function Identity:WhisperTarget(guid)
	if self.lastSender[guid] then return self.lastSender[guid] end
	local m = self:Member(guid)
	return m and m.name
end

function Identity:NoteSender(guid, sender)
	if guid and sender then self.lastSender[guid] = sender end
end

---------------------------------------------------------------------------
-- Roster reading
---------------------------------------------------------------------------
-- The game can say "no guild" for a moment (loading screens, just after
-- login). Dropping the guild then broke incoming messages (v0.4.1 report:
-- "attempt to index local 'guild'"), so only believe it once it has said so
-- for NO_GUILD_AFTER seconds.
Identity.NO_GUILD_AFTER = 15
function Identity:UpdateGuildKey()
	local guildName, _, _, realm = Compat.GuildInfo()
	if guildName then
		SK.guildKey = SK.DBM.GuildKey(guildName, realm)
		SK.guildName = guildName
		self.noGuildSince = nil
	elseif not Compat.IsInGuild() then
		local now = Compat.Now()
		if not SK.guildKey then
			self.noGuildSince = nil
		elseif not self.noGuildSince then
			self.noGuildSince = now
			SK.After(Identity.NO_GUILD_AFTER + 1, function() Identity:UpdateGuildKey() end)
		elseif now - self.noGuildSince >= Identity.NO_GUILD_AFTER then
			SK.guildKey, SK.guildName, self.noGuildSince = nil, nil, nil
			self:CheckLeft() -- v0.18.19: left while online? make sure, then forget
		end
	end
	return SK.guildKey
end

-- Merge a roster read into the saved member list. Pure enough to test.
function Identity:ApplyRoster(entries, complete, now)
	local guild = SK.DBM:Guild()
	if not guild then return end
	local present = {}
	for _, e in ipairs(entries) do
		present[e.guid] = true
		local m = guild.members[e.guid]
		if not m then
			m = {}
			guild.members[e.guid] = m
		end
		m.name, m.class, m.level = e.name, e.class or m.class, e.level or m.level
		m.rank, m.rankIndex = e.rank or m.rank, e.rankIndex or m.rankIndex
		m.online = e.online
		m.note = e.note
		m.officerNote = e.officerNote -- only present when the game lets us read it
		if e.online then
			m.lastSeen = now
		elseif e.lastOnlineHours then
			local seen = now - e.lastOnlineHours * 3600
			if not m.lastSeen or seen > m.lastSeen then m.lastSeen = seen end
		end
	end
	self:Rebuild(entries)

	-- Only mark people as "left" when the read looks complete and sane
	-- (a half-loaded roster must never start the 30-day prune clock).
	local previous = SK.Count(guild.members)
	if complete and #entries > 0 and #entries >= previous * 0.5 then
		SK.DBM.ApplyRosterPresence(guild, present, now)
		self.loaded = true
	elseif #entries > 0 then
		self.loaded = true
	end
	SK:Fire("ROSTER_UPDATED")
end

function Identity:ReadRoster()
	if not self:UpdateGuildKey() then return end
	local entries, complete, source = Compat.ReadRoster()
	self.rosterSource = source
	self.rosterSample = entries[1] and entries[1].name or nil
	if #entries == 0 then return end
	local guids = {}
	for i, e in ipairs(entries) do guids[i] = e.guid end
	local oldKey = SK.DBM.AdoptRenamedGuild(SK.guildKey, guids)
	if oldKey then
		SK:Debug("guild renamed: kept data from %q", oldKey)
		self.renamedFrom = oldKey
	end
	self:ApplyRoster(entries, complete, Compat.Now())
	-- v0.18.19: we're in this guild's roster, so forget a guild we left.
	local me, inRoster = Compat.PlayerGUID(), {}
	for _, e in ipairs(entries) do inRoster[e.guid] = true end
	if me and inRoster[me] and SK.DB.charGuild[me] ~= SK.guildKey then SK.DBM:Forget(me, SK.guildKey, inRoster) end
	SK:Debug("roster: %d members (%s, complete=%s)", #entries, source, tostring(complete))
end

-- Live-client check: is a character's GUID the same every login? Pure; tested.
function Identity.NoteLogin(seen, name, guid, now)
	if not name or not guid then return nil end
	local e = seen[name]
	if not e then
		e = { guid = guid, first = now, logins = 0 }
		seen[name] = e
	elseif e.guid ~= guid then
		e.changedFrom, e.guid, e.logins = e.guid, guid, 0
	end
	e.logins = e.logins + 1
	return e
end

-- The logged-in character's name as used for that check.
function Identity.LoginKey()
	local name, realm = Compat.PlayerFullName()
	if not name then return nil end
	return (realm and realm ~= "") and (name .. "-" .. realm) or name
end

-- v0.18.19: is this character really in no guild? The game can say "no
-- guild" for a while (loading screens, just after login), so only when every
-- check for LEFT_AFTER seconds says so; then the guild's data is forgotten
-- (DBM:Forget). One chain of checks at a time.
Identity.LEFT_AFTER = 120
Identity.LEFT_EVERY = 30
Identity.LEFT_FIRST = 20 -- after login
function Identity:CheckLeft()
	if self.leftChecking then return end
	local me = Compat.PlayerGUID()
	if not me or not SK.DB then return end
	if Compat.GuildInfo() or Compat.IsInGuild() then self.leftSince = nil return end
	local now = Compat.Now()
	if not self.leftSince then
		self.leftSince = now
	elseif now - self.leftSince >= Identity.LEFT_AFTER then
		self.leftSince = nil
		if SK.DB.charGuild[me] ~= false or next(SK.DB.guilds) then
			SK.guildKey, SK.guildName = nil, nil
			SK.DBM:Forget(me, false)
		end
		return
	end
	self.leftChecking = true
	SK.After(Identity.LEFT_EVERY, function()
		Identity.leftChecking = nil
		Identity:CheckLeft()
	end)
end

function Identity:OnLogin()
	Identity.NoteLogin(SK.DB.seenGuids, Identity.LoginKey(), Compat.PlayerGUID(), Compat.Now())
	SK:RegisterEvent("GUILD_ROSTER_UPDATE", function()
		SK:Debounce("roster", 2, function() Identity:ReadRoster() end)
	end)
	SK.After(Identity.LEFT_FIRST, function() Identity:CheckLeft() end)
	SK:RegisterEvent("PLAYER_GUILD_UPDATE", function()
		Identity:UpdateGuildKey()
		Identity:CheckLeft()
		Compat.RequestRoster()
	end)
	Compat.RequestRoster()
	-- The roster is server-throttled; refresh it every 2 minutes.
	SK.NewTicker(120, function() Compat.RequestRoster() end)
end
