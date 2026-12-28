-- The raiders' roll window (v0.17.0). When the loot officer presses Start
-- (Sync/RollSync.lua, message LR), a small bar near the top of the screen
-- shows the item, whether you reserved it (and your points), MS / OS /
-- Pass and a countdown. MS = /roll (1-100), OS = /roll 99 (1-99), Pass
-- just closes it. It closes by itself when the time is up or the officer
-- stops the roll-out. v0.18.49: big Main spec / Off spec / Pass buttons
-- under the item, each saying what it rolls (owner's design A). Settings → Display → "Roll window in raids".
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

-- v0.19.12 (owner, 28 Dec: "doesn't make sense for it to even come up with
-- the pop-up for them right?"): whether a roll-out is for me. r = the
-- message's list of reservers, true (whoever reserved it), or nil
-- (everyone); count = my reserves on the item.
function Bar.ForMe(r, me, count)
	if r == nil then return true end
	if r == true then return (count or 0) > 0 end
	for _, g in ipairs(r) do if me and g == SK.RollSync.Short(me) then return true end end
	return false
end

-- The line under the item: your reserve and what it's worth.
-- count = how many of your reserves are on it, points = your bonus for it.
function Bar.MineText(count, points)
	if not count or count == 0 then return "Not reserved: roll MS or OS." end
	if points and points > 0 then return string.format("Reserved: +%d points on MS.", points) end
	return "Reserved: beats rolls without one."
end

function Bar.LeftText(left)
	return string.format("%d s left", math.max(0, math.ceil(left)))
end

-- v0.18.49: the big buttons' words: what it is, and what it rolls. points
-- = your bonus on this item when you reserved it (shown on Main spec).
Bar.BUTTON_WORDS = { MS = "Main spec", OS = "Off spec", pass = "Pass" }
function Bar.ButtonSub(kind, points)
	if kind == "MS" then
		return (points and points > 0) and string.format("/roll 100 \194\183 +%d points", points) or "/roll 100"
	elseif kind == "OS" then
		return "/roll 99"
	end
	return "don't want it"
end

-- Widths of the three buttons for the room inside the box: Main spec gets
-- MS_SHARE times the others; the gaps come out first.
Bar.MS_SHARE = 1.35
function Bar.ButtonWidths(inner, gap)
	local unit = (inner - gap * 2) / (Bar.MS_SHARE + 2)
	local ms = math.floor(unit * Bar.MS_SHARE)
	local rest = math.floor((inner - gap * 2 - ms) / 2)
	return ms, rest, rest
end

Bar.TOP = SP.s + SP.xxs   -- the item row's distance from the top
Bar.TRACK = SP.xxs        -- the countdown line's height

-- One big button: a W.Button with a second, smaller line under its label.
function Bar.BigButton(f, kind, look, subColor)
	local b = W.Button(f, Bar.BUTTON_WORDS[kind], 100, S.rollButton, function() Bar:Roll(kind) end, look)
	Theme.Font(b.label, "strong", nil)
	local cut = look == "primary" and S.cut or 0
	b.label:ClearAllPoints()
	b.label:SetPoint("CENTER", -cut / 2, SP.s - 1)
	b.sub = Theme.Text(b, "micro", subColor)
	b.sub:SetPoint("CENTER", -cut / 2, -(SP.s - 1))
	b.sub:SetJustifyH("CENTER")
	b.sub:SetWordWrap(false)
	b.rollKind = kind
	return b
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
	iconBtn:SetPoint("TOPLEFT", SP.m, -Bar.TOP)
	f.icon = iconBtn:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	iconBtn:SetScript("OnEnter", function(b) if Bar.info then SK.LootTab.ItemTip(b, Bar.info.i) end end)
	iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	-- v0.18.49 (owner, 21 Dec: "make the MS > OS > Pass on the pop-up more
	-- obvious", picked design A): three big buttons under the item, each
	-- saying what it rolls. Main spec is the widest and gold.
	f.ms = Bar.BigButton(f, "MS", "primary", "onAccent")
	f.ms.tooltip = "Main spec: /roll (1-100). Your points count if you reserved it."
	f.os = Bar.BigButton(f, "OS", "outline", "text")
	f.os.tooltip = "Off spec: /roll 99 (1-99). Your points don't count; a reserve still beats OS rolls without one."
	f.pass = Bar.BigButton(f, "pass", "muted", "dim")
	f.pass.tooltip = "Pass: no roll, the window closes."

	f.title = Theme.Text(f, "title", "text")
	f.title:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", SP.s, 0)
	f.title:SetWordWrap(false)
	f.text = Theme.Text(f, "small", "dim")
	f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -SP.xxs)
	f.text:SetWordWrap(false)

	-- Countdown along the bottom edge, with the seconds left top right.
	f.track = f:CreateTexture(nil, "ARTWORK")
	f.track:SetPoint("BOTTOMLEFT", 1, 1)
	f.track:SetPoint("BOTTOMRIGHT", -1, 1)
	f.track:SetHeight(Bar.TRACK)
	Theme.Solid(f.track, "raised")
	f.fill = f:CreateTexture(nil, "OVERLAY")
	f.fill:SetPoint("BOTTOMLEFT", 1, 1)
	f.fill:SetHeight(Bar.TRACK)
	Theme.Solid(f.fill, "accent")
	f.left = Theme.Text(f, "small", "dim")
	f.left:SetPoint("RIGHT", f, "TOPRIGHT", -SP.m, -(Bar.TOP + S.rollIcon / 2))
	f.left:SetJustifyH("RIGHT")
	self.box = f
	return f
end

-- v0.18.49: size the box for its words (like W.FitBox: wider first, then
-- wrapping with the box taller, never past S.popupMax) and lay the three
-- buttons out under them.
function Bar.Fit(f)
	local leftX = SP.m + S.rollIcon + SP.s
	local rightW = SP.l + math.ceil(W.TextWidth(f.left)) + SP.m
	local words = math.max(W.TextWidth(f.title), W.TextWidth(f.text))
	local maxW = S.popupMax
	local scale = tonumber(f:GetScale()) or 1
	local screen = tonumber(UIParent:GetWidth()) or 0
	if screen > 0 and scale > 0 then maxW = math.min(maxW, math.floor(screen / scale) - SP.xxl) end
	local w = math.max(S.rollBar[1], math.min(maxW, math.ceil(leftX + words + rightW)))
	local room = w - leftX - rightW
	local wrap = words > room
	for _, fs in ipairs({ f.title, f.text }) do
		fs:SetWordWrap(wrap)
		fs:SetWidth(room)
	end
	local block = W.TextHeight(f.title, room) + SP.xxs + W.TextHeight(f.text, room)
	local top = math.max(S.rollIcon, math.ceil(block))
	local h = math.max(S.rollBar[2], Bar.TOP + top + SP.s + S.rollButton + SP.m + Bar.TRACK)
	f:SetSize(w, h)
	local ms, os, pass = Bar.ButtonWidths(w - SP.m * 2, SP.s)
	f.ms:SetWidth(ms)
	f.os:SetWidth(os)
	f.pass:SetWidth(pass)
	f.ms:ClearAllPoints()
	f.ms:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", SP.m, SP.m + Bar.TRACK)
	f.os:ClearAllPoints()
	f.os:SetPoint("LEFT", f.ms, "RIGHT", SP.s, 0)
	f.pass:ClearAllPoints()
	f.pass:SetPoint("LEFT", f.os, "RIGHT", SP.s, 0)
	for _, b in ipairs({ f.ms, f.os, f.pass }) do b.sub:SetWidth(b:GetWidth() - SP.s * 2) end
	f.fitW, f.fitH, f.fitWrap = w, h, wrap
	return w, h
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
	local me, count, points = Compat.PlayerGUID(), 0, 0
	if not info.sample then
		local st, rs = R:State(), R:Get()
		local ev = R.Event(info.e)
		if rs and ev then
			local picks = R.PicksOf(rs, info.e, R.EventLimits(st, ev), R.EventLootSet(st, ev))
			for _, r in ipairs(R.ReservedBy(picks, info.i)) do if r.guid == me then count = r.count end end
		end
		points = st and me and R.PointsOf(st, me, info.i) or 0
		if not Bar.ForMe(info.r, me, count) then
			if self.info then self:HideBar() end -- the roll before it is over
			return
		end
	end
	local f = self:Build()
	info.ends = info.at + info.d
	self.info = info
	if info.sample then
		f.icon:SetTexture(Theme.TEX.loot)
		f.title:SetText("Drag the roll window where you want it")
		f.text:SetText("A sample: Main spec, Off spec and Pass only close it.")
	else
		local look = R.ItemLook(info.i)
		-- v0.18.8 (owner's screenshot: no item picture): ItemLook's icon is the
		-- game's file ID or a full path already; adding ICON_PATH broke both.
		f.icon:SetTexture(look.icon or Theme.TEX.loot)
		f.title:SetText(SK.LootTab.ItemText(info.i, true))
		info.points = count > 0 and points or 0
		f.text:SetText(Bar.MineText(count, points))
	end
	f:SetScale(SK.DB.settings.window.scale or 1)
	-- v0.18.5: the bar fits the item's name and the line under it.
	f.ms.sub:SetText(Bar.ButtonSub("MS", info.points))
	f.os.sub:SetText(Bar.ButtonSub("OS"))
	f.pass.sub:SetText(Bar.ButtonSub("pass"))
	f.left:SetText(Bar.LeftText(info.d))
	Bar.Fit(f)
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
