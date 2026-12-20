-- v0.18.44 (owner, 20 Dec: "For someone it says what the raids are
-- tomorrow and Tuesday, but, for me - it's displaying as TBD. They can also
-- see the groups, I can't."): a raid made by someone who's no longer an
-- officer (demoted, or left the guild) refused every later change, even an
-- officer's, in everyone else's game. Only the officer who made the change
-- saw it (their own copy).
local H = require("tests.helpers.load")

local OLD = "Player-1-OLD"   -- made the raids, then lost the officer rank
local NEW = "Player-1-NEW"   -- an officer now
local MEMBER = "Player-1-MEM"

local function setup()
	local SK, W = H.load()
	local ME = W.player.guid
	W.member("Pip", ME, { rank = "Member", rankIndex = 4 })
	W.member("Oldie Officer", OLD, { rank = "Officer", rankIndex = 1 })
	W.member("Newbie Officer", NEW, { rank = "Officer", rankIndex = 1 })
	W.member("Mem Ber", MEMBER, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	return SK, W, ME
end

local function demote(SK, guid)
	SK.DBM:Guild().members[guid].rank = "Member"
	SK.DBM:Guild().members[guid].rankIndex = 4
end

describe("v0.18.44 officers' changes to a raid whose maker isn't an officer any more", function()
	it("are taken, and the night's groups show", function()
		local SK, W = setup()
		local B, RS = SK.RaidBoard, SK.RaidSync
		local board = B:Get()
		local at = W.now + 86400
		local c = W.now - 3600
		local tbd = { id = OLD .. ":" .. c, by = OLD, c = c, raid = B.TBD, rs = "", at = at, u = c }
		RS:HandleRB({ e = { tbd } }, "Oldie Officer")
		assert.same({}, B.Keys(board.events[tbd.id]))
		-- The maker is demoted; another officer picks the instances and the groups.
		demote(SK, OLD)
		local edit = { id = tbd.id, by = OLD, c = c, raid = "barrow", at = at, u = W.now, eb = NEW }
		local slot = { e = tbd.id .. "@barrow", g = MEMBER, n = 1, m = "", u = W.now, by = NEW }
		RS:HandleRB({ e = { edit }, gs = { slot } }, "Newbie Officer")
		assert.same({ "barrow" }, B.Keys(board.events[tbd.id]))
		assert.equal(1, (SK.RaidGroups.SlotOf(board, tbd.id .. "@barrow", MEMBER)))
		-- A game that never had the raid takes the changed copy too.
		local fresh = setup()
		local fb = fresh.RaidBoard
		demote(fresh, OLD)
		assert.is_true((fb.MergeEvent(fb:Get(), edit, W.now, function(g) return fb.CanLead(g) end,
			function() return true end)))
	end)

	it("still refuses a raid nobody who's an officer now made or changed", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		local board = B:Get()
		local isLead = function(g) return B.CanLead(g) end
		local isMember = function() return true end
		local c = W.now - 60
		local e = { id = MEMBER .. ":" .. c, by = MEMBER, c = c, raid = "ony", at = W.now + 86400, u = W.now }
		assert.same({ false, "not an officer or raid leader" }, { B.MergeEvent(board, e, W.now, isLead, isMember) })
		e.eb = MEMBER
		assert.same({ false, "not an officer or raid leader" }, { B.MergeEvent(board, e, W.now, isLead, isMember) })
		-- A member's own dungeon group still can't be changed by another member.
		local g = { id = MEMBER .. ":" .. (c + 1), by = MEMBER, c = c + 1, raid = "ubrs", at = W.now + 86400, u = W.now,
			eb = "Player-1-XYZ" }
		assert.is_false((B.MergeEvent(board, g, W.now, isLead, isMember)))
		-- An officer's change to it is taken.
		g.eb = NEW
		assert.is_true((B.MergeEvent(board, g, W.now, isLead, isMember)))
	end)

	it("still refuses a change by someone who has since lost the rank", function()
		local SK, W = setup()
		local B = SK.RaidBoard
		demote(SK, OLD)
		local c = W.now - 60
		local e = { id = NEW .. ":" .. c, by = NEW, c = c, raid = "ony", at = W.now + 86400, u = W.now, eb = OLD }
		assert.is_false((B.MergeEvent(B:Get(), e, W.now, function(g) return B.CanLead(g) end, function() return true end)))
	end)
end)
