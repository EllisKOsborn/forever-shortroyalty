-- Reserve+ reminders (v0.9.1). The guild asked for two:
--   * a gentle one: you're signed up (or tentative), on this character,
--     for a raid in the next 7 days and haven't made all your reserves.
--     Calm (accent colour).
--   * an urgent one on raid day: from 00:01 on the day of the raid (each
--     player's own time) until it starts (v0.18.20; was until it's over),
--     if you're signed up, or when
--     you're in the raid group for tonight's raid, without all your
--     reserves. Orange. No sound (owner, 16 Nov).
-- v0.18.18 (owner, 9 Dec: "its annoying as fuck that it happens randomly
-- ... only on a login per day"): either one shows only at login, at most
-- once a day per account (SK.DB.reserveRemindDay = that day's date). No
-- more every-30-minutes repeat, no box on joining the raid group. A login
-- in combat shows it once combat ends (still once that day).
-- Both stop once you've reserved or an officer has locked reserves, never
-- show in combat, and have a Reserve button that opens the Loot page (plus
-- one chat line). Sign-ups and reserves are per character.
--
-- Sharing pauses inside instances; since v0.18.3 a reserve made inside
-- still reaches the officer through the raid or party channel, but the
-- earlier reminders are the point.
local _, SK = ...

local Rem = SK:NewModule("ReserveReminder")
local Theme, W, Compat, Motion = SK.Theme, SK.Widgets, SK.Compat, SK.Motion
local R, LN, Board = SK.Reserves, SK.LootNight, SK.RaidBoard
local S, SP, M = Theme.SIZES, Theme.SPACE, Theme.MOTION

Rem.FRAME_NAME = "ShortRoyaltyReserveReminder"
Rem.LOGIN_DELAY = 40   -- seconds after login before the check
Rem.AHEAD = 7 * 86400  -- the login reminder looks this far ahead

-- Which reminder to show, or nil. Pure; tested.
--   raids = { { ev, signed (yes or tentative, this character), mine (my item
--             IDs), limit (reserves allowed), locked } }, soonest first;
--   tonightID = the raid this raid group is for (LootNight.Tonight), or nil.
-- Returns { kind = "day" | "login", ev, title, text }.
function Rem.Pick(raids, now, inRaid, tonightID, inCombat)
	if inCombat then return nil end
	local login
	for _, r in ipairs(raids) do
		local ev, have = r.ev, #(r.mine or {})
		-- v0.18.2: nothing to nag about while the raid has no loot list yet.
		-- v0.18.21: only mandatory raids (owner: voluntary ones get no pop-up).
		if not r.locked and not r.empty and have < r.limit and not ev.x and Board.IsMandatory(ev) then
			local name = #Board.Keys(ev) > 0 and Board.EventName(ev) or "the raid"
			local short = have == 0 and "Nothing reserved yet." or string.format("Only %d of %d reserved.", have, r.limit)
			-- v0.18.20 (owner, 9 Dec: it showed 2.5 hours after the
			-- dungeon ended): only until the raid starts. Reserving after
			-- that is too late, so there's nothing left to remind about.
			local before = now < ev.at
			local raidDay = before and now >= Board.DayStart(ev.at) + 60
			if (raidDay and r.signed) or (before and inRaid and ev.id == tonightID) then
				return { kind = "day", ev = ev, title = "Raid today: " .. name .. ", " .. date("%H:%M", ev.at), text = short }
			end
			if not login and r.signed and ev.at > now and ev.at <= now + Rem.AHEAD then
				local tomorrow = date("%Y-%m-%d", ev.at) == date("%Y-%m-%d", now + 86400)
				login = { kind = "login", ev = ev, title = name .. ", " .. (tomorrow and "tomorrow " or date("%a ", ev.at)) .. date("%H:%M", ev.at),
					text = have == 0 and "Signed up, nothing reserved yet." or string.format("Signed up, %d of %d reserved.", have, r.limit) }
			end
		end
	end
	return login
end

-- v0.18.17 (owner, 8 Dec: "remove the pop up for reserving for the
-- upcoming raids as we don't know what the items are yet, the page is
-- totally blank"): a raid only counts as having loot to reserve once at
-- least one item on its list has a name (from the game or our bundled
-- list). Pure: items = item IDs, look(id) -> { name }.
function Rem.HasNamedLoot(items, look)
	for _, i in ipairs(items or {}) do
		local l = look(i)
		if l and l.name then return true end
	end
	return false
end

-- The raids to look at, for Pick: upcoming ones, with this character's
-- sign-up and reserves.
function Rem.Raids(now, me)
	local board, store, st = Board:Get(), R:Get(), R:State()
	local out = {}
	if not board or not store or not st then return out end
	-- v0.16.2: not for raids still "to be decided" (nothing to reserve yet).
	for _, ev in ipairs(Board.ReserveRaids(board, now)) do
		local su = Board.SignupOf(board, ev.id, me)
		local lock = store.locks[ev.id]
		out[#out + 1] = { ev = ev, signed = su ~= nil and (su.s == "y" or su.s == "t"), mine = R:MyPicks(ev.id),
			limit = R.EventPicks(st, ev), locked = lock ~= nil and not lock.x,
			empty = not Rem.HasNamedLoot(R.EventLoot(st, ev), R.ItemLook) }
	end
	return out
end

-- Officers' raid chat line: who's in the raid without a reserve. Pure; tested.
function Rem.RaidChatText(names)
	if #names == 0 then return nil end
	return "Reserves close soon. Not reserved yet: " .. table.concat(names, ", ") .. ". Type /sr loot to reserve."
end

---------------------------------------------------------------------------
-- The box (same look as the Short Words flight box, just under it)
---------------------------------------------------------------------------
function Rem:Build()
	if self.box then return self.box end
	local f = CreateFrame("Frame", Rem.FRAME_NAME, UIParent)
	f:SetSize(S.reminderBox[1], S.reminderBox[2])
	f:SetPoint("TOP", UIParent, "TOP", 0, -(S.flightBoxY + S.flightBox[2] + SP.m))
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	Theme.Panel(f, { bg = "void", border = "line" })
	tinsert(UISpecialFrames, Rem.FRAME_NAME) -- Esc hides it
	local edge = f:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 1, -1)
	edge:SetPoint("BOTTOMLEFT", 1, 1)
	edge:SetWidth(SP.xxs)
	f.edge = edge
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetSize(20, 20)
	icon:SetPoint("LEFT", SP.m, 0)
	icon:SetTexture(Theme.TEX.loot)
	f.icon = icon
	f.close = W.CloseButton(f, function() Rem:HideBox() end)
	f.close:SetPoint("RIGHT", -SP.xs, 0)
	f.go = W.Button(f, "Reserve", nil, S.control, function() Rem:Open() end, "primary")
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

function Rem:ShowBox(say)
	local f = self:Build()
	-- Calm (accent) for the login reminder, orange on raid day.
	local tone = say.kind == "day" and "spark" or "accent"
	Theme.Solid(f.edge, tone)
	Theme.Tint(f.icon, tone)
	f:SetScale(SK.DB.settings.window.scale or 1)
	self:SetWords(say)
	Motion.In(f, M.open, M.openScale, "TOP")
	W.ScanCutSoon(f, "reserve reminder")
end

-- v0.18.5: the box fits its words (they were cut off: "Raid today: Upper
-- Blackrock Spire, …").
function Rem:SetWords(say)
	local f = self.box
	f.title:SetText(say.title)
	f.text:SetText(say.text)
	W.FitBox(f, { left = SP.m + 20 + SP.s + SP.xxs, right = { f.go, f.close }, edge = SP.xs, min = S.reminderBox })
end

function Rem:HideBox()
	if self.box and self.box:IsShown() then Motion.Out(self.box, M.close) end
end

-- The Reserve button: the Loot page's Reserves for this raid. v0.18.5:
-- also in combat (it's a plain window, like /sr loot), and it shows the
-- window when it was closed (it used to only switch pages, so nothing
-- happened).
function Rem:Open()
	self:HideBox()
	if self.raidID then SK.LootTab:ShowRaid(self.raidID) else SK.LootTab:Show("reserves") end
end

---------------------------------------------------------------------------
-- Checking
---------------------------------------------------------------------------
-- The date a reminder day is counted by (the player's own time).
function Rem.Today(now)
	return date("%Y-%m-%d", now)
end

-- reason = "login" (the one time a box may show: once a day, v0.18.18) or
-- "update" (reserves changed: refresh or hide a box that's showing).
function Rem:Check(reason)
	if not SK.DB or not SK.DBM:Guild() then return end
	if SK.LootMaster.Off() then return self:HideBox() end -- v0.18.16 Loot off
	local now, me = Compat.Now(), Compat.PlayerGUID()
	if reason == "login" then
		if SK.DB.reserveRemindDay == Rem.Today(now) then return end
		if Compat.InCombat() then
			self.waiting = true -- show it when combat ends
			return
		end
		self.waiting = nil
	end
	local tonight = LN.Tonight(Board:Get(), now)
	local say = Rem.Pick(Rem.Raids(now, me), now, Compat.InRaidGroup(), tonight and tonight.id, Compat.InCombat())
	if not say then
		self:HideBox()
		return
	end
	if reason ~= "login" then
		-- Still short: refresh the words if it's showing.
		if self.box and self.box:IsShown() then self:SetWords(say) end
		return
	end
	if self.box and self.box:IsShown() then return end
	SK.DB.reserveRemindDay = Rem.Today(now)
	self.raidID = say.ev.id
	self:ShowBox(say)
	SK:Print("%s. %s Type /sr loot to reserve before an officer locks reserves.", say.title, say.text)
end

function Rem:OnLogin()
	SK.After(Rem.LOGIN_DELAY, function() Rem:Check("login") end)
end

SK:RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if Rem.waiting then
		SK:Debounce("reserveremind", 3, function() Rem:Check("login") end)
	end
end)
SK:On("RESERVES_UPDATED", function() if Rem.box and Rem.box:IsShown() then Rem:Check("update") end end)
