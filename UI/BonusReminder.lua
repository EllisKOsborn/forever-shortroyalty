-- v0.18.17 (owner, 8 Dec: a raider's reserve got no points because nobody
-- pressed Save the bonus): a box for the officer whose game ran a loot
-- night that ended without the bonus saved. Since v0.18.36 only the
-- officer who ran the loot (Start, Award or Lock: LN.RanLoot), not every
-- officer who was in the raid group. Shown ~LOGIN_DELAY after login
-- and when that officer leaves the raid group, never in a raid group or in
-- combat, once per raid per session. "Check & save" opens the night's End
-- of night list on the Loot page (LootTab:ShowSave): the officer checks
-- who gets it, then presses Save the bonus there.
local _, SK = ...

local BR = SK:NewModule("BonusReminder")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local LN, Board = SK.LootNight, SK.RaidBoard
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

BR.FRAME_NAME = "ShortRoyaltyBonusReminder"
BR.LOGIN_DELAY = 60
BR.shown = {} -- [raid id] = true once shown this session

-- What to say, or nil. unsaved = LN:UnsavedNights() (newest first);
-- shown = raids already shown this session. Pure.
function BR.Pick(unsaved, shown, inRaid, inCombat)
	if inRaid or inCombat then return nil end
	for _, r in ipairs(unsaved) do
		if not shown[r.ev.id] then
			local more = #unsaved - 1
			return { ev = r.ev, title = "Bonus not saved: " .. Board.EventName(r.ev, true) .. ", " .. date("%a %H:%M", r.ev.at),
				text = "Reserves get no points until it's saved." .. (more > 0 and string.format(" (%d more)", more) or "") }
		end
	end
	return nil
end

function BR:Build()
	if self.box then return self.box end
	local f = CreateFrame("Frame", BR.FRAME_NAME, UIParent)
	f:SetSize(S.reminderBox[1], S.reminderBox[2])
	f:SetPoint("TOP", UIParent, "TOP", 0, -(S.flightBoxY + S.flightBox[2] + S.reminderBox[2] + 2 * SP.m))
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	tinsert(UISpecialFrames, BR.FRAME_NAME) -- Esc hides it
	local edge = f:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 1, -1)
	edge:SetPoint("BOTTOMLEFT", 1, 1)
	edge:SetWidth(SP.xxs)
	Theme.Solid(edge, "spark")
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetSize(20, 20)
	icon:SetPoint("LEFT", SP.m, 0)
	icon:SetTexture(Theme.TEX.loot)
	Theme.Tint(icon, "spark")
	f.close = W.CloseButton(f, function() BR:HideBox() end)
	f.close:SetPoint("RIGHT", -SP.xs, 0)
	f.go = W.Button(f, "Check & save", nil, S.control, function() BR:Open() end, "primary")
	f.go:SetPoint("RIGHT", f.close, "LEFT", -SP.xs, 0)
	f.title = Theme.Text(f, "body", "text")
	f.title:SetPoint("TOPLEFT", icon, "TOPRIGHT", SP.s + SP.xxs, 2)
	f.title:SetPoint("RIGHT", f.go, "LEFT", -SP.s, 0)
	f.title:SetWordWrap(false)
	f.text = Theme.Text(f, "small", "dim")
	f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -SP.xxs)
	f.text:SetPoint("RIGHT", f.go, "LEFT", -SP.s, 0)
	f.text:SetWordWrap(false)
	self.box = f
	return f
end

function BR:ShowBox(say)
	local f = self:Build()
	f:SetScale(SK.DB.settings.window.scale or 1)
	f.title:SetText(say.title)
	f.text:SetText(say.text)
	W.FitBox(f, { left = SP.m + 20 + SP.s + SP.xxs, right = { f.go, f.close }, edge = SP.xs, min = S.reminderBox })
	Motion.In(f, M.open, M.openScale, "TOP")
	W.ScanCutSoon(f, "bonus reminder")
end

function BR:HideBox()
	if self.box and self.box:IsShown() then Motion.Out(self.box, M.close) end
end

function BR:Open()
	self:HideBox()
	SK.LootTab:ShowSave(self.raidID)
end

function BR:Check()
	if not SK.DB or not SK.DBM:Guild() then return end
	if not Board.OfficerView() or SK.LootMaster.Off() then return self:HideBox() end
	local unsaved = LN:UnsavedNights(nil, true) -- v0.18.36: only nights this game ran the loot for
	if self.box and self.box:IsShown() then
		-- Saved meanwhile (here or by another officer): close.
		local still = false
		for _, r in ipairs(unsaved) do if r.ev.id == self.raidID then still = true end end
		if not still then self:HideBox() end
		return
	end
	local say = BR.Pick(unsaved, BR.shown, Compat.InRaidGroup(), Compat.InCombat())
	if not say then return end
	self.raidID = say.ev.id
	BR.shown[say.ev.id] = true
	self:ShowBox(say)
	SK:Print("%s. %s Loot page → Loot night → Save the bonus.", say.title, say.text)
end

local wasInRaid = false
function BR:OnLogin()
	SK.After(BR.LOGIN_DELAY, function()
		wasInRaid = Compat.InRaidGroup()
		BR:Check()
	end)
end

SK:RegisterEvent("GROUP_ROSTER_UPDATE", function()
	SK:Debounce("bonusremind", 3, function()
		local inRaid = Compat.InRaidGroup()
		local left = wasInRaid and not inRaid
		wasInRaid = inRaid
		if left then BR:Check() end
	end)
end)
SK:On("RESERVES_UPDATED", function() if BR.box and BR.box:IsShown() then BR:Check() end end)
SK:On("LOOT_BONUS_SAVED", function() if BR.box and BR.box:IsShown() then BR:Check() end end)
