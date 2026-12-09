-- Guild renamed "Sweaty Pumpers" -> "Short Royalty" (7 Nov 2026): saved
-- guild data must follow the guild to its new name.
local H = require("tests.helpers.load")

describe("Guild rename", function()
	local SK, W
	before_each(function()
		SK, W = H.load()
		W.guild = { name = "Sweaty Pumpers" }
		for i = 1, 10 do W.member("M" .. i, "Player-1-" .. i) end
		W.member("Pocus Hocus", W.player.guid)
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		SK.DBM:Guild().profiles["Player-1-3"] = { guid = "Player-1-3", updated = W.now }
	end)

	it("keeps members and profiles under the new name", function()
		W.guild = { name = "Short Royalty" }
		SK.Identity:ReadRoster()
		assert.equal("Short Royalty", SK.guildKey)
		local g = SK.DBM:Guild()
		assert.equal(11, SK.Count(g.members))
		assert.is_not_nil(g.profiles["Player-1-3"])
		assert.is_not_nil(g.profiles[W.player.guid])
		assert.equal("Sweaty Pumpers", g.renamedFrom)
		assert.is_nil(SK.DB.guilds["Sweaty Pumpers"])
		assert.equal("Sweaty Pumpers", SK.Identity.renamedFrom)
	end)

	it("does not take over a different guild's data", function()
		-- We leave and join an unrelated guild with different members.
		W.guild = { name = "Other Guild" }
		W.roster = {}
		for i = 20, 30 do W.member("N" .. i, "Player-1-" .. i) end
		W.member("Pocus Hocus", W.player.guid)
		SK.Identity:ReadRoster()
		-- v0.18.19: the guild we left is forgotten, not carried over
		assert.is_nil(SK.DB.guilds["Sweaty Pumpers"])
		assert.equal(12, SK.Count(SK.DBM:Guild().members))
		assert.is_nil(SK.DBM:Guild().renamedFrom)
	end)

	it("never overwrites data already stored under the new name", function()
		SK.DB.guilds["Short Royalty"] = { members = { ["Player-9-9"] = { name = "X" } }, profiles = {}, recipeUniverse = {} }
		W.guild = { name = "Short Royalty" }
		SK.Identity:ReadRoster()
		assert.is_not_nil(SK.DB.guilds["Sweaty Pumpers"])
		assert.is_not_nil(SK.DBM:Guild().members["Player-9-9"])
	end)

	it("shows the new name to players but keeps the technical names", function()
		local toc = io.open("ShortRoyalty.toc"):read("*a")
		assert.truthy(toc:find("## Title: |cffD94FA0Short Royalty|r", 1, true))
		assert.truthy(toc:find("## SavedVariables: ShortRoyaltyDB", 1, true))
		assert.equal("ShortRoyalty", SK.PREFIX)
		assert.truthy(SK.CHAT_PREFIX:find("Short Royalty", 1, true))
	end)

	it("uses the ShortRoyalty folder everywhere the game loads files from", function()
		for _, f in ipairs({ "ShortRoyalty.toc", "embeds.xml", "Media/Fonts.xml", "UI/Theme.lua", ".pkgmeta" }) do
			local text = io.open(f):read("*a")
			assert.is_nil(text:find("ShortKings", 1, true), f .. " still mentions ShortKings")
		end
		-- every media path in Fonts.xml points at a file that exists in this folder
		local xml = io.open("Media/Fonts.xml"):read("*a")
		local n = 0
		for path in xml:gmatch('Interface\\AddOns\\ShortRoyalty\\([^"]+)"') do
			n = n + 1
			local local_path = path:gsub("\\", "/")
			assert.is_not_nil(io.open(local_path), "missing " .. local_path)
		end
		assert.is_true(n > 0)
		assert.truthy(io.open(".pkgmeta"):read("*a"):find("package-as: ShortRoyalty", 1, true))
	end)
	it("uses our crest as the icon, in the AddOns list and on the minimap (v0.4.4)", function()
		local toc = io.open("ShortRoyalty.toc"):read("*a")
		assert.truthy(toc:find("## IconTexture: Interface\\AddOns\\ShortRoyalty\\Media\\Textures\\crest", 1, true))
		local mm = io.open("UI/Minimap.lua"):read("*a")
		assert.truthy(mm:find("MM.ICON = Theme.TEX.crest", 1, true))
		for _, text in ipairs({ toc, mm }) do
			assert.is_nil(text:find("INV_Misc_Bomb", 1, true))
		end
		assert.is_not_nil(io.open("Media/Textures/crest.tga"), "missing crest.tga")
	end)
	it("shows no tagline in game: window, minimap tooltip or AddOns list (v0.4.4)", function()
		for _, f in ipairs({ "ShortRoyalty.toc", "UI/Minimap.lua", "UI/MainFrame.lua", "Core/Init.lua" }) do
			local text = io.open(f):read("*a")
			assert.is_nil(text:find("TAGLINE", 1, true), f)
			if f ~= "UI/MainFrame.lua" then -- MainFrame only mentions it in a comment
				assert.is_nil(text:find("not a stat", 1, true), f)
			end
		end
		assert.is_nil(io.open("ShortRoyalty.toc"):read("*a"):find("raid sign-ups", 1, true))
	end)
end)
