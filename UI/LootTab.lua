-- Loot page (v0.9.0 Reserve+). Everyone: Reserves (pick tonight's
-- reserves, see who reserved what), Points (mine, everyone's) and History.
-- Officers and raid leaders with /sr officer: Loot night (rolls, award, end
-- of night) and Rules (reserves per raid, bonus, loot list), plus changing
-- points by hand on the Points tab. Rules live in Core/Reserves.lua and
-- Core/LootNight.lua.
local _, SK = ...

local LT = SK:NewModule("LootTab")
local Theme, W, Compat = SK.Theme, SK.Widgets, SK.Compat
local R, LN, Board = SK.Reserves, SK.LootNight, SK.RaidBoard
local HO = SK.Handout
local S, SP = Theme.SIZES, Theme.SPACE
local C = Theme.Code

LT.VIEWS = { { "reserves", "Reserves" }, { "points", "Points" }, { "history", "History" },
	{ "night", "Loot night" }, { "rules", "Rules" } }
LT.OFFICER_VIEWS = { night = true, rules = true }
LT.LEFT_W = 330
LT.KIND_W = 140 -- v0.18.24: the Reserves kind menu
LT.INST_W = 220 -- v0.18.31: the Reserves instance menu (nights with several)
LT.RIGHT_W = S.contentW - LT.LEFT_W - SP.xl
LT.NIGHT_LEFT_W = 270
LT.NIGHT_RIGHT_W = S.contentW - LT.NIGHT_LEFT_W - SP.xl
LT.FORM_W = 280
-- v0.18.7: Loot night's raid check under the drops: heading row + names.
LT.CHECK_H = 134             -- heading row + 6 lines, each list's names on one line
LT.ROLL_WINDOW_FROM = "0.17.0" -- the first version with the raiders' roll pop-up
LT.CHECK_HEAD = 24

local function nameOf(guid)
	local m = SK.Identity:Member(guid)
	return m and m.name or "?", m and m.class
end
local function who(guid)
	local n, cls = nameOf(guid)
	return Theme.ClassText(n, cls)
end
-- v0.14.1: items by name, in their quality colour, with their icon, even
-- the ones the game can't name yet (R.ItemLook: Data/Loot.lua's look).
local function itemName(id)
	return R.ItemLook(id).name or ("item " .. id)
end
-- v0.18.49 (owner, 21 Dec: "why doesn't it link the item when it 'goes
-- to' or 'nobody reserved it'"): raid chat lines carry the game's item
-- link, else "[Name]".
local function chatItem(id)
	return SK.Handout.ChatItem(id)
end
local function itemText(id, noIcon)
	local look = R.ItemLook(id)
	local name = look.name or ("item " .. id)
	local hex = Compat.QualityHex(look.q)
	local text = hex and ("|c" .. hex .. name .. "|r") or name
	if look.icon and not noIcon then
		text = "|T" .. look.icon .. ":" .. S.itemIcon .. ":" .. S.itemIcon .. "|t " .. text
	end
	return text
end
LT.ItemName, LT.ItemText, LT.Who = itemName, itemText, who

-- Hovering an item: the game's own tooltip when it knows the item, else
-- what the loot list says (name, slot, and that Forever may still change it).
function LT.ItemTip(owner, id)
	if not id then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if SK.CraftIndex.ItemName(id) and GameTooltip.SetItemByID then
		GameTooltip:SetItemByID(id)
	else
		local look = R.ItemLook(id)
		GameTooltip:SetText(itemText(id, true))
		local slot = R.SlotText(look)
		if slot then Theme.TipLine(GameTooltip, slot, "text") end
		Theme.TipLine(GameTooltip, look.old
			and "No longer on the raid's loot list: Forever's raid drops something else. Reserve another item."
			or look.listed
			and ("Not in the game's item data yet: Forever adds raid loot when the raid opens, so details may change."
				.. " From the loot list (warcraft.wiki.gg).")
			or "The game is still loading this item.", "dim", true)
	end
	GameTooltip:Show()
end
local function rowTip(row, r)
	LT.ItemTip(row, r.item or (r.e and r.e.i))
	-- v0.17.0: a win shows the rolls kept with it.
	local rr = r.e and r.e.rr
	if type(rr) == "table" and #rr > 0 then
		Theme.TipLine(GameTooltip, " ", "dim")
		Theme.TipLine(GameTooltip, "Rolls", "accent")
		for _, x in ipairs(rr) do
			Theme.TipLine(GameTooltip, LN.RollText(x.n, { roll = x.r, bonus = x.b, total = x.r + x.b, spec = x.s, reserved = x.b > 0 }), "text")
		end
		GameTooltip:Show()
	end
end
-- Sort rows by item name (the list's own order is by item ID).
local function byName(a, b) return itemName(a.item):lower() < itemName(b.item):lower() end
local function pts(n)
	if not n or n == 0 then return Theme.DASH end
	return Theme.Paint(n < 0 and "bad" or "accent", tostring(n))
end

---------------------------------------------------------------------------
-- Pure helpers (tested)
---------------------------------------------------------------------------
-- v0.17.0 roll list wording.
LT.EXTRA_TEXT = { again = "Rolled again", late = "Too late", odd = "Not 100 / 99", out = "Not reserved" }
LT.OPEN_NOTE = "Nobody who reserved it rolled. Open to all lets everyone roll."
function LT.TypeText(r)
	return (r.spec or "MS") .. (r.reserved and " + reserve" or "")
end

-- v0.17.0: the chat kind for a line. warn = raid warning when allowed.
-- Returns the chat type and the slash command for typing it in, or nil
-- when not in a group (the line is printed for the officer only).
function LT.ChatKind(state, warn, canWarn)
	if state == "raid" then
		if warn and canWarn then return "RAID_WARNING", "/rw " end
		return "RAID", "/ra "
	elseif state == "party" then
		return "PARTY", "/p "
	end
	return nil
end

-- v0.17.0: a hand-out target's name ("Me", "Round robin", or a player's).
function LT.TargetText(t, nameFn)
	return HO.TARGET_TEXT[t] or nameFn(t)
end

-- The Hand out list: still to hand out first (oldest first), then what's
-- done (newest first).
function LT.GiveRows(night)
	local owed, done = {}, {}
	for _, e in ipairs(night and night.give or {}) do
		if e.done then table.insert(done, 1, e) else owed[#owed + 1] = e end
	end
	for _, e in ipairs(done) do owed[#owed + 1] = e end
	return owed
end

-- v0.18.7 (owner: "Only some people are getting the pop up to roll, not
-- everyone"): who in the group can't get it. The pop-up needs Short Royalty
-- v0.17.0 or newer; everyone else only sees the raid warning and /rolls
-- by hand (those rolls still count). members = LN.GroupMembers(),
-- versionOf(guid) = the version we know of, or nil. Pure.
function LT.NoRollWindow(members, versionOf, me)
	local out = {}
	for _, m in ipairs(members or {}) do
		if m.guid ~= me then
			local v = versionOf(m.guid)
			local old = v and v ~= "dev" and SK.Sync.versionNewer(LT.ROLL_WINDOW_FROM, v)
			if not v or old then out[#out + 1] = { guid = m.guid, name = m.name, why = old and ("has " .. v) or "no addon seen" } end
		end
	end
	return out
end

-- v0.18.7: "Ann, Bob, +3": the most names that fit in `room` pixels
-- (measure(text) = its width), then how many more. Pure.
function LT.FitNames(names, room, measure)
	if #names == 0 then return "nobody" end
	local shown = {}
	for i, n in ipairs(names) do
		local rest = #names - i
		local try = table.concat(shown, ", ") .. (#shown > 0 and ", " or "") .. n .. (rest > 0 and (", +" .. rest) or "")
		if measure(try) > room then break end
		shown[#shown + 1] = n
	end
	if #shown == 0 then return "+" .. #names end
	if #shown < #names then shown[#shown + 1] = "+" .. (#names - #shown) end
	return table.concat(shown, ", ")
end

function LT.View(officer)
	local v = SK.DB.settings.lootView
	if LT.OFFICER_VIEWS[v] and not officer then return "reserves" end
	for _, x in ipairs(LT.VIEWS) do if x[1] == v then return v end end
	return "reserves"
end

-- An item link or a number typed or pasted by an officer -> item ID.
function LT.ParseItem(text)
	if type(text) ~= "string" then return nil end
	local id = tonumber(text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$"))
	return R.IsItem(id) and id or nil
end

-- "Shard of the Scale ×2, Deathbringer" from a list of item IDs.
-- v0.18.29: a night with several instances: "1 Barrow + 1 Onyxia" (each
-- one's own reserves); nil for one instance. Pure.
function LT.LimitText(limits, keys)
	if #(keys or {}) < 2 then return nil end
	local parts = {}
	for _, k in ipairs(keys) do
		local raid = Board.Raid(k)
		parts[#parts + 1] = string.format("%d %s", limits[k] or 0, raid and (raid.short or raid.name) or k)
	end
	return table.concat(parts, " + ")
end

LT.NO_PICKS_TEXT = "No soft reserves for this raid: officers set 0 reserves on Loot → Rules."

-- v0.18.32 (owner, 13 Dec: "if someone reserves the same item twice, it
-- displays x2 or x3 etc instead of the same item twice"). Pure.
function LT.TimesText(n)
	return (tonumber(n) or 1) > 1 and (" ×" .. n) or ""
end

function LT.PicksText(items, name)
	local counts, order = {}, {}
	for _, i in ipairs(items) do
		if not counts[i] then order[#order + 1] = i end
		counts[i] = (counts[i] or 0) + 1
	end
	local parts = {}
	for _, i in ipairs(order) do
		parts[#parts + 1] = (name or itemText)(i) .. LT.TimesText(counts[i])
	end
	return table.concat(parts, ", ")
end

-- History rows, newest first. filter = "all" | "mine" | "hand" | "loot"
-- (v0.17.0: wins only, not undone). query (v0.17.0) = part of a player's
-- or an item's name; nameFn(guid), itemFn(itemID) give the names.
-- v0.18.4: does a loot item match the Reserves search? Every word typed
-- must be found in its name, slot and type ("Head, Cloth") or item ID.
function LT.MatchItem(id, query, lookFn)
	if type(query) ~= "string" or not query:find("%S") then return true end
	local look = lookFn and lookFn(id) or {}
	local hay = table.concat({ tostring(look.name or ""), tostring(R.SlotText(look) or ""), tostring(id) }, " "):lower()
	for word in query:lower():gmatch("%S+") do
		if not hay:find(word, 1, true) then return false end
	end
	return true
end

-- v0.18.24 (owner, 10 Dec: "on the SR, maybe we need to split out into
-- people being able to filter to ring, cloth, mail, etc"): the Reserves
-- list's item kinds, in menu order.
LT.ITEM_KINDS = {
	{ key = "all", text = "All items" },
	{ key = "tier", text = "Tier tokens" }, -- v0.19.3
	{ key = "cloth", text = "Cloth" },
	{ key = "leather", text = "Leather" },
	{ key = "mail", text = "Mail" },
	{ key = "plate", text = "Plate" },
	{ key = "ring", text = "Rings" },
	{ key = "neck", text = "Necks" },
	{ key = "back", text = "Cloaks" },
	{ key = "trinket", text = "Trinkets" },
	{ key = "weapon", text = "Weapons" },
	{ key = "offhand", text = "Off-hand" }, -- shields and held in off-hand,
	{ key = "relic", text = "Relics" },
	{ key = "other", text = "Other" }, -- shards, bags, anything else,
}
-- The game's equip slots (GetItemInfoInstant) as the loot list's slot
-- words, for items the list doesn't describe (drops learned in game).
LT.EQUIP_SLOT = {
	INVTYPE_FINGER = "Finger", INVTYPE_NECK = "Neck", INVTYPE_CLOAK = "Back",
	INVTYPE_TRINKET = "Trinket", INVTYPE_RELIC = "Relic",
	INVTYPE_WEAPON = "One-Hand", INVTYPE_2HWEAPON = "Two-Hand",
	INVTYPE_WEAPONMAINHAND = "Main Hand", INVTYPE_WEAPONOFFHAND = "Off Hand",
	INVTYPE_SHIELD = "Off Hand", INVTYPE_HOLDABLE = "Held In Off-hand",
	INVTYPE_RANGED = "Ranged", INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Ranged",
}
LT.ARMOUR_TYPE = { [1] = "Cloth", [2] = "Leather", [3] = "Mail", [4] = "Plate", [6] = "Shield" }
local WEAPON_SLOT = { ["One-Hand"] = true, ["Two-Hand"] = true, ["Main Hand"] = true, Ranged = true }

-- An item's kind key (LT.ITEM_KINDS) from its look (slot, type) or, when
-- the list says nothing, the game's equipLoc / classID / subClassID. Pure.
function LT.ItemKind(look, equipLoc, classID, subClassID)
	local slot, kind = look and look.slot, look and look.type
	if not slot and not kind then
		slot = LT.EQUIP_SLOT[equipLoc or ""]
		if classID == 4 then kind = LT.ARMOUR_TYPE[subClassID] end
		if classID == 2 and not slot then slot = "One-Hand" end
	end
	if slot == "Finger" then return "ring" end
	if slot == "Neck" then return "neck" end
	if slot == "Back" then return "back" end
	if slot == "Trinket" then return "trinket" end
	if slot == "Relic" then return "relic" end
	if kind == "Shield" or slot == "Held In Off-hand" then return "offhand" end
	if slot == "Off Hand" then return kind and kind ~= "" and "weapon" or "offhand" end
	if WEAPON_SLOT[slot] then return "weapon" end
	if kind == "Cloth" or kind == "Leather" or kind == "Mail" or kind == "Plate" then return kind:lower() end
	return "other"
end

-- v0.19.3 (owner, 28 Dec: 'Add a drop-down option for "tier tokens"'):
-- Forever's tier tokens are "Corrupted Helm of the Warden" and so on, three
-- per slot. The Corrupted ... Shards aren't tokens. Pure: English name.
local TIER_SETS = { Warden = true, Sentinel = true, Harbinger = true }
function LT.IsTierToken(name)
	local set = type(name) == "string" and name:match("^Corrupted .+ of the (%a+)$")
	return set and TIER_SETS[set] or false
end

-- The kind of a loot-list item, from the list or the game.
function LT.KindOf(id)
	local look = R.ItemLook(id)
	-- the list's English name first: the game's may be in another language
	local listed = SK.Data.LOOT_ITEMS and SK.Data.LOOT_ITEMS[id]
	if LT.IsTierToken(listed and listed.name or look.name) then return "tier" end
	if look.slot or look.type then return LT.ItemKind(look) end
	return LT.ItemKind(look, Compat.ItemEquipInfo(id))
end

-- The kind menu's rows: All items, then only the kinds this list has,
-- each with how many. Pure: ids, kindFn(id) -> key.
function LT.KindItems(ids, kindFn)
	local n = {}
	for _, i in ipairs(ids or {}) do
		local k = kindFn(i)
		n[k] = (n[k] or 0) + 1
	end
	local out = {}
	for _, k in ipairs(LT.ITEM_KINDS) do
		if k.key == "all" then
			out[#out + 1] = { value = "all", text = k.text }
		elseif n[k.key] then
			out[#out + 1] = { value = k.key, text = k.text .. " (" .. n[k.key] .. ")" }
		end
	end
	return out
end

-- v0.18.31 (owner, 13 Dec: "add a filter to the soft reserves so we can
-- choose e.g. Barrow Deeps or Onyxia and choose reserves on that
-- specifically"): on a night with several instances, a menu picks one.
-- Rows: All instances, then each with how many of tonight's items it has.
-- Pure: keys (the night's instances), loot (tonight's items),
-- inList(key, item) -> bool, nameFn(key).
function LT.InstanceItems(keys, loot, inList, nameFn)
	local out = { { value = "all", text = "All instances (" .. #loot .. ")" } }
	for _, k in ipairs(keys or {}) do
		local n = 0
		for _, i in ipairs(loot) do if inList(k, i) then n = n + 1 end end
		out[#out + 1] = { value = k, text = nameFn(k) .. " (" .. n .. ")" }
	end
	return out
end

-- inList(key, item) for one State: is the item on that instance's list
-- (an item on two lists counts for both here).
function LT.InList(st)
	local sets = {}
	return function(key, item)
		local set = sets[key]
		if not set then
			set = {}
			for _, i in ipairs((R.LootList(st, key))) do set[i] = true end
			sets[key] = set
		end
		return set[item] == true
	end
end

-- The chosen instance for this night: "all" unless the night has several
-- and the one chosen (this session) is among them. Pure: keys, chosen.
function LT.ResInst(keys, chosen)
	if not keys or #keys < 2 then return "all" end
	for _, k in ipairs(keys) do if k == chosen then return k end end
	return "all"
end

-- How many of my reserves count against one instance (items filed under
-- it, as R.OverLimit counts them). Pure: mine (item list), set
-- (R.EventLootSet), key.
function LT.UsedIn(mine, set, key)
	local n = 0
	for _, i in ipairs(mine or {}) do if set[i] == key then n = n + 1 end end
	return n
end

-- The chosen kind (saved), "all" when unset or not in the list.
function LT.ResKind()
	local k = SK.DB.settings.reserveKind
	for _, it in ipairs(LT.ITEM_KINDS) do if it.key == k then return k end end
	return "all"
end

function LT.HistoryRows(store, st, me, filter, query, nameFn, itemFn)
	local rows = {}
	local list = R.Ordered(store)
	query = query and query ~= "" and query:lower() or nil
	local function hit(e)
		if not query then return true end
		for _, g in ipairs({ e.g, e.g2, e.by }) do
			if type(g) == "string" and tostring(nameFn and nameFn(g) or ""):lower():find(query, 1, true) then return true end
		end
		for _, i in ipairs({ e.i, e.i2 }) do
			if tostring(itemFn and itemFn(i) or ""):lower():find(query, 1, true) then return true end
		end
		return false
	end
	for n = #list, 1, -1 do
		local e = list[n]
		local mine = (e.g == me or e.g2 == me) or (e.k == "n" and e.g[me] ~= nil)
		local hand = e.k == "a" or e.k == "m" or e.k == "x"
		local undone = st.undone[e.id] ~= nil
		local loot = e.k == "w" and not undone
		-- v0.18.3: lists shared by an officer's addon stay out of the way
		-- (searching still finds them).
		-- v0.18.30: so do drops learned in dungeon groups (UBRS runs) before
		-- they stopped being learned.
		-- v0.19.11: and drops that were filed under the wrong raid, once an
		-- officer's addon has taken them off.
		local by = undone and e.k == "l" and store.ledger[st.undone[e.id]]
		local auto = (e.k == "l" and (e.r == R.AUTO_REASON or Board.IsDungeonKey(e.raid) or by and by.r == R.RETIRE_REASON)
			or e.k == "x" and e.r == R.RETIRE_REASON) and not query
		local shown = filter == "all" or (filter == "mine" and mine) or (filter == "hand" and hand) or (filter == "loot" and loot)
		if not auto and shown and hit(e) then
			rows[#rows + 1] = { e = e, undone = undone }
		end
	end
	return rows
end

-- v0.17.0: how a win was won, "MS 90 + 40 = 130, SR" (nil if not kept).
function LT.WinHow(e)
	if not e.ro then return nil end
	return string.format("%s %d + %d = %d%s", e.sp or "MS", e.ro, e.bo or 0, e.ro + (e.bo or 0), (e.bo or 0) > 0 and ", SR" or "")
end

-- v0.17.0 (officers: Gargul's Export): the loot history as plain text,
-- one win per line, oldest first. rows from HistoryRows(..., "loot").
function LT.LootText(rows, nameFn, itemFn, raidFn)
	local out = { "Date\tRaid\tItem\tWinner\tRoll" }
	for n = #rows, 1, -1 do
		local e = rows[n].e
		out[#out + 1] = table.concat({ date("%Y-%m-%d %H:%M", e.c), raidFn(e.e) or "", itemFn(e.i) or ("item " .. e.i),
			nameFn(e.g) or "?", LT.WinHow(e) or "given" }, "\t")
	end
	return table.concat(out, "\n")
end

-- Everyone's points: { guid, item, points } for every non-zero number.
function LT.AllPoints(st, query, nameFn, itemFn)
	local out = {}
	query = query and query ~= "" and query:lower() or nil
	for g, items in pairs(st.points) do
		for i, p in pairs(items) do
			if p ~= 0 then
				local hit = not query
				if query then
					hit = (nameFn(g) or ""):lower():find(query, 1, true) ~= nil
						or (itemFn(i) or ""):lower():find(query, 1, true) ~= nil
				end
				if hit then out[#out + 1] = { guid = g, item = i, points = p } end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.points ~= b.points then return a.points > b.points end
		if a.guid ~= b.guid then return a.guid < b.guid end
		return a.item < b.item
	end)
	return out
end

---------------------------------------------------------------------------
-- Columns and cells
---------------------------------------------------------------------------
-- v0.19.10 (owner, 28 Dec: "the ones with points that I've reserved before
-- should be at the top, then alphabetical"): the items you have points on,
-- most first, then every other item by name (points at or below 0 count as
-- none). The Points header; the list opens with it. Pure.
function LT.ByMyPoints(a, b)
	local ap, bp = math.max(a.mine or 0, 0), math.max(b.mine or 0, 0)
	if ap ~= bp then return ap > bp end
	local an, bn = itemName(a.item):lower(), itemName(b.item):lower()
	if an ~= bn then return an < bn end
	return a.item < b.item
end
-- Widths measured with the real fonts: with 8 px a side "Points" and
-- "Reserved" ran together.
LT.ITEM_PAD = SP.xs
LT.ITEM_COLUMNS = {
	{ key = "item", title = "Item", width = 194, sort = byName },
	{ key = "mine", title = "Points", width = 60, align = "RIGHT", sort = LT.ByMyPoints },
	{ key = "count", title = "Reserved", width = LT.LEFT_W - 254 - SP.m, align = "RIGHT" },
}
-- v0.18.40 (owner, 17 Dec: "Everyone's names are all over the place in
-- the soft reserves … Sorting by name instead?"): Who reserved what sorts
-- by player first, each player's reserves together, the name on the first
-- row only (LT.MarkRepeats). Every header sorts: Reserve = the old order
-- (by item, most points first), Points = most points first. Pure.
function LT.WhoByPlayer(a, b)
	local an, bn = (a.name or ""):lower(), (b.name or ""):lower()
	if an ~= bn then return an < bn end
	if a.guid ~= b.guid then return tostring(a.guid) < tostring(b.guid) end
	local ai, bi = itemName(a.item):lower(), itemName(b.item):lower()
	if ai ~= bi then return ai < bi end
	return a.item < b.item
end
function LT.WhoByItem(a, b)
	if a.item ~= b.item then
		local an, bn = itemName(a.item):lower(), itemName(b.item):lower()
		if an ~= bn then return an < bn end
		return a.item < b.item
	end
	if (a.points or 0) ~= (b.points or 0) then return (a.points or 0) > (b.points or 0) end
	return LT.WhoByPlayer(a, b)
end
function LT.WhoByPoints(a, b)
	if (a.points or 0) ~= (b.points or 0) then return (a.points or 0) > (b.points or 0) end
	return LT.WhoByPlayer(a, b)
end
-- After a sort: rows sorted by player get `repeatName` when the row above
-- is the same player (that name isn't written again). Pure.
function LT.MarkRepeats(rows, byPlayer)
	local prev
	for _, r in ipairs(rows) do
		r.repeatName = byPlayer and prev ~= nil and prev.guid == r.guid or nil
		prev = r
	end
	return rows
end
LT.WHO_COLUMNS = {
	{ key = "name", title = "Name", width = 120, sort = LT.WhoByPlayer },
	{ key = "item", title = "Reserve", width = LT.RIGHT_W - 120 - 64 - SP.m, sort = LT.WhoByItem },
	{ key = "points", title = "Points", width = 64, align = "RIGHT", sort = LT.WhoByPoints },
}
LT.MINE_COLUMNS = {
	{ key = "item", title = "Item", width = 210, sort = byName },
	{ key = "points", title = "Points", width = 60, align = "RIGHT" },
	{ key = "note", title = "", width = 120 },
}
LT.WHY_COLUMNS = {
	{ key = "date", title = "Date", width = 90 },
	{ key = "what", title = "What", width = S.contentW - 410 - SP.xl - 90 - 60 - SP.m },
	{ key = "d", title = "Points", width = 60, align = "RIGHT" },
}
LT.ALL_COLUMNS = {
	{ key = "name", title = "Name", width = 130 },
	{ key = "item", title = "Item", width = 200, sort = byName },
	{ key = "points", title = "Points", width = 70, align = "RIGHT" },
}
LT.HISTORY_COLUMNS = {
	{ key = "when", title = "When", width = 92 },
	{ key = "kind", title = "Change", width = 112 },
	{ key = "who", title = "Who", width = 100 },
	{ key = "item", title = "Item", width = 160 },
	{ key = "d", title = "Points", width = 60, align = "RIGHT" },
	{ key = "by", title = "By", width = 70 },
	{ key = "why", title = "Reason", width = S.contentW - 92 - 112 - 100 - 160 - 60 - 70 - SP.m },
}
LT.DROP_COLUMNS = {
	{ key = "item", title = "Dropped", width = 190, sort = byName },
	{ key = "count", title = "Reserved", width = LT.NIGHT_LEFT_W - 190 - SP.m, align = "RIGHT" },
}
LT.ROLL_COLUMNS = {
	{ key = "name", title = "Name", width = 130 },
	{ key = "res", title = "Type", width = 96 },
	{ key = "roll", title = "Roll", width = 50, align = "RIGHT" },
	{ key = "bonus", title = "Points", width = 60, align = "RIGHT" },
	{ key = "total", title = "Total", width = LT.NIGHT_RIGHT_W - 130 - 96 - 50 - 60 - SP.m, align = "RIGHT" },
}
-- v0.17.0 Hand out.
LT.RULE_COLUMNS = {
	{ key = "item", title = "Item rule", width = 160 },
	{ key = "to", title = "To", width = LT.NIGHT_LEFT_W - 160 - SP.m },
}
LT.GIVE_COLUMNS = {
	{ key = "item", title = "Item", width = 170 },
	{ key = "to", title = "To", width = 110 },
	{ key = "kind", title = "For", width = 76 },
	{ key = "state", title = "State", width = LT.NIGHT_RIGHT_W - 170 - 110 - 76 - SP.m },
}
LT.END_COLUMNS = {
	{ key = "name", title = "Name", width = 130 },
	{ key = "items", title = "Reserves", width = 230 },
	{ key = "result", title = "Result", width = 80 },
	{ key = "why", title = "Why", width = S.contentW - 130 - 230 - 80 - SP.m },
}

local RESULT = { bonus = { "good", nil }, won = { "accent", "Won it" }, nothing = { "faint", "Nothing" }, out = { "spark", "Left out" } }

local function setCell(fs, r, col)
	local k = col.key
	local v = r[k]
	if k == "name" then fs:SetText(who(r.guid))
	elseif k == "item" and type(v) == "number" then fs:SetText(itemText(v) .. LT.TimesText(r.copies))
	elseif k == "points" or k == "mine" or k == "bonus" then fs:SetText(pts(v))
	else fs:SetText(v ~= nil and tostring(v) or Theme.DASH) end
end

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------
local function frame(page, top)
	local f = CreateFrame("Frame", nil, page)
	f:SetPoint("TOPLEFT", 0, top)
	f:SetPoint("BOTTOMRIGHT")
	return f
end
local function line(parent, role, color)
	local fs = Theme.Text(parent, role or "small", color or "dim")
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(true)
	return fs
end
local function label(parent, text)
	local fs = Theme.Text(parent, "label", "dim")
	fs:SetText(text) -- v0.18.0: sentence case
	return fs
end

-- A small "−  value  +" control for the Rules cards.
local function stepper(parent, get, set, step)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(S.controlSmall * 2 + 44 + SP.xs * 2, S.controlSmall)
	local minus = W.Button(f, "−", S.controlSmall, S.controlSmall, function() set(get() - (step or 1)); f:Refresh() end)
	minus:SetPoint("LEFT")
	local value = Theme.Text(f, "body", "accent")
	value:SetPoint("LEFT", minus, "RIGHT", SP.xs, 0)
	value:SetWidth(44)
	value:SetJustifyH("CENTER")
	local plus = W.Button(f, "+", S.controlSmall, S.controlSmall, function() set(get() + (step or 1)); f:Refresh() end)
	plus:SetPoint("LEFT", value, "RIGHT", SP.xs, 0)
	function f:Refresh() value:SetText(tostring(get())) end
	f:Refresh()
	return f
end

function LT:Build(page)
	self.page = page
	local s = SK.DB.settings
	self.views = W.SubTabs(page, LT.VIEWS, function(k)
		s.lootView = k
		LT:Refresh()
	end)
	-- v0.18.16 (owner: "a panic turn off button for loot"): Loot off /
	-- Loot on, right of the page tabs, for everyone (on this game only).
	self.offBtn = W.Button(page, LT.OffLabel(false), nil, S.controlSmall, function()
		SK.LootMaster:SetOff(not SK.LootMaster.Off())
	end)
	self.offBtn:SetPoint("TOPRIGHT", 0, -math.floor((S.subTabs - S.controlSmall) / 2))
	self.offBtn.tooltip = "Something going wrong? Turns every loot helper off on your game at once: no rolls read, " ..
		"no chat lines, no roll pop-ups, no trades or whispers. Reserves and points stay. Press again to turn it back on."
	self.views:SetPoint("TOPLEFT", 0, 0)
	self.views:SetPoint("TOPRIGHT", self.offBtn, "TOPLEFT", -SP.m, 0)
	local top = -(S.subTabs + SP.m)

	-------------------------------------------------------------------------
	-- Reserves
	-------------------------------------------------------------------------
	local rv = frame(page, top)
	self.resPage = rv
	self.raidMenu = W.Menu(rv, {
		width = 260,
		items = function()
			local out = {}
			for _, e in ipairs(Board.ReserveRaids(Board:Get() or Board.New(), Compat.Now())) do
				out[#out + 1] = { value = e.id, text = Board.EventName(e) .. ", " .. Board.ShortWhen(e.at, Compat.Now()) }
			end
			return out
		end,
		get = function() return LT.raidID end,
		set = function(v) LT.raidID = v; LT:Refresh() end,
	})
	self.raidMenu:SetPoint("TOPLEFT")
	-- v0.18.31: a night with several instances: choose one.
	self.instMenu = W.Menu(rv, {
		width = LT.INST_W,
		items = function()
			local board, st = Board:Get(), R:State()
			local ev = board and LT.raidID and board.events[LT.raidID]
			if not ev or not st then return {} end
			return LT.InstanceItems(Board.Keys(ev), R.EventLoot(st, ev), LT.InList(st),
				function(k) return Board.Raid(k) and Board.Raid(k).name or k end)
		end,
		get = function()
			local board = Board:Get()
			local ev = board and LT.raidID and board.events[LT.raidID]
			return LT.ResInst(ev and Board.Keys(ev), LT.resInst)
		end,
		set = function(v) LT.resInst = v; LT:Refresh() end,
	})
	self.instMenu:SetPoint("LEFT", self.raidMenu, "RIGHT", SP.s, 0)
	self.instMenu.tooltip = "Show one instance's loot and reserves. Each instance has its own number of reserves."
	self.mineLine = line(rv, "body", "text")
	self.mineLine:SetPoint("TOPLEFT", 0, -(S.control + SP.s))
	self.mineLine:SetPoint("RIGHT")
	self.mineLine:SetHeight(18)
	local listTop = -(S.control + SP.s + 18 + SP.m)
	-- v0.18.4 (owner: "a way to search for items specifically when
	-- reserving, rather than scrolling through the list").
	self.resSearch = W.SearchBox(rv, LT.LEFT_W - LT.KIND_W - SP.s, "Search name, slot, ID", function(text)
		LT.resQuery = text
		LT:Refresh()
	end)
	self.resSearch:SetPoint("TOPLEFT", 0, listTop)
	-- v0.18.24: filter by kind (Cloth, Rings, Weapons…).
	self.kindMenu = W.Menu(rv, {
		width = LT.KIND_W, rows = #LT.ITEM_KINDS, -- all at once, no scrolling
		items = function()
			local board, st = Board:Get(), R:State()
			local ev = board and LT.raidID and board.events[LT.raidID]
			local out = LT.KindItems(ev and st and R.EventLoot(st, ev) or {}, LT.KindOf)
			-- the saved kind stays choosable even when this list has none
			local cur = LT.ResKind()
			local have = false
			for _, it in ipairs(out) do if it.value == cur then have = true end end
			if not have then
				for _, k in ipairs(LT.ITEM_KINDS) do
					if k.key == cur then out[#out + 1] = { value = cur, text = k.text .. " (0)" } end
				end
			end
			return out
		end,
		get = function() return LT.ResKind() end,
		set = function(v) SK.DB.settings.reserveKind = v; LT:Refresh() end,
	})
	self.kindMenu:SetPoint("TOPLEFT", LT.LEFT_W - LT.KIND_W, listTop)
	self.itemList = W.List(rv, {
		columns = LT.ITEM_COLUMNS, setCell = setCell, onEnter = rowTip, pad = LT.ITEM_PAD,
		onClick = function(r) LT.item = r.item; LT:Refresh() end,
	})
	self.itemList.sortCol, self.itemList.sortDesc = 2, false -- Points: mine first (LT.ByMyPoints)
	self.itemList:SetPoint("TOPLEFT", 0, listTop - S.control - SP.s)
	self.itemList:SetPoint("BOTTOMLEFT", 0, S.control + SP.m)
	self.itemList:SetWidth(LT.LEFT_W)
	self.itemList:SetEmptyText("No loot list for this raid yet. Officers add items, and drops are learned.")
	self.reserveBtn = W.Button(rv, "Reserve this", nil, S.control, function() LT:Reserve() end, "primary")
	self.reserveBtn:SetPoint("BOTTOMLEFT")
	self.clearBtn = W.Button(rv, "Clear mine", nil, S.control, function() LT:ClearMine() end)
	self.clearBtn:SetPoint("LEFT", self.reserveBtn, "RIGHT", SP.s, 0)
	self.resNote = line(rv)
	self.resNote:SetPoint("LEFT", self.clearBtn, "RIGHT", SP.m, 0)
	self.resNote:SetPoint("RIGHT")
	self.whoLabel = label(rv, "Who reserved what")
	self.whoLabel:SetPoint("TOPLEFT", LT.LEFT_W + SP.xl, listTop + 16)
	-- v0.18.29: officers click a row to remove or change that reserve.
	self.whoList = W.List(rv, {
		columns = LT.WHO_COLUMNS,
		setCell = function(fs, r, col)
			if col.key == "name" and r.repeatName then fs:SetText("") else setCell(fs, r, col) end
		end,
		-- A player's later rows leave the name out; the top row on screen
		-- always says whose reserves they are (dim when it's a repeat).
		update = function(row, r, shown)
			if shown == 1 and r.repeatName then row.cells[1]:SetText(Theme.Paint("dim", (nameOf(r.guid)))) end
		end,
		onSorted = function(rows, col)
			LT.MarkRepeats(rows, col ~= nil and col.key == "name")
		end,
		onEnter = function(row, r)
			rowTip(row, r)
			if r.by then Theme.TipLine(GameTooltip, "Changed by " .. (nameOf(r.by)), "dim") end
			if Board.CanLead(Compat.PlayerGUID()) then
				Theme.TipLine(GameTooltip, LT.WHO_HINT, "accent", true)
			end
			GameTooltip:Show()
		end,
		onClick = function(r, _, row)
			if row and Board.CanLead(Compat.PlayerGUID()) then LT:OpenWhoMenu(row, r) end
		end,
	})
	self.whoList:SetPoint("TOPLEFT", LT.LEFT_W + SP.xl, listTop)
	self.whoList:SetPoint("BOTTOMRIGHT")
	self.whoList:SetEmptyText("Nobody has reserved yet.")
	self.whoList.sortCol, self.whoList.sortDesc = 1, false -- by player (v0.18.40)
	self.whoMenu = W.PopMenu(rv, 200)
	self.whoProbe = line(rv) -- measures the menu's words (never shown)
	self.whoProbe:Hide()

	-------------------------------------------------------------------------
	-- Points
	-------------------------------------------------------------------------
	local pv = frame(page, top)
	self.ptsPage = pv
	self.ptsChips = {}
	local prev
	for _, m in ipairs({ { "mine", "Mine" }, { "all", "Everyone" } }) do
		local c = W.Chip(pv, m[2], function() s.lootPoints = m[1]; LT:Refresh() end)
		c.value = m[1]
		if prev then c:SetPoint("LEFT", prev, "RIGHT", SP.xs, 0) else c:SetPoint("TOPLEFT") end
		self.ptsChips[#self.ptsChips + 1] = c
		prev = c
	end
	self.ptsSearch = W.SearchBox(pv, 200, "Search name or item", function(text) LT.query = text; LT:Refresh() end)
	self.ptsSearch:SetPoint("LEFT", prev, "RIGHT", SP.l, 0)
	self.ptsNote = line(pv)
	self.ptsNote:SetPoint("LEFT", prev, "RIGHT", SP.l, 0)
	self.ptsNote:SetPoint("RIGHT")
	local pTop = -(S.control + SP.m)
	self.mineList = W.List(pv, {
		columns = LT.MINE_COLUMNS, setCell = setCell, onEnter = rowTip,
		onClick = function(r) LT.whyItem = r.item; LT:Refresh() end,
	})
	self.mineList:SetPoint("TOPLEFT", 0, pTop)
	self.mineList:SetPoint("BOTTOMLEFT")
	self.mineList:SetWidth(410)
	self.mineList:SetEmptyText("No points yet. Reserve an item and raid: every night you don't get it, it gains the bonus.")
	self.whyTitle = Theme.Text(pv, "title", "text")
	self.whyTitle:SetPoint("TOPLEFT", 410 + SP.xl, pTop - SP.xxs)
	self.whyList = W.List(pv, { columns = LT.WHY_COLUMNS, setCell = function(fs, r, col)
		if col.key == "d" then fs:SetText(r.d == 0 and Theme.DASH or Theme.Paint(r.d > 0 and "good" or "bad", (r.d > 0 and "+" or "") .. r.d))
		elseif col.key == "date" then fs:SetText(date("%d %b", r.c))
		else fs:SetText((R.KIND_NAME[r.k] or r.k) .. (r.r and (C("dim") .. " · " .. r.r .. "|r") or "")) end
	end })
	self.whyList:SetPoint("TOPLEFT", 410 + SP.xl, pTop - 28)
	self.whyList:SetPoint("BOTTOMRIGHT")
	self.allList = W.List(pv, {
		columns = LT.ALL_COLUMNS, setCell = setCell, onEnter = rowTip,
		onClick = function(r) LT.form.g, LT.form.i = r.guid, r.item; LT:Refresh() end,
	})
	self.allList:SetPoint("TOPLEFT", 0, pTop)
	self.allList:SetPoint("BOTTOMLEFT")
	self.allList:SetWidth(S.contentW)
	self.allList:SetEmptyText("Nobody has points yet.")
	self:BuildForm(pv, pTop)

	-------------------------------------------------------------------------
	-- History
	-------------------------------------------------------------------------
	local hv = frame(page, top)
	self.histPage = hv
	self.histChips = {}
	prev = nil
	for _, m in ipairs({ { "all", "All" }, { "loot", "Loot" }, { "mine", "Mine" }, { "hand", "By hand" } }) do
		local c = W.Chip(hv, m[2], function() s.lootHistory = m[1]; LT:Refresh() end)
		c.value = m[1]
		if prev then c:SetPoint("LEFT", prev, "RIGHT", SP.xs, 0) else c:SetPoint("TOPLEFT") end
		self.histChips[#self.histChips + 1] = c
		prev = c
	end
	-- v0.17.0: search by player or item, and Copy (the officers' export).
	self.histSearch = W.SearchBox(hv, 200, "Search name or item", function(text) LT.histQuery = text; LT:Refresh() end)
	self.histSearch:SetPoint("LEFT", prev, "RIGHT", SP.l, 0)
	self.histCopy = W.Button(hv, "Copy loot", nil, S.control, function() LT:CopyLoot() end, "quiet")
	self.histCopy:SetPoint("TOPRIGHT")
	self.histCopy.tooltip = "Every item given (not undone) as plain text, one per line: date, raid, item, winner, roll. " ..
		"Follows the search."
	self.histList = W.List(hv, {
		columns = LT.HISTORY_COLUMNS, onEnter = rowTip,
		setCell = function(fs, r, col) LT.HistoryCell(fs, r, col) end,
		onClick = function(r, button)
			if button == "RightButton" and Board.OfficerView() and not r.undone and r.e.k ~= "x" then
				local e, why = R:Undo(r.e.id, "Undone by " .. (nameOf(Compat.PlayerGUID())))
				if not e then SK:Print("Couldn't undo: %s.", tostring(why)) end
				LT:Refresh()
			end
		end,
	})
	self.histList:SetPoint("TOPLEFT", 0, -(S.control + SP.m))
	self.histList:SetPoint("BOTTOMRIGHT", 0, 16 + SP.s)
	self.histList:SetEmptyText("Nothing yet.")
	self.histNote = line(hv)
	self.histNote:SetPoint("BOTTOMLEFT")
	self.histNote:SetPoint("RIGHT")


	-------------------------------------------------------------------------
	-- Loot night (officers): the full view. v0.18.12: the small loot window
	-- (UI/LootWindow.lua) does the rolling and awarding; its "Full view"
	-- button opens this.
	-------------------------------------------------------------------------
	self:BuildNight(frame(page, top))

	-------------------------------------------------------------------------
	-- Rules (officers)
	-------------------------------------------------------------------------
	local ru = frame(page, top + -SP.xs)
	self.rulesPage = ru
	local half = math.floor((S.contentW - SP.l) / 2)
	self.picksCard = W.SettingsCard(ru, half, "Reserves per player")
	self.picksCard:SetPoint("TOPLEFT")
	for _, raid in ipairs(Board.Instances(true)) do
		self.picksCard:AddControl(string.format("%s (%d)", raid.name, raid.size or 0), nil, function(row)
			return stepper(row, function() return R.PicksFor(R:State(), raid.key) end, function(n)
				n = math.max(0, math.min(R.MAX_PICKS, n)) -- v0.18.33: 0 = no reserves there
				if n ~= R.PicksFor(R:State(), raid.key) then LT:Result(R:SetPicks(raid.key, n)) end
			end)
		end)
	end
	self.picksCard:Finish()
	self.picksCard:SetNote("Set it before people reserve. 0 = no reserves there. Two reserves may go on the same item: "
		.. "double points, one roll.")
	self.pointsCard = W.SettingsCard(ru, half, "Points")
	self.pointsCard:SetPoint("TOPLEFT", half + SP.l, 0)
	self.pointsCard:AddControl("Bonus per night", "For each reserve someone didn't get.", function(row)
		return stepper(row, function() return R:State() and R:State().bonus or R.DEFAULT_BONUS end, function(n)
			n = math.max(0, math.min(R.MAX_BONUS, n))
			LT:Result(R:SetBonus(n))
		end, 5)
	end)
	-- v0.19.0: who gets it = attendance credit (was: in the raid, or online on the bench).
	self.pointsCard:AddControl("Who gets it", "Signed up and online at a mandatory raid's start.", function(row)
		local t = Theme.Text(row, "body", "dim"); t:SetText("Invited or not"); return t
	end)
	self.pointsCard:AddControl("Cap", "None: points keep growing until you win.", function(row)
		local t = Theme.Text(row, "body", "dim"); t:SetText("None"); return t
	end)
	self.pointsCard:Finish()
	self.pointsCard:SetNote("Changes count from now on, never backwards.")
	local lootY = -(W.CARD_LABEL_H + 4 * S.settingRow + SP.xl)
	-- v0.17.0: rolling (this computer only).
	self.rollCard = W.SettingsCard(ru, half, "Rolling")
	self.rollCard:SetPoint("TOPLEFT", half + SP.l, lootY)
	self.rollCard:AddControl("Roll timer", "Seconds to roll after Start.", function(row)
		return stepper(row, function() return SK.DB.settings.lootTimer or LN.TIMER end, function(n)
			SK.DB.settings.lootTimer = math.max(LN.TIMER_MIN, math.min(LN.TIMER_MAX, n))
		end, 5)
	end)
	self.rollCard:AddSwitch("Send chat lines", "Off: typed into the chat box for you to press Enter.",
		function() return SK.DB.settings.lootChatDirect ~= false end,
		function(v) SK.DB.settings.lootChatDirect = v and true or false end)
	-- v0.18.10: the master looter's epic line (SK.LootMaster).
	self.rollCard:AddSwitch("Announce loot in raid chat", "Epics you loot, and \"I gave [item] to Name\".",
		function() return SK.DB.settings.lootAnnounce ~= false end,
		function(v) SK.DB.settings.lootAnnounce = v and true or false end)
	self.rollCard:Finish()
	self.rollCard:SetNote("/roll = MS, /roll 99 = OS. Points count on MS rolls.")
	local ll = label(ru, "Add an item to a raid's loot list")
	ll:SetPoint("TOPLEFT", 0, lootY)
	self.lootRaidMenu = W.Menu(ru, {
		width = half,
		items = function()
			local out = {}
			for _, raid in ipairs(Board.Instances(true)) do out[#out + 1] = { value = raid.key, text = raid.name } end
			return out
		end,
		get = function() return LT.lootRaid or "ony" end,
		set = function(v) LT.lootRaid = v end,
	})
	self.lootRaidMenu:SetPoint("TOPLEFT", 0, lootY - W.CARD_LABEL_H)
	-- v0.17.0: the box goes under the menu (the Rolling card is on the right).
	self.lootBox = W.SearchBox(ru, half - 70 - SP.s, "Item link or ID", function(text) LT.lootText = text end)
	self.lootBox:SetPoint("TOPLEFT", self.lootRaidMenu, "BOTTOMLEFT", 0, -SP.s)
	self.lootAdd = W.Button(ru, "Add", 70, S.control, function() LT:AddLootItem() end)
	self.lootAdd:SetPoint("LEFT", self.lootBox, "RIGHT", SP.s, 0)
	-- v0.18.3: a whole list at once (web addresses, links or item IDs).
	self.lootPaste = W.Button(ru, "Paste a list", 140, S.control, function() LT:PasteLootList() end)
	self.lootPaste:SetPoint("TOPLEFT", self.lootBox, "BOTTOMLEFT", 0, -SP.s)
	self.rulesNote = line(ru)
	self.rulesNote:SetPoint("BOTTOMLEFT")
	self.rulesNote:SetPoint("RIGHT")
	self.rulesNote:SetText("Every change here goes in the History with your name, and everyone's addon uses it once " ..
		"it reaches them. Shift-click an item (from your bags or AtlasLoot) into the box to paste its link, or " ..
		"Paste a list of item addresses or IDs. " ..
		"To take an item off a list, right-click its \"Loot list\" line in the History.")

	local function shown() return page:IsShown() or LT:WindowShown() end
	SK:On("RESERVES_UPDATED", function() if shown() then LT:Refresh() end end)
	SK:On("LOOTNIGHT_UPDATED", function() if shown() then LT:Refresh() end end)
	SK:On("RAIDS_UPDATED", function() if shown() then LT:Refresh() end end)
	SK:On("NAMES_LOADED", function() if shown() then LT:Refresh() end end)
	SK:On("ROSTER_UPDATED", function() if shown() then SK:Debounce("loottab", 1, function() LT:Refresh() end) end end)
end

-- Loot night (officers), the full view on the Loot page.
function LT:BuildNight(nv)
	self.nightPage = nv
	self.nightLine = line(nv)
	self.nightLine:SetPoint("TOPLEFT", 0, -SP.xs)
	self.nightLine:SetPoint("RIGHT", -370, 0)
	self.endBtn = W.Button(nv, "End of night", nil, S.control, function()
		LT.endMode, LT.giveMode = not LT.endMode, false
		LT:Refresh()
	end)
	self.endBtn:SetPoint("TOPRIGHT")
	self.lockBtn = W.Button(nv, "Lock reserves", nil, S.control, function() LT:ToggleLock() end)
	self.lockBtn:SetPoint("RIGHT", self.endBtn, "LEFT", -SP.s, 0)
	-- v0.17.0: the disenchanter, loot rules and what's still to hand out.
	self.handBtn = W.Button(nv, "Hand out", nil, S.control, function()
		LT.giveMode, LT.endMode = not LT.giveMode, false
		LT:Refresh()
	end)
	self.handBtn:SetPoint("RIGHT", self.lockBtn, "LEFT", -SP.s, 0)
	self.handBtn.tooltip = "Who disenchants, loot rules (master loot) and every item still to hand out (trade or master loot)."
	local nTop = -(S.control + SP.m)
	self.dropList = W.List(nv, {
		columns = LT.DROP_COLUMNS, setCell = setCell, onEnter = rowTip,
		onClick = function(r) if LT.night then LN:Select(LT.night.e, r.item) end; LT:Refresh() end,
	})
	self.dropList:SetPoint("TOPLEFT", 0, nTop)
	self.dropList:SetPoint("BOTTOMLEFT", 0, LT.CHECK_H + S.control + SP.m * 2)
	self.dropList:SetWidth(LT.NIGHT_LEFT_W)
	self.dropList:SetEmptyText("Loot shows here when you open a boss's loot window.")
	self.addBox = W.SearchBox(nv, LT.NIGHT_LEFT_W - 70 - SP.s, "Item link or ID", function(text) LT.addText = text end)
	self.addBox:SetPoint("BOTTOMLEFT", 0, LT.CHECK_H + SP.m)
	self.addBtn = W.Button(nv, "Add", 70, S.control, function() LT:AddDrop() end)
	self.addBtn:SetPoint("LEFT", self.addBox, "RIGHT", SP.s, 0)
	-- v0.18.7 (officer's screenshot: the names ran into the heading and the
	-- button): the heading and Remind on their own row, the names below,
	-- each list on its own line.
	self.checkHead = line(nv)
	self.checkHead:SetPoint("LEFT", nv, "BOTTOMLEFT", 0, LT.CHECK_H - LT.CHECK_HEAD / 2)
	self.checkHead:SetText(Theme.Paint("dim", "Raid check"))
	self.check = line(nv)
	self.check:SetPoint("TOPLEFT", nv, "BOTTOMLEFT", 0, LT.CHECK_H - LT.CHECK_HEAD)
	self.check:SetWidth(LT.NIGHT_LEFT_W)
	self.check:SetHeight(LT.CHECK_H - LT.CHECK_HEAD)
	self.check:SetJustifyV("TOP")
	self.checkProbe = line(nv) -- measures names (never shown)
	self.checkProbe:Hide()
	-- Hover: every name (the lines show as many as fit, then "+N").
	self.checkHover = CreateFrame("Frame", nil, nv)
	self.checkHover:SetAllPoints(self.check)
	self.checkHover:EnableMouse(true)
	self.checkHover:SetScript("OnEnter", function(f)
		if not LT.checkFull then return end
		GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
		GameTooltip:SetText("Raid check")
		for _, x in ipairs(LT.checkFull) do
			Theme.TipLine(GameTooltip, x[1], "dim")
			Theme.TipLine(GameTooltip, #x[2] > 0 and table.concat(x[2], ", ") or "nobody", "text", true)
		end
		GameTooltip:Show()
	end)
	self.checkHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- v0.9.1: type the names of raiders without a reserve into raid chat.
	self.remindBtn = W.Button(nv, "Remind in raid chat", nil, S.controlSmall, function() LT:RemindRaid() end, "quiet")
	self.remindBtn:SetPoint("RIGHT", nv, "BOTTOMLEFT", LT.NIGHT_LEFT_W, LT.CHECK_H - LT.CHECK_HEAD / 2)
	self.remindBtn.tooltip = "Types \"Not reserved yet: …\" into raid chat for you to send. " ..
		"Players with Short Royalty also get a reminder box by themselves."
	local rx = LT.NIGHT_LEFT_W + SP.xl
	self.curTitle = Theme.Text(nv, "title", "text")
	self.curTitle:SetPoint("TOPLEFT", rx, nTop - SP.xxs)
	-- v0.18.7 (owner: "I would really like the disenchant button even if
	-- people did roll"): a real button, any time (rolls or not); with no
	-- disenchanter yet it asks who, right here.
	self.deBtn = W.Button(nv, "Disenchant", nil, S.controlSmall, function() LT:Disenchant() end)
	self.deBtn:SetPoint("TOPRIGHT", 0, nTop)
	self.deBtn.tooltip = "Goes to tonight's disenchanter, even after people rolled (it stops the roll). " ..
		"Nobody wins it, so nobody's points change."
	self.dePick = W.PopMenu(nv, 240)
	self.curTitle:SetPoint("RIGHT", self.deBtn, "LEFT", -SP.s, 0)
	self.curTitle:SetWordWrap(false)
	self.curSub = line(nv)
	self.curSub:SetPoint("TOPLEFT", rx, nTop - 24)
	self.curSub:SetPoint("RIGHT")
	self.curSub:SetWordWrap(false)
	-- v0.17.0: Start (timer + raid warning) / Stop, Post results, Award.
	self.startBtn = W.Button(nv, "Start", nil, S.control, function() LT:StartStop() end, "primary")
	self.startBtn:SetPoint("TOPLEFT", rx, nTop - 46)
	self.startBtn.tooltip = "Raid warning \"Roll for <item>: /roll for MS or /roll 99 for OS\" and who reserved it, " ..
		"then a timer (Rules). Rolls after the timer don't count; when it runs out the results go to raid chat. " ..
		"Stop ends it early and posts them. Once it's over, the button reads Re-roll: the rolls start again. " ..
		"A reserved item is only for the players who reserved it; if none of them rolls, the button reads Open to all."
	self.postBtn = W.Button(nv, "Post results", nil, S.control, function() LT:PostResults() end)
	self.postBtn:SetPoint("LEFT", self.startBtn, "RIGHT", SP.s, 0)
	self.postBtn.tooltip = "Raid chat, best first: \"Bob rolls 90 + 40 = 130 (MS, SR)\": the roll, the points, the total."
	self.awardBtn = W.Button(nv, "Award", nil, S.control, function() LT:Award() end)
	self.awardBtn:SetPoint("LEFT", self.postBtn, "RIGHT", SP.s, 0)
	self.rerollBtn = W.Button(nv, "Re-roll", nil, S.control, function() LT:Reroll() end)
	self.rerollBtn:SetPoint("LEFT", self.awardBtn, "RIGHT", SP.s, 0)
	self.rollList = W.List(nv, {
		columns = LT.ROLL_COLUMNS,
		setCell = function(fs, r, col)
			if r.extra then -- v0.17.0: a roll that doesn't count
				if col.key == "name" then fs:SetText(Theme.Paint("faint", (nameOf(r.guid)) .. (r.why == "again" and (" [" .. r.n .. "]") or "")))
				elseif col.key == "res" then fs:SetText(Theme.Paint("faint", LT.EXTRA_TEXT[r.why] or r.why))
				elseif col.key == "roll" then fs:SetText(Theme.Paint("faint", tostring(r.roll) .. (r.why == "odd" and
					(" (" .. tostring(r.min) .. "-" .. tostring(r.max) .. ")") or "")))
				else fs:SetText(Theme.Paint("faint", Theme.DASH)) end
				return
			end
			local main = r.spec == "MS"
			if col.key == "res" then
				fs:SetText(Theme.Paint(main and "text" or "dim", LT.TypeText(r)))
			elseif col.key == "total" then
				-- v0.18.0: the winner's total in the accent, the rest plain.
				local tone = LT.TotalTone(r, LT.winner)
				fs:SetText(Theme.Paint(tone, tostring(r.total)) .. (r.tie and Theme.Paint("spark", " tie") or ""))
			elseif col.key == "roll" then fs:SetText(Theme.Paint(r.tier == 1 and "text" or "dim", tostring(r.roll)))
			else setCell(fs, r, col) end
		end,
		onClick = function(r) if not r.extra then LT.winner = r.guid; LT:Refresh() end end,
	})
	self.rollList:SetPoint("TOPLEFT", rx, nTop - 46 - S.control - SP.m)
	self.rollList:SetPoint("BOTTOMRIGHT", 0, 16 + SP.s)
	self.rollList:SetEmptyText("Press Start, then players /roll. Best first: MS + reserve, MS, OS + reserve, OS; " ..
		"roll + points (points on MS only). Equal: more points, then re-roll.")
	self.rollNote = line(nv)
	self.rollNote:SetPoint("BOTTOMLEFT", rx, 0)
	self.rollNote:SetPoint("RIGHT")
	-- End of night
	self.endList = W.List(nv, {
		columns = LT.END_COLUMNS,
		setCell = function(fs, r, col)
			if col.key == "items" then fs:SetText(LT.PicksText(r.items))
			elseif col.key == "result" then
				local t = RESULT[r.result]
				fs:SetText(Theme.Paint(t[1], t[2] or ("+" .. (R:State().bonus * #(r.bonusItems or {})))))
			elseif col.key == "why" then fs:SetText(Theme.Paint("dim", r.why))
			else setCell(fs, r, col) end
		end,
		onClick = function(r)
			if LT.endNight and (r.result == "bonus" or r.result == "out") then LN:ToggleOut(LT.endNight.e, r.guid) end
			LT:Refresh()
		end,
	})
	self.endList:SetPoint("TOPLEFT", 0, nTop - 24)
	self.endList:SetPoint("BOTTOMRIGHT", 0, S.control + SP.m)
	self.endSum = line(nv, "body", "text")
	self.endSum:SetPoint("TOPLEFT", 0, nTop)
	self.endSum:SetPoint("RIGHT")
	self.saveBtn = W.Button(nv, "Save the bonus", nil, S.control, function() LT:SaveNight() end, "primary")
	self.saveBtn:SetPoint("BOTTOMLEFT")
	self.endNote = line(nv)
	self.endNote:SetPoint("LEFT", self.saveBtn, "RIGHT", SP.m, 0)
	self.endNote:SetPoint("RIGHT")
	self:BuildGive(nv, nTop, rx)
end

-- v0.17.0 Hand out (Loot night): the disenchanter and loot rules on the
-- left, the items still to hand out on the right.
function LT:BuildGive(nv, nTop, rx)
	local gv = frame(nv, nTop)
	self.giveView = gv
	local lw = LT.NIGHT_LEFT_W
	local y = 0
	label(gv, "Disenchanter"):SetPoint("TOPLEFT", 0, y)
	self.deMenu = W.Menu(gv, {
		width = lw,
		items = function() return LT:DisenchanterItems() end,
		get = function() return LT.night and LT.night.de or false end,
		set = function(v) if LT.night then HO:SetDisenchanter(LT.night, v or nil) end; LT:Refresh() end,
	})
	self.deMenu:SetPoint("TOPLEFT", 0, y - W.CARD_LABEL_H)
	y = y - W.CARD_LABEL_H - S.control - SP.l
	label(gv, "Loot rules (master loot)"):SetPoint("TOPLEFT", 0, y)
	self.rulesSwitch = W.Switch(gv, function() return HO.Rules().on == true end, function(v)
		HO.Rules().on = v and true or false
		LT:Refresh()
	end)
	self.rulesSwitch:SetPoint("TOPRIGHT", gv, "TOPLEFT", lw, y + 2)
	self.rulesSwitch.tooltip = "On: when you open a loot window as master looter, items covered by a rule go out by " ..
		"themselves. Never an item someone reserved tonight."
	local function qualityMenu(key, prefix)
		local m = W.Menu(gv, {
			width = lw,
			items = function()
				local out = {}
				for _, t in ipairs(HO.TARGETS) do out[#out + 1] = { value = t, text = prefix .. HO.TARGET_TEXT[t] } end
				return out
			end,
			get = function() return HO.Rules()[key] end,
			set = function(v) HO.Rules()[key] = v; LT:Refresh() end,
		})
		return m
	end
	self.lowMenu = qualityMenu("low", "Green and lower: ")
	self.lowMenu:SetPoint("TOPLEFT", 0, y - W.CARD_LABEL_H)
	self.highMenu = qualityMenu("high", "Blue and better: ")
	self.highMenu:SetPoint("TOPLEFT", self.lowMenu, "BOTTOMLEFT", 0, -SP.s)
	self.ruleList = W.List(gv, {
		columns = LT.RULE_COLUMNS,
		setCell = function(fs, r, col)
			if col.key == "item" then fs:SetText(itemText(r.item))
			else fs:SetText(LT.TargetText(r.target, function(g) return (nameOf(g)) end)) end
		end,
		onEnter = rowTip,
		onClick = function(r, button)
			if button == "RightButton" then HO:SetItemRule(r.item, nil); LT:Refresh() end
		end,
	})
	self.ruleList:SetPoint("TOPLEFT", self.highMenu, "BOTTOMLEFT", 0, -SP.m)
	self.ruleList:SetPoint("BOTTOMLEFT", 0, (S.control + SP.s) * 2)
	self.ruleList:SetWidth(lw)
	self.ruleList:SetEmptyText("Item rules beat the quality rules. Add one below; right-click one to remove it.")
	self.ruleTarget = W.Menu(gv, {
		width = lw,
		items = function() return LT:RuleTargetItems() end,
		get = function() return LT.ruleTo or "me" end,
		set = function(v) LT.ruleTo = v end,
	})
	self.ruleTarget:SetPoint("BOTTOMLEFT", 0, S.control + SP.s)
	self.ruleBox = W.SearchBox(gv, lw - 70 - SP.s, "Item link or ID", function(text) LT.ruleText = text end)
	self.ruleBox:SetPoint("BOTTOMLEFT")
	self.ruleAdd = W.Button(gv, "Add rule", 70, S.control, function() LT:AddRule() end)
	self.ruleAdd:SetPoint("LEFT", self.ruleBox, "RIGHT", SP.s, 0)
	-- Right: still to hand out.
	self.giveTitle = Theme.Text(gv, "title", "text")
	self.giveTitle:SetPoint("TOPLEFT", rx, -SP.xxs)
	self.giveSub = line(gv)
	self.giveSub:SetPoint("TOPLEFT", rx, -24)
	self.giveSub:SetPoint("RIGHT")
	self.giveGo = W.Button(gv, "Give", nil, S.control, function() LT:GiveSelected() end, "primary")
	self.giveGo:SetPoint("TOPLEFT", rx, -46)
	self.giveGo.tooltip = "Master loot: gives it from the open loot window. Otherwise opens a trade (their items go in, " ..
		"you press Trade), or whispers them that they're out of range."
	self.giveMark = W.Button(gv, "Mark as given", nil, S.control, function() LT:MarkGiven() end)
	self.giveMark:SetPoint("LEFT", self.giveGo, "RIGHT", SP.s, 0)
	self.giveList = W.List(gv, {
		columns = LT.GIVE_COLUMNS,
		setCell = function(fs, r, col)
			local k = col.key
			local tone = r.done and "faint" or nil
			if k == "item" then fs:SetText(r.done and Theme.Paint("faint", itemName(r.i)) or itemText(r.i))
			elseif k == "to" then fs:SetText(r.done and Theme.Paint("faint", (nameOf(r.g))) or who(r.g))
			elseif k == "kind" then fs:SetText(Theme.Paint(tone or "dim", HO.KIND_TEXT[r.k] or r.k))
			elseif r.done then fs:SetText(Theme.Paint("good", HO.DONE_TEXT[r.done] or r.done))
			else fs:SetText(Theme.Paint("spark", r.bag and "In your bags: trade" or "To hand out")) end
		end,
		onEnter = function(row, r) LT.ItemTip(row, r.i) end,
		onClick = function(r) LT.giveSel = r; LT:Refresh() end,
	})
	self.giveList:SetPoint("TOPLEFT", rx, -46 - S.control - SP.m)
	self.giveList:SetPoint("BOTTOMRIGHT", 0, 32 + SP.s)
	self.giveList:SetEmptyText("Items you award or send to the disenchanter show here until they're handed out.")
	self.giveNote = line(gv)
	self.giveNote:SetPoint("BOTTOMLEFT", rx, 0)
	self.giveNote:SetPoint("RIGHT")
	self.giveNote:SetHeight(32)
	self.giveNote:SetJustifyV("BOTTOM")
end

-- Officers: change points by hand / move them (Points → Everyone).
function LT:BuildForm(pv, pTop)
	self.form = { mode = "add" }
	local fx = S.contentW - LT.FORM_W
	local f = CreateFrame("Frame", nil, pv)
	f:SetPoint("TOPLEFT", fx, pTop)
	f:SetPoint("BOTTOMRIGHT")
	self.formFrame = f
	local l = label(f, "Change points")
	l:SetPoint("TOPLEFT")
	self.formChips = {}
	local prev
	for _, m in ipairs({ { "add", "Add or take" }, { "move", "Move" } }) do
		local c = W.Chip(f, m[2], function() LT.form.mode = m[1]; LT:Refresh() end)
		c.value = m[1]
		if prev then c:SetPoint("LEFT", prev, "RIGHT", SP.xs, 0) else c:SetPoint("TOPLEFT", 0, -W.CARD_LABEL_H) end
		self.formChips[#self.formChips + 1] = c
		prev = c
	end
	local y = W.CARD_LABEL_H + S.controlSmall + SP.m
	local function place(text, widget)
		local t = Theme.Text(f, "small", "dim")
		t:SetPoint("TOPLEFT", 0, -y)
		t:SetText(text)
		widget:SetPoint("TOPLEFT", 0, -(y + 16))
		y = y + 16 + S.control + SP.s
		return widget, t
	end
	local function memberItems()
		local out = {}
		local guild = SK.DBM:Guild()
		for guid, m in pairs(guild and guild.members or {}) do
			if not m.leftAt then out[#out + 1] = { value = guid, text = m.name or "?" } end
		end
		table.sort(out, function(a, b) return a.text:lower() < b.text:lower() end)
		return out
	end
	local function itemsFor(guid)
		local out, seen = {}, {}
		local st = R:State()
		for _, it in ipairs(guid and st and R.ItemsOf(st, guid) or {}) do
			seen[it.item] = true
			out[#out + 1] = { value = it.item, text = itemName(it.item) .. " (" .. it.points .. ")" }
		end
		for _, raid in ipairs(Board.Instances(true)) do
			for _, i in ipairs((R.LootList(st, raid.key))) do
				if not seen[i] then
					seen[i] = true
					out[#out + 1] = { value = i, text = itemName(i) }
				end
			end
		end
		return out
	end
	local form = self.form
	self.fWho = place("Character", W.Menu(f, { width = LT.FORM_W, items = memberItems, search = true, searchHint = "Type a name",
		get = function() return form.g end, set = function(v) form.g = v; LT:Refresh() end }))
	self.fItem = place("Item", W.Menu(f, { width = LT.FORM_W, search = true, searchHint = "Type an item",
		items = function() return itemsFor(form.g) end,
		get = function() return form.i end, set = function(v) form.i = v; LT:Refresh() end }))
	self.fWho2, self.fWho2L = place("To character", W.Menu(f, { width = LT.FORM_W, items = memberItems,
		search = true, searchHint = "Type a name",
		get = function() return form.g2 end, set = function(v) form.g2 = v; LT:Refresh() end }))
	self.fItem2, self.fItem2L = place("To item", W.Menu(f, { width = LT.FORM_W, search = true, searchHint = "Type an item",
		items = function() return itemsFor(form.g2) end,
		get = function() return form.i2 end, set = function(v) form.i2 = v; LT:Refresh() end }))
	self.fPoints, self.fPointsL = place("Points (minus for a penalty)", W.SearchBox(f, 110, "e.g. -30", function(t) form.d = t end))
	self.fReason = place("Reason (everyone sees it)", W.SearchBox(f, LT.FORM_W, "Why", function(t) form.r = t end))
	self.fSave = W.Button(f, "Save", nil, S.control, function() LT:SaveForm() end, "primary")
	self.fSave:SetPoint("TOPLEFT", 0, -y)
	self.fNote = line(f)
	self.fNote:SetPoint("TOPLEFT", 0, -(y + S.control + SP.s))
	self.fNote:SetWidth(LT.FORM_W)
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------
function LT:Result(ok, why)
	if not ok and why then SK:Print("Not saved: %s.", tostring(why)) end
	LT:Refresh()
	return ok
end

function LT:Reserve()
	if not LT.raidID or not LT.item then return end
	local mine = {}
	for _, i in ipairs(R:MyPicks(LT.raidID)) do mine[#mine + 1] = i end
	mine[#mine + 1] = LT.item
	self:Result(R:SetMyPicks(LT.raidID, mine))
end

-- v0.18.29 (Nuhra, officer): the officer's menu on a "Who reserved what"
-- row. r = { guid, item, name, list = their reserves for the raid },
-- selected = the item chosen on the left. Pure: { { text, act, to } }.
LT.WHO_HINT = "Click to remove or change this reserve. To change it, pick the new item on the left first."
function LT.WhoItems(r, selected, itemNameFn)
	local out = {}
	if selected and selected ~= r.item then
		out[#out + 1] = { text = ((r.copies or 1) > 1 and "Change one to " or "Change to ") .. itemNameFn(selected),
			act = "change", to = selected }
	end
	out[#out + 1] = { text = (r.copies or 1) > 1 and ("Remove one of the " .. r.copies) or "Remove this reserve",
		act = "remove" }
	if #(r.list or {}) > 1 then
		out[#out + 1] = { text = "Remove all of " .. r.name .. "'s reserves", act = "clear" }
	end
	out[#out + 1] = { text = "Open their character", act = "open" }
	return out
end

-- The new list for one menu choice (nil for "open"). Pure.
function LT.WhoChange(r, act, to)
	if act == "change" then return (R.ChangePick(r.list, r.item, to)) end
	if act == "remove" then return (R.ChangePick(r.list, r.item)) end
	if act == "clear" then return {} end
end

function LT:OpenWhoMenu(row, r)
	if not LT.raidID then return end
	local items = LT.WhoItems(r, LT.item, function(i) return R.ItemLook(i).name or ("item " .. i) end)
	local widest = 0
	for _, it in ipairs(items) do
		self.whoProbe:SetText(it.text)
		widest = math.max(widest, W.TextWidth(self.whoProbe))
		local act, to = it.act, it.to
		it.onClick = function()
			if act == "open" then return SK.CharacterTab:ShowCharacter(r.guid) end
			LT:ChangeReserve(r, act, to)
		end
	end
	self.whoMenu:SetWidth(math.max(200, math.ceil(widest) + SP.l + SP.xs + SP.s + SP.m))
	self.whoMenu:Open(row, items)
end

function LT:ChangeReserve(r, act, to)
	local raidID = LT.raidID
	local ok, why = R:SetPicksFor(raidID, r.guid, LT.WhoChange(r, act, to))
	if not ok then return SK:Print("Couldn't change %s's reserve: %s.", r.name, tostring(why)) end
	local name = function(i) return R.ItemLook(i).name or ("item " .. i) end
	if act == "change" then
		SK:Print("%s's reserve is now %s (was %s). They'll see it was you.", r.name, name(to), name(r.item))
	elseif act == "remove" then
		SK:Print("Removed %s's reserve on %s.", r.name, name(r.item))
	else
		SK:Print("Removed all of %s's reserves.", r.name)
	end
end

function LT:ClearMine()
	if LT.raidID then self:Result(R:SetMyPicks(LT.raidID, {})) end
end

function LT:SaveForm()
	local f = self.form
	local why = f.r and f.r ~= "" and f.r or nil
	if f.mode == "move" then
		local d = tonumber(f.d)
		self:Result(R:Move(f.g, f.i, f.g2, f.i2, (d and d > 0) and math.floor(d) or "all", why))
	else
		local d = tonumber(f.d)
		if not d or d == 0 then return self:Result(nil, "type a number of points") end
		self:Result(R:Adjust(f.g, f.i, math.floor(d), why))
	end
end

function LT:ToggleLock()
	if not LT.night then return end
	local lock = R:Get().locks[LT.night.e]
	local inRaid = {}
	for _, m in ipairs(LN.GroupMembers()) do if m.guid then inRaid[m.guid] = true end end
	self:Result(R:Lock(LT.night.e, lock and not lock.x, function(g) return inRaid[g] == true end, Compat.MemberOnline))
end

function LT:AddDrop()
	local id = LT.ParseItem(LT.addText)
	if not id or not LT.night then return self:Result(nil, "paste an item link or type an item ID") end
	LN:AddItem(LT.night.e, id)
	self.addBox:SetText("")
end

function LT:AddLootItem()
	local id = LT.ParseItem(LT.lootText)
	if not id then return self:Result(nil, "paste an item link or type an item ID") end
	if self:Result(R:AddLoot(LT.lootRaid or "ony", id)) then self.lootBox:SetText("") end
end

-- v0.18.3: officers paste a raid's whole loot list (Wowhead or wiki item
-- addresses, item links, or IDs); every addon gets it from the History.
function LT:PasteLootList()
	local key = LT.lootRaid or "ony"
	local raid = Board.Raid(key)
	SK.DebugWindow:AskText("Paste a loot list: " .. (raid and raid.name or key),
		"Paste item addresses (www.wowhead.com/forever/item=12345/...), item links or item IDs, any number " ..
			"per line, then press Add. They go on the loot list for everyone (no update needed).",
		"Add", function(text) return LT.DoPasteLoot(key, text) end)
end

-- The line shown under the paste box.
function LT.DoPasteLoot(key, text)
	local added, already = R:AddLootList(key, text)
	if not added then return Theme.Paint("bad", already or "nothing added") end
	LT:Refresh()
	local said = string.format("Added %d item%s", added, added == 1 and "" or "s")
	if type(already) == "number" and already > 0 then said = said .. string.format(" (%d already on the list)", already) end
	if type(already) == "string" then said = said .. ": stopped (" .. already .. ")" end
	return Theme.Paint("good", said .. ".")
end

-- The current item's reservers with their points, for chat and the screen.
function LT:Reservers(night, itemID)
	local rs, st = R:Get(), R:State()
	local ev = R.Event(night.e)
	local picks = R.PicksOf(rs, night.e, ev and R.EventLimits(st, ev), ev and R.EventLootSet(st, ev))
	local out = {}
	for _, r in ipairs(R.ReservedBy(picks, itemID)) do
		out[#out + 1] = { guid = r.guid, name = (nameOf(r.guid)), points = R.PointsOf(st, r.guid, itemID), count = r.count }
	end
	return out, picks
end

-- v0.17.0: chat lines for the officer. lines = { { text, warn } }. Sent
-- straight away on the button press when allowed (Rules → Send chat
-- lines); otherwise, or if the game refuses, typed into the chat box one
-- at a time (the Post results button then reads "Next chat line").
-- auto (v0.18.13): sent without a button press (the results when the roll
-- timer runs out). The game may refuse those; then the lines wait for
-- "Next line" and the chat box is NOT opened (it would take your keys
-- mid-fight).
function LT:Say(lines, auto)
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local state = Compat.GroupState()
	local canWarn = Compat.IsLeaderOrAssist()
	local direct = SK.DB.settings.lootChatDirect ~= false
	LT.chatQueue, LT.autoLines = {}, nil
	-- v0.18.7 (owner: "They're having to manually send the chat lines
	-- too?"): one press sends every line, like Gargul. Only if the game
	-- refuses one (or blocks us) do that line and the rest wait for "Next
	-- chat line".
	for _, l in ipairs(lines) do
		local kind, slash = LT.ChatKind(state, l[2], canWarn)
		if not kind then
			SK:Print("%s", l[1])
		else
			local sent = false
			if direct and #LT.chatQueue == 0 then
				local c = Compat.chat
				local wasBlocked, wasAuto = c.blocked, c.autoBlocked
				sent = Compat.SendChat(l[1], kind, nil, auto) and not (c.blocked and not wasBlocked)
					and not (c.autoBlocked and not wasAuto)
			end
			if not sent then
				if #LT.chatQueue == 0 then
					local why = direct and (Compat.chat.lastWhy or "the game refused it") or "Send chat lines is off (Loot > Rules)"
					if auto then LT:WaitingLines(why) else LT:TypedIn(why) end
				end
				LT.chatQueue[#LT.chatQueue + 1] = slash .. l[1]
				-- v0.19.2: NextLine sends these on its press.
				if auto and direct then
					LT.autoLines = LT.autoLines or {}
					LT.autoLines[#LT.autoLines + 1] = l
				end
			end
		end
	end
	if auto then return self:Refresh() end
	self:NextLine()
end

-- v0.18.13: automatic lines the game didn't send wait for "Next line".
function LT:WaitingLines(why)
	LT.typedIn, LT.typedWhy = LT.typedIn + 1, why
	if LT.typedTold["auto:" .. why] then return end
	LT.typedTold["auto:" .. why] = true
	SK:Print("The results weren't sent by themselves (%s): press Next line in the loot window.", why)
end

-- v0.18.10 (owner, 8 Dec: "I had to click enter for it to post in chat"):
-- say why, once per reason each session, and keep it for /sr debug.
LT.typedIn, LT.typedTold = 0, {}
function LT:TypedIn(why)
	LT.typedIn, LT.typedWhy = LT.typedIn + 1, why
	if LT.typedTold[why] then return end
	LT.typedTold[why] = true
	SK:Print("Chat line typed in for you to press Enter: %s.", why)
end

function LT:NextLine()
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	-- v0.19.2: lines refused only because nobody pressed anything (the timer's
	-- results, a line per roll) go out together on this press.
	if LT.autoLines then return self:Say(LT.autoLines) end
	local q = LT.chatQueue
	if q and #q > 0 then Compat.OpenChat(table.remove(q, 1)) end
	self:Refresh()
end

-- v0.18.13: did this item's roll timer run out (or get stopped)? Then
-- Start rolls it again (owner, 8 Dec: "start triggers a reroll if I click
-- it after the rolling is done").
function LT.RollDone(night)
	local t = night and night.timer
	return t ~= nil and t.i == night.current and t.stopped == true
end

-- The Start button's words: Stop with the seconds left, Re-roll once the
-- roll is over (v0.19.12: Open to all when it was for the reservers and
-- none of them rolled), else Start. Pure; tested.
function LT.StartLabel(left, done, open)
	if left then return string.format("Stop (%d s)", math.ceil(left)) end
	if open then return "Open to all" end
	return done and "Re-roll" or "Start"
end

-- v0.19.12: remembers that an item is open to everyone tonight.
function LT.OpenUnanswered(night)
	if not LN.Unanswered(night) then return end
	night.open = night.open or {}
	night.open[night.current] = true
end

function LT:StartStop()
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local night = LT.night
	if not night or not night.current then return end
	if LN.TimeLeft(night, Compat.Now()) then
		LN:Stop(night.e)
		SK.RollSync:Close()
		return self:PostResults()
	end
	-- v0.19.12: a reserved item is for its reservers, until none of them
	-- rolled (then for everyone, re-rolls too).
	LT.OpenUnanswered(night)
	if LT.RollDone(night) then night.rolls[night.current] = {} end
	local reservers, here, st = self:Reservers(night, night.current), {}, R:State()
	for _, m in ipairs(LN.GroupMembers()) do if m.guid then here[m.guid] = true end end
	local only, used = LN.RollFor(reservers, here, night.awards, night.current, st and st.undone)
	if night.open and night.open[night.current] then only = nil end
	local secs = math.max(LN.TIMER_MIN, math.min(LN.TIMER_MAX, SK.DB.settings.lootTimer or LN.TIMER))
	if not LN:Start(night.e, night.current, secs, only, used) then return end
	LT.winner = nil
	-- v0.17.0: raiders with Short Royalty get the roll window (v0.19.12:
	-- the reservers when it's reserved).
	SK.RollSync:Announce(night.e, night.current, secs, only)
	local name = chatItem(night.current)
	self:Say({ { LN.StartText(name, secs, nil, only ~= nil), true },
		{ (only or #reservers == 0) and LN.PostText(name, reservers) or LN.OpenText(name) } })
	if LT.ticker then LT.ticker:Cancel() end
	LT.ticker = SK.NewTicker(1, function()
		if not (LT.night and LN.TimeLeft(LT.night, Compat.Now())) then LT.ticker:Cancel(); LT.ticker = nil end
		if (self.page and self.page:IsShown()) or self:WindowShown() then self:Refresh() end
	end)
end

-- v0.18.6: "Roll with Short Royalty" in the game's master-loot popup:
-- Loot night picks the item and its roll-out starts (raid chat, the
-- raiders' roll window). A lead rank without /sr officer gets the officer
-- tools switched on (Loot night needs them).
function LT:RollFromMenu(itemID)
	local me = Compat.PlayerGUID()
	if me and not Board.OfficerView() and Board.CanLead(me) then
		SK.DB.officer[me] = true
		SK:Print("Officer tools are on for this character (the same as /sr officer).")
	end
	if not LN:AltClick(itemID) then return false end
	local ev = LN.Tonight(Board:Get(), Compat.Now())
	LT.night = ev and LN:Night(ev.id, true)
	if not LT.night or LT.night.current ~= itemID or LN.TimeLeft(LT.night, Compat.Now()) then return true end
	self:StartStop()
	return true
end

function LT:PostResults(auto)
	if SK.LootMaster.Off() then return auto or SK.LootMaster:Refuse() end -- v0.18.16 Loot off
	if not auto and LT.chatQueue and #LT.chatQueue > 0 then return self:NextLine() end
	local night = LT.night
	if not night or not night.current then return end
	local t = night.timer
	local msgs = LN.ResultMessages(chatItem(night.current), LT.rankRows or {}, function(g) return (nameOf(g)) end, nil,
		t and t.i == night.current and t.only ~= nil)
	local lines = {}
	for _, m in ipairs(msgs) do lines[#lines + 1] = { m } end
	self:Say(lines, auto)
end

-- v0.18.13 (owner: "post results should come automatically"): the roll
-- timer ran out on its own (Stop posts them on the press already).
function LT:TimeUp(itemID)
	if SK.LootMaster.Off() then return end -- v0.18.16 Loot off: no results by themselves
	self:RollState(R:State() or R.Replay(R.New()), Compat.Now())
	local night = LT.night
	if night and night.current == itemID then self:PostResults(true) end
	self:Refresh()
end

-- v0.18.13 (owner's Gargul window: Start, Stop, Clear, Award, Disenchant):
-- Clear stops the roll, forgets its rolls and the picked item.
function LT:Clear()
	local night = LT.night
	if not night then return end
	if night.current then
		LN:Stop(night.e)
		night.rolls[night.current] = {}
		SK.RollSync:Close()
	end
	LT.winner, LT.chatQueue, LT.autoLines = nil, {}, nil
	LN:Select(night.e, nil)
	self:Refresh()
end

function LT:Award()
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local night = LT.night
	if not night or not night.current or not LT.winner then return end
	local rows, row = LT.rankRows or {}, nil
	for _, r in ipairs(rows) do if r.guid == LT.winner then row = r end end
	local how = LN.WinRecord(LT.winner, rows, function(g) return (nameOf(g)) end)
	LN:Stop(night.e) -- v0.18.13: an Award ends a running roll
	local e = self:Result(LN:Award(night.e, night.current, LT.winner, how))
	if e then
		local name = chatItem(night.current)
		self:Say({ { LN.AwardText(name, (nameOf(LT.winner)), row) } })
		SK.RollSync:Close()
		-- v0.17.0: on the "still to hand out" list; master loot gives it now.
		local entry = HO:Owe(night, night.current, LT.winner, "win")
		if HO.Mode(Compat.MasterLoot()) == "master" and Compat.LootSlotOf(night.current) then
			HO:Give(night, entry)
		elseif LT.winner == Compat.PlayerGUID() and Compat.FindBagItem(night.current) then
			HO:MarkGiven(entry) -- won it myself, already in my bags
		elseif SK.LootMaster.On() and Compat.FindBagItem(night.current) then
			-- v0.18.12 (owner's Gargul screenshot): in my bags (Take all), so
			-- open the trade with the winner now, or whisper them.
			HO:Give(night, entry)
			if HO.last then SK:Print("%s", HO.last) end
		end
		LT.winner = nil
	end
end

-- v0.17.0: nobody wants it: to tonight's disenchanter (asked once a night).
-- anchor, pop: where to ask who disenchants (v0.18.12: the small window
-- passes its own button and menu).
function LT:Disenchant(anchor, pop)
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local night = LT.night
	if not night or not night.current then return end
	if not night.de then
		-- v0.18.7: pick tonight's disenchanter here; the item goes to them.
		local items = {}
		for _, it in ipairs(self:DisenchanterItems()) do
			if it.value then
				items[#items + 1] = { text = it.text, onClick = function()
					HO:SetDisenchanter(night, it.value)
					LT:Disenchant(anchor, pop)
				end }
			end
		end
		if #items == 0 then
			SK:Print("Nobody in your group to disenchant.")
			return
		end
		local menu = pop or self.dePick
		menu:Open(anchor or self.deBtn, items)
		return
	end
	LN:Stop(night.e)
	SK.RollSync:Close()
	local name = chatItem(night.current)
	if HO:Disenchant(night, night.current) then
		self:Say({ { string.format("%s goes to %s to disenchant.", name, (nameOf(night.de))) } })
	end
	LT.winner = nil
	self:Refresh()
end

-- Who's in the group: { { guid, name } } (raid, else party and you).
-- v0.18.3: moved to LootNight (Loot night uses it too).
function LT.GroupMembers() return LN.GroupMembers() end

function LT:DisenchanterItems()
	local guild = SK.DBM:Guild()
	local list = HO.Disenchanters(LT.GroupMembers(), function(g) return guild and guild.profiles[g] end)
	local out = { { value = false, text = "Nobody yet: pick who disenchants" } }
	local have = false
	for _, d in ipairs(list) do
		if LT.night and d.guid == LT.night.de then have = true end
		out[#out + 1] = { value = d.guid, text = d.name .. (d.skill and (" (Enchanting " .. d.skill .. ")") or "") }
	end
	if LT.night and LT.night.de and not have then out[#out + 1] = { value = LT.night.de, text = (nameOf(LT.night.de)) } end
	return out
end

function LT:RuleTargetItems()
	local out = {}
	for _, t in ipairs(HO.TARGETS) do
		if t ~= "roll" then out[#out + 1] = { value = t, text = "To: " .. HO.TARGET_TEXT[t] } end
	end
	for _, m in ipairs(LT.GroupMembers()) do out[#out + 1] = { value = m.guid, text = "To: " .. m.name } end
	return out
end

function LT:AddRule()
	local id = LT.ParseItem(LT.ruleText)
	if not id then return self:Result(nil, "paste an item link or type an item ID") end
	if self:Result(HO:SetItemRule(id, LT.ruleTo or "me")) then self.ruleBox:SetText(""); LT.ruleText = nil end
	self:Refresh()
end

function LT:GiveSelected()
	local e = LT.giveSel
	if LT.night and e and not e.done then HO:Give(LT.night, e) end
	self:Refresh()
end

function LT:MarkGiven()
	local e = LT.giveSel
	if e then HO:MarkGiven(e) end
	self:Refresh()
end

function LT:CopyLoot()
	local store = R:Get()
	if not store then return end
	local st = R:State() or R.Replay(R.New())
	local rows = LT.HistoryRows(store, st, Compat.PlayerGUID(), "loot", LT.histQuery, function(g) return (nameOf(g)) end, itemName)
	SK.DebugWindow:ShowText("Loot history", LT.LootText(rows, function(g) return (nameOf(g)) end, itemName, function(id)
		local ev = R.Event(id)
		return ev and Board.EventName(ev) or nil
	end))
end

-- v0.18.10: sent like the roll lines (it was always typed in).
function LT:RemindRaid()
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local text = SK.ReserveReminder.RaidChatText(LT.noReserve or {})
	if text then self:Say({ { text } }) end
end

function LT:Reroll()
	if SK.LootMaster:Refuse() then return end -- v0.18.16 Loot off
	local night = LT.night
	if night and night.current then
		LT.OpenUnanswered(night)
		night.rolls[night.current] = {}
		if night.timer and night.timer.i == night.current then night.timer = nil end
	end
	SK.RollSync:Close()
	LT.winner = nil
	LT:Refresh()
end

-- v0.18.17: LT.endNight is the night End of night shows (tonight's or an
-- unsaved earlier one); the small loot window resets LT.night to tonight's.
function LT:SaveNight()
	if not LT.endNight then return end
	local e = self:Result(LN:SaveNight(LT.endNight.e))
	if e then LT.endMode, LT.pastID = false, nil; LT:Refresh() end
	SK:Fire("LOOT_BONUS_SAVED")
end

-- v0.18.17: End of night for one raid (the bonus reminder's button):
-- tonight's raid opens its End of night, an earlier one its own.
function LT:ShowSave(raidID)
	local ev = LN.Tonight(Board:Get(), Compat.Now())
	if ev and ev.id == raidID then
		LT.endMode, LT.giveMode, LT.pastID = true, false, nil
	else
		LT.pastID = raidID
	end
	self:Show("night")
	self:Refresh()
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
-- v0.18.0: the chosen winner's total in the accent (the top roll until an
-- officer picks someone else); other MS reserve rolls plain, the rest
-- quiet. Pure; tested.
function LT.TotalTone(r, winner)
	if winner and r.guid == winner then return "accent" end
	if not winner and r.first then return "accent" end
	return r.tier == 1 and "text" or "dim"
end

-- v0.18.0: the bonus a night as a figure on the right of the page's head.
function LT:HeadFigures()
	local st = R:State() or R.Replay(R.New())
	if not st.bonus then return nil end
	return { { figure = "+" .. st.bonus, caption = "Bonus a night, no cap" } }
end

-- v0.18.16: the Loot off button's words. Pure.
function LT.OffLabel(off) return off and "Loot on" or "Loot off" end

function LT:Description()
	if SK.LootMaster.Off() then
		return Theme.Paint("bad", "Loot is off on your game.") .. " Nothing is read, sent or traded; press Loot on to turn it back on."
	end
	if Board.OfficerView() then return "Reserves, bonus points and loot nights (officer tools on: /sr officer turns them off)" end
	return "Reserve items for a raid night. Every night you don't get one, it gains bonus points."
end

function LT.HistoryCell(fs, r, col)
	local e, k = r.e, col.key
	local faint = r.undone
	local function t(text, tone) fs:SetText(Theme.Paint(faint and "faint" or (tone or "text"), text)) end
	if k == "when" then return t(date("%d %b %H:%M", e.c), "dim") end
	if k == "kind" then return t(R.KIND_NAME[e.k] or e.k, (e.k == "a" or e.k == "m") and "spark" or nil) end
	if k == "by" then return fs:SetText(faint and Theme.Paint("faint", (nameOf(e.by))) or who(e.by)) end
	if k == "who" then
		if e.k == "n" then return t(Theme.Count(SK.Count(e.g), "person", "people"), "dim") end
		if e.g then return fs:SetText(faint and Theme.Paint("faint", (nameOf(e.g))) or who(e.g)) end
		return fs:SetText(Theme.DASH)
	end
	if k == "item" then
		local i = e.i or (e.k == "x" and nil)
		if e.k == "x" then
			local tgt = R:Get().ledger[e.x]
			return t(tgt and (R.KIND_NAME[tgt.k] or tgt.k) or "?", "dim")
		end
		return fs:SetText(i and (faint and Theme.Paint("faint", itemName(i)) or itemText(i)) or Theme.DASH)
	end
	if k == "d" then
		if e.k == "n" then return t("+" .. e.b .. " each", "good") end
		if e.k == "w" then return t("to 0") end
		if e.k == "a" then return t((e.d > 0 and "+" or "") .. e.d, e.d < 0 and "bad" or "good") end
		if e.k == "m" then return t(e.all and "all" or tostring(e.d)) end
		if e.k == "s" or e.k == "p" then return t(tostring(e.b or e.n)) end
		return fs:SetText(Theme.DASH)
	end
	if k == "why" then
		if e.k == "w" then return t(LT.WinHow(e) or (e.r or ""), "dim") end
		local text = e.r
		if e.k == "m" then text = "To " .. (nameOf(e.g2)) .. (e.r and (": " .. e.r) or "") end
		if e.k == "p" or e.k == "l" then text = (Board.Raid(e.raid) or {}).name or e.raid end
		return t(text or "", "dim")
	end
end

function LT:RefreshReserves(st, me, now)
	local board = Board:Get() or Board.New()
	-- v0.16.2: raids still "to be decided" have nothing to reserve yet.
	local up = Board.ReserveRaids(board, now)
	local valid = false
	for _, e in ipairs(up) do if e.id == LT.raidID then valid = true end end
	if not valid then
		local tonight = LN.Tonight(board, now)
		if tonight and #Board.Keys(tonight) == 0 then tonight = nil end
		LT.raidID = tonight and tonight.id or (up[1] and up[1].id) or nil
	end
	self.raidMenu:Refresh()
	local ev = LT.raidID and board.events[LT.raidID]
	local store = R:Get()
	local keys = ev and Board.Keys(ev) or {}
	local inst = LT.ResInst(keys, LT.resInst)
	self.instMenu:SetShown(#keys > 1)
	self.instMenu:Refresh()
	if not ev or not store then
		self.mineLine:SetText(Theme.Paint("dim",
			"No raids to reserve for yet. Reserves open once officers pick a raid's instances (Raids page)."))
		self.itemList:SetItems({})
		self.whoList:SetItems({})
		self.reserveBtn:SetDisabled(true)
		self.clearBtn:SetDisabled(true)
		self.resNote:SetText("")
		return
	end
	local limit = R.EventPicks(st, ev)
	-- v0.18.23: soft reserves off for this raid: the loot list stays to
	-- look at, nothing can be reserved (reserves made before are kept and
	-- count again if officers turn them back on).
	local off = Board.ReservesOff(ev)
	local mine = off and {} or R:MyPicks(ev.id)
	local lock = store.locks[ev.id]
	local locked = lock and not lock.x
	local picks = R.PicksOf(store, ev.id, R.EventLimits(st, ev), R.EventLootSet(st, ev))
	if off then
		self.mineLine:SetText(Theme.Paint("dim", Board.RESERVES_OFF_TEXT))
	elseif limit == 0 then
		-- v0.18.33: officers set 0 reserves for this raid's instances.
		self.mineLine:SetText(Theme.Paint("dim", LT.NO_PICKS_TEXT))
	else
		self.mineLine:SetText(string.format("Your %s (%d of %d): %s%s", limit == 1 and "reserve" or "reserves", #mine, limit,
			#mine > 0 and LT.PicksText(mine) or Theme.Paint("spark", "none yet"),
			Theme.Paint("dim", (me and R.PickBy(store, ev.id, me) and ("  ·  changed by " .. (nameOf(R.PickBy(store, ev.id, me))))
				or (locked and "  ·  locked by an officer" or "  ·  you can change it until an officer locks reserves")))))
	end
	local rows = {}
	local loot = R.EventLoot(st, ev)
	local kind = LT.ResKind()
	local inList = LT.InList(st)
	self.kindMenu:Refresh()
	for _, i in ipairs(loot) do
		if LT.MatchItem(i, LT.resQuery, R.ItemLook) and (kind == "all" or LT.KindOf(i) == kind)
			and (inst == "all" or inList(inst, i)) then
			local count = 0
			for _, r in ipairs(R.ReservedBy(picks, i)) do count = count + r.count end
			rows[#rows + 1] = { item = i, mine = me and R.PointsOf(st, me, i) or 0, count = count }
		end
	end
	table.sort(rows, LT.ByMyPoints)
	-- The chosen item is always one you can see (search or another raid
	-- can hide it), so "Reserve this" never reserves something off screen.
	local shown = false
	for _, r in ipairs(rows) do if r.item == LT.item then shown = true end end
	if not shown then LT.item = rows[1] and rows[1].item end
	self.itemList:SetEmptyText(#loot > 0 and "No items match your search or filter."
		or "No loot list for this raid yet. Officers add items, and drops are learned.")
	self.itemList:SetItems(rows)
	self.itemList:SetSelected(function(r) return r.item == LT.item end)
	local whoRows = {}
	for g, set in pairs(picks) do
		-- v0.18.29: everything they reserved (for the officer's menu), and
		-- the officer who changed it.
		local list = {}
		for i, n in pairs(set) do for _ = 1, n do list[#list + 1] = i end end
		table.sort(list)
		local by = R.PickBy(store, ev.id, g)
		-- v0.18.32: the same item twice is one row "×2".
		for i, n in pairs(set) do
			if n > 0 and (inst == "all" or inList(inst, i)) then
				whoRows[#whoRows + 1] = { guid = g, item = i, copies = n, points = R.PointsOf(st, g, i), name = (nameOf(g)),
					list = list, by = by }
			end
		end
	end
	-- The list sorts them by its chosen header (Name by default, v0.18.40).
	self.whoList:SetItems(whoRows)
	self.whoLabel:SetText(off and "WHO RESERVED WHAT  ·  SOFT RESERVES OFF"
		or LT.LimitText(R.EventLimits(st, ev), Board.Keys(ev))
		and ("WHO RESERVED WHAT  ·  " .. LT.LimitText(R.EventLimits(st, ev), Board.Keys(ev)):upper())
		or string.format("WHO RESERVED WHAT  ·  %d %s EACH", limit, limit == 1 and "RESERVE" or "RESERVES"))
	local canPick = not locked or Board.CanLead(me)
	-- v0.18.31: with one instance chosen, its own number of reserves.
	local instFull, instNote = false, nil
	if inst ~= "all" then
		local lim = R.EventLimits(st, ev)[inst] or 0
		local used = LT.UsedIn(mine, R.EventLootSet(st, ev), inst)
		instFull = used >= lim
		local raid = Board.Raid(inst)
		instNote = string.format("%s: %d of %d reserved.", raid and raid.short or inst, used, lim)
	end
	self.reserveBtn:SetDisabled(not (canPick and LT.item ~= nil and #mine < limit and not instFull))
	self.clearBtn:SetDisabled(not (canPick and #mine > 0))
	self.resNote:SetText((off or limit == 0) and "No reserves for this raid." or #mine >= limit and "To change, clear yours first."
		or instNote or "Pick the same item twice for double points (still one roll).")
end

function LT:RefreshPoints(st, me, officer)
	local s = SK.DB.settings
	local all = s.lootPoints == "all"
	for _, c in ipairs(self.ptsChips) do c:SetActive(c.value == (all and "all" or "mine")) end
	self.ptsSearch:SetShown(all)
	self.ptsNote:SetShown(not all)
	self.mineList:SetShown(not all)
	self.whyTitle:SetShown(not all)
	self.whyList:SetShown(not all)
	self.allList:SetShown(all)
	self.formFrame:SetShown(all and officer)
	if not all then
		local note = "  ·  points belong to this character and stay on each item until you win it"
		self.ptsNote:SetText(me and (who(me) .. Theme.Paint("dim", note)) or "")
		local rows = {}
		local store = R:Get()
		local ev = LN.Tonight(Board:Get(), Compat.Now())
		local tonight = {}
		for _, i in ipairs(ev and R:MyPicks(ev.id) or {}) do tonight[i] = true end
		for _, it in ipairs(me and R.ItemsOf(st, me) or {}) do
			rows[#rows + 1] = { item = it.item, points = it.points, note = tonight[it.item] and Theme.Paint("accent", "Tonight's reserve") or "" }
		end
		if store and not LT.whyItem then LT.whyItem = rows[1] and rows[1].item end
		self.mineList:SetItems(rows)
		self.mineList:SetSelected(function(r) return r.item == LT.whyItem end)
		local lines = me and LT.whyItem and st.lines[me] and st.lines[me][LT.whyItem] or {}
		local why = {}
		for n = #lines, 1, -1 do why[#why + 1] = lines[n] end
		self.whyTitle:SetText(LT.whyItem and (itemText(LT.whyItem) .. "  " .. pts(R.PointsOf(st, me, LT.whyItem))) or "")
		self.whyList:SetItems(why)
		return
	end
	self.allList:SetWidth(officer and (S.contentW - LT.FORM_W - SP.xl) or S.contentW)
	self.allList:SetItems(LT.AllPoints(st, LT.query, function(g) return (nameOf(g)) end, function(i) return R.ItemLook(i).name end))
	self.allList:SetSelected(function(r) return officer and r.guid == self.form.g and r.item == self.form.i end)
	if officer then
		local f = self.form
		local move = f.mode == "move"
		for _, c in ipairs(self.formChips) do c:SetActive(c.value == f.mode) end
		for _, w in ipairs({ self.fWho2, self.fWho2L, self.fItem2, self.fItem2L }) do w:SetShown(move) end
		self.fPointsL:SetText(move and "Points (empty = all of them)" or "Points (minus for a penalty)")
		for _, m in ipairs({ self.fWho, self.fItem, self.fWho2, self.fItem2 }) do m:Refresh() end
		local have = f.g and f.i and R.PointsOf(st, f.g, f.i)
		self.fNote:SetText(have and string.format("%s has %d on %s. It goes in the History with your name, and any officer can undo it.",
			(nameOf(f.g)), have, R.ItemLook(f.i).name or "it") or "Pick a character and an item (or click a row).")
	end
end

function LT:RefreshHistory(st, me)
	local filter = SK.DB.settings.lootHistory or "all"
	for _, c in ipairs(self.histChips) do c:SetActive(c.value == filter) end
	local store = R:Get()
	self.histList:SetItems(store and LT.HistoryRows(store, st, me, filter, LT.histQuery, function(g) return (nameOf(g)) end,
		itemName) or {})
	self.histNote:SetText("Every change, kept by everyone. " .. (Board.OfficerView() and "Right-click a change to undo it."
		or "Only officers and raid leaders can change points."))
end

function LT:RefreshNight(st, now)
	local board = Board:Get()
	local ev = LN.Tonight(board, now)
	-- v0.18.17: with no raid tonight, an earlier night whose bonus isn't
	-- saved yet (newest, or the one the reminder asked for) shows its End
	-- of night, so the bonus can still be saved.
	local past
	if not ev and Board.OfficerView() then
		local list = LN:UnsavedNights()
		local pick = list[1]
		for _, r in ipairs(list) do if r.ev.id == LT.pastID then pick = r end end
		if pick then ev, past = pick.ev, pick.night end
	end
	local night = past or (ev and LN:Night(ev.id, true))
	LT.night = night
	local store = R:Get()
	local endMode = (LT.endMode or past ~= nil) and night ~= nil
	LT.endNight = endMode and night or nil
	-- v0.18.10: Hand out belongs to the loot master tools (SK.LootMaster).
	local lmOn = SK.LootMaster.On()
	local giveMode = LT.giveMode and lmOn and night ~= nil and not endMode and not past
	for _, f in ipairs({ self.dropList, self.addBox, self.addBtn, self.checkHead, self.check, self.checkHover,
		self.remindBtn, self.curTitle, self.curSub, self.startBtn,
		self.postBtn, self.awardBtn, self.rerollBtn, self.rollList, self.rollNote, self.deBtn }) do
		f:SetShown(night ~= nil and not endMode and not giveMode)
	end
	for _, f in ipairs({ self.endList, self.endSum, self.saveBtn, self.endNote }) do f:SetShown(endMode) end
	self.giveView:SetShown(giveMode)
	self.lockBtn:SetShown(night ~= nil and not past)
	self.endBtn:SetShown(night ~= nil and not past)
	self.handBtn:SetShown(night ~= nil and lmOn and not past)
	if not night then
		self.nightLine:SetText("No raid tonight. A loot night starts with a raid on the Raids page, from 3 hours before its start.")
		return
	end
	local lock = store.locks[ev.id]
	if past then
		self.nightLine:SetText(string.format("%s %s (%s): the bonus isn't saved yet. Check the list, then save it.",
			Theme.Paint("spark", "Not saved"), Board.EventName(ev), date("%a %d %b, %H:%M", ev.at)))
	end
	local locked = lock and not lock.x
	-- v0.19.0: what happened to tonight's bonus (was: bench online/offline).
	local voluntary = Board.IsVoluntary(ev)
	local bonus = voluntary and "no bonus (voluntary)" or (night.saved or R.NightSaved(store, st, ev.id)) and "bonus added"
		or (SK.DB.bonusWaiting[ev.id] and now <= ev.at + SK.Attendance.ON_TIME) and "bonus due at the start"
		or Theme.Paint("spark", "no bonus yet")
	if not past then self.nightLine:SetText(string.format("%s %s (%s)  ·  %s%s", Theme.Paint("good", "Tonight"), Board.EventName(ev),
		Board.ShortWhen(ev.at, now), locked and ("locked " .. date("%H:%M", lock.u) .. "  ·  " .. bonus)
			or Theme.Paint("spark", "reserves open"),
		#night.kills > 0 and ("  ·  " .. Theme.Count(#night.kills, "kill")) or "")) end
	self.lockBtn:SetText(locked and "Unlock reserves" or "Lock reserves")
	-- v0.18.32: the bonus goes in at the lock.
	self.lockBtn.tooltip = locked
		and ("Unlocking lets raiders change their reserves again and takes tonight's +" .. st.bonus
			.. " back off. Locking again adds it for the reserves as they are then.")
		or voluntary and "Voluntary raids add no bonus. Points people already have still count tonight."
		or ("Locking adds tonight's +" .. st.bonus .. " to everyone with a reserve who signed up and was online at the start, "
			.. "invited or not. Locked before the start, it's added just after it. Tonight's rolls count it.")
	-- v0.18.7: while Hand out or End of night is open, its button says how
	-- to get back to Start (it read like a tab that stays on).
	self.endBtn:SetText(endMode and "Back to rolls" or "End of night")
	self.endBtn.active = endMode
	self.endBtn:Paint("rest")
	local owed = #HO.Owed(night)
	self.handBtn:SetText(giveMode and "Back to rolls" or owed > 0 and string.format("Hand out (%d)", owed) or "Hand out")
	self.handBtn.active = giveMode
	self.handBtn:Paint("rest")
	if giveMode then return self:RefreshGive(night) end
	local picks = R.PicksOf(store, ev.id, R.EventLimits(st, ev), R.EventLootSet(st, ev))
	if endMode then
		local rows, grants, kind = LN:NightRows(ev.id)
		table.sort(rows, function(a, b) return (nameOf(a.guid)) < (nameOf(b.guid)) end)
		self.endList:SetItems(rows)
		local n, won, none = 0, 0, 0
		for _, r in ipairs(rows) do
			if r.result == "won" then won = won + 1 elseif r.result == "nothing" then none = none + 1 end
		end
		for _ in pairs(grants) do n = n + 1 end
		-- v0.18.17: saved by another officer counts too.
		local saved = night.saved or R.NightSaved(store, st, ev.id)
		self.endSum:SetText(saved and Theme.Paint("good", locked and "Added at the lock. " or "Saved. ") .. "The bonus is in the History."
			or kind == "voluntary" and "Voluntary raids add no bonus."
			or kind == "wait" and "The start hasn't been checked yet: nobody gets the bonus until then."
			or string.format("Check the bonus before saving: %s  ·  %d won their reserve  ·  %d get nothing",
				Theme.Paint("good", n .. " get +" .. st.bonus), won, none))
		self.saveBtn:SetDisabled(saved ~= nil or n == 0)
		self.endNote:SetText(saved and "To take someone's bonus off: Points → Everyone → Change points."
			or kind == "none" and Theme.Paint("spark",
				"No attendance for this raid on your game: this is who was in the raid, or online on the bench.")
			or "Click someone to leave them out. Penalties: Points → Everyone → Change points.")
		return
	end
	-- Drops
	local drops, seen = {}, {}
	for _, d in ipairs(night.drops) do
		if not seen[d.i] then
			seen[d.i] = true
			local c = 0
			for _, r in ipairs(R.ReservedBy(picks, d.i)) do c = c + r.count end
			drops[#drops + 1] = { item = d.i, count = c }
		end
	end
	self.dropList:SetItems(drops)
	self.dropList:SetSelected(function(r) return r.item == night.current end)
	-- Raid check
	local inRaid = {}
	for _, m in ipairs(LN.GroupMembers()) do if m.guid then inRaid[m.guid] = true end end
	local missing, noReserve = R.RaidCheck(picks, inRaid)
	LT.noReserve = {}
	for _, g in ipairs(noReserve) do LT.noReserve[#LT.noReserve + 1] = (nameOf(g)) end
	self.remindBtn:SetDisabled(#noReserve == 0)
	-- v0.18.7: as many names as fit on one line, then "+N" (all on hover).
	local room = self.check:GetWidth()
	local function names(list)
		local all = {}
		for _, g in ipairs(list) do all[#all + 1] = nameOf(g) or "?" end
		return LT.FitNames(all, room, function(text)
			self.checkProbe:SetText(text)
			return W.TextWidth(self.checkProbe)
		end), all
	end
	local missText, missAll = names(missing)
	local noText, noAll = names(noReserve)
	local noWin = LT.NoRollWindow(LN.GroupMembers(), function(g)
		local m = SK.Identity:Member(g)
		local guild = SK.DBM:Guild()
		local p = guild and guild.profiles[g]
		return (m and m.addon) or (p and p.addon) or nil
	end, Compat.PlayerGUID())
	local winNames, winAll = {}, {}
	for _, x in ipairs(noWin) do
		winNames[#winNames + 1] = x.guid
		winAll[#winAll + 1] = (nameOf(x.guid) or x.name or "?") .. " (" .. x.why .. ")"
	end
	local winText = names(winNames)
	LT.checkFull = { { "Reserved, not in the raid", missAll }, { "In the raid, no reserve", noAll },
		{ "No roll pop-up: needs Short Royalty " .. LT.ROLL_WINDOW_FROM .. " or newer (they /roll by hand)", winAll } }
	self.check:SetText(Theme.Paint(#missing > 0 and "spark" or "dim", "Reserved, not in the raid:") .. "\n" ..
		missText .. "\n" .. Theme.Paint("dim", "In the raid, no reserve:") .. "\n" .. noText .. "\n" ..
		Theme.Paint(#noWin > 0 and "spark" or "dim", "No roll pop-up (old or no addon):") .. "\n" .. winText)
	-- Current item
	local cur = night.current
	local left = LN.TimeLeft(night, now)
	local queued = LT.chatQueue and #LT.chatQueue or 0
	self.startBtn:SetDisabled(cur == nil)
	self.deBtn:SetDisabled(cur == nil)
	self.startBtn:SetText(LT.StartLabel(left, LT.RollDone(night), LN.Unanswered(night)))
	self.postBtn:SetDisabled(cur == nil and queued == 0)
	self.postBtn:SetText(queued > 0 and string.format("Next chat line (%d)", queued) or "Post results")
	self.rerollBtn:SetDisabled(cur == nil)
	if not cur then
		self.curTitle:SetText("")
		self.curSub:SetText("")
		self.rollList:SetItems({})
		LT.rankRows = {}
		self.awardBtn:SetDisabled(true)
		self.awardBtn:SetText("Award")
		self.rollNote:SetText("")
		return
	end
	local rs = self:RollState(st, now, night, picks)
	local reservers, rows, ignored = rs.reservers, rs.rows, rs.ignored
	self.curTitle:SetText(itemText(cur))
	-- v0.18.7: one short line (the rules ran into the buttons below);
	-- the order is in the roll list's empty text and Start's tooltip.
	self.curSub:SetText(#reservers == 0 and "Nobody reserved it" or string.format("Reserved by %d", #reservers))
	local shown = {}
	for _, r in ipairs(rows) do shown[#shown + 1] = r end
	for _, x in ipairs(ignored) do
		if x.guid then x.extra = true; shown[#shown + 1] = x end
	end
	self.rollList:SetItems(shown)
	self.rollList:SetSelected(function(r) return not r.extra and r.guid == LT.winner end)
	self.awardBtn:SetDisabled(LT.winner == nil)
	self.awardBtn:SetText(LT.winner and ("Award to " .. (nameOf(LT.winner))) or "Award")
	local waiting, timeUp = rs.waiting, rs.timeUp
	self.rollNote:SetText(rs.open and Theme.Paint("good", LT.OPEN_NOTE) or
		(timeUp and Theme.Paint("good", "Time's up: results posted; Award, or Start to roll again.  ") or "") ..
		(#waiting > 0 and ("Waiting for: " .. table.concat(waiting, ", ")) or
		"/roll = MS, /roll 99 = OS. Points count on MS rolls. A second roll doesn't count."))
end

-- v0.18.12: tonight's roll-out for the Loot night page and the small loot
-- window: { ev, night, picks, cur, left, reservers, rows, ignored, waiting,
-- timeUp }. Sets LT.night, LT.rankRows and (the top roll) LT.winner, which
-- Start, Award and Post results use. night/picks: already read (the page).
function LT:RollState(st, now, night, picks)
	local out = {}
	if not night then
		local ev = LN.Tonight(Board:Get(), now)
		night = ev and LN:Night(ev.id, true)
		LT.night = night
		if not night then return out end
		picks = R.PicksOf(R:Get(), ev.id, R.EventLimits(st, ev), R.EventLootSet(st, ev))
		out.ev = ev
	end
	out.night, out.picks = night, picks
	local cur = night.current
	out.cur, out.left = cur, LN.TimeLeft(night, now)
	if not cur then
		LT.rankRows = {}
		out.rows, out.ignored, out.reservers, out.waiting = {}, {}, {}, {}
		return out
	end
	local rows, ignored = R.Rank(cur, night.rolls[cur] or {}, picks, st)
	LT.rankRows = rows
	if rows[1] then rows[1].first = not rows[1].tie end
	if not LT.winner and rows[1] and not rows[1].tie then LT.winner = rows[1].guid end
	out.rows, out.ignored = rows, ignored
	out.reservers = self:Reservers(night, cur)
	local waiting, rolled = {}, {}
	for _, r in ipairs(rows) do rolled[r.guid] = true end
	local t = night.timer
	local running = t and t.i == cur
	-- v0.19.12: while a roll is for the reservers, the ones it's for.
	for _, r in ipairs(out.reservers) do
		if not rolled[r.guid] and (not running or t.only and t.only[r.guid]) then waiting[#waiting + 1] = r.name end
	end
	out.waiting, out.open = waiting, LN.Unanswered(night)
	out.timeUp = t and t.i == cur and t.stopped or false
	return out
end

-- v0.17.0 Hand out view.
function LT:RefreshGive(night)
	self.deMenu:Refresh()
	self.rulesSwitch:Refresh()
	local rules = HO.Rules()
	self.lowMenu:Refresh()
	self.highMenu:Refresh()
	self.lowMenu:SetDisabled(not rules.on)
	self.highMenu:SetDisabled(not rules.on)
	local rows = {}
	for id, t in pairs(rules.items) do rows[#rows + 1] = { item = id, target = t } end
	table.sort(rows, function(a, b) return itemName(a.item):lower() < itemName(b.item):lower() end)
	self.ruleList:SetItems(rows)
	self.ruleTarget:Refresh()
	local ml = Compat.MasterLoot()
	local master = HO.Mode(ml) == "master"
	local owed = HO.Owed(night)
	self.giveTitle:SetText(#owed > 0 and string.format("%d to hand out", #owed) or "Nothing to hand out")
	self.giveSub:SetText(master and (Theme.Paint("good", "Master loot: you") .. "  ·  Give hands it over from the open loot window")
		or ("Loot method: " .. tostring(ml.method or "none") .. "  ·  Trade: open a trade with them and their items go in; " ..
			"you press Trade"))
	if LT.giveSel and (LT.giveSel.done or not night.give) then LT.giveSel = nil end
	if not LT.giveSel then LT.giveSel = owed[1] end
	self.giveList:SetItems(LT.GiveRows(night))
	self.giveList:SetSelected(function(r) return r == LT.giveSel end)
	self.giveGo:SetDisabled(LT.giveSel == nil)
	self.giveMark:SetDisabled(LT.giveSel == nil)
	self.giveGo:SetText(LT.giveSel and (master and Compat.LootSlotOf(LT.giveSel.i) and "Give" or "Trade") or "Give")
	self.giveNote:SetText(HO.last or (night.de and "" or Theme.Paint("spark", "No disenchanter yet: pick one on the left. ")) ..
		"A trade with someone on this list puts their items in. Loot rules only work with master loot.")
end

-- v0.18.12: the small loot window (UI/LootWindow.lua).
function LT:WindowShown()
	local f = SK.LootWindow and SK.LootWindow.frame
	return f ~= nil and f:IsShown() and true or false
end

function LT:RefreshWindow()
	if self:WindowShown() then SK.LootWindow:Refresh() end
end

function LT:Refresh()
	if not self.page then return self:RefreshWindow() end
	if SK.MainFrame.current == "loot" then SK.MainFrame:UpdateHeader() end -- v0.18.0: the bonus figure
	self.offBtn:SetText(LT.OffLabel(SK.LootMaster.Off()))
	local officer = Board.OfficerView()
	for _, t in ipairs(self.views.tabs) do t:SetShown(not LT.OFFICER_VIEWS[t.key] or officer) end
	local view = LT.View(officer)
	self.views:SetActive(view)
	self.resPage:SetShown(view == "reserves")
	self.ptsPage:SetShown(view == "points")
	self.histPage:SetShown(view == "history")
	self.nightPage:SetShown(view == "night")
	self.rulesPage:SetShown(view == "rules")
	local st = R:State() or R.Replay(R.New())
	local me, now = Compat.PlayerGUID(), Compat.Now()
	if view == "reserves" then self:RefreshReserves(st, me, now)
	elseif view == "points" then self:RefreshPoints(st, me, officer)
	elseif view == "history" then self:RefreshHistory(st, me)
	elseif view == "night" then self:RefreshNight(st, now)
	else
		self.picksCard:Refresh()
		self.pointsCard:Refresh()
		self.rollCard:Refresh()
		self.lootRaidMenu:Refresh()
	end
	self:RefreshWindow()
end

-- v0.16.0: the Reserves page on one raid (the Raids page's Reserve loot).
function LT:ShowRaid(id)
	LT.raidID = id
	self:Show("reserves")
end

-- Open on a tab (the reminder box's Reserve button, Alt-click on an item,
-- the Raids page's Reserve loot button). v0.18.5: Open, not Select: Select
-- only switches pages, so from outside the window (the reminder box, with
-- the window closed) the button did nothing you could see.
function LT:Show(view)
	if view then SK.DB.settings.lootView = view end
	SK.MainFrame:Open("loot")
end

-- v0.15.0: a wider window (Theme.SetWidth) gives the room to these columns.
Theme.OnWidth(function()
	local extra = S.contentW - Theme.BASE_CONTENT_W
	local left = math.floor(extra / 3)
	LT.LEFT_W = 330 + left
	LT.RIGHT_W = S.contentW - LT.LEFT_W - SP.xl
	LT.NIGHT_LEFT_W = 270 + left
	LT.NIGHT_RIGHT_W = S.contentW - LT.NIGHT_LEFT_W - SP.xl
	Theme.Grow(LT.ITEM_COLUMNS, "item", left)
	Theme.Grow(LT.WHO_COLUMNS, "item", extra - left)
	Theme.Grow(LT.WHY_COLUMNS, "what", extra)
	Theme.Grow(LT.ALL_COLUMNS, "item", extra)
	local half = math.floor(extra / 2)
	Theme.Grow(LT.HISTORY_COLUMNS, { item = half, why = extra - half })
	Theme.Grow(LT.DROP_COLUMNS, "item", left)
	Theme.Grow(LT.ROLL_COLUMNS, "name", extra - left)
	Theme.Grow(LT.RULE_COLUMNS, "item", left)
	Theme.Grow(LT.GIVE_COLUMNS, "item", extra - left)
	Theme.Grow(LT.END_COLUMNS, { items = half, why = extra - half })
end)

SK.MainFrame:AddTab("loot", "Loot", LT, { group = "guild", icon = Theme.TEX.loot })

-- v0.17.0: an officer Alt-clicked an item (Core/LootNight.lua AltClick).
-- v0.18.7 (7 Dec, an officer's screenshot: "The start isn't there?"): the
-- page was still on Hand out, which hides Start; an item picked to roll for
-- always shows the roll view.
-- v0.18.12 (owner: "a small window that's movable and usable in-game"):
-- the small loot window, not the main window.
SK:On("LOOTNIGHT_SHOW", function()
	LT.giveMode, LT.endMode = false, false
	SK.LootWindow:Open()
	LT:Refresh()
end)
SK:On("LOOTNIGHT_TIMEUP", function(itemID) LT:TimeUp(itemID) end)
SK:On("LOOT_SWITCHED", function() LT:Refresh() end)
