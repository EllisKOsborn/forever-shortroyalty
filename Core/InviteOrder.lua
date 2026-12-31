-- The invitation order (v0.19.0; the officers' document, 22 Dec 2026).
-- Who gets a spot, in this order:
--   1. Raid composition: tanks, healers, DPS and one of each class first.
--      Several groups (v0.19.5): the first 10 in the list make a whole
--      group with one of each class, the first 20 two of each, and so on.
--   2. Guild rank (Officer, Raider, Trial Raider, Member), but only for
--      sign-ups made at least 72 hours before the start.
--   3. Who signed up first. Later sign-ups go by time alone, after the
--      early ones.
-- Tentative comes after everyone signed up.
--
-- One order for the officers' list on the Raids page, Auto-fill and the
-- reasons on hover. All pure; tests/v0190_invite_order_spec.lua.
--
-- Rows are RaidBoard.LineUp's. Build gives each one
--   r.invite = { n = number (nil: not coming), picked, spot = "TANK" |
--     "OFFTANK" | "HEALER" | "DPS", late, need, only, reason,
--     upto = 10 | 20 … (several groups: the part of the list they're needed
--     in), offMark = an officer marked Tank: Off in the planner }
local _, SK = ...

local IO = SK:NewModule("InviteOrder")

IO.EARLY = 72 * 3600
-- Every class counts for "one of each". v0.19.17: Shamans were left out as a
-- Horde class, but the guild has them.
IO.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "MAGE", "WARLOCK", "DRUID", "SHAMAN" }
IO.CLASS_NAME = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", MAGE = "Mage",
	WARLOCK = "Warlock", DRUID = "Druid", SHAMAN = "Shaman" }
IO.TIER_NAME = { [0] = "Officer", "Raider", "Trial Raider", "Member" }
IO.SPOTS = { "TANK", "OFFTANK", "HEALER", "DPS" }
IO.SPOT_NAME = { TANK = "tank", OFFTANK = "DPS who can tank", HEALER = "healer", DPS = "DPS" }

-- Per raid size, from the document. OFFTANK = a DPS main with a tank off
-- spec. each = how many of every class; classes = more of some; dps = DPS
-- of a class (v0.19.8: a DPS Priest in every raid, per group). 40 isn't in
-- the document: tanks and healers as before.
IO.COMP = {
	[10] = { TANK = 1, OFFTANK = 1, HEALER = 2, each = 1, dps = { PRIEST = 1 } },
	[20] = { TANK = 2, OFFTANK = 0, HEALER = 4, each = 1, classes = { PALADIN = 2 }, dps = { DRUID = 1, PRIEST = 1 } },
	[40] = { TANK = 4, OFFTANK = 0, HEALER = 10, dps = { PRIEST = 1 } },
}

-- What `runs` groups of an instance need; nil while it's to be decided.
function IO.Needs(key, runs)
	local raid = key and SK.RaidBoard.Raid(key)
	if not raid then return nil end
	runs = runs or 1
	local size = raid.size or 40
	local c = IO.COMP[size] or { TANK = math.max(1, math.floor(size / 10)), OFFTANK = 0, HEALER = math.ceil(size / 4) }
	local out = { size = size * runs, spots = {}, classes = {}, dps = {} }
	for _, s in ipairs({ "TANK", "OFFTANK", "HEALER" }) do out.spots[s] = c[s] * runs end
	out.spots.DPS = (size - c.TANK - c.OFFTANK - c.HEALER) * runs
	for _, cls in ipairs(c.each and IO.CLASSES or {}) do
		out.classes[cls] = (c.classes and c.classes[cls] or c.each) * runs
	end
	for cls, k in pairs(c.dps or {}) do out.dps[cls] = k * runs end
	-- v0.19.5: what the first 1, 2 … groups need together; the last is out.
	if runs > 1 then
		out.stages = {}
		for i = 1, runs - 1 do
			out.stages[i] = IO.Needs(key, i)
			out.stages[i].stages = nil
		end
		out.stages[runs] = out
	end
	return out
end

-- v0.19.4: the same in words, so the page can say whose rules it follows.
function IO.NeedsText(key, runs)
	local raid, n = key and SK.RaidBoard.Raid(key), IO.Needs(key, 1)
	if not n then return "" end
	local parts = {}
	for _, s in ipairs(IO.SPOTS) do
		local k = n.spots[s]
		if k > 0 then parts[#parts + 1] = k .. " " .. IO.SPOT_NAME[s] .. ((k > 1 and (s == "TANK" or s == "HEALER")) and "s" or "") end
	end
	local function join(t) return #t > 1 and (table.concat(t, ", ", 1, #t - 1) .. " and " .. t[#t]) or t[1] or "" end
	local classes = {}
	if next(n.classes) then classes[1] = "one of every class" end
	for _, c in ipairs(IO.CLASSES) do
		if (n.classes[c] or 0) > 1 then classes[#classes + 1] = n.classes[c] .. " " .. IO.CLASS_NAME[c] .. "s" end
	end
	for _, c in ipairs(IO.CLASSES) do if n.dps[c] then classes[#classes + 1] = "a DPS " .. IO.CLASS_NAME[c] end end
	return raid.name .. ", " .. ((runs or 1) > 1 and (runs .. " groups of " .. n.size .. ". Each needs ") or (n.size .. " players: ")) ..
		join(parts) .. (#classes > 0 and (", with " .. join(classes)) or "") .. "." ..
		((runs or 1) > 1 and (" The first " .. n.size .. " in the list make a whole group.") or "")
end

function IO.Tier(r) return r.lead and 0 or r.rankTier or 3 end
function IO.IsLate(r, at) return not (r.signedAt and at and r.signedAt <= at - IO.EARLY) end

-- Rank and time (rules 2 and 3), with a fixed end so every game agrees.
function IO.Before(a, b, at)
	local la, lb = IO.IsLate(a, at), IO.IsLate(b, at)
	if la ~= lb then return lb end
	if not la and IO.Tier(a) ~= IO.Tier(b) then return IO.Tier(a) < IO.Tier(b) end
	local sa, sb = a.signedAt or math.huge, b.signedAt or math.huge
	if sa ~= sb then return sa < sb end
	local na, nb = tostring(a.name):lower(), tostring(b.name):lower()
	if na ~= nb then return na < nb end
	return tostring(a.guid) < tostring(b.guid)
end

-- { TANK | HEALER | DPS = 1 main, 2 backup }. The officers' marks in the
-- roster planner; with no main marked, the role they signed up as. With a
-- main marked, signing up as Tank doesn't make someone a tank: officers mark
-- that (Tank: Off), v0.19.7.
local function rolesOf(r, plan)
	local p = plan and plan[r.guid]
	local out, main = {}, false
	for role, v in pairs(p and p.tiers or {}) do
		out[role] = v == "m" and 1 or 2
		main = main or v == "m"
	end
	local signed = r.role or "DPS"
	if not main then out[signed] = 1 elseif not out[signed] and signed ~= "TANK" then out[signed] = 2 end
	return out, signed
end

-- { { spot, tier } … } this player could take, best first. A DPS main who
-- can tank is a first choice for OFFTANK; any other tank a second.
local function spotsOf(r, plan)
	local roles, signed = rolesOf(r, plan)
	local out = {}
	local function add(spot, tier, rank) out[#out + 1] = { spot = spot, tier = tier, rank = rank } end
	if roles.TANK then
		local off = roles.DPS == 1 and roles.TANK == 2
		add("OFFTANK", off and 1 or 2, 1)
		add("TANK", roles.TANK, signed == "TANK" and 1 or 2)
	end
	if roles.HEALER then add("HEALER", roles.HEALER, signed == "HEALER" and 1 or 2) end
	if roles.DPS then add("DPS", roles.DPS, signed == "DPS" and 2 or 3) end
	table.sort(out, function(a, b)
		if a.tier ~= b.tier then return a.tier < b.tier end
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.spot < b.spot
	end)
	return out
end

-- rows: everyone on the raid. needs: IO.Needs (nil = only rank and time).
-- plan: { [guid] = { tiers = { TANK = "m" | "b" … } } } from the planner.
-- seeds: rows already In; they keep a spot and aren't in the list.
-- Returns { list, picked = how many, full, missing = { text … },
-- spots = { [guid] = spot } }.
function IO.Build(rows, needs, at, plan, seeds)
	-- What's still needed: a stage's needs less everything used so far.
	-- One stage per group (v0.19.5), each including the ones before it.
	local stages = needs and (needs.stages or { needs }) or {}
	local open, class, dps, free, upto = {}, {}, {}, 0, nil
	local used = { spots = {}, classes = {}, dps = {}, n = 0 }
	local function setStage(i)
		local st = stages[i]
		if not st then return end
		open, class, dps = {}, {}, {}
		for k, v in pairs(st.spots) do open[k] = math.max(0, v - (used.spots[k] or 0)) end
		for k, v in pairs(st.classes) do class[k] = math.max(0, v - (used.classes[k] or 0)) end
		for k, v in pairs(st.dps) do dps[k] = math.max(0, v - (used.dps[k] or 0)) end
		free = st.size - used.n
		upto = #stages > 1 and st.size or nil
	end
	setStage(#stages) -- players already In may use any group's spots
	local function use(t, k) t[k] = (t[k] or 0) + 1 end
	local spots, taken = {}, {}
	local fits = {}
	local function before(a, b) return IO.Before(a, b, at) end
	-- The best spot still open for a player (nil: none).
	local function bestSpot(r)
		for _, s in ipairs(fits[r]) do if (open[s.spot] or 0) > 0 then return s.spot, s.tier end end
	end
	local function take(r, spot)
		free = free - 1
		used.n = used.n + 1
		local c = r.class or ""
		use(used.classes, c)
		if spot then
			open[spot] = open[spot] - 1
			use(used.spots, spot)
			if spot == "DPS" then use(used.dps, c) end
		end
		if (class[c] or 0) > 0 then class[c] = class[c] - 1 end
		if spot == "DPS" and (dps[c] or 0) > 0 then dps[c] = dps[c] - 1 end
		spots[r.guid] = spot or r.role or "DPS"
		taken[r.player or r.guid] = r.name
	end
	for _, r in ipairs(seeds or {}) do
		fits[r] = spotsOf(r, plan)
		take(r, bestSpot(r))
	end

	local signed, maybe, out = {}, {}, {}
	for _, r in ipairs(rows) do
		r.invite = { picked = false, late = IO.IsLate(r, at) }
		fits[r] = spotsOf(r, plan)
		if (r.status ~= "y" and r.status ~= "t") or r.away then
			if r.away then r.invite.reason = "Marked away that day" end
			out[#out + 1] = r
		else
			local pool = r.status == "y" and signed or maybe
			pool[#pool + 1] = r
		end
	end
	table.sort(signed, before)
	table.sort(maybe, before)

	-- Everything the raid can still need, in a fixed order for ties.
	local kinds = {}
	for _, s in ipairs({ "TANK", "OFFTANK", "HEALER" }) do kinds[#kinds + 1] = { spot = s } end
	for _, c in ipairs(IO.CLASSES) do kinds[#kinds + 1] = { dps = c } end
	for _, c in ipairs(IO.CLASSES) do kinds[#kinds + 1] = { class = c } end
	local function left(k) return k.spot and open[k.spot] or k.dps and dps[k.dps] or k.class and class[k.class] or 0 end
	-- Would r fill this need? Returns the spot they'd take and its tier.
	local function fills(r, k)
		if k.spot or k.dps then
			local spot = k.spot or "DPS"
			if k.dps and r.class ~= k.dps or (open[spot] or 0) <= 0 then return nil end
			for _, s in ipairs(fits[r]) do if s.spot == spot then return spot, s.tier end end
			return nil
		end
		if r.class == k.class then return bestSpot(r) end
	end
	-- How many of the other classes still needed can only come as DPS, so
	-- hybrids don't use up the last DPS spots.
	local function onlyAsDps(pool, except)
		local total = 0
		for _, c in ipairs(IO.CLASSES) do
			if c ~= except and (class[c] or 0) > 0 then
				local all, other = 0, 0
				for _, r in ipairs(pool) do
					if r.class == c and not taken[r.player or r.guid] then
						local spot, tier = bestSpot(r)
						if spot then all = all + 1 end
						if spot and spot ~= "DPS" and tier == 1 then other = other + 1 end
					end
				end
				total = total + math.max(0, math.min(class[c], all) - other)
			end
		end
		return total
	end

	-- v0.19.8: the most class needs the open spots and `pool` can still meet
	-- (a small maximum matching: class -> player -> spot).
	local function coverage(pool)
		local byClass, there, count = {}, {}, {}
		for s in pairs(open) do there[s], count[s] = {}, 0 end
		for _, r in ipairs(pool) do
			if (class[r.class or ""] or 0) > 0 and not taken[r.player or r.guid] then
				byClass[r.class] = byClass[r.class] or {}
				byClass[r.class][#byClass[r.class] + 1] = r
			end
		end
		local seen, busy = nil, {}
		-- Room in a spot: a free one, or someone there moves (or a player of
		-- the same class plays another spot in their place).
		local function room(s)
			seen[s] = true
			if count[s] < open[s] then return true end
			for o in pairs(there[s]) do
				for _, q in ipairs(byClass[o.class]) do
					if q == o or not busy[q] then
						busy[q] = true
						for _, f in ipairs(fits[q]) do
							if (open[f.spot] or 0) > 0 and not seen[f.spot] and room(f.spot) then
								there[s][o], there[f.spot][q] = nil, true
								count[s], count[f.spot] = count[s] - 1, count[f.spot] + 1
								if q ~= o then busy[o] = nil end
								return true
							end
						end
						if q ~= o then busy[q] = nil end
					end
				end
			end
			return false
		end
		local n = 0
		for _, c in ipairs(IO.CLASSES) do
			for _ = 1, byClass[c] and class[c] or 0 do
				seen = {}
				local found = false
				for _, q in ipairs(byClass[c]) do
					if not found and not busy[q] then
						busy[q] = true
						for _, f in ipairs(fits[q]) do
							if not found and (open[f.spot] or 0) > 0 and not seen[f.spot] and room(f.spot) then
								there[f.spot][q], count[f.spot], found = true, count[f.spot] + 1, true
							end
						end
						if not found then busy[q] = nil end
					end
				end
				if not found then break end
				n = n + 1
			end
		end
		return math.min(n, free)
	end
	-- Would giving r this spot cost the raid a class it could have had?
	local function costsClass(pool, r, spot, now)
		local c, p = r.class or "", r.player or r.guid
		local gain = (class[c] or 0) > 0 and 1 or 0
		open[spot], free, taken[p] = open[spot] - 1, free - 1, r.name
		if gain > 0 then class[c] = class[c] - 1 end
		local after = coverage(pool)
		open[spot], free, taken[p] = open[spot] + 1, free + 1, nil
		if gain > 0 then class[c] = class[c] + 1 end
		return after + gain < now
	end

	-- Is r needed to tank or heal (too few others for the open spots)?
	local function neededElsewhere(pool, r)
		for _, s in ipairs(fits[r]) do
			if s.spot ~= "DPS" and (open[s.spot] or 0) > 0 then
				local others = 0
				for _, q in ipairs(pool) do
					if q ~= r and not taken[q.player or q.guid] then
						for _, f in ipairs(fits[q]) do if f.spot == s.spot then others = others + 1 end end
					end
				end
				if others < open[s.spot] then return true end
			end
		end
		return false
	end

	local count = 0
	-- One stage: who's picked for it, those the raid needs first.
	local function pickStage(pool)
		local filled = {}
		local function candidates(k)
			local cands, first = {}, nil
			for i, r in ipairs(pool) do
				if not taken[r.player or r.guid] then
					local spot, tier = fills(r, k)
					if spot then
						cands[#cands + 1] = { r = r, spot = spot, tier = tier }
						first = first or i
					end
				end
			end
			return cands, first
		end
		-- Rule 1: a DPS of a class first (mains, and only if it doesn't cost
		-- another class, a tank or a healer), then the need that's hardest to
		-- fill.
		while free > 0 do
			local cover = coverage(pool)
			local best, hard, got, backup
			for _, k in ipairs(kinds) do
				if not got and left(k) > 0 then
					local cands, first = candidates(k)
					if k.dps then
						for _, c in ipairs(cands) do
							if not got and not costsClass(pool, c.r, c.spot, cover) then
								if c.tier == 1 and not neededElsewhere(pool, c.r) then
									got, best = c, { kind = k }
								elseif not backup or c.tier < backup.got.tier then
									backup = { kind = k, got = c }
								end
							end
						end
					else
						-- Equally hard: the one whose first candidate comes first.
						local spare = #cands - left(k)
						if first and (not hard or spare < hard or (spare == hard and first < best.first)) then
							best, hard = { kind = k, cands = cands, first = first }, spare
						end
					end
				end
			end
			-- The others once nobody else is needed.
			if not best and backup then best, got = backup, backup.got end
			if not best then break end
			local k = best.kind
			if not got then
				-- Someone who doesn't cost a class, then not a DPS spot others
				-- need, then main spec, then rank and time (the pool's order).
				local reserve = k.class and onlyAsDps(pool, k.class) or 0
				for i, c in ipairs(best.cands) do
					c.i = i
					c.spare = k.class and c.spot == "DPS" and open.DPS - 1 < reserve and 1 or 0
				end
				table.sort(best.cands, function(x, y)
					if x.spare ~= y.spare then return x.spare < y.spare end
					if x.tier ~= y.tier then return x.tier < y.tier end
					return x.i < y.i
				end)
				for _, c in ipairs(best.cands) do
					if not costsClass(pool, c.r, c.spot, cover) then got = c break end
				end
				got = got or best.cands[1]
			end
			take(got.r, got.spot)
			local inv = got.r.invite
			inv.picked, inv.spot, inv.need, inv.upto = true, got.spot, k, upto
			filled[#filled + 1] = got.r
		end
		table.sort(filled, before)
		-- Then the DPS spots left: mains, then backups.
		local rest = {}
		for tier = 1, 2 do
			for _, r in ipairs(pool) do
				if free > 0 and (open.DPS or 0) > 0 and not taken[r.player or r.guid] then
					for _, s in ipairs(fits[r]) do
						if s.spot == "DPS" and s.tier == tier then
							take(r, "DPS")
							r.invite.picked, r.invite.spot = true, "DPS"
							rest[#rest + 1] = r
							break
						end
					end
				end
			end
		end
		table.sort(rest, before)
		for _, r in ipairs(rest) do filled[#filled + 1] = r end
		return filled
	end
	local function pick(pool)
		local list = {}
		for i = 1, #stages do
			setStage(i)
			for _, r in ipairs(pickStage(pool)) do list[#list + 1] = r end
		end
		for _, r in ipairs(pool) do if not r.invite.picked then list[#list + 1] = r end end
		return list
	end

	local list = pick(signed)
	for _, r in ipairs(pick(maybe)) do list[#list + 1] = r end
	-- Is someone the only one of their class, or the only one for a spot?
	local perClass, perSpot = {}, {}
	for _, r in ipairs(list) do
		perClass[r.class or ""] = (perClass[r.class or ""] or 0) + 1
		for _, s in ipairs(fits[r]) do perSpot[s.spot] = (perSpot[s.spot] or 0) + 1 end
	end
	local full = needs ~= nil and free <= 0
	for i, r in ipairs(list) do
		local v = r.invite
		v.n = i
		if v.picked then
			count = count + 1
			local k = v.need
			if k and (k.spot or k.class) then v.only = (k.class and perClass[k.class] or perSpot[k.spot or ""]) == 1 end
			v.signedAs = r.role
			local p = plan and plan[r.guid]
			v.offMark = v.spot == "OFFTANK" and p and p.tiers and p.tiers.TANK == "b" or nil
		elseif needs then
			local as = taken[r.player or r.guid]
			v.reason = as and ("Already in as " .. as) or full and "Raid full"
				or ("No " .. (SK.Data.ROLE_NAMES[r.role or "DPS"] or "DPS"):gsub("^[TH]", string.lower) .. " spot left")
		end
	end
	for _, r in ipairs(out) do list[#list + 1] = r end

	local missing = {}
	if needs and not full then
		for _, s in ipairs(IO.SPOTS) do
			local k = open[s]
			if k > 0 then
				missing[#missing + 1] = k .. " " .. IO.SPOT_NAME[s] .. ((k > 1 and (s == "TANK" or s == "HEALER")) and "s" or "")
			end
		end
	end
	if needs then
		for _, c in ipairs(IO.CLASSES) do
			local k = class[c] or 0
			if k > 0 then
				missing[#missing + 1] = k == needs.classes[c] and ("no " .. IO.CLASS_NAME[c]) or (k .. " more " .. IO.CLASS_NAME[c])
			elseif (dps[c] or 0) > 0 then
				missing[#missing + 1] = (dps[c] == needs.dps[c] and "no DPS " or (dps[c] .. " more DPS ")) .. IO.CLASS_NAME[c]
			end
		end
	end
	return { list = list, picked = count, full = full, missing = missing, spots = spots }
end

-- The hover lines: what they're for (or why not), then rank and time.
function IO.Why(r)
	local v = r.invite
	if not v then return {} end
	local out = {}
	if v.picked then
		local k = v.need
		local what = k and (k.class and IO.CLASS_NAME[k.class] or k.dps and ("DPS " .. IO.CLASS_NAME[k.dps]) or IO.SPOT_NAME[k.spot])
		local line = not what and "DPS spot" or v.only and ("The only " .. what .. " signed up") or
			((v.upto and ("The first " .. v.upto .. " need: ") or "The raid needs: ") .. what)
		local role = (v.spot == "OFFTANK") and "DPS who can tank" or SK.Data.ROLE_NAMES[v.spot]
		local signed = v.signedAs
		if signed and v.spot ~= signed and not (v.spot == "OFFTANK" and signed ~= "HEALER") then
			line = line .. ", as " .. role .. " (signed up as " .. SK.Data.ROLE_NAMES[signed] .. ")"
		end
		out[1] = line
		-- v0.19.5: so officers see an old mark when it decides a tank spot.
		if v.offMark then out[2] = "Tank is Off in the roster planner, so they count as a DPS who can tank" end
	elseif v.reason then
		out[1] = v.reason
	end
	if v.n then
		out[#out + 1] = v.late and "Signed up less than 72 hours before the start: by time, after the early ones"
			or (IO.TIER_NAME[IO.Tier(r)] .. ", signed up at least 72 hours before the start")
	end
	return out
end
