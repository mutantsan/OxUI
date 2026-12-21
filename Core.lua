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
	            xpbar = true, buffs = true, poisons = true, levelup = true, castbar = true, cooldowns = true },
	hidden = {},        -- frames hidden with /ox hide, by name,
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
-- Modules
---------------------------------------------------------------------------
A.modules = {}
function A.Module(name, enable)
	A.modules[#A.modules + 1] = { name = name, enable = enable }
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
		if A.PoisonCommand then A.PoisonCommand(arg or "") else A.Print("the poison button is for rogues") end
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
	elseif cmd == "hide" then
		A.HideUnderMouse()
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
		if InCombatLockdown() then A.Print("not in combat") return end
		if A.MoveMode then A.MoveMode(cmd) end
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
		print("  /ox meter FrameName - which frame is the damage meter (from /fstack)")
		print("  /ox poisons swap | reset - poison button: switch hands, or put it back")
		print("  /ox barsize 70 - action bar size in percent (50-200, sets Edit Mode's Icon Size)")
		print("  /ox levelup - preview the level-up banner")
		print("  /ox bags - hide or show the bag buttons")
		print("  /ox chat - apply the amber color to chat windows again")
		print("  /ox chat toggle | hide | show - hide or show the chat (for a macro or keybind)")
		print("  /ox chat setup - rebuild the Guild / Group / Whispers tabs")
		print("  /ox unlock | lock - drag the unit frames and cast bar around")
		print("  /ox reset - put the unit frames and cast bar back where they started")
		print("  /ox toggle minimap|tooltip|chat|unitframes|actionbars|tracker|meter|character|xpbar|buffs|poisons|levelup|castbar|cooldowns - turn a part off or on")
	end
	if A.RefreshMinimap then A.RefreshMinimap() end
end
