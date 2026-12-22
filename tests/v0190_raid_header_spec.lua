-- v0.19.0 (owner: no text may ever be cut off): the line under a raid's
-- title ("Fri 11 Dec, 20:00 · Mandatory · made by …") reads in full for
-- officers too. The instance chips moved to the "Your answer" row; the
-- Sign up buttons stay where they were.
local H = require("tests.helpers.load")

local BOB = "Player-1-B"
local LONG = "Bartholomews Wintermantle" -- 12-letter first name and surname
local TEXT_H = { title = 20, sub = 14, moved = 14, answer = 14, officers = 14 }

-- Where a frame is inside the detail column (x, y from its top left; y
-- grows downwards), from its anchors and size.
local function rect(f, detail, width, h)
	if f == detail then return { l = 0, t = 0, r = width, b = 1000 } end
	local w = f:GetWidth()
	if w == 0 then w = f:GetStringWidth() end
	h = h or f:GetHeight()
	local out = {}
	for _, a in ipairs(f.anchors) do
		local point, rel, relPoint, x, y = a[1], a[2], a[3], a[4], a[5]
		if type(rel) ~= "table" then rel, relPoint, x, y = detail, point, a[2] or 0, a[3] or 0 end
		local R = rect(rel, detail, width, rawget(rel, "testH"))
		local rx = relPoint:find("RIGHT") and R.r or relPoint:find("LEFT") and R.l or (R.l + R.r) / 2
		local ry = relPoint:find("TOP") and R.t or relPoint:find("BOTTOM") and R.b or (R.t + R.b) / 2
		rx, ry = rx + (x or 0), ry - (y or 0)
		if point:find("LEFT") then out.l = rx elseif point:find("RIGHT") then out.r = rx end
		if point:find("TOP") then out.t = ry elseif point:find("BOTTOM") then out.b = ry else out.t = out.t or ry - h / 2 end
	end
	out.l = out.l or out.r - w
	out.r = out.r or out.l + w
	out.t = out.t or out.b - h
	out.b = out.b or out.t + h
	return out
end

local function apart(a, b) return a.r <= b.l or b.r <= a.l or a.b <= b.t or b.b <= a.t end

describe("v0.19.0 a raid's header", function()
	local SK, W, RT
	-- opts: width, officer, moved, off (soft reserves off), maker
	local function open(opts)
		SK, W = H.load()
		-- What Hanken 12 px really measures for these lines (443 px for the
		-- longest one without "moved from"): 5.4 px a letter.
		W.STUB_CHAR_W = 5.4
		H.loadUI(SK)
		SK.Theme.SetWidth(opts.width or "normal")
		W.member("Pip Hocus", W.player.guid, { rank = "Officer", rankIndex = 1, class = "WARRIOR", level = 60 })
		W.member(opts.maker or "Bob Stout", BOB, { rank = "Raid Leader", rankIndex = 2, class = "PRIEST", level = 60 })
		SK.Identity:ReadRoster()
		SK.Profile:BuildSelf()
		SK.DB.officer[W.player.guid] = opts.officer ~= false or nil
		W.now = os.time({ year = 2026, month = 12, day = 20, hour = 15 })
		local B = SK.RaidBoard
		local e = B:Create("ony", os.time({ year = 2026, month = 12, day = 30, hour = 20 }))
		e.by = BOB
		if opts.moved then e.mv = os.time({ year = 2026, month = 12, day = 23, hour = 20 }) end
		if opts.off then e.ns = true end
		RT = SK.RaidsTab
		SK.DB.settings.raidsView = "upcoming"
		RT.selected = e.id
		RT:Build(W.stub())
		RT:Refresh()
	end
	after_each(function() if SK then SK.Theme.SetWidth("normal") end end)

	-- The "moved from" line when it has a line of its own, else nil.
	local function movedLine()
		local fs = rawget(RT, "movedText")
		return fs and fs:IsShown() and fs or nil
	end

	-- Every text in the header fits its own width, inside the column, and
	-- nothing lies over anything else.
	local function check(officer, what)
		local width = RT.RIGHT_W
		RT.title.testH = TEXT_H.title
		RT.sub.testH = TEXT_H.sub
		local boxes = { { "title", rect(RT.title, RT.detail, width, TEXT_H.title) } }
		local function text(name, fs, h)
			local r = rect(fs, RT.detail, width, h)
			assert.is_true(fs:GetStringWidth() <= r.r - r.l + 0.01, what .. ": " .. name .. " is cut: " .. fs:GetText())
			r.r = r.l + fs:GetStringWidth()
			boxes[#boxes + 1] = { name, r }
		end
		text("sub", RT.sub, TEXT_H.sub)
		if movedLine() then text("moved", movedLine(), TEXT_H.moved) end
		text("Your answer", RT.answerLabel, TEXT_H.answer)
		if officer then
			text("Officers", RT.officerLabel, TEXT_H.officers)
			for _, c in ipairs(RT.keyChips) do boxes[#boxes + 1] = { "chip " .. c.value, rect(c, RT.detail, width) } end
		end
		for _, b in ipairs(RT.signButtons) do boxes[#boxes + 1] = { "button " .. b.status, rect(b, RT.detail, width) } end
		boxes[#boxes + 1] = { "role", rect(RT.role, RT.detail, width, 24) }
		for i, a in ipairs(boxes) do
			assert.is_true(a[2].l >= 0 and a[2].r <= width, what .. ": " .. a[1] .. " leaves the column")
			for j = i + 1, #boxes do
				assert.is_true(apart(a[2], boxes[j][2]), what .. ": " .. a[1] .. " is over " .. boxes[j][1])
			end
		end
		assert.equal(66, rect(RT.signButtons[1], RT.detail, width).t) -- as before
	end

	for _, width in ipairs({ "normal", "wide", "wider" }) do
		for _, officer in ipairs({ true, false }) do
			it("reads in full at " .. width .. (officer and " for officers" or " for members"), function()
				for _, moved in ipairs({ false, true }) do
					for _, off in ipairs({ false, true }) do
						for _, maker in ipairs({ "Bob Stout", LONG }) do
							open({ width = width, officer = officer, moved = moved, off = off, maker = maker })
							local all = RT.sub:GetText() .. (movedLine() and movedLine():GetText() or "")
							assert.truthy(all:find("Wed 30 Dec, 20:00", 1, true))
							assert.truthy(all:find("Mandatory", 1, true))
							assert.truthy(all:find("made by", 1, true))
							assert.truthy(all:find(maker, 1, true))
							assert.equal(off, all:find("SR off", 1, true) ~= nil)
							assert.equal(moved, all:find("oved from Wed 23 Dec", 1, true) ~= nil)
							check(officer, table.concat({ width, tostring(moved), tostring(off), maker }, " "))
						end
					end
				end
			end)
		end
	end

	it("keeps the Officers label left of the chips, for officers only", function()
		open({})
		assert.is_true(RT.officerLabel:IsShown())
		assert.equal("Officers", RT.officerLabel:GetText())
		local label = rect(RT.officerLabel, RT.detail, RT.RIGHT_W, TEXT_H.officers)
		for _, c in ipairs(RT.keyChips) do assert.is_true(label.r < rect(c, RT.detail, RT.RIGHT_W).l) end
		open({ officer = false })
		assert.is_false(RT.officerLabel:IsShown())
	end)

	it("'moved from' takes a line of its own only when one line is too short", function()
		open({ moved = true, maker = LONG })
		assert.truthy(movedLine())
		assert.is_nil(RT.sub:GetText():find("oved from", 1, true))
		open({ moved = true, maker = LONG, width = "wide" })
		assert.is_nil(movedLine())
		assert.truthy(RT.sub:GetText():find("moved from Wed 23 Dec", 1, true))
		open({ maker = LONG })
		assert.is_nil(movedLine())
	end)
end)
