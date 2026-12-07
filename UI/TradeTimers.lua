-- Trade timers (v0.18.7; owner, 7 Dec: Gargul "has a popup that tracks when
-- I got stuff in my bag and how much longer I can trade it for").
--
-- A small window for the loot officer listing what in their bags still has
-- to go to someone:
--   * items the game says can still be traded, with the time left (the
--     "You may trade this item … for the next 1 hour 52 min" tooltip line,
--     Compat.BagTradeTimes), shortest first;
--   * items owed from tonight's Hand out list that master loot put in your
--     bags (bind on equip: no time limit).
-- Each row says who it's for when Hand out knows; clicking it opens the
-- trade (HO:Give). It shows by itself when there's something to list,
-- officers only; the x hides it until something new arrives. Settings →
-- Display → "Trade timers". Nothing here is sent to anyone.
local _, SK = ...

local TT = SK:NewModule("TradeTimers")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

TT.FRAME_NAME = "ShortRoyaltyTradeTimers"
TT.MAX_ROWS = 8          -- rows shown; then "and N more"
TT.SCAN_EVERY = 60       -- read the bags again at least this often (seconds)
TT.TICK = 15             -- redraw the times this often
TT.SCAN_DELAY = 2        -- after the bags change
TT.SOON = 20 * 60        -- under 20 minutes left: shown in the alert colour

TT.found = {}            -- last scan: { { bag, slot, itemID, left } }
TT.scanAt = nil
TT.rows = {}
TT.dismissed = nil       -- the key of the list the x was pressed on
TT.stats = { scans = 0, lastCount = 0, lastWhy = nil }

---------------------------------------------------------------------------
-- Pure (tested)
---------------------------------------------------------------------------
-- "1 h 52 min", "52 min", "under 1 min"; nil left = "no time limit".
function TT.TimeText(left)
	if left == nil then return "no time limit" end
	if left < 60 then return "under 1 min" end
	local h, m = math.floor(left / 3600), math.floor((left % 3600) / 60)
	if h > 0 then return string.format("%d h %d min", h, m) end
	return string.format("%d min", m)
end

-- found = the last scan, elapsed = seconds since it, give = tonight's Hand
-- out list (or nil). Each found item takes the first owed entry for the
-- same item (not given yet); owed entries put in my bags by master loot
-- (e.bag) without a timer follow. Timed rows shortest first.
-- Row = { itemID, left = seconds or nil, entry = owed entry or nil }.
function TT.Rows(found, elapsed, give)
	local rows, used = {}, {}
	for _, f in ipairs(found or {}) do
		local entry
		for _, e in ipairs(give or {}) do
			if not e.done and not used[e] and e.i == f.itemID then entry = e; break end
		end
		if entry then used[entry] = true end
		local left = f.left and math.max(0, f.left - (elapsed or 0)) or nil
		if left == nil or left > 0 then rows[#rows + 1] = { itemID = f.itemID, left = left, timed = f.left ~= nil, entry = entry } end
	end
	table.sort(rows, function(a, b)
		if a.timed ~= b.timed then return a.timed end
		if a.timed and a.left ~= b.left then return a.left < b.left end
		return a.itemID < b.itemID
	end)
	for _, e in ipairs(give or {}) do
		if e.bag and not e.done and not used[e] then rows[#rows + 1] = { itemID = e.i, entry = e } end
	end
	return rows
end

-- Identifies the list (so the x hides it until something new arrives).
function TT.Key(rows)
	local ids = {}
	for _, r in ipairs(rows) do ids[#ids + 1] = tostring(r.itemID) end
	table.sort(ids)
	return table.concat(ids, ",")
end

---------------------------------------------------------------------------
-- Reading the bags
---------------------------------------------------------------------------
local function enabled()
	return SK.DB and SK.DB.settings.tradeTimers ~= false and SK.RaidBoard.OfficerView()
end

local function night()
	local _, n = SK.LootNight:Current(false)
	return n
end

function TT:Scan()
	if not enabled() then return self:HideBox() end
	local found, why = Compat.BagTradeTimes()
	self.found, self.scanAt = found, Compat.Now()
	self.stats.scans, self.stats.lastCount, self.stats.lastWhy = self.stats.scans + 1, #found, why
	self:Update()
end

function TT:ScanSoon()
	SK:Debounce("tradetimers", TT.SCAN_DELAY, function() TT:Scan() end)
end

function TT:Update()
	if not enabled() then return self:HideBox() end
	local n = night()
	local now = Compat.Now()
	self.rows = TT.Rows(self.found, self.scanAt and (now - self.scanAt) or 0, n and n.give)
	if #self.rows == 0 then return self:HideBox() end
	local key = TT.Key(self.rows)
	if self.dismissed and self.dismissed == key then return self:HideBox() end
	self.dismissed = nil
	self:Draw()
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function itemText(id)
	return SK.LootTab and SK.LootTab.ItemText and SK.LootTab.ItemText(id) or ("item " .. id)
end

local function forText(r)
	local g = r.entry and r.entry.g
	local m = g and SK.Identity:Member(g)
	if m and m.name then return "for " .. m.name end
	return r.entry and "owed" or "not handed out"
end

function TT:Build()
	if self.box then return self.box end
	local f = CreateFrame("Frame", TT.FRAME_NAME, UIParent)
	f:SetSize(S.tradeBox[1], S.tradeBox[2])
	f:SetPoint("RIGHT", UIParent, "RIGHT", -SP.xxl, S.tradeBoxY)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(b) b:StartMoving() end)
	f:SetScript("OnDragStop", function(b) b:StopMovingOrSizing() end)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	local edge = f:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 1, -1)
	edge:SetPoint("BOTTOMLEFT", 1, 1)
	edge:SetWidth(SP.xxs)
	Theme.Solid(edge, "accent")
	f.close = W.CloseButton(f, function() TT:Dismiss() end)
	f.close:SetPoint("TOPRIGHT", -SP.xs, -SP.xs)
	f.title = Theme.Text(f, "body", "text")
	f.title:SetPoint("TOPLEFT", SP.m, -SP.s)
	f.title:SetText("Trade timers")
	f.lines = {}
	f.more = Theme.Text(f, "small", "dim")
	self.box = f
	return f
end

local function line(f, i)
	local b = f.lines[i]
	if b then return b end
	b = CreateFrame("Button", nil, f)
	b:SetHeight(S.row)
	b:SetPoint("TOPLEFT", SP.m, -(SP.s + S.row + (i - 1) * S.row))
	b:SetPoint("RIGHT", -SP.m, 0)
	b.item = Theme.Text(b, "body", "text")
	b.item:SetPoint("LEFT")
	b.item:SetWordWrap(false)
	b.who = Theme.Text(b, "small", "dim")
	b.who:SetPoint("LEFT", b.item, "RIGHT", SP.s, 0)
	b.who:SetWordWrap(false)
	b.time = Theme.Text(b, "small", "dim")
	b.time:SetPoint("RIGHT")
	b.time:SetJustifyH("RIGHT")
	b:SetScript("OnClick", function(btn) TT:Click(btn.row) end)
	b:SetScript("OnEnter", function(btn)
		if not btn.row then return end
		SK.LootTab.ItemTip(btn, btn.row.itemID)
		if btn.row.entry and not btn.row.entry.done then
			Theme.TipLine(GameTooltip, "Click: open a trade with them (the item goes in).", "dim")
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.lines[i] = b
	return b
end

function TT:Draw()
	local f = self:Build()
	local rows = self.rows
	local shown = math.min(#rows, TT.MAX_ROWS)
	local width = W.TextWidth(f.title) + SP.m * 2 + S.control
	for i = 1, math.max(shown, #f.lines) do
		local r = rows[i]
		if i <= shown then
			local b = line(f, i)
			b.row = r
			b.item:SetText(itemText(r.itemID))
			b.who:SetText(forText(r))
			b.time:SetText(Theme.Paint(r.left and r.left < TT.SOON and "spark" or "dim", TT.TimeText(r.left)))
			b:Show()
			width = math.max(width, SP.m * 2 + W.TextWidth(b.item) + SP.s + W.TextWidth(b.who) + SP.l + W.TextWidth(b.time))
		elseif f.lines[i] then
			f.lines[i].row = nil
			f.lines[i]:Hide()
		end
	end
	local rowsH = shown * S.row
	if #rows > shown then
		f.more:SetText(string.format("and %d more", #rows - shown))
		f.more:ClearAllPoints()
		f.more:SetPoint("TOPLEFT", SP.m, -(SP.s + S.row + rowsH))
		f.more:Show()
		rowsH = rowsH + S.row
	else
		f.more:Hide()
	end
	width = math.min(math.max(width, S.tradeBox[1]), S.popupMax)
	for i = 1, shown do
		local b = f.lines[i]
		-- What's left for the item's name after "for Name" and the time.
		local room = width - SP.m * 2 - SP.s - W.TextWidth(b.who) - SP.l - W.TextWidth(b.time)
		b.item:SetWidth(math.max(40, math.min(W.TextWidth(b.item), room)))
	end
	f:SetSize(width, math.max(S.tradeBox[2], SP.s * 2 + S.row + rowsH))
	f:SetScale(SK.DB.settings.window.scale or 1)
	if not f:IsShown() then Motion.In(f, M.open, M.openScale, "RIGHT") end
	W.ScanCutSoon(f, "trade timers")
	if not self.ticker then
		self.ticker = SK.NewTicker(TT.TICK, function()
			if self.scanAt and Compat.Now() - self.scanAt >= TT.SCAN_EVERY then self:Scan() else self:Update() end
		end)
	end
end

function TT:Click(r)
	if not r or not r.entry or r.entry.done then return end
	local n = night()
	if not n then return end
	SK.Handout:Give(n, r.entry)
	if SK.Handout.last then SK:Print("%s", SK.Handout.last) end
end

function TT:Dismiss()
	self.dismissed = TT.Key(self.rows)
	self:HideBox()
end

function TT:HideBox()
	if self.ticker then self.ticker:Cancel() end
	self.ticker = nil
	if self.box and self.box:IsShown() then Motion.Out(self.box, M.close) end
end

SK:RegisterEvent("BAG_UPDATE_DELAYED", function() TT:ScanSoon() end)
SK:RegisterEvent("LOOT_CLOSED", function() TT:ScanSoon() end)
SK:RegisterEvent("TRADE_CLOSED", function() TT:ScanSoon() end)
function TT:OnLogin() SK.After(10, function() TT:Scan() end) end
SK:On("LOOTNIGHT_UPDATED", function() if TT.scanAt then TT:Update() end end)
