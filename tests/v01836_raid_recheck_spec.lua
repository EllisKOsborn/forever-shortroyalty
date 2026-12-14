-- v0.18.36 (owner, 14 Dec: "yes add them obviously"): raid re-checks every
-- 15 minutes and after combat, and kicked players' saved raid data deleted.
local H = require("tests.helpers.load")

local QUASHY = "Player-1-Q"

local function setup()
	local SK, W = H.load()
	local ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Quashys Vi", QUASHY, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W, ME
end

describe("v0.18.36 raid re-checks", function()
	it("sends the raid fingerprints again every 15 minutes and after combat", function()
		local SK, W = setup()
		local RS = SK.RaidSync
		RS:OnLogin()
		W.advance(RS.DIGEST_DELAY + 16)
		local first = RS.stats.sentRD
		assert.is_true(first >= 1)
		-- Combat ends soon after: too early for another one.
		W.fire("PLAYER_REGEN_ENABLED")
		W.advance(RS.RECHECK_WAIT + 1)
		assert.equal(first, RS.stats.sentRD)
		-- 15 minutes on: the ticker sends one.
		W.advance(RS.RECHECK_EVERY)
		assert.equal(first + 1, RS.stats.sentRD)
		-- Combat ends 6 minutes after that: another.
		W.advance(RS.RECHECK_GAP + 60)
		W.fire("PLAYER_REGEN_ENABLED")
		W.advance(RS.RECHECK_WAIT + 1)
		assert.equal(first + 2, RS.stats.sentRD)
		assert.is_true(RS.stats.rechecks >= 2)
	end)

	it("doesn't send while in combat", function()
		local SK, W = setup()
		local RS = SK.RaidSync
		RS.digestAt = W.now - 3600
		W.combat = true
		assert.is_false(RS:Recheck())
		W.combat = false
		assert.is_true(RS:Recheck())
	end)

	it("deletes the raid entries of players no longer in the guild", function()
		local SK, W, ME = setup()
		local B = SK.RaidBoard
		local ev = B:Create({ "barrow" }, W.now + 3 * 86400)
		local board = B:Get()
		assert(B.MergeSignup(board, { e = ev.id, g = QUASHY, s = "y", r = "DPS", u = W.now }, W.now,
			function() return true end))
		assert.is_true(B:SignUp(ev.id, "y", "TANK"))
		board.places[ev.id] = { [QUASHY] = { v = "b", u = W.now, by = ME } }
		board.slots[ev.id] = { [QUASHY] = { n = 1, m = "", u = W.now, by = ME } }
		local before = B.Digest(board)[ev.id]
		table.remove(W.roster, 2)
		SK.Identity:ReadRoster()
		SK.RaidSync:SendDigest()
		assert.is_nil(board.signups[ev.id][QUASHY])
		assert.is_nil(board.places[ev.id][QUASHY])
		assert.is_nil(board.slots[ev.id][QUASHY])
		assert.is_truthy(board.signups[ev.id][ME])
		assert.equal(3, SK.RaidSync.stats.prunedLeft)
		assert.not_equal(before, B.Digest(board)[ev.id])
		-- No roster read yet: nothing deleted.
		assert.equal(0, B.PruneLeft(board, { members = {} }))
		-- A later copy from an older game is refused, not stored.
		local ok, why = B.MergeSignup(board, { e = ev.id, g = QUASHY, s = "y", r = "DPS", u = W.now + 1 }, W.now,
			function(g) return SK.Identity:IsMember(g) end)
		assert.is_false(ok)
		assert.equal("not a member", why)
	end)
end)
