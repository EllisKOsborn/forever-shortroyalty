-- v0.18.35 (owner, 14 Dec: "someone on the newest version is still seeing
-- people we've removed from the roster a while back"; "Quashy was removed
-- from the guild but is still showing in mine"): a sign-up made while
-- still in the guild stays on the raid, but it no longer shows or counts.
local H = require("tests.helpers.load")

local QUASHY = "Player-1-Q"

describe("v0.18.35 players who left the guild", function()
	it("drop out of the line-up, the groups and the counts", function()
		local SK, W = H.load()
		local ME = W.player.guid
		W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
		W.member("Quashys Vi", QUASHY, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		local B = SK.RaidBoard
		local ev = B:Create({ "barrow" }, W.now + 3 * 86400)
		local board = B:Get()
		assert(B.MergeSignup(board, { e = ev.id, g = QUASHY, s = "y", r = "DPS", u = W.now }, W.now,
			function() return true end))
		assert.is_true(B:SignUp(ev.id, "y", "TANK"))
		local guild = SK.DBM:Guild()
		assert.equal(2, B.Counts(board, ev.id, guild).y)
		-- Quashy is removed from the guild.
		table.remove(W.roster, 2)
		SK.Identity:ReadRoster()
		assert.is_truthy(guild.members[QUASHY] == nil or guild.members[QUASHY].leftAt)
		assert.is_false(B.StillMember(guild, QUASHY))
		local rows = B.LineUp(board, ev, B.Ctx())
		assert.equal(1, #rows)
		assert.equal(ME, rows[1].guid)
		assert.equal(1, B.Counts(board, ev.id, guild).y)
		local L = SK.RaidGroups.Layout(board, ev, rows)
		for _, r in ipairs(L.available) do assert.not_equal(QUASHY, r.guid) end
		-- No roster to check: counted as before.
		assert.equal(2, B.Counts(board, ev.id).y)
	end)
end)
