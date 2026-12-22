-- SavedVariables (ShortRoyaltyDB, account-wide): schema, defaults, pruning.
local _, SK = ...

local DBM = SK:NewModule("DBM")

DBM.PRUNE_AFTER = 30 * 24 * 3600 -- delete members who left more than 30 days ago

local DEFAULTS = {
	schema = SK.SCHEMA,
	settings = {
		sync = true,
		debug = false,
		minimap = { hide = false, minimapPos = 210 },
		window = { point = "CENTER", x = 0, y = 0, scale = 1, tall = 0, width = "normal" }, -- tall (v0.13.0), width (v0.15.0)
		share = { gear = true, recipes = true, words = true }, -- privacy toggles (A7; words v0.7.0)
		groupAlts = true,                         -- Roster: alts under their main
		main = nil,                               -- guid of the player's main
		roster = { raid = nil, attFilter = "all", maxLevelOnly = true }, -- Raid filter (v0.1.2)
		craftTooltips = true,                     -- "Crafted by" lines on item tooltips (v0.2)
		feed = true,                              -- record guild milestones for the Overview (v0.2.2)
		reduceMotion = false,                     -- turn off UI animation (v0.2.3 design refresh)
		profNudges = true,                        -- "open your Tailoring window" reminders (v0.3)
		profView = "board",                       -- Professions tab view: board, recipes, cooldowns
		charModel = true,                         -- Character tab: gear on a 3D model (v0.4.3)
		welcomed = false,                         -- first-load welcome line shown (v0.3.1)
		seen = {},                                -- tabs looked at, for "Getting started" (v0.3.1)
		onboarding = { hidden = false },          -- "Getting started" card hidden by the player (v0.3.1)
		accent = "gold",                          -- v0.6.0 accent colour: gold, pink or class (v0.18.0: gold by default)
		font = "hanken",                          -- body font: hanken, inter or narrow (after a reload; v0.18.0: hanken)
		settingsView = "general",                 -- v0.6.0 Settings page tab: general or advanced
		wordsView = "daily",                      -- v0.7.0 Short Words page tab: daily or free
		wordsBoard = "today",                     -- v0.7.0 Short Words leaderboard: today or all
		wordsColourBlind = false,                 -- v0.7.1 Short Words orange/blue/grey colours
		flightWords = true,                       -- v0.7.2 offer Short Words on flight paths
		raidsView = "upcoming",                   -- v0.8.0 Raids page tab: upcoming, new or attendance
		attView = "players",                      -- Attendance: players (v0.19.0), raids or totals
		attDays = 30,                             -- v0.8.0 Attendance totals period (0 = all)
		newRaid = {},                             -- v0.14.0 the Calendar's New raid form { minutes, keys }
		lootView = "reserves",                    -- v0.9.0 Loot page tab: reserves, points, history, night, rules
		lootPoints = "mine",                      -- v0.9.0 Points tab: mine or all
		lootHistory = "all",                      -- v0.9.0 History tab: all, mine, hand or (v0.17.0) loot
		lootWindow = nil,                         -- v0.18.12 the loot window's position { point, relPoint, x, y }
		lootWindowOpen = nil,                     -- v0.18.13 true = open it again after a reload/login
		lootTimer = 10,                           -- v0.17.0 Loot night roll timer, seconds
		lootMaster = true,                        -- v0.18.10 loot master tools (Alt-click, popup entry, rules, trade timers, epic line)
		lootAnnounce = true,                      -- v0.18.10 "Looted to my bags: [epic]" in raid chat (master looter)
		rollBar = true,                           -- v0.17.0 show the roll window when an officer starts a roll-out
		lootChatDirect = true,                    -- v0.17.0 send roll lines to raid chat on the button press (else typed in)
		planner = { role = "A" },                 -- v0.13.0 roster planner: role chip, status, needs, signups
	},
	officer = {},   -- [guid] = true: /sr officer turned the officer tools on for this character (v0.8.0)
	raidRole = {},  -- [guid] = "TANK" | "HEALER" | "DPS", the role picked for raid sign-ups (v0.8.0)
	lootNight = {}, -- [raid id] = the loot officer's night: kills, drops, rolls, wins (v0.9.0, local)
	bonusWaiting = {}, -- [raid id] = true: reserves locked here before the start, bonus still to add (v0.19.0, local)
	rankMoves = {}, -- [guid] = { to, from, at }: a rank change started here that takes another press (v0.19.0, local)
	rankSeen = {},  -- [guid] = "promote" | "demote": rank changes the notice already showed here (v0.19.0, local)
	tradeSeen = {},   -- [itemID] = when the trade timers last saw it while you were master looter in a raid (v0.18.10, local)
	tradeHidden = {}, -- [row key] = when its x was pressed on the trade timers (v0.18.10, local)
	own = {},             -- [guid] = full profile of our own characters (never sent)
	cooldownSpells = {},  -- [guid] = { [recipeID] = true } recipes with cooldowns
	account = {},  -- [guid] = true for characters seen on this account
	charGuild = {}, -- v0.18.19 [guid] = guild key the character was last seen in, false = confirmed in no guild
	seenGuids = {}, -- [name] = { guid, first, logins, changedFrom } (GUID stability check for /sr debug)
	feed = {},      -- recent milestones, newest first, max 50 (local only, never sent)
	favourites = { recipes = {}, crafters = {} }, -- starred recipes and crafters (v0.3, local only)
	reagents = { build = nil, list = {} },        -- recipe reagents read from the game (v0.3, local only)
	-- v0.5.6: shopping, unlocked and vendorBuy (Shopping list, Profit) were
	-- removed with those features; saved copies are left alone, unused.
	trainer = {},      -- [recipeID] = { at = skill needed, cost, seen } from trainers you opened (v0.5.0, local)
	recipeSource = {}, -- [recipeID] = { text, reason } the game's "where from" for unlearned recipes (v0.5.0, local)
	colourCheck = { build = nil, match = 0, differ = 0, examples = {} }, -- our skill-up colours vs the window's (v0.4.4, local)
	scanKeep = {},  -- [guid] = { [skillLine] = { scanned, rank, recipes } } scans of professions missing from the last read (v0.4.2, local)
	scanRank = {},  -- [guid] = { [skillLine] = skill when the recipes were last scanned } (nudges, local)
	nudgedAt = nil, -- last "open your profession window" chat reminder
	words = { chars = {}, free = {} }, -- Short Words games and results (v0.7.0); results shared via the profile
	guilds = {},
}

local function migrate(db)
	-- schema 1 is the first version; future migrations go here, e.g.
	-- if db.schema < 2 then ... db.schema = 2 end
	db.rosterProgress = nil -- v0.14.2: the planner's "+" gains were removed (owner)
	-- v0.16.0: "away every weekday" can't be set any more, so clear ours
	-- (it would otherwise stay on with no way to turn it off).
	if type(db.away) == "table" and type(db.away.w) == "table" and next(db.away.w) then
		db.away.w = {}
		db.away.u = time()
	end
	-- v0.18.0 redesign: the new look's defaults (gold, Hanken Grotesk) once,
	-- for everyone still on the old defaults (pink, Inter). Pink and Inter
	-- stay in Settings for anyone who wants them back.
	local s = db.settings
	if type(s) == "table" and not s.look18 then
		if s.accent == "pink" then s.accent = "gold" end
		if s.font == "inter" then s.font = "hanken" end
		s.look18 = true
	end
	-- v0.19.0: Attendance opens on the new Players view once.
	if type(s) == "table" and not s.attPlayers then
		s.attView = nil
		s.attPlayers = true
	end
	db.schema = SK.SCHEMA
end

-- Separate from OnInit so tests can call it with a fresh table.
function DBM:Load(saved)
	saved = type(saved) == "table" and saved or {}
	if saved.schema and saved.schema > SK.SCHEMA then
		SK:Print("Your saved data is from a newer version of Short Royalty. Please update the addon.")
	end
	SK.ApplyDefaults(saved, DEFAULTS)
	migrate(saved)
	SK.DB = saved
	return saved
end

function DBM:OnInit()
	ShortRoyaltyDB = self:Load(ShortRoyaltyDB)
end

function DBM.GuildKey(guildName, realm)
	if not guildName then return nil end
	if realm and realm ~= "" then return guildName .. "-" .. realm end
	return guildName
end

-- A guild rename (e.g. "Sweaty Pumpers" -> "Short Royalty", 7 Nov 2026)
-- changes the key that guild data is stored under. When the roster arrives
-- under a key we have no data for yet, adopt the old bucket whose current
-- members are mostly in this roster, so nobody's data starts from empty.
-- Pure apart from SK.DB; tested. Returns the old key if it moved one.
function DBM.AdoptRenamedGuild(newKey, rosterGUIDs)
	local guilds = SK.DB.guilds
	local existing = guilds[newKey]
	if existing and next(existing.members or {}) then return nil end
	local inRoster, rosterSize = {}, 0
	for _, guid in ipairs(rosterGUIDs) do
		inRoster[guid] = true
		rosterSize = rosterSize + 1
	end
	if rosterSize == 0 then return nil end
	local bestKey, bestShared = nil, 0
	for key, g in pairs(guilds) do
		if key ~= newKey then
			local active, shared = 0, 0
			for guid, m in pairs(g.members or {}) do
				if not m.leftAt then
					active = active + 1
					if inRoster[guid] then shared = shared + 1 end
				end
			end
			-- Most of the old guild is here, and it's not a tiny coincidence.
			if active > 0 and shared >= active * 0.5 and shared >= math.min(3, rosterSize)
				and shared > bestShared then
				bestKey, bestShared = key, shared
			end
		end
	end
	if not bestKey then return nil end
	local g = guilds[bestKey]
	g.renamedFrom = bestKey
	guilds[newKey] = g
	guilds[bestKey] = nil
	return bestKey
end

-- Guild bucket, created on demand.
function DBM:Guild(key)
	key = key or SK.guildKey
	if not key then return nil end
	local g = SK.DB.guilds[key]
	if not g then
		g = { members = {}, profiles = {}, recipeUniverse = {} }

		SK.DB.guilds[key] = g
	end
	return g
end

-- v0.18.19 (owner: kicked players shouldn't keep seeing everything).
-- Once the addon is sure a character of ours has left a guild, that guild's
-- saved data is deleted from this computer, unless another character on
-- this account is still known to be in it. Only works for people who run
-- this version; a copy of the file kept elsewhere can't be reached.

-- Is another character on this account (not `me`) still known to be in
-- guild `key`? Known = last seen in it, or never checked since v0.18.19 and
-- still in that guild's saved roster (kept, to be safe). Pure; tested.
function DBM.OthersIn(g, key, account, charGuild, me)
	local members = g.members or {}
	for guid in pairs(account) do
		if guid ~= me then
			local at = charGuild[guid]
			if at == key then return true end
			local m = members[guid]
			if at == nil and m and not m.leftAt then return true end
		end
	end
	return false
end

-- Guild keys to forget now that `me` is confirmed in charGuild[me] (a key
-- or false). A guild counts only if `me` was in its saved roster, and never
-- one that is really the current guild under another key (half or more of
-- its other members are in `roster`, { [guid] = true }, as in
-- AdoptRenamedGuild). Pure; tested.
function DBM.LeftGuilds(guilds, account, charGuild, me, roster)
	local out, now = {}, charGuild[me]
	if now == nil then return out end
	for key, g in pairs(guilds) do
		if key ~= now and g.members and g.members[me] and not DBM.OthersIn(g, key, account, charGuild, me) then
			-- The same test as AdoptRenamedGuild, leaving `me` out.
			local active, shared, size = 0, 0, 0
			for guid in pairs(roster or {}) do
				if guid ~= me then size = size + 1 end
			end
			for guid, m in pairs(g.members) do
				if guid ~= me and not m.leftAt then
					active = active + 1
					if roster and roster[guid] then shared = shared + 1 end
				end
			end
			local same = active > 0 and shared >= active * 0.5 and shared >= math.min(3, size)
			if not same then out[#out + 1] = key end
		end
	end
	table.sort(out)
	return out
end

-- A guild key's readable name ("Short Royalty-Realm" -> "Short Royalty").
function DBM.GuildLabel(key)
	return (tostring(key):match("^(.-)%-") or tostring(key))
end

-- Records where `me` is (a guild key, or false) and deletes the guilds it
-- left. With no guild left at all, the guild-wide things kept outside the
-- guild buckets go too (milestones, loot nights, loot rules, trade timers,
-- guildmates' Short Words colours). Returns the keys deleted.
function DBM:Forget(me, where, roster)
	local db = SK.DB
	if not db or not me then return {} end
	db.charGuild = db.charGuild or {}
	db.charGuild[me] = where
	local gone = DBM.LeftGuilds(db.guilds, db.account, db.charGuild, me, roster)
	for _, key in ipairs(gone) do
		db.guilds[key] = nil
		SK:Print(("You're no longer in %s, so its guild data was removed from this computer."):format(DBM.GuildLabel(key)))
	end
	if #gone > 0 and where == false and not next(db.guilds) then
		db.feed, db.lootNight, db.lootRules, db.bonusWaiting = {}, {}, nil, {}
		db.tradeSeen, db.tradeHidden = {}, {}
		db.rankMoves, db.rankSeen = {}, {}
		if type(db.words) == "table" then db.words.witness, db.words.guildDays = nil, nil end
	end
	if #gone > 0 then SK:Fire("GUILD_DATA_FORGOTTEN", gone) end
	return gone
end

-- Called after a full roster read. `present` = { [guid] = true }.
-- Members missing from the roster get leftAt; after 30 days they and
-- their profiles are deleted. Rejoining clears leftAt.
function DBM.ApplyRosterPresence(guild, present, now)
	local removed = 0
	for guid, m in pairs(guild.members) do
		if present[guid] then
			m.leftAt = nil
		else
			m.leftAt = m.leftAt or now
			if now - m.leftAt > DBM.PRUNE_AFTER then
				guild.members[guid] = nil
				guild.profiles[guid] = nil
				removed = removed + 1
			end
		end
	end
	-- Profiles for characters we never saw in the roster are dropped too.
	for guid in pairs(guild.profiles) do
		if not guild.members[guid] then
			guild.profiles[guid] = nil
			removed = removed + 1
		end
	end
	return removed
end
