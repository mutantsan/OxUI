-- OxUI Minimap: square map in a gold frame, parchment zone banner on top,
-- parchment footer with clock and coordinates. Round art and zoom buttons go.
--
--   ╔══════════════════════╗
--   ║ [+]   Ashenvale   [o]║  <- banner: click for world map, hover for the biomes
--   ║──────────────────────║
--   ║✉                   ◆ ║
--   ║        (map)         ║  <- mouse wheel zooms
--   ║                      ║
--   ║──────────────────────║
--   ║ 14:05      45.2, 61.8║  <- footer: left calendar, right clock settings
--   ║ ▣▣▣▣▣▣▣▣▣▣▣▣ ║  <- Blizzard's micro menu, scaled to fit
--   ╚══════════════════════╝

local _, A = ...

local HEADER_H = 24
local MARGIN   = 6      -- gap between the gold frame and the top-right screen corner
local FOOTER_H = 18
local OUT      = 4      -- how far the gold border sits outside the banner/footer

-- PvP zone colors for the dot before the zone name.
local PVP_INK = {
	sanctuary = { 0.45, 0.70, 1.00 },
	friendly  = { 0.35, 0.95, 0.40 },
	hostile   = { 1.00, 0.30, 0.25 },
	contested = { 1.00, 0.62, 0.15 },
	arena     = { 1.00, 0.30, 0.25 },
	combat    = { 1.00, 0.30, 0.25 },
}

local header, footer, border, overlay, zoneText, zoneDot, clockText, coordText
local menuBtn   -- the ox at the left of the banner: opens the settings
local micro, drawer, toggle   -- declared up here: the button collector skips our own frames

local function retireClutter()
	local cluster = MinimapCluster
	local list = {
		-- retail names
		cluster and cluster.BorderTop, cluster and cluster.ZoneTextButton,
		MinimapCompassTexture, Minimap.ZoomIn, Minimap.ZoomOut, Minimap.ZoomHitArea,
		GameTimeFrame, ExpansionLandingPageMinimapButton, TimeManagerClockButton,
		-- older names, in case this client still has them
		MinimapBorder, MinimapBorderTop, MinimapZoneTextButton, MiniMapWorldMapButton,
		MinimapZoomIn, MinimapZoomOut, MinimapToggleButton, MinimapNorthTag,
	}
	for i = 1, #list do
		if list[i] then A.Retire(list[i]) end
	end
end

-- Day/night and calendar indicators come in several shapes across client
-- versions (a moon/sun disc on this one). Anything on the map whose art says
-- moon, sun, day/night or game time is retired.
local ART_WORDS = { "moon", "daynight", "daycycle", "frame-cycle", "gametime", "dayandnight", "calendar" }   -- not "sun": it would match icons like Sunder Armor
local function artMatches(region)
	if not (region and region.IsObjectType and region:IsObjectType("Texture")) then return false end
	local atlas = region.GetAtlas and region:GetAtlas()
	-- the file path, also when the art is set by file number
	local tex = region.GetTextureFilePath and region:GetTextureFilePath()
	if type(tex) ~= "string" then tex = region.GetTexture and region:GetTexture() end
	atlas = type(atlas) == "string" and atlas:lower() or ""
	tex = type(tex) == "string" and tex:lower():gsub("\\", "/") or ""
	-- a spell or item icon, or an addon's own art, is never the disc, whatever it's called
	if tex:find("interface/icons/", 1, true) or tex:find("interface/addons/", 1, true) then return false end
	local s = atlas .. " " .. tex
	for _, w in ipairs(ART_WORDS) do
		if s:find(w, 1, true) then return true end
	end
	-- the daytime disc: "sun" only in Blizzard's own minimap art (an addon's icon
	-- like Sunder Armor lives under Interface/Icons, never matched here)
	if (atlas ~= "" or tex:find("interface/minimap", 1, true)) and s:find("sun", 1, true) then return true end
	return false
end

-- the discs known by path or name: cheap, on every event
local function retireKnown()
	-- found before (as the moon at night, say): gone right away, whatever it shows now
	for path in pairs(A.db.dayNightPaths or {}) do
		local f = A.Resolve and A.Resolve(path)
		if type(f) == "table" and f.GetObjectType then A.Retire(f) end
	end
	-- by name first: these may be rebuilt or re-shown when a holiday or calendar event starts
	for _, f in ipairs({ GameTimeFrame, MinimapCluster and MinimapCluster.GameTime, TimeManagerClockButton }) do
		if f then
			A.Retire(f)
			-- Show() while still parented somewhere visible (e.g. before our re-parent ran): hide again
			if not f.oxNoShow then
				f.oxNoShow = true
				hooksecurefunc(f, "Show", function(self)
					if self:GetParent() ~= A.hider and not InCombatLockdown() then A.Retire(self) end
					self:Hide()
				end)
			end
		end
	end
end

-- the search by art through everything on the map
local lastScan
local function retireDayNight()
	lastScan = GetTime()
	retireKnown()
	local function scan(frame, depth)
		if depth > 3 or frame == header or frame == footer or frame == micro or frame == drawer then return end
		-- any frame, not just buttons: this client's disc is a plain Frame
		if frame ~= Minimap and frame ~= MinimapCluster and frame ~= (MinimapCluster and MinimapCluster.MinimapContainer) then
			local n = frame:GetName()
			if n and n:find("^LibDBIcon") then return end   -- an addon's minimap button
			local hit = false
			for _, r in ipairs({ frame:GetRegions() }) do
				if artMatches(r) then hit = true break end
			end
			if not hit and frame.GetNormalTexture then hit = artMatches(frame:GetNormalTexture()) end
			-- or by name: Blizzard's time / day-night button, whatever its art is this week (holidays swap it)
			if not hit and n and (n:find("GameTime") or n:find("DayNight")) then hit = true end
			if hit then
				-- remembered: caught as the moon at night, it stays gone by day
				local path = A.PathOf and A.PathOf(frame)
				if path then A.db.dayNightPaths = A.db.dayNightPaths or {}; A.db.dayNightPaths[path] = true end
				A.Retire(frame)
				frame:SetAlpha(0)   -- in case Blizzard re-parents it back
				return
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do scan(child, depth + 1) end
	end
	if MinimapCluster then scan(MinimapCluster, 0) end
	scan(Minimap, 0)
end

-- For events that come in bursts (subzones, layout): the known discs go at once, the
-- search runs a little later and at most every 30 seconds, since addon pins add up.
local SCAN_EVERY = 30
local scanQueued = false
local function queueDayNight()
	retireKnown()
	if scanQueued then return end
	scanQueued = true
	local wait = lastScan and (lastScan + SCAN_EVERY - GetTime()) or 0
	C_Timer.After(math.max(0.2, wait), function()
		scanQueued = false
		retireDayNight()
	end)
end

-- Move Blizzard's useful minimap buttons onto our frame. Called again whenever
-- Blizzard lays the cluster out, since it re-anchors them.
-- The map is pinned to the top-right corner of the screen (Edit Mode would
-- otherwise leave room for Blizzard's round art that is gone now).
local pinning
local function pinMinimap()
	if pinning or not header then return end
	pinning = true
	Minimap:ClearAllPoints()
	local p = A.db.pos.minimap   -- dragged in move mode
	if p then
		Minimap:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	else
		Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -(OUT + MARGIN), -(HEADER_H + OUT + MARGIN))
	end
	pinning = false
end

local function placeButtons()
	if not header then return end
	pinMinimap()
	local cluster = MinimapCluster

	local tracking = (cluster and cluster.Tracking) or MiniMapTracking
	if tracking then
		tracking:SetParent(header)
		tracking:ClearAllPoints()
		tracking:SetPoint("RIGHT", header, "RIGHT", -3, 0)
		tracking:SetScale(0.8)
		tracking:SetFrameLevel(header:GetFrameLevel() + 2)
		if tracking.Background then tracking.Background:SetAlpha(0) end
	end

	if A.LayoutDrawer then A.LayoutDrawer() end
	queueDayNight()

	local mail = (cluster and cluster.IndicatorFrame) or MiniMapMailFrame
	if mail then
		mail:SetParent(overlay)
		mail:ClearAllPoints()
		mail:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 3, -3)
	end

	local diff = (cluster and cluster.InstanceDifficulty) or MiniMapInstanceDifficulty
	if diff then
		diff:SetParent(overlay)
		diff:ClearAllPoints()
		diff:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -2, -2)
	end
end

local function pvpType()
	if C_PvP and C_PvP.GetZonePVPInfo then return (C_PvP.GetZonePVPInfo()) end
	if GetZonePVPInfo then return (GetZonePVPInfo()) end
end

local function showZone(zoneText, zoneDot, name, pvp)
	zoneText:SetText(name)
	zoneDot:ClearAllPoints()
	zoneDot:SetPoint("RIGHT", zoneText, "CENTER", -math.min(zoneText:GetStringWidth(), zoneText:GetWidth()) / 2 - 5, 0)
	-- plain ink reads best; the PvP status shows as a colored dot instead
	local c = PVP_INK[pvp or ""]
	zoneText:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
	if c then
		zoneDot:SetColorTexture(c[1], c[2], c[3], 1)
		zoneDot:Show()
	else
		zoneDot:Hide()
	end
end

local function updateZone()
	if zoneText then showZone(zoneText, zoneDot, GetMinimapZoneText() or "", pvpType()) end
end

local function safe(v)
	return v ~= nil and not (issecretvalue and issecretvalue(v))
end

local function clockNow()
	return A.db.clock24 and date("%H:%M") or (date("%I:%M %p"):gsub("^0", ""))
end

local function updateClock()
	if not footer or not footer:IsVisible() then return end
	local clock = clockNow()
	local invites = C_Calendar and C_Calendar.GetNumPendingInvites and C_Calendar.GetNumPendingInvites()
	if safe(invites) and invites > 0 then
		clock = clock .. "  |cffff6040invite|r"
	end
	clockText:SetText(clock)
end

local function updateCoords()
	if not footer or not footer:IsVisible() then return end
	local coords = ""
	if A.db.coords then
		local map = C_Map.GetBestMapForUnit("player")
		local pos = map and C_Map.GetPlayerMapPosition(map, "player")
		if pos then
			local x, y = pos:GetXY()
			if safe(x) and safe(y) and (x > 0 or y > 0) then
				coords = format("%.1f, %.1f", x * 100, y * 100)
			end
		end
	end
	coordText:SetText(coords)
end

local function updateFooter()
	updateClock()
	updateCoords()
end

-- No always-on polling: the clock ticks on each minute's turn, coordinates only
-- update while you move (or ride a flight path).
local function startFooterUpdates()
	local function nextMinute()
		updateClock()
		C_Timer.After(61 - tonumber(date("%S")), nextMinute)   -- 1s past the turn, so the minute has changed
	end
	nextMinute()

	local mover = CreateFrame("Frame")
	mover:Hide()
	local acc = 0
	mover:SetScript("OnUpdate", function(self, el)
		acc = acc + el
		if acc < 0.2 then return end
		acc = 0
		updateCoords()
		if not (IsPlayerMoving and IsPlayerMoving()) and not UnitOnTaxi("player") then self:Hide() end
	end)
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_CONTROL_LOST",
	                     "PLAYER_CONTROL_GAINED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
	                     "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD",
	                     "CALENDAR_UPDATE_PENDING_INVITES" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, e)
		if e == "CALENDAR_UPDATE_PENDING_INVITES" then updateClock() return end
		updateCoords()
		-- moving or put on a flight path: follow until you stop
		if e == "PLAYER_STARTED_MOVING" or e == "PLAYER_CONTROL_LOST" then acc = 0; mover:Show() end
	end)
	footer:HookScript("OnShow", updateFooter)
end

local function squareMask()
	Minimap:SetMaskTexture(A.WHITE)
	for _, m in ipairs({ "SetArchBlobRingScalar", "SetArchBlobRingAlpha",
	                     "SetQuestBlobRingScalar", "SetQuestBlobRingAlpha",
	                     "SetTaskBlobRingScalar", "SetTaskBlobRingAlpha" }) do
		if Minimap[m] then Minimap[m](Minimap, 0) end
	end
	if HybridMinimap then
		if HybridMinimap.CircleMask then HybridMinimap.CircleMask:SetTexture(A.WHITE) end
		if HybridMinimap.MapCanvas and HybridMinimap.MapCanvas.SetUseMaskTexture then
			HybridMinimap.MapCanvas:SetUseMaskTexture(false)
		end
	end
end

-- the ox, cropped to its head, sized to the banner
local function oxIcon(tex)
	tex:SetTexture(A.MEDIA .. "icon")
	tex:SetTexCoord(0.1, 0.9, 0.1, 0.9)
end
local function fitMenu(b, zone)
	local s = math.max(10, math.min(HEADER_H - 5, 19))
	b:SetSize(s, s)
	b:SetShown(A.db.minimapMenu)
	zone:SetPoint("LEFT", A.db.minimapMenu and 35 or 26, 1)   -- room for the PvP dot between them
end

local function build()
	local lvl = Minimap:GetFrameLevel()

	-- Banner
	header = CreateFrame("Button", "OxUIMinimapHeader", Minimap)
	header:SetPoint("BOTTOMLEFT", Minimap, "TOPLEFT", 0, 0)
	header:SetPoint("BOTTOMRIGHT", Minimap, "TOPRIGHT", 0, 0)
	header:SetHeight(HEADER_H)
	header:SetFrameLevel(lvl + 3)
	A.Parchment(header, "BOTTOM")
	zoneText = header:CreateFontString(nil, "OVERLAY")
	zoneText:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.zoneFont")), "")
	zoneText:SetJustifyH("CENTER")
	zoneText:SetPoint("LEFT", 26, 1)
	zoneText:SetPoint("RIGHT", -26, 1)
	zoneText:SetWordWrap(false)
	A.Ink(zoneText)
	zoneText:SetShadowColor(0, 0, 0, 0)
	zoneDot = header:CreateTexture(nil, "OVERLAY")
	zoneDot:SetSize(6, 6)
	zoneDot:SetPoint("RIGHT", zoneText, "CENTER", -(zoneText:GetStringWidth() / 2) - 6, 0)
	header:RegisterForClicks("LeftButtonUp")
	header:SetScript("OnClick", function() ToggleWorldMap() end)
	header:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM", 0, -4)
		GameTooltip:AddLine(GetRealZoneText() or "", 1, 0.82, 0.4)
		local sub = GetSubZoneText()
		if sub and sub ~= "" and sub ~= GetRealZoneText() then GameTooltip:AddLine(sub, 1, 1, 1) end
		local biomes = A.CurrentBiomes()
		if #biomes > 0 then GameTooltip:AddLine(" ") end
		for _, b in ipairs(biomes) do
			GameTooltip:AddLine(("|TInterface\\Icons\\%s:14:14:0:0:64:64:5:59:5:59|t %s"):format(b.icon, b.name), 1, 1, 1)
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Click for the world map", 0.75, 0.75, 0.75)
		GameTooltip:Show()
	end)
	header:SetScript("OnLeave", GameTooltip_Hide)

	menuBtn = CreateFrame("Button", "OxUIMinimapMenu", header)
	menuBtn:SetPoint("LEFT", 4, 0)
	menuBtn:SetFrameLevel(header:GetFrameLevel() + 2)
	menuBtn.icon = menuBtn:CreateTexture(nil, "ARTWORK")
	menuBtn.icon:SetAllPoints()
	oxIcon(menuBtn.icon)
	local glow = menuBtn:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints()
	glow:SetColorTexture(1, 1, 1, 0.15)
	menuBtn:SetScript("OnClick", function() A.ToggleOptions() end)
	menuBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM", 0, -4)
		GameTooltip:AddLine("OxUI settings", 1, 0.82, 0.4)
		GameTooltip:Show()
	end)
	menuBtn:SetScript("OnLeave", GameTooltip_Hide)
	fitMenu(menuBtn, zoneText)

	-- Footer
	footer = CreateFrame("Button", "OxUIMinimapFooter", Minimap)
	footer:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", 0, 0)
	footer:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 0, 0)
	footer:SetHeight(FOOTER_H)
	footer:SetFrameLevel(lvl + 3)
	A.Parchment(footer, "TOP")
	clockText = footer:CreateFontString(nil, "OVERLAY")
	clockText:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.footFont")), "")
	clockText:SetPoint("LEFT", 6, 0)
	A.Ink(clockText)
	coordText = footer:CreateFontString(nil, "OVERLAY")
	coordText:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.footFont")), "")
	coordText:SetPoint("RIGHT", -6, 0)
	A.Ink(coordText)
	footer:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	footer:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			if not TimeManagerFrame and C_AddOns then C_AddOns.LoadAddOn("Blizzard_TimeManager") end
			if TimeManager_Toggle then TimeManager_Toggle() end
		elseif ToggleCalendar then
			ToggleCalendar()
		end
	end)
	footer:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 4)
		local h, m = GetGameTime()
		GameTooltip:AddLine(format("Realm time  %02d:%02d", h, m), 1, 0.82, 0.4)
		GameTooltip:AddLine("Left-click: calendar", 0.75, 0.75, 0.75)
		GameTooltip:AddLine("Right-click: clock and alarm", 0.75, 0.75, 0.75)
		GameTooltip:Show()
	end)
	footer:SetScript("OnLeave", GameTooltip_Hide)

	-- Layer for buttons that sit on the map itself (mail, difficulty)
	overlay = CreateFrame("Frame", nil, Minimap)
	overlay:SetAllPoints(Minimap)
	overlay:SetFrameLevel(lvl + 4)

	-- Gold frame around everything
	border = A.Frame(Minimap, 16)
	A.MinimapEdge = border   -- the quest timers dock under it
	border:SetPoint("TOPLEFT", header, "TOPLEFT", -OUT, OUT)
	border:SetPoint("BOTTOMRIGHT", footer, "BOTTOMRIGHT", OUT, -OUT)  -- re-anchored below the micro menu
	border:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	border:SetFrameLevel(lvl + 6)
	border:EnableMouse(false)
end

---------------------------------------------------------------------------
-- Button drawer: addon minimap buttons are collected into a parchment drawer
-- that opens under the map. The gem at the left of the banner
-- toggles it; the open/closed state is remembered.
---------------------------------------------------------------------------
local collected, order = {}, {}
local COLS, BTN, GAP, PAD = 5, 30, 3, 8

local function nop() end

-- Blizzard bits and map pins that live on the minimap but are not addon buttons.
local SKIP = { "^OxUI", "^Minimap", "^MiniMap", "^GameTimeFrame", "^TimeManager",
               "^QueueStatus", "^GatherMatePin", "^HandyNotes", "^QuestieFrame", "^Questie_",
               "^RareScanner.*Pin", "^ExpansionLandingPage", "^AddonCompartment" }

local function skipName(name)
	for _, pat in ipairs(SKIP) do
		if name:find(pat) then return true end
	end
	return false
end

local function grab(btn)
	if not btn or collected[btn] or btn:IsProtected() then return end
	collected[btn] = true
	order[#order + 1] = btn
	btn:SetParent(drawer)
	btn:SetFrameLevel(drawer:GetFrameLevel() + 3)
	btn:SetScale(1)
	-- Addon libraries keep re-anchoring their buttons around the map; keep ours.
	btn.OxSetPoint, btn.OxClearAllPoints = btn.SetPoint, btn.ClearAllPoints
	btn.SetPoint, btn.ClearAllPoints = nop, nop
	if btn.RegisterForDrag then btn:RegisterForDrag() end
	btn:SetScript("OnDragStart", nil)
	btn:SetScript("OnDragStop", nil)
	btn:HookScript("OnShow", function() A.LayoutDrawer() end)
	btn:HookScript("OnHide", function() A.LayoutDrawer() end)
end

local function sameKind(name)
	return name:find("^LibDBIcon10_") or name:find("[Mm]ini[Mm]ap") or name:find("Minimap")
end

local function collect()
	if not drawer or A.drawerOff then return end
	local LDBI = LibStub and LibStub("LibDBIcon-1.0", true)
	if LDBI and LDBI.GetButtonList then
		for _, name in ipairs(LDBI:GetButtonList()) do
			local b = LDBI:GetMinimapButton(name)
			if b and not (b.db and b.db.hide) then grab(b) end
		end
	end
	for _, child in ipairs({ Minimap:GetChildren() }) do
		local name = child:GetName()
		if name and child:IsObjectType("Button") and not skipName(name) and sameKind(name) then
			local w = child:GetWidth()
			if w >= 16 and w <= 40 then grab(child) end
		end
	end
	A.LayoutDrawer()
end

function A.LayoutDrawer()
	if not drawer then return end
	local items = {}
	local comp = AddonCompartmentFrame
	if comp and comp:IsShown() then items[1] = comp end
	for _, b in ipairs(order) do
		if b:IsShown() then items[#items + 1] = b end
	end
	table.sort(items, function(a, b)
		if a == comp then return true elseif b == comp then return false end
		return (a:GetName() or "") < (b:GetName() or "")
	end)

	for i, b in ipairs(items) do
		local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
		local set, clear = b.OxSetPoint or b.SetPoint, b.OxClearAllPoints or b.ClearAllPoints
		if b == comp then
			b:SetParent(drawer)
			b:SetFrameLevel(drawer:GetFrameLevel() + 3)
		end
		clear(b)
		set(b, "CENTER", drawer, "TOPLEFT", PAD + col * (BTN + GAP) + BTN / 2, -(PAD + row * (BTN + GAP) + BTN / 2))
	end

	local n = math.max(#items, 1)
	local cols, rows = math.min(n, COLS), math.ceil(n / COLS)
	drawer:SetSize(PAD * 2 + cols * BTN + (cols - 1) * GAP, PAD * 2 + rows * BTN + (rows - 1) * GAP)
	drawer.empty:SetShown(#items == 0)
	toggle.count = #items
end

-- Hover: the drawer slides out while the mouse is on the gem or the drawer,
-- and closes a moment after it leaves both.
local watcher = CreateFrame("Frame", nil, UIParent)
watcher:Hide()
local away = 0

-- Is the cursor within `pad` of the frame's rectangle?
local function over(f, pad)
	if not f or not f:IsVisible() then return false end
	local l, b, w, h = f:GetRect()
	if not l then return false end
	local x, y = GetCursorPosition()
	local sc = f:GetEffectiveScale()
	x, y = x / sc, y / sc
	return x >= l - pad and x <= l + w + pad and y >= b - pad and y <= b + h + pad
end

-- the arrow: bright while the drawer is open
local function lit(on)
	toggle.icon:SetDesaturated(not on)
	toggle.icon:SetAlpha(on and 1 or 0.75)
end

watcher:SetScript("OnUpdate", function(self, el)
	if over(toggle, 4) or over(drawer, 8) then
		away = 0
	else
		away = away + el
		if away > 0.4 then
			self:Hide()
			lit(false)
			A.FadeOut(drawer)
		end
	end
end)

local function peek()
	if A.drawerOff then return end
	away = 0
	lit(true)
	A.FadeIn(drawer)
	watcher:Show()
end

local function buildDrawer()
	-- The drawer lives at the top middle of the screen (like HidingBar), clear of
	-- the buffs beside the minimap: a small tab with an arrow, the drawer drops
	-- down under it. Movable in move mode.
	local tab = CreateFrame("Frame", "OxUIDrawerTab", UIParent)
	tab:SetSize(40, 16)
	tab:SetFrameStrata("MEDIUM")
	A.Parchment(tab, "BOTTOM")
	local tabEdge = A.Frame(tab, 8, true)
	tabEdge:SetPoint("TOPLEFT", -2, 2)
	tabEdge:SetPoint("BOTTOMRIGHT", 2, -2)
	local function placeTab()
		tab:ClearAllPoints()
		local p = A.db.pos.drawer
		if p then tab:SetPoint(p[1], UIParent, p[3], p[4], p[5])
		else tab:SetPoint("TOP", UIParent, "TOP", 0, -2) end
	end
	placeTab()
	A.RegisterMover({ key = "drawer", label = "Addon buttons", target = tab, place = placeTab })

	drawer = CreateFrame("Frame", "OxUIButtonDrawer", tab)
	drawer:SetPoint("TOP", tab, "BOTTOM", 0, -6)
	drawer:SetFrameStrata("MEDIUM")
	A.Parchment(drawer)
	local edge = A.Frame(drawer, 14)
	edge:SetPoint("TOPLEFT", -4, 4)
	edge:SetPoint("BOTTOMRIGHT", 4, -4)
	edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	edge:SetFrameLevel(drawer:GetFrameLevel() + 1)
	drawer.empty = drawer:CreateFontString(nil, "OVERLAY")
	drawer.empty:SetFont(A.FONT_BODY, A.FS(10), "")
	drawer.empty:SetPoint("CENTER")
	drawer.empty:SetText("empty")
	A.Ink(drawer.empty)

	toggle = CreateFrame("Button", "OxUIDrawerToggle", tab)
	toggle:SetAllPoints(tab)
	toggle:SetFrameLevel(tab:GetFrameLevel() + 3)
	toggle.icon = toggle:CreateTexture(nil, "ARTWORK")
	toggle.icon:SetSize(14, 14)
	toggle.icon:SetPoint("CENTER")
	-- an arrow pointing down: the drawer drops down from here
	toggle.icon:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
	toggle.icon:SetRotation(-math.pi / 2)   -- the art points right
	toggle.icon:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	local hl = toggle:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.2)
	toggle:SetScript("OnEnter", function(self)
		peek()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Addon buttons", 1, 0.82, 0.4)
		if A.drawerOff then
			GameTooltip:AddLine("HidingBar is collecting them; disable it to use this drawer.", 0.9, 0.9, 0.9, true)
		else
			GameTooltip:AddLine((self.count or 0) .. " collected.", 0.9, 0.9, 0.9)
		end
		GameTooltip:Show()
	end)
	toggle:SetScript("OnLeave", GameTooltip_Hide)

	-- HidingBar grabs the same buttons; two collectors would fight over them.
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	A.drawerOff = loaded and loaded("HidingBar") or false

	lit(false)
	drawer:Hide()

	local LDBI = LibStub and LibStub("LibDBIcon-1.0", true)
	if LDBI and LDBI.RegisterCallback then
		LDBI.RegisterCallback(A, "LibDBIcon_IconCreated", function() C_Timer.After(0, collect) end)
	end
end

---------------------------------------------------------------------------
-- Micro menu: Blizzard's micro buttons move into a strip under the footer,
-- scaled to the map's width. Left alone while a vehicle or pet battle has
-- borrowed them.
---------------------------------------------------------------------------
local placingMicro   -- micro is declared at the top

local function borrowed()
	return (OverrideActionBar and OverrideActionBar:IsShown())
		or (PetBattleFrame and PetBattleFrame:IsShown())
end

-- The buttons are laid out one by one in a single row: placing MicroMenu as a
-- block breaks when its Edit Mode layout is vertical.
-- Taken from MicroMenu's children, which they no longer are once placed: remembered.
local microKept = {}
local function microButtonList()
	local list, seen = {}, {}
	local function add(b)
		if b and not seen[b] and b.IsObjectType and b:IsObjectType("Button") then
			seen[b] = true
			list[#list + 1] = b
		end
	end
	if MICRO_BUTTONS then
		for _, name in ipairs(MICRO_BUTTONS) do add(_G[name]) end
	end
	if MicroMenu and #list == 0 then
		for _, b in ipairs(microKept) do add(b) end
		for _, child in ipairs({ MicroMenu:GetChildren() }) do
			if child.layoutIndex then add(child) end   -- the menu's own buttons have one
		end
		table.sort(list, function(a, b) return (a.layoutIndex or 0) < (b.layoutIndex or 0) end)
		microKept = list
	end
	return list
end

-- Our own face for each micro button: a flat square icon with a thin edge,
-- in place of Blizzard's beveled art. The Blizzard button stays underneath for
-- the click, tooltip and alerts; its own textures are faded out.
local MICRO_ICONS = {
	CharacterMicroButton    = "portrait",
	ProfessionMicroButton   = "Interface\\Icons\\Trade_BlackSmithing",
	PlayerSpellsMicroButton = "Interface\\Icons\\INV_Misc_Book_09",
	SpellbookMicroButton    = "Interface\\Icons\\INV_Misc_Book_09",
	TalentMicroButton       = "Interface\\Icons\\Ability_Marksmanship",
	AchievementMicroButton  = "Interface\\Icons\\Achievement_General",
	QuestLogMicroButton     = "Interface\\Icons\\INV_Misc_Note_01",
	GuildMicroButton        = "Interface\\Icons\\Ability_Warrior_RallyingCry",
	SocialsMicroButton      = "Interface\\Icons\\Ability_Warrior_RallyingCry",
	LFDMicroButton          = "Interface\\Icons\\INV_Misc_GroupLooking",
	CollectionsMicroButton  = "Interface\\Icons\\Ability_Mount_RidingHorse",
	EJMicroButton           = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
	StoreMicroButton        = "Interface\\Icons\\WoW_Token01",
	MainMenuMicroButton     = "Interface\\Icons\\INV_Misc_Gear_01",
	HelpMicroButton         = "Interface\\Icons\\INV_Misc_QuestionMark",
}

local function fadeArt(b)
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
		local t = b[get] and b[get](b)
		if t then t:SetAlpha(0) end
	end
	for _, k in ipairs({ "Background", "PushedBackground", "Portrait", "PortraitMask", "Shadow", "PushedShadow" }) do
		if b[k] and b[k].SetAlpha then b[k]:SetAlpha(0) end
	end
	if b == CharacterMicroButton and MicroButtonPortrait then MicroButtonPortrait:SetAlpha(0) end
end

local function skinMicro(b)
	local name = b:GetName()
	local file = name and MICRO_ICONS[name]
	if not file or b.oxSkin then return b.oxSkin end
	fadeArt(b)
	-- Blizzard swaps the atlases on state changes; fade them again
	for _, m in ipairs({ "SetNormalAtlas", "SetPushedAtlas", "SetDisabledAtlas", "SetHighlightAtlas",
	                     "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture" }) do
		if b[m] then hooksecurefunc(b, m, fadeArt) end
	end

	local sk = CreateFrame("Frame", nil, b)
	sk:SetPoint("CENTER")
	sk:EnableMouse(false)
	local bg = sk:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local icon = sk:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 1, -1)
	icon:SetPoint("BOTTOMRIGHT", -1, 1)
	icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
	if file == "portrait" then
		local function portrait() SetPortraitTexture(icon, "player") end
		portrait()
		local ev = CreateFrame("Frame", nil, sk)
		ev:RegisterEvent("UNIT_PORTRAIT_UPDATE")
		ev:RegisterEvent("PLAYER_ENTERING_WORLD")
		ev:SetScript("OnEvent", function(_, _, unit) if unit == nil or unit == "player" then portrait() end end)
		icon:SetTexCoord(0.15, 0.85, 0.15, 0.85)
	else
		icon:SetTexture(file)
	end
	local edge = A.Frame(sk, 6, true)
	edge:SetAllPoints()
	local hl = sk:CreateTexture(nil, "OVERLAY")
	hl:SetAllPoints(icon)
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.22)
	hl:Hide()
	sk.icon, sk.edge = icon, edge

	b:HookScript("OnEnter", function()
		hl:Show()
		edge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
	end)
	b:HookScript("OnLeave", function()
		hl:Hide()
		edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	end)
	b:HookScript("OnMouseDown", function() icon:SetPoint("TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", 0, 0) end)
	b:HookScript("OnMouseUp", function() icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1) end)
	-- greyed while unavailable (talents before 10 and so on)
	local function state()
		local on = b:IsEnabled()
		icon:SetDesaturated(not on)
		sk:SetAlpha(on and 1 or 0.45)
	end
	for _, m in ipairs({ "Enable", "Disable", "SetEnabled" }) do hooksecurefunc(b, m, state) end
	state()
	b.oxSkin = sk
	return sk
end

local function placeMicro()
	if not micro or placingMicro or borrowed() then return end
	local width = micro:GetWidth()
	if not width or width <= 0 then return end
	placingMicro = true

	local shown = {}
	for _, b in ipairs(microButtonList()) do
		if b:IsShown() then shown[#shown + 1] = b
		-- hidden ones come along: left behind without a position, they break
		-- Blizzard's layout of the menu (GetEdgeButton compares their centers)
		elseif b:GetParent() ~= micro then b:SetParent(micro) end
	end
	if #shown > 0 then
		local bw, bh = shown[1]:GetWidth(), shown[1]:GetHeight()
		if bw <= 0 then bw, bh = 32, 40 end
		local PAD, GAP = 4, 3                          -- strip edge, between icons
		local cell = (width - 2 * PAD + GAP) / #shown  -- icon + gap
		local sq = cell - GAP                          -- icon square, strip units
		local scale = sq / bw
		for i, b in ipairs(shown) do
			b:SetParent(micro)
			b:SetScale(scale)
			b:ClearAllPoints()
			-- offsets are in the button's own (scaled) units; the 2px rule on
			-- top of the strip moves its visual middle down 1px
			b:SetPoint("CENTER", micro, "LEFT", (PAD + (i - 1) * cell + sq / 2) / scale, -1 / scale)
			local sk = skinMicro(b)
			if sk then
				sk:SetSize(bw, bw)   -- square: the button's width, which is sq on screen
				-- clicks only on the square, not the button's taller frame
				b:SetHitRectInsets(0, 0, (bh - bw) / 2, (bh - bw) / 2)
			end
		end
		micro:SetHeight(sq + 2 * PAD + 2)
	end
	placingMicro = false
end

local function buildMicro()
	micro = CreateFrame("Frame", "OxUIMicroMenu", Minimap)
	micro:SetPoint("TOPLEFT", footer, "BOTTOMLEFT", 0, 0)
	micro:SetPoint("TOPRIGHT", footer, "BOTTOMRIGHT", 0, 0)
	micro:SetHeight(24)
	micro:SetFrameLevel(footer:GetFrameLevel())
	A.Parchment(micro, "TOP")
	-- the frame ends below the strip; with the strip hidden (it then leaves the
	-- minimap, see A.Retire), below the clock
	local function fitBorder()
		border:SetPoint("BOTTOMRIGHT", micro:GetParent() == Minimap and micro or footer, "BOTTOMRIGHT", OUT, -OUT)
	end
	fitBorder()
	hooksecurefunc(micro, "SetParent", function()
		fitBorder()
		A.RefreshMinimap()   -- the preview too
	end)

	-- the emptied menu's own frame art stays behind as a small dark square
	for _, k in ipairs({ "BorderArt", "BackgroundArt" }) do
		if MicroMenu and MicroMenu[k] then MicroMenu[k]:SetAlpha(0) end
	end
	if MicroMenuContainer and MicroMenuContainer.Layout then hooksecurefunc(MicroMenuContainer, "Layout", placeMicro) end
	if MicroMenu and MicroMenu.Layout then hooksecurefunc(MicroMenu, "Layout", placeMicro) end
	for _, b in ipairs(microButtonList()) do
		b:HookScript("OnShow", function() C_Timer.After(0, placeMicro) end)
		b:HookScript("OnHide", function() C_Timer.After(0, placeMicro) end)
	end
	for _, fn in ipairs({ "UpdateMicroButtonsParent", "ResetMicroMenuPosition", "MoveMicroButtons" }) do
		if _G[fn] then hooksecurefunc(fn, function() C_Timer.After(0, placeMicro) end) end
	end
	C_Timer.After(0, placeMicro)
end

-- Bag buttons: gone (your bag addon or the B key opens bags). A switch in the settings brings them back.
local BAG_BUTTONS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
                      "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "BagBarExpandToggle" }
-- The ones on Blizzard's bar go with it. Hidden one by one, its layout would skip
-- them, and they'd come back out of place.
local function onBagsBar(f)
	while f do
		if f == BagsBar then return true end
		f = f:GetParent()
	end
	return false
end
local function hideBags()
	if not A.db.hideBags then return end
	if BagsBar then A.Retire(BagsBar) end
	for _, name in ipairs(BAG_BUTTONS) do
		local b = _G[name]
		if b and not (BagsBar and onBagsBar(b)) then A.Retire(b) end
	end
end

-- Shown: square icons with the thin edge, like the action bars. Where they sit and
-- whether they run across or down is up to Edit Mode.
local function skinBag(b)
	if not b or b.oxEdge then return end
	local icon = b.icon or b.Icon
	if not icon then return end
	local keys = b == KeyRingButton
	for _, m in ipairs({ "SquareMask", "CircleMask" }) do
		if b[m] then pcall(icon.RemoveMaskTexture, icon, b[m]) end
	end
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", 2, -2)
	icon:SetPoint("BOTTOMRIGHT", -2, 2)

	local bg = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAllPoints(icon)
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 0.85)
	local edge = A.Frame(b, 8, true)
	b.oxEdge = edge
	edge:SetAllPoints()
	edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	edge:SetFrameLevel(b:GetFrameLevel() + 1)

	local function wash(t, r, g, bl, a)
		if not t then return end
		t:SetColorTexture(r, g, bl, a)
		t:SetRotation(0)   -- the key ring's are turned on a bar that runs down
		t:SetAlpha(1)
		t:ClearAllPoints()
		t:SetAllPoints(icon)
	end
	-- Blizzard sets its art again with every change of bag
	local function look()
		local am = A.C.amber
		local normal = b:GetNormalTexture()
		if normal then normal:SetAlpha(0) end
		wash(b:GetHighlightTexture(), 1, 0.95, 0.8, 0.22)
		wash(b:GetPushedTexture(), am[1], am[2], am[3], 0.35)
		wash(b.SlotHighlightTexture, am[1], am[2], am[3], 0.30)   -- its bag is open
		local full
		if keys then
			icon:SetTexture("Interface\\Icons\\ui-hud-actionbar-keyring")
			full = GetCVarBool("showKeyring")
		else
			full = not b.HasBagEquipped or b:HasBagEquipped()
		end
		icon:SetDesaturated(not full)
		icon:SetAlpha(full and 1 or 0.4)
		-- the key ring is narrow: cut its icon to fit instead of squeezing it
		local w, h = b:GetSize()
		local cx, cy = 0.08, 0.08
		if w > 0 and h > w then cx = 0.5 - 0.42 * w / h
		elseif h > 0 and w > h then cy = 0.5 - 0.42 * h / w end
		icon:SetTexCoord(cx, 1 - cx, cy, 1 - cy)
	end
	if b.UpdateTextures then hooksecurefunc(b, "UpdateTextures", look) end
	if b.UpdateOrientation then hooksecurefunc(b, "UpdateOrientation", look) end
	look()

	for _, fs in ipairs({ b.Count or false, b.FreeSlots or false }) do
		if fs then
			fs:SetFont(A.FONT_BODY, A.FS(12), "OUTLINE")
			fs:ClearAllPoints()
			fs:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 2)
		end
	end
	-- free slots: "44" instead of "(44)"
	if b.FreeSlots and b.UpdateFreeSlots then
		local function free() if b.freeSlots then b.FreeSlots:SetText(b.freeSlots) end end
		hooksecurefunc(b, "UpdateFreeSlots", free)
		free()
	end
end
local bagsSkinned
local function skinBags()
	if bagsSkinned or A.db.hideBags then return end
	bagsSkinned = true
	for _, name in ipairs(BAG_BUTTONS) do
		if name ~= "BagBarExpandToggle" then skinBag(_G[name]) end
	end
	skinBag(KeyRingButton)
	if not BagsBar then return end
	if BagsBar.BorderArt then BagsBar.BorderArt:SetAlpha(0) end
	if BagsBar.UpdateDividers then
		-- the lines between them come from a pool, taken again on each layout
		local function noLines()
			for _, pool in ipairs({ BagsBar.HorizontalDividersPool or false, BagsBar.VerticalDividersPool or false }) do
				if pool then for d in pool:EnumerateActive() do d:SetAlpha(0) end end
			end
		end
		hooksecurefunc(BagsBar, "UpdateDividers", noLines)
		noLines()
	end
end
-- Hide anything, live: bags shown or hidden again without a reload
function A.ApplyBags()
	if A.db.hideBags then hideBags() return true end
	skinBags()
	local all = true
	if BagsBar then all = A.Unretire(BagsBar) and all end
	for _, name in ipairs(BAG_BUTTONS) do
		if _G[name] then all = A.Unretire(_G[name]) and all end
	end
	return all
end

-- Other coordinate readouts on the minimap (the client or another addon) would
-- double ours: find text that looks like "12.3, 45.6" and retire its frame.
local function isCoords(text)
	return type(text) == "string" and not (issecretvalue and issecretvalue(text))
		and text:find("^%s*%(?%d+%.?%d*%s*,%s*%d+%.?%d*%)?%s*$") ~= nil
end

local function ours(frame)
	while frame do
		if frame == header or frame == footer or frame == micro or frame == drawer or frame == border then return true end
		frame = frame:GetParent()
	end
	return false
end

-- Everything hidden that way, so Hide anything can bring it back.
local foreignCoords = {}
local function retireForeignCoords()
	if not (A.db.coords and A.Hidden("othercoords")) then return end
	local function scan(frame, depth)
		if depth > 3 or ours(frame) then return end
		for _, r in ipairs({ frame:GetRegions() }) do
			if r:IsObjectType("FontString") and isCoords(r:GetText()) then
				local whole = frame ~= Minimap and frame ~= MinimapCluster
				foreignCoords[whole and frame or r] = whole and "frame" or "text"
				if whole then A.Retire(frame) else r:SetAlpha(0) end
				return
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do scan(child, depth + 1) end
	end
	if MinimapCluster then scan(MinimapCluster, 0) else scan(Minimap, 0) end
end

A.HideOtherCoords = retireForeignCoords
function A.ShowOtherCoords()
	local all = true
	for obj, kind in pairs(foreignCoords) do
		if kind == "text" then obj:SetAlpha(1) else all = A.Unretire(obj) and all end
	end
	if all then wipe(foreignCoords) end
	return all
end

local function enableWheelZoom()
	Minimap:EnableMouseWheel(true)
	Minimap:SetScript("OnMouseWheel", function(self, delta)
		local z = self:GetZoom() + (delta > 0 and 1 or -1)
		self:SetZoom(math.max(0, math.min(self:GetZoomLevels() - 1, z)))
	end)
end

---------------------------------------------------------------------------
-- Preview: a still map beside the settings window (a piece of your zone's world
-- map), with mail, a contested zone, the menu strip and the addon drawer open.
---------------------------------------------------------------------------
local SAMPLE_MICRO = { "CharacterMicroButton", "ProfessionMicroButton", "PlayerSpellsMicroButton", "AchievementMicroButton",
	"QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton", "MainMenuMicroButton" }
local SAMPLE_ADDONS = { "INV_Misc_Map_01", "INV_Misc_Coin_01", "Ability_DualWield", "INV_Misc_Note_01",
	"INV_Misc_Bag_08", "Trade_Engineering", "INV_Misc_Spyglass_02", "Spell_Holy_MagicalSentry" }

local function sampleIcon(parent, file)
	local f = CreateFrame("Frame", nil, parent)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetPoint("TOPLEFT", 1, -1)
	f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	f.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
	if file == "portrait" then SetPortraitTexture(f.icon, "player") else f.icon:SetTexture(file) end
	A.Frame(f, 6, true):SetAllPoints()
	return f
end
local function sampleFont(parent, point, x)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, A.FS(12), "")
	fs:SetPoint(point, x, 0)
	A.Ink(fs)
	return fs
end

local preview = A.SidePreview(function(board)
	local all = CreateFrame("Frame", nil, board)
	board.all = all

	local head = CreateFrame("Frame", nil, all)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	A.Parchment(head, "BOTTOM")
	head.text = head:CreateFontString(nil, "OVERLAY")
	head.text:SetFont(A.FONT_BODY, A.FS(12), "")
	head.text:SetPoint("LEFT", 26, 1)
	head.text:SetPoint("RIGHT", -26, 1)
	head.text:SetWordWrap(false)
	A.Ink(head.text)
	head.text:SetShadowColor(0, 0, 0, 0)
	head.dot = head:CreateTexture(nil, "OVERLAY")
	head.dot:SetSize(6, 6)
	local track = head:CreateTexture(nil, "OVERLAY")
	track:SetSize(16, 16)
	track:SetPoint("RIGHT", -5, 0)
	track:SetTexture("Interface\\Minimap\\Tracking\\None")

	local map = CreateFrame("Frame", nil, all)
	map:SetPoint("TOPLEFT", head, "BOTTOMLEFT")
	local ground = map:CreateTexture(nil, "BACKGROUND", nil, -8)
	ground:SetAllPoints()
	ground:SetColorTexture(0.24, 0.27, 0.16, 1)
	map.tile = map:CreateTexture(nil, "BACKGROUND")
	map.tile:SetAllPoints()
	local arrow = map:CreateTexture(nil, "OVERLAY")
	arrow:SetSize(32, 32)
	arrow:SetPoint("CENTER")
	arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
	local mail = map:CreateTexture(nil, "OVERLAY")
	mail:SetSize(18, 18)
	mail:SetPoint("TOPLEFT", 3, -3)
	mail:SetTexture("Interface\\Minimap\\Tracking\\Mailbox")

	local foot = CreateFrame("Frame", nil, all)
	foot:SetPoint("TOPLEFT", map, "BOTTOMLEFT")
	foot:SetPoint("TOPRIGHT", map, "BOTTOMRIGHT")
	A.Parchment(foot, "TOP")
	foot.clock, foot.coords = sampleFont(foot, "LEFT", 6), sampleFont(foot, "RIGHT", -6)

	local strip = CreateFrame("Frame", nil, all)
	strip:SetPoint("TOPLEFT", foot, "BOTTOMLEFT")
	strip:SetPoint("TOPRIGHT", foot, "BOTTOMRIGHT")
	A.Parchment(strip, "TOP")
	strip.icons = {}
	for i, name in ipairs(SAMPLE_MICRO) do strip.icons[i] = sampleIcon(strip, MICRO_ICONS[name]) end

	local edge = A.Frame(all, 16)
	edge:SetPoint("TOPLEFT", head, "TOPLEFT", -OUT, OUT)
	edge:SetFrameLevel(all:GetFrameLevel() + 6)

	local box = CreateFrame("Frame", nil, board)
	A.Parchment(box)
	local boxEdge = A.Frame(box, 14)
	boxEdge:SetPoint("TOPLEFT", -4, 4)
	boxEdge:SetPoint("BOTTOMRIGHT", 4, -4)
	box.icons = {}
	for i, name in ipairs(SAMPLE_ADDONS) do box.icons[i] = sampleIcon(box, "Interface\\Icons\\" .. name) end
	head.menu = CreateFrame("Frame", nil, head)
	head.menu:SetPoint("LEFT", 4, 0)
	local ox = head.menu:CreateTexture(nil, "ARTWORK")
	ox:SetAllPoints()
	oxIcon(ox)
	board.head, board.map, board.foot, board.strip, board.box, board.edge = head, map, foot, strip, box, edge
end, function(board)
	local all, head, map, foot, strip, box = board.all, board.head, board.map, board.foot, board.strip, board.box
	local headH, footH = A.Tune("mm.headerH"), A.Tune("mm.footerH")
	local w, h = Minimap:GetWidth(), Minimap:GetHeight()
	if not w or w <= 0 then w, h = 180, 180 end

	head:SetHeight(headH)
	fitMenu(head.menu, head.text)
	head.text:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.zoneFont")), "")
	map:SetSize(w, h)
	foot:SetHeight(footH)
	foot.clock:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.footFont")), "")
	foot.clock:SetText(clockNow())
	foot.coords:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.footFont")), "")
	foot.coords:SetText(A.db.coords and "45.2, 61.8" or "")

	-- a tile from the middle of your zone's world map; plain ground without one
	local ok, tiles = pcall(function() return C_Map.GetMapArtLayerTextures(C_Map.GetBestMapForUnit("player"), 1) end)
	local tile = ok and type(tiles) == "table" and tiles[math.ceil(#tiles / 2)]
	map.tile:SetShown(tile and true or false)
	if tile then map.tile:SetTexture(tile) end

	-- the strip, spaced like the real one (placeMicro)
	local n, edge, gap = #strip.icons, 4, 3
	local cell = (w - 2 * edge + gap) / n
	for i, f in ipairs(strip.icons) do
		f:SetSize(cell - gap, cell - gap)
		f:ClearAllPoints()
		f:SetPoint("LEFT", strip, "LEFT", edge + (i - 1) * cell, -1)
	end
	local stripH = cell - gap + 2 * edge + 2
	strip:SetHeight(stripH)
	local bare = A.Hidden("micro")
	strip:SetShown(not bare)
	if bare then stripH = 0 end
	board.edge:SetPoint("BOTTOMRIGHT", bare and foot or strip, "BOTTOMRIGHT", OUT, -OUT)

	-- the drawer under it
	local btn, cols = A.Tune("mm.btn"), A.Tune("mm.cols")
	for i, f in ipairs(box.icons) do
		local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
		f:SetSize(22, 22)
		f:ClearAllPoints()
		f:SetPoint("CENTER", box, "TOPLEFT", PAD + col * (btn + GAP) + btn / 2, -(PAD + row * (btn + GAP) + btn / 2))
	end
	local across, down = math.min(#box.icons, cols), math.ceil(#box.icons / cols)
	local boxH = PAD * 2 + down * btn + (down - 1) * GAP
	box:SetSize(PAD * 2 + across * btn + (across - 1) * GAP, boxH)

	-- as big as the real ones, both centered on the board
	local k = Minimap:GetEffectiveScale() / board:GetEffectiveScale()
	local kb = UIParent:GetEffectiveScale() / board:GetEffectiveScale()
	local allH = headH + h + footH + stripH
	local total = allH * k + 16 + boxH * kb
	all:SetScale(k)
	all:SetSize(w, allH)
	all:ClearAllPoints()
	all:SetPoint("TOPLEFT", board, "LEFT", OUT, total / 2 / k)
	box:SetScale(kb)
	box:ClearAllPoints()
	box:SetPoint("BOTTOMLEFT", board, "LEFT", OUT, -total / 2 / kb)
	showZone(head.text, head.dot, "Stranglethorn Vale", "contested")
end)
A.PreviewMinimap = preview.toggle

function A.RefreshMinimap()
	if menuBtn then fitMenu(menuBtn, zoneText) end
	updateZone()
	updateFooter()
	preview.refresh()
end

local P = "Minimap"
-- adjustments, applied to the built frames (nothing here is protected)
local function liveSizes()
	HEADER_H, FOOTER_H, MARGIN = A.Tune("mm.headerH"), A.Tune("mm.footerH"), A.Tune("mm.margin")
	preview.refresh()
	if not header then return end
	header:SetHeight(HEADER_H)
	fitMenu(menuBtn, zoneText)
	footer:SetHeight(FOOTER_H)
	pinMinimap()   -- the micro menu and the frame hang off these, so they follow
end
local function liveFonts()
	if not header then return end
	zoneText:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.zoneFont")), "")
	clockText:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.footFont")), "")
	coordText:SetFont(A.FONT_BODY, A.FS(A.Tune("mm.footFont")), "")
	A.RefreshMinimap()   -- the zone dot follows the text's new width
end
local function liveDrawer()
	BTN, COLS = A.Tune("mm.btn"), A.Tune("mm.cols")
	A.LayoutDrawer()
	preview.refresh()
end
A.Tunable(P, "mm.headerH",  "Zone banner height", 24, 16, 40, 1, { fmt = A.PX, live = liveSizes })
A.Tunable(P, "mm.zoneFont", "Zone text size", 13, 9, 20, 1, { live = liveFonts })
A.Tunable(P, "mm.footerH",  "Clock strip height", 18, 12, 32, 1, { fmt = A.PX, live = liveSizes })
A.Tunable(P, "mm.footFont", "Clock text size", 12, 8, 18, 1, { live = liveFonts })
A.Tunable(P, "mm.margin",   "Gap to the screen corner", 6, 0, 40, 1, { fmt = A.PX, live = liveSizes })
A.Tunable(P, "mm.btn",      "Addon drawer button size", 30, 20, 44, 1, { fmt = A.PX, live = liveDrawer })
A.Tunable(P, "mm.cols",     "Addon drawer columns", 5, 2, 10, 1, { live = liveDrawer })

A.Module("minimap", function()
	-- square shape for LibDBIcon and anything else that asks
	function _G.GetMinimapShape() return "SQUARE" end
	HEADER_H, FOOTER_H, MARGIN = A.Tune("mm.headerH"), A.Tune("mm.footerH"), A.Tune("mm.margin")
	BTN, COLS = A.Tune("mm.btn"), A.Tune("mm.cols")
	build()
	buildMicro()
	hideBags()
	skinBags()
	buildDrawer()
	squareMask()
	retireClutter()
	placeButtons()
	enableWheelZoom()
	hooksecurefunc(Minimap, "SetPoint", function() if not pinning then C_Timer.After(0, pinMinimap) end end)

	if MinimapCluster then
		for _, method in ipairs({ "SetHeaderUnderneath", "Layout", "SetRotateMinimap" }) do
			if MinimapCluster[method] then hooksecurefunc(MinimapCluster, method, placeButtons) end
		end
	end

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
	                     "ZONE_CHANGED_NEW_AREA", "ADDON_LOADED", "EDIT_MODE_LAYOUTS_UPDATED",
	                     "CALENDAR_UPDATE_EVENT_LIST", "CALENDAR_UPDATE_PENDING_INVITES" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, event, arg)
		if event == "ADDON_LOADED" then
			if arg == "Blizzard_TimeManager" then A.Retire(TimeManagerClockButton) end
			if arg == "Blizzard_HybridMinimap" then squareMask() end
			return
		end
		if event == "PLAYER_ENTERING_WORLD" or event == "EDIT_MODE_LAYOUTS_UPDATED" then
			squareMask()
			retireClutter()
			placeButtons()
			placeMicro()
			retireDayNight()
			-- late addons create their buttons after login
			collect()
			C_Timer.After(3, collect)
			C_Timer.After(10, collect)
			C_Timer.After(2, retireForeignCoords)
			C_Timer.After(2, retireDayNight)
			C_Timer.After(8, retireDayNight)
			C_Timer.After(8, retireForeignCoords)
		end
		if event ~= "PLAYER_ENTERING_WORLD" then queueDayNight() end
		updateZone()
	end)

	startFooterUpdates()
	A.RegisterMover({ key = "minimap", label = "Minimap", target = Minimap, cover = border, place = pinMinimap,
		enabled = function() return not A.Hidden("minimap") end })
	A.RefreshMinimap()
end)
