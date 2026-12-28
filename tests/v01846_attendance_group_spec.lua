-- v0.18.46 (owner, 21 Dec: "why does it say 20 ppl for BD last week when we
-- had to take 2 pugs?" and "weren't we 19 ppl last hyjal? Since we pugged
-- the warlock"): attendance was only "signed up and online at the start".
-- "Came" is now called Online, and a checking officer in the raid group
-- also counts who is in it (Group), pugs included.
local H = require("tests.helpers.load")

local BOB, CAT, DAN, EVE, FAY = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E", "Player-1-F"

local function setup()
	local SK, W = H.load()
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Bob", BOB, { rank = "Raider", rankIndex = 3 })
	W.member("Cat", CAT, { rank = "Raider", rankIndex = 3 })
	W.member("Dan", DAN, { rank = "Raider", rankIndex = 3 })
	W.member("Eve", EVE, { rank = "Raider", rankIndex = 3 })
	W.member("Fay", FAY, { rank = "Alt", rankIndex = 5 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

local function rowOf(rows, guid)
	for _, r in ipairs(rows) do if r.guid == guid then return r end end
end

describe("v0.18.46 attendance counts the raid group", function()
	it("reads guild members and pugs from my raid group (pure)", function()
		local SK = setup()
		local A = SK.Attendance
		local members = SK.DBM:Guild().members
		local signups = { [BOB] = { s = "y" }, [CAT] = { s = "y" }, [DAN] = { s = "t" } }
		local g = A.ReadGroup({
			{ name = "Bob", guid = BOB }, { name = "Cat", guid = CAT },
			{ name = "Zed|cff Pug", guid = "Player-2-Z" }, { name = "Yan", guid = "Player-2-Y" },
		}, members, signups, {})
		assert.same({ [BOB] = true, [CAT] = true }, g.guild)
		assert.same({ ["Zedcff Pug"] = true, Yan = true }, g.pugs) -- no "|" kept
		-- Not in a raid group.
		local none, why = A.ReadGroup({}, members, signups, {})
		assert.is_nil(none)
		assert.equal("not in a raid group", why)
		-- Another raid's group (two raids at once): most of its guild members
		-- didn't sign up for this one.
		local other, why2 = A.ReadGroup({ { name = "Eve", guid = EVE }, { name = "Fay", guid = FAY },
			{ name = "Bob", guid = BOB } }, members, signups, {})
		assert.is_nil(other)
		assert.equal("another raid's group", why2)
		-- An alt in the group counts for the linked character that signed up.
		local alt = A.ReadGroup({ { name = "Fay", guid = FAY }, { name = "Bob", guid = BOB } }, members, signups,
			{ [FAY] = { main = EVE }, [EVE] = { main = EVE } })
		-- Eve didn't sign up: Fay stays Fay (half the group signed up is enough).
		assert.same({ [FAY] = true, [BOB] = true }, alt.guild)
		signups[EVE] = { s = "y" }
		alt = A.ReadGroup({ { name = "Fay", guid = FAY }, { name = "Bob", guid = BOB } }, members, signups,
			{ [FAY] = { main = EVE }, [EVE] = { main = EVE } })
		assert.same({ [EVE] = true, [BOB] = true }, alt.guild)
		-- No GUID from the game: the name finds the member.
		local byName = A.ReadGroup({ { name = "Cat" } }, members, signups, {}, function(n)
			return n == "Cat" and CAT or nil
		end)
		assert.same({ [CAT] = true }, byName.guild)
	end)

	it("BD with 2 pugs: Online 4, Group 4 guild members + 2 pugs", function()
		local SK, W = setup()
		local B, A = SK.RaidBoard, SK.Attendance
		local e = B:Create("barrow", W.now + 3600)
		B:Get().signups[e.id] = {
			[W.player.guid] = { s = "y", u = W.now },
			[BOB] = { s = "y", u = W.now },
			[CAT] = { s = "y", u = W.now },  -- online, but not taken
			[DAN] = { s = "t", u = W.now },
			[EVE] = { s = "y", u = W.now },  -- comes on her alt Fay
		}
		SK.DBM:Guild().profiles[EVE] = { family = { FAY } }
		SK.DBM:Guild().profiles[FAY] = { family = { EVE } }
		for _, x in ipairs(W.roster) do if x.guid == EVE then x.online = false end end
		SK.Identity:ReadRoster()
		W.raid = {
			{ name = "Pip", guid = W.player.guid }, { name = "Bob", guid = BOB }, { name = "Dan", guid = DAN },
			{ name = "Fay", guid = FAY }, { name = "Pug One", guid = "Player-9-1" }, { name = "Pug Two", guid = "Player-9-2" },
		}
		A:Tick(e.at - 60)
		A:Tick(e.at + 10)
		A:Tick(e.at + A.LATE_FOR + 30) -- closes it
		local rec = A:Store()[e.id]
		assert.is_nil(A.lastGroupWhy)
		local rows = A.Rows(rec)
		assert.is_true(rowOf(rows, BOB).inGroup)
		assert.is_false(rowOf(rows, CAT).inGroup)
		assert.equal("full", rowOf(rows, CAT).result) -- not taken, still there at the start
		assert.equal("missed", rowOf(rows, EVE).result) -- came on her alt (v0.19.0: no credit)
		assert.is_true(rowOf(rows, EVE).otherChar)
		assert.is_true(rowOf(rows, EVE).inGroup)
		local c = A.GroupCounts(rec, rows)
		assert.same({ true, 4, 4, 2, 6, 1, 0 }, { c.has, c.online, c.guild, c.pugs, c.total, c.notIn, c.noSignup })
		assert.same({ "Pug One", "Pug Two" }, c.pugNames)
		-- The page shows both numbers.
		H.loadUI(SK)
		local RT = SK.RaidsTab
		assert.equal("Online", RT.RECORD_COLUMNS[3].title)
		assert.equal("Group", RT.RECORD_COLUMNS[4].title)
		local lines = RT.GroupLines(c)
		assert.equal("In the raid group: 6 (4 guild members, 2 pugs)", lines[2])
		assert.equal("Online but not in the group: 1", lines[3])
		assert.equal("Pugs: Pug One, Pug Two", lines[4])
		assert.truthy(RT.GroupCell(rowOf(rows, CAT)):find("no"))
		assert.truthy(RT.RecordingText(nil, W.now, rec):find("in the group: 6 (2 pugs)", 1, true))
		SK.DB.officer[W.player.guid] = true
		SK.DB.settings.raidsView = "attendance"
		SK.MainFrame:Open("raids")
		assert.equal(0, #SK.errors)
	end)

	it("lists someone in the group without a sign-up as there", function()
		local SK = setup()
		local A = SK.Attendance
		local rec = A.NewCheck({ id = "X:1", raid = "hyjal", at = 1000 }, BOB, 1000)
		A.AddCheck(rec, 1000, { [BOB] = true, [CAT] = true }, { [CAT] = { name = "Cat", class = "MAGE" } },
			{ [BOB] = { s = "y" } }, nil, { guild = { [BOB] = true, [CAT] = true }, pugs = { Warlock = true } })
		local rows = A.Rows(rec)
		local cat = rowOf(rows, CAT)
		assert.is_true(cat.noSignup)
		assert.equal("full", cat.result)
		assert.equal("Cat", cat.name)
		local c = A.GroupCounts(rec, rows)
		assert.same({ 1, 2, 1, 3, 1 }, { c.online, c.guild, c.pugs, c.total, c.noSignup })
		-- Totals still add up.
		for _, t in ipairs(A.Totals({ rec })) do
			assert.equal(t.raids, t.full + t.late + t.missed + t.maybe + t.declined)
		end
	end)

	it("without a group seen, Group is a dash and nothing else changes", function()
		local SK = setup()
		local A = SK.Attendance
		local rec = A.NewCheck({ id = "X:2", raid = "ony", at = 1000 }, BOB, 1000)
		A.AddCheck(rec, 1000, { [BOB] = true }, {}, { [BOB] = { s = "y" }, [CAT] = { s = "y" } })
		local rows = A.Rows(rec)
		assert.is_nil(rowOf(rows, BOB).inGroup)
		local c = A.GroupCounts(rec, rows)
		assert.is_false(c.has)
		assert.equal(1, c.online)
		H.loadUI(SK)
		assert.equal("No raid group seen: no checking officer was in this raid's group.", SK.RaidsTab.GroupLines(c)[2])
	end)

	it("merges two officers' groups and survives older versions", function()
		local SK = setup()
		local A = SK.Attendance
		local function rec(group, u)
			local r = A.NewCheck({ id = "X:3", raid = "barrow", at = 1000 }, BOB, 1000)
			A.AddCheck(r, 1000, {}, {}, { [BOB] = { s = "y" }, [CAT] = { s = "y" } }, nil, group)
			r.u = u
			return r
		end
		local mine = rec({ guild = { [BOB] = true }, pugs = { A1 = true } }, 1000)
		local theirs = A.Copy(rec({ guild = { [CAT] = true }, pugs = { A1 = true, B2 = true } }, 1001))
		assert.is_true(A.ValidRecord(theirs, 2000))
		local out = A.Merge(mine, theirs)
		assert.same({ [BOB] = "s", [CAT] = "s" }, out.gs)
		assert.same({ A1 = true, B2 = true }, out.pn) -- the same pug counted once
		-- An older version's copy has neither: ours stays.
		local old = A.Copy(rec(nil, 1002))
		old.gs, old.pn = nil, nil
		assert.is_true(A.ValidRecord(old, 2000))
		out = A.Merge(out, old)
		assert.same({ A1 = true, B2 = true }, out.pn)
	end)

	it("refuses bad group data", function()
		local SK = setup()
		local A = SK.Attendance
		local function base()
			local r = A.NewCheck({ id = "X:4", raid = "ony", at = 1000 }, BOB, 1000)
			A.AddCheck(r, 1000, {}, {}, { [BOB] = { s = "y" } })
			return A.Copy(r)
		end
		local r = base(); r.gs = { [BOB] = "x" }
		assert.is_false((A.ValidRecord(r, 2000)))
		r = base(); r.gs = "nope"
		assert.is_false((A.ValidRecord(r, 2000)))
		r = base(); r.pn = { ["|cffff0000Evil|r"] = true }
		assert.is_false((A.ValidRecord(r, 2000)))
		r = base(); r.pn = {}
		for i = 1, A.MAX_PUGS + 1 do r.pn["Pug" .. i] = true end
		assert.is_false((A.ValidRecord(r, 2000)))
		r = base(); r.pn = { Fine = true }
		assert.is_true(A.ValidRecord(r, 2000))
	end)

	it("fits every header in the attendance lists at every width", function()
		local SK, W = setup()
		H.loadUI(SK)
		local Theme, RT = SK.Theme, SK.RaidsTab
		for _, w in ipairs({ "normal", "wide", "wider" }) do
			Theme.SetWidth(w)
			for _, cols in ipairs({ { RT.RECORD_COLUMNS, RT.ATT_LEFT_W }, { RT.PEOPLE_COLUMNS, RT.ATT_RIGHT_W } }) do
				local total = 0
				for _, c in ipairs(cols[1]) do
					total = total + c.width
					assert.is_true(c.width - 2 * RT.ATT_PAD >= #c.title * W.STUB_CHAR_W, w .. " " .. c.title)
				end
				assert.equal(cols[2] - Theme.SPACE.m, total, w)
			end
		end
		Theme.SetWidth("normal")
	end)
end)
