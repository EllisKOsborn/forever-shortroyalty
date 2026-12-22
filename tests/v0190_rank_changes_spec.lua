-- v0.19.0 step 2 (the officers' document, 22 Dec): Trial Raiders at 80% or
-- more over two months are promoted to Raider, Raiders below 80% go back to
-- Member, and every officer rank (Guild Bank too) gets told in game.
local H = require("tests.helpers.load")

local BOB, CAT, DAN, EVE, FAY = "Player-1-B", "Player-1-C", "Player-1-D", "Player-1-E", "Player-1-F"
local DAY = 86400

local function setup()
	local SK, W = H.load()
	W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1 })
	W.member("Bob Stone", BOB, { rank = "Trial Raider", rankIndex = 4, class = "WARRIOR", level = 60 })
	W.member("Cat Fern", CAT, { rank = "Raider", rankIndex = 3, class = "PRIEST", level = 60 })
	W.member("Dan Moss", DAN, { rank = "Raider", rankIndex = 3, class = "MAGE", level = 60 })
	W.member("Eve Moss", EVE, { rank = "Member", rankIndex = 5, class = "WARRIOR", level = 60 })
	W.member("Fay Reed", FAY, { rank = "Guild Bank", rankIndex = 2, class = "ROGUE", level = 60 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	return SK, W
end

-- n raids, two a week; online[guid] = how many of the newest raids they had
-- credit for.
local function raids(SK, now, online, n)
	local A, store = SK.Attendance, {}
	for i = 1, n or 16 do
		local at = now - i * 3.6 * DAY
		local rec = A.NewCheck({ id = "R" .. i, raid = "ony", at = at }, "Player-1-A", at)
		local su, on = {}, {}
		for g, k in pairs(online) do
			su[g] = { s = "y" }
			if i <= k then on[g] = true end
		end
		A.AddCheck(rec, at, on, {}, su)
		rec.ended = at + A.LATE_FOR
		store[rec.id] = rec
	end
	return store
end

local FULL = { [BOB] = 13, [CAT] = 12, [DAN] = 16, [EVE] = 16, [FAY] = 0 }

local function setRank(SK, W, guid, rank, index)
	for _, x in ipairs(W.roster) do if x.guid == guid then x.rank, x.rankIndex = rank, index end end
	SK.Identity:ReadRoster()
end

local function byGuid(rows)
	local by = {}
	for _, r in ipairs(rows) do by[r.guid] = r end
	return by
end

local function printed(W, text)
	for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
	return false
end

describe("v0.19.0 the Guild Bank rank", function()
	it("has every officer power; a rank that only mentions a bank doesn't", function()
		local SK = setup()
		local B = SK.RaidBoard
		assert.is_true(B.IsLeadRank({ rank = "Guild Bank", rankIndex = 5 }))
		assert.is_true(B.IsLeadRank({ rank = "GuildBank", rankIndex = 5 }))
		assert.is_false(B.IsLeadRank({ rank = "Bank Alt", rankIndex = 5 }))
		assert.is_true(B.CanLead(FAY))
	end)
end)

describe("v0.19.0 who should change rank", function()
	local SK, W, Pr
	before_each(function()
		SK, W = setup()
		H.loadUI(SK)
		Pr = SK.Promotion
	end)
	local function plan(online, n)
		SK.DBM:Guild().attendance = raids(SK, W.now, online or FULL, n)
		return byGuid((SK.RosterTab:PlanRows()))
	end

	it("Trial Raider at 80%: promote; Raider below 80%: demote; everyone else: nothing", function()
		local by = plan()
		assert.equal("promote", by[BOB].promo.next) -- 13 of 16
		assert.equal("demote", by[CAT].promo.next)  -- 12 of 16
		assert.is_nil(by[DAN].promo.next)
		assert.is_nil(by[EVE].promo.next)           -- a Member isn't promoted
		assert.is_nil(by[FAY].promo.next)           -- officer ranks are never judged
		assert.same({ 1, 2 }, { by[BOB].promo.steps, by[CAT].promo.steps })
		local names = {}
		for _, r in ipairs(SK.RosterTab.rankChanges) do names[#names + 1] = r.name end
		assert.same({ "Bob Stone", "Cat Fern" }, names)
	end)

	it("a Trial Raider below 80% stays put", function()
		assert.is_nil(plan({ [BOB] = 12 })[BOB].promo.next)
	end)

	it("waits for two months of records and 8 raids", function()
		assert.is_nil(plan({ [CAT] = 0, [BOB] = 8 }, 8)[CAT].promo.next) -- 8 raids, four weeks
		local store = raids(SK, W.now, { [CAT] = 0 }, 16)
		for i = 2, 10 do store["R" .. i] = nil end -- two months, but 7 raids
		SK.DBM:Guild().attendance = store
		assert.is_nil(byGuid((SK.RosterTab:PlanRows()))[CAT].promo.next)
	end)

	it("a player with an officer character is never judged", function()
		plan()
		SK.OfficerDir:Get()["a:" .. FAY] = { v = CAT, u = W.now, by = W.player.guid } -- Fay is Cat's alt
		local by = byGuid((SK.RosterTab:PlanRows()))
		assert.is_nil(by[FAY])
		assert.is_nil(by[CAT].promo.next)
	end)

	it("says it in words", function()
		local by = plan()
		assert.equal("Promote Bob Stone to Raider: 13 of 16 raids (81%)", Pr.ChangeText(by[BOB]))
		assert.equal("Demote Cat Fern to Member: 12 of 16 raids (75%)", Pr.ChangeText(by[CAT]))
		assert.equal("Promote to Raider", Pr.STEP_TEXT[by[BOB].promo.next])
		assert.equal("12 of 16 raids (75%): below 80%, back to Member", Pr.Text(by[CAT].promo))
		assert.equal("16 of 16 raids (100%)", Pr.Text(by[EVE].promo))
	end)
end)

describe("v0.19.0 Make Member", function()
	local SK, W, Pr, demoted, promoted
	before_each(function()
		SK, W = setup()
		H.loadUI(SK)
		Pr = SK.Promotion
		SK.DB.officer[W.player.guid] = true
		demoted, promoted = {}, {}
		_G.C_GuildInfo.Demote = function(name) demoted[#demoted + 1] = name end
		_G.C_GuildInfo.Promote = function(name) promoted[#promoted + 1] = name end
		SK.DBM:Guild().attendance = raids(SK, W.now, FULL)
	end)
	after_each(function() _G.C_GuildInfo.Demote, _G.C_GuildInfo.Promote, _G.CanGuildDemote = nil, nil, nil end)
	local function row(guid) return byGuid((SK.RosterTab:PlanRows()))[guid] end

	it("one rank per press, still listed in between, done at Member", function()
		SK.OfficerDir:SetStatus(CAT, "r")
		local ok, msg = Pr:MakeMember(row(CAT))
		assert.is_true(ok)
		assert.same({ "Cat Fern" }, demoted)
		assert.is_nil(SK.OfficerDir.StatusOf(SK.OfficerDir:Get(), CAT)) -- no longer Raider in the planner
		assert.truthy(msg:find("1 more to Member", 1, true))
		msg = select(2, Pr:MakeMember(row(CAT)))
		assert.equal(1, #demoted)
		assert.truthy(msg:find("still waiting", 1, true))
		-- The game moved them to Trial Raider: one more to go.
		setRank(SK, W, CAT, "Trial Raider", 4)
		assert.same({ "demote", 1 }, { row(CAT).promo.next, row(CAT).promo.steps })
		msg = select(2, Pr:MakeMember(row(CAT)))
		assert.equal(2, #demoted)
		assert.truthy(msg:find("asked the game to demote them to Member", 1, true))
		setRank(SK, W, CAT, "Member", 5)
		assert.is_nil(row(CAT).promo.next)
	end)

	it("forgets a change someone else finished, and one left halfway for a week", function()
		Pr:MakeMember(row(CAT)) -- one press here, the second by another officer
		setRank(SK, W, CAT, "Member", 5)
		assert.is_nil(row(CAT).promo.next)
		setRank(SK, W, CAT, "Trial Raider", 4) -- a new trial later: not sent back down
		assert.is_nil(row(CAT).promo.next)
		setRank(SK, W, CAT, "Raider", 3)
		W.advance(60)
		Pr:MakeMember(row(CAT))
		setRank(SK, W, CAT, "Trial Raider", 4)
		assert.equal("demote", row(CAT).promo.next)
		SK.DB.rankMoves[CAT].at = W.now - 8 * DAY
		assert.is_nil(row(CAT).promo.next)
		assert.is_nil(SK.DB.rankMoves[CAT])
	end)

	it("/sr debug says what it found", function()
		local text = table.concat(SK.Commands.RaidLines(), "\n")
		assert.truthy(text:find("Rank changes: 1 to promote, 1 to demote   Raider rank 3, Member rank 5", 1, true))
	end)

	it("keeps Backup, and says so when my rank or the game can't", function()
		SK.OfficerDir:SetStatus(CAT, "b")
		_G.CanGuildDemote = function() return false end
		local _, msg = Pr:MakeMember(row(CAT))
		assert.same({}, demoted)
		assert.equal("b", SK.OfficerDir.StatusOf(SK.OfficerDir:Get(), CAT))
		assert.truthy(msg:find("can't demote", 1, true))
		_G.CanGuildDemote = nil
		_G.C_GuildInfo.Demote = nil
		msg = select(2, Pr:MakeMember(row(CAT)))
		assert.truthy(msg:find("use the guild window", 1, true))
	end)

	it("does nothing without a rank called Member", function()
		setRank(SK, W, EVE, "Social", 5)
		local _, msg = Pr:MakeMember(row(CAT))
		assert.same({}, demoted)
		assert.truthy(msg:find("no guild rank called Member", 1, true))
	end)

	it("a promotion through a rank in between stays listed too", function()
		setRank(SK, W, BOB, "Trial Raider", 6)
		Pr:MakeRaider(row(BOB))
		assert.same({ "Bob Stone" }, promoted)
		setRank(SK, W, BOB, "Member", 5)
		assert.equal("promote", row(BOB).promo.next)
	end)

	it("the planner's Status cell offers it and asks first", function()
		local R = SK.RosterTab
		SK.DB.settings.roster.officer = true
		SK.MainFrame:Open("roster")
		R:Refresh()
		assert.equal("1 ready for Raider  ·  1 to demote  ·  6 players", -- fits beside the Sign-ups menu
			(R.planSummary:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("^.- players"))
		assert.is_nil(R.planSummary:GetText():find("55-59", 1, true))
		local r = row(CAT)
		assert.same({ "Low", "smallStrong", "spark" }, { R.CellLook(r, "status") })
		local anchor = CreateFrame("Frame")
		R.cellMenu:Open(anchor, R.CellItems(r, "status", anchor))
		assert.is_true(R.cellMenu:Run("Make Member"))
		assert.same({}, demoted)
		assert.is_true(R.cellMenu:IsShown())
		assert.is_true(R.cellMenu:Run("Yes, demote Cat Fern to Member"))
		assert.same({ "Cat Fern" }, demoted)
		R.cellMenu:Open(anchor, R.CellItems(r, "status", anchor))
		R.cellMenu:Run("Make Member")
		R.cellMenu:Run("Cancel")
		assert.equal(1, #demoted)
	end)

	it("the Players table shows the next step; clicking offers it", function()
		local RT = SK.RaidsTab
		SK.DB.settings.raidsView, SK.DB.settings.attView = "attendance", "players"
		SK.MainFrame:Open("raids")
		RT:Refresh()
		local rows = byGuid(RT.players.items)
		assert.equal("promote", rows[BOB].promo.next)
		assert.equal("next", RT.PLAYER_COLUMNS[#RT.PLAYER_COLUMNS].key)
		local items = RT.PlayerItems(rows[BOB])
		assert.equal(2, #items)
		items[1].onClick()
		assert.same({ "Bob Stone" }, promoted)
		assert.equal(1, #RT.PlayerItems(rows[DAN])) -- only their character
	end)
end)

describe("v0.19.0 the notification", function()
	local SK, W, RN
	before_each(function()
		SK, W = setup()
		H.loadUI(SK)
		RN = SK.RankNotice
		SK.DB.settings.reduceMotion = true -- a closed box is gone at once
		SK.DBM:Guild().attendance = raids(SK, W.now, FULL)
	end)
	local function shown() return RN.box ~= nil and RN.box:IsShown() == true end

	it("comes up after login for every officer rank, without /sr officer, once per change", function()
		assert.is_nil(SK.DB.officer[W.player.guid])
		RN:OnLogin()
		W.advance(RN.LOGIN_DELAY - 5)
		assert.is_false(shown())
		W.advance(10)
		assert.is_true(shown())
		assert.equal("Rank changes to look at", RN.box.title:GetText())
		assert.equal("Promote Bob Stone to Raider: 13 of 16 raids (81%)\nDemote Cat Fern to Member: 12 of 16 raids (75%)",
			RN.box.text:GetText())
		RN:HideBox()
		RN.want = true
		RN:Tick()
		assert.is_false(shown()) -- seen already
		-- Gone, then back: shown again.
		SK.DBM:Guild().attendance = raids(SK, W.now, { [BOB] = 13, [CAT] = 16, [DAN] = 16 })
		RN.want = true
		RN:Tick()
		assert.is_false(shown())
		SK.DBM:Guild().attendance = raids(SK, W.now, FULL)
		RN.want = true
		RN:Tick()
		assert.is_true(shown())
		assert.equal("Demote Cat Fern to Member: 12 of 16 raids (75%)", RN.box.text:GetText())
	end)

	it("not for members, and waits out combat, instances and raid groups", function()
		setRank(SK, W, W.player.guid, "Raider", 3)
		RN.want = true
		RN:Tick()
		assert.is_false(shown())
		setRank(SK, W, W.player.guid, "Guild Bank", 2)
		for _, k in ipairs({ "InCombat", "InInstance", "InRaidGroup" }) do
			local old = SK.Compat[k]
			SK.Compat[k] = function() return true end
			RN.want = true
			RN:Tick()
			assert.is_false(shown())
			SK.Compat[k] = old
		end
		RN:Tick()
		assert.is_true(shown())
	end)

	it("an empty record store doesn't forget what was seen", function()
		RN.want = true
		RN:Tick()
		RN:HideBox()
		SK.DBM:Guild().attendance = {}
		RN.want = true
		RN:Tick()
		SK.DBM:Guild().attendance = raids(SK, W.now, FULL)
		RN.want = true
		RN:Tick()
		assert.is_false(shown())
	end)

	it("Open list shows Attendance > Players and turns the officer tools on", function()
		RN.want = true
		RN:Tick()
		RN:Open()
		assert.is_false(shown())
		assert.is_true(SK.DB.officer[W.player.guid])
		assert.equal("raids", SK.MainFrame.current)
		assert.equal("attendance", SK.DB.settings.raidsView)
		assert.is_true(SK.RaidsTab.players:IsShown())
		assert.is_true(printed(W, "Officer tools are on"))
	end)

	it("is wide and tall enough for every line", function()
		RN.want = true
		RN:Tick()
		local Wd = SK.Widgets
		RN.box.text:SetText("ab\nabcd")
		assert.equal(4 * W.STUB_CHAR_W, Wd.TextWidth(RN.box.text))
		RN.box.text:SetText("ab")
		local one = Wd.TextHeight(RN.box.text, 500)
		RN.box.text:SetText("ab\nab\nab")
		assert.equal(3 * one, Wd.TextHeight(RN.box.text, 500))
		assert.equal("ab\nab\nab", RN.box.text:GetText())
	end)

	it("lists up to six and counts the rest", function()
		local list = {}
		for i = 1, 9 do list[i] = { guid = "G" .. i, name = "P" .. i, promo = { next = "promote", attended = 9, raids = 10, pct = 90 } } end
		local _, lines = RN.Words(list):gsub("\n", "")
		assert.equal(6, lines)
		assert.truthy(RN.Words(list):find("and 3 more", 1, true))
	end)
end)
