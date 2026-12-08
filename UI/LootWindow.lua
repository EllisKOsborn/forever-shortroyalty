-- The loot window (v0.18.12; owner, 8 Dec: "Now if we could just get the
-- loot awarding tools in its separate window I am happy. Doesn't need to be
-- a separate addon, just a separate window.").
--
-- Loot night (drops, Start / Stop, Post results, Award, Re-roll,
-- Disenchant, the raid check, Hand out and End of night) lives here, in its
-- own movable window, so the master looter can keep it open beside the
-- game's loot window without the whole Short Royalty window. The widgets
-- and their logic stay in UI/LootTab.lua (LT:BuildNight / RefreshNight);
-- this file is only the frame around them.
--
-- Opens from: Alt-click on an item and "Roll with Short Royalty" in the
-- master-loot popup (LOOTNIGHT_SHOW), the Loot page's "Loot night" tab, and
-- /sr lm. Officer tools only (/sr officer). Esc closes it; it remembers
-- where you dragged it (settings.lootWindow).
local _, SK = ...

local LW = SK:NewModule("LootWindow")
local Theme, W, Motion = SK.Theme, SK.Widgets, SK.Motion
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

LW.FRAME_NAME = "ShortRoyaltyLootWindow"
LW.HEAD = 52 -- title row (a drag handle)

---------------------------------------------------------------------------
-- Pure (tested)
---------------------------------------------------------------------------
-- The body is as tall as the Loot page's content was, so every list and
-- button sits where it did. Returns width, height, body height.
function LW.Size()
	local body = S.window[2] - S.pageHead - SP.xs - SP.l - S.subTabs - SP.m
	return S.contentW + SP.l * 2, LW.HEAD + body + SP.l, body
end

-- The chosen scale (the main window's), shrunk to fit the screen.
function LW.FitScale(chosen, w, h, screenW, screenH)
	local fit = 1e9
	if screenW and screenW > 0 then fit = math.min(fit, screenW * 0.96 / w) end
	if screenH and screenH > 0 then fit = math.min(fit, screenH * 0.94 / h) end
	return math.max(0.5, math.min(chosen or 1, fit))
end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------
local function savePosition(f)
	local point, _, relPoint, x, y = f:GetPoint(1)
	SK.DB.settings.lootWindow = { point = point, relPoint = relPoint, x = x, y = y }
end

function LW:ApplyScale()
	if not self.frame then return end
	local w, h = LW.Size()
	self.frame:SetScale(LW.FitScale(SK.DB.settings.window.scale or 1, w, h, UIParent:GetWidth(), UIParent:GetHeight()))
end

function LW:Build()
	if self.frame then return self.frame end
	local w, h, bodyH = LW.Size()
	local pos = SK.DB.settings.lootWindow or {}
	local f = CreateFrame("Frame", LW.FRAME_NAME, UIParent)
	f:SetSize(w, h)
	f:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or pos.point or "CENTER", pos.x or 0, pos.y or 0)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	-- The same plum glass as the main window's page, across the whole window.
	local wash = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	wash:SetPoint("TOPLEFT", 1, -1)
	wash:SetPoint("TOPRIGHT", -1, -1)
	wash:SetHeight(math.floor(h * 0.62))
	Theme.Gradient(wash, "VERTICAL", { "glassPage" }, { "glassPage", 0 })
	local sheen = f:CreateTexture(nil, "BACKGROUND", nil, 2)
	sheen:SetPoint("TOPLEFT", 1, -1)
	sheen:SetPoint("BOTTOMRIGHT", -1, 1)
	sheen:SetTexture(Theme.TEX.sheen)
	sheen:SetVertexColor(Theme.RGB("glassLight"))
	sheen:SetAlpha(Theme.ALPHA.pageSheen)
	tinsert(UISpecialFrames, LW.FRAME_NAME) -- Esc closes it

	-- Title row: crest, "Loot master", close. Drag it to move the window.
	local head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", -1, -1)
	head:SetHeight(LW.HEAD)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() f:StartMoving() end)
	head:SetScript("OnDragStop", function() f:StopMovingOrSizing(); savePosition(f) end)
	f.head = head
	local crest = head:CreateTexture(nil, "ARTWORK")
	crest:SetSize(S.crest - 8, S.crest - 8)
	crest:SetPoint("LEFT", SP.l, 0)
	crest:SetTexture(Theme.TEX.crest)
	f.title = Theme.Text(head, "page", "text")
	f.title:SetPoint("LEFT", crest, "RIGHT", SP.m, 0)
	f.title:SetText("Loot master")
	f.close = W.CloseButton(head, function() LW:Close() end)
	f.close:SetPoint("RIGHT", -SP.m, 0)
	-- The Loot page (reserves, points, history, rules) in the main window.
	f.page = W.Button(head, "Loot page", nil, S.controlSmall, function() SK.MainFrame:Open("loot") end, "quiet")
	f.page:SetPoint("RIGHT", f.close, "LEFT", -SP.m, 0)
	f.page.tooltip = "Reserves, points, history and the loot rules, in the Short Royalty window."
	f.rule = head:CreateTexture(nil, "BORDER")
	f.rule:SetHeight(Theme.BORDER.hairline)
	Theme.Solid(f.rule, "glassLight", Theme.ALPHA.edge)
	f.rule:SetPoint("BOTTOMLEFT", SP.l, 0)
	f.rule:SetPoint("BOTTOMRIGHT", -SP.l, 0)

	-- Loot night itself (UI/LootTab.lua).
	local body = CreateFrame("Frame", nil, f)
	body:SetPoint("TOPLEFT", SP.l, -(LW.HEAD + SP.s))
	body:SetSize(S.contentW, bodyH - SP.s)
	f.body = body
	self.frame = f
	SK.LootTab:BuildNight(body)
	self:ApplyScale()

	f:SetScript("OnShow", function() SK.LootTab:Refresh() end)
	f:SetScript("OnHide", function() f:SetAlpha(1) end)
	SK:RegisterEvent("UI_SCALE_CHANGED", function() LW:ApplyScale() end)
	SK:RegisterEvent("DISPLAY_SIZE_CHANGED", function() LW:ApplyScale() end)
	return f
end

-- Called after each refresh (LT:RefreshWindow): texts that don't fit go to
-- /sr debug "Cut-off text".
function LW:Update()
	if self.frame then W.ScanCutSoon(self.frame, "loot window") end
end

-- Officer tools only (Loot night needs them). Returns true when shown.
function LW:Open()
	if not SK.RaidBoard.OfficerView() then
		SK:Print("The loot window is for officers and raid leaders with officer tools on (/sr officer).")
		return false
	end
	local f = self:Build()
	if not f:IsShown() or Motion.IsLeaving(f) then Motion.In(f, M.open, M.openScale, "CENTER") end
	SK.LootTab:Refresh()
	return true
end

function LW:Close()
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
