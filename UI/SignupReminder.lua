-- Sign-up reminder (v0.18.1). Officers, 5 Dec: "some sort of automated
-- feature that spam people with Trial Raider and Raider rank until they
-- sign, if they haven't signed 10 or so days before the raid. I would rather
-- people sign Tentative early and then change it".
--
-- Each player's own game reminds them (no chat, no whispers): if one of
-- their characters has a raider rank (Board.IsRaiderRank: Raider, Trial
-- Raider…) and a raid in the next AHEAD days has no answer from any of their
-- characters (and they aren't marked away that day), a box shows the raid
-- with Sign up / Tentative / Can't come. One press answers for the
-- character they're on, then the next unanswered raid shows, if any. Shown
-- once per login, 90 s after it (owner, 5 Dec: "Don't make it pop up every
-- 30 mins, just shortly after logging in once per login"); if they're in
-- combat or an instance then, as soon as they're out. Never in combat or
-- inside an instance. Raids only, not dungeon groups. No sound.
--
-- v0.19.16 (a guildmate, via the owner): View raid opens that raid on the
-- Raids page, to see who's coming before answering.
local _, SK = ...

local SR = SK:NewModule("SignupReminder")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local Board = SK.RaidBoard
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

SR.FRAME_NAME = "ShortRoyaltySignupReminder"
SR.AHEAD = 10 * 86400  -- raids starting within this many seconds count
SR.CHECK_EVERY = 60    -- while it hasn't shown yet this login (combat or an instance at login)
SR.LOGIN_DELAY = 90    -- after the raid board has caught up (RD ~75 s)
SR.shown = false       -- shown once this login: never again until the next
SR.ready = false       -- set LOGIN_DELAY after login

-- The raid to remind about, or nil. Pure; tested.
--   raids = { { ev, answered } } (upcoming, soonest first)
-- Returns { ev, title, text, count }.
function SR.Pick(raids, now, raider, inCombat, inInstance)
	if not raider or inCombat or inInstance then return nil end
	local first, count = nil, 0
	for _, r in ipairs(raids) do
		local ev = r.ev
		if not r.answered and not ev.x and Board.IsMandatory(ev) and ev.at > now and ev.at <= now + SR.AHEAD then
			count = count + 1
			first = first or ev
		end
	end
	if not first then return nil end
	local tomorrow = date("%Y-%m-%d", first.at) == date("%Y-%m-%d", now + 86400)
	local when = (tomorrow and "tomorrow " or date("%a %d %b ", first.at)) .. date("%H:%M", first.at)
	local name = #Board.Keys(first) > 0 and Board.EventName(first, true) or "Raid"
	local more = count > 1 and string.format("%d raids to answer. ", count) or ""
	return { ev = first, count = count, title = "Sign up: " .. name .. ", " .. when,
		text = more .. "Not sure yet? Tentative is fine for now." }
end

-- My characters (this account) and whether one has a raider rank. Pure
-- apart from the saved data.
function SR.Mine(guild)
	local mine, raider = {}, false
	local me = Compat.PlayerGUID()
	if me then mine[me] = true end
	for guid in pairs(SK.DB.account or {}) do mine[guid] = true end
	for guid in pairs(mine) do
		if Board.IsRaiderRank(guild and guild.members[guid]) then raider = true end
	end
	return mine, raider
end

-- Upcoming raids with "answered" = any of my characters answered, or I'm
-- away that day (away days answer Can't come by themselves).
function SR.Raids(now, guild, mine)
	local board = Board:Get(guild)
	local out = {}
	if not board then return out end
	local away = SK.Absences and SK.Absences:Mine(now) or nil
	for _, ev in ipairs(Board.Upcoming(board, now)) do
		local answered = away ~= nil and SK.Absences.IsAway(away, ev.at) or false
		for guid in pairs(mine) do
			if Board.SignupOf(board, ev.id, guid) then answered = true end
		end
		out[#out + 1] = { ev = ev, answered = answered }
	end
	return out
end

function SR.Now()
	local guild = SK.DBM:Guild()
	if not guild then return nil end
	local now = Compat.Now()
	local mine, raider = SR.Mine(guild)
	return SR.Pick(SR.Raids(now, guild, mine), now, raider, Compat.InCombat(), (Compat.InInstance()))
end

---------------------------------------------------------------------------
-- The box (like the reserve reminder, under the roll bar)
---------------------------------------------------------------------------
function SR:Build()
	if self.box then return self.box end
	local f = CreateFrame("Frame", SR.FRAME_NAME, UIParent)
	f:SetSize(S.signupBox[1], S.signupBox[2])
	f:SetPoint("TOP", UIParent, "TOP", 0,
		-(S.flightBoxY + S.flightBox[2] + S.reminderBox[2] + S.rollBar[2] + SP.m * 3))
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	tinsert(UISpecialFrames, SR.FRAME_NAME) -- Esc hides it (snoozes)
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
	f.close = W.CloseButton(f, function() SR:HideBox() end)
	f.close:SetPoint("RIGHT", -SP.xs, 0)
	f.buttons = {}
	local prev = f.close
	for _, b in ipairs({ { "n", "Can't come" }, { "t", "Tentative" }, { "y", "Sign up", "primary" } }) do
		local btn = W.Button(f, b[2], nil, S.control, function() SR:Answer(b[1]) end, b[3])
		btn:SetPoint("RIGHT", prev, "LEFT", -SP.xs, 0)
		btn.status = b[1]
		f.buttons[#f.buttons + 1] = btn
		prev = btn
	end
	f.view = W.Button(f, "View raid", nil, S.control, function() SR:Open() end)
	f.view:SetPoint("RIGHT", prev, "LEFT", -SP.xs, 0)
	prev = f.view
	f.title = Theme.Text(f, "body", "text")
	f.title:SetPoint("TOPLEFT", icon, "TOPRIGHT", SP.s + SP.xxs, 2)
	f.title:SetPoint("RIGHT", prev, "LEFT", -SP.s, 0)
	f.title:SetWordWrap(false)
	f.text = Theme.Text(f, "small", "dim")
	f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -SP.xxs)
	f.text:SetPoint("RIGHT", prev, "LEFT", -SP.s, 0)
	f.text:SetWordWrap(false)
	self.box = f
	return f
end

function SR:ShowBox(say)
	local f = self:Build()
	f:SetScale(SK.DB.settings.window.scale or 1)
	f.title:SetText(say.title)
	f.text:SetText(say.text)
	local right = { f.close }
	for _, b in ipairs(f.buttons) do right[#right + 1] = b end
	right[#right + 1] = f.view
	W.FitBox(f, { left = SP.m + 20 + SP.s + SP.xxs, right = right, edge = SP.xs, min = S.signupBox }) -- v0.18.5
	self.raidID = say.ev.id
	if not f:IsShown() then Motion.In(f, M.open, M.openScale, "TOP") end
	W.ScanCutSoon(f, "sign-up reminder")
end

function SR:HideBox()
	if self.box and self.box:IsShown() then Motion.Out(self.box, M.close) end
end

-- View raid: the Raids page on the raid the box is about. The box closes (it
-- would lie over the window); the answer buttons are on the page too.
function SR:Open()
	self:HideBox()
	if self.raidID then SK.RaidsTab:ShowRaid(self.raidID) end
end

-- One of the three answers: answer for this character, then the next raid.
function SR:Answer(status)
	local id = self.raidID
	if not id then return self:HideBox() end
	local ok, why = Board:SignUp(id, status, Board.MyRole())
	if not ok then SK:Print("Couldn't answer: %s.", tostring(why)) end
	local say = SR.Now()
	if say then self:ShowBox(say) else self:HideBox() end
end

-- reason = "login" | "tick" | "update" (raids or sign-ups changed).
function SR:Check(reason)
	if not SK.DB or not SK.DBM:Guild() then return end
	local say = SR.Now()
	if not say then return self:HideBox() end
	if self.box and self.box:IsShown() then return self:ShowBox(say) end -- keep it current
	if reason == "update" or SR.shown or not SR.ready then return end
	SR.shown = true
	self:ShowBox(say)
	SK:Print("%s. Open Raids (/sr raids) or use the box to answer; Tentative is fine for now.", say.title)
end

function SR:OnLogin()
	SK.After(SR.LOGIN_DELAY, function()
		SR.ready = true -- a tick shows it if login was in combat or an instance
		SR:Check("login")
	end)
	self.ticker = SK.NewTicker(SR.CHECK_EVERY, function() SR:Check("tick") end)
end

SK:On("RAIDS_UPDATED", function()
	if SR.box and SR.box:IsShown() then SK:Debounce("signupremind", 1, function() SR:Check("update") end) end
end)
