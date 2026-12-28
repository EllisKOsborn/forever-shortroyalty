-- GuildLog (v0.19.9): when each member joined the guild, for attendance
-- (officers, 28 Dec: someone who joined a week ago "has super low
-- attendance because attendance is counted on all raids").
--
-- The game's own guild log (Blizzard_Communities/GuildInfo.lua) lists the
-- newest events with how long ago they were, to the hour. Every join we see
-- is kept as `joinedAt` on the member (guild.members, local, never sent), so
-- it stays known after the log has moved on. Someone without a date joined
-- before the log starts: for them every raid counts, as before.
-- Only officers' and raid leaders' games ask for it.
local _, SK = ...

local GL = SK:NewModule("GuildLog")
local Compat = SK.Compat

GL.ASK_EVERY = 1800            -- seconds between asking the game for the log
GL.SAME_JOIN = 2 * 3600        -- the same join, read again an hour later
GL.SAME_JOIN_OLD = 10 * 86400  -- "1 month 2 days ago" is only roughly a date
GL.events, GL.joins, GL.known = 0, 0, 0 -- the last read, for /sr debug

function GL:Ask()
	self.askedAt = Compat.Now()
	return Compat.AskGuildLog()
end

function GL:Read()
	local guild = SK.DBM:Guild()
	if not guild then return end
	local now = Compat.Now()
	local joins, events = Compat.GuildJoins(now)
	local latest = {}
	for _, j in ipairs(joins) do
		local guid = SK.Identity:ResolveSender(j.name)
		if guid and (not latest[guid] or j.at > latest[guid].at) then latest[guid] = j end
	end
	local changed = false
	for guid, j in pairs(latest) do
		local m = guild.members[guid]
		-- Only a later join (they left and came back) replaces a date we have.
		if m and (not m.joinedAt or j.at - m.joinedAt > (j.rough and GL.SAME_JOIN_OLD or GL.SAME_JOIN)) then
			m.joinedAt, changed = j.at, true
		end
	end
	self.events, self.joins, self.known = events, #joins, 0
	for _, m in pairs(guild.members) do if m.joinedAt and not m.leftAt then self.known = self.known + 1 end end
	if changed then SK:Fire("ATTENDANCE_UPDATED") end
end

function GL:OnLogin()
	SK:RegisterEvent("GUILD_EVENT_LOG_UPDATE", function()
		SK:Debounce("guildlog", 1, function() GL:Read() end)
	end)
	-- The roster is read every two minutes; the names in the log need it.
	SK:On("ROSTER_UPDATED", function()
		if self.askedAt and Compat.Now() - self.askedAt < GL.ASK_EVERY then return end
		if SK.RaidBoard.IsLeadSelf() then self:Ask() end
	end)
end
