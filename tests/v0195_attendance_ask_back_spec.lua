-- v0.19.5: attendance records catch up both ways. An officer already
-- online never got the records another officer brought when they logged in
-- later (AQ was answered, never asked back). Same fix as the officer
-- roster's OQ (tests/v0195_first_ten_spec.lua).
local H = require("tests.helpers.load")

local BOB, CAT = "Player-1-BOB", "Player-1-CAT"

describe("v0.19.5 attendance records reach every officer", function()
	local SK, W, A, AS, sent
	local function deliver(t, body, sender, guid)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, body, guid or BOB), "WHISPER", sender or "Bob Stone")
	end
	-- One flush only sends a few messages: empty the whole queue.
	local function flush()
		while #SK.Sync.queue > 0 do
			local n = #SK.Sync.queue
			SK.Sync:Flush()
			assert.is_true(#SK.Sync.queue < n, "the queue is stuck")
		end
	end
	-- AQs sent since the last call.
	local function asked()
		flush()
		local n = 0
		for _, m in ipairs(sent) do
			if m.msg.t == "AQ" then
				n = n + 1
				assert.equal("WHISPER", m.dist)
				assert.equal("Bob Stone", m.target)
			end
		end
		for i = #sent, 1, -1 do sent[i] = nil end
		return n
	end
	-- A finished record of a raid that started `ago` seconds ago.
	local function record(id, ago, snaps)
		local at = W.now - ago
		local rec = A.NewCheck({ id = id, raid = "ony", at = at }, BOB, at)
		rec.people[CAT] = { name = "Cat Fern", class = "MAGE" }
		rec.signed[CAT], rec.o[CAT] = "y", "s"
		rec.snaps, rec.u, rec.ended = snaps or 10, at + A.LATE_FOR, at + A.LATE_FOR
		return rec
	end
	before_each(function()
		SK, W = H.load()
		A, AS = SK.Attendance, SK.AttendanceSync
		W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
		W.member("Bob Stone", BOB, { rank = "Officer", rankIndex = 1 })
		W.member("Cat Fern", CAT, { rank = "Member", rankIndex = 5 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		SK.Identity:Member(BOB).addonSeen = W.now
		sent = H.captureSends(SK)
	end)

	it("an officer who logs in later with a record we lack is asked for it", function()
		local theirs = record("r1", 86400)
		deliver("AQ", { k = AS.Summary({ r1 = theirs }) })
		assert.equal(1, asked())
		deliver("AR", { r = theirs })
		assert.equal(10, A:Store().r1.snaps)
		-- Nothing left to ask for, however long ago we asked.
		W.advance(AS.ASK_BACK)
		deliver("AQ", { k = AS.Summary({ r1 = theirs }) })
		assert.equal(0, asked())
	end)

	it("the question lists what we hold, so only the difference comes back", function()
		A:Store().mine = record("mine", 86400, 7)
		deliver("AQ", { k = { r1 = { s = 1, u = W.now } } })
		flush()
		local q
		for _, m in ipairs(sent) do if m.msg.t == "AQ" then q = m.msg end end
		assert.is_table(q)
		assert.same({ mine = { s = 7, u = A:Store().mine.u } }, q.k)
	end)

	it("asks for a copy with more checks", function()
		local rec = record("r1", 86400)
		A:Store().r1 = rec
		deliver("AQ", { k = { r1 = { s = rec.snaps + 1, u = rec.u } } })
		assert.equal(1, asked())
	end)

	it("asks for a copy changed later", function()
		local rec = record("r1", 86400)
		A:Store().r1 = rec
		deliver("AQ", { k = { r1 = { s = rec.snaps, u = rec.u + 1 } } })
		assert.equal(1, asked())
	end)

	it("doesn't ask when our copy is as good or better", function()
		local rec = record("r1", 86400)
		A:Store().r1 = rec
		deliver("AQ", { k = { r1 = { s = rec.snaps, u = rec.u } } })
		deliver("AQ", { k = { r1 = { s = rec.snaps - 1, u = rec.u - 1 } } })
		deliver("AQ", { k = {} })
		assert.equal(0, asked())
	end)

	it("asks the same officer back once per ASK_BACK", function()
		local k = { r1 = { s = 10, u = W.now } }
		for _ = 1, 3 do
			deliver("AQ", { k = k })
			W.advance(10)
			flush()
		end
		assert.equal(1, asked())
		W.advance(AS.ASK_BACK)
		deliver("AQ", { k = k })
		assert.equal(1, asked())
	end)

	it("doesn't ask back an officer we just asked: their records are on the way", function()
		assert.equal(1, AS:SendQuery())
		assert.equal(1, asked())
		deliver("AQ", { k = { r1 = { s = 10, u = W.now } } })
		assert.equal(0, asked())
		W.advance(AS.ASK_BACK)
		deliver("AQ", { k = { r1 = { s = 10, u = W.now } } })
		assert.equal(1, asked())
	end)

	it("ignores times in the future, wrong types and members", function()
		deliver("AQ", { k = {
			future = { s = 10, u = W.now + 1e6 },
			forever = { s = 10, u = math.huge },
			endless = { s = math.huge, u = W.now },
			nan = { s = 0 / 0, u = 0 / 0 },
			below = { s = -1, u = W.now },
			text = { s = "10", u = "10" },
			noTime = { s = 10 },
			noChecks = { u = W.now },
			flat = 5,
			[7] = { s = 10, u = W.now },
			[""] = { s = 10, u = W.now },
			[("x"):rep(81)] = { s = 10, u = W.now },
		} })
		deliver("AQ", { k = { r1 = { s = 10, u = W.now } } }, "Cat Fern", CAT)
		assert.equal(0, asked())
		assert.equal(0, #SK.errors)
	end)

	it("a full store isn't filled with records older than everything we keep", function()
		local store = A:Store()
		for i = 1, A.MAX_RECORDS do store["r" .. i] = record("r" .. i, i * 86400) end
		local old = record("old", (A.MAX_RECORDS + 1) * 86400)
		deliver("AQ", { k = AS.Summary({ old = old }) })
		assert.equal(0, asked())
		-- A better copy of the oldest one we keep, or a newer raid: yes.
		local oldest = store["r" .. A.MAX_RECORDS]
		assert.is_true(AS.TheyHaveNewer(store, { [oldest.id] = { s = oldest.snaps + 1, u = oldest.u } }, W.now))
		deliver("AQ", { k = AS.Summary({ new = record("new", 3600) }) })
		assert.equal(1, asked())
		-- With room left, the old one is wanted too.
		store.r1 = nil
		assert.is_true(AS.TheyHaveNewer(store, AS.Summary({ old = old }), W.now))
	end)
end)
