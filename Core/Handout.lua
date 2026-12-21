-- Handing loot out (v0.17.0, step 3 of docs/proposals/gargul-officers-review.md).
-- The loot officer's own game only (SK.DB.lootNight and SK.DB.lootRules);
-- nothing here is sent to anyone.
--
-- Two ways, picked by the game at the moment of giving:
--   * Master loot (if Forever allows it and you are the master looter):
--     Award gives the item straight from the open loot window
--     (GiveMasterLoot), loot rules hand out the rest, the disenchanter gets
--     what nobody wants.
--   * Otherwise the trade helper: every Award goes on a "still to hand
--     out" list; Give opens a trade with the winner (or whispers them that
--     they're out of range), and any trade with someone on the list puts
--     their items in. The officer always presses Trade: the game doesn't
--     let an addon accept a trade (C_SecureTransfer.AcceptTrade is
--     restricted).
--
--   night.give = { { i = itemID, g = guid, at, k = "win" | "de" | "rule",
--                    done = nil | "ml" | "trade" | "hand",
--                    bag = true once master loot put it in MY bags (v0.18.7:
--                          tradeable items; then traded like any other) } }
--   night.de   = the disenchanter's GUID (asked once per night)
--   night.rr   = name of the last round-robin receiver
--   SK.DB.lootRules = { on, low, high, items = { [itemID] = target } }
--     target = "roll" (leave it, roll it out) | "me" | "rr" | "de" | a GUID
--
-- Pure parts (tested): RuleFor, MatchCandidate, NextRR, Recipient, Owed,
-- ForTrade, Disenchanters, Settle, Mode, RangeText.
local _, SK = ...

local HO = SK:NewModule("Handout")
local Compat = SK.Compat
local R, LN, Board = SK.Reserves, SK.LootNight, SK.RaidBoard

HO.HIGH_QUALITY = 3          -- Rare and better: the "high" quality rule
HO.TRADE_SLOTS = 6           -- items per trade (the 7th slot is for enchants)
HO.MAX_GIVE = 200            -- hand-out entries kept per night
HO.MAX_RULES = 100           -- item rules
HO.SETTLE_DELAY = 1          -- after a trade closes, check the bags this much later
HO.ENCHANTING = 333
HO.TARGETS = { "roll", "me", "rr", "de" }
HO.TARGET_TEXT = { roll = "Roll it out", me = "Me", rr = "Round robin", de = "Disenchanter" }
HO.KIND_TEXT = { win = "Won", de = "Disenchant", rule = "Loot rule" }
HO.DONE_TEXT = { ml = "Given (master loot)", trade = "Traded", hand = "Marked as given" }

HO.offered = nil             -- the trade in progress: { g, items = { { entry, i, before } } }
HO.last = nil                -- the last thing Give did (for the page's note)

---------------------------------------------------------------------------
-- Pure helpers
---------------------------------------------------------------------------
-- "master" when the game says you are the master looter, else "trade".
function HO.Mode(ml)
	return ml and ml.me and "master" or "trade"
end

-- v0.18.7 (owner, 7 Dec: "the items should also go into the master looter's
-- bags for them to then be traded to the players. Obviously this shouldn't
-- happen for BoP items."). True only for an item we KNOW can be traded
-- after looting: no binding, bind on equip or on use. Bind on pickup,
-- quest and account items, and anything not known yet, go straight to
-- the winner as before.
--
-- v0.18.48 (owner, 21 Dec: "in raid environment, you have 4 hours to trade,
-- so they're not soulbound straight away - but they won't loot straight to
-- bags for the loot master"): inside a raid instance a bind-on-pickup drop
-- can be traded to the raid for 4 hours, so it goes to my bags too, and so
-- does an item whose binding the game hasn't told us yet (held-back raid
-- loot often isn't cached). Quest and account items still go straight to
-- the winner. Pure.
HO.TRADEABLE_BIND = { [0] = true, [2] = true, [3] = true }
HO.RAID_TRADEABLE_BIND = { [1] = true }
function HO.ViaBags(bind, inRaid)
	if HO.TRADEABLE_BIND[bind] then return true end
	if inRaid then return bind == nil or HO.RAID_TRADEABLE_BIND[bind] == true end
	return false
end

-- The target for an item under the rules, or nil (roll it out by hand).
-- An item rule beats the quality rule.
function HO.RuleFor(rules, itemID, quality)
	if type(rules) ~= "table" or not rules.on then return nil end
	local t = type(rules.items) == "table" and rules.items[itemID] or nil
	if t == nil then t = (quality or 0) >= HO.HIGH_QUALITY and rules.high or rules.low end
	if t == nil or t == "roll" then return nil end
	return t
end

local function lower(s) return type(s) == "string" and s:lower() or "" end
local function first(s) return lower(s):match("^(%S+)") or "" end

-- A master loot candidate by name: exact (any case), else a first name
-- that only one candidate has. cands = { { index, name } }.
function HO.MatchCandidate(cands, name)
	if type(name) ~= "string" or name == "" then return nil end
	for _, c in ipairs(cands) do if lower(c.name) == lower(name) then return c end end
	local found
	for _, c in ipairs(cands) do
		if first(c.name) == first(name) then
			if found then return nil end
			found = c
		end
	end
	return found
end

-- Round robin: the next candidate by name after `last`, wrapping round.
function HO.NextRR(cands, last)
	if #cands == 0 then return nil end
	local sorted = {}
	for _, c in ipairs(cands) do sorted[#sorted + 1] = c end
	table.sort(sorted, function(a, b) return lower(a.name) < lower(b.name) end)
	if type(last) == "string" then
		for _, c in ipairs(sorted) do if lower(c.name) > lower(last) then return c end end
	end
	return sorted[1]
end

-- Who gets the item for a target. ctx = { cands, me = my name, de = the
-- disenchanter's name or nil, rr = last round-robin name, nameOf(guid) }.
-- Returns the candidate, or nil and why.
function HO.Recipient(target, ctx)
	local c
	if target == "me" then c = HO.MatchCandidate(ctx.cands, ctx.me)
	elseif target == "rr" then c = HO.NextRR(ctx.cands, ctx.rr)
	elseif target == "de" then
		if not ctx.de then return nil, "no disenchanter picked yet" end
		c = HO.MatchCandidate(ctx.cands, ctx.de)
	elseif type(target) == "string" and target ~= "roll" then
		c = HO.MatchCandidate(ctx.cands, ctx.nameOf(target))
	else
		return nil, "rolled out"
	end
	if not c then return nil, "not someone who can take this loot" end
	return c
end

-- The entries still to hand out, oldest first.
function HO.Owed(night)
	local out = {}
	for _, e in ipairs(night and night.give or {}) do
		if not e.done then out[#out + 1] = e end
	end
	return out
end

-- What a trade with `guid` should hold: their items still to hand out, at
-- most TRADE_SLOTS.
function HO.ForTrade(night, guid)
	local out = {}
	for _, e in ipairs(HO.Owed(night)) do
		if e.g == guid then
			out[#out + 1] = e
			if #out >= HO.TRADE_SLOTS then break end
		end
	end
	return out
end

-- Raid members who could disenchant, Enchanting first (highest skill),
-- then everyone else by name. members = { { guid, name } };
-- profileOf(guid) -> a shared profile or nil.
function HO.Disenchanters(members, profileOf)
	local out = {}
	for _, m in ipairs(members) do
		if m.guid and m.name then
			local p = profileOf(m.guid)
			local prof = type(p) == "table" and type(p.profs) == "table" and p.profs[HO.ENCHANTING] or nil
			local skill = type(prof) == "table" and type(prof.rank) == "number" and prof.rank or nil
			out[#out + 1] = { guid = m.guid, name = m.name, skill = skill }
		end
	end
	table.sort(out, function(a, b)
		if (a.skill ~= nil) ~= (b.skill ~= nil) then return a.skill ~= nil end
		if a.skill and b.skill and a.skill ~= b.skill then return a.skill > b.skill end
		return lower(a.name) < lower(b.name)
	end)
	return out
end

-- After a trade: the entries whose item left the bags are done.
-- offered = { items = { { entry, i, before } } }; countOf(itemID) -> now.
-- Returns how many were settled.
function HO.Settle(offered, countOf)
	if not offered then return 0 end
	local gone, n = {}, 0
	for _, x in ipairs(offered.items) do
		if gone[x.i] == nil then gone[x.i] = math.max(0, x.before - countOf(x.i)) end
		if gone[x.i] > 0 and not x.entry.done then
			x.entry.done = "trade"
			gone[x.i] = gone[x.i] - 1
			n = n + 1
		end
	end
	return n
end

-- The whisper when the winner is too far away to trade (the officers'
-- doc: Gargul says "I tried to trade you X but you were not in range").
-- v0.18.12 (owner's Gargul screenshot, 8 Dec): the same whisper when the
-- trade didn't open; `item` is the item's link when the game has it.
function HO.RangeText(item)
	return string.format("I tried to trade you %s, but it didn't work. Open a trade with me for it as soon as you can.", item)
end

-- v0.18.12: the raid line once an item has reached its winner (owner:
-- "the auto-message 'I gave X to Y'").
function HO.GaveText(item, name)
	return string.format("I gave %s to %s.", item, name)
end

HO.TRADE_WAIT = 4 -- seconds for a trade window to open before whispering
HO.ANNOUNCE_KINDS = { win = true, de = true } -- loot rules' greens stay quiet
HO.chat = { gave = 0, gaveFailed = 0, tried = 0 }

-- The item's link for chat (the game's own), else "[Name]".
local function chatItem(itemID)
	local link = Compat.ItemLink(itemID)
	if type(link) == "string" and #link < 200 and link:find("|Hitem:", 1, true) then return link end
	local name = SK.LootTab and SK.LootTab.ItemName and SK.LootTab.ItemName(itemID)
	return "[" .. (type(name) == "string" and name:gsub("|", "") or ("item " .. itemID)) .. "]"
end
HO.ChatItem = chatItem

-- "I gave [item] to Name." in raid (or party) chat for each entry handed
-- over. pressed = from a button press (master loot on Award); a trade
-- finishing isn't one, so the game may refuse it: then chat says so once.
function HO:AnnounceGiven(entries, pressed)
	if SK.DB.settings.lootAnnounce == false then return end
	local state = Compat.GroupState()
	local kind = state == "raid" and "RAID" or state == "party" and "PARTY" or nil
	if not kind then return end
	for _, e in ipairs(entries) do
		if HO.ANNOUNCE_KINDS[e.k] then
			local m = SK.Identity:Member(e.g)
			local who = m and m.name
			if who then
				if Compat.SendChat(HO.GaveText(chatItem(e.i), who), kind, nil, not pressed) then
					HO.chat.gave = HO.chat.gave + 1
				else
					HO.chat.gaveFailed = HO.chat.gaveFailed + 1
					if not HO.gaveTold then
						HO.gaveTold = true
						SK:Print("Couldn't post \"I gave …\" in raid chat (%s).", tostring(Compat.chat.lastWhy or "the game refused it"))
					end
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Stored rules (this computer)
---------------------------------------------------------------------------
function HO.Rules()
	SK.DB.lootRules = SK.DB.lootRules or {}
	local r = SK.DB.lootRules
	r.items = type(r.items) == "table" and r.items or {}
	r.low = r.low or "roll"
	r.high = r.high or "roll"
	return r
end

function HO:SetItemRule(itemID, target)
	local rules = HO.Rules()
	if not R.IsItem(itemID) then return nil, "not an item" end
	if target == nil or target == "roll" then
		rules.items[itemID] = nil
	else
		local n = 0
		for _ in pairs(rules.items) do n = n + 1 end
		if not rules.items[itemID] and n >= HO.MAX_RULES then return nil, "too many item rules" end
		rules.items[itemID] = target
	end
	LN:Changed()
	return true
end

---------------------------------------------------------------------------
-- Actions (officer)
---------------------------------------------------------------------------
-- v0.18.16: is this entry's player me? By GUID (names can differ in
-- form). Pure.
function HO.IsMe(guid, myGuid)
	return type(guid) == "string" and guid ~= "" and guid == myGuid
end

local function nameOf(guid)
	local m = SK.Identity:Member(guid)
	return m and m.name or nil
end

local function myName()
	return nameOf(Compat.PlayerGUID())
end

-- Adds an entry to tonight's "still to hand out" list.
function HO:Owe(night, itemID, guid, kind)
	night.give = night.give or {}
	if #night.give >= HO.MAX_GIVE then table.remove(night.give, 1) end
	local e = { i = itemID, g = guid, at = Compat.Now(), k = kind or "win" }
	night.give[#night.give + 1] = e
	LN:Changed()
	return e
end

-- Master loot one slot to a candidate. Returns true if the game took it.
local function giveSlot(night, slot, c, entry)
	if not Compat.GiveMasterLoot(slot, c.index) then return false end
	if entry then entry.done = "ml" end
	night.rr = c.name
	-- v0.18.12: the Award (or Disenchant) press handed it over.
	if entry then HO:AnnounceGiven({ entry }, true) end
	return true
end

local function ctxFor(night, cands)
	return { cands = cands, me = myName(), de = night.de and nameOf(night.de) or nil, rr = night.rr, nameOf = nameOf }
end

-- Give one entry now: from the loot window when you're the master looter
-- and it's there, else by trade. Only from a button press. Returns a
-- short result for the page.
function HO:Give(night, entry)
	if not night or not entry or entry.done then return nil end
	if SK.LootMaster:Refuse() then return nil end -- v0.18.16 Loot off
	local item = SK.LootTab and SK.LootTab.ItemName and SK.LootTab.ItemName(entry.i) or ("item " .. entry.i)
	local who = nameOf(entry.g) or "?"
	local mine = HO.IsMe(entry.g, Compat.PlayerGUID())
	if HO.Mode(Compat.MasterLoot()) == "master" then
		local slot = Compat.LootSlotOf(entry.i)
		local me = myName()
		if slot and not entry.bag and not mine and HO.ViaBags(Compat.ItemBind(entry.i), Compat.InRaidInstance()) then
			-- v0.18.7: a tradeable item goes to my bags; a trade with the
			-- winner then puts it in (OnTradeShow), like without master loot.
			local c = HO.MatchCandidate(Compat.MasterLootCandidates(slot), me)
			if c and Compat.GiveMasterLoot(slot, c.index) then
				entry.bag = true
				HO.last = item .. " is in your bags. Give opens a trade with " .. who .. " and puts it in."
				LN:Changed()
				return HO.last
			end
			-- Couldn't loot it myself: give it to the winner as before.
		end
		if slot and not entry.bag then
			local c = HO.MatchCandidate(Compat.MasterLootCandidates(slot), who)
			if not c then
				HO.last = who .. " can't take this loot (not in the loot list)."
			elseif giveSlot(night, slot, c, entry) then
				HO.last = item .. " given to " .. who .. "."
			else
				HO.last = "The game refused master loot. Trade it instead."
			end
			LN:Changed()
			return HO.last
		end
	end
	if mine then
		-- v0.18.16 (owner: "If the loot master awards the item to
		-- themselves, it tries whisper himself and trade himself. This
		-- shouldn't ever happen."): never a trade or a whisper to myself.
		HO:MarkGiven(entry)
		HO.last = Compat.FindBagItem(entry.i) and (item .. " is yours and already in your bags.")
			or (item .. " is yours: loot it yourself.")
		return HO.last
	end
	local unit = Compat.UnitForGUID(entry.g)
	if not unit then
		HO.last = who .. " isn't in your group."
	elseif Compat.InTradeRange(unit) == false then
		HO.last = who .. " isn't in trade range: whispered them."
		HO.chat.tried = HO.chat.tried + 1
		if not Compat.SendChat(HO.RangeText(chatItem(entry.i)), "WHISPER", who) then
			Compat.SendTell(who)
			HO.last = who .. " isn't in trade range."
		end
	elseif Compat.InitiateTrade(unit) then
		HO.last = "Opening a trade with " .. who .. ": their items go in, then press Trade."
		-- v0.18.12: no trade window after a few seconds = whisper them.
		local asked = Compat.Now()
		SK.After(HO.TRADE_WAIT, function()
			local shown = HO.tradeShown
			if shown and shown.at >= asked then return end
			if SK.LootMaster.Off() then return end
			if entry.done then return end
			HO.chat.tried = HO.chat.tried + 1
			Compat.SendChat(HO.RangeText(chatItem(entry.i)), "WHISPER", who, true)
			SK:Print("The trade with %s didn't open: whispered them to trade you.", who)
		end)
	else
		HO.last = "Couldn't open a trade with " .. who .. "."
	end
	LN:Changed()
	return HO.last
end

function HO:MarkGiven(entry)
	if not entry or entry.done then return end
	entry.done = "hand"
	LN:Changed()
end

-- Disenchant the current item: it goes on the list for the disenchanter
-- (and straight to them under master loot). No win: points stay.
function HO:Disenchant(night, itemID)
	if not night or not night.de or not R.IsItem(itemID) then return nil, "pick a disenchanter first" end
	local e = self:Owe(night, itemID, night.de, "de")
	self:Give(night, e)
	return e
end

function HO:SetDisenchanter(night, guid)
	if not night then return end
	night.de = guid
	LN:Changed()
end

-- Loot window opened while you're the master looter: the rules hand out
-- what they cover. An item someone reserved tonight is never handed out
-- by a rule: it's rolled for.
function HO:OnLootOpened()
	-- v0.18.10: only as master looter in a raid, tools switched on.
	if not SK.LootMaster.Active() then return end
	local rules = HO.Rules()
	if not rules.on or HO.Mode(Compat.MasterLoot()) ~= "master" then return end
	local ev, night = LN:Current(true)
	if not night then return end
	local st, rs = R:State(), R:Get()
	local picks = R.PicksOf(rs, ev.id, R.EventLimits(st, ev), R.EventLootSet(st, ev))
	local used = {}
	for _, it in ipairs(Compat.LootItems()) do
		local target = HO.RuleFor(rules, it.itemID, it.quality)
		if target and #R.ReservedBy(picks, it.itemID) == 0 then
			local slot = Compat.LootSlotOf(it.itemID, used)
			if slot then
				used[slot] = true
				local c = HO.Recipient(target, ctxFor(night, Compat.MasterLootCandidates(slot)))
				if c then
					local e = self:Owe(night, it.itemID, SK.Identity:ResolveSender(c.name) or night.de or Compat.PlayerGUID(), "rule")
					if not giveSlot(night, slot, c, e) then e.done = nil end
				end
			end
		end
	end
end

-- v0.18.11 "Take all to my bags" (owner, 8 Dec: "it speeds it up by the
-- loot master just taking it all and then rolling it out as we're moving
-- to the next boss"). Pure: the loot window's items, last slot first (so
-- a slot emptied by the game never moves the ones still to go). Tested.
function HO.TakeAllPlan(items)
	local out = {}
	for _, it in ipairs(items or {}) do
		if it.slot then out[#out + 1] = { slot = it.slot, itemID = it.itemID } end
	end
	table.sort(out, function(a, b) return a.slot > b.slot end)
	return out
end

HO.TAKE_CHECK = 1 -- seconds before checking the loot window emptied
HO.take = { presses = 0, taken = 0, refused = 0, stayed = 0, last = nil }

-- From the game's master-loot popup (a click, so the game may allow it):
-- every item in the loot window goes to me with GiveMasterLoot. Roll them
-- out later from the bags (Alt-click); Award then puts them on the trade
-- list and the trade timers show who they're for.
function HO:TakeAll()
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local t = HO.take
	t.presses = t.presses + 1
	if HO.Mode(Compat.MasterLoot()) ~= "master" then
		t.last = "you're not the master looter"
		SK:Print("Take all: you're not the master looter.")
		return 0
	end
	local me = Compat.PlayerGUID()
	if me and not Board.OfficerView() and Board.CanLead(me) then
		SK.DB.officer[me] = true -- Loot night and the trade timers need them
	end
	local plan = HO.TakeAllPlan(Compat.LootItems(true))
	if #plan == 0 then
		t.last = "no items in the loot window"
		SK:Print("Take all: open the boss's loot window first (there's nothing in it to take).")
		return 0
	end
	local taken, refused, notMe = 0, 0, 0
	for _, p in ipairs(plan) do
		local c = HO.MatchCandidate(Compat.MasterLootCandidates(p.slot), myName())
		if not c then
			notMe = notMe + 1
		elseif Compat.GiveMasterLoot(p.slot, c.index) then
			taken = taken + 1
		else
			refused = refused + 1
		end
	end
	t.taken, t.refused = t.taken + taken, t.refused + refused
	if notMe > 0 then
		t.last = notMe .. " not lootable by you"
		SK:Print("Take all: you can't take %d item(s) (you aren't on their loot list).", notMe)
	end
	if refused > 0 then
		t.last = "the game refused " .. refused
		SK:Print("Take all: the game refused %d item(s). Assign them with Assign Loot instead.", refused)
	end
	if taken == 0 then return 0 end
	-- pcall succeeding doesn't prove the game did it: look again.
	local before = #plan
	SK.After(HO.TAKE_CHECK, function()
		local left = #Compat.LootItems(true)
		if left > 0 and left >= before then
			t.stayed = t.stayed + 1
			t.last = "items stayed in the loot window"
			SK:Print("Take all: the items are still in the loot window, so the game didn't let Short Royalty assign them. " ..
				"Use Assign Loot on each item instead.")
		else
			t.last = "ok"
			SK:Print("Took %d item(s) to your bags. Alt-click one in your bags to roll it out; Award puts it on the trade list.",
				before - left)
		end
	end)
	return taken
end

-- A trade window opened: put in what we owe that player.
function HO:OnTradeShow()
	HO.offered = nil
	HO.tradeShown = { at = Compat.Now() }
	if not Board.OfficerView() or SK.LootMaster.Off() then return end
	local _, night = LN:Current(false)
	if not night then return end
	local guid, name = Compat.TradePartner()
	guid = guid or (name and SK.Identity:ResolveSender(name))
	if not guid then return end
	local list = HO.ForTrade(night, guid)
	if #list == 0 then return end
	local offered = { g = guid, items = {} }
	local before, skip = {}, {}
	for n, e in ipairs(list) do
		before[e.i] = before[e.i] or Compat.BagCount(e.i)
		local bag, slot = Compat.FindBagItem(e.i, skip)
		if bag then
			skip[bag .. ":" .. slot] = true
			if Compat.PutInTrade(bag, slot, n) then
				offered.items[#offered.items + 1] = { entry = e, i = e.i, before = before[e.i] }
			end
		end
	end
	if #offered.items > 0 then
		HO.offered = offered
		SK:Print("Put %d item(s) for %s in the trade. Check them and press Trade.", #offered.items, nameOf(guid) or name or "?")
	end
end

function HO:OnTradeClosed()
	local offered = HO.offered
	HO.offered = nil
	if not offered or SK.LootMaster.Off() then return end
	SK.After(HO.SETTLE_DELAY, function()
		if HO.Settle(offered, Compat.BagCount) > 0 then
			LN:Changed()
			-- v0.18.12: "I gave [item] to Name." for what the trade handed over.
			local given = {}
			for _, x in ipairs(offered.items) do
				if x.entry.done == "trade" then given[#given + 1] = x.entry end
			end
			HO:AnnounceGiven(given, false)
		end
	end)
end

SK:RegisterEvent("LOOT_OPENED", function() HO:OnLootOpened() end)
SK:RegisterEvent("TRADE_SHOW", function() HO:OnTradeShow() end)
SK:RegisterEvent("TRADE_CLOSED", function() HO:OnTradeClosed() end)
