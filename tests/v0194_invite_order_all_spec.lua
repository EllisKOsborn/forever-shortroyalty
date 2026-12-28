-- v0.19.4 (owner, 28 Dec: "It should be visible to all members and is it
-- possible to have it updated based on the selected raid?"): everyone sees
-- the Raids page in invite order, and a night with two raids shows the
-- order for the raid that's picked.
local H = require("tests.helpers.load")

local function R(i) return "Player-1-R" .. i end
local CLS = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "MAGE", "WARLOCK", "DRUID" }

local function world(rank)
	local SK, W = H.load()
	local made = { rank = "Officer", rankIndex = 1 }
	W.member("Pip Hocus", W.player.guid, made)
	for i = 1, 26 do
		W.member("Raider " .. string.char(64 + i), R(i), { class = CLS[i % 8 + 1], rank = i % 3 == 0 and "Raider" or "Member", rankIndex = 4 })
	end
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	local B = SK.RaidBoard
	local function raid(keys, days)
		local e = assert(B:Create(keys, W.now + days * 86400))
		local list = {}
		for i = 1, 26 do
			list[R(i)] = { s = "y", r = i % 6 == 0 and "TANK" or i % 5 == 0 and "HEALER" or "DPS", u = W.now - i, f = W.now - i }
		end
		B:Get().signups[e.id] = list
		return e
	end
	local a, b = raid("barrow", 5), raid({ "barrow", "hyjal" }, 6)
	if rank == "Member" then
		SK.DBM:Guild().members[W.player.guid].rank = "Member"
		SK.DBM:Guild().members[W.player.guid].rankIndex = 4
	else
		SK.DB.officer[W.player.guid] = true
	end
	SK.DB.settings.raidsView = "upcoming"
	SK.MainFrame:Open("raids")
	return SK, W, B, a, b
end

local function names(list)
	local out = {}
	for i = 1, 26 do out[i] = list[i].name end
	return out
end

local function order(SK, e, key, runs)
	local B, IO = SK.RaidBoard, SK.InviteOrder
	return names(IO.Build((B.LineUp(B:Get(), e, B.Ctx())), IO.Needs(key, runs), e.at, {}).list)
end

local function pick(SK, e) SK.RaidsTab.events.opts.onClick({ id = e.id }, "LeftButton") end
local function chip(SK, key)
	for _, c in ipairs(SK.RaidsTab.inviteKeys) do if c.value == key then return c end end
end
local function click(b) b:GetScript("OnClick")(b) end

describe("v0.19.4 invite order for everyone", function()
	it("members see the same numbered list, can sort it and go back", function()
		local SK, _, B, a = world("Member")
		local RT = SK.RaidsTab
		assert.is_false(B.IsLeadSelf())
		pick(SK, a)
		assert.same(order(SK, a, "barrow", 2), names(RT.lineup.items))
		assert.equal(1, RT.lineup.items[1].invite.n)
		assert.is_true(RT.inviteText:IsShown())
		assert.truthy(RT.inviteText:GetText():find("^Raid full")) -- v0.19.9: what's missing is for officers
		assert.is_nil(RT.inviteText:GetText():find("Missing", 1, true))
		RT.lineup.headerButtons[2]:GetScript("OnClick")()
		assert.equal("Raider A", RT.lineup.items[1].name)
		assert.is_true(RT.inviteBtn:IsShown())
		click(RT.inviteBtn)
		assert.same(order(SK, a, "barrow", 2), names(RT.lineup.items))
		assert.equal(0, #SK.errors)
	end)

	it("members see no officer rows or buttons, and a click only opens the character", function()
		local SK, W, B, a = world("Member")
		local RT = SK.RaidsTab
		SK.DBM:Guild().members[R(3)].rank = "Raider"
		B:Get().signups[a.id][R(3)] = nil
		pick(SK, a)
		for _, r in ipairs(RT.lineup.items) do assert.is_nil(r.noAnswer) end
		for _, c in ipairs(RT.keyChips) do assert.is_false(c:IsShown()) end
		RT.lineup.opts.onClick({ guid = R(1) }, "LeftButton")
		assert.is_nil(B.PlaceOf(B:Get(), a.id, R(1)))
		assert.is_not_nil(W)
	end)

	it("a member's game never uses officer marks it may still have saved", function()
		local SK, _, _, a = world("Member")
		SK.DBM:Guild().officerDir = { ["t:" .. R(1)] = { v = "mb-", u = 1, by = "Player-1-X" } }
		assert.same({}, SK.RaidGroups.PlanFor({ { guid = R(1) } }))
		assert.is_not_nil(a)
	end)
end)

describe("v0.19.4 the order follows the raid", function()
	it("a night with two raids has a button per raid", function()
		for _, rank in ipairs({ "Member", "Officer" }) do
			local SK, _, _, a, b = world(rank)
			local RT = SK.RaidsTab
			pick(SK, b)
			assert.is_true(chip(SK, "barrow"):IsShown())
			assert.is_true(chip(SK, "hyjal"):IsShown())
			assert.is_false(chip(SK, "ony"):IsShown())
			assert.is_true(chip(SK, "barrow").active)
			local barrow, hyjal = order(SK, b, "barrow", 2), order(SK, b, "hyjal", 1)
			assert.not_same(barrow, hyjal)
			assert.same(barrow, names(RT.lineup.items))
			click(chip(SK, "hyjal"))
			assert.is_true(chip(SK, "hyjal").active)
			assert.same(hyjal, names(RT.lineup.items))
			-- one raid that night: no buttons
			pick(SK, a)
			assert.is_false(chip(SK, "barrow"):IsShown())
			assert.is_false(chip(SK, "hyjal"):IsShown())
			assert.same(order(SK, a, "barrow", 2), names(RT.lineup.items))
			assert.equal(0, #SK.errors)
		end
	end)

	it("picking the other raid drops a column sort", function()
		local SK, _, _, _, b = world("Officer")
		local RT = SK.RaidsTab
		pick(SK, b)
		RT.lineup.headerButtons[2]:GetScript("OnClick")()
		assert.equal("Raider A", RT.lineup.items[1].name)
		click(chip(SK, "hyjal"))
		assert.same(order(SK, b, "hyjal", 1), names(RT.lineup.items))
		assert.is_false(RT.inviteBtn:IsShown())
	end)

	it("an officer adding a raid to the night gets that raid's order at once", function()
		local SK, _, _, a = world("Officer")
		local RT = SK.RaidsTab
		pick(SK, a)
		for _, c in ipairs(RT.keyChips) do if c.value == "hyjal" then click(c) end end
		assert.is_true(chip(SK, "hyjal").active)
		assert.same(order(SK, a, "hyjal", 1), names(RT.lineup.items))
		-- and taking it off again goes back to the raid that's left
		for _, c in ipairs(RT.keyChips) do if c.value == "hyjal" then click(c) end end
		assert.same(order(SK, a, "barrow", 2), names(RT.lineup.items))
	end)

	it("the hover says which raid's rules are used", function()
		local SK = world("Officer")
		local IO = SK.InviteOrder
		assert.equal("Barrow Deeps, 2 groups of 10. Each needs 1 tank, 1 DPS who can tank, 2 healers and 6 DPS, with one of every class and " ..
			"a DPS Priest. " ..
			"The first 10 in the list make a whole group.",
			IO.NeedsText("barrow", 2))
		assert.equal("Hyjal Summit, 20 players: 2 tanks, 4 healers and 14 DPS, with one of every class, " ..
			"2 Paladins, a DPS Priest and a DPS Druid.",
			IO.NeedsText("hyjal", 1))
		assert.equal("Onyxia's Lair, 40 players: 4 tanks, 10 healers and 26 DPS, with a DPS Priest.", IO.NeedsText("ony", 1))
		local tip = SK.RaidsTab.InviteTip({ key = "hyjal", runs = 1, missing = {} }, true)
		assert.equal(IO.NeedsText("hyjal", 1), tip[1])
		local member = table.concat(SK.RaidsTab.InviteTip({ key = "hyjal", runs = 1, missing = {} }, false), " ")
		assert.is_nil(member:find("planner", 1, true))
		assert.truthy(member:find("officers' numbers can differ", 1, true))
	end)

	it("the line above the list never runs out of its room", function()
		local RT = world("Officer").RaidsTab
		local measure = function(t) return #(t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) * 7 end
		local list = {}
		for i = 1, 26 do list[i] = { invite = { n = i, picked = i <= 20 } } end
		local full = { key = "barrow", missing = {}, full = true, picked = 20, list = list }
		assert.equal("Raid full after 20, 6 more would wait.", RT.InviteText(full, 454, measure))
		assert.equal("Raid full after 20, 6 waiting.", RT.InviteText(full, 215, measure))
		assert.equal("Raid full: 20 (+6)", RT.InviteText(full, 140, measure))
		local fine = { key = "barrow", missing = {}, picked = 20, list = list }
		assert.equal("Everything the raid needs is there.", RT.InviteText(fine, 454, measure, true))
		assert.equal("Nothing missing.", RT.InviteText(fine, 140, measure, true))
	end)

	it("a group with no instance goes by rank and time, with nothing missing", function()
		local SK, _, B = world("Officer")
		local text = SK.RaidsTab.InviteText({ key = "other", missing = {}, list = {} }, 400, function(t) return #t * 7 end)
		assert.equal("Invite order: by rank and sign-up time.", text)
		assert.is_not_nil(B)
	end)
end)
