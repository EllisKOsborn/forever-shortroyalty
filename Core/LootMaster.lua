-- Loot master tools (v0.18.10; owner, 8 Dec: "put the loot master stuff in
-- its own module to be able to toggle on or off until we are finished",
-- and after a Stratholme run: "the Trade timers and other windows popped
-- up during my strat ud run also … only activate while being master
-- looter in a raid").
--
-- One switch (Settings → Display → "Loot master tools", default on) and
-- one test, LM.Active(): the switch is on, officer tools are on, you're in
-- a RAID group (not a party) and you're the master looter. These follow it:
--   * Alt-click an item to roll it out (LootNight:AltClick, from the hook);
--   * "Roll with Short Royalty" in the game's master-loot popup;
--   * loot rules when the loot window opens (Handout:OnLootOpened);
--   * the trade timers window (UI/TradeTimers.lua; afterwards it keeps
--     only items it saw while you were master looter);
--   * the epic announcement below.
-- With the switch off, Loot night still reads rolls and records wins (the
-- reserves and points need them); only the master looter's helpers stop.
--
-- Epic announcement (owner: "Can the addon announce when I pick up epics
-- to my bag in raid?"): the game's own "You receive loot: [item]." lines
-- (CHAT_MSG_LOOT) for epic or better items, gathered for a moment, then
-- one raid chat line "Looted to my bags: [A], [B]". Rules → Rolling →
-- "Announce loot in raid chat" (v0.18.12: also "I gave [item] to Name",
-- Handout:AnnounceGiven). Sent without a button press, so the game may
-- refuse it: then it says so in your chat, once, and nothing else changes
-- (Compat.SendChat keeps that refusal apart from the button-press lines).
local _, SK = ...

local LM = SK:NewModule("LootMaster")
local Compat = SK.Compat

LM.EPIC = 4              -- item quality: 4 epic, 5 legendary
LM.GATHER = 2            -- seconds to gather loot lines into one message
LM.PREFIX = "Looted to my bags: "
LM.stats = { seen = 0, epics = 0, sent = 0, failed = 0, lastWhy = nil }
LM.pending = {}          -- links waiting to be announced

---------------------------------------------------------------------------
-- Pure (tested)
---------------------------------------------------------------------------
-- on = the switch, officer = officer tools on, group = "none" | "party" |
-- "raid", masterLooter = I'm the master looter.
function LM.IsActive(on, officer, group, masterLooter)
	return on and officer and group == "raid" and masterLooter and true or false
end

-- Why the tools are asleep right now (for /sr debug and Settings), or nil.
function LM.WhyNot(on, officer, group, masterLooter)
	if not on then return "switched off (Settings > Display)" end
	if not officer then return "officer tools are off (/sr officer)" end
	if group ~= "raid" then return group == "party" and "in a party, not a raid" or "not in a raid" end
	if not masterLooter then return "you're not the master looter" end
	return nil
end

-- An epic or better? q = the game's quality (nil while not cached), link =
-- the item link (its colour says the quality when the game doesn't).
function LM.IsEpic(q, link)
	if type(q) == "number" then return q >= LM.EPIC end
	if type(link) ~= "string" then return false end
	local hex = link:match("^|c(%x%x%x%x%x%x%x%x)")
	if hex then
		hex = hex:lower()
		return hex == "ffa335ee" or hex == "ffff8000" or hex == "ffe6cc80"
	end
	local n = tonumber(link:match("^|cnIQ(%d+):") or "")
	return n ~= nil and n >= LM.EPIC
end

-- Links → chat lines of at most 255 bytes: "Looted to my bags: [A], [B]".
-- A link never splits; one too long for a line on its own is left out.
function LM.Lines(links)
	local lines, cur = {}, nil
	for _, link in ipairs(links or {}) do
		if #LM.PREFIX + #link <= 255 then
			if cur and #cur + 2 + #link <= 255 then
				cur = cur .. ", " .. link
			else
				if cur then lines[#lines + 1] = cur end
				cur = LM.PREFIX .. link
			end
		end
	end
	if cur then lines[#lines + 1] = cur end
	return lines
end

---------------------------------------------------------------------------
-- The game
---------------------------------------------------------------------------
function LM.On()
	return SK.DB ~= nil and SK.DB.settings.lootMaster ~= false
end

local function now()
	local group = Compat.GroupState()
	return LM.On(), SK.RaidBoard.OfficerView(), group, group == "raid" and Compat.MasterLoot().me or false
end

function LM.Active() return LM.IsActive(now()) end
function LM.Why() return LM.WhyNot(now()) end

function LM:OnLootLine(msg)
	if not LM.Active() or SK.DB.settings.lootAnnounce == false then return end
	local link, itemID = Compat.SelfLoot(msg)
	if not link then return end
	self.stats.seen = self.stats.seen + 1
	if not LM.IsEpic(Compat.ItemQuality(itemID), link) then return end
	self.stats.epics = self.stats.epics + 1
	self.pending[#self.pending + 1] = link
	SK:Debounce("lootannounce", LM.GATHER, function() LM:Announce() end)
end

function LM:Announce()
	local links = self.pending
	self.pending = {}
	if #links == 0 or not LM.Active() then return end
	for _, line in ipairs(LM.Lines(links)) do
		if Compat.SendChat(line, "RAID", nil, true) then
			self.stats.sent = self.stats.sent + 1
		else
			self.stats.failed = self.stats.failed + 1
			self.stats.lastWhy = Compat.chat.lastWhy
			if not self.told then
				self.told = true
				SK:Print("Couldn't post your epic loot in raid chat (%s). Short Royalty won't ask again this session: " ..
					"type it yourself if you want.", tostring(Compat.chat.lastWhy or "the game refused it"))
			end
		end
	end
end

SK:RegisterEvent("CHAT_MSG_LOOT", function(_, msg) LM:OnLootLine(msg) end)
-- The trade timers follow the group and the loot method.
SK:RegisterEvent("GROUP_ROSTER_UPDATE", function() if SK.TradeTimers then SK.TradeTimers:ScanSoon() end end)
SK:RegisterEvent("PARTY_LOOT_METHOD_CHANGED", function() if SK.TradeTimers then SK.TradeTimers:ScanSoon() end end)
