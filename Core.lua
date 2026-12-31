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
	blood     = { 0.62, 0.08, 0.06 },   -- health bars: the crimson fill
	-- unit bars: all deep enough to carry white outlined text
	health    = { 0.22, 0.58, 0.18 },   -- your own strip on the health bar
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
--   iron    forged iron frames, aged paper, charcoal
--   gold    the same with thin gold frames
--   warcamp Warcamp: iron straps with riveted corners, dark war cloth, worn leather.
--   warband Warband: the brighter, rougher take: riveted iron, ivory horns, red cloth.
--   wire    Dead Channel: cyberpunk. Cut corners, HUD brackets, a grid under a
--           skyline, circuit-ended bars, an ox hologram; the flat themes' mono font.
--   void    Void: floating obsidian shards with violet light in the cracks, a nebula
--           on the panels, a black sun on the windows.
--   shinobi Shinobi: ninja. Black lacquer rods lashed with red cord, kunai, scorched
--           paper strips with dark ink, a moonlit ink wash, a nine-tailed fox mask.
--   thirdwar Third War: after the Warcraft III interface. Castle stone with twisted gold,
--           set gems, iron chains, blue brocade titles, a gem-set keystone.
--           These six use their own frame builder (artFrame) and art, Media/<key>-*.tga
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
	{ key = "warcamp", name = "Warcamp" },       -- the default
	{ key = "tokyo",   name = "Tokyo Night" },
	{ key = "iron",    name = "Forged iron" },
	{ key = "gold",    name = "Gold" },
	{ key = "warband", name = "Warband" },
	{ key = "wire",    name = "Dead Channel" },
	{ key = "void",    name = "Void" },
	{ key = "shinobi", name = "Shinobi" },
	{ key = "thirdwar", name = "Third War" },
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

-- Styles with colors of their own that are drawn with art, not flat
local ART_STYLE = { warcamp = true, warband = true, wire = true, void = true, shinobi = true, thirdwar = true }
PALETTES.wire = {   -- bar colors are bright: the fill art darkens all but its lower line
	amber     = hex("45d3dc"),   -- accent: hologram cyan
	bronze    = hex("7d2530"),   -- rules: dim signal red
	ink       = hex("f5e642"),   -- warning yellow, on the dark red strips
	umber     = hex("0a0b10"),
	slot      = hex("06070a"),
	edge2     = hex("a03440"),   -- small frames
	edge2iron = hex("a03440"),
	active    = hex("ff3b47"),   -- main frames: signal red
	steel     = hex("1f97a8"),
	text      = hex("cfe6ea"),
	trough    = hex("07080c"),
	blood     = hex("d3142f"),
	health    = hex("22a878"),
	friendly  = hex("22a878"),
	hostile   = hex("d3142f"),
	neutral   = hex("c79a12"),
	tapped    = hex("6f7a8c"),
	mana      = hex("1f86d6"),
	rage      = hex("e0451c"),
	energy    = hex("d0a514"),
	focus     = hex("d0641f"),
}
PALETTES.thirdwar = {
	amber     = hex("d8a83a"),   -- accent: old gold
	bronze    = hex("6e5220"),
	ink       = hex("f0c850"),   -- gold lettering, on the blue strips
	umber     = hex("12141a"),
	slot      = hex("0a0b10"),
	edge2     = hex("d0a860"),   -- tints the small frames gold
	edge2iron = hex("d0a860"),
	steel     = hex("7a45b8"),   -- progress fills: the hero's purple experience bar
	text      = hex("e6e0d0"),
	trough    = hex("0a0b10"),
	blood     = hex("b0241c"),
	health    = hex("3f9a2e"),
	friendly  = hex("3f9a2e"),
	hostile   = hex("b0241c"),
	neutral   = hex("b48a24"),
	tapped    = hex("74747c"),
	mana      = hex("2f5fc4"),
	rage      = hex("c23a1c"),
	energy    = hex("c09c2c"),
	focus     = hex("b8662a"),
}
PALETTES.shinobi = {
	amber     = hex("dd7a26"),   -- accent: spirit fire
	bronze    = hex("6b2c16"),
	ink       = hex("2a1a12"),   -- brush ink, on paper
	umber     = hex("12131c"),
	slot      = hex("0b0c13"),
	edge2     = hex("d6c8b4"),   -- tints the small frames
	edge2iron = hex("d6c8b4"),
	steel     = hex("2f6fae"),   -- progress fills: steel blue
	text      = hex("f2ead8"),
	trough    = hex("0c0d14"),
	blood     = hex("bf241a"),
	health    = hex("4f8a3c"),
	friendly  = hex("4f8a3c"),
	hostile   = hex("bf241a"),
	neutral   = hex("c08a1c"),
	tapped    = hex("77727a"),
	mana      = hex("2f6fae"),
	rage      = hex("c2421e"),
	energy    = hex("c0902a"),
	focus     = hex("c86a20"),
}
PALETTES.void = {   -- bar colors a little bright: the fill art darkens them
	amber     = hex("a67cff"),   -- accent: void light
	bronze    = hex("3d2a66"),
	ink       = hex("e4d8ff"),
	umber     = hex("0d0a16"),
	slot      = hex("08060f"),
	edge2     = hex("b9add6"),   -- tints the small frames' own obsidian
	edge2iron = hex("b9add6"),
	steel     = hex("6a42c4"),
	text      = hex("d8d0ea"),
	trough    = hex("0a0812"),
	blood     = hex("b81c50"),
	health    = hex("3f9a80"),
	friendly  = hex("3f9a80"),
	hostile   = hex("c62a48"),
	neutral   = hex("b48a34"),
	tapped    = hex("756e86"),
	mana      = hex("4a5cd8"),
	rage      = hex("d0432c"),
	energy    = hex("c8a038"),
	focus     = hex("c4662e"),
}
PALETTES.warband = {
	amber     = hex("ff8a2b"),   -- accent: ember
	bronze    = hex("7a3318"),   -- rules: rust
	ink       = hex("f3e3c3"),   -- bone, on the dark red cloth
	umber     = hex("1c1410"),
	slot      = hex("120c09"),
	edge2     = hex("a89684"),   -- small frames: worn iron
	edge2iron = hex("a89684"),
	steel     = hex("9c3f14"),   -- progress fills: embers
	text      = hex("eadcc2"),
	trough    = hex("150d0a"),
	blood     = hex("94130c"),
	health    = hex("5c7a22"),   -- orc green
	friendly  = hex("5c7a22"),
	hostile   = hex("a8230f"),
	neutral   = hex("96691a"),
	tapped    = hex("6e6258"),
	mana      = hex("35589c"),
	rage      = hex("a8230f"),
	energy    = hex("96691a"),
	focus     = hex("a0561c"),
}
PALETTES.warcamp = {
	amber     = hex("c08a4e"),   -- accent: tarnished brass
	bronze    = hex("4a342a"),   -- rules: old rust
	ink       = hex("d9ccb4"),   -- bone, on the dark cloth
	umber     = hex("12100f"),
	slot      = hex("0b0a09"),
	edge2     = hex("d8cec2"),   -- tints the small frames' own dark steel
	edge2iron = hex("d8cec2"),
	steel     = hex("7a3016"),   -- progress fills: dying embers
	text      = hex("cfc4b0"),
	trough    = hex("0d0b0a"),
	blood     = hex("8a1812"),
	health    = hex("55682c"),
	friendly  = hex("55682c"),
	hostile   = hex("8f2417"),
	neutral   = hex("80602a"),
	tapped    = hex("5e5852"),
	mana      = hex("3b5078"),
	rage      = hex("8f2417"),
	energy    = hex("80602a"),
	focus     = hex("80492a"),
}

function A.Style() return (A.db and A.db.style) or "warcamp" end
-- Warcamp, Warband, Dead Channel, Void, Shinobi and Third War: same construction, each with its own art
function A.OwnArt() return ART_STYLE[A.Style()] == true end
local function ownArt(name) return A.MEDIA .. A.Style() .. "-" .. name end
-- Most art is shown much smaller than it is drawn. With this the client uses the smaller
-- versions that come in a .blp (Warcamp's); without them it skips pixels and edges get jagged.
local SMOOTH = "TRILINEAR"
-- Cased bars (finials at both ends); gold and flat styles use plain frames.
function A.Iron() return A.Style() == "iron" or A.OwnArt() end
-- Flat: 1px borders, no art, no shadows.
function A.Flat() return PALETTES[A.Style()] ~= nil and not ART_STYLE[A.Style()] end
-- Title and name strips are dark, so their text is light (no ink on paper).
function A.DarkStrips() return A.Flat() or (A.OwnArt() and A.Style() ~= "shinobi") end

-- text sizes go through A.FS so the "Text size" setting scales them all
function A.FS(n)
	local sc = (A.db and A.db.textScale or 100) / 100
	return math.max(6, math.floor((n or 12) * sc + 0.5))
end
A.FONT_TITLE = "Fonts\\MORPHEUS.TTF"
A.FONT_BODY  = "Fonts\\FRIZQT__.TTF"

-- For text that can hold a player's name: the fonts above have no Cyrillic or Asian
-- letters outside those clients (they show as boxes). A font family switches to the
-- game's file for each alphabet, as Blizzard's own fonts do.
local ALPHABETS = {
	{ "korean", "Fonts\\2002.TTF" },
	{ "simplifiedchinese", "Fonts\\ARKai_T.ttf" },
	{ "traditionalchinese", "Fonts\\BLEI00D.TTF" },
}
local families, familyCount = {}, 0
local function fontFamily(file, size, flags)
	if not CreateFontFamily then return nil end
	local key = file .. "|" .. size .. "|" .. flags
	if families[key] == nil then
		-- the flat themes' font has Cyrillic of its own
		local cyr = (A.Flat() or A.Style() == "wire") and file or "Fonts\\FRIZQT___CYR.TTF"
		local members = {
			{ alphabet = "roman", file = file, height = size, flags = flags },
			{ alphabet = "russian", file = cyr, height = size, flags = flags },
		}
		for _, a in ipairs(ALPHABETS) do
			members[#members + 1] = { alphabet = a[1], file = a[2], height = size, flags = flags }
		end
		familyCount = familyCount + 1
		local ok, font = pcall(CreateFontFamily, "OxUINameFont" .. familyCount, members)
		families[key] = ok and font or false
	end
	return families[key] or nil
end

-- SetFont for such a text. Color, shadow and alignment stay as they are.
function A.SetNameFont(fs, file, size, flags)
	flags = flags or ""
	local family = fontFamily(file, size, flags)
	if not family then fs:SetFont(file, size, flags) return end
	local r, g, b, a = fs:GetTextColor()
	local sr, sg, sb, sa = fs:GetShadowColor()
	local sx, sy = fs:GetShadowOffset()
	local h, v = fs:GetJustifyH(), fs:GetJustifyV()
	fs:SetFontObject(family)
	if r then fs:SetTextColor(r, g, b, a) end
	if sr then fs:SetShadowColor(sr, sg, sb, sa) end
	if sx then fs:SetShadowOffset(sx, sy) end
	if h then fs:SetJustifyH(h) end
	if v then fs:SetJustifyV(v) end
end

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
	elseif A.OwnArt() then
		A.BAR        = ownArt("bar")
		A.PARCHMENT  = ownArt("title")
		A.FELT       = ownArt("panel")
		if A.Style() == "warcamp" then
			A.BLOOD = ownArt("blood")
		elseif A.Style() == "void" then
			A.BLOOD = A.BAR
		elseif A.Style() == "thirdwar" then
			A.BLOOD = A.BAR
			A.FONT_TITLE = A.FONT_BODY   -- Friz Quadrata throughout, as in the original
		elseif A.Style() == "wire" then
			A.BLOOD = A.BAR
			A.FONT_TITLE = A.MEDIA .. "mono-bold.ttf"
			A.FONT_BODY  = A.MEDIA .. "mono.ttf"
		else
			if A.Style() == "shinobi" then A.BLOOD = A.BAR end
			local skurri = "Fonts\\SKURRI.TTF"
			if CreateFont("OxUIFontProbe"):SetFont(skurri, 12, "") ~= false then A.FONT_TITLE = skurri end
		end
	end
end

local defaults = {
	clock24 = true,     -- 24h clock in the minimap footer
	minimapMenu = true, -- the ox on the minimap banner, opens the settings
	coords  = true,     -- coordinates in the minimap footer
	hideBags = true,    -- hide the bag buttons next to the micro menu
	style = "warcamp",  -- look: "warcamp", a flat theme, "iron", "gold", "warband", "wire", "void", "shinobi" or "thirdwar"; see A.STYLES
	barFlow = true,     -- Warcamp: the liquids in the bars move
	barScale = 0.7,     -- action bar size (Edit Mode icon size, steps of 10)
	showEmpty = true,   -- empty action slots drawn faded (false: invisible)
	showKeybinds = true, -- hotkey text on action buttons
	showMacroNames = false,
	readyFlash = true,  -- flash a button once when its cooldown ends
	consTime = true,    -- consumables: time left on the icon
	cdOOC = 55,         -- class panel opacity out of combat, percent (0: hidden)
	modules = { minimap = true, tooltip = true, chat = true, unitframes = true, actionbars = true,
	            tracker = true, meter = true, maptab = true, character = true,
	            xpbar = true, buffs = true, levelup = true, castbar = true, timers = true, cooldowns = true,
	            skins = true, raidframes = true, nameplates = true, gather = true, combattext = true,
	            loot = true, upcoming = true, luaerrors = true, waypoint = true, combo = true, quickmenu = true,
	            windowart = true },   -- line drawings in the quest and NPC windows
	hide = { othercoords = true },   -- Hide anything page (A.HIDEABLE keys)
	np = { width = 124, height = 10, nameSize = 10, healthText = "percent", level = true,
	       classColors = true, cast = true, auras = 5, fade = 70, targetScale = 110,
	       threat = "auto", threatPct = true,   -- threat glow: "auto" (by group role), "dps", "tank", "off"
	       flow = "target",   -- plates whose liquid moves: "target", "all", "none" (barFlow off: none)
	       friendlyMode = "name", friendNameSize = 12 },   -- friendly plates: "name" only, "full" plate, or "blizzard"
	ch = { enchants = true, missing = "max", ilvl = true, durability = true },   -- character sheet (missing: "max" level, "always", "never")
	quick = {},         -- quick menu: rows left out ([key] = false, A.QUICK keys)
	timers = { bars = true, quests = true },   -- breath, fatigue and Feign Death; timed quests
	combo = { shape = "diamond", color = "style", place = "panel", empty = true, plates = true },   -- combo points (place: in the class "panel" or "free")
	tune = {},          -- adjustment values that differ from the defaults (A.Tune)
	loot = { window = true, cursor = true, quietAuto = true,             -- loot window
	         feed = true, feedTime = 8, feedMoney = true, feedQuality = 0, -- loot feed (feedQuality: lowest shown)
	         feedPrice = "auction",   -- or "vendor", "none"
	         feedFire = true,         -- flames on rare and better, and on quest items
	         rolls = true, rollTime = 10,                                  -- roll cards (rollTime: result stays, s)
	         rollHideAfter = "never", -- roll card goes away after your "pass", "greed" (or pass), "any" choice
	         rollList = "hover" },    -- who rolled what: on "hover", or "always"
	tip = { anchor = "fixed", hideCombat = false },   -- tooltips: "fixed" (Move frames) or "mouse"; unit ones hidden in combat
	ct = {},            -- combat text (CombatText.lua fills its defaults)
	upcoming = { show = "all", ahead = 0, price = true, banner = true },   -- spell book tab (show: "all", "new", "ranks"; ahead: levels, 0 = all)
	raidName = 10,      -- raid frames: name size
	raidFullNames = true, -- and last names too
	gatherQuest = true, -- highlight quest objects too
	gatherChest = true, -- and chests
	gatherSize = 100,   -- herb and ore highlight icon size, percent
	gatherRange = 15,   -- herb and ore highlight reach, yards   -- nameplates
	wpPillar = true,    -- waypoint: the pillar of light
	wpPillarNear = 40,  -- yards: the pillar is gone within (0: never)
	wpNear = 10,        -- and the diamond and texts (0: never)
	wpName = true,      -- and the quest's name under it
	dayNightPaths = {}, -- the day/night disc, wherever this client keeps it
	pos = {},           -- saved positions of movable frames
}
A.defaults = defaults   -- the settings window shows them on its sliders

---------------------------------------------------------------------------
-- Building blocks
---------------------------------------------------------------------------

-- A frame that never shows: parent Blizzard pieces here to retire them for good,
-- so a later :Show() from Blizzard code cannot bring them back.
A.hider = CreateFrame("Frame")
A.hider:Hide()

-- Re-parented by Blizzard in combat: they go back when it ends. Any frame waits, not
-- just protected ones: a frame can become protected after it was retired, and the
-- hider itself is once a protected frame sits in it. They were hidden, so stay unseen.
local strays = {}
local strayWatch = CreateFrame("Frame")
strayWatch:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	for o in pairs(strays) do
		strays[o] = nil
		if o.oxRetired and o:GetParent() ~= A.hider then o:SetParent(A.hider) end
	end
end)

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
				if not o.oxRetired or p == A.hider then return end
				if InCombatLockdown() then
					strays[o] = true
					strayWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
				else
					o:SetParent(A.hider)
				end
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

-- Warcamp's liquids move: the fill's art again, drifting over the fill, and light drifting
-- over that at another speed. Both are as wide as the bar and cut to its filled part by a mask.
-- art, its speed, light, its speed (bar widths per second, below 0: to the left), the light's
-- strength and color (none: the bar's own color, for both).
local FLOWS = {
	blood  = { "blood", 0.030, "sheen", -0.021, 0.80 },
	bar    = { "bar", 0.050, "ripple", -0.035, 0.30 },
	mana   = { "mana", 0.045, "ripple", -0.034, 1, { 0.30, 0.50, 0.70 } },
	rage   = { "rage", 0.035, "ripple", -0.050, 1, { 0.75, 0.30, 0.06 } },
	poison = { "poison", 0.025, "ripple", -0.020, 1, { 0.22, 0.40, 0.08 } },
	shadow = { "shadow", 0.030, "ripple", -0.045, 1, { 0.30, 0.14, 0.45 } },
	holy   = { "holy", 0.020, "ripple", 0.050, 1, { 0.45, 0.38, 0.18 } },
	arcane = { "arcane", 0.050, "ripple", -0.060, 1, { 0.45, 0.20, 0.50 } },
}
local flows = {}   -- bar -> its moving layers
-- The game can put a bar off limits after it was set up: any call on it then throws, and
-- IsForbidden still says no. So every touch after that goes through pcall.
local flowClock = CreateFrame("Frame")
flowClock:Hide()

-- the color may be hidden (secret): only handed on
local function flowTint(bar, f)
	local r, g, b = bar:GetStatusBarColor()
	f.base:SetVertexColor(r, g, b)
	f.light:SetVertexColor(r, g, b, f.spec[5])
end

local function flowMove(bar, f, now)
	local s = f.spec
	local u = (f.phase - now * s[2]) % 1
	f.base:SetTexCoord(u, u + 1, 0, 1)
	u = (f.phase - now * s[4]) % 1
	local v = 0.08 + 0.08 * math.sin(now * 0.7 + f.phase * 6.28)
	f.light:SetTexCoord(u, u + 0.9, v, v + 0.84)
	if not s[6] then pcall(flowTint, bar, f) end
end

local function flowStep(bar, f, now)
	local seen = bar:IsVisible()   -- can be secret too: then it moves, seen or not
	if (issecretvalue and issecretvalue(seen)) or seen then flowMove(bar, f, now) end
end

local flowWait = 0
flowClock:SetScript("OnUpdate", function(_, dt)
	flowWait = flowWait + dt
	if flowWait < 0.03 then return end
	flowWait = 0
	local now = GetTime()
	for bar, f in pairs(flows) do
		if f.spec and not f.still and now >= (f.retry or 0) and not pcall(flowStep, bar, f, now) then
			f.retry = now + 1   -- off limits: asked again in a second
		end
	end
end)

-- kind: a key of FLOWS; anything else stops the bar's movement.
local function applyFlow(bar, kind)
	local spec = A.Style() == "warcamp" and FLOWS[kind] or nil
	local f = flows[bar]
	if not f then
		if not spec then return end
		f = { phase = math.random() }
		f.base, f.light, f.mask = bar:CreateTexture(), bar:CreateTexture(), bar:CreateMaskTexture()
		f.mask:SetTexture(A.WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "NEAREST")
		for _, t in ipairs({ f.base, f.light }) do
			t:SetAllPoints(bar)
			t:AddMaskTexture(f.mask)
		end
		f.light:SetBlendMode("ADD")
		flows[bar] = f
	end
	local fill = bar:GetStatusBarTexture()
	if fill and f.fill ~= fill then
		f.fill = fill
		f.mask:ClearAllPoints()
		f.mask:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 0)   -- never without a size, also on an empty bar
		f.mask:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
		local layer, sub = fill:GetDrawLayer()
		sub = math.min(sub or 0, 5)
		f.base:SetDrawLayer(layer or "ARTWORK", sub + 1)
		f.light:SetDrawLayer(layer or "ARTWORK", sub + 2)
	end
	if f.spec ~= spec then
		f.spec = spec
		if spec then
			f.base:SetTexture(ownArt(spec[1]), "REPEAT", "CLAMP", SMOOTH)
			f.light:SetTexture(ownArt(spec[3]), "REPEAT", "CLAMP", SMOOTH)
			local c = spec[6]
			if c then
				f.base:SetVertexColor(1, 1, 1)
				f.light:SetVertexColor(c[1], c[2], c[3], spec[5])
			end
			flowMove(bar, f, GetTime())
		end
	end
	local on = spec ~= nil and not f.still and A.db.barFlow ~= false
	f.base:SetShown(on)
	f.light:SetShown(on)
	if on then flowClock:Show() end
end
local function setFlow(bar, kind) pcall(applyFlow, bar, kind) end

local function flowShow(f, on)
	f.base:SetShown(on)
	f.light:SetShown(on)
end

-- After the setting changed.
function A.RefreshFlow()
	local on = A.db.barFlow ~= false
	for _, f in pairs(flows) do pcall(flowShow, f, on and f.spec ~= nil and not f.still) end
	flowClock:SetShown(on and next(flows) ~= nil)
end

-- One bar without its moving layers (still = true), or with them again: the plain fill
-- under them has the same art and color.
function A.StillFlow(bar, still)
	local f = flows[bar]
	if not f or (f.still or false) == still then return end
	f.still = still
	local on = not still and f.spec ~= nil and A.db.barFlow ~= false
	if on then pcall(flowMove, bar, f, GetTime()) end   -- its color may have changed meanwhile
	pcall(flowShow, f, on)
end

-- A health bar's fill. Bars take a file only, so how it shrinks is set on the texture after.
function A.BloodFill(bar)
	bar:SetStatusBarTexture(A.BLOOD)
	local t = bar:GetStatusBarTexture()
	if t and A.OwnArt() then t:SetTexture(A.BLOOD, nil, nil, SMOOTH) end
	setFlow(bar, "blood")
end

-- A power bar's fill. Warcamp draws rage and mana in their own colors; the rest is tinted.
local OWN_POWER = { RAGE = "rage", MANA = "mana" }
function A.PowerFill(bar, token, c)
	local own = A.Style() == "warcamp" and OWN_POWER[token] or nil
	if bar.oxPower ~= own then
		bar.oxPower = own
		local file = own and ownArt(own) or A.BAR
		bar:SetStatusBarTexture(file)
		local t = bar:GetStatusBarTexture()
		if t and own then t:SetTexture(file, nil, nil, SMOOTH) end
	end
	if own then bar:SetStatusBarColor(1, 1, 1) else bar:SetStatusBarColor(c[1], c[2], c[3]) end
	setFlow(bar, own or "bar")
end

-- A cast bar's fill. Grey in every look: the color tells the cast's state.
function A.CastFill(bar)
	if A.Style() ~= "warcamp" then bar:SetStatusBarTexture(A.BAR) return end
	local file = ownArt("cast")
	bar:SetStatusBarTexture(file)
	local t = bar:GetStatusBarTexture()
	if t then t:SetTexture(file, nil, nil, SMOOTH) end
end

-- A debuff bar's fill by kind (Debuffs.lua); false: this look has none of its own.
local KIND_ART = { bleed = "blood", fire = "rage" }
function A.KindFill(bar, kind)
	if A.Style() ~= "warcamp" or kind == "ox" then return false end
	local file = ownArt(KIND_ART[kind] or kind)
	bar:SetStatusBarTexture(file)
	local t = bar:GetStatusBarTexture()
	if t then t:SetTexture(file, nil, nil, SMOOTH) end
	local c = kind == "bleed" and A.C.blood or { 1, 1, 1 }
	bar:SetStatusBarColor(c[1], c[2], c[3])
	setFlow(bar, KIND_ART[kind] or kind)   -- ice and iron stand still
	return true
end

-- Call fn(w, h) now and on every resize. Sizes can be secret on this client (a
-- tooltip around a secret text): those are skipped and the last look stays.
local function onSize(f, fn)
	local function run(_, w, h)
		if issecretvalue and (issecretvalue(w) or issecretvalue(h)) then return end
		if w and h and w > 0 and h > 0 then fn(w, h) end
	end
	f:HookScript("OnSizeChanged", run)
	run(f, f:GetSize())
end

-- Strip: aged paper (Media\\parchment) with a bronze rule along one edge.
function A.Parchment(frame, ruleEdge, sublevel)
	local bg = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel or 0)
	bg:SetAllPoints()
	bg:SetTexture(A.PARCHMENT)
	if A.OwnArt() then
		-- cloth keeps its weave at any width; a title's lower edge hangs torn
		bg:SetTexture(A.PARCHMENT, "REPEAT", "CLAMP", SMOOTH)
		local hem
		if ruleEdge == "BOTTOM" then
			hem = frame:CreateTexture(nil, "BORDER")
			hem:SetTexture(ownArt("hem"), "REPEAT", "CLAMP", SMOOTH)
			hem:SetPoint("TOPLEFT", frame, "BOTTOMLEFT")
			hem:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT")
			hem:SetHeight(9)
		end
		onSize(frame, function(w, h)
			bg:SetTexCoord(0, w / (h * 8), 0, 1)
			if hem then hem:SetTexCoord(0, w / 144, 0, 1) end
		end)
		if hem then return bg end
	end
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
		if A.Flat() or A.Style() == "wire" then   -- wire: white art, tinted
			r, g, b = unpack(self.plain and A.C.edge2 or A.C.active)
		else
			r, g, b = unpack(self.plain and (A.Iron() and A.C.edge2iron or A.C.edge2) or { 1, 1, 1 })
		end
	end
	for _, t in ipairs(self.pieces) do t:SetVertexColor(r, g, b, a or 1) end
	for _, t in ipairs(self.decor or {}) do t:SetAlpha(a or 1) end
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

-- The main frame of the looks with their own art: bands that repeat instead of stretching, an
-- ornament on each corner and, on the larger frames, horns above and spikes below
-- that reach out of the frame. Art: band 21px thick, corners 128px per
-- quarter with the frame's own corner 48px in.
local function artFrame(parent, f, size)
	local function piece(file, layer, sub, wrapX, wrapY)
		local x = f:CreateTexture(nil, layer, nil, sub)
		x:SetTexture(ownArt(file), wrapX, wrapY, SMOOTH)
		return x
	end
	local top, bottom = piece("edge-h", "BORDER", 0, "REPEAT", "CLAMP"), piece("edge-h", "BORDER", 0, "REPEAT", "CLAMP")
	local left, right = piece("edge-v", "BORDER", 0, "CLAMP", "REPEAT"), piece("edge-v", "BORDER", 0, "CLAMP", "REPEAT")
	-- Dead Channel cuts two corners off: its bands stop short, under the corner art
	local short0 = A.Style() == "wire" and 40 or 0
	f.pieces, f.decor = { top, bottom, left, right }, {}
	local corners = {}
	local function corner(file, sub, point, dx, dy, l, t)
		local x = piece(file, "ARTWORK", sub)
		x:SetTexCoord(l, l + 0.5, t, t + 0.5)
		corners[#corners + 1] = { x, point, dx, dy }
		return x
	end
	for _, c in ipairs({ { "TOPLEFT", -1, 1, 0, 0 }, { "TOPRIGHT", 1, 1, 0.5, 0 },
		{ "BOTTOMLEFT", -1, -1, 0, 0.5 }, { "BOTTOMRIGHT", 1, -1, 0.5, 0.5 } }) do
		f.pieces[#f.pieces + 1] = corner("corner", 0, unpack(c))
		if size >= 16 and A.Style() ~= "warcamp" then
			f.decor[#f.decor + 1] = corner("tusk", 1, unpack(c))
		end
	end
	local function layout(w, h)
		local short = math.min(w, h)
		local k = math.min(size * 0.021, short / 128)   -- art px to screen px; small frames get finer iron
		top:SetHeight(24 * k); bottom:SetHeight(24 * k)
		left:SetWidth(24 * k); right:SetWidth(24 * k)
		local i = short0 * k
		top:SetPoint("TOPLEFT", i, 0); top:SetPoint("TOPRIGHT", -i, 0)
		bottom:SetPoint("BOTTOMLEFT", i, 0); bottom:SetPoint("BOTTOMRIGHT", -i, 0)
		left:SetPoint("TOPLEFT", 0, -i); left:SetPoint("BOTTOMLEFT", 0, i)
		right:SetPoint("TOPRIGHT", 0, -i); right:SetPoint("BOTTOMRIGHT", 0, i)
		w, h = w - 2 * i, h - 2 * i
		top:SetTexCoord(0, w / (512 * k), 0, 24 / 128)
		bottom:SetTexCoord(0, w / (512 * k), 104 / 128, 1)
		left:SetTexCoord(0, 24 / 128, 0, h / (512 * k))
		right:SetTexCoord(104 / 128, 1, 0, h / (512 * k))
		for _, c in ipairs(corners) do
			local x, point, dx, dy = c[1], c[2], c[3], c[4]
			x:SetSize(128 * k, 128 * k)
			x:ClearAllPoints()
			x:SetPoint(point, f, point, dx * 48 * k, dy * 48 * k)
		end
		f.roomy = short >= 44
		for i, x in ipairs(f.decor) do x:SetShown(f.roomy and not (i == 1 and f.badged)) end
	end
	-- a badge sits on the top left corner: its ornament makes way
	function f.SetBadged(on)
		f.badged = on
		if f.decor[1] then f.decor[1]:SetShown(f.roomy and not on) end
	end
	layout(200, 200)   -- until the real size is known
	onSize(f, layout)
	f:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	dropShadow(parent, f)
end

-- The same looks: the horned skull, ox hologram, black sun, fox mask or keystone on top of a window's frame. Nothing in Warcamp and the other styles.
function A.Crest(edge, width)
	if not A.OwnArt() or A.Style() == "warcamp" then return end
	width = width or 84
	local t = edge:CreateTexture(nil, "OVERLAY", nil, 2)
	t:SetTexture(ownArt("crest"), nil, nil, SMOOTH)
	t:SetSize(width, width * 144 / 256)
	t:SetPoint("BOTTOM", edge, "TOP", 0, -width * 0.09)
	return t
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
	if A.OwnArt() and not plain then
		artFrame(parent, f, size)
		return f
	end
	-- one art for all frames (the corner studs were dropped); main frames stay
	-- full gold with a shadow, small ones are tinted bronze
	local file = A.OwnArt() and ownArt("thin") or A.MEDIA .. (A.Iron() and "frame-iron" or "frame-plain")
	local c = 0.25
	local function piece(l, r, t, b)
		local x = f:CreateTexture(nil, "BORDER")
		x:SetTexture(file, nil, nil, SMOOTH)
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
	t:SetAlpha(alpha or 1)
	if A.Style() == "warcamp" then
		-- leather keeps its grain at any size
		t:SetTexture(A.FELT, "REPEAT", "REPEAT", SMOOTH)
		onSize(frame, function(w, h) t:SetTexCoord(0, w / 512, 0, h / 512) end)
	else
		t:SetTexture(A.FELT, nil, nil, SMOOTH)
	end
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
	local function piece(name, wrap)
		local t = f:CreateTexture(nil, "OVERLAY")
		t:SetTexture(A.MEDIA .. name, A.OwnArt() and (wrap or "CLAMP") or nil, A.OwnArt() and "CLAMP" or nil, SMOOTH)
		return t
	end
	local l, r, m
	if A.OwnArt() then
		l, r, m = piece(A.Style() .. "-cap-left"), piece(A.Style() .. "-cap-right"), piece(A.Style() .. "-mid", "REPEAT")
	else
		l, r, m = piece("barcap-left"), piece("barcap-right"), piece("bar-mid")
	end
	m:SetPoint("TOPLEFT", l, "TOPRIGHT")
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
	m:SetTexCoord(0.25, 0.75, 0, 1)
	f.pieces = { l, r, m }
	local cap = 32
	local function tile(w)   -- the iron repeats along the bar instead of stretching
		if A.OwnArt() then m:SetTexCoord(0, math.max(w, 1) / (cap * 4), 0, 1) end
	end
	-- the casing is drawn for one bar height; this redraws it for another
	function f.SetBarHeight(hh)
		local kk = (hh and hh > 0 and hh or 12) / 12
		cap = 32 * kk
		l:SetSize(cap, cap); r:SetSize(cap, cap)
		l:ClearAllPoints(); r:ClearAllPoints()
		l:SetPoint("TOPLEFT", bar, "TOPLEFT", -23 * kk, 10 * kk)
		r:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 23 * kk, 10 * kk)
		local w = bar:GetWidth()
		if not (issecretvalue and issecretvalue(w)) then tile(w) end
	end
	f.SetBarHeight(h)
	if A.OwnArt() then
		f:SetAllPoints(bar)
		onSize(f, tile)
	end
	return f
end

function A.Ink(fs)
	fs:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
	if A.DarkStrips() then
		fs:SetShadowColor(0, 0, 0, A.OwnArt() and 0.9 or 0.6)
		fs:SetShadowOffset(1, -1)
		return
	end
	fs:SetShadowColor(1, 0.95, 0.82, 0.35)
	fs:SetShadowOffset(0.6, -0.6)
end

-- With the chat hidden, the line also shows where the game's red errors do.
function A.Print(msg)
	msg = "|cffffb84dOxUI|r " .. msg
	print(msg)
	if A.char and A.char.chatHidden and UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 1, 1) end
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

	{ section = "Portrait" },
	{ key = "combaticon", label = "Combat icon on your portrait", flag = true },
	{ key = "pvpicon", label = "PvP badge on your portrait", flag = true },

	-- on the Minimap and Chat pages instead
	{ key = "minimap", page = "Minimap", label = "Hide the whole minimap", flag = true,
	  tip = "With its zone banner, clock and coordinates, the micro menu under it and the addon drawer." },
	{ key = "othercoords", page = "Minimap", label = "Hide other addons' coordinates", flag = true,
	  tip = "Coordinate text another addon or the game puts on the minimap, next to OxUI's own." },
	{ key = "tracking", page = "Minimap", label = "Hide tracking button", frames = function() return { cl() and cl().Tracking, MiniMapTracking } end },
	{ key = "mail", page = "Minimap", label = "Hide mail icon", frames = function()
		local ind = cl() and cl().IndicatorFrame
		return { ind and ind.MailFrame, MiniMapMailFrame }
	end },
	{ key = "drawer", page = "Minimap", label = "Hide addon button drawer (the arrow)", frames = function() return { OxUIDrawerTab } end },
	{ key = "micro", page = "Minimap", label = "Hide micro menu", frames = function() return { OxUIMicroMenu } end },
	{ key = "bags", page = "Minimap", label = "Hide bag buttons", get = function() return A.db.hideBags end, set = function(v) A.db.hideBags = v end },
	{ key = "chatsocial", page = "Chat", label = "Hide friends button", frames = function() return { QuickJoinToastButton } end },
	{ key = "chatchannels", page = "Chat", label = "Hide channels button", frames = function() return { ChatFrameChannelButton } end },
	{ key = "chatmenu", page = "Chat", label = "Hide chat menu button", frames = function() return { ChatFrameMenuButton } end,
	  tip = "Languages, emotes and chat types." },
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
--    anchor, tooltip, only (candidate filters: includeSpellIDs, maxDuration...),
--    level (frame level), dispel (edge in the debuff type's color), onButton (more skin for each icon). Returns the container, or nil where the client lacks it.
-- groups: several kinds one after the other in the same row, each a table with its own key
--    and filter, groupGap (room before it), and any of the above in place of the row's.
A.HAS_AURA_CONTAINER = C_XMLUtil and C_XMLUtil.GetTemplateInfo
	and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate") and true or false

-- A debuff type's color (magic blue, poison green...); nil without a type.
function A.DispelColor(kind)
	local ok, c = pcall(function() return kind and AuraUtil.GetAuraBorderColor(kind) end)
	return ok and c or nil
end

-- The frame around an icon in its debuff type's color. The client paints it, so it
-- works in combat too; without a type it keeps the usual edge. Buffs as well: blue is
-- magic, which can be purged.
local function dispelEdge(b, e)
	local style = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
	if not (style and b.AddDispelTypeTexture) then return end
	local none = CreateColor(A.C.edge2[1], A.C.edge2[2], A.C.edge2[3], 1)
	for _, t in ipairs(e.pieces) do
		local ok, err = pcall(b.AddDispelTypeTexture, b, t, {
			style = style.PreserveAsset, showWithoutDispelType = true, showWhenHelpful = true,
			customDispelColorMap = { None = none },
		})
		if not ok then A.LogError("dispel color", err) return end
	end
end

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
	if o.dispel then dispelEdge(b, e) end
	if o.onButton then o.onButton(b, cd, e) end
end

function A.AuraContainer(parent, o)
	if not A.HAS_AURA_CONTAINER then return end
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	if not ok or not c then
		if not ok then A.LogError("aura row", c) end
		return
	end
	c:SetSize(1, 1)
	if o.level then c:SetFrameLevel(o.level) end   -- before its icons are made: later would move them too
	c.oxButtons = {}
	local groups = o.groups or { o }
	local function addGroup(g, i)
		if g ~= o then setmetatable(g, { __index = o }) end
		g.key, g.buttons = g.key or "ox", {}
		g.layout = {
			elementSpacing = g.gap or 3, lineSpacing = g.lineGap or 3, groupLineSpacing = g.lineGap or 3,
			elementWidth = g.w, elementHeight = g.h, groupSpacing = g.groupGap or 0, layoutIndex = i,
		}
		c:AddAuraGroup(g.key, g.filter, {
			maxFrameCount = g.max or 8,
			candidateFilters = g.only,
			sortMethod = AuraContainerSortMethod and AuraContainerSortMethod.Expiration,
			sortDirection = AuraContainerSortDirection and AuraContainerSortDirection.Normal,
			initializeFrame = function(b)
				skinAuraButton(b, g)
				g.buttons[#g.buttons + 1] = b
				c.oxButtons[#c.oxButtons + 1] = b
			end,
			layout = g.layout,
		})
		c:SetAuraGroupLayout(g.key, g.layout)
		if c.SetAuraGroupFilterString then c:SetAuraGroupFilterString(g.key, g.filter) end
		if c.SetAuraGroupMaxFrameCount then c:SetAuraGroupMaxFrameCount(g.key, g.max or 8) end
		c:SetAuraGroupEnabled(g.key, true)   -- groups start switched off
	end
	local okG, err = pcall(function()
		for i, g in ipairs(groups) do addGroup(g, i) end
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
	-- new icon size and count for one group, applied to the buttons already made too
	function c.oxSizeGroup(g, w, h, max)
		g.w, g.h, g.max = w, h, max or g.max
		g.layout.elementWidth, g.layout.elementHeight = w, h
		pcall(c.SetAuraGroupLayout, c, g.key, g.layout)
		if c.SetAuraGroupMaxFrameCount then pcall(c.SetAuraGroupMaxFrameCount, c, g.key, g.max or 8) end
		local crop = (1 - (h / w)) / 2 * 0.84
		for _, b in ipairs(g.buttons) do
			pcall(function()   -- refused while auras are secret
				b:SetSize(w, h)
				if b.Icon then b.Icon:SetTexCoord(0.08, 0.92, 0.08 + crop, 0.92 - crop) end
			end)
		end
		if c.oxUnit then pcall(c.UpdateAllAuras, c) end
	end
	-- the same for a row with a single group
	function c.oxResize(w, h, max) c.oxSizeGroup(groups[1], w, h, max) end
	-- other spells to show; false when the client refuses right now (combat)
	function c.oxSetOnly(only, key)
		return (pcall(c.SetAuraGroupCandidateFilters, c, key or "ox", only))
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

-- Between KeepAuras(true) and (false) your buffs are asked for once, however many look
-- through them: every answer is a new table. For one go only, never across frames.
local kept, keptAt = {}, nil
function A.KeepAuras(on)
	wipe(kept)
	keptAt = on and GetTime() or nil
end
function A.AuraByIndex(unit, i, filter)
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
	local keep = keptAt and keptAt == GetTime() and unit == "player" and filter == "HELPFUL"
	if keep and kept[i] ~= nil then return kept[i] or nil end
	local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
	if not ok then return nil, true end
	if keep then kept[i] = d or false end
	return d
end

-- All auras of a unit matching filter, as a list (up to max), trying in turn the
-- ways this client may allow addon code to read them; in combat some are
-- blocked. Returns list, how (the way that worked).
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

---------------------------------------------------------------------------
-- Adjustments: the small numbers of every part (sizes, gaps, fonts, opacity)
-- as settings. A part declares them at file load and reads them when it
-- builds; the settings window lists them on the part's page.
--   A.Tunable(page, key, label, default, min, max, step, opts)
--     opts.group heading it goes under (groups in the order they first appear)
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
	if not ok then A.LogError("adjustment " .. spec.key, r) return false end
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
A.enabled = {}   -- [module name] = true once it has started this session
function A.Module(name, enable)
	A.modules[#A.modules + 1] = { name = name, enable = enable }
end

---------------------------------------------------------------------------
-- Move mode: every movable part in one place (Move frames in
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
	b.label = fs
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
	-- asks once: the first click only arms it
	local armed
	local function disarm(self)
		if armed then armed:Cancel(); armed = nil end
		self.label:SetText("Reset all")
	end
	local reset = textButton(toolbar, "Reset all", function(self)
		if armed then
			disarm(self)
			A.MoveMode("reset")
		else
			self.label:SetText("Sure?")
			armed = C_Timer.NewTimer(4, function() disarm(self) end)
		end
	end)
	reset:SetScript("OnHide", disarm)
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
		GameTooltip:AddLine("Drag to move, Shift for no snapping", 1, 1, 1)
		GameTooltip:AddLine("Right-click to reset", 1, 1, 1)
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
	if InCombatLockdown() then A.Print("can't do that in combat") return end
	if cmd == "reset" then
		for _, spec in ipairs(A.movers) do resetOne(spec) end
		A.Print("positions reset")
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
		if A.OnMoveMode then A.OnMoveMode(false, true) end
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
	-- 10: what the removed aura test wrote down
	function(db) db.reports = nil end,
	-- 11: the consumables start above the player frame; a spot carried over from the old
	-- weapon button, under it, was never picked by hand
	function(db)
		local p = db.pos and db.pos.consumables
		if type(p) == "table" and p[1] == "TOPLEFT" and p[3] == "CENTER" and type(p[4]) == "number" and type(p[5]) == "number"
			and math.abs(p[4] + 374) < 1 and math.abs(p[5] + 236) < 1 then db.pos.consumables = nil end
	end,
	-- 12: the level-up banner's distance slider became a handle; two switches are gone
	function(db)
		local y = db.tune and tonumber(db.tune["lu.y"])
		if y then
			db.pos = db.pos or {}
			db.pos.levelup = db.pos.levelup or { "TOP", "UIParent", "TOP", 0, -y }
			db.tune["lu.y"] = nil
		end
		if type(db.ct) == "table" then db.ct.worldFont = nil end
		if type(db.upcoming) == "table" then db.upcoming.chat = nil end
	end,
	-- 13: the chat's side buttons hide one by one
	function(db)
		local h = type(db.hide) == "table" and db.hide
		if not h then return end
		if h.chatbuttons then h.chatsocial, h.chatchannels, h.chatmenu = true, true, true end
		h.chatbuttons = nil
	end,
	-- 14: other people's hits were shown unless switched off; now it's the other way round
	function(db) if type(db.ct) == "table" then db.ct.others = false end end,
	-- 15: and then the option went
	function(db) if type(db.ct) == "table" then db.ct.others = nil end end,
	-- 16: options that went; what they were set to goes back to the default
	-- (cdPulse stays: each character turns it into its own choices, Cooldowns.lua)
	function(db)
		db.bloodHealth, db.warHorns, db.consSwap, db.cdBuffTime, db.cdFlash = nil, nil, nil, nil, nil
		if type(db.upcoming) == "table" then db.upcoming.total = nil end
		if type(db.hide) == "table" then db.hide.bararts = nil end
		if type(db.tune) == "table" then db.tune["chat.tabW"], db.tune["xp.repH"] = nil, nil end
	end,
	-- 17: the raid frames' health bars are the look's
	function(db) db.raidBar = nil end,
	-- 18: the addon drawer opens on hover only
	function(db) db.drawerOpen = nil end,
	-- 19: the drawings in quest and NPC windows are a part of their own
	function(db)
		if db.windowArt == false then
			db.modules = db.modules or {}
			db.modules.windowart = false
		end
		db.windowArt = nil
	end,
	-- 20: /ox meter is gone, and the frame it picked with it
	function(db) db.meterFrame = nil end,
	-- 21: the debuffs over the target frame are always bars
	function(db)
		db.debuffs = nil
		if type(db.tune) == "table" then db.tune["cd.debuff"] = nil end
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
local NOT_EXPORTED = { errors = true, layoutBackup = true, gatherSaved = true, npNPCSaved = true, combatLogPrev = true, schema = true,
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
-- Error log: the last few errors with a stack, kept across /reload (settings: Bug grabber)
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

-- The log as plain text, newest first; nil when it is empty.
function A.ErrorText()
	local list = A.db.errors
	if not list or #list == 0 then return end
	local out = {}
	for i = #list, 1, -1 do
		local e = list[i]
		out[#out + 1] = ("%s  %s%s\n%s\n%s"):format(e.where, e.time or "",
			(e.count or 1) > 1 and (" x" .. e.count) or "", e.msg, e.stack or "")
	end
	return table.concat(out, "\n")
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
			A.enabled[m.name] = ok
			if not ok then
				A.LogError("module " .. m.name, err)
				A.Print("module " .. m.name .. " failed: " .. tostring(err) .. " (/ox, Bug grabber)")
			end
		end
	end
end)

---------------------------------------------------------------------------
-- /ox
---------------------------------------------------------------------------
SLASH_OXUI1 = "/ox"
SLASH_OXUI2 = "/oxui"
-- /ox opens and closes the settings: everything is there.
SlashCmdList.OXUI = function() if A.ToggleOptions then A.ToggleOptions() end end

---------------------------------------------------------------------------
-- Combo points sit on one enemy, but the game's count doesn't say which: it stays
-- up when you switch targets. The one you had targeted when it last changed has them.
-- Kept by GUID, and by nameplate for when GUIDs can't be read.
---------------------------------------------------------------------------
local CP = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
local comboCount, comboGUID, comboPlate, comboSwitch = nil, nil, nil, 0
local comboFns = {}

local function plain(fn, ...)
	local ok, v = pcall(fn, ...)
	if ok and v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end
end

local function claimCombo()
	if not plain(UnitExists, "target") then return end
	comboGUID, comboPlate = plain(UnitGUID, "target"), nil
	for _, p in ipairs(C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates() or {}) do
		local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
		if u and plain(UnitIsUnit, u, "target") then comboPlate = u break end
	end
end

-- Your points on your living target, and the most there can be.
function A.ComboOnTarget()
	local cur, max = plain(UnitPower, "player", CP), plain(UnitPowerMax, "player", CP) or 0
	if not cur then return 0, max end
	if cur ~= comboCount then
		comboCount = cur
		if cur > 0 then claimCombo() else comboGUID, comboPlate = nil, nil end
	end
	if cur == 0 or not plain(UnitExists, "target") or plain(UnitIsDead, "target") then return 0, max end
	local guid = plain(UnitGUID, "target")
	local mine
	if guid and comboGUID then mine = guid == comboGUID
	else mine = comboPlate and plain(UnitIsUnit, comboPlate, "target") end
	return mine and cur or 0, max
end

-- fn runs when the points, or whom they are on, may have changed
function A.OnCombo(fn) comboFns[#comboFns + 1] = fn end

local _, comboClass = UnitClass("player")
if comboClass == "ROGUE" or comboClass == "DRUID" then
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
		pcall(ev.RegisterUnitEvent, ev, e, "player")
	end
	for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "COMBO_TARGET_CHANGED", "NAME_PLATE_UNIT_REMOVED" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, e, unit, power)
		if e == "NAME_PLATE_UNIT_REMOVED" then
			if unit == comboPlate then comboPlate = nil end   -- the next mob may get the same one
			return
		end
		if e == "UNIT_POWER_FREQUENT" and not (issecretvalue and issecretvalue(power))
			and power ~= "COMBO_POINTS" then return end   -- energy ticks
		if e == "PLAYER_TARGET_CHANGED" then comboSwitch = GetTime()
		-- moved with the count unchanged (one on each); not when only your target changed
		elseif e == "COMBO_TARGET_CHANGED" and GetTime() - comboSwitch > 0.3 then claimCombo() end
		for _, fn in ipairs(comboFns) do pcall(fn) end
	end)
end

---------------------------------------------------------------------------
-- Enemy cast bars (nameplates, target frame): what can be kicked, and who kicked it
---------------------------------------------------------------------------
local LOCKED, KICK_HOLD = { 0.6, 0.6, 0.6 }, 1.5

function A.CastExtras(cb, fontSize)
	-- a shield on the icon's corner: can't be interrupted
	local over = CreateFrame("Frame", nil, cb)
	over:SetAllPoints(cb.icon)
	over:SetFrameLevel(cb:GetFrameLevel() + 6)
	local s = over:CreateTexture(nil, "OVERLAY")
	s:SetPoint("TOPLEFT", over, "CENTER", -2, 2)
	s:SetPoint("BOTTOMRIGHT", over, "BOTTOMRIGHT", 5, -5)
	if plain(C_Texture.GetAtlasInfo, "nameplates-InterruptShield") then s:SetAtlas("nameplates-InterruptShield")
	else s:SetTexture("Interface\\PetBattles\\PetBattle-LockIcon") end
	s:SetAlpha(0)
	cb.shield = s
	-- seconds left, on the right; the spell's name ends before it
	cb.left = over:CreateFontString(nil, "OVERLAY")
	cb.left:SetFont(A.FONT_BODY, A.FS(fontSize), "OUTLINE")
	cb.left:SetPoint("RIGHT", cb, "RIGHT", -3, 0)
	cb.left:SetJustifyH("RIGHT")
	cb.text:SetWordWrap(false)
	cb.text:SetPoint("RIGHT", cb, "RIGHT", -math.ceil(A.FS(fontSize) * 2.6) - 3, 0)
	-- interrupted: a red bar that says by whom, for a moment
	local k = CreateFrame("Frame", nil, cb)
	k:SetAllPoints()
	k:SetFrameLevel(cb:GetFrameLevel() + 7)
	local bg = k:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.blood[1], A.C.blood[2], A.C.blood[3], 1)
	k.text = k:CreateFontString(nil, "OVERLAY")
	A.SetNameFont(k.text, A.FONT_BODY, A.FS(fontSize), "OUTLINE")
	k.text:SetPoint("CENTER")   -- may be wider than the bar
	k:Hide()
	cb.kick = k
	cb:HookScript("OnHide", A.EndKick)
end

function A.EndKick(cb)
	cb.kickEnds, cb.kickNamed = nil, nil
	cb.kick:Hide()
end

-- Seconds left on the bar. cb.dur: the client's duration object, whose number may be hidden
-- but can still be written; else the cast's times, or the spell's listed cast time.
function A.CastTime(cb)
	if cb.dur and pcall(function() cb.left:SetFormattedText("%.1f", cb.dur:GetRemainingDuration()) end) then return end
	local ok, left = pcall(function() return cb.e / 1000 - GetTime() end)
	if not ok or (issecretvalue and issecretvalue(left)) then left = cb.est and cb.est / 1000 - (GetTime() - cb.t0) end
	if left then cb.left:SetFormattedText("%.1f", math.max(0, left)) else cb.left:SetText("") end
end

-- notInt can be hidden from us: then the client picks the color and the shield itself.
function A.PaintKickable(cb, notInt)
	local amber = A.C.amber
	cb:SetStatusBarColor(amber[1], amber[2], amber[3])
	cb.shield:SetAlpha(0)
	if issecretvalue and issecretvalue(notInt) then
		local tex = cb:GetStatusBarTexture()
		if tex and tex.SetVertexColorFromBoolean then
			pcall(tex.SetVertexColorFromBoolean, tex, notInt, CreateColor(LOCKED[1], LOCKED[2], LOCKED[3]),
				CreateColor(amber[1], amber[2], amber[3]))
		end
		if cb.shield.SetAlphaFromBoolean then pcall(cb.shield.SetAlphaFromBoolean, cb.shield, notInt, 1, 0) end
	elseif notInt then
		cb:SetStatusBarColor(LOCKED[1], LOCKED[2], LOCKED[3])
		cb.shield:SetAlpha(1)
	end
end

-- Who used an interrupt last, you or your group: the guess for when the game doesn't
-- say who stopped a cast.
local KICKS = { ["Kick"] = true, ["Pummel"] = true, ["Shield Bash"] = true, ["Counterspell"] = true,
	["Counterspell - Silenced"] = true, ["Earth Shock"] = true, ["Wind Shear"] = true, ["Silence"] = true,
	["Spell Lock"] = true, ["Silencing Shot"] = true, ["Feral Charge"] = true, ["Hammer of Justice"] = true,
	["Rebuke"] = true, ["Skull Bash"] = true }
local kicker, kickedAt = nil, 0
local kicks = CreateFrame("Frame")
kicks:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
kicks:SetScript("OnEvent", function(_, _, unit, _, spellID)
	pcall(function()
		if unit ~= "player" and unit ~= "pet" and not unit:find("^party") and not unit:find("^raid") then return end
		if KICKS[C_Spell.GetSpellName(spellID)] then kicker, kickedAt = unit, GetTime() end
	end)
end)

-- A cast on this bar was interrupted. by: the GUID of who did it, may be nil or hidden.
function A.ShowKick(cb, unit, spellID, by)
	local name, last, class
	if type(by) == "string" and UnitNameFromGUID then
		local ok, n, l = pcall(UnitNameFromGUID, by)
		if ok then name, last = n, l end
		local okC, _, c = pcall(UnitClassFromGUID, by)
		if okC then class = c end
	end
	if type(name) == "nil" and kicker and GetTime() - kickedAt < 0.5
		and plain(UnitIsUnit, kicker .. "target", unit) ~= false then
		local ok, n, l = pcall(UnitName, kicker)
		if ok then name, last = n, l end
		local okC, _, c = pcall(UnitClass, kicker)
		if okC then class = c end
	end
	local named = type(name) ~= "nil"
	if cb.kickEnds and cb.kickNamed and not named then return end   -- told twice, once without the name
	local hex = "ffffffff"
	if class and not (issecretvalue and issecretvalue(class)) then
		local r, g, b = A.ClassColor(class)
		if r then hex = ("ff%02x%02x%02x"):format(r * 255, g * 255, b * 255) end
	end
	local t = cb.kick.text
	-- surname second, as UnitName gives it; both may be hidden, which SetFormattedText takes
	if not (named and pcall(t.SetFormattedText, t, type(last) ~= "nil" and "Interrupted by |c%s%s %s|r" or "Interrupted by |c%s%s|r",
		hex, name, last)) then t:SetText("Interrupted") end
	local okT, icon = pcall(C_Spell.GetSpellTexture, spellID)
	if okT and type(icon) ~= "nil" then pcall(cb.icon.SetTexture, cb.icon, icon) end
	cb.timer = nil
	cb.shield:SetAlpha(0)
	cb.kickEnds, cb.kickNamed = GetTime() + KICK_HOLD, named
	cb.kick:Show()
	cb:Show()
end

-- For the bar's OnUpdate: true while that shows; hides the bar when its time is up.
function A.KickTick(cb)
	if not cb.kickEnds then return false end
	if GetTime() > cb.kickEnds then cb:Hide() end
	return true
end

-- Is this event an interrupt? A channel's end is one only when it says who did it.
function A.IsKick(e, by)
	if e == "UNIT_SPELLCAST_INTERRUPTED" then return true end
	if e ~= "UNIT_SPELLCAST_CHANNEL_STOP" or type(by) ~= "string" or not UnitNameFromGUID then return false end
	local ok, name = pcall(UnitNameFromGUID, by)   -- may be an empty GUID on a normal end
	return ok and type(name) ~= "nil"
end
