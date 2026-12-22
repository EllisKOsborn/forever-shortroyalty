-- Theme: every colour, font, size, spacing step, border and motion timing
-- the UI uses. Nothing visual is hard-coded anywhere else: other files ask
-- for a role ("dim", "heading", SPACE.m) and get the value from here.
--
-- The look (v0.18.0, the spec sheet): near-black with a trace of the
-- crest's plum, one sheet of glass over the window (brightest on the
-- sidebar), a few figures set large in Michroma, everything else quiet in
-- Hanken Grotesk. ONE accent (gold by default; the crest's pink or your
-- class colour in Settings) for where you are, what you picked and the one
-- primary action, and red ("spark") only for what needs fixing. See
-- DESIGN.md and docs/proposals/v0.18-redesign.md.
local _, SK = ...

local Theme = {}
SK.Theme = Theme

---------------------------------------------------------------------------
-- Colours (0-1 RGBA)
---------------------------------------------------------------------------
Theme.COLOR = {
	-- Surfaces (v0.18.0): near-black tinted towards the crest's plum (hue 348).
	-- Depth comes from tone steps and the glass, never from shadows.
	void      = { 0.030, 0.019, 0.024, 0.97 }, -- #080506 window ground
	side      = { 0.100, 0.044, 0.073, 0.98 }, -- #190B13 the sidebar (under its glass)
	surface   = { 0.071, 0.049, 0.059, 1 },    -- #120C0F raised: menus, fields, the chosen row
	raised    = { 0.114, 0.086, 0.099, 1 },    -- #1D1619 hover, controls
	pressed   = { 0.015, 0.010, 0.012, 1 },    -- #040203 pressed controls
	rule      = { 0.130, 0.105, 0.117, 1 },    -- #211B1E row rules (hairlines)
	line      = { 0.177, 0.152, 0.164, 1 },    -- #2D272A borders, dividers
	lineStrong = { 0.239, 0.210, 0.223, 1 },   -- #3D3539 control edges, scroll thumb
	-- Ink
	text      = { 0.957, 0.944, 0.949, 1 },    -- #F4F1F2 names, key numbers
	dim       = { 0.573, 0.538, 0.554, 1 },    -- #92898D labels, metadata
	faint     = { 0.367, 0.335, 0.349, 1 },    -- #5D5559 disabled, group labels
	-- Glass (v0.18.0): one sheet over the whole window, lit from the top
	-- left. The sidebar is its brightest part; the page a fainter wash.
	glassTop    = { 0.187, 0.100, 0.145, 1 },  -- #301925 sidebar gradient, top
	glassMid    = { 0.100, 0.044, 0.073, 1 },  -- #190B13 sidebar gradient, middle
	glassBottom = { 0.043, 0.018, 0.029, 1 },  -- #0B0507 sidebar gradient, bottom
	glassPage   = { 0.084, 0.041, 0.063, 1 },  -- #150A10 the page's wash, at the top
	glassLight  = { 1.000, 0.941, 0.968, 1 },  -- #FFF0F7 sheen, lit edges, hover (always with an alpha)
	glassTint   = { 0.927, 0.464, 0.700, 1 },  -- #ED76B3 the crest's pink in the glass (with an alpha)
	-- The accent: one colour for where you are, what you picked, the one
	-- primary action and the key figure. Set from the choices below by
	-- Theme.SetAccent (Settings → Display → Accent colour); gold by default
	-- since v0.18.0.
	accent     = { 0.921, 0.742, 0.317, 1 },
	accentLit  = { 0.974, 0.828, 0.462, 1 },
	accentDeep = { 0.630, 0.474, 0.140, 1 },
	onAccent   = { 0.078, 0.047, 0.004, 1 },   -- #140C01 text on an accent button
	inkDark    = { 0.078, 0.047, 0.004, 1 },   -- #140C01 dark text on a light accent
	-- The choices behind the accent (and the crest's own colours)
	gold      = { 0.921, 0.742, 0.317, 1 },    -- #EBBD51 the crown, softened (v0.18.0)
	goldLit   = { 0.974, 0.828, 0.462, 1 },    -- #F8D376
	goldDeep  = { 0.630, 0.474, 0.140, 1 },    -- #A17924
	beard     = { 0.941, 0.420, 0.690, 1 },    -- #F06BB0 the crest's beard
	beardLit  = { 0.969, 0.553, 0.773, 1 },    -- #F78DC5
	beardDeep = { 0.608, 0.239, 0.431, 1 },    -- #9B3D6E
	spark     = { 0.915, 0.281, 0.240, 1 },    -- #E9483D needs fixing (v0.18.0: red, was orange)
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
	-- Glass (v0.18.0), with glassLight / glassTint
	sheen = 0.08,     -- the diagonal sheen across the sidebar
	pageSheen = 0.03, -- the same sheen, fainter, across the page
	edge = 0.07,      -- lit top edge and the sidebar's footer line
	edgeHi = 0.22,    -- the sidebar's right edge, at its top
	glassHover = 0.05,-- a hovered sidebar item
	chosen = 0.16,    -- the chosen sidebar item's pink wash
	glow = 0.07,      -- faint pink glow at the bottom of the sidebar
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
Theme.ACCENT_CHOICES = { "gold", "pink", "class" }
Theme.ACCENT_NAMES = { gold = "Gold (the crown)", pink = "Pink (the beard)", class = "Your class colour" }
Theme.ACCENT_DEFAULT = "gold" -- v0.18.0 (was pink)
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
	if choice == "pink" then return Theme.COLOR.beard end
	if choice == "class" and classRGB then return { classRGB[1], classRGB[2], classRGB[3], 1 } end
	return Theme.COLOR.gold
end

function Theme.SetAccent(choice, classRGB)
	local base = Theme.AccentBase(choice, classRGB)
	local set = {
		accent = { base[1], base[2], base[3], 1 },
		accentLit = (choice == "pink" and Theme.COLOR.beardLit) or (choice == "class" and classRGB and mix(base, 1, 0.25))
			or Theme.COLOR.goldLit,
		accentDeep = (choice == "pink" and Theme.COLOR.beardDeep) or (choice == "class" and classRGB and mix(base, 0, 0.4))
			or Theme.COLOR.goldDeep,
	}
	-- Dark ink on an accent is a warm black, not pure black (v0.18.0).
	local ink = Theme.InkOn(set.accent)
	set.onAccent = ink[1] == 0 and Theme.COLOR.inkDark or ink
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

-- A two-colour gradient (v0.18.0 glass). orientation "VERTICAL" (from the
-- top colour down to the bottom one) or "HORIZONTAL" (left to right).
-- from/to = { role, alpha }. Falls back to the first colour, flat, on a
-- client without SetGradient or CreateColor (never errors).
function Theme.Gradient(tex, orientation, from, to)
	painted[tex] = nil
	tex:SetColorTexture(1, 1, 1, 1)
	local a = SK.Compat.Color(Theme.RGBA(from[1], from[2]))
	local b = SK.Compat.Color(Theme.RGBA(to[1], to[2]))
	-- SetGradient takes (min, max): bottom then top for VERTICAL.
	local ok = a and b and tex.SetGradient and pcall(tex.SetGradient, tex, orientation,
		orientation == "VERTICAL" and b or a, orientation == "VERTICAL" and a or b)
	if not ok then tex:SetColorTexture(Theme.RGBA(from[1], from[2])) end
	return ok and true or false
end

---------------------------------------------------------------------------
-- Fonts
---------------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\ShortRoyalty\\Media\\"
Theme.MEDIA = MEDIA

-- Display (v0.18.0): Michroma (SIL OFL, bundled), a wide squared face,
-- uppercase, for the window name, page titles and big figures only. Never
-- for names or anything a player typed (it has no Cyrillic or CJK).
-- Body: Hanken Grotesk Regular and SemiBold (SIL OFL, bundled) by default;
-- Inter or the game's Arial Narrow in Settings. Other locales keep the
-- client's standard font.
Theme.FONT = {
	display = MEDIA .. "Fonts\\Michroma-Regular.ttf",
	body = "Fonts\\ARIALN.TTF",
	hanken = MEDIA .. "Fonts\\HankenGrotesk-Regular.ttf",   -- v0.18.0 default body
	strong = MEDIA .. "Fonts\\HankenGrotesk-SemiBold.ttf",  -- v0.18.0 labels, buttons, the chosen item
	inter = MEDIA .. "Fonts\\Inter-Regular.ttf",            -- v0.6.0 body (SIL OFL, bundled)
}
-- Body font choice (Settings → Display → Font): "hanken" (default),
-- "inter" or "narrow" (the game's Arial Narrow). Takes effect after a
-- reload, because text keeps the font it was created with.
Theme.BODY_CHOICES = { "hanken", "inter", "narrow" }
Theme.BODY_NAMES = { hanken = "Hanken Grotesk", inter = "Inter", narrow = "Arial Narrow (game)" }
Theme.body = "hanken"
-- Inter is wider than Arial Narrow: one point smaller (11 stays 11).
Theme.INTER_SIZE = { [11] = 11, [12] = 11, [13] = 12, [15] = 14, [20] = 18 }
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true,
	ptBR = true, ruRU = true }

function Theme.BodyFont(strong)
	if not LATIN[SK.Compat.Locale()] then return STANDARD_TEXT_FONT or Theme.FONT.body end
	if Theme.body == "hanken" then return strong and Theme.FONT.strong or Theme.FONT.hanken end
	return Theme.body == "inter" and Theme.FONT.inter or Theme.FONT.body
end

-- The font family object for a body size (Media/Fonts.xml), if loaded.
-- strong: the SemiBold family (Hanken only; the others have one weight).
function Theme.BodyFamily(size, strong)
	if Theme.body == "hanken" then return _G[(strong and "ShortRoyaltyHankenBold" or "ShortRoyaltyHanken") .. size] end
	if Theme.body == "inter" then return _G["ShortRoyaltyInter" .. size] end
	return _G["ShortRoyaltyBody" .. size]
end

-- Type scale. Nothing under 11.
Theme.SIZE = { micro = 11, small = 12, body = 13, title = 15, figure = 30 }

-- Roles: which face and size each kind of text uses. Faces: "display"
-- (Michroma), "body", "strong" (the body's SemiBold).
Theme.TYPE = {
	brand    = { "display", 11 },           -- SHORT ROYALTY at the top of the sidebar (two lines)
	page     = { "display", 19 },           -- the page title (OVERVIEW, ROSTER...)
	label    = { "body", 12 },              -- quiet labels (sidebar groups), sentence case
	tab      = { "body", 13 },              -- sidebar items and page tabs
	tabOn    = { "strong", 13 },            -- the chosen sidebar item or tab
	heading  = { "strong", 13 },            -- section headings, sentence case
	button   = { "strong", 11 },            -- button labels (uppercase)
	figure   = { "display", 30 },           -- big numbers (spec figures)
	figureL  = { "display", 40 },           -- the Overview's figures
	figureS  = { "display", 15 },           -- a figure's "/ 52" or "days"
	name     = { "body", 20 },              -- a character's name
	title    = { "body", 15 },              -- an item's name in the Crafters panel
	body     = { "body", 13 },
	strong   = { "strong", 13 },
	small    = { "body", 12 },
	smallStrong = { "strong", 12 },         -- v0.18.0: "Main" and "Ready" in the planner
	figureM  = { "display", 24 },           -- v0.18.0: figures in a page's head
	displayS = { "display", 15 },           -- v0.18.0: a raid's or an item's name as a heading (uppercase)
	micro    = { "body", 11 },
}

Theme.displayFailed = false -- set if the bundled font can't be loaded (shown in /sr debug)
Theme.displayStats = { ok = 0, failed = 0 }

-- Did this font string end up on the bundled display face?
local function onDisplayFace(fs)
	if not fs.GetFont then return true end
	local file = fs:GetFont()
	return type(file) == "string" and file:lower():find("michroma", 1, true) ~= nil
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
	local face, size = t[1], t[2]
	-- Body text uses the font families in Media/Fonts.xml (they fall back
	-- to Korean/Chinese fonts for names in those alphabets).
	local family = face ~= "display" and Theme.BodyFamily(size, face == "strong")
	if family and fs.SetFontObject then
		fs:SetFontObject(family)
	elseif face == "display" then
		if setDisplay(fs, size) then
			Theme.displayStats.ok = Theme.displayStats.ok + 1
		else
			-- Fall back to the game font so text never disappears.
			Theme.displayFailed = true
			Theme.displayStats.failed = Theme.displayStats.failed + 1
			fs:SetFont(STANDARD_TEXT_FONT or Theme.FONT.body, size, "")
		end
	elseif fs:SetFont(Theme.BodyFont(face == "strong"), Theme.body == "inter" and Theme.INTER_SIZE[size] or size, "") == false then
		fs:SetFont(STANDARD_TEXT_FONT or Theme.FONT.body, size, "")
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
	pageHead = 64,          -- page title and its one sentence (v0.18.0: room for the Michroma title)
	subTabs = 30,           -- a page's own tabs (Professions, Settings)
	statH = 76,             -- a strip of spec figures (v0.18.0)
	statHL = 92,            -- the Overview's bigger figures
	statHM = 64,            -- v0.18.0: a strip of 24 px figures inside a page (Raids)
	headFigs = 44,          -- v0.18.0: figures in a page's head (24 px figure and a caption)
	cut = 9,                -- the primary button's cut corner (v0.18.0)
	sheen = { 128, 512 },   -- the glass sheen texture, stretched over the sidebar
	cardRow = 28,           -- a row in a panel (Overview, Settings)
	settingRow = 42,        -- a setting with a sentence under its name
	switch = { 28, 16 },    -- on/off switch
	tile = 40,              -- a Short Words letter tile (v0.7.0)
	key = { 26, 30 },       -- an on-screen keyboard key
	flightBox = { 320, 56 },-- v0.7.2 "Flying? Play Short Words" box
	flightBoxY = 140,       -- its distance from the top of the screen
	reminderBox = { 400, 56 }, -- v0.9.1 "Reserve for <raid>" box, just under the flight box
	rollBar = { 520, 112 },   -- v0.17.0 the raiders' roll window (item, MS / OS / Pass, countdown); v0.18.49 big buttons
	tradeBox = { 320, 64 },   -- v0.18.7 trade timers (smallest; grows to fit its rows)
	tradeBoxY = 120,          -- its centre above the screen's middle, on the right
	popupMax = 900,           -- v0.18.5 the widest a pop-up box grows to fit its words (then they wrap)
	popupGap = 16,            -- v0.18.5 room between a pop-up's words and its buttons
	signupBox = { 720, 56 },  -- v0.18.1 "Not signed up: <raid>" box with the three answers, under the roll bar
	rankBox = { 440, 64 },    -- v0.19.0 "Rank changes to look at", under the sign-up box; grows with its lines
	rollIcon = 36,            -- the item's icon in it
	rollButton = 44,          -- v0.18.49 its Main spec / Off spec / Pass buttons (two lines: what, and what it rolls)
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
	crest = 32,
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
	sheen = MEDIA .. "Textures\\sheen",     -- v0.18.0 the glass's diagonal sheen (white, alpha slope)
	cut = MEDIA .. "Textures\\cut",         -- v0.18.0 the primary button's cut corner (a triangle)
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
