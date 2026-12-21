-- v0.18.49 (owner, 21 Dec: "make the MS > OS > Pass on the pop-up more
-- obvious", then "Build option A"): three big buttons under the item,
-- each saying what it rolls; Main spec the widest and gold.
local H = require("tests.helpers.load")

local function setup()
	local SK, W = H.load()
	W.now = os.time({ year = 2026, month = 12, day = 21, hour = 20 })
	W.member("Pip", W.player.guid, { rank = "Member", rankIndex = 4 })
	SK.Identity:ReadRoster()
	SK.Profile:BuildSelf()
	H.loadUI(SK)
	SK.DB.settings.reduceMotion = true
	return SK, W
end

describe("v0.18.49 the roll window's big buttons", function()
	it("words: what each button is and what it rolls", function()
		local SK = setup()
		local Bar = SK.RollBar
		assert.equal("/roll 100", Bar.ButtonSub("MS"))
		assert.equal("/roll 100", Bar.ButtonSub("MS", 0))
		assert.equal("/roll 100 \194\183 +40 points", Bar.ButtonSub("MS", 40))
		assert.equal("/roll 99", Bar.ButtonSub("OS", 40))
		assert.equal("don't want it", Bar.ButtonSub("pass"))
		assert.equal("8 s left", Bar.LeftText(7.2))
	end)

	it("Main spec is the widest; the three fill the room with the gaps", function()
		local SK = setup()
		local Bar = SK.RollBar
		local ms, os, pass = Bar.ButtonWidths(496, 8)
		assert.is_true(ms > os)
		assert.equal(os, pass)
		assert.is_true(ms + os + pass + 16 <= 496)
		assert.is_true(ms + os + pass + 16 >= 494)
	end)

	it("the box: item on top, MAIN SPEC / OFF SPEC / PASS under it, every word fits", function()
		local SK, W = setup()
		local Bar, S, Wg = SK.RollBar, SK.Theme.SIZES, SK.Widgets
		Bar:ShowBar({ e = "x", i = 22342, at = W.now, d = 10 })
		local f = Bar.box
		assert.equal("MAIN SPEC", f.ms.label:GetText())
		assert.equal("OFF SPEC", f.os.label:GetText())
		assert.equal("PASS", f.pass.label:GetText())
		assert.equal("/roll 100", f.ms.sub:GetText())
		assert.equal("/roll 99", f.os.sub:GetText())
		assert.equal("primary", f.ms.kind)
		assert.equal("outline", f.os.kind)
		assert.equal("muted", f.pass.kind)
		assert.equal(S.rollBar[1], f.fitW)
		assert.equal(S.rollBar[2], f.fitH)
		assert.is_true(f.ms:GetWidth() > f.os:GetWidth())
		for _, b in ipairs({ f.ms, f.os, f.pass }) do
			assert.equal(S.rollButton, b:GetHeight())
			assert.is_true(Wg.TextWidth(b.label) <= b:GetWidth() - 16, b.label:GetText() .. " cut")
			assert.is_true(Wg.TextWidth(b.sub) <= b.sub:GetWidth(), b.sub:GetText() .. " cut")
		end
		assert.equal("10 s left", f.left:GetText())
		-- The buttons still roll.
		f.os:GetScript("OnClick")(f.os)
		assert.is_nil(Bar.info)
		assert.equal(0, #SK.errors)
	end)

	it("a long item name makes the box wider, the buttons share the extra room", function()
		local SK, W = setup()
		local Bar, S = SK.RollBar, SK.Theme.SIZES
		Bar:ShowBar({ sample = true, at = W.now, d = 30, n = 0 })
		local f = Bar.box
		f.title:SetText(string.rep("Very long item name ", 4))
		Bar.Fit(f)
		assert.is_true(f.fitW > S.rollBar[1])
		local ms, os = f.ms:GetWidth(), f.os:GetWidth()
		assert.is_true(ms > os)
		assert.is_true(ms + os * 2 + 16 + 24 <= f.fitW + 2)
	end)
end)
