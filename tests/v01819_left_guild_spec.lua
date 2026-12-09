-- luacheck: globals IsInGuild GetGuildInfo
-- v0.18.19: a character that leaves (or is kicked from) the guild forgets
-- that guild's saved data, unless another character on the account is
-- still in it.
local H = require("tests.helpers.load")

describe("v0.18.19 LeftGuilds (pure)", function()
	local DBM
	before_each(function() DBM = H.load().DBM end)

	local function guild(members)
		local g = { members = {}, profiles = {} }
		for _, guid in ipairs(members) do g.members[guid] = { name = guid } end
		return g
	end

	it("forgets a guild the character was in once it's confirmed elsewhere", function()
		local guilds = { SR = guild({ "me", "a", "b" }) }
		assert.same({ "SR" }, DBM.LeftGuilds(guilds, { me = true }, { me = false }, "me"))
		assert.same({ "SR" }, DBM.LeftGuilds(guilds, { me = true }, { me = "Other" }, "me", { x = true }))
	end)

	it("nothing before the character is confirmed, nothing for its own guild", function()
		local guilds = { SR = guild({ "me", "a" }) }
		assert.same({}, DBM.LeftGuilds(guilds, { me = true }, {}, "me"))
		assert.same({}, DBM.LeftGuilds(guilds, { me = true }, { me = "SR" }, "me"))
	end)

	it("keeps a guild another character on the account is still in", function()
		local guilds = { SR = guild({ "me", "alt", "a" }) }
		local account = { me = true, alt = true }
		-- the alt was seen in it
		assert.same({}, DBM.LeftGuilds(guilds, account, { me = false, alt = "SR" }, "me"))
		-- the alt hasn't logged in since v0.18.19 but is in the saved roster
		assert.same({}, DBM.LeftGuilds(guilds, account, { me = false }, "me"))
		-- the alt had left too (saved roster says so) or was confirmed out
		guilds.SR.members.alt.leftAt = 1
		assert.same({ "SR" }, DBM.LeftGuilds(guilds, account, { me = false }, "me"))
		guilds.SR.members.alt.leftAt = nil
		assert.same({ "SR" }, DBM.LeftGuilds(guilds, account, { me = false, alt = false }, "me"))
	end)

	it("never a guild the character wasn't in, nor the same guild under another key", function()
		local guilds = { Theirs = guild({ "a", "b" }), Old = guild({ "me", "a", "b", "c" }) }
		local now = { me = "New" }
		assert.same({}, DBM.LeftGuilds(guilds, { me = true }, now, "me", { me = true, a = true, b = true }))
		assert.same({ "Old" }, DBM.LeftGuilds(guilds, { me = true }, now, "me", { me = true, z = true }))
	end)

	it("guild labels drop the realm part", function()
		assert.equal("Short Royalty", DBM.GuildLabel("Short Royalty-CAMWOWEU5Realm3PvE"))
		assert.equal("Short Royalty", DBM.GuildLabel("Short Royalty"))
	end)
end)

describe("v0.18.19 leaving the guild in game", function()
	local SK, W, key
	before_each(function()
		SK, W = H.load()
		W.member("Pip", W.player.guid)
		W.member("Ann", "Player-1-A")
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		key = SK.guildKey
		local g = SK.DBM:Guild()
		g.raidBoard = { events = { x = {} } }
		SK.DB.feed = { { what = "Ann hit 60" } }
		SK.DB.lootNight = { x = {} }
	end)

	local function leave()
		W.guild = nil
	end

	it("the roster records where the character is", function()
		assert.equal(key, SK.DB.charGuild[W.player.guid])
	end)

	it("kicked while offline: forgotten a couple of minutes after login", function()
		leave()
		SK.Identity:CheckLeft()
		W.advance(SK.Identity.LEFT_AFTER - 10)
		assert.truthy(SK.DB.guilds[key]) -- not sure yet
		W.advance(SK.Identity.LEFT_EVERY + 5)
		assert.is_nil(SK.DB.guilds[key])
		assert.is_false(SK.DB.charGuild[W.player.guid])
		assert.same({}, SK.DB.feed)
		assert.same({}, SK.DB.lootNight)
		assert.is_nil(SK.guildKey)
		assert.equal(0, #SK.errors)
	end)

	it("kicked while online: the 'no guild' wait leads to the same", function()
		leave()
		SK.Identity:UpdateGuildKey()
		W.advance(SK.Identity.NO_GUILD_AFTER + 2)
		assert.is_nil(SK.guildKey)
		W.advance(SK.Identity.LEFT_AFTER + SK.Identity.LEFT_EVERY)
		assert.is_nil(SK.DB.guilds[key])
	end)

	it("a moment of 'no guild' forgets nothing", function()
		local real = _G.IsInGuild
		_G.IsInGuild = function() return false end
		local realInfo = _G.GetGuildInfo
		_G.GetGuildInfo = function() return nil end
		SK.Identity:CheckLeft()
		W.advance(SK.Identity.LEFT_EVERY * 2)
		_G.IsInGuild, _G.GetGuildInfo = real, realInfo -- back before LEFT_AFTER
		W.advance(SK.Identity.LEFT_AFTER * 2)
		assert.truthy(SK.DB.guilds[key])
		assert.equal(1, #SK.DB.feed)
	end)

	it("an alt still in the guild keeps the data", function()
		SK.DB.account["Player-1-ALT"] = true
		SK.DB.charGuild["Player-1-ALT"] = key
		leave()
		SK.Identity:CheckLeft()
		W.advance(SK.Identity.LEFT_AFTER + SK.Identity.LEFT_EVERY)
		assert.truthy(SK.DB.guilds[key])
	end)

	it("joining another guild forgets the old one once its roster arrives", function()
		W.guild = { name = "Elsewhere" }
		W.roster = {}
		W.member("Pip", W.player.guid)
		W.member("Zed", "Player-9-Z")
		SK.Identity:ReadRoster()
		assert.equal("Elsewhere", SK.guildKey)
		assert.is_nil(SK.DB.guilds[key])
		assert.truthy(SK.DB.guilds.Elsewhere)
		assert.equal(1, #SK.DB.feed) -- still in a guild: only the old bucket goes
	end)

	it("a renamed guild keeps its data", function()
		W.guild = { name = "Short Royalty Two" }
		SK.Identity:ReadRoster()
		assert.is_nil(SK.DB.guilds[key])
		assert.truthy(SK.DB.guilds["Short Royalty Two"].raidBoard)
	end)
end)
