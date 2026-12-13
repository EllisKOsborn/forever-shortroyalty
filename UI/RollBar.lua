-- The raiders' roll window (v0.17.0). When the loot officer presses Start
-- (Sync/RollSync.lua, message LR), a small bar near the top of the screen
-- shows the item, whether you reserved it (and your points), MS / OS /
-- Pass and a countdown. MS = /roll (1-100), OS = /roll 99 (1-99), Pass
-- just closes it. It closes by itself when the time is up or the officer
-- stops the roll-out. Settings → Display → "Roll window in raids".
-- v0.18.16 (owner's screenshot: "The roll window should be movable around
-- the screen"): drag it anywhere; it remembers the place
-- (settings.rollBarPos). /sr rollbar (or Settings → Advanced → Place)
-- shows a sample to drag before a roll; /sr reset puts it back.
local _, SK = ...

local Bar = SK:NewModule("RollBar")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local R = SK.Reserves
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

Bar.FRAME_NAME = "ShortRoyaltyRollBar"
Bar.ROLLS = { MS = { 1, 100 }, OS = { 1, 99 } }

Bar.info = nil   -- the roll-out showing: { from, e, i, d, n, at, ends }
Bar.box = nil
Bar.ticker = nil

---------------------------------------------------------------------------
-- Pure (tested)
---------------------------------------------------------------------------
-- Whether to show a roll-out: the setting, and not one already over.
function Bar.Offer(enabled, info, now)
	if not enabled or type(info) ~= "table" then return false end
	return now < info.at + info.d
end

-- The line under the item: your reserve and what it's worth.
-- count = how many of your reserves are on it, points = your bonus for it.
function Bar.MineText(count, points)
	if not count or count == 0 then return "Not reserved: roll MS or OS." end
	if points and points > 0 then return string.format("Reserved: +%d points on MS.", points) end
	return "Reserved: beats rolls without one."
end

function Bar.LeftText(left)
	return string.format("%d s", math.max(0, math.ceil(left)))
end

---------------------------------------------------------------------------
-- The bar
---------------------------------------------------------------------------
function Bar:Build()
	if self.box then return self.box end
	local f = CreateFrame("Frame", Bar.FRAME_NAME, UIParent)
	f:SetSize(S.rollBar[1], S.rollBar[2])
	Bar.Place(f)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(b) b:StartMoving() end)
	f:SetScript("OnDragStop", function(b)
		b:StopMovingOrSizing()
		local point, _, relPoint, x, y = b:GetPoint(1)
		if point then SK.DB.settings.rollBarPos = { point = point, relPoint = relPoint, x = x, y = y } end
	end)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	tinsert(UISpecialFrames, Bar.FRAME_NAME) -- Esc closes it (same as Pass)
	local edge = f:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 1, -1)
	edge:SetPoint("BOTTOMLEFT", 1, 1)
	edge:SetWidth(SP.xxs)
	Theme.Solid(edge, "accent")

	-- The item's icon, with its tooltip on hover.
	local iconBtn = CreateFrame("Button", nil, f)
	iconBtn:SetSize(S.rollIcon, S.rollIcon)
	iconBtn:SetPoint("LEFT", SP.m, SP.xxs)
	f.icon = iconBtn:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	iconBtn:SetScript("OnEnter", function(b) if Bar.info then SK.LootTab.ItemTip(b, Bar.info.i) end end)
	iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	f.pass = W.Button(f, "Pass", nil, S.control, function() Bar:Roll("pass") end, "quiet")
	f.pass:SetPoint("RIGHT", -SP.s, SP.xxs)
	f.os = W.Button(f, "OS", 44, S.control, function() Bar:Roll("OS") end)
	f.os:SetPoint("RIGHT", f.pass, "LEFT", -SP.xs, 0)
	f.os.tooltip = "Off spec: /roll 99 (1-99). Your points don't count; a reserve still beats OS rolls without one."
	f.ms = W.Button(f, "MS", 44, S.control, function() Bar:Roll("MS") end, "primary")
	f.ms:SetPoint("RIGHT", f.os, "LEFT", -SP.xs, 0)
	f.ms.tooltip = "Main spec: /roll (1-100). Your points count if you reserved it."

	f.title = Theme.Text(f, "body", "text")
	f.title:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", SP.s, 0)
	f.title:SetPoint("RIGHT", f.ms, "LEFT", -SP.s, 0)
	f.title:SetWordWrap(false)
	f.text = Theme.Text(f, "small", "dim")
	f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -SP.xxs)
	f.text:SetPoint("RIGHT", f.ms, "LEFT", -SP.s, 0)
	f.text:SetWordWrap(false)

	-- Countdown along the bottom edge, with the seconds left beside Pass.
	f.track = f:CreateTexture(nil, "ARTWORK")
	f.track:SetPoint("BOTTOMLEFT", 1, 1)
	f.track:SetPoint("BOTTOMRIGHT", -1, 1)
	f.track:SetHeight(SP.xxs)
	Theme.Solid(f.track, "raised")
	f.fill = f:CreateTexture(nil, "OVERLAY")
	f.fill:SetPoint("BOTTOMLEFT", 1, 1)
	f.fill:SetHeight(SP.xxs)
	Theme.Solid(f.fill, "accent")
	f.left = Theme.Text(f, "small", "dim")
	f.left:SetPoint("TOPRIGHT", -SP.s, -SP.xs)
	self.box = f
	return f
end

-- Where the bar sits: where it was dragged to, else under the reminder.
function Bar.Place(f)
	local pos = SK.DB.settings.rollBarPos
	f:ClearAllPoints()
	if type(pos) == "table" and pos.point then
		f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
	else
		f:SetPoint("TOP", UIParent, "TOP", 0, -(S.flightBoxY + S.flightBox[2] + S.reminderBox[2] + SP.m * 2))
	end
end

-- /sr reset: back to its first place.
function Bar:ResetPosition()
	SK.DB.settings.rollBarPos = nil
	if self.box then Bar.Place(self.box) end
end

-- A sample bar to drag into place before a roll (no roll is made).
Bar.SAMPLE_FOR = 30
function Bar:Sample()
	self:ShowBar({ sample = true, at = Compat.Now(), d = Bar.SAMPLE_FOR, n = 0 })
end

function Bar:Draw(now)
	local f, info = self.box, self.info
	if not f or not info then return end
	local left = math.max(0, info.ends - now)
	f.fill:SetWidth(math.max(1, ((f.fitW or S.rollBar[1]) - 2) * (left / info.d)))
	f.left:SetText(Bar.LeftText(left))
	if left <= 0 then self:HideBar() end
end

function Bar:ShowBar(info)
	if SK.LootMaster.Off() and not (info and info.sample) then return end -- v0.18.16 Loot off
	local now = Compat.Now()
	if not info or not (info.sample or Bar.Offer(SK.DB.settings.rollBar ~= false, info, now)) then return end
	local f = self:Build()
	info.ends = info.at + info.d
	self.info = info
	if info.sample then
		f.icon:SetTexture(Theme.TEX.loot)
		f.title:SetText("Drag the roll window where you want it")
		f.text:SetText("A sample: MS, OS and Pass only close it.")
	else
		local look = R.ItemLook(info.i)
		-- v0.18.8 (owner's screenshot: no item picture): ItemLook's icon is the
		-- game's file ID or a full path already; adding ICON_PATH broke both.
		f.icon:SetTexture(look.icon or Theme.TEX.loot)
		f.title:SetText(SK.LootTab.ItemText(info.i, true))
		local me = Compat.PlayerGUID()
		local count = 0
		local st, rs = R:State(), R:Get()
		local ev = R.Event(info.e)
		if rs and ev then
			local picks = R.PicksOf(rs, info.e, R.EventLimits(st, ev), R.EventLootSet(st, ev))
			for _, r in ipairs(R.ReservedBy(picks, info.i)) do if r.guid == me then count = r.count end end
		end
		f.text:SetText(Bar.MineText(count, st and me and R.PointsOf(st, me, info.i) or 0))
	end
	f:SetScale(SK.DB.settings.window.scale or 1)
	-- v0.18.5: the bar fits the item's name and the line under it.
	W.FitBox(f, { left = SP.m + S.rollIcon + SP.s, right = { f.ms, f.os, f.pass }, edge = SP.s, min = S.rollBar })
	self:Draw(now)
	Motion.In(f, M.open, M.openScale, "TOP")
	W.ScanCutSoon(f, "roll window")
	if self.ticker then self.ticker:Cancel() end
	self.ticker = SK.NewTicker(1, function() Bar:Draw(Compat.Now()) end)
end

function Bar:HideBar()
	self.info = nil
	if self.ticker then self.ticker:Cancel() end
	self.ticker = nil
	if self.box and self.box:IsShown() then Motion.Out(self.box, M.close) end
end

-- kind = "MS" | "OS" | "pass". Rolling closes the bar (one roll counts).
function Bar:Roll(kind)
	local r = Bar.ROLLS[kind]
	if r and not (self.info and self.info.sample) then Compat.RandomRoll(r[1], r[2]) end
	self:HideBar()
end

SK:On("ROLLBAR_SHOW", function(info) Bar:ShowBar(info) end)
SK:On("ROLLBAR_STOP", function(from, n)
	if Bar.info and Bar.info.from == from and Bar.info.n <= n then Bar:HideBar() end
end)
