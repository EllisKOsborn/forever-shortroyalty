-- v0.19.0 (the officers' document, 22 Dec: every officer rank gets an
-- in-game notification with the player and the recommended change): a box
-- for officer ranks, /sr officer or not, listing who to promote or demote
-- (Core/Promotion.lua). It comes up LOGIN_DELAY after login (once the other
-- officers' records are in) and after they leave a raid group, never in
-- combat, an instance or a raid group: then it waits. Each change shows once
-- (SK.DB.rankSeen, on this computer); one that goes away and comes back
-- shows again. Attendance > Players always lists the open ones.
--
-- The menu items that change a rank (roster planner, Attendance > Players)
-- are made here too.
local _, SK = ...

local RN = SK:NewModule("RankNotice")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local Board = SK.RaidBoard
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

RN.FRAME_NAME = "ShortRoyaltyRankNotice"
RN.LOGIN_DELAY = 200 -- after officers' records arrive (AttendanceSync, ~2 min)
RN.CHECK_EVERY = 30  -- while it waits for combat, an instance or a raid group to end
RN.SHOWN = 6         -- lines in the box; the rest are counted
RN.want = false      -- a check is due

---------------------------------------------------------------------------
-- Changing a rank
---------------------------------------------------------------------------
RN.STEP_TIP = {
	promote = "Click, then Make Raider: sets Raider in the planner and promotes their guild rank.",
	demote = "Click, then Make Member: takes Raider off in the planner and demotes their guild rank.",
}

local function act(r, what)
	local _, msg = SK.Promotion[what](SK.Promotion, r)
	SK:Print("%s: %s.", r.name, msg)
	if SK.MainFrame.frame and SK.MainFrame.frame:IsShown() then SK.MainFrame:Refresh() end
end

-- The menu item for r's rank change (a row with r.promo), or nil. Demoting
-- asks first, in the same menu at the same place.
function RN.StepItem(r, menu, anchor)
	local step = r.promo and r.promo.next
	if step == "promote" then
		return { text = Theme.Paint("accent", "Make Raider (status and guild rank)"), onClick = function() act(r, "MakeRaider") end }
	elseif step == "demote" then
		return { text = "Make Member", onClick = function()
			menu:Open(anchor, {
				{ text = "Yes, demote " .. r.name .. " to Member", onClick = function() act(r, "MakeMember") end },
				{ text = "Cancel" },
			})
		end }
	end
	return nil
end

---------------------------------------------------------------------------
-- What to show (pure)
---------------------------------------------------------------------------
-- The changes not shown yet; `seen` is brought up to date (changes that went
-- away are forgotten, so they show again if they come back).
function RN.Unseen(changes, seen)
	local open, out = {}, {}
	for _, r in ipairs(changes) do
		open[r.guid] = true
		if seen[r.guid] ~= r.promo.next then out[#out + 1] = r end
	end
	for guid in pairs(seen) do
		if not open[guid] then seen[guid] = nil end
	end
	return out
end

function RN.Words(changes)
	local lines = {}
	for i, r in ipairs(changes) do
		if i > RN.SHOWN then
			lines[#lines + 1] = "and " .. (#changes - RN.SHOWN) .. " more"
			break
		end
		lines[#lines + 1] = SK.Promotion.ChangeText(r)
	end
	return table.concat(lines, "\n")
end

---------------------------------------------------------------------------
-- The box
---------------------------------------------------------------------------
function RN:Build()
	if self.box then return self.box end
	local f = CreateFrame("Frame", RN.FRAME_NAME, UIParent)
	f:SetSize(S.rankBox[1], S.rankBox[2])
	f:SetPoint("TOP", UIParent, "TOP", 0,
		-(S.flightBoxY + S.flightBox[2] + S.reminderBox[2] + S.rollBar[2] + S.signupBox[2] + SP.m * 4))
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	tinsert(UISpecialFrames, RN.FRAME_NAME) -- Esc hides it
	local edge = f:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 1, -1)
	edge:SetPoint("BOTTOMLEFT", 1, 1)
	edge:SetWidth(SP.xxs)
	Theme.Solid(edge, "accent")
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetSize(20, 20)
	icon:SetPoint("LEFT", SP.m, 0)
	icon:SetTexture(Theme.TEX.raids)
	Theme.Tint(icon, "accent")
	f.close = W.CloseButton(f, function() RN:HideBox() end)
	f.close:SetPoint("RIGHT", -SP.xs, 0)
	f.go = W.Button(f, "Open list", nil, S.control, function() RN:Open() end, "primary")
	f.go:SetPoint("RIGHT", f.close, "LEFT", -SP.xs, 0)
	f.title = Theme.Text(f, "body", "text")
	f.title:SetPoint("TOPLEFT", icon, "TOPRIGHT", SP.s + SP.xxs, 2)
	f.text = Theme.Text(f, "small", "dim")
	f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -SP.xxs)
	f.text:SetJustifyH("LEFT")
	self.box = f
	return f
end

function RN:ShowBox(changes)
	local f = self:Build()
	f:SetScale(SK.DB.settings.window.scale or 1)
	f.title:SetText("Rank changes to look at")
	f.text:SetText(RN.Words(changes))
	W.FitBox(f, { left = SP.m + 20 + SP.s + SP.xxs, right = { f.go, f.close }, edge = SP.xs, min = S.rankBox })
	Motion.In(f, M.open, M.openScale, "TOP")
	W.ScanCutSoon(f, "rank changes")
end

function RN:HideBox()
	if self.box and self.box:IsShown() then Motion.Out(self.box, M.close) end
end

-- The table with everyone's next step. It's an officer page, so the officer
-- tools go on for this character.
function RN:Open()
	self:HideBox()
	local me = Compat.PlayerGUID()
	if me and not Board.OfficerView() and Board.CanLead(me) then
		SK.DB.officer[me] = true
		SK:Print("Officer tools are on for this character (the same as /sr officer).")
	end
	SK.DB.settings.raidsView, SK.DB.settings.attView = "attendance", "players"
	SK.MainFrame:Open("raids")
end

---------------------------------------------------------------------------
-- When
---------------------------------------------------------------------------
function RN:Tick()
	if not RN.want or not SK.DB then return end
	local guild = SK.DBM:Guild()
	if not guild or Compat.InCombat() or Compat.InInstance() or Compat.InRaidGroup() then return end
	RN.want = false
	if not Board.IsLeadSelf() then return end
	-- No records (yet): nothing to say, and nothing to forget.
	if not next(SK.Promotion:Records(guild)) then return end
	SK.RosterTab:PlanRows()
	local new = RN.Unseen(SK.RosterTab.rankChanges, SK.DB.rankSeen)
	if #new == 0 then return end
	for _, r in ipairs(new) do SK.DB.rankSeen[r.guid] = r.promo.next end
	self:ShowBox(new)
	SK:Print("%d rank %s to look at: Raids > Attendance > Players.", #new, #new == 1 and "change" or "changes")
end

local wasInRaid = false
function RN:OnLogin()
	SK.After(RN.LOGIN_DELAY, function()
		wasInRaid = Compat.InRaidGroup()
		RN.want = true
		RN:Tick()
	end)
	self.ticker = SK.NewTicker(RN.CHECK_EVERY, function() RN:Tick() end)
end

SK:RegisterEvent("GROUP_ROSTER_UPDATE", function()
	SK:Debounce("ranknotice", 3, function()
		local inRaid = Compat.InRaidGroup()
		if wasInRaid and not inRaid then RN.want = true end
		wasInRaid = inRaid
	end)
end)
