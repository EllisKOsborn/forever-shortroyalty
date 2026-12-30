-- v0.19.14 (owner, 30 Dec): "When we move people around in the group maker,
-- we really need it to update quicker." A change waited for 3 quiet
-- seconds, and every further move started that wait again, so the others
-- saw nothing until the officer stopped.
local H = require("tests.helpers.load")

local BOB = "Player-1-B"
local function raider(i) return "Player-1-R" .. i end

local function setup()
	local SK, W = H.load()
	H.loadUI(SK)
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stone", BOB, { rank = "Officer", rankIndex = 1, class = "WARRIOR" })
	for i = 1, 20 do W.member("Raider " .. i, raider(i), { class = "MAGE" }) end
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	SK.DB.officer[W.player.guid] = true
	local e = SK.RaidBoard:Create("hyjal", W.now + 86400)
	local list = {}
	for i = 1, 20 do list[raider(i)] = { s = "y", r = i <= 2 and "TANK" or i <= 6 and "HEALER" or "DPS", u = W.now } end
	SK.RaidBoard:Get().signups[e.id] = list
	W.advance(10) -- the new raid itself has gone out
	return SK, W, e, H.captureSends(SK)
end

local function slotsSent(sent)
	local out = {}
	for _, x in ipairs(sent) do
		if x.msg.t == "RB" then for _, s in ipairs(x.msg.gs) do out[s.g] = s.n end end
	end
	return out
end

describe("v0.19.14 a move reaches the others at once", function()
	it("goes out within half a second, without waiting for the 2-second tick", function()
		local SK, W, e, sent = setup()
		SK.RaidGroups:Move(e.id, raider(1), { kind = "group", n = 2 })
		W.advance(0.5)
		assert.equal(1, #sent)
		assert.equal(2, slotsSent(sent)[raider(1)])
	end)

	it("keeps sending while the officer keeps moving people", function()
		local SK, W, e, sent = setup()
		for i = 1, 10 do
			SK.RaidGroups:Move(e.id, raider(i), { kind = "group", n = i <= 5 and 1 or 2 })
			W.advance(1)
			-- Nobody is ever more than the gap and the short wait behind.
			local seen = slotsSent(sent)
			for k = 1, i - math.ceil(SK.RaidSync.SEND_GAP) do assert.is_not_nil(seen[raider(k)], "move " .. k .. " after " .. i) end
		end
		W.advance(3)
		assert.equal(10, SK.Count(slotsSent(sent)))
		assert.is_true(#sent <= 6, #sent .. " messages")
	end)

	it("stays well under what other games accept from one player in a minute", function()
		local SK, W, e, sent = setup()
		for i = 1, 240 do
			SK.RaidGroups:Move(e.id, raider(1), { kind = "group", n = i % 4 + 1 })
			W.advance(0.25)
		end
		assert.is_true(#sent <= SK.Sync.RATE_MAX * 0.6, #sent .. " messages in a minute")
	end)

	it("in combat it waits, then goes out as one message with the latest places", function()
		local SK, W, e, sent = setup()
		SK.RaidSync:OnLogin()
		W.combat = true
		SK.RaidGroups:Move(e.id, raider(1), { kind = "group", n = 1 })
		W.advance(5)
		SK.RaidGroups:Move(e.id, raider(1), { kind = "group", n = 3 })
		W.advance(5)
		assert.equal(0, #sent)
		W.combat = false
		W.advance(2.5)
		assert.equal(1, #sent)
		assert.equal(3, slotsSent(sent)[raider(1)])
	end)

	it("doesn't hurry the answers to someone else's question", function()
		local SK, W, e, sent = setup()
		SK.RaidSync.heard = {}
		SK.RaidSync:Queue({ "S:" .. e.id .. "|" .. raider(9) }, "answer")
		SK.RaidGroups:Move(e.id, raider(1), { kind = "group", n = 1 })
		W.advance(0.5)
		assert.equal(1, #sent)
		assert.equal(0, #sent[1].msg.su)
	end)
end)

describe("v0.19.14 the Groups page", function()
	local SK, W, e, RT, draws
	before_each(function()
		SK, W, e = setup()
		RT = SK.RaidsTab
		SK.DB.settings.raidsView = "groups"
		SK.MainFrame:Open("raids")
		RT.selected = e.id
		RT:Refresh()
		draws = 0
		local draw = RT.RefreshGroups
		RT.RefreshGroups = function(...) draws = draws + 1; return draw(...) end
	end)

	local function fromBob(g, n, u)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", {
			pk = { { e = e.id, g = g, v = "i", u = u, by = BOB } },
			gs = { { e = e.id, g = g, n = n, m = "", u = u, by = BOB } } }, BOB), "GUILD", "Bob Stone")
	end

	it("draws once for a drop, a swap and an Auto-fill", function()
		RT.carry = { guid = raider(1), name = "a" }
		RT:DropOn({ kind = "group", n = 1 })
		assert.equal(1, draws)
		draws, RT.carry = 0, { guid = raider(2), name = "b" }
		RT:DropOn({ kind = "group", n = 1 }, raider(1))
		assert.equal(1, draws)
		assert.equal(raider(2), RT.grpLayout.groups[1][1].guid)
		draws = 0
		local placed = SK.RaidGroups:Fill(e.id, "hyjal")
		assert.is_true(placed > 10)
		assert.equal(1, draws)
		draws = 0
		SK.RaidGroups:Reset(e.id, "hyjal")
		assert.equal(1, draws)
	end)

	it("a refused drop still redraws and says why", function()
		for i = 1, 5 do SK.RaidGroups:Move(e.id, raider(i), { kind = "group", n = 1 }) end
		draws, RT.carry = 0, { guid = raider(6), name = "f" }
		RT:DropOn({ kind = "group", n = 1 })
		assert.equal(1, draws)
		assert.is_nil(RT.carry)
	end)

	it("shows another officer's move within a third of a second, also while more arrive", function()
		fromBob(raider(1), 4, W.now + 1)
		W.advance(0.3)
		assert.equal(1, #RT.grpLayout.groups[4])
		for i = 2, 5 do fromBob(raider(i), 4, W.now + 1); W.advance(0.15) end
		assert.is_true(#RT.grpLayout.groups[4] >= 3)
	end)

	it("doesn't redraw under a drag; the drop shows everything", function()
		RT:StartCarry(RT.grpLayout.available[1], true)
		draws = 0
		fromBob(raider(20), 4, W.now + 1)
		W.advance(1)
		assert.equal(0, draws)
		RT:StopDrag() -- on nothing
		assert.equal(1, draws)
		assert.equal(1, #RT.grpLayout.groups[4])
	end)
end)

describe("v0.19.14 SK:Batch", function()
	it("fires a message once at the end, not at all if nothing did, and survives an error", function()
		local SK = H.load()
		local n = 0
		SK:On("X", function() n = n + 1 end)
		local a, b = SK:Batch("X", function(v)
			SK:Fire("X")
			SK:Batch("X", function() SK:Fire("X") end)
			assert.equal(0, n)
			return v, nil
		end, 7)
		assert.equal(1, n)
		assert.equal(7, a)
		assert.is_nil(b)
		SK:Batch("X", function() end)
		assert.equal(1, n)
		assert.has_error(function() SK:Batch("X", function() SK:Fire("X"); error("boom", 0) end) end, "boom")
		assert.equal(2, n)
		SK:Fire("X")
		assert.equal(3, n)
	end)
end)
