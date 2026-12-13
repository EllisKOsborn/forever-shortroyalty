-- v0.18.28 (owner, 13 Dec: "is there a bug? /sr does nothing"). The cause
-- wasn't found; two things that would look like that are now handled:
-- another addon that also registers /sr, and a Lua error the game hides.
local H = require("tests.helpers.load")

local function setup()
	local SK, W = H.load()
	W.member("Pip", W.player.guid, { rank = "Officer", rankIndex = 1 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	W.fire("ADDON_LOADED", "ShortRoyalty")
	return SK, W
end

local function printed(W, text)
	for _, p in ipairs(W.prints) do if p:find(text, 1, true) then return true end end
	return false
end

-- Like the game's chat box: copy every pending SLASH_ entry into the hash
-- (in whatever order pairs gives) and empty the list.
local function fakeChatBox()
	_G.hash_SlashCmdList = {}
	local pending = _G.SlashCmdList
	_G.ChatFrameUtil.ImportAllListsToHash = function()
		for k, fn in pairs(pending) do
			local i = 1
			while _G["SLASH_" .. k .. i] do
				_G.hash_SlashCmdList[string.upper(_G["SLASH_" .. k .. i])] = fn
				i = i + 1
			end
			pending[k] = nil
		end
	end
	_G.hooksecurefunc = function(t, name, post)
		local orig = t[name]
		t[name] = function(...) orig(...); post(...) end
	end
end

describe("v0.18.28 /sr", function()
	after_each(function()
		_G.SLASH_SOFTRES1, _G.SLASH_SOFTRES2 = nil, nil
		_G.hash_SlashCmdList = nil
		_G.IsSecureCmd = nil
		_G.hooksecurefunc = nil
	end)

	it("/sr opens the window through the registered handler", function()
		local SK = setup()
		assert.equal("/sr", _G.SLASH_SHORTROYALTY1)
		_G.SlashCmdList.SHORTROYALTY("")
		assert.is_true(SK.MainFrame.frame:IsShown())
	end)

	it("an error inside a command is said in chat and kept for /sr debug", function()
		local SK, W = setup()
		local saved = SK.MainFrame.Toggle
		SK.MainFrame.Toggle = function() error("Interface/AddOns/ShortRoyalty/UI/MainFrame.lua:500: boom |cff") end
		_G.SlashCmdList.SHORTROYALTY("")
		SK.MainFrame.Toggle = saved
		assert.is_true(printed(W, "That command hit an error: UI/MainFrame.lua:500: boom ||cff."))
		assert.equal("/sr ", SK.errors[1].where)
	end)

	it("another addon's /sr: named once, and /sr comes back to Short Royalty after typing", function()
		local SK, W = setup()
		fakeChatBox()
		local theirs = function() end
		_G.SLASH_SOFTRES1, _G.SLASH_SOFTRES2 = "/sr", "/softres"
		_G.SlashCmdList.SOFTRES = theirs
		SK.Commands:CheckSlash()
		assert.same({ "SOFTRES" }, SK.Commands.slashOthers)
		assert.same({}, SK.Commands.skOthers)
		-- The player types: whichever came last in the import, /sr is ours after it.
		_G.ChatFrameUtil.ImportAllListsToHash()
		assert.equal(SK.Commands.Slash, _G.hash_SlashCmdList["/SR"])
		assert.equal(SK.Commands.Slash, _G.hash_SlashCmdList["/SK"])
		assert.equal(theirs, _G.hash_SlashCmdList["/SOFTRES"])
		-- Said once at most, with the addon's name, only if it had been taken.
		local n = 0
		for _, p in ipairs(W.prints) do if p:find("SOFTRES also uses /sr", 1, true) then n = n + 1 end end
		assert.is_true(n <= 1)
		_G.hash_SlashCmdList["/SR"] = theirs
		_G.ChatFrameUtil.ImportAllListsToHash()
		assert.equal(SK.Commands.Slash, _G.hash_SlashCmdList["/SR"])
		n = 0
		for _, p in ipairs(W.prints) do if p:find("SOFTRES also uses /sr", 1, true) then n = n + 1 end end
		assert.equal(1, n)
		assert.is_true(SK.Compat.slash.taken >= 1)
		-- /sr debug has the line.
		assert.truthy(SK.Commands.SlashLine():find("/sr also registered by: SOFTRES", 1, true))
	end)

	it("checks 8 s after login; the game's own /sr is said", function()
		local SK, W = setup()
		_G.IsSecureCmd = function(c) return c == "/sr" end
		SK.Commands:OnLogin()
		W.advance(SK.Commands.SLASH_CHECK + 1)
		assert.is_true(SK.Commands.slashSecure)
		assert.is_true(printed(W, "The game itself uses /sr now"))
	end)

	it("pure: the wording", function()
		local SK = setup()
		local C = SK.Commands
		assert.truthy(C.TakenText({ "A", "B" }):find("A, B also use /sr", 1, true))
		assert.truthy(C.TakenText({}):find("another addon had taken /sr", 1, true))
		assert.equal(160, #C.ShortError(string.rep("x", 300)))
	end)
end)
