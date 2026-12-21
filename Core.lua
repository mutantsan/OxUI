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
---------------------------------------------------------------------------
A.STYLES = {
	{ key = "iron",    name = "Forged iron" },
	{ key = "gold",    name = "Gold" },
	{ key = "tokyo",   name = "Tokyo Night" },
	{ key = "nord",    name = "Nord" },
	{ key = "onedark", name = "One Dark Pro" },
	{ key = "bw",      name = "Black'n'White" },
}

local function hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

local PALETTES = {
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
	coords  = true,     -- coordinates in the minimap footer
	hideBags = true,    -- hide the bag buttons next to the micro menu
	style = "iron",     -- look: "iron" (default), "gold", or a flat theme; see A.STYLES
	bloodHealth = true, -- crimson liquid health fills (reaction shown as a thin top strip)
	barScale = 0.7,     -- action bar size (Edit Mode icon size, steps of 10)
	showEmpty = true,   -- empty action slots drawn faded (false: invisible)
	showKeybinds = true, -- hotkey text on action buttons
	readyFlash = true,  -- flash a button once when its cooldown ends
	modules = { minimap = true, tooltip = true, chat = true, unitframes = true, actionbars = true,
	            tracker = true, meter = true, character = true,
	            xpbar = true, buffs = true, poisons = true, levelup = true, castbar = true, cooldowns = true,
	            skins = true, raidframes = true, nameplates = true, gather = true, combattext = true },
	hidden = {},        -- frames hidden with /ox hide, by name,
	hide = { daynight = true },   -- Hide anything page (A.HIDEABLE keys)
	np = { width = 124, height = 10, nameSize = 10, healthText = "percent", level = true,
	       classColors = true, cast = true, auras = 5, fade = 70, targetScale = 110 },
	tune = {},          -- fine-tuning values that differ from the defaults (A.Tune)
	ct = {},            -- combat text (CombatText.lua fills its defaults)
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
	if obj.SetParent then obj:SetParent(A.hider) end
	if obj.Hide then obj:Hide() end
	if not obj.oxRetired and obj.SetParent then
		obj.oxRetired = true
		hooksecurefunc(obj, "SetParent", function(o, p)
			if p ~= A.hider and not (protected and InCombatLockdown()) then o:SetParent(A.hider) end
		end)
	end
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
	local k = h / 12
	local f = CreateFrame("Frame", nil, parent or bar)
	f:EnableMouse(false)
	f:SetFrameLevel(bar:GetFrameLevel() + 3)
	local function piece(name)
		local t = f:CreateTexture(nil, "OVERLAY")
		t:SetTexture(A.MEDIA .. name)
		return t
	end
	local cap = 32 * k
	local l, r, m = piece("barcap-left"), piece("barcap-right"), piece("bar-mid")
	l:SetSize(cap, cap); r:SetSize(cap, cap)
	l:SetPoint("TOPLEFT", bar, "TOPLEFT", -23 * k, 10 * k)
	r:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 23 * k, 10 * k)
	m:SetPoint("TOPLEFT", l, "TOPRIGHT")
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
	m:SetTexCoord(0.25, 0.75, 0, 1)
	f.pieces = { l, r, m }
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
-- /ox hide: retire the named frame under the mouse and remember it
---------------------------------------------------------------------------
-- Big containers that must never be hidden this way.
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

function A.HideUnderMouse()
	local f = GetMouseFoci and GetMouseFoci()[1] or (GetMouseFocus and GetMouseFocus())
	-- climb to the first thing with an address, but never to a big container
	local path
	while f and not never(f) do
		path = pathOf(f)
		if path and not path:find("^OxUI") then break end
		path = nil
		f = f.GetParent and f:GetParent()
	end
	if not path then A.Print("can't hide that one by hovering; tell Claude what it is") return end
	if f:IsProtected() and InCombatLockdown() then A.Print("not in combat") return end
	A.db.hidden[path] = true
	A.Retire(f)
	A.Print("hid " .. path .. " (/ox unhide to bring it back)")
end

A.PathOf, A.Resolve = pathOf, resolve

---------------------------------------------------------------------------
-- Hide anything: the catalog behind the settings page of that name. Each entry
-- names the frames to retire; A.db.hide[key] = true hides them. Bringing one
-- back needs a reload (a retired frame has left the UI). Entries with `flag`
-- are read by their part instead (the day/night disc, the combat icon).
---------------------------------------------------------------------------
local function cl() return MinimapCluster end
A.HIDEABLE = {
	{ section = "Minimap" },
	{ key = "minimap", label = "The whole minimap", flag = true,
	  tip = "With its zone banner, clock and coordinates, the micro menu under it and the addon drawer." },
	{ key = "daynight", label = "Day/night disc (sun / moon)", flag = true },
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

function A.Hidden(key) return A.db and A.db.hide and A.db.hide[key] == true end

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
		if A.Hidden("errors") then UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
		else UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE") end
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

-- Hide a frame for good from code (same store as /ox hide). Returns its path.
function A.HideForGood(f)
	local path = f and pathOf(f)
	if not path or path:find("^OxUI") or never(f) then return end
	A.db.hidden[path] = true
	A.Retire(f)
	return path
end

-- /ox what: what is under the mouse, for telling Claude exactly what to hide or fix.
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

local function retireSaved()
	for path in pairs(A.db.hidden) do
		local f = resolve(path)
		if type(f) == "table" and f.GetObjectType and not never(f) then A.Retire(f) end
	end
end

local saved = CreateFrame("Frame")
saved:RegisterEvent("PLAYER_ENTERING_WORLD")
saved:SetScript("OnEvent", function()
	retireSaved()
	C_Timer.After(3, retireSaved)
end)

---------------------------------------------------------------------------
-- Fine-tuning: the small numbers of every part (sizes, gaps, fonts, opacity)
-- as settings. A part declares them at file load and reads them when it
-- builds; the settings window lists them on the part's page.
--   A.Tunable(page, key, label, default, min, max, step, opts)
--     opts.fmt   function(v) -> text      opts.live  function(v): applied now
--                                          (otherwise a reload is needed)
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

-- percent helpers for opacity / scale sliders
A.PCT = function(v) return v .. "%" end
A.PX  = function(v) return v .. " px" end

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
	local y = (b + h) - UIParent:GetHeight() / 2
	if not IsShiftKeyDown() then
		x = math.floor(x / GRID + 0.5) * GRID
		y = math.floor(y / GRID + 0.5) * GRID
	end
	local p = { right and "TOPRIGHT" or "TOPLEFT", "UIParent", "CENTER", math.floor(x / s + 0.5), math.floor(y / s + 0.5) }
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
	fs:SetFont(A.FONT_BODY, 11, "")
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
	fs:SetFont(A.FONT_BODY, 11, "")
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
	label:SetFont(A.FONT_TITLE, 13, "OUTLINE")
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
			if spec.handle then
				if spec.handle.dragging then spec.handle.dragging = false; spec.target:StopMovingOrSizing(); snapSave(spec) end
				spec.handle:Hide()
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

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, event, name)
	if name ~= ADDON then return end
	self:UnregisterEvent("ADDON_LOADED")
	OxUIDB = OxUIDB or {}
	OxUICharDB = OxUICharDB or {}
	-- the old "gold frames" switch becomes the style
	if OxUIDB.style == nil and OxUIDB.frameStyle then OxUIDB.style = OxUIDB.frameStyle end
	OxUIDB.frameStyle = nil
	merge(OxUIDB, defaults)
	A.db, A.char = OxUIDB, OxUICharDB
	A.ApplyStyle()
	for _, m in ipairs(A.modules) do
		if A.db.modules[m.name] ~= false then
			local ok, err = pcall(m.enable)
			if not ok then A.Print("module " .. m.name .. " failed: " .. tostring(err)) end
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
	elseif cmd == "coords" then
		A.db.coords = not A.db.coords
		A.Print("coordinates: " .. (A.db.coords and "on" or "off"))
	elseif cmd == "meter" and arg then
		if A.SetMeterFrame then A.SetMeterFrame(strtrim(msg):match("%S+%s+(%S+)")) end
		return
	elseif cmd == "poisons" then
		if A.PoisonCommand then A.PoisonCommand(arg or "") else A.Print("the weapon button part is off") end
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
	elseif cmd == "combattext" or cmd == "ct" then
		if A.PreviewCombatText then A.PreviewCombatText() else A.Print("the combat text part is off") end
		return
	elseif cmd == "hide" then
		A.HideUnderMouse()
		return
	elseif cmd == "probe" then
		-- what this client lets addons read about the target (for Claude)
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
	elseif cmd == "unhide" then
		wipe(A.db.hidden)
		A.Print("nothing is hidden any more (takes effect after /reload)")
		return
	elseif cmd == "bags" then
		A.db.hideBags = not A.db.hideBags
		A.Print("bag buttons: " .. (A.db.hideBags and "hidden" or "shown") .. " (takes effect after /reload)")
	elseif cmd == "chat" and (arg == "toggle" or arg == "hide" or arg == "show") then
		-- for macros: /ox chat toggle (the same as the button beside the chat)
		local hide = arg == "hide" or (arg == "toggle" and not A.char.chatHidden)
		if A.SetChatHidden then A.SetChatHidden(hide) end
		return
	elseif cmd == "chat" and arg == "setup" then
		if A.SetupChatTabs then A.SetupChatTabs() end
		A.Print("chat tabs set up: General, Combat, Guild, Group, Whispers")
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
		print("  /ox hide - hide the thing under the mouse, for good (hover it, then type this)")
		print("  /ox unhide - bring back everything hidden that way")
		print("  /ox what - name the thing under the mouse (for reporting)")
		print("  /ox meter FrameName - which frame is the damage meter (from /fstack)")
		print("  /ox poisons swap | reset - weapon button (poisons, oils, stones): switch hands, or put it back")
		print("  /ox barsize 70 - action bar size in percent (50-200, sets Edit Mode's Icon Size)")
		print("  /ox levelup - preview the level-up banner")
		print("  /ox combattext - preview the combat text")
		print("  /ox bags - hide or show the bag buttons")
		print("  /ox chat - apply the amber color to chat windows again")
		print("  /ox chat toggle | hide | show - hide or show the chat (for a macro or keybind)")
		print("  /ox chat setup - rebuild the Guild / Group / Whispers tabs")
		print("  /ox unlock | lock - move things around (grid snap; Shift: free; right-click a handle: reset it)")
		print("  /ox reset - put everything back where it started")
		print("  /ox toggle minimap|tooltip|chat|unitframes|actionbars|tracker|meter|character|xpbar|buffs|poisons|levelup|castbar|cooldowns|raidframes|nameplates|gather|combattext|skins - turn a part off or on")
	end
	if A.RefreshMinimap then A.RefreshMinimap() end
end
