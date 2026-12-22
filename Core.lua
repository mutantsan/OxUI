-- OxUI: an opinionated, warm fantasy skin.
-- Core: palette, shared building blocks, saved settings, module loader, /ox.

local ADDON, A = ...
OxUI = A

---------------------------------------------------------------------------
-- Palette: amber and brown. Thin gold frames with amber studs and a soft drop
-- shadow for main containers, muted bronze edges for small things, dark
-- leather-brown panels, aged-paper strips with dark ink.
---------------------------------------------------------------------------
A.C = {
	gold      = { 1.00, 0.82, 0.40 },   -- "no tint" marker for the gold frame art
	amber     = { 1.00, 0.72, 0.26 },   -- accents, highlights, bars
	bronze    = { 0.78, 0.58, 0.24 },   -- thin rules
	ink       = { 0.22, 0.13, 0.05 },   -- ink on the aged-paper strips
	umber     = { 0.12, 0.10, 0.085 },  -- panel backgrounds: warm charcoal
	slot      = { 0.20, 0.145, 0.095 }, -- empty slots and bar troughs: dark brown
	edge2     = { 0.74, 0.60, 0.42 },   -- secondary frames (gold style): muted bronze
	edge2iron = { 0.78, 0.76, 0.72 },   -- secondary frames (iron style): dimmer iron
	steel     = { 0.27, 0.52, 0.70 },   -- progress fills: muted steel blue
	text      = { 0.95, 0.92, 0.82 },   -- light labels on dark panels
	trough    = { 0.09, 0.21, 0.14 },   -- unit frame bar backgrounds
	blood     = { 0.62, 0.08, 0.06 },   -- "blood health bars" fill
	-- unit bars: all deep enough to carry white outlined text
	health    = { 0.22, 0.58, 0.18 },   -- your own health (blood off)
	hostile   = { 0.72, 0.17, 0.12 },
	neutral   = { 0.64, 0.45, 0.07 },
	friendly  = { 0.22, 0.58, 0.18 },
	tapped    = { 0.62, 0.60, 0.56 },
	mana      = { 0.20, 0.45, 0.90 },
	rage      = { 0.72, 0.17, 0.12 },
	energy    = { 0.62, 0.46, 0.05 },   -- deep gold: white text on bright yellow was ~1.3:1
	focus     = { 0.72, 0.38, 0.10 },
}

---------------------------------------------------------------------------
-- Styles: the whole look in one place. Chosen in the settings window (Style),
-- applied once at load before any part builds, so a change needs a reload.
--   iron    forged iron frames, aged paper, charcoal (default)
--   gold    the same with thin gold frames
-- Flat themes (after the editor color schemes): 1px borders (accent on main
-- frames, muted on small ones), solid panels, a mono font, no art or shadows.
-- Each has Media/<key>-title.tga and <key>-panel.tga, solid fills.
--   tokyo   Tokyo Night: night blue
--   nord    Nord: arctic slate and frost
--   onedark One Dark Pro: grey-blue with soft blue
--   bw      Black'n'White: black panels, white borders, greys for the rest
--   neon    Neon: near-black panels, signal-yellow frames, hot magenta rules,
--           cyan fills (an original cyberpunk-style palette)
---------------------------------------------------------------------------
A.STYLES = {
	{ key = "iron",    name = "Forged iron" },
	{ key = "gold",    name = "Gold" },
	{ key = "tokyo",   name = "Tokyo Night" },
	{ key = "nord",    name = "Nord" },
	{ key = "onedark", name = "One Dark Pro" },
	{ key = "bw",      name = "Black'n'White" },
	{ key = "neon",    name = "Neon" },
}

local function hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

local PALETTES = {
	neon = {
		amber     = hex("f5e50f"),   -- accent: signal yellow
		bronze    = hex("d61f69"),   -- rules: hot magenta
		ink       = hex("eaf6ff"),   -- text on title strips
		umber     = hex("0b0e16"),   -- panels: near-black, a little blue
		slot      = hex("05070c"),
		edge2     = hex("2a3446"),   -- inactive border
		edge2iron = hex("2a3446"),
		steel     = hex("0b8796"),   -- fills: deep cyan (white text on top)
		text      = hex("dff4ff"),
		trough    = hex("05070c"),
		blood     = hex("c8174f"),
		active    = hex("f5e50f"),   -- main frames: yellow
		health    = hex("16875c"),   -- neon green, darkened for white text
		friendly  = hex("16875c"),
		hostile   = hex("c8174f"),
		neutral   = hex("a8890a"),
		tapped    = hex("3a4252"),
		mana      = hex("1c64b4"),
		rage      = hex("c8174f"),
		energy    = hex("a8890a"),
		focus     = hex("c2541a"),
	},
	tokyo = {
		amber     = hex("7aa2f7"),   -- accent: blue
		bronze    = hex("565f89"),   -- rules: comment grey
		ink       = hex("c0caf5"),   -- text on title strips (light on dark)
		umber     = hex("1a1b26"),   -- panels
		slot      = hex("16161e"),   -- troughs, empty slots
		edge2     = hex("414868"),   -- inactive border
		edge2iron = hex("414868"),
		steel     = hex("3d59a1"),   -- fills
		text      = hex("c0caf5"),
		trough    = hex("16161e"),
		blood     = hex("db4b4b"),
		active    = hex("7aa2f7"),   -- active border
		health    = hex("4e7a33"),   -- greens, reds, yellows: the theme's hues, darkened for white text
		friendly  = hex("4e7a33"),
		hostile   = hex("b4405a"),
		neutral   = hex("9a7428"),
		tapped    = hex("565f89"),
		mana      = hex("3d59a1"),
		rage      = hex("b4405a"),
		energy    = hex("9a7428"),
		focus     = hex("b0613a"),
	},
	nord = {
		amber     = hex("88c0d0"),   -- frost
		bronze    = hex("4c566a"),
		ink       = hex("eceff4"),
		umber     = hex("2e3440"),
		slot      = hex("242933"),
		edge2     = hex("4c566a"),
		edge2iron = hex("4c566a"),
		steel     = hex("5e81ac"),
		text      = hex("e5e9f0"),
		trough    = hex("242933"),
		blood     = hex("bf616a"),
		active    = hex("88c0d0"),
		health    = hex("5f7a4a"),
		friendly  = hex("5f7a4a"),
		hostile   = hex("a3505a"),
		neutral   = hex("94763a"),
		tapped    = hex("4c566a"),
		mana      = hex("5e81ac"),
		rage      = hex("a3505a"),
		energy    = hex("94763a"),
		focus     = hex("a0604a"),
	},
	onedark = {
		amber     = hex("61afef"),   -- blue
		bronze    = hex("5c6370"),
		ink       = hex("d7dae0"),
		umber     = hex("282c34"),
		slot      = hex("1e2127"),
		edge2     = hex("3e4452"),
		edge2iron = hex("3e4452"),
		steel     = hex("3b6ea5"),
		text      = hex("d7dae0"),
		trough    = hex("1e2127"),
		blood     = hex("be5046"),
		active    = hex("61afef"),
		health    = hex("5a8a3e"),
		friendly  = hex("5a8a3e"),
		hostile   = hex("b2474f"),
		neutral   = hex("96763c"),
		tapped    = hex("5c6370"),
		mana      = hex("3b6ea5"),
		rage      = hex("b2474f"),
		energy    = hex("96763c"),
		focus     = hex("a8653a"),
	},
	bw = {
		amber     = hex("b0b0b0"),   -- accent: silver (fills carry white text, so not pure white)
		bronze    = hex("5a5a5a"),
		ink       = hex("f2f2f2"),
		umber     = hex("0e0e0e"),
		slot      = hex("050505"),
		edge2     = hex("3a3a3a"),
		edge2iron = hex("3a3a3a"),
		steel     = hex("4f4f4f"),
		text      = hex("ececec"),
		trough    = hex("050505"),
		blood     = hex("707070"),
		active    = hex("ffffff"),   -- main frames: white
		health    = hex("707070"),
		friendly  = hex("5a5a5a"),   -- greys by "temperature": lighter is more dangerous
		hostile   = hex("8c8c8c"),
		neutral   = hex("727272"),
		tapped    = hex("3a3a3a"),
		mana      = hex("4f4f4f"),
		rage      = hex("6e6e6e"),
		energy    = hex("858585"),
		focus     = hex("7a7a7a"),
	},
}

function A.Style() return (A.db and A.db.style) or "iron" end
-- Iron casing art (bar finials etc.); gold and flat styles use plain frames.
function A.Iron() return A.Style() == "iron" end
-- Flat: 1px borders, no art, no shadows.
function A.Flat() return PALETTES[A.Style()] ~= nil end

-- text sizes go through A.FS so the "Text size" setting scales them all
function A.FS(n)
	local sc = (A.db and A.db.textScale or 100) / 100
	return math.max(6, math.floor((n or 12) * sc + 0.5))
end
A.FONT_TITLE = "Fonts\\MORPHEUS.TTF"
A.FONT_BODY  = "Fonts\\FRIZQT__.TTF"
A.EDGE_GOLD  = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border"
A.WHITE      = "Interface\\Buttons\\WHITE8X8"
A.MEDIA      = "Interface\\AddOns\\OxUI\\Media\\"
A.BAR        = A.MEDIA .. "bar"
A.BLOOD      = A.MEDIA .. "blood"   -- health fills: streaky liquid, greyscale so reaction colors still tint it
A.PARCHMENT  = A.MEDIA .. "parchment"
A.FELT       = A.MEDIA .. "felt"

-- Point the palette, fonts and textures at the chosen style.
-- Four colors that show a style at a glance (panel, accent, fill, rule), for
-- the swatches in the settings' style list.
local BASE = {}
for k, v in pairs(A.C) do BASE[k] = { v[1], v[2], v[3] } end
function A.StyleSwatch(key)
	local pal = PALETTES[key] or {}
	local function c(name)
		if key == "gold" and name == "bronze" then return BASE.gold end
		return pal[name] or BASE[name]
	end
	return { c("umber"), c("amber"), c("steel"), c("bronze") }
end

-- A class's color, following the style (Black'n'White: its brightness in grey)
function A.ClassColor(class)
	local c = (C_ClassColor and C_ClassColor.GetClassColor(class)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
	if not c then return end
	if A.Style() == "bw" then
		local l = 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
		return l, l, l
	end
	return c.r, c.g, c.b
end

function A.ApplyStyle()
	local pal = PALETTES[A.Style()]
	if pal then
		for k, v in pairs(pal) do
			A.C[k] = A.C[k] or {}
			A.C[k][1], A.C[k][2], A.C[k][3] = v[1], v[2], v[3]
		end
	end
	if A.Flat() then
		A.FONT_TITLE = A.MEDIA .. "mono-bold.ttf"
		A.FONT_BODY  = A.MEDIA .. "mono.ttf"
		A.BAR        = A.WHITE
		A.BLOOD      = A.WHITE
		A.PARCHMENT  = A.MEDIA .. A.Style() .. "-title"
		A.FELT       = A.MEDIA .. A.Style() .. "-panel"
	end
end

local defaults = {
	clock24 = true,     -- 24h clock in the minimap footer
	minimapMenu = true, -- the ox on the minimap banner, opens the settings
	coords  = true,     -- coordinates in the minimap footer
	hideBags = true,    -- hide the bag buttons next to the micro menu
	style = "iron",     -- look: "iron" (default), "gold", or a flat theme; see A.STYLES
	bloodHealth = true, -- crimson liquid health fills (reaction shown as a thin top strip)
	barScale = 0.7,     -- action bar size (Edit Mode icon size, steps of 10)
	showEmpty = true,   -- empty action slots drawn faded (false: invisible)
	showKeybinds = true, -- hotkey text on action buttons
	readyFlash = true,  -- flash a button once when its cooldown ends
	consSwap = false,   -- consumables row: left-click coats the off hand
	cdOOC = 55,         -- class panel opacity out of combat, percent (0: hidden)
	modules = { minimap = true, tooltip = true, chat = true, unitframes = true, actionbars = true,
	            tracker = true, meter = true, character = true,
	            xpbar = true, buffs = true, levelup = true, castbar = true, cooldowns = true,
	            skins = true, raidframes = true, nameplates = true, gather = true, combattext = true,
	            loot = true, upcoming = true, luaerrors = true },
	hide = { othercoords = true },   -- Hide anything page (A.HIDEABLE keys)
	np = { width = 124, height = 10, nameSize = 10, healthText = "percent", level = true,
	       classColors = true, cast = true, auras = 5, fade = 70, targetScale = 110,
	       friendlyMode = "name", friendNameSize = 12 },   -- friendly plates: "name" only, "full" plate, or "blizzard"
	tune = {},          -- fine-tuning values that differ from the defaults (A.Tune)
	loot = { window = true, cursor = true, quietAuto = true,             -- loot window
	         feed = true, feedTime = 8, feedMoney = true, feedQuality = 0, -- loot feed (feedQuality: lowest shown)
	         feedPrice = "auction",   -- or "vendor", "none"
	         rolls = true, rollTime = 10,                                  -- roll cards (rollTime: result stays, s)
	         rollList = "hover" },    -- who rolled what: on "hover", or "always"
	ct = {},            -- combat text (CombatText.lua fills its defaults)
	upcoming = { show = "all", ahead = 0, price = true, total = true, chat = false, banner = true },   -- spell book tab (show: "all", "new", "ranks"; ahead: levels, 0 = all)
	raidName = 10,      -- raid frames: name size
	raidBar = "auto",   -- and health bar: "auto" (as the unit frames), "blood", "bar", "flat"
	gatherQuest = true, -- highlight quest objects too
	gatherChest = true, -- and chests
	gatherSize = 100,   -- herb and ore highlight icon size, percent
	gatherRange = 15,   -- herb and ore highlight reach, yards   -- nameplates
	dayNightPaths = {}, -- the day/night disc, wherever this client keeps it
	pos = {},           -- saved positions of movable frames
}

---------------------------------------------------------------------------
-- Building blocks
---------------------------------------------------------------------------

-- A frame that never shows: parent Blizzard pieces here to retire them for good,
-- so a later :Show() from Blizzard code cannot bring them back.
A.hider = CreateFrame("Frame")
A.hider:Hide()

-- Retired things stay retired: if Blizzard re-parents one later, it goes back.
function A.Retire(obj)
	if not obj then return end
	local protected = obj.IsProtected and obj:IsProtected()
	if protected and InCombatLockdown() then return end
	-- remember where it lived, so A.Unretire can put it back
	if obj.GetParent and obj:GetParent() ~= A.hider then
		obj.oxHome = obj:GetParent()
		obj.oxWasShown = obj.IsShown and obj:IsShown()
	end
	if obj.SetParent then obj:SetParent(A.hider) end
	if obj.Hide then obj:Hide() end
	if obj.SetParent then
		obj.oxRetired = true
		if not obj.oxHooked then
			obj.oxHooked = true
			hooksecurefunc(obj, "SetParent", function(o, p)
				if o.oxRetired and p ~= A.hider and not (protected and InCombatLockdown()) then o:SetParent(A.hider) end
			end)
		end
	end
end

-- Bring a retired frame back to where it lived. false: it can't be done now
-- (protected, in combat) or it was never retired by us.
function A.Unretire(obj)
	if not (obj and obj.oxRetired) then return true end
	if obj.IsProtected and obj:IsProtected() and InCombatLockdown() then return false end
	obj.oxRetired = false
	local home = obj.oxHome or UIParent
	obj:SetParent(home)
	if obj.oxWasShown and obj.Show then obj:Show() end
	return true
end

-- Strip: aged paper (Media\\parchment) with a bronze rule along one edge.
function A.Parchment(frame, ruleEdge, sublevel)
	local bg = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel or 0)
	bg:SetAllPoints()
	bg:SetTexture(A.PARCHMENT)
	if ruleEdge then
		local rule = frame:CreateTexture(nil, "BORDER")
		rule:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 1)
		rule:SetHeight(2)
		rule:SetPoint(ruleEdge .. "LEFT")
		rule:SetPoint(ruleEdge .. "RIGHT")
	end
	return bg
end

-- OxUI frame: thin beveled gold border drawn from Media\frame-plain.tga.
-- `size` is the corner size on screen; the gold band is about 5/16 of it.
-- SetBackdropBorderColor tints it; passing the palette gold means "no tint".
-- Hierarchy: main containers get the full gold frame plus a drop shadow; small
-- things (plain) get a muted bronze edge so they recede behind them.
local FrameMixin = {}
function FrameMixin:SetBackdropBorderColor(r, g, b, a)
	if r == A.C.gold[1] and g == A.C.gold[2] and b == A.C.gold[3] then
		if A.Flat() then
			r, g, b = unpack(self.plain and A.C.edge2 or A.C.active)
		else
			r, g, b = unpack(self.plain and (A.Iron() and A.C.edge2iron or A.C.edge2) or { 1, 1, 1 })
		end
	end
	for _, t in ipairs(self.pieces) do t:SetVertexColor(r, g, b, a or 1) end
end

-- Soft shadow ring around a main frame, drawn on the parent's background layer
-- so it sits under the content; its center is clear.
local function dropShadow(parent, f)
	local file, c, S = A.MEDIA .. "shadow", 0.25, 14
	local function piece(l, r, t, b)
		local x = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
		x:SetTexture(file)
		x:SetTexCoord(l, r, t, b)
		return x
	end
	local tl, tr = piece(0, c, 0, c), piece(1 - c, 1, 0, c)
	local bl, br = piece(0, c, 1 - c, 1), piece(1 - c, 1, 1 - c, 1)
	for _, x in ipairs({ tl, tr, bl, br }) do x:SetSize(S, S) end
	tl:SetPoint("TOPLEFT", f, "TOPLEFT", -9, 7)
	tr:SetPoint("TOPRIGHT", f, "TOPRIGHT", 9, 7)
	bl:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -9, -11)
	br:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 9, -11)
	local top, bottom = piece(c, 1 - c, 0, c), piece(c, 1 - c, 1 - c, 1)
	top:SetPoint("TOPLEFT", tl, "TOPRIGHT"); top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
	bottom:SetPoint("TOPLEFT", bl, "TOPRIGHT"); bottom:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
	local left, right = piece(0, c, c, 1 - c), piece(1 - c, 1, c, 1 - c)
	left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT"); left:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
	right:SetPoint("TOPLEFT", tr, "BOTTOMLEFT"); right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
end

function A.Frame(parent, size, plain)
	local f = CreateFrame("Frame", nil, parent)
	f:EnableMouse(false)
	Mixin(f, FrameMixin)
	f.plain = plain
	if A.Flat() then
		-- four 1px lines on the edges, no art, no shadow
		local function line()
			local x = f:CreateTexture(nil, "BORDER")
			x:SetColorTexture(1, 1, 1, 1)
			return x
		end
		local t, b, l, r = line(), line(), line(), line()
		t:SetPoint("TOPLEFT"); t:SetPoint("TOPRIGHT"); t:SetHeight(1)
		b:SetPoint("BOTTOMLEFT"); b:SetPoint("BOTTOMRIGHT"); b:SetHeight(1)
		l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(1)
		r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT"); r:SetWidth(1)
		f.pieces = { t, b, l, r }
		f:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
		return f
	end
	-- one art for all frames (the corner studs were dropped); main frames stay
	-- full gold with a shadow, small ones are tinted bronze
	local file = A.MEDIA .. (A.Iron() and "frame-iron" or "frame-plain")
	local c = 0.25
	local function piece(l, r, t, b)
		local x = f:CreateTexture(nil, "BORDER")
		x:SetTexture(file)
		x:SetTexCoord(l, r, t, b)
		return x
	end
	local tl, tr = piece(0, c, 0, c), piece(1 - c, 1, 0, c)
	local bl, br = piece(0, c, 1 - c, 1), piece(1 - c, 1, 1 - c, 1)
	for _, x in ipairs({ tl, tr, bl, br }) do x:SetSize(size, size) end
	tl:SetPoint("TOPLEFT"); tr:SetPoint("TOPRIGHT"); bl:SetPoint("BOTTOMLEFT"); br:SetPoint("BOTTOMRIGHT")
	local top, bottom = piece(c, 1 - c, 0, c), piece(c, 1 - c, 1 - c, 1)
	top:SetPoint("TOPLEFT", tl, "TOPRIGHT"); top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
	bottom:SetPoint("TOPLEFT", bl, "TOPRIGHT"); bottom:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
	local left, right = piece(0, c, c, 1 - c), piece(1 - c, 1, c, 1 - c)
	left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT"); left:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
	right:SetPoint("TOPLEFT", tr, "BOTTOMLEFT"); right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
	f.pieces = { tl, tr, bl, br, top, bottom, left, right }
	if plain then
		f:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	else
		dropShadow(parent, f)
	end
	return f
end

-- Panel fill: dark leather-brown art, darker toward the edges like an inset.
function A.Panel(frame, alpha, sublevel)
	local t = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel or -7)
	t:SetTexture(A.FELT)
	t:SetAlpha(alpha or 1)
	return t
end

-- Motion: panels fade in (180ms) and out a little faster (120ms).
function A.FadeIn(f, d)
	if f:IsShown() and f:GetAlpha() >= 1 then return end
	if UIFrameFadeIn then
		UIFrameFadeIn(f, d or 0.18, 0, 1)
	end
	f:Show()
end

function A.FadeOut(f, d)
	if not f:IsShown() then return end
	if UIFrameFade then
		UIFrameFade(f, { mode = "OUT", timeToFade = d or 0.12, startAlpha = f:GetAlpha(), endAlpha = 0,
			finishedFunc = function() f:Hide(); f:SetAlpha(1) end })
	else
		f:Hide()
	end
end

-- How far outside the content a frame of `size` should sit so its band
-- just overlaps the content edge.
function A.Outset(size)
	if A.Flat() then return 1 end
	return math.max(1, math.floor(size * 5 / 16 + 0.5) - 1)
end

-- Frame wrapped around `around`.
function A.Wrap(parent, around, size, plain)
	local f = A.Frame(parent, size, plain)
	local o = A.Outset(size)
	f:SetPoint("TOPLEFT", around, "TOPLEFT", -o, o)
	f:SetPoint("BOTTOMRIGHT", around, "BOTTOMRIGHT", o, -o)
	return f
end

-- Forged bar casing: iron band with spear-point finials at both ends, laid
-- around a status bar. The art's trough is 12 of its 32 rows; everything
-- scales with the bar's height.
-- Pass `h` when the bar is not placed yet: an unplaced bar can report a bogus
-- (even negative) height, which flips the casing off the bar.
function A.BarCase(bar, parent, h)
	h = h or bar:GetHeight()
	if not h or h <= 0 then h = 12 end
	local f = CreateFrame("Frame", nil, parent or bar)
	f:EnableMouse(false)
	f:SetFrameLevel(bar:GetFrameLevel() + 3)
	local function piece(name)
		local t = f:CreateTexture(nil, "OVERLAY")
		t:SetTexture(A.MEDIA .. name)
		return t
	end
	local l, r, m = piece("barcap-left"), piece("barcap-right"), piece("bar-mid")
	m:SetPoint("TOPLEFT", l, "TOPRIGHT")
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
	m:SetTexCoord(0.25, 0.75, 0, 1)
	f.pieces = { l, r, m }
	-- the casing is drawn for one bar height; this redraws it for another
	function f.SetBarHeight(hh)
		local kk = (hh and hh > 0 and hh or 12) / 12
		local cap = 32 * kk
		l:SetSize(cap, cap); r:SetSize(cap, cap)
		l:ClearAllPoints(); r:ClearAllPoints()
		l:SetPoint("TOPLEFT", bar, "TOPLEFT", -23 * kk, 10 * kk)
		r:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 23 * kk, 10 * kk)
	end
	f.SetBarHeight(h)
	return f
end

function A.Ink(fs)
	fs:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
	if A.Flat() then
		fs:SetShadowColor(0, 0, 0, 0.6)
		fs:SetShadowOffset(1, -1)
		return
	end
	fs:SetShadowColor(1, 0.95, 0.82, 0.35)
	fs:SetShadowOffset(0.6, -0.6)
end

function A.Print(msg)
	print("|cffffb84dOxUI|r " .. msg)
end

---------------------------------------------------------------------------
-- Frames and their addresses
---------------------------------------------------------------------------
-- Big containers that must never be retired whole.
local NEVER = {}
local function never(f)
	if not next(NEVER) then
		for _, x in ipairs({ UIParent, WorldFrame, Minimap, MinimapCluster, ChatFrame1, MainActionBar or MainMenuBar }) do
			if x then NEVER[x] = true end
		end
	end
	return NEVER[f]
end

-- A frame's address: its name, or its parent's address plus the key it is
-- stored under (e.g. "MinimapCluster.GameTimeFrame"), for unnamed buttons.
local function pathOf(f, depth)
	depth = depth or 0
	if not f or depth > 6 then return end
	local name = f.GetName and f:GetName()
	if name then return name end
	local p = f.GetParent and f:GetParent()
	if not p then return end
	for k, v in pairs(p) do
		if v == f and type(k) == "string" then
			local pp = pathOf(p, depth + 1)
			return pp and (pp .. "." .. k)
		end
	end
end

local function resolve(path)
	local obj = _G
	for key in path:gmatch("[^%.]+") do
		obj = type(obj) == "table" and obj[key] or nil
	end
	return obj
end

A.PathOf, A.Resolve = pathOf, resolve

---------------------------------------------------------------------------
-- Hide anything: the catalog behind the settings page of that name. Each entry
-- names the frames to retire; A.db.hide[key] = true hides them. Bringing one
-- back needs a reload (a retired frame has left the UI). Entries with `flag`
-- are read by their part instead (the combat icon, say).
---------------------------------------------------------------------------
local function cl() return MinimapCluster end
A.HIDEABLE = {
	{ section = "Minimap" },
	{ key = "minimap", label = "The whole minimap", flag = true,
	  tip = "With its zone banner, clock and coordinates, the micro menu under it and the addon drawer." },
	{ key = "othercoords", label = "Other addons' coordinates", flag = true,
	  tip = "Coordinate text another addon or the game puts on the minimap, next to OxUI's own." },
	{ key = "tracking", label = "Tracking button", frames = function() return { cl() and cl().Tracking, MiniMapTracking } end },
	{ key = "mail", label = "Mail icon", frames = function()
		local ind = cl() and cl().IndicatorFrame
		return { ind and ind.MailFrame, MiniMapMailFrame }
	end },
	{ key = "drawer", label = "Addon button drawer (the arrow)", frames = function() return { OxUIDrawerTab } end },
	{ key = "micro", label = "Micro menu under the minimap", frames = function() return { OxUIMicroMenu } end },
	{ key = "bags", label = "Bag buttons", get = function() return A.db.hideBags end, set = function(v) A.db.hideBags = v end },

	{ section = "Screen" },
	{ key = "zonetext", label = "Zone name in the middle of the screen", frames = function() return { ZoneTextFrame, SubZoneTextFrame } end },
	{ key = "errors", label = "Red error messages (\"Not enough energy\")", flag = true,
	  tip = "Quest progress messages still show." },
	{ key = "talkinghead", label = "Talking heads", frames = function() return { TalkingHeadFrame } end },
	{ key = "bossbanner", label = "Boss loot banner", frames = function() return { BossBanner } end },
	{ key = "loc", label = "Loss of control alert (stuns, fears)", frames = function() return { LossOfControlFrame } end },
	{ key = "durability", label = "Armor durability figure", frames = function() return { DurabilityFrame } end },
	{ key = "raidmanager", label = "Raid manager tab (left edge)", frames = function() return { CompactRaidFrameManager } end },
	{ key = "tracker", label = "Quest tracker", frames = function() return { ObjectiveTrackerFrame } end },

	{ section = "Action bars and chat" },
	{ key = "bararts", label = "Action bar background art", frames = function()
		local m = MainActionBar or MainMenuBar
		return { m and m.BorderArt, m and m.Background, MainMenuBarArtFrameBackground }
	end },
	{ key = "chatbuttons", label = "Chat side buttons (menu, channels, social)", frames = function()
		return { ChatFrameMenuButton, ChatFrameChannelButton, QuickJoinToastButton }
	end },
	{ key = "combaticon", label = "Combat icon on your portrait", flag = true },
	{ key = "pvpicon", label = "PvP badge on your portrait", flag = true },
}

-- A debuff of yours (or your pet's)? Read through "HARMFUL", not "HARMFUL|PLAYER":
-- this server often doesn't say who cast a debuff, and the PLAYER filter then
-- drops yours too. Unknown caster counts as yours.
local MINE = { player = true, pet = true, vehicle = true }
function A.MyDebuff(d)
	if not d then return false end
	local ok, mine = pcall(function()
		if d.isFromPlayerOrPlayerPet then return true end
		local src = d.sourceUnit
		if src == nil then return true end
		return MINE[src] == true
	end)
	return not ok or mine   -- unreadable: show it
end

-- One aura, or nil, true when the client won't let addon code read auras right
-- now (secret in combat: a direct call would throw "Auras cannot be accessed").
-- Aura rows the game fills itself (the way Plater does it). Addon code can't
-- read auras in combat on this client, but an AuraContainer made from
-- CustomAuraContainerTemplate is filled by the client, so nothing is read here.
-- o: filter, w, h, max, gap, left (grow leftward), down (grow downward),
--    anchor, tooltip. Returns the container, or nil where the client lacks it.
A.HAS_AURA_CONTAINER = C_XMLUtil and C_XMLUtil.GetTemplateInfo
	and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate") and true or false

local function skinAuraButton(b, o)
	local function try(fn, ...) if fn then pcall(fn, ...) end end
	try(b.SetMouseMotionEnabled, b, o.tooltip and true or false)
	b:SetSize(o.w, o.h)   -- the client doesn't size them; unsized they are 0x0
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetAllPoints()
	local crop = (1 - (o.h / o.w)) / 2 * 0.84
	b.Icon:SetTexCoord(0.08, 0.92, 0.08 + crop, 0.92 - crop)
	try(b.SetIcon, b, b.Icon)
	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints()
	cd:EnableMouse(false)
	if cd.EnableMouseMotion then cd:EnableMouseMotion(false) end
	try(cd.SetDrawEdge, cd, false)
	try(cd.SetDrawBling, cd, false)
	try(cd.SetReverse, cd, true)
	try(cd.SetHideCountdownNumbers, cd, o.numbers == false)
	b.Cooldown = cd
	try(b.SetDurationCooldown, b, cd)
	local e = A.Frame(b, 8, true)
	e:SetPoint("TOPLEFT", -1, 1)
	e:SetPoint("BOTTOMRIGHT", 1, -1)
	e:SetFrameLevel(cd:GetFrameLevel() + 1)
	b.Count = e:CreateFontString(nil, "OVERLAY")
	b.Count:SetFont(A.FONT_BODY, A.FS(o.countSize or 8), "OUTLINE")
	b.Count:SetPoint("BOTTOMRIGHT", 1, -1)
	try(b.SetApplicationCount, b, b.Count)
end

function A.AuraContainer(parent, o)
	if not A.HAS_AURA_CONTAINER then return end
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	if not ok or not c then
		if not ok then A.LogError("aura row", c) end
		return
	end
	c:SetSize(1, 1)
	c.oxButtons, c.oxOpts = {}, o
	local layout = {
		elementSpacing = o.gap or 3, lineSpacing = 3, groupLineSpacing = 3,
		elementWidth = o.w, elementHeight = o.h, maximumLineSize = math.huge,
	}
	local okG, err = pcall(function()
		c:AddAuraGroup("ox", o.filter, {
			maxFrameCount = o.max or 8,
			sortMethod = AuraContainerSortMethod and AuraContainerSortMethod.Expiration,
			sortDirection = AuraContainerSortDirection and AuraContainerSortDirection.Normal,
			initializeFrame = function(b)
				skinAuraButton(b, o)
				c.oxButtons[#c.oxButtons + 1] = b
			end,
			layout = layout,
		})
		c:SetAuraGroupLayout("ox", layout)
		if c.SetAuraGroupFilterString then c:SetAuraGroupFilterString("ox", o.filter) end
		if c.SetAuraGroupMaxFrameCount then c:SetAuraGroupMaxFrameCount("ox", o.max or 8) end
		c:SetAuraGroupEnabled("ox", true)   -- groups start switched off
		local FD = AnchorUtil.FlowDirection
		c:SetFlowLayoutAnchorPoint(o.anchor or "BOTTOMLEFT")
		c:SetFlowLayoutGrowthDirection(o.left and FD.Left or FD.Right, o.down and FD.Down or FD.Up)
		c:SetFlowLayoutMaximumLineSize(o.lineSize or math.huge)
	end)
	if not okG then
		A.LogError("aura row", err)
		return
	end
	c:SetEnabled(false)
	c:Hide()
	A.auraRows = A.auraRows or setmetatable({}, { __mode = "k" })
	A.auraRows[c] = o.filter
	-- new icon size and count, applied to the buttons already made too
	function c.oxResize(w, h, max)
		o.w, o.h, o.max = w, h, max or o.max
		layout.elementWidth, layout.elementHeight = w, h
		pcall(c.SetAuraGroupLayout, c, "ox", layout)
		if c.SetAuraGroupMaxFrameCount then pcall(c.SetAuraGroupMaxFrameCount, c, "ox", o.max or 8) end
		local crop = (1 - (h / w)) / 2 * 0.84
		for _, b in ipairs(c.oxButtons) do
			b:SetSize(w, h)
			if b.Icon then b.Icon:SetTexCoord(0.08, 0.92, 0.08 + crop, 0.92 - crop) end
		end
		if c.oxUnit then pcall(c.UpdateAllAuras, c) end
	end
	-- point it at a unit (nil switches it off)
	function c.oxSetUnit(unit)
		if not unit then
			pcall(c.SetEnabled, c, false)
			c:Hide()
			c.oxUnit = nil
		elseif c.oxUnit == unit then
			pcall(c.UpdateAllAuras, c)
			c:Show()
		else
			pcall(c.SetEnabled, c, true)
			pcall(c.SetUnit, c, unit)
			c.oxUnit = unit
			c:Show()
		end
	end
	return c
end

function A.AuraByIndex(unit, i, filter)
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
	local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
	if not ok then return nil, true end
	return d
end

-- All auras of a unit matching filter, as a list (up to max), trying in turn the
-- ways this client may allow addon code to read them; in combat some are
-- blocked. Returns list, how (the way that worked, for /ox auratest).
local auraWay = {}   -- unit kind -> the way that worked last
local function byIndex(unit, filter, max)
	local list = {}
	for i = 1, max do
		local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
		if not ok then return nil end
		if not d then break end
		list[#list + 1] = d
	end
	return list
end
local function bySlots(unit, filter, max)
	if not (C_UnitAuras.GetAuraSlots and C_UnitAuras.GetAuraDataBySlot) then return nil end
	local ok, res = pcall(function() return { select(2, C_UnitAuras.GetAuraSlots(unit, filter, max)) } end)
	if not ok then return nil end
	local list = {}
	for _, slot in ipairs(res) do
		local okD, d = pcall(C_UnitAuras.GetAuraDataBySlot, unit, slot)
		if not okD then return nil end
		if d then list[#list + 1] = d end
	end
	return list
end
local function byList(unit, filter, max)
	local fn = C_UnitAuras.GetUnitAuras
	if not fn then return nil end
	local ok, res = pcall(fn, unit, filter, max)
	if not ok or type(res) ~= "table" then return nil end
	return res
end
local function byIDs(unit, filter, max)
	local fn = C_UnitAuras.GetUnitAuraInstanceIDs
	if not (fn and C_UnitAuras.GetAuraDataByAuraInstanceID) then return nil end
	local ok, ids = pcall(fn, unit, filter, max)
	if not ok or type(ids) ~= "table" then return nil end
	local list = {}
	for _, id in ipairs(ids) do
		local okD, d = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, id)
		if not okD then return nil end
		if d then list[#list + 1] = d end
	end
	if #ids > 0 and #list == 0 then return nil end   -- there are auras, but not for us
	return list
end
A.AURA_WAYS = {
	{ "index", byIndex }, { "list", byList }, { "ids", byIDs }, { "slots", bySlots },
}
local refused = {}   -- unit kind -> when to ask again, after every way was blocked
function A.UnitAuras(unit, filter, max)
	if not C_UnitAuras then return {}, nil end
	max = max or 40
	local key = (unit:match("^%a+") or unit) .. filter
	-- blocked a moment ago in this fight: the answer won't differ on the next event
	local fight = InCombatLockdown()
	if fight and refused[key] and GetTime() < refused[key] then return {}, nil end
	local last = auraWay[key]
	if last then
		local list = last[2](unit, filter, max)
		if list then return list, last[1] end
	end
	for _, w in ipairs(A.AURA_WAYS) do
		local list = w ~= last and w[2](unit, filter, max)
		if list then
			auraWay[key] = w
			return list, w[1]
		end
		-- only your own debuffs may be open in combat: that filter too. A stopgap: not
		-- remembered, or it would stick out of combat
		if filter == "HARMFUL" then
			list = w[2](unit, "HARMFUL|PLAYER", max)
			if list then return list, w[1] .. "+player" end
		end
	end
	if fight then refused[key] = GetTime() + 1 end
	return {}, nil
end

-- Reports for bug hunting: kept in the saved settings (OxUIDB.reports), which the
-- game writes to WTF/.../SavedVariables/OxUI.lua on /reload or logout.
function A.Report(name, lines)
	A.db.reports = A.db.reports or {}
	local list = A.db.reports[name] or {}
	A.db.reports[name] = list
	list[#list + 1] = { time = date("%Y-%m-%d %H:%M:%S"), lines = lines }
	while #list > 10 do table.remove(list, 1) end
end

-- /ox auratest: what each way gives on your target right now
function A.AuraTest()
	local unit = UnitExists("target") and "target" or "player"
	local lines = {}
	local function out(l) lines[#lines + 1] = l; print(l) end
	local okN, tname = pcall(UnitName, unit)
	if not okN or (issecretvalue and issecretvalue(tname)) then tname = "?" end
	out(("aura test on %s %s (%s combat)"):format(unit, tostring(tname), InCombatLockdown() and "in" or "out of"))
	local names = {}
	for k, v in pairs(C_UnitAuras or {}) do if type(v) == "function" then names[#names + 1] = k end end
	table.sort(names)
	out("  C_UnitAuras: " .. table.concat(names, ", "))
	for _, filter in ipairs({ "HARMFUL", "HARMFUL|PLAYER", "HELPFUL" }) do
		for _, w in ipairs(A.AURA_WAYS) do
			local ok, list = pcall(w[2], unit, filter, 40)
			local res
			if not ok then res = "error: " .. tostring(list)
			elseif list == nil then
				-- the raw call, to see the client's own words
				local raw = { index = function() return C_UnitAuras.GetAuraDataByIndex(unit, 1, filter) end,
					list = function() return C_UnitAuras.GetUnitAuras(unit, filter, 40) end,
					ids = function() return C_UnitAuras.GetUnitAuraInstanceIDs(unit, filter, 40) end,
					slots = function() return C_UnitAuras.GetAuraSlots(unit, filter, 40) end }
				local okR, err = pcall(raw[w[1]])
				res = "blocked: " .. (okR and "no error (returned nothing usable)" or tostring(err):gsub("^.-:%d+: ", ""))
			else
				local parts = {}
				for i, d in ipairs(list) do
					if i > 6 then break end
					local okD, desc = pcall(function()
						local n = d.name
						if issecretvalue and issecretvalue(n) then n = "<secret>" end
						local mine = d.isFromPlayerOrPlayerPet
						if issecretvalue and issecretvalue(mine) then mine = "<secret>" end
						return tostring(n) .. " mine=" .. tostring(mine)
					end)
					parts[#parts + 1] = okD and desc or "<unreadable>"
				end
				res = #list .. " aura(s)" .. (#parts > 0 and (": " .. table.concat(parts, "; ")) or "")
			end
			out(("  %-15s %-6s %s"):format(filter, w[1], res))
		end
	end
	if A.CombatLog then lines[#lines + 1] = "  combat log: " .. A.CombatLog.Status() end
	-- the client-filled rows (A.AuraContainer)
	lines[#lines + 1] = "  aura rows: template " .. tostring(A.HAS_AURA_CONTAINER)
	for c, filter in pairs(A.auraRows or {}) do
		local okK, kids = pcall(function() return select("#", c:GetChildren()) end)
		local okW, w, h = pcall(function() return c:GetSize() end)
		local vis = c:IsVisible()
		local shownKids = 0
		if okK then
			for _, k in ipairs({ c:GetChildren() }) do if k:IsShown() then shownKids = shownKids + 1 end end
		end
		lines[#lines + 1] = ("    %s unit=%s visible=%s buttons=%s shown=%d size=%s"):format(filter,
			tostring(c.oxUnit), tostring(vis), okK and tostring(kids) or "?", shownKids,
			okW and (tostring(w) .. "x" .. tostring(h)) or "?")
	end
	A.Report("auratest", lines)
	A.AuraWatch(unit)
end

-- After /ox auratest: what the aura events themselves carry (the data in the
-- event may be open when the lookups are blocked). Any enemy counts: your
-- target and every nameplate, mob after mob, until 40 events or 3 minutes.
local watch
function A.AuraWatchStop() if watch and watch.finish then watch.finish() end end
function A.AuraWatch(unit)
	if not watch then
		watch = CreateFrame("Frame")
		watch:SetScript("OnEvent", function(self, _, u, info)
			if not self.lines then return end
			if type(u) ~= "string" or not (u == "target" or u:find("^nameplate")) then return end
			if #self.lines >= 40 then self.finish() return end
			local function sec(v) return issecretvalue and issecretvalue(v) end
			local l = ("%s UNIT_AURA %s"):format(date("%H:%M:%S"), tostring(u))
			if type(info) ~= "table" then
				l = l .. " info=" .. type(info)
			else
				local function n(t)
					local ok, c = pcall(function() return #(t or {}) end)
					return ok and tostring(c) or "<secret>"
				end
				l = l .. (" full=%s added=%s updated=%s removed=%s"):format(tostring(info.isFullUpdate),
					n(info.addedAuras), n(info.updatedAuraInstanceIDs), n(info.removedAuraInstanceIDs))
				local okA, added = pcall(function() local t = {} for _, d in ipairs(info.addedAuras or {}) do t[#t + 1] = d end return t end)
				for _, d in ipairs(okA and added or {}) do
					local okD, desc = pcall(function()
						local n = sec(d.name) and "<secret>" or tostring(d.name)
						local ic = sec(d.icon) and "<secret>" or tostring(d.icon)
						local id = sec(d.auraInstanceID) and "<secret>" or tostring(d.auraInstanceID)
						local harm = sec(d.isHarmful) and "<secret>" or tostring(d.isHarmful)
						local mine = sec(d.isFromPlayerOrPlayerPet) and "<secret>" or tostring(d.isFromPlayerOrPlayerPet)
						return ("%s icon=%s id=%s harmful=%s mine=%s"):format(n, ic, id, harm, mine)
					end)
					l = l .. "\n    + " .. (okD and desc or ("<unreadable: " .. tostring(desc) .. ">"))
					-- and whether the lookup by that id works
					local okI, d2 = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, u, d.auraInstanceID)
					l = l .. ("  byID=%s"):format(okI and (d2 and "ok" or "nil") or ("error: " .. tostring(d2):gsub("^.-:%d+: ", "")))
				end
			end
			self.lines[#self.lines + 1] = l
		end)
	end
	watch.lines = {}
	local run = {}
	watch.run = run
	function watch.finish()
		if watch.run ~= run then return end   -- an older watch's timer
		watch.run = nil
		watch:UnregisterAllEvents()
		A.Report("aurawatch", watch.lines)
		A.Print(("aura watch done (%d events); /reload to save it."):format(#watch.lines))
		watch.lines = nil
	end
	watch:UnregisterAllEvents()
	watch:RegisterEvent("UNIT_AURA")
	A.Print("watching aura events on any enemy (up to 40, or 3 minutes); just play normally. /ox auratest stop ends it early.")
	C_Timer.After(180, watch.finish)
end

function A.Hidden(key) return A.db and A.db.hide and A.db.hide[key] == true end

-- Bring back one catalog entry's frames.
-- Returns false when something has to wait for a reload.
function A.UnhideEntry(key)
	for _, e in ipairs(A.HIDEABLE) do
		if e.key == key and e.frames then
			local ok, list = pcall(e.frames)
			local all = true
			for _, fr in pairs(ok and list or {}) do
				if type(fr) == "table" and fr.GetObjectType then all = A.Unretire(fr) and all end
			end
			return all
		end
	end
	return false
end
-- Hide anything entries their part reads (flag = true, or get/set): shown or
-- hidden again at once where the part allows. Returns false when a reload is needed.
function A.RefreshFlag(key)
	local hidden = A.Hidden(key)
	if key == "minimap" then
		if InCombatLockdown() then return false end
		if hidden then A.ApplyHides() return true end
		for _, fr in ipairs({ MinimapCluster, Minimap }) do if fr then fr:Show() end end
		return true
	elseif key == "othercoords" then
		local fn = hidden and A.HideOtherCoords or not hidden and A.ShowOtherCoords
		if not fn then return false end
		return fn() ~= false
	elseif key == "pvpicon" then
		if A.UpdatePvPIcon then A.UpdatePvPIcon() return true end
		return false
	elseif key == "combaticon" then
		local f = _G.OxUI_player
		if f and f.combat and hidden then f.combat:Hide() end
		return true   -- read at the next change of combat
	elseif key == "errors" then
		A.ApplyHides()
		return true
	elseif key == "bags" then
		return A.ApplyBags and A.ApplyBags() or false
	end
	return false
end

function A.ApplyHides()
	if InCombatLockdown() then return end
	for _, e in ipairs(A.HIDEABLE) do
		if e.frames and A.Hidden(e.key) then
			local ok, list = pcall(e.frames)
			for _, fr in pairs(ok and list or {}) do
				if type(fr) == "table" and fr.GetObjectType and not never(fr) then A.Retire(fr) end
			end
		end
	end
	-- the minimap block: map, banner, footer, micro menu and drawer all hang off Minimap
	if A.Hidden("minimap") then
		for _, fr in ipairs({ Minimap, MinimapCluster }) do
			if fr then
				fr:Hide()
				if not fr.oxKeepHidden then
					fr.oxKeepHidden = true
					hooksecurefunc(fr, "Show", function(self) if A.Hidden("minimap") then self:Hide() end end)
				end
			end
		end
	end
	if UIErrorsFrame then
		-- only switched back on if OxUI switched them off: another addon may have silenced them
		if A.Hidden("errors") then
			UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
			A.errorsOff = true
		elseif A.errorsOff then
			UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
			A.errorsOff = nil
		end
	end
end

do
	local w = CreateFrame("Frame")
	w:RegisterEvent("PLAYER_ENTERING_WORLD")
	w:RegisterEvent("ADDON_LOADED")   -- talking heads and friends load later
	w:RegisterEvent("PLAYER_REGEN_ENABLED")
	w:SetScript("OnEvent", function(_, e)
		if not A.db then return end
		if e == "PLAYER_ENTERING_WORLD" then
			A.ApplyHides()
			C_Timer.After(2, A.ApplyHides)
		else
			C_Timer.After(0.1, A.ApplyHides)
		end
	end)
end

-- /ox what: what is under the mouse, for reporting.
function A.WhatUnderMouse()
	local f = GetMouseFoci and GetMouseFoci()[1] or (GetMouseFocus and GetMouseFocus())
	local function art(r)
		if not (r and r.IsObjectType and r:IsObjectType("Texture")) then return end
		local a = r.GetAtlas and r:GetAtlas()
		local t = r.GetTextureFilePath and r:GetTextureFilePath() or r:GetTexture()
		return (a and ("atlas " .. tostring(a)) or "") .. (t and (" file " .. tostring(t)) or "")
	end
	-- on the minimap: also list everything drawn there under the cursor, even what
	-- doesn't catch the mouse (addon pins, art laid on the map)
	if f == Minimap or f == MinimapCluster or not f or f == WorldFrame then
		local found, seen = 0, {}
		local function over(o)
			local ok, hit = pcall(o.IsMouseOver, o)
			return ok and hit and o:IsVisible()
		end
		local function scan(fr, depth)
			if depth > 5 or seen[fr] or found >= 12 then return end
			seen[fr] = true
			if fr ~= Minimap and fr ~= MinimapCluster and over(fr) then
				local w, h = fr:GetSize()
				local line = "  " .. (pathOf(fr) or "(no name)") .. "  [" .. fr:GetObjectType() .. format(" %dx%d]", w or 0, h or 0)
				local p = fr:GetParent()
				line = line .. " in " .. (p and pathOf(p) or "?")
				for _, r in ipairs({ fr:GetRegions() }) do
					local s = art(r)
					if s and s ~= "" then line = line .. "  " .. s break end
				end
				print(line); found = found + 1
			end
			if fr.GetRegions then
				for _, r in ipairs({ fr:GetRegions() }) do
					if found < 12 and r:IsObjectType("Texture") and over(r) and r:GetAlpha() > 0 then
						local w, h = r:GetSize()
						if (w or 0) < 120 then   -- skip the map's own big layers
							print("  texture of " .. (pathOf(fr) or "(no name)") .. format(" %dx%d", w or 0, h or 0) .. "  " .. (art(r) or ""))
							found = found + 1
						end
					end
				end
			end
			for _, c in ipairs({ fr:GetChildren() }) do scan(c, depth + 1) end
		end
		A.Print("on the minimap under the mouse:")
		scan(Minimap, 0)
		if MinimapCluster then scan(MinimapCluster, 0) end
		-- pins some addons park on UIParent over the map
		for _, c in ipairs({ UIParent:GetChildren() }) do
			if found < 12 and c ~= MinimapCluster and over(c) then
				local w, h = c:GetSize()
				if (w or 0) < 80 then scan(c, 4) end
			end
		end
		if found == 0 then print("  nothing but the map itself: the game draws that icon (not an addon)") end
		return
	end
	A.Print("under the mouse:")
	local depth = 0
	while f and depth < 6 do
		local line = "  " .. (pathOf(f) or "(no name)") .. "  [" .. f:GetObjectType() .. "]"
		if f.GetRegions then
			for _, r in ipairs({ f:GetRegions() }) do
				local s = art(r)
				if s and s ~= "" then line = line .. "  " .. s break end
			end
		end
		print(line)
		if f == UIParent or f == Minimap then break end
		f = f.GetParent and f:GetParent()
		depth = depth + 1
	end
end

---------------------------------------------------------------------------
-- Fine-tuning: the small numbers of every part (sizes, gaps, fonts, opacity)
-- as settings. A part declares them at file load and reads them when it
-- builds; the settings window lists them on the part's page.
--   A.Tunable(page, key, label, default, min, max, step, opts)
--     opts.fmt   function(v) -> text      opts.live  function(v): applied now
--                                          (no live, or it returns false: reload)
--   A.Tune(key) -> the saved value or the default
---------------------------------------------------------------------------
A.TUNABLES = {}   -- [page name] = { spec, ... } in declaration order
local tuneDefault = {}

function A.Tunable(page, key, label, default, min, max, step, opts)
	A.TUNABLES[page] = A.TUNABLES[page] or {}
	local spec = { key = key, label = label, default = default, min = min, max = max, step = step or 1 }
	if opts then for k, v in pairs(opts) do spec[k] = v end end
	table.insert(A.TUNABLES[page], spec)
	tuneDefault[key] = default
end

function A.Tune(key)
	local v = A.db and A.db.tune and A.db.tune[key]
	if v == nil then return tuneDefault[key] end
	return v
end

function A.SetTune(key, v)
	A.db.tune = A.db.tune or {}
	A.db.tune[key] = (v ~= tuneDefault[key]) and v or nil
end

-- Apply a changed value now. true: done; false: it needs a reload (no live
-- function, it failed, or it returned false because it can't apply now).
function A.ApplyTune(spec, v)
	if not spec.live then return false end
	local ok, r = pcall(spec.live, v)
	if not ok then A.LogError("fine-tuning " .. spec.key, r) return false end
	return r ~= false
end

-- percent helpers for opacity / scale sliders
A.PCT = function(v) return v .. "%" end
A.PX  = function(v) return v .. " px" end

---------------------------------------------------------------------------
-- Samples beside the settings window (a part's Preview button). They close
-- with the window, by a second click, after a while, or when another opens.
--   build(frame)  once     draw(frame)  on opening and on every refresh
---------------------------------------------------------------------------
local sideShown
function A.SidePreview(build, draw)
	local p, f, timer = {}, nil, nil
	function p.hide()
		if timer then timer:Cancel(); timer = nil end
		if sideShown == p then sideShown = nil end
		if f then f:Hide() end
	end
	function p.refresh()
		if not (f and f:IsVisible()) then return end
		draw(f)
		if timer then timer:Cancel() end
		timer = C_Timer.NewTimer(20, p.hide)
	end
	function p.toggle()
		if f and f:IsVisible() then p.hide() return end
		if sideShown then sideShown.hide() end
		if not f then
			f = CreateFrame("Frame", nil, OxUIOptions or UIParent)
			f:SetSize(130, 10)
			if OxUIOptions then f:SetPoint("LEFT", OxUIOptions, "RIGHT", 30, 0) else f:SetPoint("CENTER") end
			f:SetScript("OnHide", function() p.hide() end)
			build(f)
		end
		sideShown = p
		f:Show()
		p.refresh()
	end
	return p
end

-- the scale that makes a child of `f` as big as if it hung on a nameplate
-- (A.plateScale: the last plate seen)
function A.PlateScaleIn(f) return (A.plateScale or UIParent:GetEffectiveScale()) / f:GetEffectiveScale() end

---------------------------------------------------------------------------
-- Modules
---------------------------------------------------------------------------
A.modules = {}
function A.Module(name, enable)
	A.modules[#A.modules + 1] = { name = name, enable = enable }
end

---------------------------------------------------------------------------
-- Move mode: every movable part in one place (/ox unlock, or Move frames in
-- the settings). A grid over the screen, centered on its middle; handles snap
-- to it (Shift: free), right-click a handle to put just that part back.
--
-- A.RegisterMover{
--   key      saved as A.db.pos[key] = { point, "UIParent", relPoint, x, y }
--   label    shown on the handle
--   target   the frame that is moved (made movable here)
--   cover    optional: what the handle covers (default: target), frame or function
--   place    function: put the target where it belongs (saved spot or default)
--   enabled  optional function: false hides the handle (e.g. built into another part)
--   onUnlock / onLock  optional: show a preview, stop secure visibility, ...
--   save / reset       optional: own storage instead of A.db.pos[key]
-- }
---------------------------------------------------------------------------
local GRID = 16
A.movers = {}
A.moving = false
local grid, toolbar

function A.RegisterMover(spec)
	A.movers[#A.movers + 1] = spec
	spec.target:SetMovable(true)
	spec.target:SetClampedToScreen(true)
	if A.moving then
		-- registered while unlocked (a part built late): show it right away
		C_Timer.After(0, function() if A.moving then A.MoveMode("unlock") end end)
	end
end

local function on(spec) return not spec.enabled or spec.enabled() end

-- The target's top-left corner relative to the screen center, snapped.
local function snapSave(spec)
	local f = spec.target
	local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local l, b, w, h = f:GetRect()
	if not l then return end
	l, b, w, h = l * s, b * s, w * s, h * s
	-- saved by the corner the frame grows from (buffs grow leftward: TOPRIGHT)
	local right = spec.point == "TOPRIGHT"
	local x = (right and (l + w) or l) - UIParent:GetWidth() / 2
	local low = spec.point == "BOTTOMLEFT"   -- grows upward (the class panel)
	local y = (low and b or (b + h)) - UIParent:GetHeight() / 2
	if not IsShiftKeyDown() then
		x = math.floor(x / GRID + 0.5) * GRID
		y = math.floor(y / GRID + 0.5) * GRID
	end
	local p = { right and "TOPRIGHT" or low and "BOTTOMLEFT" or "TOPLEFT", "UIParent", "CENTER", math.floor(x / s + 0.5), math.floor(y / s + 0.5) }
	if spec.save then spec.save(p) else A.db.pos[spec.key] = p end
end

local function resetOne(spec)
	if spec.reset then spec.reset() else A.db.pos[spec.key] = nil end
	if spec.place then spec.place() end
end

local function buildGrid()
	grid = CreateFrame("Frame", nil, UIParent)
	grid:SetAllPoints()
	grid:SetFrameStrata("BACKGROUND")
	grid:Hide()
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	local cx, cy = w / 2, h / 2
	local function line(vertical, off)
		local t = grid:CreateTexture(nil, "BACKGROUND")
		local n = math.floor(math.abs(off) / GRID + 0.5)
		local a = off == 0 and 0.55 or (n % 4 == 0 and 0.16 or 0.06)
		local c = off == 0 and A.C.amber or { 1, 1, 1 }
		t:SetColorTexture(c[1], c[2], c[3], a)
		if vertical then
			t:SetSize(1, h)
			t:SetPoint("TOP", grid, "TOP", off, 0)
		else
			t:SetSize(w, 1)
			t:SetPoint("LEFT", grid, "LEFT", 0, off)
			t:ClearAllPoints()
			t:SetPoint("LEFT", grid, "CENTER", -cx, off)
		end
	end
	for x = 0, cx, GRID do line(true, x); if x > 0 then line(true, -x) end end
	for y = 0, cy, GRID do line(false, y); if y > 0 then line(false, -y) end end
end

local function textButton(parent, text, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(78, 22)
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local e = A.Frame(b, 8, true)
	e:SetAllPoints()
	local fs = b:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, A.FS(11), "")
	fs:SetPoint("CENTER")
	fs:SetText(text)
	fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	b:SetScript("OnEnter", function() fs:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end)
	b:SetScript("OnLeave", function() fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3]) end)
	b:SetScript("OnClick", fn)
	return b
end

local function buildToolbar()
	toolbar = CreateFrame("Frame", nil, UIParent)
	toolbar:SetSize(640, 34)
	toolbar:SetPoint("TOP", UIParent, "TOP", 0, -14)
	toolbar:SetFrameStrata("FULLSCREEN_DIALOG")
	toolbar:EnableMouse(true)
	local bg = A.Panel(toolbar, 0.95)
	bg:SetAllPoints()
	local e = A.Frame(toolbar, 13)
	e:SetPoint("TOPLEFT", -4, 4)
	e:SetPoint("BOTTOMRIGHT", 4, -4)
	local fs = toolbar:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, A.FS(11), "")
	fs:SetPoint("LEFT", 12, 0)
	fs:SetText("Drag to move  ·  Shift: no snap  ·  Right-click: reset one")
	fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	local lock = textButton(toolbar, "Lock", function() A.MoveMode("lock") end)
	lock:SetPoint("RIGHT", -6, 0)
	local reset = textButton(toolbar, "Reset all", function() A.MoveMode("reset") end)
	reset:SetPoint("RIGHT", lock, "LEFT", -6, 0)
	toolbar:Hide()
end

local function handleOf(spec)
	if spec.handle then return spec.handle end
	local h = CreateFrame("Frame", nil, UIParent)
	h:SetFrameStrata("DIALOG")
	h:EnableMouse(true)
	h:RegisterForDrag("LeftButton")
	local t = h:CreateTexture(nil, "BACKGROUND")
	t:SetAllPoints()
	t:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.30)
	local edge = h:CreateTexture(nil, "BORDER")
	edge:SetPoint("TOPLEFT"); edge:SetPoint("TOPRIGHT"); edge:SetHeight(2)
	edge:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.9)
	local label = h:CreateFontString(nil, "OVERLAY")
	label:SetFont(A.FONT_TITLE, A.FS(13), "OUTLINE")
	label:SetPoint("CENTER")
	label:SetText(spec.label)
	h:SetScript("OnDragStart", function()
		if InCombatLockdown() then return end
		h.dragging = true
		spec.target:StartMoving()
	end)
	h:SetScript("OnDragStop", function()
		if not h.dragging then return end
		h.dragging = false
		spec.target:StopMovingOrSizing()
		if spec.target.SetUserPlaced then pcall(spec.target.SetUserPlaced, spec.target, false) end
		snapSave(spec)
		if spec.place then spec.place() end
	end)
	h:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" and not InCombatLockdown() then resetOne(spec) end
	end)
	h:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(spec.label, A.C.amber[1], A.C.amber[2], A.C.amber[3])
		GameTooltip:AddLine("Drag: move (snaps to the grid; hold Shift for free)", 1, 1, 1)
		GameTooltip:AddLine("Right-click: back to where it started", 1, 1, 1)
		GameTooltip:Show()
	end)
	h:SetScript("OnLeave", GameTooltip_Hide)
	spec.handle = h
	return h
end

local function cover(spec)
	local c = spec.cover
	if type(c) == "function" then c = c() end
	return c or spec.target
end

function A.MoveMode(cmd)
	if InCombatLockdown() then A.Print("not in combat") return end
	if cmd == "reset" then
		for _, spec in ipairs(A.movers) do resetOne(spec) end
		A.Print("everything is back where it started")
		return
	end
	local unlock = cmd == "unlock"
	if A.EndUnitPreview then A.EndUnitPreview() end
	A.moving = unlock
	if unlock and not grid then buildGrid(); buildToolbar() end
	for _, spec in ipairs(A.movers) do
		local h = handleOf(spec)
		if unlock and on(spec) then
			if spec.onUnlock then spec.onUnlock() end
			h:ClearAllPoints()
			local c = cover(spec)
			local cw, ch = c:GetSize()
			if (cw or 0) < 40 or (ch or 0) < 20 then
				-- empty right now (no debuffs, say): a handle you can still grab
				h:SetPoint(spec.point or "TOPLEFT", c, spec.point or "TOPLEFT")
				h:SetSize(math.max(cw or 0, 160), math.max(ch or 0, 32))
			else
				h:SetAllPoints(c)
			end
			h:Show()
		else
			if h.dragging then h:GetScript("OnDragStop")() end
			h:Hide()
			if not unlock and spec.onLock then spec.onLock() end
		end
	end
	if grid then grid:SetShown(unlock); toolbar:SetShown(unlock) end
	if A.OnMoveMode then A.OnMoveMode(unlock) end
end

-- A frame Edit Mode places (buffs, chat, tracker...): once moved here, our spot
-- wins and is put back whenever Blizzard re-anchors it; reset hands it back to
-- the Edit Mode layout. opts: cover, point (see RegisterMover).
function A.PinMover(key, label, frame, opts)
	if not frame then return end
	opts = opts or {}
	local placing
	local function place()
		if placing or InCombatLockdown() then return end
		placing = true
		local p = A.db.pos[key]
		if p then
			frame:ClearAllPoints()
			frame:SetPoint(p[1], UIParent, p[3], p[4], p[5])
		elseif frame.oxMoved and frame.ApplySystemAnchor then
			pcall(frame.ApplySystemAnchor, frame)
		end
		frame.oxMoved = p ~= nil
		placing = false
	end
	hooksecurefunc(frame, "SetPoint", function()
		if A.db.pos[key] and not placing then C_Timer.After(0, place) end
	end)
	local w = CreateFrame("Frame")
	w:RegisterEvent("PLAYER_ENTERING_WORLD")
	w:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
	w:RegisterEvent("PLAYER_REGEN_ENABLED")
	w:SetScript("OnEvent", function() C_Timer.After(1.2, place) end)
	A.RegisterMover({ key = key, label = label, target = frame, place = place, cover = opts.cover, point = opts.point })
end

-- combat locks everything (secure frames can't move then)
do
	local w = CreateFrame("Frame")
	w:RegisterEvent("PLAYER_REGEN_DISABLED")
	w:SetScript("OnEvent", function()
		if not A.moving then return end
		A.moving = false
		for _, spec in ipairs(A.movers) do
			local h = spec.handle
			if h then
				if h.dragging then pcall(h:GetScript("OnDragStop")) end
				h:Hide()
				-- previews off and secure visibility back on, as when locking by hand:
				-- this event comes just before the frames lock
				if spec.onLock then
					local ok, err = pcall(spec.onLock)
					if not ok then A.LogError("lock " .. tostring(spec.key), err) end
				end
			end
		end
		if grid then grid:Hide(); toolbar:Hide() end
		if A.OnMoveMode then A.OnMoveMode(false) end
		A.Print("frames locked for combat")
	end)
end

local function merge(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			dst[k] = type(dst[k]) == "table" and dst[k] or {}
			merge(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

---------------------------------------------------------------------------
-- Saved-settings migrations: run in order, once each; A.db.schema is the last
-- one done. Add new ones at the end, never reorder.
---------------------------------------------------------------------------
local MIGRATIONS = {
	-- 1: the old "gold frames" switch becomes the style
	function(db)
		if db.style == nil and db.frameStyle then db.style = db.frameStyle end
		db.frameStyle = nil
	end,
	-- 2: earlier versions saved a cast bar spot far above the bars; start fresh once
	function(db)
		if not db.castbarV2 and db.pos then db.pos.castbar = nil end
		db.castbarV2 = nil
	end,
	-- 3: with Blizzard's numbers hidden, the outgoing lane is the only place your
	-- hits show: switched on once for settings saved before that
	function(db)
		if db.ct and not db.ct.v2 then db.ct.outgoing = true end
		if db.ct then db.ct.v2 = nil end
	end,
	-- 4: retired one-time flags
	function(db) db.iconSizeSet = nil; db.npError = nil end,   -- npError: now in the error log
	-- 5: the day/night disc could be mistaken for an addon button with a moon or
	-- calendar icon, and that was remembered: forget them, the real one is found again
	function(db) db.dayNightPaths = nil end,
	-- 6: /ox hide is gone, and its list with it
	function(db) db.hidden = nil; db.hiddenMiss = nil end,
	-- 7: the day/night disc is always hidden, no longer a choice
	function(db) if db.hide then db.hide.daynight = nil end end,
	-- 8: "Faded out of combat" became an opacity; the spell picker replaced "icons shown"
	function(db)
		if db.cdFadeOOC == false then db.cdOOC = 100 end
		db.cdFadeOOC = nil
		if db.tune then db.tune["cd.max"] = nil end
	end,
	-- 9: the weapon button is gone (the consumables bar does its job)
	function(db)
		local old = type(db.poisons) == "table" and db.poisons or {}
		if old.swap then db.consSwap = true end
		-- its place goes to the consumables: the 36 px button's top left corner
		local p = old.pos
		if type(p) == "table" and p[1] == "CENTER" and type(p[2]) == "string"
			and type(p[3]) == "number" and type(p[4]) == "number" then
			local k = db.tune and tonumber(db.tune["poi.scale"]) or 100
			db.pos = db.pos or {}
			db.pos.consumables = { "TOPLEFT", "UIParent", p[2], (p[3] - 18) * k / 100, (p[4] + 18) * k / 100 }
		end
		db.poisons = nil
		if db.modules then db.modules.poisons = nil end
		if db.tune then db.tune["poi.scale"] = nil end
	end,
}

-- Exports and stored profiles came with step 4: one without a number is from then.
local FIRST_EXPORT = 4
local function migrate(db, from)
	local done = db.schema or from or 0
	for i = done + 1, #MIGRATIONS do
		local ok, err = pcall(MIGRATIONS[i], db)
		if not ok then A.LogError("migration " .. i, err) break end
		db.schema = i
	end
end

---------------------------------------------------------------------------
-- Settings export / import: a plain text string. The reader parses its own
-- small format (never runs the text), so a pasted string can't run code.
---------------------------------------------------------------------------
local applyTable
local NOT_EXPORTED = { errors = true, reports = true, layoutBackup = true, gatherSaved = true, npNPCSaved = true, combatLogPrev = true, schema = true,
	whisperModeSet = true, dayNightPaths = true, profiles = true, activeProfile = true,
	-- where this computer's bars are (they live in Edit Mode, not in a profile), and
	-- what was learned or done once here
	barsAligned = true, barsHome = true, barBlock = true, topBars = true, barsOffsetX = true,
	noPower = true, rxpThemeSet = true }
local function ser(v, out)
	local t = type(v)
	if t == "table" then
		out[#out + 1] = "{"
		local keys = {}
		for k in pairs(v) do
			if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = k end
		end
		table.sort(keys, function(a, b)
			if type(a) == type(b) then return a < b end
			return type(a) == "number"
		end)
		for _, k in ipairs(keys) do
			local x = v[k]
			if type(x) ~= "function" and type(x) ~= "userdata" then
				ser(k, out); out[#out + 1] = "="; ser(x, out); out[#out + 1] = ";"
			end
		end
		out[#out + 1] = "}"
	elseif t == "string" then
		out[#out + 1] = ("%q"):format(v):gsub("\\\n", "\\n")
	elseif t == "number" then
		out[#out + 1] = (v == math.floor(v)) and tostring(v) or ("%.4f"):format(v)
	elseif t == "boolean" then
		out[#out + 1] = v and "T" or "F"
	end
end

local function deepCopy(v)
	if type(v) ~= "table" then return v end
	local c = {}
	for k, x in pairs(v) do c[k] = deepCopy(x) end
	return c
end

-- The settings that make up a profile (what export writes), copied, with the
-- migration step they are at (applyTable leaves that one out).
local function snapshot(db)
	local copy = {}
	for k, v in pairs(db) do if not NOT_EXPORTED[k] then copy[k] = deepCopy(v) end end
	if copy.ct then copy.ct.saved = nil end   -- Blizzard values saved for this computer
	copy.schema = db.schema
	return copy
end

-- Replace the profile settings in db with t (a copy of it); the rest stays.
function applyTable(db, t)
	for k in pairs(db) do
		if not NOT_EXPORTED[k] and k ~= "ct" then db[k] = nil end
	end
	local saved = db.ct and db.ct.saved
	db.ct = nil
	for k, v in pairs(t) do
		if not NOT_EXPORTED[k] then db[k] = deepCopy(v) end
	end
	if saved then db.ct = db.ct or {}; db.ct.saved = saved end
end

---------------------------------------------------------------------------
-- Profiles: the saved settings always hold the active profile; the others wait
-- in OxUIDB.profiles. Each character names the one it wants (OxUICharDB.profile,
-- nil = "Default"); at login the two are swapped when they differ.
---------------------------------------------------------------------------
local DEFAULT_PROFILE = "Default"
local function switchProfile(db, char)
	db.profiles = db.profiles or {}
	local active = db.activeProfile or DEFAULT_PROFILE
	local want = char.profile or DEFAULT_PROFILE
	if want ~= DEFAULT_PROFILE and not db.profiles[want] and want ~= active then
		want, char.profile = DEFAULT_PROFILE, nil   -- deleted since: back to Default
	end
	if want == active then return end
	db.profiles[active] = snapshot(db)
	applyTable(db, db.profiles[want] or {})
	db.profiles[want] = nil
	db.activeProfile = (want ~= DEFAULT_PROFILE) and want or nil
end

function A.CurrentProfile() return (A.char and A.char.profile) or DEFAULT_PROFILE end
function A.ProfileList()
	local names, seen = {}, {}
	local function add(n) if n and not seen[n] then seen[n] = true; names[#names + 1] = n end end
	add(DEFAULT_PROFILE)
	add(A.db.activeProfile or DEFAULT_PROFILE)
	for n in pairs(A.db.profiles or {}) do add(n) end
	table.sort(names, function(a, b)
		if a == DEFAULT_PROFILE then return true elseif b == DEFAULT_PROFILE then return false end
		return a:lower() < b:lower()
	end)
	return names
end
-- Use an existing profile on this character (after a reload).
function A.UseProfile(name)
	A.char.profile = (name ~= DEFAULT_PROFILE) and name or nil
end
-- A new profile, a copy of the settings in use now, and in use right away: the
-- settings stay as they are, only the old profile is put aside. No reload.
function A.NewProfile(name)
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then return false, "give it a name" end
	for _, n in ipairs(A.ProfileList()) do
		if n:lower() == name:lower() then return false, "that name is taken" end
	end
	A.db.profiles = A.db.profiles or {}
	A.db.profiles[A.db.activeProfile or DEFAULT_PROFILE] = snapshot(A.db)
	A.db.activeProfile = name
	A.char.profile = name
	return true
end
function A.DeleteProfile(name)
	if name == DEFAULT_PROFILE then return false, "Default can't be deleted" end
	if name == (A.db.activeProfile or DEFAULT_PROFILE) or name == A.CurrentProfile() then
		return false, "switch this character to another profile first"
	end
	if not (A.db.profiles and A.db.profiles[name]) then return false, "no such profile" end
	A.db.profiles[name] = nil
	return true
end

function A.ExportSettings()
	local out = { "OX1:" }
	ser(snapshot(A.db), out)
	return table.concat(out)
end

-- returns the table, or nil and a reason
local function parse(str)
	local pos = 1
	local function ws() pos = str:find("[^%s]", pos) or #str + 1 end
	local value
	local function readString()
		local q = str:sub(pos, pos); pos = pos + 1
		local buf = {}
		while pos <= #str do
			local c = str:sub(pos, pos)
			if c == q then pos = pos + 1 return table.concat(buf) end
			if c == "\\" then
				local n = str:sub(pos + 1, pos + 1)
				if n == "n" then buf[#buf + 1] = "\n"; pos = pos + 2
				elseif n:match("%d") then
					local d = str:match("^%d%d?%d?", pos + 1)
					buf[#buf + 1] = string.char(tonumber(d) % 256); pos = pos + 1 + #d
				else buf[#buf + 1] = n; pos = pos + 2 end
			else
				buf[#buf + 1] = c; pos = pos + 1
			end
		end
		error("unfinished text")
	end
	function value(depth)
		if depth > 20 then error("too deep") end
		ws()
		local c = str:sub(pos, pos)
		if c == "{" then
			pos = pos + 1
			local t = {}
			while true do
				ws()
				if str:sub(pos, pos) == "}" then pos = pos + 1 return t end
				local k = value(depth + 1)
				ws()
				if str:sub(pos, pos) ~= "=" then error("expected = at " .. pos) end
				pos = pos + 1
				local v = value(depth + 1)
				ws()
				if str:sub(pos, pos) == ";" then pos = pos + 1 end
				if type(k) ~= "string" and type(k) ~= "number" then error("bad key") end
				t[k] = v
			end
		elseif c == '"' or c == "'" then
			return readString()
		elseif c == "T" then pos = pos + 1 return true
		elseif c == "F" then pos = pos + 1 return false
		else
			local num = str:match("^%-?%d+%.?%d*", pos)
			if not num then error("unexpected '" .. c .. "' at " .. pos) end
			pos = pos + #num
			return tonumber(num)
		end
	end
	local ok, res = pcall(function()
		local t = value(0)
		ws()
		if pos <= #str then error("extra text at " .. pos) end
		return t
	end)
	if not ok then return nil, tostring(res):gsub("^.-:%d+: ", "") end
	if type(res) ~= "table" then return nil, "not a settings string" end
	return res
end

-- Drop what an import has of the wrong type, so it falls back to the default
-- instead of breaking a part: anything unlike `like`, all the way down.
local function dropBad(t, like)
	for k, v in pairs(t) do
		local want = like[k]
		if want ~= nil and type(v) ~= type(want) then t[k] = nil
		elseif type(v) == "table" and type(want) == "table" then dropBad(v, want) end
	end
end
local function cleanImport(t)
	for k in pairs(t) do if type(k) ~= "string" then t[k] = nil end end
	-- tables without a default to compare with
	for _, k in ipairs({ "skinsOff" }) do
		if t[k] ~= nil and type(t[k]) ~= "table" then t[k] = nil end
	end
	dropBad(t, defaults)
	dropBad(t.ct or {}, A.CT_DEFAULTS or {})
	for k, v in pairs(t.tune or {}) do
		if type(v) ~= type(tuneDefault[k]) then t.tune[k] = nil end   -- also sliders that are gone
	end
	-- a spot: point, frame, point, x, y
	local function spot(p, kinds)
		if type(p) ~= "table" then return false end
		for i, kind in ipairs(kinds) do if type(p[i]) ~= kind then return false end end
		return true
	end
	for k, p in pairs(t.pos or {}) do
		if not spot(p, { "string", "string", "string", "number", "number" }) then t.pos[k] = nil end
	end
	if t.textScale ~= nil and type(t.textScale) ~= "number" then t.textScale = nil end
	local style
	for _, s in ipairs(A.STYLES) do style = style or (s.key == t.style and s.key) end
	t.style = style or nil
end

-- Replaces the exported keys of the saved settings; takes effect after a reload.
function A.ImportSettings(str)
	str = (str or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if str:sub(1, 4) ~= "OX1:" then return false, "this isn't an OxUI settings string" end
	local t, why = parse(str:sub(5))
	if not t then return false, why end
	if type(t.schema) ~= "number" then t.schema = nil end
	migrate(t, FIRST_EXPORT)
	cleanImport(t)
	applyTable(A.db, t)
	merge(A.db, defaults)
	return true
end

---------------------------------------------------------------------------
-- Error log: the last few errors with a stack, kept across /reload (/ox errors)
---------------------------------------------------------------------------
local MAX_ERRORS = 30
-- where: the part or addon; stack: given by the bug grabber (ErrorChat.lua).
-- The same error again only bumps its count. Returns the entry and whether it is new.
function A.LogError(where, err, stack)
	local msg = tostring(err)
	if not A.db then return end
	A.db.errors = A.db.errors or {}
	local list = A.db.errors
	for i = #list, 1, -1 do
		local e = list[i]
		if e.where == where and e.msg == msg then
			e.count = (e.count or 1) + 1
			e.time = date("%m-%d %H:%M")
			return e, false
		end
	end
	local e = {
		where = where, msg = msg, time = date("%m-%d %H:%M"), count = 1,
		stack = stack or (debugstack and debugstack(3, 8, 0)) or nil,
	}
	list[#list + 1] = e
	while #list > MAX_ERRORS do table.remove(list, 1) end
	return e, true
end

function A.ShowErrors(arg)
	local list = A.db.errors
	if arg == "clear" then
		if A.ClearErrors then A.ClearErrors() else A.db.errors = nil end
		A.Print("error log cleared.")
		return
	end
	if not list or #list == 0 then A.Print("no errors logged.") return end
	A.Print(#list .. " logged error(s), oldest first (/ox errors clear to empty):")
	for i, e in ipairs(list) do
		print(("|cffc9a25a%d.|r %s  |cff888888%s%s|r"):format(i, e.where, e.time or "",
			(e.count or 1) > 1 and (" x" .. e.count) or ""))
		print("   " .. e.msg)
		if arg == "full" and e.stack then print("|cff888888" .. e.stack .. "|r") end
	end
	if arg ~= "full" then print("   (/ox errors full adds the stacks)") end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, event, name)
	if name ~= ADDON then return end
	self:UnregisterEvent("ADDON_LOADED")
	OxUIDB = OxUIDB or {}
	OxUICharDB = OxUICharDB or {}
	A.db, A.char = OxUIDB, OxUICharDB
	OxUICharDB.poisons = nil   -- the old weapon button's
	migrate(OxUIDB)
	for _, p in pairs(OxUIDB.profiles or {}) do migrate(p, FIRST_EXPORT) end   -- the ones not in use too
	switchProfile(OxUIDB, OxUICharDB)
	merge(OxUIDB, defaults)
	A.ApplyStyle()
	for _, m in ipairs(A.modules) do
		if A.db.modules[m.name] ~= false then
			local ok, err = pcall(m.enable)
			if not ok then
				A.LogError("module " .. m.name, err)
				A.Print("module " .. m.name .. " failed: " .. tostring(err) .. " (/ox errors)")
			end
		end
	end
end)

---------------------------------------------------------------------------
-- /ox
---------------------------------------------------------------------------
SLASH_OXUI1 = "/ox"
SLASH_OXUI2 = "/oxui"
SlashCmdList.OXUI = function(msg)
	local cmd, arg = strsplit(" ", strtrim(msg or ""):lower(), 2)
	if cmd == "clock" then
		A.db.clock24 = not A.db.clock24
		A.Print("clock: " .. (A.db.clock24 and "24h" or "12h"))
	elseif cmd == "auratest" then
		if arg == "stop" then
			if A.AuraWatchStop then A.AuraWatchStop() end
		else
			A.AuraTest()
		end
	elseif cmd == "errors" then
		A.ShowErrors(arg)
	elseif cmd == "coords" then
		A.db.coords = not A.db.coords
		A.Print("coordinates: " .. (A.db.coords and "on" or "off"))
	elseif cmd == "meter" and arg then
		if A.SetMeterFrame then A.SetMeterFrame(strtrim(msg):match("%S+%s+(%S+)")) end
		return
	elseif cmd == "barsize" then
		local n = tonumber(arg)
		if not n or n < 50 or n > 200 then A.Print("action bar size is " .. math.floor((A.db.barScale or 0.7) * 100 + 0.5) .. "% (/ox barsize 50-200, steps of 10)") return end
		n = math.floor(n / 10 + 0.5) * 10
		if A.SetBarSize and A.SetBarSize(n) then
			A.db.barScale = n / 100
			A.Print("action bars at " .. n .. "% (saved in your Edit Mode layout)")
		end
		return
	elseif cmd == "swingdebug" then
		if A.SwingDebug then A.SwingDebug() else A.Print("the cooldown panel is off") end
		return
	elseif cmd == "trackerdebug" then
		if A.TrackerDebug then A.TrackerDebug() else A.Print("the quest tracker part is off") end
		return
	elseif cmd == "levelup" then
		if A.PreviewLevelUp then A.PreviewLevelUp() else A.Print("the level-up part is off") end
		return
	elseif cmd == "gather" then
		if A.db.modules.gather then A.GatherDebug() else A.Print("the highlighter is off") end
		return
	elseif cmd == "loot" then
		if not A.db.modules.loot then A.Print("the loot part is off") else A.LootCommand(arg) end
		return
	elseif cmd == "combattext" or cmd == "ct" then
		if A.PreviewCombatText then A.PreviewCombatText() else A.Print("the combat text part is off") end
		return
	elseif cmd == "probe" then
		-- what this client lets addons read about the target
		local u = "target"
		if not UnitExists(u) then A.Print("target something first") return end
		local function show(label, fn, ...)
			local ok, a, b = pcall(fn, ...)
			local v = b ~= nil and b or a
			local txt
			if not ok then txt = "error"
			elseif v == nil then txt = "nil"
			elseif issecretvalue and issecretvalue(v) then txt = "hidden"
			else txt = tostring(v) end
			print("  " .. label .. ": " .. txt)
		end
		A.Print("probe of your target:")
		show("name", UnitName, u)
		show("class", UnitClass, u)
		show("creature type", UnitCreatureType, u)
		show("classification", UnitClassification, u)
		show("power type", UnitPowerType, u)
		show("power max", UnitPowerMax, u)
		show("power", UnitPower, u)
		show("health max", UnitHealthMax, u)
		show("level", UnitLevel, u)
		show("can attack", UnitCanAttack, "player", u)
		show("in combat", InCombatLockdown)
		return
	elseif cmd == "what" then
		A.WhatUnderMouse()
		return
	elseif cmd == "chat" and (arg == "toggle" or arg == "hide" or arg == "show") then
		-- for macros: /ox chat toggle (the same as the button beside the chat)
		local hide = arg == "hide" or (arg == "toggle" and not A.char.chatHidden)
		if A.SetChatHidden then A.SetChatHidden(hide) end
		return
	elseif cmd == "chat" and arg == "setup" then
		if A.SetupChatTabs then A.SetupChatTabs() end
		A.Print("chat tabs set up: General, Combat, Guild, Group, Whispers, Logs")
	elseif cmd == "chat" then
		if A.ApplyChat then A.ApplyChat(true) end
		A.Print("chat windows recolored")
	elseif cmd == "unlock" or cmd == "lock" or cmd == "reset" then
		A.MoveMode(cmd)
	elseif cmd == "toggle" and arg and A.db.modules[arg] ~= nil then
		A.db.modules[arg] = not A.db.modules[arg]
		A.Print(arg .. ": " .. (A.db.modules[arg] and "on" or "off") .. " (takes effect after /reload)")
	elseif cmd == "" or cmd == "options" then
		if A.ToggleOptions then A.ToggleOptions() end
		return
	else
		A.Print("commands (or just /ox for the settings window):")
		print("  /ox clock - 24h / 12h clock")
		print("  /ox coords - show or hide coordinates")
		print("  /ox what - name the thing under the mouse (for reporting)")
		print("  /ox errors - the last errors OxUI hit (full: with stacks, clear: empty the list)")
		print("  /ox meter FrameName - which frame is the damage meter (from /fstack)")
		print("  /ox barsize 70 - action bar size in percent (50-200, sets Edit Mode's Icon Size)")
		print("  /ox levelup - preview the level-up banner")
		print("  /ox combattext - preview the combat text")
		print("  /ox loot test - try the loot window, feed and roll cards (or one: test window | feed | rolls)")
		print("  /ox gather - why the object in front of you is highlighted, or not (for reporting)")
		print("  /ox loot log - the last group roll events (for reporting)")
		print("  /ox bags - hide or show the bag buttons")
		print("  /ox chat - apply the amber color to chat windows again")
		print("  /ox chat toggle | hide | show - hide or show the chat (for a macro or keybind)")
		print("  /ox chat setup - rebuild the Guild / Group / Whispers / Logs tabs")
		print("  /ox unlock | lock - move things around (grid snap; Shift: free; right-click a handle: reset it)")
		print("  /ox reset - put everything back where it started")
		print("  /ox toggle minimap|tooltip|chat|unitframes|actionbars|tracker|meter|character|xpbar|buffs|levelup|castbar|cooldowns|raidframes|nameplates|gather|combattext|loot|upcoming|luaerrors|skins - turn a part off or on")
	end
	if A.RefreshMinimap then A.RefreshMinimap() end
end
