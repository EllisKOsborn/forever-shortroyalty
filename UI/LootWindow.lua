-- The loot window (v0.18.12; owner, 8 Dec: "get the loot awarding tools in
-- its separate window … just a separate window", then: "It needs to be a
-- small window that's movable and usable in-game … add a button to it which
-- opens the full module, but the bulk should be doable via the separate
-- small window").
--
-- A small movable window for the master looter, like Gargul's: pick a drop,
-- Start / Stop the roll, Clear, see the rolls ranked (click one to pick the
-- winner), Award, Disenchant. v0.18.13 (owner, 8 Dec, Gargul screenshot:
-- "all that's needed is start and stop (start triggers a reroll if I click
-- it after the rolling is done), post results should come automatically",
-- "I … always have up on my screen"): no Post results / Re-roll buttons
-- (the results go out when the timer runs out, Start reads Re-roll once
-- it's over), Clear, and it opens again after a reload if it was open
-- (settings.lootWindowOpen). "Full view" opens Loot night
-- on the Loot page (raid check, lock reserves, Hand out, End of night).
-- The actions are LootTab's (LT:StartStop, LT:Award…); LT:RollState gives
-- the rolls. Opens by itself on Alt-click and "Roll with Short Royalty"
-- (LOOTNIGHT_SHOW); also /sr lm. Officer tools only. Esc closes it; it
-- remembers where you drag it (settings.lootWindow); /sr reset centres it.
local _, SK = ...

local LW = SK:NewModule("LootWindow")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

LW.FRAME_NAME = "ShortRoyaltyLootWindow"
LW.W = 340             -- the window's width
LW.HEAD = 30           -- title row
LW.ROWS = 6            -- rolls shown before the list scrolls
LW.STATUS_H = 18
LW.GAP = 6
LW.DE_W = 110          -- the Disenchant button (Award takes the rest of the row)
LW.START_W = 110       -- Start / Stop (40 s) / Re-roll keep one width

---------------------------------------------------------------------------
-- Pure (tested)
---------------------------------------------------------------------------
-- Width, height, the inner width and the roll list's height.
function LW.Size()
	local inner = LW.W - SP.m * 2
	local listH = S.header + LW.ROWS * S.row
	local h = SP.m + LW.HEAD + LW.GAP + S.control + LW.GAP + LW.STATUS_H + LW.GAP + S.control + SP.s +
		listH + SP.s + S.control + LW.GAP + S.controlSmall + SP.m
	return LW.W, h, inner, listH
end

-- The chosen scale (the main window's), shrunk to fit the screen.
function LW.FitScale(chosen, w, h, screenW, screenH)
	local fit = 1e9
	if screenW and screenW > 0 then fit = math.min(fit, screenW * 0.96 / w) end
	if screenH and screenH > 0 then fit = math.min(fit, screenH * 0.94 / h) end
	return math.max(0.5, math.min(chosen or 1, fit))
end

-- One line under the item: who reserved it, who hasn't rolled, time's up.
-- rs = LT:RollState().
function LW.StatusText(rs)
	if rs.off then return Theme.Paint("bad", "Loot is off.") .. " Press Loot on to use it again." end
	if not rs.night then return "No raid tonight: a loot night starts 3 hours before a raid on the Raids page." end
	if not rs.cur then return "Alt-click an item (loot window, bags or chat), or pick a drop above." end
	local res = #rs.reservers == 0 and "Nobody reserved it" or string.format("Reserved by %d", #rs.reservers)
	if rs.open then return "No reserver rolled  ·  Open to all lets everyone roll" end -- v0.19.12
	if rs.timeUp then return res .. "  ·  time's up: Award, or Re-roll" end
	if #rs.waiting > 0 then return res .. "  ·  waiting for " .. table.concat(rs.waiting, ", ") end
	if #rs.reservers > 0 and #rs.rows > 0 then return res .. "  ·  all of them rolled" end
	return res
end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------
local function LT() return SK.LootTab end
local function nameOf(guid) return (SK.Identity:Member(guid) or {}).name or "?" end

local function savePosition(f)
	local point, _, relPoint, x, y = f:GetPoint(1)
	SK.DB.settings.lootWindow = { point = point, relPoint = relPoint, x = x, y = y }
end

function LW:ApplyScale()
	if not self.frame then return end
	local w, h = LW.Size()
	self.frame:SetScale(LW.FitScale(SK.DB.settings.window.scale or 1, w, h, UIParent:GetWidth(), UIParent:GetHeight()))
end

LW.COLUMNS = {
	{ key = "name", title = "Name", width = 130 },
	{ key = "res", title = "Type", width = 104 },
	{ key = "total", title = "Total", width = LW.W - SP.m * 2 - 130 - 104 - SP.m, align = "RIGHT" },
}

local function setCell(fs, r, col)
	local lt = LT()
	if r.extra then -- a roll that doesn't count
		if col.key == "name" then fs:SetText(Theme.Paint("faint", nameOf(r.guid) .. (r.why == "again" and (" [" .. r.n .. "]") or "")))
		elseif col.key == "res" then fs:SetText(Theme.Paint("faint", lt.EXTRA_TEXT[r.why] or r.why))
		else fs:SetText(Theme.Paint("faint", tostring(r.roll))) end
		return
	end
	if col.key == "name" then fs:SetText(lt.Who(r.guid))
	elseif col.key == "res" then fs:SetText(Theme.Paint(r.spec == "MS" and "text" or "dim", lt.TypeText(r)))
	else
		fs:SetText(Theme.Paint(lt.TotalTone(r, lt.winner), tostring(r.total)) .. (r.tie and Theme.Paint("spark", " tie") or ""))
	end
end

local function rowTip(row, r)
	if r.extra then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(nameOf(r.guid), Theme.RGB("text"))
	Theme.TipLine(GameTooltip, string.format("%d + %d = %d (%s)", r.roll or 0, r.bonus or 0, r.total or 0, LT().TypeText(r)), "dim")
	Theme.TipLine(GameTooltip, "Click to pick them, then Award.", "dim")
	GameTooltip:Show()
end

function LW:Build()
	if self.frame then return self.frame end
	local w, h, inner, listH = LW.Size()
	local pos = SK.DB.settings.lootWindow or {}
	local f = CreateFrame("Frame", LW.FRAME_NAME, UIParent)
	f:SetSize(w, h)
	f:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or pos.point or "CENTER", pos.x or 0, pos.y or 0)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() f:StartMoving() end)
	f:SetScript("OnDragStop", function() f:StopMovingOrSizing(); savePosition(f) end)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	local wash = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	wash:SetPoint("TOPLEFT", 1, -1)
	wash:SetPoint("TOPRIGHT", -1, -1)
	wash:SetHeight(math.floor(h * 0.62))
	Theme.Gradient(wash, "VERTICAL", { "glassPage" }, { "glassPage", 0 })
	local edge = f:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 1, -1)
	edge:SetPoint("BOTTOMLEFT", 1, 1)
	edge:SetWidth(SP.xxs)
	Theme.Solid(edge, "accent")
	tinsert(UISpecialFrames, LW.FRAME_NAME) -- Esc closes it

	local y = SP.m
	-- Title row: "Loot master", Full view, close. Drag anywhere to move.
	f.title = Theme.Text(f, "title", "text")
	f.title:SetPoint("LEFT", f, "TOPLEFT", SP.m, -(y + LW.HEAD / 2))
	f.title:SetText("Loot master")
	f.close = W.CloseButton(f, function() LW:Close() end)
	f.close:SetPoint("RIGHT", f, "TOPRIGHT", -SP.s, -(y + LW.HEAD / 2))
	f.full = W.Button(f, "Full view", nil, S.controlSmall, function() LW:FullView(false) end, "quiet")
	f.full:SetPoint("RIGHT", f.close, "LEFT", -SP.s, 0)
	f.full.tooltip = "Loot night on the Loot page: the raid check, lock reserves, Hand out, End of night."
	-- v0.18.16 (owner: "a panic turn off button for loot").
	f.off = W.Button(f, "Loot off", nil, S.controlSmall, function() SK.LootMaster:SetOff(not SK.LootMaster.Off()) end, "quiet")
	f.off:SetPoint("RIGHT", f.full, "LEFT", -SP.xs, 0)
	f.off.tooltip = "Something going wrong? Turns every loot helper off on your game: no rolls read, no chat lines, " ..
		"no roll pop-ups, no trades or whispers. Press again (Loot on) to turn it back on."
	y = y + LW.HEAD + LW.GAP

	-- Which drop to roll out.
	f.item = W.Menu(f, {
		width = inner,
		items = function() return LW:DropItems() end,
		get = function() local n = LT().night; return n and n.current end,
		set = function(v)
			local n = LT().night
			if n and v then SK.LootNight:Select(n.e, v); LT().winner = nil end
			LT():Refresh()
		end,
	})
	f.item:SetPoint("TOPLEFT", SP.m, -y)
	y = y + S.control + LW.GAP
	f.status = Theme.Text(f, "small", "dim")
	f.status:SetPoint("TOPLEFT", SP.m, -y)
	f.status:SetWidth(inner)
	f.status:SetHeight(LW.STATUS_H)
	f.status:SetJustifyH("LEFT")
	f.status:SetWordWrap(false)
	f.status.mayCut = true -- a long "waiting for" list may end in "…"
	y = y + LW.STATUS_H + LW.GAP

	-- Start / Stop (Re-roll once it's over), Clear; Next line only while
	-- chat lines wait (the game refused to send one).
	f.start = W.Button(f, "Start", LW.START_W, S.control, function() LT():StartStop() end, "primary")
	f.start:SetPoint("TOPLEFT", SP.m, -y)
	f.start.tooltip = "Raid warning \"Roll for <item>\", who reserved it, and the roll timer. " ..
		"When the timer runs out the results go to raid chat; Stop ends it early and posts them. " ..
		"Once it's over the button reads Re-roll: the rolls start again. " ..
		"A reserved item is only for the players who reserved it; if none of them rolls, the button reads Open to all."
	f.clear = W.Button(f, "Clear", nil, S.control, function() LT():Clear() end)
	f.clear:SetPoint("LEFT", f.start, "RIGHT", SP.s, 0)
	f.clear.tooltip = "Stops the roll and clears the item and its rolls."
	f.next = W.Button(f, "Next line", nil, S.control, function() LT():NextLine() end)
	f.next:SetPoint("TOPRIGHT", -SP.m, -y)
	f.next.tooltip = "Chat lines the game didn't send: this sends them now, or types them into the chat box for you to press Enter."
	y = y + S.control + SP.s

	-- The rolls, best first.
	f.list = W.List(f, {
		columns = LW.COLUMNS, setCell = setCell, onEnter = rowTip,
		onClick = function(r) if not r.extra then LT().winner = r.guid; LT():Refresh() end end,
	})
	f.list:SetPoint("TOPLEFT", SP.m, -y)
	f.list:SetSize(inner, listH)
	f.list:SetEmptyText("Press Start, then players /roll (MS) or /roll 99 (OS).")
	y = y + listH + SP.s

	-- Award, Disenchant.
	f.de = W.Button(f, "Disenchant", LW.DE_W, S.control, function() LT():Disenchant(f.de, f.dePick) end)
	f.de:SetPoint("TOPRIGHT", -SP.m, -y)
	f.de.tooltip = "To tonight's disenchanter (asked the first time), even after people rolled. Nobody's points change."
	f.dePick = W.PopMenu(f, 220)
	f.award = W.Button(f, "Award", inner - LW.DE_W - SP.s, S.control, function() LT():Award() end, "primary")
	f.award:SetPoint("TOPLEFT", SP.m, -y)
	f.award.tooltip = "To the picked roll (the top one unless you click another): raid chat and the history; " ..
		"with master loot, or the item in your bags, it goes to them (trade, or a whisper)."
	y = y + S.control + LW.GAP

	-- Still to hand out (Full view has the list).
	f.owed = Theme.Text(f, "small", "dim")
	f.owed:SetPoint("LEFT", f, "TOPLEFT", SP.m, -(y + S.controlSmall / 2))
	f.hand = W.Button(f, "Hand out", nil, S.controlSmall, function() LW:FullView(true) end, "quiet")
	f.rowY = -(y + S.controlSmall / 2)
	f.hand:SetPoint("RIGHT", f, "TOPRIGHT", -SP.m, f.rowY)
	f.hand.tooltip = "What's still to hand out, the disenchanter and loot rules (Full view)."
	-- v0.18.25 (owner, 11 Dec: "Take all" was missing from the game's popup
	-- on raid night): the same thing here, while a loot window is open and
	-- you're the master looter.
	f.take = W.Button(f, "Take all", nil, S.controlSmall, function() SK.Handout:TakeAll() end, "quiet")
	f.take:SetPoint("RIGHT", f.hand, "LEFT", -SP.s, 0)
	f.take.tooltip = "Every item in the open loot window to your bags (master loot). Roll them out later with Alt-click."

	self.frame = f
	self:ApplyScale()
	f:SetScript("OnShow", function() LW:Refresh() end)
	f:SetScript("OnHide", function()
		f:SetAlpha(1)
		-- Closed by you (×, Esc, /sr lm): don't open it after the next reload.
		if not LW.loggingOut then SK.DB.settings.lootWindowOpen = nil end
	end)
	SK:RegisterEvent("LOOT_OPENED", function() LW:Refresh() end)
	SK:RegisterEvent("LOOT_CLOSED", function() LW:Refresh() end)
	SK:RegisterEvent("LOOT_SLOT_CLEARED", function() LW:Refresh() end)
	SK:RegisterEvent("UI_SCALE_CHANGED", function() LW:ApplyScale() end)
	SK:RegisterEvent("DISPLAY_SIZE_CHANGED", function() LW:ApplyScale() end)
	return f
end

-- Tonight's drops for the menu: "Item  (2 reserved)".
function LW:DropItems()
	local lt, R, out, seen = LT(), SK.Reserves, {}, {}
	local night = lt.night
	if not night then return out end
	local ev, st = R.Event(night.e), R:State()
	local picks = R.PicksOf(R:Get(), night.e, ev and st and R.EventLimits(st, ev), ev and st and R.EventLootSet(st, ev))
	for _, d in ipairs(night.drops) do
		if not seen[d.i] then
			seen[d.i] = true
			local c = 0
			for _, r in ipairs(R.ReservedBy(picks, d.i)) do c = c + r.count end
			out[#out + 1] = { value = d.i, text = lt.ItemText(d.i, true) .. (c > 0 and Theme.Paint("dim", "  (" .. c .. " reserved)") or "") }
		end
	end
	-- An Alt-clicked item that isn't among the drops still shows.
	if night.current and not seen[night.current] then
		out[#out + 1] = { value = night.current, text = lt.ItemText(night.current, true) }
	end
	return out
end

function LW:Refresh()
	local f = self.frame
	if not f or not f:IsShown() then return end
	local lt, R = LT(), SK.Reserves
	local rs = lt:RollState(R:State() or R.Replay(R.New()), Compat.Now())
	local night, cur = rs.night, rs.cur
	local off = SK.LootMaster.Off() -- v0.18.16
	rs.off = off
	f.off:SetText(lt.OffLabel(off))
	f.item:Refresh()
	if not cur then f.item:SetText(not night and "No raid tonight" or #self:DropItems() > 0 and "Pick a drop" or "No drops yet") end
	f.item:SetDisabled(night == nil)
	f.status:SetText(LW.StatusText(rs))
	local queued = lt.chatQueue and #lt.chatQueue or 0
	f.start:SetDisabled(cur == nil or off)
	f.start:SetText(lt.StartLabel(rs.left, lt.RollDone(night), rs.open))
	f.clear:SetDisabled(cur == nil)
	f.next:SetShown(queued > 0)
	f.next:SetText(string.format("Next line (%d)", queued))
	f.de:SetDisabled(cur == nil or off)
	local shown = {}
	for _, r in ipairs(rs.rows or {}) do shown[#shown + 1] = r end
	for _, x in ipairs(rs.ignored or {}) do if x.guid then x.extra = true; shown[#shown + 1] = x end end
	f.list:SetItems(shown)
	f.list:SetSelected(function(r) return not r.extra and r.guid == lt.winner end)
	local winner = cur and lt.winner
	f.award:SetDisabled(not winner or off)
	f.award:SetText(winner and ("Award to " .. nameOf(winner)) or "Award")
	local lmOn = SK.LootMaster.On()
	local owed = night and #SK.Handout.Owed(night) or 0
	f.owed:SetText(not night and "" or owed > 0 and Theme.Paint("spark", string.format("%d to hand out", owed))
		or "Nothing to hand out")
	f.owed:SetShown(lmOn)
	f.hand:SetShown(lmOn and night ~= nil)
	f.take:SetShown(LW.CanTake(lmOn, SK.Handout.Mode(Compat.MasterLoot()), #Compat.LootItems(true)))
	if f.take:IsShown() and not f.hand:IsShown() then
		f.take:ClearAllPoints()
		f.take:SetPoint("RIGHT", f, "TOPRIGHT", -SP.m, f.rowY)
	elseif f.take:IsShown() then
		f.take:ClearAllPoints()
		f.take:SetPoint("RIGHT", f.hand, "LEFT", -SP.s, 0)
	end
	W.ScanCutSoon(f, "loot window")
end

-- v0.18.25: the Take all button shows only with the Loot master switch
-- on, master loot with me as the looter, and items in the loot window. Pure.
function LW.CanTake(lmOn, mode, lootCount)
	return lmOn and mode == "master" and (lootCount or 0) > 0 or false
end

-- The full Loot night on the Loot page (hand = straight to Hand out).
function LW:FullView(hand)
	local lt = LT()
	lt.giveMode, lt.endMode = hand and true or false, false
	lt:Show("night")
	lt:Refresh()
end

-- Officer tools only (Loot night needs them). Returns true when shown.
function LW:Open()
	if not SK.RaidBoard.OfficerView() then
		SK:Print("The loot window is for officers and raid leaders with officer tools on (/sr officer).")
		return false
	end
	local f = self:Build()
	if not f:IsShown() or Motion.IsLeaving(f) then Motion.In(f, M.open, M.openScale, "CENTER") end
	SK.DB.settings.lootWindowOpen = true
	self:Refresh()
	return true
end

-- v0.18.13: open again after a reload or the next login if it was open
-- (the owner keeps it up all raid, like Gargul's). Officers only, quietly.
-- Tried twice: the guild roster (your rank) may not be read 3 s in.
LW.REOPEN_DELAY, LW.REOPEN_AGAIN = 3, 15
function LW:OnLogin()
	SK:RegisterEvent("PLAYER_LOGOUT", function() LW.loggingOut = true end)
	if not SK.DB.settings.lootWindowOpen then return end
	local function try()
		if SK.DB.settings.lootWindowOpen and SK.RaidBoard.OfficerView() and not (LW.frame and LW.frame:IsShown()) then
			LW:Open()
		end
	end
	SK.After(LW.REOPEN_DELAY, try)
	SK.After(LW.REOPEN_AGAIN, try)
end

function LW:Close()
	SK.DB.settings.lootWindowOpen = nil -- Esc: OnHide does the same
	if self.frame and self.frame:IsShown() then Motion.Out(self.frame, M.close) end
end

-- /sr reset: back to the middle of the screen.
function LW:ResetPosition()
	SK.DB.settings.lootWindow = nil
	if self.frame then
		self.frame:ClearAllPoints()
		self.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
end

function LW:Toggle()
	if self.frame and self.frame:IsShown() then self:Close() else self:Open() end
end
