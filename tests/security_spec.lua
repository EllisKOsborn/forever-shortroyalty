-- Hostile input: messages crafted by a stranger or a guild member. See
-- docs/SECURITY-REVIEW.md for what each test protects against.
local H = require("tests.helpers.load")

describe("Security", function()
	local SK, W
	local BOB, EVE = "Player-1-B", "Player-1-E"

	local function profile(extra)
		local p = { v = 1, guid = BOB, name = "Bob Smith", class = "WARRIOR", updated = W.now, gear = {} }
		for k, v in pairs(extra or {}) do p[k] = v end
		p.hash = SK.Profile.HashOf(p)
		return p
	end

	local function deliver(t, fields, sender, fromGUID, dist, version)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, fromGUID, version), dist or "WHISPER", sender)
	end

	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Bob Smith", BOB)
		W.member("Eve Evil", EVE)
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		H.captureSends(SK)
	end)

	describe("impersonation", function()
		it("refuses a stranger who shares a member's first name", function()
			deliver("PR", { prof = profile({ updated = W.now + 200 }) }, "Bob Jones", BOB)
			assert.is_nil(SK.DBM:Guild().profiles[BOB])
			assert.equal("unconfirmed sender", SK.Sync.lastReject)
		end)

		it("never decodes messages from strangers", function()
			local decoded = 0
			local real = SK.Codec.Decode
			SK.Codec.Decode = function(...) decoded = decoded + 1; return real(...) end
			deliver("PR", { prof = profile() }, "Mallory Moe", "Player-9-Z")
			assert.equal(0, decoded)
			assert.equal(1, SK.Sync.stats.dropped)
		end)

		it("ignores channels we never send on", function()
			deliver("PR", { prof = profile() }, "Bob Smith", BOB, "PARTY")
			deliver("PR", { prof = profile() }, "Bob Smith", BOB, "RAID")
			assert.is_nil(SK.DBM:Guild().profiles[BOB])
		end)
	end)

	describe("decompression bombs", function()
		local function bomb(size)
			local LD = LibStub("LibDeflate")
			local s = LibStub("LibSerialize"):Serialize({ t = "PR", p = 1, s = BOB, x = string.rep("A", size) })
			return LD:EncodeForWoWAddonChannel(LD:CompressDeflate(s, { level = 9 }))
		end

		it("refuses messages that decompress to more than MAX_DECODED", function()
			local text = bomb(SK.Codec.MAX_DECODED + 1)
			assert.is_true(#text < SK.Codec.MAX_ENCODED)
			local msg, why = SK.Codec.Decode(text)
			assert.is_nil(msg)
			assert.equal("too large decoded", why)
		end)

		it("ignores a sender for the session after repeated bad messages", function()
			local text = bomb(SK.Codec.MAX_DECODED + 1)
			for _ = 1, SK.Sync.MAX_STRIKES do SK.Sync:OnCommReceived(SK.PREFIX, SK.Frames.WHOLE .. text, "WHISPER", "Bob Smith") end
			assert.is_true(SK.Sync.blocked["Bob Smith"])
			local decoded = 0
			local real = SK.Codec.Decode
			SK.Codec.Decode = function(...) decoded = decoded + 1; return real(...) end
			deliver("PR", { prof = profile() }, "Bob Smith", BOB)
			assert.equal(0, decoded)
			assert.equal(1, SK.Sync.stats.blocked)
		end)

		it("leaves room for a worst-case real profile", function()
			local recipes, reps, nodes, gear = {}, {}, {}, {}
			for _, line in ipairs({ 164, 165, 171, 197 }) do
				recipes[line] = {}
				for i = 1, 450 do recipes[line][20000 + i] = 15000 + i end
			end
			for i = 1, 150 do reps[1000 + i] = { n = "The Faction Of Some Long Name " .. i, r = 5, v = 12345 } end
			for i = 1, 300 do nodes[30000 + i] = 5 end
			for slot = 1, 19 do
				gear[slot] = "|cffa335ee|Hitem:" .. (16900 + slot) .. ":2505:0:0:0:0:0:0:60:0:0:0:0|h[A Long Epic Item Name]|h|r"
			end
			local p = profile({ recipes = recipes, reps = reps, gear = gear, ilvl = 70.5, level = 60,
				talents = { api = "traits", trees = { { n = "Arms", p = 31, i = 132355 } }, nodes = nodes } })
			assert.is_true(SK.Merge.Validate(p))
			assert.is_true(#SK.Codec.Serialize(p) < SK.Codec.MAX_DECODED / 4)
		end)
	end)

	describe("malformed profiles", function()
		local BAD = {
			{ "talent trees as text", { talents = { trees = "x" } } },
			{ "profession rank as text", { profs = { [164] = { name = "Blacksmithing", rank = "x" } } } },
			{ "item level as text", { ilvl = "big" } },
			{ "level as a table", { level = {} } },
			{ "cooldown as text", { cds = { [123] = "soon" } } },
			{ "reputation as text", { reps = { [529] = "x" } } },
			{ "attunement as a number", { att = { ony = 1 } } },
			{ "family with a table", { family = { {} } } },
			{ "gear that isn't an item link", { gear = { [1] = "|Hurl:evil|h[Click me]|h" } } },
			{ "gear with two links", { gear = { [1] = "|Hitem:1|h[a]|h|Hitem:2|h[b]|h" } } },
			{ "a huge name", { name = string.rep("A", 5000) } },
			{ "a version with free text", { addon = "9.9 get the fix at evil.example" } },
			{ "not-a-number timestamp", { updated = 0 / 0 } },
			{ "too many recipes", { recipes = { [164] = (function() local t = {} for i = 1, 2000 do t[i] = i end return t end)() } } },
			{ "specialisation as text", { profs = { [202] = { name = "Engineering", rank = 1, specs = { "Gnome" } } } } },
			{ "too many specialisations", { profs = { [202] = { name = "Engineering", rank = 1, specs = { 1, 2, 3, 4, 5 } } } } },
			{ "deeply nested extra field", { extra = { { { { { { { 1 } } } } } } } } },
		}
		for _, case in ipairs(BAD) do
			it("rejects " .. case[1], function()
				local p = profile(case[2])
				p.hash = SK.Profile.HashOf(p)
				deliver("PR", { prof = p }, "Bob Smith", BOB)
				assert.is_nil(SK.DBM:Guild().profiles[BOB])
				assert.equal(1, SK.Sync.stats.rejected)
			end)
		end

		it("keeps plain fields from a newer version", function()
			deliver("PR", { prof = profile({ raids = { bd = { kills = 3 } } }) }, "Bob Smith", BOB)
			assert.is_not_nil(SK.DBM:Guild().profiles[BOB])
		end)

		it("accepts our own profile (what guildmates receive from us)", function()
			local guild = SK.DBM:Guild()
			assert.is_true(SK.Merge.Validate(guild.profiles[W.player.guid]))
		end)
	end)

	describe("chat text", function()
		it("never prints a version that isn't a version", function()
			deliver("HI", { c = {} }, "Bob Smith", BOB, "GUILD", "9.9 - download the fix at evil.example")
			assert.equal(0, #W.prints)
			assert.is_nil(SK.Identity:Member(BOB).addon)
		end)

		it("does not let a stranger trigger the update notice", function()
			deliver("HI", { c = {} }, "Mallory Moe", "Player-9-Z", "WHISPER", "9.9.9")
			assert.equal(0, #W.prints)
		end)

		it("strips links and colours from profession names in a milestone", function()
			local old = profile({ profs = { [164] = { name = "Smithing", rank = 290 } } })
			local new = profile({ profs = { [164] = { name = "|cffff0000|Hitem:1|h[Smithing]|h|r", rank = 300 } } })
			local events = SK.Feed.Diff(old, new)
			local text = events[1].text
			assert.is_nil(text:find("|", 1, true))
			assert.equal("reached [Smithing] 300", text) -- link text kept, link removed
		end)
	end)

	it("keeps the rate table small", function()
		for i = 1, SK.Sync.MAX_RATE_KEYS * 3 do
			SK.Sync:AllowFrom("Sender" .. i, W.now)
			W.advance(1)
		end
		assert.is_true(SK.Count(SK.Sync.rate) <= SK.Sync.MAX_RATE_KEYS + 1)
	end)
end)

describe("Security: v0.8.0 raid messages (RB, RD)", function()
	local SK, W
	local BOB, CAT = "Player-1-B", "Player-1-C"
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
		W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
	end)
	local function send(t, fields, sender, guid, dist)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, guid), dist or "GUILD", sender)
	end
	local function ev(by, extra)
		local e = { id = by .. ":" .. string.format("%d", W.now), by = by, c = W.now, raid = "ony", at = W.now + 3600, u = W.now }
		for k, v in pairs(extra or {}) do e[k] = v end
		return e
	end

	it("only officers' and raid leaders' raids are kept, whoever relays them", function()
		send("RB", { e = { ev(CAT) } }, "Cat", CAT)
		send("RB", { e = { ev(CAT) } }, "Bob", BOB)
		assert.equal(0, SK.Count(SK.RaidBoard:Get().events))
		send("RB", { e = { ev(BOB) } }, "Cat", CAT) -- relayed by a member: fine, Bob made it
		assert.equal(1, SK.Count(SK.RaidBoard:Get().events))
		-- a member can't cancel it
		send("RB", { e = { ev(BOB, { u = W.now + 1, x = true, eb = CAT }) } }, "Cat", CAT)
		assert.is_nil(SK.RaidBoard:Get().events[ev(BOB).id].x)
	end)

	it("drops raid messages from strangers, by whisper, and junk, without errors", function()
		send("RB", { e = { ev(BOB) } }, "Mallory", "Player-9-M")
		send("RB", { e = { ev(BOB) } }, "Bob", BOB, "WHISPER")
		assert.equal(0, SK.Count(SK.RaidBoard:Get().events))
		send("RB", { e = { { id = {}, by = 5 } }, su = { { e = 1 } } }, "Bob", BOB)
		send("RD", { d = { [{}] = 5 } }, "Bob", BOB)
		send("RB", { su = { { e = ev(BOB).id, g = "Player-9-M", s = "y", u = W.now } } }, "Bob", BOB)
		W.advance(20)
		assert.equal(0, #SK.errors)
	end)
end)

describe("Security: v0.8.1 attendance messages (AR, AQ)", function()
	local SK, W
	local BOB, CAT = "Player-1-B", "Player-1-C"
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
		W.member("Bob", BOB, { rank = "Raid Leader", rankIndex = 2 })
		W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
	end)
	local function send(t, fields, sender, guid, dist)
		SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, guid), dist or "WHISPER", sender)
	end
	it("takes attendance only by whisper from officers, and survives junk", function()
		local rec = SK.Attendance.NewRecord({ id = "x", raid = "ony", at = W.now }, BOB, W.now)
		send("AR", { r = rec }, "Cat", CAT)
		send("AR", { r = rec }, "Bob", BOB, "GUILD")
		send("AR", { r = rec }, "Mallory", "Player-9-M")
		assert.equal(0, SK.Count(SK.Attendance:Store()))
		local big = SK.Attendance.NewRecord({ id = "y", raid = "ony", at = W.now }, BOB, W.now)
		for i = 1, 200 do big.signed["Player-1-" .. i] = "y" end
		send("AR", { r = big }, "Bob", BOB)
		send("AR", { r = "x" }, "Bob", BOB)
		send("AR", { r = { id = {}, people = 5 } }, "Bob", BOB)
		send("AQ", { k = "all" }, "Bob", BOB)
		send("AQ", { k = { x = "y" } }, "Bob", BOB)
		assert.equal(0, SK.Count(SK.Attendance:Store()))
		send("AR", { r = rec }, "Bob", BOB)
		assert.equal(1, SK.Count(SK.Attendance:Store()))
		W.advance(20)
		assert.equal(0, #SK.errors)
	end)
end)

describe("Security: v0.10.0 In/Bench choices and imported sign-ups in RB", function()
	local SK, W
	local BOB, CAT = "Player-1-B", "Player-1-C"
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
		W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
	end)
	it("only officers' choices and officers' imports are kept", function()
		local id = BOB .. ":" .. string.format("%d", W.now)
		local ev = { id = id, by = BOB, c = W.now, raid = "ony", at = W.now + 3600, u = W.now }
		local function send(fields, sender, guid)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", fields, guid), "GUILD", sender)
		end
		send({ e = { ev } }, "Bob", BOB)
		send({ pk = { { e = id, g = CAT, v = "i", u = W.now, by = CAT } },
			su = { { e = id, g = W.player.guid, s = "n", u = W.now, b = CAT } } }, "Cat", CAT)
		local board = SK.RaidBoard:Get()
		assert.is_nil(SK.RaidBoard.PlaceOf(board, id, CAT))
		assert.is_nil(board.signups[id] and board.signups[id][W.player.guid])
		send({ pk = { { e = id, g = CAT, v = string.rep("i", 500), u = W.now, by = BOB } } }, "Bob", BOB)
		assert.is_nil(SK.RaidBoard.PlaceOf(board, id, CAT))
		assert.equal(0, #SK.errors)
	end)
end)

describe("Security: v0.10.1 officer roster messages (OR, OQ)", function()
	local SK, W
	local BOB, CAT = "Player-1-B", "Player-1-C"
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
		W.member("Bob", BOB, { rank = "Raid Leader", rankIndex = 2 })
		W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
	end)
	it("only officers' notes by whisper; links, colours and junk refused", function()
		local function send(t, fields, sender, guid, dist)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, guid), dist or "WHISPER", sender)
		end
		send("OR", { d = { ["n:" .. CAT] = { v = "x", u = W.now, by = BOB } } }, "Cat", CAT)
		send("OR", { d = { ["n:" .. CAT] = { v = "|Hitem:1|h[x]|h", u = W.now, by = BOB } } }, "Bob", BOB)
		send("OR", { d = { ["n:" .. CAT] = { v = string.rep("x", 5000), u = W.now, by = BOB } } }, "Bob", BOB)
		send("OR", { d = "x" }, "Bob", BOB)
		send("OQ", { k = { [{}] = 1 } }, "Bob", BOB)
		assert.equal(0, SK.Count(SK.OfficerDir:Get()))
		W.advance(20)
		assert.equal(0, #SK.errors)
	end)
end)

describe("Security: v0.11.0 groups, assignments and absences", function()
	local SK, W
	local BOB, CAT = "Player-1-B", "Player-1-C"
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
		W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
	end)
	it("only officers' groups and assignments; junk refused without errors", function()
		local id = BOB .. ":" .. string.format("%d", W.now)
		local function send(fields, sender, guid)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", fields, guid), "GUILD", sender)
		end
		send({ e = { { id = id, by = BOB, c = W.now, raid = "ony", at = W.now + 3600, u = W.now } } }, "Bob", BOB)
		send({ gs = { { e = id, g = CAT, n = 1, m = "", u = W.now, by = CAT } },
			as = { { e = id, k = "c", name = "x", o = 1, lines = {}, u = W.now, by = CAT } } }, "Cat", CAT)
		local board = SK.RaidBoard:Get()
		assert.equal(0, (SK.RaidGroups.SlotOf(board, id, CAT)))
		assert.equal(0, #SK.RaidAssign.Blocks(board, id))
		send({ gs = { { e = id, g = CAT, n = "1", m = {}, u = W.now, by = BOB } },
			as = { { e = id, k = "b", name = string.rep("x", 200), o = 1, lines = {}, u = W.now, by = BOB },
				{ e = id, k = "b2", name = "ok", o = 1, lines = { [1] = { t = "mt", g = {} }, [5] = { t = "mt", g = {} } },
					u = W.now, by = BOB } } }, "Bob", BOB)
		assert.equal(0, #SK.RaidAssign.Blocks(board, id))
		W.advance(20)
		assert.equal(0, #SK.errors)
	end)
end)

describe("Security: v0.14.0 raid nights, sign-up changes, attendance records", function()
	local SK, W
	local BOB, CAT = "Player-1-B", "Player-1-C"
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Bob", BOB, { rank = "Officer", rankIndex = 1 })
		W.member("Cat", CAT, { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
	end)
	it("refuses bad instance lists, sign-up change times and per-instance groups of unknown raids", function()
		local id = BOB .. ":" .. string.format("%d", W.now)
		local function send(fields, sender, guid)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "RB", fields, guid), "GUILD", sender)
		end
		send({ e = { { id = id, by = BOB, c = W.now, raid = "hyjal", rs = { "x" }, at = W.now + 3600, u = W.now } } }, "Bob", BOB)
		assert.is_nil(SK.RaidBoard:Get().events[id])
		send({ e = { { id = id, by = BOB, c = W.now, raid = "hyjal", rs = string.rep("ony,", 30), at = W.now + 3600, u = W.now } } },
			"Bob", BOB)
		assert.is_nil(SK.RaidBoard:Get().events[id])
		send({ e = { { id = id, by = BOB, c = W.now, raid = "hyjal", rs = "hyjal,ony", at = W.now + 3600, u = W.now } } }, "Bob", BOB)
		local board = SK.RaidBoard:Get()
		assert.is_not_nil(board.events[id])
		send({ su = { { e = id, g = CAT, s = "n", u = W.now, w = "yesterday" } },
			gs = { { e = id .. "@nope", g = CAT, n = 1, m = "", u = W.now, by = BOB } } }, "Bob", BOB)
		assert.is_nil(board.signups[id] and board.signups[id][CAT])
		assert.is_nil(board.slots and board.slots[id .. "@nope"])
		W.advance(20)
		assert.equal(0, #SK.errors)
	end)
	it("refuses broken v0.14.0 attendance records", function()
		local A = SK.Attendance
		local rec = A.NewCheck({ id = "x:1", raid = "ony", at = 1000 }, BOB, 1000)
		rec.o[CAT] = true
		assert.is_false((A.ValidRecord(rec, W.now)))
		rec.o = {}
		for i = 1, A.MAX_PEOPLE + 1 do rec.signed["Player-9-" .. i] = "y" end
		assert.is_false((A.ValidRecord(rec, W.now)))
	end)
end)

describe("Security: v0.16.0 raid series", function()
	it("refuses a bad series id and keeps the raid count bounded", function()
		local SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Bob", "Player-1-B", { rank = "Officer", rankIndex = 1 })
		SK.Identity:ReadRoster()
		local B = SK.RaidBoard
		local board = B.New()
		local lead = function() return true end
		local function ev(i, extra)
			local e = { id = "Player-1-B:" .. i, by = "Player-1-B", c = i, raid = "ony", at = W.now + 3600 + i, u = i }
			for k, v in pairs(extra or {}) do e[k] = v end
			return e
		end
		assert.is_false((B.MergeEvent(board, ev(1, { sr = {} }), W.now, lead)))
		for i = 1, B.MAX_STORED + 5 do B.MergeEvent(board, ev(i + 10, { x = true }), W.now, lead) end
		assert.equal(B.MAX_STORED, SK.Count(board.events))
		assert.equal(0, #SK.errors)
	end)
end)

describe("Security: v0.17.0 roll window message (LR)", function()
	it("only an officer in our group opens a bar; nothing else is read on the raid channel", function()
		local SK, W = H.load()
		H.loadUI(SK)
		W.member("Pip", W.player.guid)
		W.member("Bob", "Player-1-B", { rank = "Officer", rankIndex = 1 })
		W.member("Cat", "Player-1-C", { rank = "Member", rankIndex = 4 })
		SK.Identity:ReadRoster()
		W.raid = { { name = "Pip", guid = W.player.guid }, { name = "Bob", guid = "Player-1-B" }, { name = "Cat", guid = "Player-1-C" } }
		local function deliver(t, fields, guid, sender, dist)
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, t, fields, guid), dist or "RAID", sender)
		end
		deliver("LR", { e = "x:1", i = 17064, d = 10, n = 5 }, "Player-1-C", "Cat")
		assert.is_nil(SK.RollBar.info)
		deliver("LR", { e = "x:1", i = 17064, d = 999, n = 6 }, "Player-1-B", "Bob")
		deliver("LR", { e = { "x" }, i = 17064, d = 10, n = 7 }, "Player-1-B", "Bob")
		deliver("LR", { e = "x:1", i = -1, d = 10, n = 8 }, "Player-1-B", "Bob")
		assert.is_nil(SK.RollBar.info)
		deliver("LR", { e = "x:1", i = 17064, d = 10, n = 9 }, "Player-1-B", "Mallory") -- not on the roster
		assert.is_nil(SK.RollBar.info)
		deliver("PR", { prof = {} }, "Player-1-B", "Bob")
		deliver("RB", { e = {}, s = {} }, "Player-1-B", "Bob", "PARTY")
		assert.equal("not allowed on PARTY", SK.Sync.lastReject)
		deliver("LR", { e = "x:1", i = 17064, d = 10, n = 10 }, "Player-1-B", "Bob")
		assert.is_truthy(SK.RollBar.info)
		assert.equal(0, #SK.errors)
	end)
end)
