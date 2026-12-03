-- Theme: every colour, font, size, spacing step, border and motion timing
-- the UI uses. Nothing visual is hard-coded anywhere else: other files ask
-- for a role ("dim", "heading", SPACE.m) and get the value from here.
--
-- The look (v0.6.0): true black with a sidebar, ONE accent colour (the
-- crest's pink by default; gold or your class colour in Settings) for where
-- you are, what you picked and the one primary action, and dynamite-spark
-- orange only for alerts. See DESIGN.md.
local _, SK = ...

local Theme = {}
SK.Theme = Theme

---------------------------------------------------------------------------
-- Colours (0-1 RGBA)
---------------------------------------------------------------------------
Theme.COLOR = {
	-- Surfaces: depth comes from tone steps, not shadows or gradients.
	void      = { 0.000, 0.000, 0.000, 0.96 }, -- window ground
	side      = { 0.047, 0.047, 0.055, 0.98 }, -- #0C0C0E the sidebar (v0.6.0)
	surface   = { 0.067, 0.067, 0.067, 1 },    -- #111111 panels inside the window
	raised    = { 0.110, 0.110, 0.110, 1 },    -- #1C1C1C hover, controls
	pressed   = { 0.039, 0.039, 0.039, 1 },    -- #0A0A0A pressed controls
	rule      = { 0.086, 0.086, 0.086, 1 },    -- #161616 row rules
	line      = { 0.165, 0.165, 0.165, 1 },    -- #2A2A2A borders, dividers
	lineStrong = { 0.267, 0.267, 0.267, 1 },   -- #444444 control borders, scroll thumb
	-- Ink
	text      = { 0.961, 0.961, 0.961, 1 },    -- #F5F5F5 names, key numbers
	dim       = { 0.651, 0.651, 0.651, 1 },    -- #A6A6A6 labels, metadata (8.6:1 on black)
	faint     = { 0.439, 0.439, 0.439, 1 },    -- #707070 disabled only
	-- The accent (v0.6.0): one colour for where you are, what you picked,
	-- the one primary action and the key figure. Set from Theme.ACCENTS by
	-- Theme.SetAccent (Settings → Display → Accent colour); pink by default.
	accent     = { 0.941, 0.420, 0.690, 1 },
	accentLit  = { 0.969, 0.553, 0.773, 1 },
	accentDeep = { 0.608, 0.239, 0.431, 1 },
	onAccent   = { 0.000, 0.000, 0.000, 1 },   -- text on an accent button
	-- The choices behind the accent (and the crest's own colours)
	gold      = { 1.000, 0.753, 0.000, 1 },    -- #FFC000
	goldLit   = { 1.000, 0.808, 0.243, 1 },    -- #FFCE3E
	goldDeep  = { 0.569, 0.451, 0.000, 1 },    -- #917300
	beard     = { 0.941, 0.420, 0.690, 1 },    -- #F06BB0 the crest's beard
	beardLit  = { 0.969, 0.553, 0.773, 1 },    -- #F78DC5
	beardDeep = { 0.608, 0.239, 0.431, 1 },    -- #9B3D6E
	spark     = { 1.000, 0.416, 0.102, 1 },    -- #FF6A1A alerts and sync status only
	-- Meaning
	good      = { 0.298, 0.765, 0.541, 1 },    -- #4CC38A
	bad       = { 0.898, 0.282, 0.302, 1 },    -- #E5484D
	shadow    = { 0, 0, 0, 0.9 },              -- text shadow
	-- Profession skill-up colours (v0.4.4): the game's own, so they read the
	-- same as the profession window (DIFFICULT/FAIR/EASY/TRIVIAL_DIFFICULTY_COLOR).
	skillOrange = { 1.000, 0.502, 0.251, 1 },  -- #FF8040 orange: always a skill-up
	skillYellow = { 1.000, 1.000, 0.000, 1 },  -- #FFFF00 yellow: usually
	skillGreen  = { 0.251, 0.749, 0.251, 1 },  -- #40BF40 green: sometimes
	skillGrey   = { 0.502, 0.502, 0.502, 1 },  -- #808080 grey: never
	-- Short Words tiles (v0.7.0): darker than "good" so white letters read on them.
	wordHit   = { 0.247, 0.561, 0.341, 1 },    -- #3F8F57 right letter, right place
	wordNear  = { 0.722, 0.588, 0.180, 1 },    -- #B8962E in the word, elsewhere
	wordMiss  = { 0.580, 0.212, 0.212, 1 },    -- #943636 not in the word (v0.7.1: red, guild asked; dark so white letters read)
	-- Colour-blind colours (v0.7.1, a toggle on the Short Words page): orange
	-- and blue instead of green and red, which many colour-blind players mix up.
	wordHitCB  = { 0.851, 0.443, 0.122, 1 },   -- #D9711F right letter, right place
	wordNearCB = { 0.231, 0.510, 0.769, 1 },   -- #3B82C4 in the word, elsewhere
	wordMissCB = { 0.227, 0.227, 0.251, 1 },   -- #3A3A40 not in the word
}

-- Alphas used with a colour (a tint, a selected row).
Theme.ALPHA = {
	selected = 0.16, -- accent tint behind a selected row or chip
	alert = 0.14,    -- spark tint behind the reminder bar
	hover = 1,
	disabledIcon = 0.35,
}

-- "RRGGBB" for |c escapes, derived from COLOR so the two never drift.
Theme.HEX = {}
local function hexOf(c)
	return string.format("%02X%02X%02X", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
		math.floor(c[3] * 255 + 0.5))
end
for name, c in pairs(Theme.COLOR) do Theme.HEX[name] = hexOf(c) end

---------------------------------------------------------------------------
-- Accent (v0.6.0). Textures painted with an accent role are remembered so
-- a new choice repaints them at once; text is repainted by each tab's
-- Refresh (it reads Theme.HEX/COLOR when it draws).
---------------------------------------------------------------------------
Theme.ACCENT_CHOICES = { "pink", "gold", "class" }
Theme.ACCENT_NAMES = { pink = "Pink (the crest)", gold = "Gold", class = "Your class colour" }
local ACCENT_ROLES = { accent = true, accentLit = true, accentDeep = true }
local painted = setmetatable({}, { __mode = "k" }) -- texture -> { role, alpha }
local tinted = setmetatable({}, { __mode = "k" })  -- glyph texture -> role

-- Lighter and darker steps of a colour (hover and press).
local function mix(c, toward, k)
	return { c[1] + (toward - c[1]) * k, c[2] + (toward - c[2]) * k, c[3] + (toward - c[3]) * k, 1 }
end

-- Black or white text on an accent fill, whichever has more contrast
-- (WCAG relative luminance).
local function linear(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
function Theme.InkOn(c)
	local lum = 0.2126 * linear(c[1]) + 0.7152 * linear(c[2]) + 0.0722 * linear(c[3])
	return (lum + 0.05) / 0.05 >= 1.05 / (lum + 0.05) and { 0, 0, 0, 1 } or { 1, 1, 1, 1 }
end

-- The accent's base colour for a choice. Pure; tested.
-- classRGB = { r, g, b } of the player's class (for "class").
function Theme.AccentBase(choice, classRGB)
	if choice == "gold" then return Theme.COLOR.gold end
	if choice == "class" and classRGB then return { classRGB[1], classRGB[2], classRGB[3], 1 } end
	return Theme.COLOR.beard
end

function Theme.SetAccent(choice, classRGB)
	local base = Theme.AccentBase(choice, classRGB)
	local set = {
		accent = { base[1], base[2], base[3], 1 },
		accentLit = (choice == "gold" and Theme.COLOR.goldLit) or (choice ~= "class" and Theme.COLOR.beardLit)
			or mix(base, 1, 0.25),
		accentDeep = (choice == "gold" and Theme.COLOR.goldDeep) or (choice ~= "class" and Theme.COLOR.beardDeep)
			or mix(base, 0, 0.4),
	}
	set.onAccent = Theme.InkOn(set.accent)
	for role, c in pairs(set) do
		Theme.COLOR[role] = c
		Theme.HEX[role] = hexOf(c)
	end
	Theme.accentChoice = choice
	for tex, p in pairs(painted) do
		if tex.SetColorTexture then tex:SetColorTexture(Theme.RGBA(p[1], p[2])) end
	end
	for tex, name in pairs(tinted) do
		if tex.SetVertexColor then tex:SetVertexColor(Theme.RGB(name)) end
	end
end

function Theme.RGB(name)
	local c = Theme.COLOR[name] or Theme.COLOR.text
	return c[1], c[2], c[3]
end

function Theme.RGBA(name, alpha)
	local c = Theme.COLOR[name] or Theme.COLOR.text
	return c[1], c[2], c[3], alpha or c[4]
end

-- "|cffRRGGBB" escape for inline coloured text.
function Theme.Code(name)
	return "|cff" .. (Theme.HEX[name] or name)
end

-- Wrap text in a colour (no-op for "text", which is the default ink).
function Theme.Paint(name, text)
	if not name or name == "text" then return text end
	return Theme.Code(name) .. text .. "|r"
end

-- Tooltip lines in theme colours.
function Theme.TipLine(tt, text, color, wrap)
	local r, g, b = Theme.RGB(color or "text")
	tt:AddLine(text, r, g, b, wrap)
end

function Theme.TipDouble(tt, left, right, leftColor, rightColor)
	local r, g, b = Theme.RGB(leftColor or "text")
	local r2, g2, b2 = Theme.RGB(rightColor or "text")
	tt:AddDoubleLine(left, right, r, g, b, r2, g2, b2)
end

function Theme.Solid(tex, name, alpha)
	tex:SetColorTexture(Theme.RGBA(name, alpha))
	if ACCENT_ROLES[name] then painted[tex] = { name, alpha } else painted[tex] = nil end
end

-- Glyph textures (icons, the nav marker) tinted with a role; accent tints
-- follow a new accent choice like Theme.Solid.
function Theme.Tint(tex, name)
	tex:SetVertexColor(Theme.RGB(name))
	if ACCENT_ROLES[name] then tinted[tex] = name else tinted[tex] = nil end
end

---------------------------------------------------------------------------
-- Fonts
---------------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\ShortRoyalty\\Media\\"
Theme.MEDIA = MEDIA

-- Display: Chakra Petch SemiBold (SIL OFL, bundled), uppercase, for the
-- window title, tabs, section headings and big figures only. Never for
-- names or anything a player typed (it has no Cyrillic or CJK).
-- Body: the game's own Arial Narrow, a plain grotesque that sits with the
-- display face; other locales keep the client's standard font.
Theme.FONT = {
	display = MEDIA .. "Fonts\\ChakraPetch-SemiBold.ttf",
	body = "Fonts\\ARIALN.TTF",
	inter = MEDIA .. "Fonts\\Inter-Regular.ttf", -- v0.6.0 default body (SIL OFL, bundled)
}
-- Body font choice (Settings → Display → Font): "inter" (default) or
-- "narrow" (the game's Arial Narrow). Takes effect after a reload, because
-- text keeps the font it was created with.
Theme.BODY_CHOICES = { "inter", "narrow" }
Theme.BODY_NAMES = { inter = "Inter", narrow = "Arial Narrow (game)" }
Theme.body = "inter"
-- Inter is wider than Arial Narrow: one point smaller (11 stays 11).
Theme.INTER_SIZE = { [11] = 11, [12] = 11, [13] = 12, [15] = 14, [20] = 18 }
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true,
	ptBR = true, ruRU = true }

function Theme.BodyFont()
	if LATIN[SK.Compat.Locale()] then return Theme.body == "inter" and Theme.FONT.inter or Theme.FONT.body end
	return STANDARD_TEXT_FONT or Theme.FONT.body
end

-- The font family object for a body size (Media/Fonts.xml), if loaded.
function Theme.BodyFamily(size)
	if Theme.body == "inter" then return _G["ShortRoyaltyInter" .. size] end
	return _G["ShortRoyaltyBody" .. size]
end

-- Type scale. Five sizes do the work; nothing under 11.
Theme.SIZE = { micro = 11, small = 12, body = 13, title = 15, figure = 24 }

-- Roles: which face and size each kind of text uses.
Theme.TYPE = {
	brand   = { "display", 15 },            -- SHORT ROYALTY at the top of the sidebar
	page    = { "display", 20 },            -- the page title (OVERVIEW, ROSTER...)
	label   = { "display", 11 },            -- quiet uppercase labels above panels
	tab     = { "body", 13 },               -- sidebar items and page tabs
	heading = { "display", 13 },            -- section headings (uppercase)
	figure  = { "display", 24 },            -- big numbers (the stat strip)
	name    = { "body", 20 },               -- a character's name
	title   = { "body", 15 },               -- an item's name in the Crafters panel
	body    = { "body", 13 },
	small   = { "body", 12 },
	micro   = { "body", 11 },
}

Theme.displayFailed = false -- set if the bundled font can't be loaded (shown in /sr debug)
Theme.displayStats = { ok = 0, failed = 0 }

-- Did this font string end up on the bundled display face?
local function onDisplayFace(fs)
	if not fs.GetFont then return true end
	local file = fs:GetFont()
	return type(file) == "string" and file:lower():find("chakrapetch", 1, true) ~= nil
end

local function setDisplay(fs, size)
	-- 1. The font object from Media/Fonts.xml (its file is loaded with the addon).
	local obj = _G["ShortRoyaltyDisplay" .. size]
	if obj and fs.SetFontObject then
		fs:SetFontObject(obj)
		if onDisplayFace(fs) then return true end
	end
	-- 2. The file directly. SetFont returns false when the file can't be used
	--    (nil = older client, no result).
	return fs:SetFont(Theme.FONT.display, size, "") ~= false and (obj == nil or onDisplayFace(fs))
end

function Theme.Font(fs, role, color)
	local t = Theme.TYPE[role] or Theme.TYPE.body
	-- Body text uses the font families in Media/Fonts.xml (they fall back
	-- to Korean/Chinese fonts for names in those alphabets).
	local family = t[1] == "body" and Theme.BodyFamily(t[2])
	if family and fs.SetFontObject then
		fs:SetFontObject(family)
	elseif t[1] == "display" then
		if setDisplay(fs, t[2]) then
			Theme.displayStats.ok = Theme.displayStats.ok + 1
		else
			-- Fall back to the game font so text never disappears.
			Theme.displayFailed = true
			Theme.displayStats.failed = Theme.displayStats.failed + 1
			fs:SetFont(STANDARD_TEXT_FONT or Theme.FONT.body, t[2], "")
		end
	elseif fs:SetFont(Theme.BodyFont(), Theme.body == "inter" and Theme.INTER_SIZE[t[2]] or t[2], "") == false then
		fs:SetFont(STANDARD_TEXT_FONT or Theme.FONT.body, t[2], "")
	end
	if color then fs:SetTextColor(Theme.RGB(color)) end
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(Theme.RGBA("shadow"))
	return fs
end

function Theme.Text(parent, role, color, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	Theme.Font(fs, role, color or "text")
	fs:SetJustifyH("LEFT")
	return fs
end

---------------------------------------------------------------------------
-- Spacing, sizes, borders
---------------------------------------------------------------------------
-- One 4-point scale. Tight inside a group, generous between groups.
Theme.SPACE = { xxs = 2, xs = 4, s = 8, m = 12, l = 16, xl = 20, xxl = 32 }

Theme.SIZES = {
	window = { 960, 600 },  -- v0.6.0: wider for the sidebar
	sidebar = 184,          -- the left column (crest, sections, sync status)
	navRow = 30,            -- one sidebar item
	pageHead = 60,          -- page title and its one sentence
	subTabs = 30,           -- a page's own tabs (Professions, Settings)
	statH = 58,             -- the Overview's number strip
	cardRow = 28,           -- a row in a panel (Overview, Settings)
	settingRow = 42,        -- a setting with a sentence under its name
	switch = { 28, 16 },    -- on/off switch
	tile = 40,              -- a Short Words letter tile (v0.7.0)
	key = { 26, 30 },       -- an on-screen keyboard key
	flightBox = { 320, 56 },-- v0.7.2 "Flying? Play Short Words" box
	flightBoxY = 140,       -- its distance from the top of the screen
	reminderBox = { 400, 56 }, -- v0.9.1 "Reserve for <raid>" box, just under the flight box
	rollBar = { 440, 64 },    -- v0.17.0 the raiders' roll window (item, MS / OS / Pass, countdown)
	rollIcon = 32,            -- the item's icon in it
	itemIcon = 14,            -- v0.14.1 item icons in Loot page lists (inline |T…|t)
	titleBar = 52,          -- (v0.5) kept for older callers
	tabBar = 32,
	pad = 16,           -- window inner margin
	control = 24,       -- buttons, search box, menu
	controlSmall = 20,  -- buttons inside list rows
	banner = 40,        -- the orange reminder bar under the tabs (adds to the window height)
	minHit = 24,        -- smallest click area; smaller controls widen their hit box
	check = 16,
	row = 22,           -- list row pitch
	header = 24,        -- list header height
	specRow = 18,       -- key/value row pitch in sections
	scrollbar = 4,      -- visible thumb width (the hit area is 12)
	crest = 30,
	slot = 38,          -- paperdoll item slot
	underline = 2,      -- active tab marker
}

Theme.BORDER = { hairline = 1, slot = 1 }

-- The width a tab's page gets: the window minus the sidebar and margins.
Theme.SIZES.contentW = Theme.SIZES.window[1] - Theme.SIZES.sidebar - 2 * Theme.SPACE.l

-- v0.15.0: the window's width is a setting (Settings > Display; owner: "we
-- need to make the UI bigger so things aren't being cut off"). Pages lay
-- out from SIZES.contentW when they're first built, so files that work out
-- widths ahead of time register a function here; SetWidth (MainFrame's
-- OnInit, before any page is built) re-runs them. A change needs a reload.
Theme.WIDTHS = { normal = 960, wide = 1200, wider = 1440 }
Theme.WIDTH_ORDER = { "normal", "wide", "wider" }
Theme.WIDTH_NAME = { normal = "Normal", wide = "Wide", wider = "Extra wide" }
Theme.width = "normal"
Theme.BASE_CONTENT_W = Theme.SIZES.contentW -- 744: what every layout was drawn for

-- Extra width on the chosen column(s): columns keep the width they were
-- written with (`base`) and `key` gets `extra` more; or key = { [key] = px }.
function Theme.Grow(columns, key, extra)
	local add = type(key) == "table" and key or { [key] = extra or 0 }
	for _, col in ipairs(columns) do
		col.base = col.base or col.width
		col.width = col.base + (add[col.key] or 0)
	end
end

local sizers = {}
function Theme.OnWidth(fn)
	sizers[#sizers + 1] = fn
	fn()
end
function Theme.SetWidth(choice)
	if not Theme.WIDTHS[choice] then choice = "normal" end
	Theme.width = choice
	Theme.SIZES.window[1] = Theme.WIDTHS[choice]
	Theme.SIZES.contentW = Theme.SIZES.window[1] - Theme.SIZES.sidebar - 2 * Theme.SPACE.l
	for _, fn in ipairs(sizers) do fn() end
end

---------------------------------------------------------------------------
-- Textures (all power-of-two .tga, drawn by tools/textures.js)
---------------------------------------------------------------------------
Theme.TEX = {
	white = "Interface\\Buttons\\WHITE8X8",
	crest = MEDIA .. "Textures\\crest",
	arrow = MEDIA .. "Textures\\arrow",
	close = MEDIA .. "Textures\\close",
	dot = MEDIA .. "Textures\\dot",
	ring = MEDIA .. "Textures\\ring",
	star = MEDIA .. "Textures\\star",
	pill = MEDIA .. "Textures\\pill",       -- switch track (texcoords 0.25-0.75 vertically)
	chevron = MEDIA .. "Textures\\chevron", -- "opens something" on a row
	-- Sidebar icons (v0.6.0), drawn by tools/textures.js
	overview = MEDIA .. "Textures\\icon-overview",
	roster = MEDIA .. "Textures\\icon-roster",
	character = MEDIA .. "Textures\\icon-character",
	crafters = MEDIA .. "Textures\\icon-crafters",
	professions = MEDIA .. "Textures\\icon-professions",
	settings = MEDIA .. "Textures\\icon-settings",
	words = MEDIA .. "Textures\\icon-words",
	raids = MEDIA .. "Textures\\icon-raids",
	loot = MEDIA .. "Textures\\icon-loot",
}

-- Inline round dot ("|T...|t") in a theme colour, for text.
function Theme.Dot(name, size)
	local r, g, b = Theme.RGB(name)
	size = size or 8
	return string.format("|T%s:%d:%d:0:0:16:16:0:16:0:16:%d:%d:%d|t", Theme.TEX.dot, size, size,
		math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

-- Inline square in a theme colour (Short Words colour patterns).
function Theme.Square(name, size)
	local r, g, b = Theme.RGB(name)
	size = size or 12
	return string.format("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", Theme.TEX.white, size, size,
		math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

-- Inline star (favourites) in a theme colour.
function Theme.Star(name, size)
	local r, g, b = Theme.RGB(name or "accent")
	size = size or 12
	return string.format("|T%s:%d:%d:0:0:16:16:0:16:0:16:%d:%d:%d|t", Theme.TEX.star, size, size,
		math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

---------------------------------------------------------------------------
-- Motion (seconds). Quick and quiet; all of it off with "Reduce motion".
---------------------------------------------------------------------------
Theme.MOTION = {
	open = 0.18,      -- window in
	close = 0.12,     -- window out (exits are faster than entrances)
	menu = 0.15,      -- a menu drops from its button
	slide = 0.15,     -- active-tab underline glide (tabs are clicked often: kept short)
	hover = 0.08,     -- row highlight fade-in (fade-out is instant)
	pulse = 0.40,     -- sync ring
	pulseEvery = 8,   -- at most one sync ring per 8 seconds
	openScale = 0.97, -- window grows from 97 % to 100 %
}

---------------------------------------------------------------------------
-- Building blocks
---------------------------------------------------------------------------
-- 1px border drawn as four textures (crisp at every UI scale). The
-- textures are remembered here, keyed by frame.
local borders = setmetatable({}, { __mode = "k" })

function Theme.Border(frame, color, size, layer)
	size = size or Theme.BORDER.hairline
	local t = {}
	for i = 1, 4 do
		t[i] = frame:CreateTexture(nil, layer or "BORDER")
		Theme.Solid(t[i], color or "line")
	end
	t[1]:SetPoint("TOPLEFT"); t[1]:SetPoint("TOPRIGHT"); t[1]:SetHeight(size)
	t[2]:SetPoint("BOTTOMLEFT"); t[2]:SetPoint("BOTTOMRIGHT"); t[2]:SetHeight(size)
	t[3]:SetPoint("TOPLEFT"); t[3]:SetPoint("BOTTOMLEFT"); t[3]:SetWidth(size)
	t[4]:SetPoint("TOPRIGHT"); t[4]:SetPoint("BOTTOMRIGHT"); t[4]:SetWidth(size)
	borders[frame] = t
	return t
end

function Theme.SetBorderColor(frame, name, alpha)
	for _, t in ipairs(borders[frame] or {}) do Theme.Solid(t, name, alpha) end
end

-- Border in an arbitrary colour (item quality on a gear slot).
function Theme.SetBorderRGB(frame, r, g, b)
	for _, t in ipairs(borders[frame] or {}) do t:SetColorTexture(r, g, b, 1) end
end

-- A flat panel: background tone plus an optional 1px border.
function Theme.Panel(frame, opts)
	opts = opts or {}
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	Theme.Solid(bg, opts.bg or "surface")
	frame.bg = bg
	if opts.border ~= false then Theme.Border(frame, opts.border or "line") end
	return frame
end

-- A horizontal 1px rule.
function Theme.Rule(parent, color, layer)
	local t = parent:CreateTexture(nil, layer or "BORDER")
	Theme.Solid(t, color or "line")
	t:SetHeight(Theme.BORDER.hairline)
	return t
end

-- "1 member", "3 members" (irregular plurals pass `many`).
-- A skill-up colour word painted in its colour: "orange", "yellow"...
Theme.SKILL_TONE = { orange = "skillOrange", yellow = "skillYellow", green = "skillGreen", grey = "skillGrey" }
function Theme.SkillColour(colour, text)
	local tone = Theme.SKILL_TONE[colour]
	if not tone then return text or "" end
	return Theme.Paint(tone, text or colour)
end

-- "25 · 37 · 50": where it turns yellow, green and grey, each in its colour
-- (orange is anything below yellow once learned).
function Theme.SkillRange(range)
	if not range then return "" end
	return table.concat({
		Theme.SkillColour("yellow", tostring(range.yellow)), Theme.SkillColour("green", tostring(range.green)),
		Theme.SkillColour("grey", tostring(range.grey)),
	}, Theme.Paint("dim", " · "))
end

function Theme.Count(n, one, many)
	n = n or 0
	return n .. " " .. (n == 1 and one or (many or (one .. "s")))
end

function Theme.ClassText(name, classFile)
	local r, g, b = SK.Compat.ClassColor(classFile)
	return string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, name or "?")
end

-- A missing value: a dim dash, never an empty gap or a zero.
Theme.DASH = "|cff" .. Theme.HEX.faint .. "-|r"

Theme.STALE_AFTER = 7 * 86400 -- data older than this is labelled "may be out of date"

function Theme.IsStale(ts, now)
	return ts ~= nil and (now or SK.Compat.Now()) - ts > Theme.STALE_AFTER
end

-- "now", "5m", "3h", "2d"
function Theme.Ago(ts, now)
	if not ts then return "never" end
	now = now or SK.Compat.Now()
	local d = now - ts
	if d < 120 then return "now" end
	if d < 3600 then return math.floor(d / 60) .. "m" end
	if d < 86400 then return math.floor(d / 3600) .. "h" end
	return math.floor(d / 86400) .. "d"
end
