-- Raid roles (v0.4.0, back in v0.8.0). A player picks a role when signing up
-- for a raid (shared with the sign-up). Until they pick, the Raids page uses a
-- greyed guess from their class and their talent tree with the most points.
--
-- Trees are keyed by their ORDER in the talent data (1, 2, 3), not by name,
-- so other client languages work. The order below is the original game's;
-- status = "todo" until a Forever client confirms the order (the Raids tab
-- marks every guess "(guess)" anyway).
local _, SK = ...
SK.Data = SK.Data or {}

SK.Data.ROLES = { "TANK", "HEALER", "DPS" }
SK.Data.ROLE_NAMES = { TANK = "Tank", HEALER = "Healer", DPS = "DPS" }

SK.Data.ROLE_GUESS = {
	status = "todo",
	WARRIOR = { "DPS", "DPS", "TANK" },        -- Arms, Fury, Protection
	PALADIN = { "HEALER", "TANK", "DPS" },     -- Holy, Protection, Retribution
	HUNTER  = { "DPS", "DPS", "DPS" },
	ROGUE   = { "DPS", "DPS", "DPS" },
	PRIEST  = { "HEALER", "HEALER", "DPS" },   -- Discipline, Holy, Shadow
	SHAMAN  = { "DPS", "DPS", "HEALER" },      -- Elemental, Enhancement, Restoration
	MAGE    = { "DPS", "DPS", "DPS" },
	WARLOCK = { "DPS", "DPS", "DPS" },
	-- Balance, Feral, Restoration. Points can't tell a bear from a cat: DPS
	-- since v0.19.7 (owner), so a raid never counts a tank it doesn't have.
	DRUID   = { "DPS", "DPS", "HEALER" },
}

-- Guess from a profile's talents: (role, treeIndex) or nil.
function SK.Data.GuessRole(class, talents)
	local byTree = SK.Data.ROLE_GUESS[class or ""]
	if not byTree then return nil end
	local best, bestIdx = -1, nil
	for i, t in ipairs(type(talents) == "table" and type(talents.trees) == "table" and talents.trees or {}) do
		local pts = type(t) == "table" and tonumber(t.p) or 0
		if pts > best then best, bestIdx = pts, i end
	end
	if not bestIdx or best <= 0 then
		-- No talents yet: a class with only one role still has an answer.
		if byTree[1] == byTree[2] and byTree[2] == byTree[3] then return byTree[1] end
		return nil
	end
	return byTree[bestIdx], bestIdx
end
