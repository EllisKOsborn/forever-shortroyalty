-- Slash commands: /sr (also /shortroyalty and /sk)
--   /sk            open or close the window
--   /sr debug      show what the addon sees on this client (copyable)
--   /sr log        the debug report plus the recent log
--   /sr scan       rescan your character now
--   /sr sync       announce your data and ask for missing profiles
--   /sr reset      put the window back in the middle of the screen
--   /sk help       list commands
local _, SK = ...

local Commands = SK:NewModule("Commands")
local Compat = SK.Compat

local function yesno(v)
	if v == nil then return "n/a" end
	return v and "yes" or "no"
end

local function safe(fn, ...)
	local ok, a, b, c, d = pcall(fn, ...)
	if not ok then return "error: " .. tostring(a) end
	return a, b, c, d
end

-- Facts we need before building v0.3 Professions (docs/prompts/next-v0.3-professions.md, Step 1).
local function reagentLine(label, recipeID)
	if not recipeID then return label .. ": no recipe to test (open a profession window first)" end
	local s, why = Compat.RecipeSchematic(recipeID)
	if not s then return string.format("%s: recipe %d: no reagents (%s)", label, recipeID, tostring(why)) end
	local parts = {}
	for _, r in ipairs(s.reagents) do
		local id = r.itemID or r.currencyID
		local nm = r.itemID and Compat.ItemName(r.itemID) or nil
		parts[#parts + 1] = string.format("%sx %s%s%s", tostring(r.qty), r.currencyID and "currency " or "",
			tostring(id), nm and (" " .. nm) or "")
		if #parts >= 8 then break end
	end
	return string.format("%s: recipe %d %q makes %s (x%s-%s), %d reagent slots: %s", label, recipeID,
		tostring(s.name), tostring(s.output), tostring(s.min), tostring(s.max), #s.reagents,
		#parts > 0 and table.concat(parts, ", ") or "none")
end

function Commands.ProfessionProbes()
	local L = {}
	local function add(fmt, ...) L[#L + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end
	local Prof = SK.Professions
	local ls = Prof.lastScan
	local showL, showU = Compat.RecipeFilters()
	add("Profession window open now: %s   Filters: show learned=%s, show unlearned=%s",
		yesno(Prof.windowOpen and true or false), yesno(showL), yesno(showU))
	if ls then
		add("Last scan: %s, %d learned of %d listed (unlearned listed: %s)", tostring(ls.name), ls.learned,
			ls.total, ls.total > ls.learned and "YES" or "no")
		local cats = {}
		for id, c in pairs(ls.cats or {}) do cats[#cats + 1] = { id = id, c = c } end
		table.sort(cats, function(a, b) return a.id < b.id end)
		add("Recipe categories in that window: %d", #cats)
		for i, e in ipairs(cats) do
			if i > 40 then add("  ... %d more", #cats - 40) break end
			local name, parent = Compat.CategoryInfo(e.id)
			local parentName = parent and Compat.CategoryInfo(parent)
			add("  category %s %q%s: %d listed, %d learned, e.g. %s", tostring(e.id), tostring(name),
				parentName and (" in " .. string.format("%q", parentName)) or "", e.c.total, e.c.learned,
				table.concat(e.c.names, "; "))
		end
	else
		add("Last scan: none this session. Open a profession window, then /sr debug again.")
	end
	-- A learned recipe: from this session's scan, or from your saved recipes.
	local learned = ls and ls.sampleLearned
	if not learned then
		local own = SK.Profile:Own()
		for _, list in pairs(own and own.recipes or {}) do
			learned = next(list)
			if learned then break end
		end
	end
	add(reagentLine("Reagents, a recipe you know", learned))
	add(reagentLine("Reagents, a recipe you don't know", ls and ls.sampleUnlearned))
	add("Specialisations (spell known? / client's name for that ID):")
	local profs = {}
	for skillLine in pairs(SK.Data.SPECIALISATIONS) do profs[#profs + 1] = skillLine end
	table.sort(profs)
	for _, skillLine in ipairs(profs) do
		for _, spec in ipairs(SK.Data.SPECIALISATIONS[skillLine]) do
			local known, how = Compat.IsSpellKnown(spec.spell)
			add("  %s %d (%s): known=%s via %s, client name=%q", SK.Data.ProfessionShort(skillLine), spec.spell,
				spec.name, yesno(known), tostring(how), tostring(safe(Compat.SpellName, spec.spell)))
		end
	end
	return L
end

-- Everything someone helping you needs to know, as plain lines.
-- v0.9.3: "Failed sends by kind" lines for /sr debug. Pure; tested.
-- failures: { ["WHISPER PR GeneralError"] = n }, recent: newest first.
function Commands.FailureLines(failures, recent, now)
	local keys = {}
	for k in pairs(failures or {}) do keys[#keys + 1] = k end
	if #keys == 0 then return {} end
	table.sort(keys, function(a, b)
		if failures[a] ~= failures[b] then return failures[a] > failures[b] end
		return a < b
	end)
	local parts = {}
	for _, k in ipairs(keys) do parts[#parts + 1] = k .. " x" .. failures[k] end
	local out = { "Failed sends by kind (channel, message, reason): " .. table.concat(parts, ", ") }
	for _, f in ipairs(recent or {}) do
		out[#out + 1] = string.format("  %ds ago: %s %s to %s (%s)", math.max(0, math.floor((now or 0) - (f.at or 0))),
			tostring(f.dist), tostring(f.t), f.target and ('"' .. tostring(f.target) .. '"') or "everyone", tostring(f.reason))
	end
	return out
end

function Commands.BuildReport()
	local L = {}
	local function add(fmt, ...) L[#L + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end

	local b = Compat.BuildInfo()
	add("== Short Royalty %s ==", SK.VERSION)
	add("Client: %s build %s (%s), interface %s", tostring(b.version), tostring(b.build), tostring(b.date), tostring(b.interface))
	add("Time: server %s, local %s", tostring(Compat.Now()), date and date("%Y-%m-%d %H:%M") or "?")

	add("")
	add("== Live-client checks (please send this part) ==")
	add("Interface number: %s (ShortRoyalty.toc says 16001)", tostring(b.interface))
	local seenName = SK.Identity.LoginKey()
	local seen = seenName and SK.DB.seenGuids[seenName]
	if not seen then
		add("GUID stable between logins: not known yet (first login seen)")
	elseif seen.changedFrom then
		add("GUID stable between logins: NO, %s changed from %s to %s", seenName, seen.changedFrom, seen.guid)
	else
		add("GUID stable between logins: yes so far (%d logins as %s)", seen.logins, seenName)
	end
	add("Addon message sender format: %q   Roster name sample: %q", tostring(SK.Sync.lastSender),
		tostring(SK.Identity.rosterSample))
	local lastScan = SK.Professions.lastScan
	if lastScan then
		add("Profession window lists unlearned recipes: %s (%s: %d learned, %d listed)",
			lastScan.total > lastScan.learned and "yes" or "no (or all learned)", tostring(lastScan.name),
			lastScan.learned, lastScan.total)
	else
		add("Profession window lists unlearned recipes: open a profession window, then run /sr debug again")
	end
	local calPresent, calEvents = Compat.CalendarStatus()
	add("Calendar: C_Calendar present=%s, guild events listed=%s, AddEvent present=%s (open the calendar once; 0 is normal before that)",
		yesno(calPresent), tostring(calEvents), yesno(Compat.has("C_Calendar", "AddEvent")))
	add("Display font (Michroma) loaded: %s   Body font: %s   Reduce motion: %s",
		SK.Theme and string.format("%s (%d texts ok, %d failed; font object %s)", SK.Theme.displayFailed and
			"NO, some use the game font" or "yes (or window not opened yet)", SK.Theme.displayStats.ok,
			SK.Theme.displayStats.failed, _G.ShortRoyaltyDisplay13 and "present" or "missing") or "n/a",
		SK.Theme and tostring(SK.Theme.BodyFont()) or "n/a", yesno(SK.DB.settings.reduceMotion))
	add("Recent Lua errors caught: %d (details at the end)", #SK.errors)
	add("%s", Commands.SlashLine())
	for _, line in ipairs(Commands.CutLines()) do add("%s", line) end

	add("")
	add("== Profession checks for v0.3 (please send this part too) ==")
	for _, line in ipairs(Commands.ProfessionProbes()) do add("%s", line) end

	add("")
	add("== Player ==")
	local name, realm = Compat.PlayerFullName()
	add("GUID: %s", tostring(Compat.PlayerGUID()))
	add("UnitFullName: name=%q realm=%q", tostring(name), tostring(realm))
	local basics = Compat.PlayerBasics()
	add("Class %s, race %s, level %s, faction %s", tostring(basics.class), tostring(basics.race),
		tostring(basics.level), tostring(basics.faction))
	add("Trial: IsTrialAccount=%s IsVeteranTrialAccount=%s GameLimitedMode=%s",
		yesno(IsTrialAccount and IsTrialAccount()), yesno(IsVeteranTrialAccount and IsVeteranTrialAccount()),
		yesno(GameLimitedMode_IsActive and GameLimitedMode_IsActive()))
	local canSend, why = Compat.CanSendAddonMessages()
	add("Can send addon messages: %s %s   (Blizzard's 'restricted' flag: %s, ignored)", yesno(canSend),
		why and ("(" .. why .. ")") or "", yesno(Compat.AddonChatFlag()))
	add("Send errors: %d   last: %s   Whispers to players who had logged off (normal): %d",
		SK.Sync.stats.sendErrors or 0, tostring(SK.Sync.lastSendError), SK.Sync.stats.targetOffline or 0)
	-- v0.9.3: which messages fail, on which channel, and to whom.
	for _, line in ipairs(Commands.FailureLines(SK.Sync.failures, SK.Sync.recentFails, Compat.Now())) do add(line) end
	add("Logged-off players: whispers skipped %d, \"No player named\" messages hidden %d   (chat filter: %s)",
		SK.Sync.stats.skippedOffline or 0, SK.Sync.stats.hiddenNotFound or 0, yesno(SK.Sync.chatFilter))
	local ws = SK.WordsSync and SK.WordsSync.stats
	if ws then
		add("Short Words guesses kept by guildmates: sent %d, asked %d, answered %d, heard %d, answers %d, brought back %d, refused %d",
			ws.sentWP, ws.sentWQ, ws.sentWA, ws.gotWP, ws.gotWA, ws.restored, ws.rejected)
	end

	add("")
	add("== Guild ==")
	add("In guild: %s, name %q, key %q", yesno(Compat.IsInGuild()), tostring(SK.guildName), tostring(SK.guildKey))
	add("Roster: source=%s loaded=%s sample name=%q", tostring(SK.Identity.rosterSource),
		yesno(SK.Identity.loaded), tostring(SK.Identity.rosterSample))
	add("Can view officer notes: %s", yesno(Compat.CanViewOfficerNote()))
	local guild = SK.DBM:Guild()
	if guild then
		local active, left, withData = 0, 0, 0
		for guid, m in pairs(guild.members) do
			if m.leftAt then left = left + 1 else active = active + 1 end
			if guild.profiles[guid] then withData = withData + 1 end
		end
		add("Members: %d active, %d left (pruned after 30 days), %d with data", active, left, withData)
	end

	add("")
	add("== Sync ==")
	local paused, pwhy = SK.Sync:IsPaused()
	local inInst, kind = Compat.InInstance()
	add("Enabled: %s  Paused: %s %s", yesno(SK.DB.settings.sync), yesno(paused), pwhy and ("(" .. pwhy .. ")") or "")
	add("Combat: %s  Instance: %s (%s)  Chat lockdown: %s", yesno(Compat.InCombat()), yesno(inInst),
		tostring(kind), yesno(Compat.InChatLockdown()))
	local st = SK.Sync.stats
	add("Sent %d, received %d, accepted %d, rejected %d, dropped %d, rate-limited %d, queued %d, buffered %d",
		st.sent, st.received, st.accepted, st.rejected, st.dropped, st.limited, #SK.Sync.queue, #SK.Sync.buffer)
	add("Ignored senders this session: %d (%d messages)   Loose name matches confirmed: %d",
		SK.Count(SK.Sync.blocked), st.blocked, SK.Count(SK.Identity.confirmed))
	add("Last raw sender: %q   Last reject reason: %s", tostring(SK.Sync.lastSender), tostring(SK.Sync.lastReject))
	local asm = SK.Sync.assembler
	local fs = asm and asm.stats or { pieces = 0, expired = 0, duplicates = 0, bad = 0 }
	local waiting = 0
	for _, list in pairs(asm and asm.open or {}) do for _ in pairs(list) do waiting = waiting + 1 end end
	add("Pieces (protocol %d): received %d, messages waiting %d, gave up %d, duplicates %d, malformed %d",
		SK.PROTOCOL, fs.pieces, waiting, fs.expired, fs.duplicates, fs.bad)
	if asm and asm.lastIncomplete then add("Last incomplete message: %s", asm.lastIncomplete) end

	add("")
	add("== Your data ==")
	local own = SK.Profile:Own()
	local shared = own and SK.DBM:Guild() and SK.DBM:Guild().profiles[own.guid]
	if shared then
		-- Guildmates run this same check on what we send; "no" means they'd drop it.
		local valid, problem = SK.Merge.Validate(shared)
		add("Passes guildmates' safety check: %s%s", yesno(valid), valid and "" or (" (" .. tostring(problem) .. ")"))
	end
	if own then
		add("Hash %s, updated %s, %d gear slots, ilvl %s", tostring(own.hash), tostring(own.updated),
			SK.Count(own.gear), tostring(own.ilvl))
		local spec, main = SK.Talents.Summary(own.talents)
		add("Talents (%s API): %s %s, %d talents", Compat.TalentAPI(), tostring(main), tostring(spec),
			own.talents and SK.Count(own.talents.nodes) or 0)
		add("Talent config ID: %s", tostring(safe(Compat.ActiveTraitConfigID)))
		for skillLine, p in pairs(own.profs or {}) do
			add("Profession %s (%d): %d/%d, scanned %s, %d recipes", tostring(p.name), skillLine, p.rank or 0,
				p.max or 0, p.scanned and "yes" or "NO", SK.Count(own.recipes and own.recipes[skillLine]))
			-- v0.5.6: recipes you know that Forever's bundled list doesn't have (or files elsewhere).
			local missing = {}
			for id in pairs(own.recipes and own.recipes[skillLine] or {}) do
				local r = SK.RecipeDB.Get(id)
				if not r or r.skillLine ~= skillLine then missing[#missing + 1] = id end
			end
			if #missing > 0 then
				table.sort(missing)
				local show = {}
				for i = 1, math.min(8, #missing) do show[i] = tostring(missing[i]) end
				add("  not in Forever's recipe list: %d (%s%s)", #missing, table.concat(show, ", "), #missing > 8 and ", ..." or "")
			end
		end
		add("Cooldowns: %d (%d tracked recipes)  Reputations: %d", SK.Count(own.cds),
			SK.Count(SK.DB.cooldownSpells[own.guid]), SK.Count(own.reps))
		add("Missing enchants: %d   Sharing: gear=%s recipes=%s",
			#SK.Data.Enchants.Missing(own.gear, own.class, own.level), yesno(SK.DB.settings.share.gear),
			yesno(SK.DB.settings.share.recipes))
		add("Family (alts on this account in the guild): %d", own.family and #own.family or 0)
	else
		add("No profile yet (needs a guild and a loaded roster).")
	end

	add("")
	add("== Professions API ==")
	add("Trade skill API: %s", Compat.TradeSkillAPI())
	local src = SK.Data.RECIPE_SOURCE or {}
	local notOnClient = 0
	for _, list in pairs(SK.Data.RECIPE_LIST or {}) do
		for _, e in ipairs(list) do if Compat.SpellExists(e[1]) == false then notOnClient = notOnClient + 1 end end
	end
	add("Recipe list: %d recipes from %s build %s (this client: %s); not on this client: %d", SK.RecipeDB.Count(),
		tostring(src.site), tostring(src.build), tostring(b.version) .. "." .. tostring(b.build), notOnClient)
	-- v0.4.4: our skill-up colours (Forever's data) vs the profession window's.
	local cc = SK.DB.colourCheck
	if cc and (cc.match + cc.differ) > 0 then
		add("Skill-up colours vs your profession window: %d match, %d differ (build %s)", cc.match, cc.differ,
			tostring(cc.build))
		for _, e in ipairs(cc.examples or {}) do
			add("  recipe %d at skill %d: window says %s, we said %s", e.recipe, e.skill, e.game, e.ours)
		end
	else
		add("Skill-up colours vs your profession window: not checked yet (open a profession window)")
	end
	-- v0.5.0: where to learn recipes. Does the game answer GetRecipeSourceText / disabledReason?
	local LN = SK.Learn
	local items = 0
	for _ in pairs(SK.Data.RECIPE_ITEMS or {}) do items = items + 1 end
	add("Where to learn: %d recipe items in Forever's data; game's source text this session: %s; reason: %s",
		items, LN.lastSources and (LN.lastSources .. " recipes" .. (LN.sample and (', e.g. %d "%s"'):format(LN.sample.id,
			LN.sample.text) or "")) or "not read yet (open a profession window)",
		LN.sampleReason and ('%d "%s"'):format(LN.sampleReason.id, LN.sampleReason.text) or "none")
	local lt = LN.lastTrainer
	add("Trainers: %d recipes remembered; last trainer this session: %s", LN.TrainerKnown(),
		lt and ("listed " .. lt.listed .. ", matched " .. lt.matched) or "none opened")
	local ls = SK.Professions.lastScan
	if ls then
		add("Last scan: %s, %d learned of %d listed, full list API: %s", tostring(ls.name), ls.learned, ls.total, yesno(ls.complete))
	else
		add("Last scan: none this session (open a profession window)")
	end
	if Compat.has("C_TradeSkillUI", "IsGuildTradeSkillsEnabled") then
		add("Blizzard guild crafters lookup enabled: %s", yesno(safe(C_TradeSkillUI.IsGuildTradeSkillsEnabled)))
	end

	add("")
	add("== Crafters ==")
	local idx = SK.CraftIndex:Get()
	add("Index: %d recipes from %d crafters, %d items", idx.recipeCount, idx.crafterCount, SK.Count(idx.byItem))
	add("Item tooltip line: hooked=%s, setting=%s", yesno(SK.Tooltip.hooked), yesno(SK.DB.settings.craftTooltips))
	add("Names cached: %d items, %d spells; waiting for %d items, %d spells", SK.Count(SK.CraftIndex.itemNames),
		SK.Count(SK.CraftIndex.spellNames), SK.Count(SK.CraftIndex.pendingItems), SK.Count(SK.CraftIndex.pendingSpells))

	add("")
	add("== Raids (v0.8.0) ==")
	for _, line in ipairs(Commands.RaidLines()) do add("%s", line) end

	add("")
	add("== Reserve+ (v0.9.0) ==")
	for _, line in ipairs(Commands.ReserveLines()) do add("%s", line) end

	add("")
	add("== Attunement quests ==")
	for _, a in ipairs(SK.Data.ATTUNEMENTS) do
		for _, q in ipairs(a.quests) do
			local title = safe(Compat.QuestTitle, q)
			add("%s quest %d: done=%s, known to this client=%s (%s)", a.name, q, yesno(Compat.IsQuestDone(q)),
				yesno(title ~= nil and title ~= ""), tostring(title))
		end
		if #a.quests == 0 then
			add("%s: %s", a.name, a.status == "none" and "no attunement needed" or "TODO (no quest IDs yet)")
		end
		if a.item then
			local itemName = safe(Compat.ItemName, a.item)
			add("%s item %d: name=%q (resolves=%s), in bags=%s", a.name, a.item, tostring(itemName),
				yesno(itemName ~= nil), tostring(safe(Compat.ItemCountInBags, a.item)))
		end
	end

	add("")
	add("== APIs on this client ==")
	local missing = {}
	for _, probe in ipairs(Compat.ProbeAll()) do
		if not probe[2] then missing[#missing + 1] = probe[1] end
	end
	add("%d checked, %d missing", #Compat.PROBES, #missing)
	for _, m in ipairs(missing) do add("  missing: %s", m) end
	add("Minimap button: %s", tostring(SK.Minimap.mode))

	add("")
	add("== Recent errors (newest first) ==")
	if #SK.errors == 0 then add("none") end
	for _, e in ipairs(SK.errors) do
		add("[%s] %s (x%d, %s): %s", e.at, e.where, e.count, tostring(e.version), e.msg)
	end

	SK.DB.lastReport = L
	return L
end

-- /sr who <item link | item ID | part of a name> (v0.5.5)
function Commands.Who(arg)
	local GI = SK.GearIndex
	local id = arg and tonumber(arg:match("item:(%d+)") or arg:match("^(%d+)$"))
	local items = {}
	if id then items[1] = { itemID = id, name = SK.CraftIndex.ItemName(id) or ("item " .. id) }
	else items = GI.Search(arg, 5) end
	if #items == 0 then
		SK:Print("Nobody in the guild is wearing that (or its name hasn't loaded yet). Try Shift-clicking the item.")
		return 0
	end
	for _, it in ipairs(items) do
		local text = GI.Text(GI.Wearers(it.itemID), 8)
		SK:Print("%s: %s", it.name, text or "nobody in the guild wears it")
	end
	return #items
end

-- /sr officer (v0.8.0): officers and raid leaders switch making raids, Cancel
-- and Attendance on or off for this character. For anyone else it does
-- nothing and the help is printed, as for any unknown command. Hidden, not
-- secret: every receiver still checks the creator's rank (RaidBoard).
function Commands.Officer()
	local guid = Compat.PlayerGUID()
	if not guid or not SK.RaidBoard.IsLeadSelf() then return false end
	local on = not SK.DB.officer[guid]
	SK.DB.officer[guid] = on or nil
	if on then
		SK:Print("Officer tools on: make raids on Raids > Calendar (click a day); Attendance and the Roster's " ..
			"Officers view are shown. /sr officer again turns them off.")
		SK.MainFrame:Open("raids", true)
	else
		SK:Print("Officer tools off.")
		if SK.MainFrame.frame and SK.MainFrame.frame:IsShown() then SK.MainFrame:Refresh() end
	end
	return true
end

-- /sr debug "Raids" block (v0.8.0).
function Commands.RaidLines()
	local L = {}
	local function add(fmt, ...) L[#L + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end
	local guild = SK.DBM:Guild()
	local officer, leader = Compat.GuildOfficerFlags()
	local me = Compat.PlayerGUID()
	local m = guild and me and guild.members[me]
	add("Your rank: %q (index %s)   can make raids: %s%s   officer tools on: %s   game says officer=%s, guild master=%s",
		tostring(m and m.rank), tostring(m and m.rankIndex), yesno(SK.RaidBoard.IsLeadSelf()),
		me and SK.RaidBoard.CREATORS[me] and " (addon creator)" or "",
		yesno(me and SK.DB.officer[me] or false), yesno(officer), yesno(leader))
	local ranks, seen = {}, {}
	for _, mm in pairs(guild and guild.members or {}) do
		if mm.rank and not mm.leftAt and not seen[mm.rank] then
			seen[mm.rank] = true
			ranks[#ranks + 1] = { name = mm.rank, index = mm.rankIndex or 99, lead = SK.RaidBoard.IsLeadRank(mm) }
		end
	end
	table.sort(ranks, function(a, b) return a.index < b.index end)
	local parts = {}
	for _, r in ipairs(ranks) do parts[#parts + 1] = string.format("%d %s%s", r.index, r.name, r.lead and " (raids)" or "") end
	add("Guild ranks: %s", #parts > 0 and table.concat(parts, ", ") or "none read yet")
	if guild and SK.RaidBoard.IsLeadSelf() then -- v0.19.0
		SK.RosterTab:PlanRows()
		local n = { promote = 0, demote = 0 }
		for _, r in ipairs(SK.RosterTab.rankChanges) do n[r.promo.next] = n[r.promo.next] + 1 end
		add("Rank changes: %d to promote, %d to demote   Raider rank %s, Member rank %s   you may promote: %s, demote: %s",
			n.promote, n.demote, tostring(SK.Promotion.RaiderRank(guild.members)), tostring(SK.Promotion.MemberRank(guild.members)),
			yesno(Compat.CanGuildPromote()), yesno(Compat.CanGuildDemote()))
	end
	local board = guild and SK.RaidBoard:Get(guild)
	local now = Compat.Now()
	local up = board and SK.RaidBoard.Upcoming(board, now) or {}
	local signups = 0
	for _, list in pairs(board and board.signups or {}) do signups = signups + SK.Count(list) end
	add("Raids held: %d (%d upcoming), sign-ups: %d", board and SK.Count(board.events) or 0, #up, signups)
	local rs = SK.RaidSync.stats
	add("Raid sync: sent %d RB / %d RD, received %d RB / %d RD, accepted %d, rejected %d, last reject: %s",
		rs.sentRB, rs.sentRD, rs.gotRB, rs.gotRD, rs.accepted, rs.rejected, tostring(SK.RaidSync.lastReject))
	add("Raid re-checks (v0.18.36): %d this session (every %d min, and after combat or a loading screen); "
		.. "entries of players no longer in the guild deleted: %d",
		rs.rechecks or 0, SK.RaidSync.RECHECK_EVERY / 60, rs.prunedLeft or 0)
	local inRaid = Compat.InRaidGroup()
	local members = Compat.RaidMembers()
	local withGuid, resolved, online = 0, 0, 0
	for _, x in ipairs(members) do
		if x.guid then withGuid = withGuid + 1 end
		if x.guid or (x.name and SK.Identity:ResolveSender(x.name)) then resolved = resolved + 1 end
		if x.online then online = online + 1 end
	end
	add("Raid group: in one=%s, members read %d, online %d, with GUID %d, matched to the guild %d%s",
		yesno(inRaid), #members, online, withGuid, resolved,
		members[1] and string.format(" (first name read: %q)", tostring(members[1].name)) or "")
	local guildOnline = 0
	for _, mm in pairs(guild and guild.members or {}) do if mm.online and not mm.leftAt then guildOnline = guildOnline + 1 end end
	local inInst, kind = Compat.InInstance()
	add("Guild online now: %d (instance: %s %s)", guildOnline, yesno(inInst), tostring(kind or ""))
	local rec = SK.Attendance.checking
	add("Attendance (v0.14.0, online at the start): checking %s%s, raids saved: %d, last check skipped because: %s",
		rec and "yes" or "no", rec and string.format(" (%s, %d checks)", tostring(rec.raid), rec.snaps) or "",
		SK.Count(SK.Attendance:Store() or {}), tostring(SK.Attendance.lastWhy))
	add("Attendance raid group (v0.18.46): last check read the group: %s",
		SK.Attendance.lastGroupWhy and ("no, " .. SK.Attendance.lastGroupWhy) or (rec and "yes" or "not checked yet"))
	local gl = SK.GuildLog
	add("Guild log (v0.19.9, who joined when): %s, %d events, %d joins, %d members with a join date",
		gl.askedAt and "asked" or "not asked", gl.events, gl.joins, gl.known)
	local as = SK.AttendanceSync.stats
	add("Attendance sharing (v0.8.1): officers online with the addon: %d, sent %d records / %d asks, received %d / %d, " ..
		"accepted %d, rejected %d, last reject: %s", #SK.AttendanceSync.Targets(guild, now), as.sentAR, as.sentAQ,
		as.gotAR, as.gotAQ, as.accepted, as.rejected, tostring(SK.AttendanceSync.lastReject))
	local os_ = SK.OfficerSync.stats
	add("Officer roster (v0.10.1): entries %d, sent %d / %d asks, received %d / %d, accepted %d, rejected %d, last reject: %s",
		SK.Count(SK.OfficerDir:Get(guild) or {}), os_.sentOR, os_.sentOQ, os_.gotOR, os_.gotOQ, os_.accepted, os_.rejected,
		tostring(SK.OfficerSync.lastReject))
	return L
end

-- v0.9.0 Reserve+ block of /sr debug: history, reserves tonight, the loot
-- method (master loot or not: the gate for replacing Gargul), rolls read.
-- v0.18.5: texts the game cut short ("…") on our windows this session.
function Commands.CutLines()
	local W = SK.Widgets
	if not W or not W.cutSeen or W.cutCount == 0 then
		return { "Cut-off text: none seen (pages and pop-ups opened this session)" }
	end
	local out = { string.format("Cut-off text: %d seen (please send these):", W.cutCount) }
	local list = {}
	for text, where in pairs(W.cutSeen) do list[#list + 1] = { text = text, where = where } end
	table.sort(list, function(a, b) return a.text < b.text end)
	for _, c in ipairs(list) do
		out[#out + 1] = "  on " .. tostring(c.where) .. ": " .. (c.text:gsub("|", "||"):sub(1, 120))
	end
	return out
end

function Commands.ReserveLines()
	local L = {}
	local function add(fmt, ...) L[#L + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end
	local R, LN = SK.Reserves, SK.LootNight
	local store, st = R:Get(), R:State()
	if not store or not st then
		add("No guild data yet.")
		return L
	end
	local people = 0
	for _ in pairs(st.points) do people = people + 1 end
	add("History: %d changes, %d undone, %d characters with points, bonus +%d a night",
		R.Count(store), SK.Count(st.undone), people, st.bonus)
	local now = Compat.Now()
	local ev = LN.Tonight(SK.RaidBoard:Get(), now)
	if ev then
		local picks = R.PicksOf(store, ev.id, R.EventLimits(st, ev), R.EventLootSet(st, ev))
		local lock = store.locks[ev.id]
		add("Tonight: %s, %d reserves of %d each, locked: %s", tostring(ev.rs or ev.raid), SK.Count(picks), R.EventPicks(st, ev),
			yesno(lock ~= nil and not lock.x))
		local night = LN:Night(ev.id)
		if night then
			local rolls = 0
			for _, list in pairs(night.rolls) do rolls = rolls + #list end
			add("Loot night: %d kills, %d drops, %d rolls read, %d awards, bonus saved: %s",
				#night.kills, #night.drops, rolls, #night.awards, yesno(night.saved ~= nil))
		end
	else
		add("Tonight: no raid within 3 hours")
	end
	add("Loot method: %s   roll text: %q   loot window calls: %s",
		tostring(Compat.LootMethodName() or "not in a group"), tostring(_G.RANDOM_ROLL_RESULT),
		yesno(_G.GetNumLootItems ~= nil and _G.GetLootSlotLink ~= nil))
	-- v0.17.0: do raid chat lines go out on the button press, and is Alt-click hooked?
	local chat = Compat.chat or {}
	add("Roll-outs (v0.17.0): chat lines sent %d, refused %d, blocked by the game: %s, send setting: %s, Alt-click hooked: %s, " ..
		"master-loot popup entry (v0.18.6): %s",
		chat.sent or 0, chat.failed or 0, yesno(chat.blocked), SK.DB.settings.lootChatDirect ~= false and "send" or "type in",
		yesno(Compat.altClickHooked), yesno(Compat.lootMenuHooked))
	-- v0.18.10: why lines were typed in, and the loot master switch.
	add("Chat lines (v0.18.10): last not sent because: %s; automatic lines blocked: %s; typed in this session: %d (last why: %s)",
		tostring(chat.lastWhy or "nothing refused"), yesno(chat.autoBlocked), SK.LootTab and SK.LootTab.typedIn or 0,
		tostring(SK.LootTab and SK.LootTab.typedWhy or "none"))
	local lm = SK.LootMaster
	add("Loot master tools (v0.18.10): switch %s, active now: %s%s; epic line: %s, loot lines read %d, epics %d, posted %d, " ..
		"not posted %d (last: %s)", lm.On() and "on" or "off", yesno(lm.Active()), lm.Why() and (" (" .. lm.Why() .. ")") or "",
		SK.DB.settings.lootAnnounce ~= false and "on" or "off", lm.stats.seen, lm.stats.epics, lm.stats.sent, lm.stats.failed,
		tostring(lm.stats.lastWhy or "none"))
	local take = SK.Handout.take
	add("Take all to my bags (v0.18.11): pressed %d, handed to the game %d, refused %d, stayed in the loot window %d (last: %s)",
		take.presses, take.taken, take.refused, take.stayed, tostring(take.last or "none"))
	-- v0.18.25: the last master-loot popup and why each entry was or wasn't in it.
	local pop, last = Compat.lootMenu or {}, SK.LootNight.menuLast
	add("Master-loot popup (v0.18.25): opened %d times this session%s; item link: %s; Roll entry: %s; Take all: %s",
		pop.opened or 0, pop.at and (", last at " .. date("%H:%M", pop.at)) or "", tostring(pop.link or "-"),
		tostring(last and last.roll or "-"), tostring(last and last.take or "-"))
	local hc = SK.Handout.chat
	add("\"I gave …\" lines (v0.18.12): posted %d, not posted %d; \"I tried to trade you\" whispers %d",
		hc.gave, hc.gaveFailed, hc.tried)
	add("Last Alt-click not taken (v0.18.7): %s", tostring(SK.LootNight.lastAltWhy or "none"))
	-- v0.17.0 steps 2 and 3: the roll window message and handing loot out.
	local ro, ho, calls = SK.RollSync.stats, Compat.handout, Compat.HandoutCalls()
	add("Roll window (v0.17.0): sent %d, not sent %d (last: %s), group sends failed %d, received %d, shown %d, refused %d (last: %s), " ..
		"setting: %s", ro.sent, ro.refused, tostring(SK.RollSync.lastRefused or "none"), SK.Sync.groupFailed or 0, ro.got,
		ro.accepted, ro.rejected, tostring(SK.RollSync.lastReject or "none"), SK.DB.settings.rollBar ~= false and "on" or "off")
	local ml = Compat.MasterLoot()
	add("Hand out (v0.17.0): master looter: %s (method %s); calls: roll %s, master loot %s, trade %s, range %s; " ..
		"rolls %d, given %d, refused %d, trades opened %d, items put in %d, failed %d, loot rules %s",
		yesno(ml.me), tostring(ml.method or "?"), yesno(calls.roll), yesno(calls.masterLoot), yesno(calls.trade), yesno(calls.range),
		ho.rolls, ho.given, ho.giveFailed, ho.trades, ho.putIn, ho.putFailed, SK.Handout.Rules().on and "on" or "off")
	local tt = SK.TradeTimers
	add("Trade timers (v0.18.7): kept from raids %d, hidden %d, bag reads %d, items with a trade time at the last read %d%s, " ..
		"chat sent %d / failed %d%s", tt.Count(SK.DB.tradeSeen), tt.Count(SK.DB.tradeHidden), tt.stats.scans, tt.stats.lastCount,
		tt.stats.lastWhy and (" (" .. tt.stats.lastWhy .. ")") or "", SK.Compat.chat.sent, SK.Compat.chat.failed,
		SK.Compat.chat.blocked and ", chat BLOCKED by the game this session" or "")
	if Compat.lastTradeText then
		local secs = Compat.ParseTradeTime(Compat.lastTradeText)
		add("Trade time, the game's words: \"%s\" (read as %s)", (Compat.lastTradeText:gsub("|", "||")),
			secs and tt.TimeText(secs) or "nothing")
	end
	add("Reserved-by tooltip lines (same switch as the guild lines): %s", yesno(SK.DB.settings.craftTooltips))
	local ej = Compat.JournalState()
	local counts = {}
	for _, raid in ipairs(SK.Data.ShownAttunements()) do
		local data = SK.Data.LOOT[raid.key]
		counts[#counts + 1] = string.format("%s %d (built in %d, journal %d, learned %d)", raid.key,
			#R.LootList(st, raid.key), data and #data.items or 0, #(R.journal[raid.key] or {}), SK.Count(st.loot[raid.key]))
	end
	add("Loot lists: %s", table.concat(counts, "; "))
	add("Encounter Journal: calls %s, turned off by the game: %s, raids it lists: %s", yesno(ej.calls),
		ej.disabled == nil and "unknown" or yesno(ej.disabled),
		R.journalSeen and (#R.journalSeen > 0 and table.concat(R.journalSeen, ", ") or "none") or "not read yet")
	local rs = SK.ReserveSync.stats
	add("Sync: sent %d LE / %d LP / %d LQ, received %d / %d / %d, accepted %d, rejected %d, last reject: %s",
		rs.sentLE, rs.sentLP, rs.sentLQ, rs.gotLE, rs.gotLP, rs.gotLQ, rs.accepted, rs.rejected,
		tostring(SK.ReserveSync.lastReject))
	add("Reserves in the group (v0.18.3): sent %d, received %d", rs.groupLP or 0, rs.gotGroupLP or 0)
	return L
end

local HELP = {
	"/sr - open or close the window (also /shortroyalty, /sk)",
	"/sr debug - what the addon sees (copyable)",
	"/sr log - debug report plus recent log",
	"/sr scan - rescan your character",
	"/sr sync - share your data now",
	"/sr reset - centre the window",
	"/sr who <item> - who in the guild wears it (Shift-click an item, or type part of its name)",
	"/sr words - play Short Words",
	"/sr raids - guild raids: sign up and see who's coming",
	"/sr loot - Reserve+: reserve items, your points, loot nights",
	"/sr lm - the loot window: roll out, award and hand out loot (officers)",
	"/sr loot off - turn every loot helper off on your game (/sr loot on turns it back on)",
	"/sr takeall - master looter: every item in the open loot window to your bags",
	"/sr rollbar - show the roll window to drag where you want it",
}
Commands.HELP = HELP

function Commands.Run(msg)
	local cmd = (msg or ""):lower():match("^%s*(%S*)")
	if cmd == "" then
		SK.MainFrame:Toggle(true) -- typed, so no animation
	elseif cmd == "debug" then
		SK.DebugWindow:Open(false)
	elseif cmd == "log" then
		SK.DebugWindow:Open(true)
	elseif cmd == "scan" then
		SK.Profile:BuildSelf()
		SK:Print("Character rescanned.")
	elseif cmd == "sync" then
		SK.Sync:SendHello()
		SK.Sync:SendQuery()
		SK:Print("Sync requested.")
	elseif cmd == "who" then
		Commands.Who(msg:match("^%s*%S+%s*(.-)%s*$"))
	elseif cmd == "reset" then
		SK.MainFrame:ResetPosition()
		SK.LootWindow:ResetPosition()
		SK.RollBar:ResetPosition()
	elseif cmd == "words" then
		SK.MainFrame:Open("words", true)
	elseif cmd == "raids" then
		SK.MainFrame:Open("raids", true)
	elseif cmd == "loot" then
		-- v0.18.16: /sr loot off | on, the panic switch.
		local arg = (msg or ""):lower():match("^%s*%S+%s+(%S+)")
		if arg == "off" or arg == "stop" then
			SK.LootMaster:SetOff(true)
		elseif arg == "on" or arg == "start" then
			SK.LootMaster:SetOff(false)
		else
			SK.MainFrame:Open("loot", true)
		end
	elseif cmd == "rollbar" then
		SK.RollBar:Sample()
	elseif cmd == "takeall" then
		SK.Handout:TakeAll()
	elseif cmd == "lm" or cmd == "lootwindow" then
		SK.LootWindow:Toggle()
	elseif not (cmd == "officer" and Commands.Officer()) then
		-- /sr officer only answers officers and raid leaders; for everyone else
		-- it's an unknown command and the help is printed.
		for _, line in ipairs(HELP) do SK:Print(line) end
	end
end

-- v0.18.28 (owner, 13 Dec: "/sr does nothing"): a command that hits an
-- error says so in chat (the game hides Lua errors unless they're turned
-- on), and the error goes to /sr debug.
function Commands.ShortError(err)
	local text = tostring(err):gsub("^.-AddOns[\\/]ShortRoyalty[\\/]", ""):gsub("|", "||")
	if #text > 160 then text = text:sub(1, 157) .. "..." end
	return text
end

function Commands.Slash(msg)
	local ok, err = pcall(Commands.Run, msg)
	if not ok then
		SK:RecordError("/sr " .. tostring(msg or ""), err)
		SK:Print("That command hit an error: %s. Type /sk debug and send the text to the addon author.",
			Commands.ShortError(err))
	end
end

-- Another addon that also uses /sr could get it instead of us (see
-- Compat.KeepSlash). We keep /sr and say once which addon also has it.
Commands.slashOthers = {}
function Commands.TakenText(others)
	if #others == 0 then
		return "another addon had taken /sr; it opens Short Royalty again. /shortroyalty and /sk always do."
	end
	return string.format("%s also use%s /sr. /sr stays with Short Royalty; use that addon's other commands for it. "
		.. "/shortroyalty and /sk always open Short Royalty.", table.concat(others, ", "), #others == 1 and "s" or "")
end

function Commands:CheckSlash()
	Commands.slashOthers = Compat.SlashOwners("/sr", "SHORTROYALTY")
	Commands.skOthers = Compat.SlashOwners("/sk", "SHORTROYALTY")
	Commands.slashSecure = Compat.IsSecureSlash("/sr")
	if Commands.slashSecure then
		SK:Print("The game itself uses /sr now, so type /sk or /shortroyalty for Short Royalty.")
	end
	Compat.KeepSlash("/sr", Commands.Slash, function()
		if Commands.saidTaken then return end
		Commands.saidTaken = true
		Commands.slashOthers = Compat.SlashOwners("/sr", "SHORTROYALTY")
		SK:Print("%s", Commands.TakenText(Commands.slashOthers))
	end)
end

-- For /sr debug.
function Commands.SlashLine()
	local others, sk = Commands.slashOthers or {}, Commands.skOthers or {}
	return string.format("Slash commands (v0.18.28): /sr also registered by: %s; /sk also by: %s; the game's own /sr: %s; "
		.. "/sr taken back %d times; kept after typing: %s",
		#others > 0 and table.concat(others, ", ") or "none", #sk > 0 and table.concat(sk, ", ") or "none",
		yesno(Commands.slashSecure), Compat.slash.taken, yesno(Compat.slash.hooked))
end

function Commands:OnInit()
	SLASH_SHORTROYALTY1 = "/sr"
	SLASH_SHORTROYALTY2 = "/shortroyalty"
	SLASH_SHORTROYALTY3 = "/sk"  -- kept from the Short Kings days, and short
	SlashCmdList.SHORTROYALTY = Commands.Slash
end

function Commands:OnLogin()
	SK.After(Commands.SLASH_CHECK, function() Commands:CheckSlash() end)
end
Commands.SLASH_CHECK = 8 -- s after login: other addons have registered theirs
