-- v0.19.12 (owner, 28 Dec: "why can people roll on the item as MS if
-- someone has soft reserved it? doesn't make sense for it to even come up
-- with the pop-up for them right?"): a reserved item is rolled for by its
-- reservers only; it opens to everyone when none of them is there or rolls.
local H = require("tests.helpers.load")

local ME
local BOB, CAT, DAN = "Player-1-B", "Player-1-C", "Player-1-D"
local DEATHBRINGER, SHARD = 17068, 17064

local function setup()
	local SK, W = H.load()
	ME = W.player.guid
	W.member("Pip", ME, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2 })
	W.member("Cat Nip", CAT, { rank = "Member", rankIndex = 4 })
	W.member("Dan Dee", DAN, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	local e = { id = BOB .. ":" .. W.now, by = BOB, c = W.now, raid = "ony", at = W.now + 1800, u = W.now }
	assert(SK.RaidBoard.MergeEvent(SK.RaidBoard:Get(), e, W.now, function() return true end))
	W.raid = { { name = "Pip", guid = ME }, { name = "Bob Stout", guid = BOB }, { name = "Cat Nip", guid = CAT },
		{ name = "Dan Dee", guid = DAN } }
	return SK, W, e.id
end

local function reserve(SK, W, id, who, items)
	local R = SK.Reserves
	assert(R.MergePick(R:Get(), { e = id, g = who, i = items, u = W.now },
		{ now = W.now, raidExists = R.RaidExists, canWrite = function() return true end }))
end

describe("v0.19.12 who a roll is for (pure)", function()
	it("the reservers in the group; not one who has their copy; nobody left = everyone", function()
		local LN = setup().LootNight
		local list = { { guid = BOB, count = 1 }, { guid = CAT, count = 2 }, { guid = DAN, count = 1 } }
		local here = { [BOB] = true, [CAT] = true }
		local only, used = LN.RollFor(list, here, {}, DEATHBRINGER)
		assert.same({ [BOB] = true, [CAT] = true }, only)
		assert.same({}, used)
		local awards = { { i = DEATHBRINGER, g = BOB, id = "a" }, { i = DEATHBRINGER, g = CAT, id = "b" },
			{ i = SHARD, g = CAT, id = "c" } }
		only, used = LN.RollFor(list, here, awards, DEATHBRINGER) -- Cat reserved it twice
		assert.same({ [CAT] = true }, only)
		assert.same({ [BOB] = true }, used)
		only = LN.RollFor(list, here, awards, DEATHBRINGER, { a = "x" }) -- Bob's win was undone
		assert.same({ [BOB] = true, [CAT] = true }, only)
		assert.is_nil((LN.RollFor(list, { [ME] = true }, {}, DEATHBRINGER)))
		assert.is_nil((LN.RollFor({}, here, {}, DEATHBRINGER)))
	end)

	it("chat: says who rolls; the longest still fits one message", function()
		local LN = setup().LootNight
		assert.equal("Roll for [Orb], reservers only: /roll for MS or /roll 99 for OS. 10 seconds.",
			LN.StartText("[Orb]", 10, nil, true))
		assert.equal("Roll for [Orb]: /roll for MS or /roll 99 for OS. 10 seconds.", LN.StartText("[Orb]", 10))
		assert.equal("[Orb]: nobody who reserved it is rolling, so everyone can.", LN.OpenText("[Orb]"))
		local link = "|cffa335ee|Hitem:271234::::::::60:::::|h[Corrupted Battlegear of the Eternal Harbinger]|h|r"
		assert.is_true(#LN.StartText(link, 60, nil, true) <= LN.CHAT_MAX)
		assert.same({ "[Orb]: nobody who reserved it rolled." }, LN.ResultMessages("[Orb]", {}, tostring, nil, true))
	end)

	it("Rank leaves out a roll by someone the roll wasn't for", function()
		local SK = setup()
		local R = SK.Reserves
		local st = R.Replay(R.New())
		local rows, ignored = R.Rank(DEATHBRINGER, { { guid = BOB, roll = 99, min = 1, max = 100, out = true },
			{ guid = CAT, roll = 5, min = 1, max = 99 } }, { [CAT] = { [DEATHBRINGER] = 1 } }, st)
		assert.equal(1, #rows)
		assert.equal(CAT, rows[1].guid)
		assert.equal("out", ignored[1].why)
		assert.equal("Not reserved", SK.LootTab.EXTRA_TEXT.out)
	end)

	it("the message: the reservers, or true for too many; anything else is refused; old messages still work", function()
		local RO = setup().RollSync
		local function with(r) return (RO.Valid({ e = "x:1", i = SHARD, d = 10, n = 5, r = r })) end
		assert.is_true(with(nil))
		assert.is_true(with(true))
		assert.is_true(with({ "1-B", "6937-001743F0" }))
		for _, bad in ipairs({ false, "1-B", {}, { "" }, { 5 }, { "a|b" }, { [2] = "1-B" }, { "1-B", x = 1 }, { string.rep("a", 41) } }) do
			assert.is_false(with(bad))
		end
		local many = {}
		for i = 1, RO.MAX_NAMED + 1 do many[i] = "1-" .. i end
		assert.is_false(with(many))
		local only = {}
		for i = 1, RO.MAX_NAMED do only["Player-6937-00" .. (174310 + i * 7919)] = true end
		assert.equal(RO.MAX_NAMED, #RO.Named(only))
		only["Player-6937-00FFFFFF"] = true
		assert.is_true(RO.Named(only))
		assert.is_nil(RO.Named(nil))
		assert.same({ "1-B" }, RO.Named({ [BOB] = true }))
	end)

	it("the box: named = you, true = your own reserve, nothing = everyone", function()
		local Bar = setup().RollBar
		assert.is_true(Bar.ForMe(nil, CAT, 0))
		assert.is_true(Bar.ForMe({ "1-B", "1-C" }, CAT, 0))
		assert.is_false(Bar.ForMe({ "1-B" }, CAT, 1))
		assert.is_true(Bar.ForMe(true, CAT, 1))
		assert.is_false(Bar.ForMe(true, CAT, 0))
	end)
end)

describe("v0.19.12 raiders", function()
	it("only the reservers get the box; one for someone else closes the box before it", function()
		local SK, W, id = setup()
		local Bar = SK.RollBar
		local n = 100
		local function deliver(item, r)
			n = n + 1
			SK.Sync:OnCommReceived(SK.PREFIX, H.peerMessage(SK, "LR", { e = id, i = item, d = 10, n = n, r = r }, BOB), "RAID", "Bob Stout")
		end
		deliver(SHARD)
		assert.is_truthy(Bar.info)
		deliver(DEATHBRINGER, { "1-C" })
		assert.is_nil(Bar.info)
		assert.is_false(Bar.box:IsShown())
		deliver(DEATHBRINGER, { "1-C", (ME:gsub("^Player%-", "")) })
		assert.equal(DEATHBRINGER, Bar.info.i)
		deliver(DEATHBRINGER, true)
		assert.is_nil(Bar.info)
		reserve(SK, W, id, ME, { DEATHBRINGER })
		deliver(DEATHBRINGER, true)
		assert.is_truthy(Bar.info)
		assert.equal(0, #SK.errors)
	end)
end)

describe("v0.19.12 the loot officer", function()
	local SK, W, id, LN, LT, sent, chat
	before_each(function()
		SK, W, id = setup()
		LN, LT = SK.LootNight, SK.LootTab
		SK.DB.officer[ME] = true
		_G.UnitIsGroupLeader = function(u) return u == "player" end
		chat = {}
		_G.C_ChatInfo.SendChatMessage = function(text) chat[#chat + 1] = text end
		sent = H.captureSends(SK)
		LT:Show("night")
		SK.MainFrame:Open("loot")
	end)
	after_each(function()
		_G.C_ChatInfo.SendChatMessage, _G.UnitIsGroupLeader = nil, nil
	end)
	local function lastLR()
		for i = #sent, 1, -1 do if sent[i].msg.t == "LR" and not sent[i].msg.x then return sent[i].msg end end
	end
	local function roll(who, n, hi) W.fire("CHAT_MSG_SYSTEM", string.format("%s rolls %d (1-%d)", who, n, hi or 100)) end

	it("Start on a reserved item is for its reservers; a roll from anyone else doesn't count", function()
		reserve(SK, W, id, CAT, { DEATHBRINGER })
		LN:AddItem(id, DEATHBRINGER)
		LT:StartStop()
		assert.same({ "1-C" }, lastLR().r)
		assert.is_nil(SK.RollBar.info) -- the officer didn't reserve it either
		assert.truthy(chat[1]:find("reservers only", 1, true))
		assert.truthy(chat[2]:find("reserved by Cat Nip", 1, true))
		roll("Bob Stout", 99)
		roll("Cat Nip", 4, 99) -- off spec, still the only one who counts
		W.advance(11)
		assert.equal(CAT, LT.winner)
		assert.equal(1, #LT.rankRows)
		assert.equal("OS Roll - 4 (SR) for [Deathbringer] by Cat Nip", chat[3])
		assert.equal("RE-ROLL", LT.startBtn.label:GetText())
		assert.equal(0, #SK.errors)
	end)

	it("no reserver rolled: Open to all, and it stays open for a re-roll", function()
		reserve(SK, W, id, CAT, { DEATHBRINGER })
		LN:AddItem(id, DEATHBRINGER)
		LT:StartStop()
		roll("Bob Stout", 99)
		W.advance(11)
		assert.is_nil(LT.winner)
		assert.equal("[Deathbringer]: nobody who reserved it rolled.", chat[3])
		assert.equal("OPEN TO ALL", LT.startBtn.label:GetText())
		SK.LootWindow:Open()
		local f = SK.LootWindow.frame
		assert.equal("OPEN TO ALL", f.start.label:GetText())
		assert.truthy(f.status:GetText():find("Open to all", 1, true))
		LT:StartStop()
		assert.is_nil(lastLR().r)
		assert.is_truthy(SK.RollBar.info)
		assert.falsy(chat[4]:find("reservers only", 1, true))
		assert.equal("[Deathbringer]: nobody who reserved it is rolling, so everyone can.", chat[5])
		roll("Bob Stout", 50)
		roll("Dan Dee", 50)
		W.advance(11)
		assert.equal("RE-ROLL", LT.startBtn.label:GetText())
		LT:StartStop() -- the tie
		assert.is_nil(lastLR().r)
		assert.equal(0, #SK.errors)
	end)

	it("the page's Re-roll button after nobody rolled opens it too", function()
		reserve(SK, W, id, CAT, { DEATHBRINGER })
		LN:AddItem(id, DEATHBRINGER)
		LT:StartStop()
		W.advance(11)
		LT:Reroll()
		LT:StartStop()
		assert.is_nil(lastLR().r)
	end)

	it("nobody reserved it, or the reserver isn't in the raid: everyone", function()
		LN:AddItem(id, SHARD)
		LT:StartStop()
		assert.is_nil(lastLR().r)
		assert.equal("[Shard of the Scale]: nobody reserved it.", (chat[2]:gsub("%[.-%]", "[Shard of the Scale]")))
		LT:StartStop()
		reserve(SK, W, id, CAT, { DEATHBRINGER })
		W.raid[3] = nil
		W.raid = { W.raid[1], W.raid[2], { name = "Dan Dee", guid = DAN } }
		LN:AddItem(id, DEATHBRINGER)
		LT:StartStop()
		assert.is_nil(lastLR().r)
		assert.is_truthy(SK.RollBar.info)
		assert.truthy(chat[#chat]:find("so everyone can", 1, true))
	end)

	it("a second copy: the one who won theirs is out, and their used reserve no longer wins", function()
		reserve(SK, W, id, CAT, { DEATHBRINGER })
		LN:AddItem(id, DEATHBRINGER)
		LT:StartStop()
		roll("Cat Nip", 20)
		W.advance(11)
		LT:Award()
		LT:StartStop()
		assert.is_nil(lastLR().r)
		roll("Cat Nip", 20)
		roll("Bob Stout", 60)
		W.advance(11)
		assert.equal(BOB, LT.winner)
		assert.equal(0, #SK.errors)
	end)

	it("the biggest message still fits the raid channel in one piece", function()
		local only = {}
		for i = 1, SK.RollSync.MAX_NAMED do only[string.format("Player-6937-%08X", 1743856 + i * 104729)] = true end
		assert.is_true((SK.RollSync:Announce("Player-6937-001743F0:1796770117", 278209, 60, only)))
		assert.equal(SK.RollSync.MAX_NAMED, #lastLR().r)
	end)
end)
