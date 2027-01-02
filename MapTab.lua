-- OxUI Map tab: the zone map as a chat tab (parchment icon), beside the damage meter's.
-- It fills the chat window and follows you; the wheel zooms, dragging looks around,
-- right-click goes back to you. The key of Blizzard's zone map (Shift-M) opens it.
--
-- Two looks: the drawn map, or the terrain as the minimap shows it, with the places' names.
-- Questie's icons are shown as they are on the world map, after its own filters.
--
-- In a dungeon: its floors, with arrows to turn them, its bosses and things to look for
-- (DungeonData.lua).
--
-- Drawn here from the map's own art: moving Blizzard's frame would put its pins in
-- addon hands, and those may not be touched in combat.

local _, A = ...

local KEY = "map"
local MAX_ZOOM = 5         -- 1: the map just fills the tab
local PLAYER, MEMBER, NODE = 22, 11, 16

local host                 -- the chat window
local view, canvas, over   -- the clipped area, the map in it, what lies on the map
local sheet                -- in over: moves with the map but isn't scaled, holds the pins
local label, back, look
local mapID, W, H          -- the map shown and its size in art pixels
local zoom = 1
local cx, cy = 0.5, 0.5    -- the middle of the view, 0-1 on the map
local follow = true        -- the view goes with you now
local aim = true           -- it is to be put on you once, whether it follows or not
local scale, left, top = 1, 0, 0   -- as laid out now: art to screen, and the view's corner
local dungeon, page         -- the dungeon's floors and the one shown; nil outside
local pager                -- its arrows
local before               -- the window the key came from

local function plain(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end
local function ask(fn, ...)
	if not fn then return end
	local ok, a = pcall(fn, ...)
	return ok and plain(a) or nil
end

local function posOf(unit)
	local p = mapID and ask(C_Map.GetPlayerMapPosition, mapID, unit)
	if not p then return end
	local ok, x, y = pcall(p.GetXY, p)
	x, y = ok and plain(x), ok and plain(y)
	if x and y and (x > 0 or y > 0) then return x, y end
end

---------------------------------------------------------------------------
-- The art
---------------------------------------------------------------------------
local pool, used = {}, 0
local function tile(file, sub, x, y, w, h, u, v, tint, u0, v0)
	used = used + 1
	local t = pool[used]
	if not t then
		t = canvas:CreateTexture()
		pool[used] = t
	end
	t:SetDrawLayer("ARTWORK", sub)
	t:SetTexture(file, nil, nil, "TRILINEAR")
	t:SetTexCoord(u0 or 0, u or 1, v0 or 0, v or 1)
	if tint then t:SetVertexColor(0.6, 0.6, 1) else t:SetVertexColor(1, 1, 1) end
	t:SetSize(w, h)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", canvas, "TOPLEFT", x, -y)
	t:Show()
end

-- a part's last column or row is cut from a file whose side is a power of two
local function part(i, n, whole, size)
	local px = i < n and size or (whole - 1) % size + 1
	if i < n then return px, 1 end
	local file = 16
	while file < px do file = file * 2 end
	return px, px / file
end

-- The terrain: the minimap's pictures, 533 yards a side, cut at the map's edges.
local YARDS, ORIGIN = 1600 / 3, 51200 / 3
local function hasGround(id) return A.MAP_RECT[id] and A.MAP_GROUND[A.MAP_RECT[id][1]] ~= nil end
local function drawGround(id)
	local world, west, north, east, south = unpack(A.MAP_RECT[id])
	local px, py = W / (west - east), H / (north - south)   -- art pixels a yard
	local c0, c1 = (ORIGIN - west) / YARDS, (ORIGIN - east) / YARDS
	local r0, r1 = (ORIGIN - north) / YARDS, (ORIGIN - south) / YARDS
	for col, runs in pairs(A.MAP_GROUND[world]) do
		local a, b = math.max(col, c0), math.min(col + 1, c1)
		if a < b then
			for i = 1, #runs, 3 do
				for n = 0, runs[i + 2] - 1 do
					local row = runs[i] + n
					local c, d = math.max(row, r0), math.min(row + 1, r1)
					if c < d then
						tile(runs[i + 1] + n, 0, (a - c0) * YARDS * px, (c - r0) * YARDS * py,
							(b - a) * YARDS * px, (d - c) * YARDS * py, b - col, d - row, nil, a - col, c - row)
					end
				end
			end
		end
	end
end

local function drawMap(id)
	local layer = (ask(C_Map.GetMapArtLayers, id) or {})[1]
	local files = ask(C_Map.GetMapArtLayerTextures, id, 1)
	if not layer or not files or #files == 0 then return false end
	mapID, W, H = id, layer.layerWidth, layer.layerHeight
	local tw, th = layer.tileWidth, layer.tileHeight
	canvas:SetSize(W, H)
	used = 0
	view.ground = A.db.mapTerrain and hasGround(id) or false
	canvas.sea:SetShown(view.ground)
	if view.ground then
		drawGround(id)
		for i = used + 1, #pool do pool[i]:Hide() end
		return true
	end
	local cols = math.ceil(W / tw)
	for i, file in ipairs(files) do
		tile(file, 0, (i - 1) % cols * tw, math.floor((i - 1) / cols) * th, tw, th)
	end
	local function piece(w0, h0, x, y, get, sub, tint)
		local nx, ny = math.ceil(w0 / tw), math.ceil(h0 / th)
		for j = 1, ny do
			local h, v = part(j, ny, h0, th)
			for k = 1, nx do
				local w, u = part(k, nx, w0, tw)
				tile(get((j - 1) * nx + k), sub, x + (k - 1) * tw, y + (j - 1) * th, w, h, u, v, tint)
			end
		end
	end
	-- what you have explored
	local known = {}
	for _, e in ipairs(C_MapExplorationInfo and ask(C_MapExplorationInfo.GetExploredMapTextures, id) or {}) do
		known[table.concat({ e.textureWidth, e.textureHeight, e.offsetX, e.offsetY }, ":")] = true
		if not e.isShownByMouseOver then
			piece(e.textureWidth, e.textureHeight, e.offsetX, e.offsetY,
				function(n) return e.fileDataIDs[n] end, e.isDrawOnTopLayer and 3 or 2)
		end
	end
	-- and the rest, under it
	local rest = A.db.mapUnexplored
	if rest == "tint" or rest == "full" then
		for _, e in ipairs(A.MAP_PIECES[ask(C_Map.GetMapArtID, id) or 0] or {}) do
			if not known[table.concat(e, ":", 1, 4)] then
				piece(e[1], e[2], e[3], e[4], function(n) return e[4 + n] end, 1, rest == "tint")
			end
		end
	end
	for i = used + 1, #pool do pool[i]:Hide() end
	return true
end

-- The floors of the dungeon you are in, and its name; nil outside, or where there is no map.
local function dungeonNow()
	if A.db.mapDungeons == false then return end
	local ok, inside = pcall(IsInInstance)
	if not ok or not plain(inside) then return end
	local okI, name, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
	if not okI then return end
	name, id = plain(name), plain(id)
	return id and A.DUNGEON_MAPS[id] or name and A.DUNGEON_MAPS[name] or nil, name
end

local function drawFloor(f)
	mapID, W, H = f.map or -1, f.w, f.h   -- -1: no map of the game's, so nothing is found on it
	canvas:SetSize(W, H)
	used = 0
	view.ground = false
	canvas.sea:Hide()
	if f.tiles then
		for i = 1, 12 do
			tile(f.tiles .. i, 0, (i - 1) % 4 * 256, math.floor((i - 1) / 4) * 256, 256, 256)
		end
	else
		tile(f.file, 0, 0, 0, W, H, W / 1024, H / 1024)
	end
	for i = used + 1, #pool do pool[i]:Hide() end
end

---------------------------------------------------------------------------
-- What lies on it
---------------------------------------------------------------------------
local pins = {}            -- all made, by name
local places = {}          -- those that only change with the map: flight masters, bosses...

-- Bosses stand close together in places (the Ring of Law): one you point at names them all.
local function bossTip(self)
	for _, p in ipairs(places) do
		if p.boss and math.abs(p.x - self.x) * W * scale < self:GetWidth() * 0.6
			and math.abs(p.y - self.y) * H * scale < self:GetHeight() * 0.6 then
			GameTooltip:AddLine(p.label, 1, 0.82, 0.4)
			if p.more then GameTooltip:AddLine(p.more, 1, 1, 1) end
		end
	end
	GameTooltip:Show()
end

local function pin(name, size, level)
	local p = pins[name]
	if p then return p end
	p = CreateFrame("Frame", nil, sheet)
	p:SetSize(size, size)
	p:SetFrameLevel(over:GetFrameLevel() + level)
	p.tex = p:CreateTexture(nil, "ARTWORK")
	p.tex:SetAllPoints()
	-- shows its name; clicks and drags go through to the map
	p:EnableMouse(true)
	if p.SetMouseClickEnabled then p:SetMouseClickEnabled(false) end
	p:SetScript("OnEnter", function(self)
		if not self.label or not view:IsMouseOver() then return end   -- off the view it is cut off, not gone
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if self.boss then return bossTip(self) end
		GameTooltip:AddLine(self.label, 1, 0.82, 0.4)
		if self.more then GameTooltip:AddLine(self.more, 1, 1, 1) end
		GameTooltip:Show()
	end)
	p:SetScript("OnLeave", GameTooltip_Hide)
	p:Hide()
	pins[name] = p
	return p
end
local function put(p, x, y)
	p.x, p.y = x, y
	if not x then p:Hide() return end
	p:ClearAllPoints()
	p:SetPoint("CENTER", sheet, "TOPLEFT", x * W * scale, -(y * H * scale))
	p:Show()
end

local DOT = "Interface\\CharacterFrame\\TempPortraitAlphaMask"   -- a white disc
local function member(unit)
	local p = pin(unit, MEMBER, 2)
	if not p.ring then
		p.ring = p:CreateTexture(nil, "BACKGROUND")
		p.ring:SetPoint("TOPLEFT", -1, 1)
		p.ring:SetPoint("BOTTOMRIGHT", 1, -1)
		p.ring:SetTexture(DOT)
		p.ring:SetVertexColor(0, 0, 0, 0.9)
		p.tex:SetTexture(DOT)
	end
	return p
end

local PARTY, RAID = {}, {}
for i = 1, 4 do PARTY[i] = "party" .. i end
for i = 1, 40 do RAID[i] = "raid" .. i end

local placedRaid = false
local function placeGroup(units, here)
	for _, unit in ipairs(units) do
		local ux, uy
		if here and plain(UnitExists(unit)) and plain(UnitIsUnit(unit, "player")) == false then ux, uy = posOf(unit) end
		if ux then
			local p = member(unit)
			p.label = plain(UnitName(unit))
			local class = plain((select(2, UnitClass(unit))))
			local r, g, b
			if class then r, g, b = A.ClassColor(class) end
			p.tex:SetVertexColor(r or 1, g or 1, b or 1)
			put(p, ux, uy)
		elseif pins[unit] then
			put(pins[unit])
		end
	end
end

-- you and your group: every tick
local function placeUnits()
	local me = pin("player", PLAYER, 4)
	me.tex:SetTexture("Interface\\Minimap\\MinimapArrow")
	local x, y = posOf("player")
	put(me, x, y)
	local facing = ask(GetPlayerFacing)
	me.tex:SetRotation(facing or 0)
	local raid = plain(IsInRaid()) and true or false
	placeGroup(PARTY, not raid)
	if raid or placedRaid then placeGroup(RAID, raid) end
	placedRaid = raid
end

-- flight masters, bosses, your body, your map pin: when the map or one of them changes
local function findPlaces()
	for _, p in ipairs(places) do put(p) end
	wipe(places)
	local mine = UnitFactionGroup("player") == "Horde" and 1 or 2
	for i, n in ipairs(C_TaxiMap and ask(C_TaxiMap.GetTaxiNodesForMap, mapID) or {}) do
		if n.faction == 0 or n.faction == mine then
			local p = pin("taxi" .. i, NODE, 1)
			if not (n.atlasName and pcall(p.tex.SetAtlas, p.tex, n.atlasName)) then
				p.tex:SetTexture("Interface\\Icons\\Ability_Mount_Wyvern_01")
			end
			p.label = n.name
			p.taxi = true
			p.x, p.y = n.position.x, n.position.y
			places[#places + 1] = p
		end
	end
	for i, b in ipairs(dungeon and A.db.mapBosses ~= false and dungeon[page].bosses or {}) do
		local p = pin("boss" .. i, NODE, 1)
		p.boss = true
		p.tex:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
		p.label, p.more = b[1], b[4] and "One of the places it can be" or nil
		p.x, p.y = b[2], b[3]
		places[#places + 1] = p
	end
	local marks = dungeon and A.db.mapMarks ~= false and dungeon[page].marks
	for i, m in ipairs(marks or {}) do
		local p = pin("mark" .. i, NODE + 2, 1)
		p.tex:SetTexture(marks.icon)
		p.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		p.label, p.more = marks.name, m[3]
		p.x, p.y = m[1], m[2]
		places[#places + 1] = p
	end
	local body = C_DeathInfo and ask(C_DeathInfo.GetCorpseMapPosition, mapID)
	if body then
		local p = pin("corpse", NODE + 2, 3)
		p.tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
		p.label = "Your body"
		p.x, p.y = body.x, body.y
		places[#places + 1] = p
	end
	local way = ask(C_Map.GetUserWaypoint)
	if way and way.uiMapID == mapID and way.position then
		local p = pin("waypoint", NODE + 4, 3)
		if not pcall(p.tex.SetAtlas, p.tex, "Waypoint-MapPin-Tracked") then
			p.tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
		end
		p.label = "Your map pin"
		p.x, p.y = way.position.x, way.position.y
		places[#places + 1] = p
	end
end

-- Questie's icons on this map: quests, and what is ticked in its map menu (trainers, bankers,
-- mailboxes...). It has no call for them, so they are read off the ones it has made; "hidden"
-- is its own mark for what its settings leave out.
local quests, questsUsed = {}, 0
local MAX_QUESTS = 400

-- a flight master already here as one of ours
local function haveTaxi(x, y)
	for _, p in ipairs(places) do
		if p.taxi and math.abs(p.x - x) < 0.02 and math.abs(p.y - y) < 0.02 then return true end
	end
end

local function questieIcon(name)
	local f = _G[name]
	local d = f and f.data
	if questsUsed >= MAX_QUESTS or not d or f.UiMapID ~= mapID or f.miniMapIcon or f.hidden
		or not (f.x and f.y and f.texture) then return end
	local x, y = f.x / 100, f.y / 100
	if f.manualType == "Flight Master" and haveTaxi(x, y) then return end
	questsUsed = questsUsed + 1
	local giver = d.Type == "available" or d.Type == "complete"
	local p = pin("quest" .. questsUsed, 12, 1)
	quests[questsUsed] = p
	local size = math.max(6, math.min(20, f:GetWidth() * 0.8))
	p:SetSize(size, size)
	p:SetFrameLevel(over:GetFrameLevel() + (giver and 3 or f.isManualIcon and 1 or 2))
	p.tex:SetTexture(f.texture:GetTexture())
	local r, g, b = f.texture:GetVertexColor()
	p.tex:SetVertexColor(r or 1, g or 1, b or 1)
	local title = d.QuestData and d.QuestData.name or d.ManualTooltipData and d.ManualTooltipData.Title
	p.label = title or d.Name
	-- the manual titles have the name in them already
	p.more = d.QuestData and title and d.Name ~= title and d.Name or nil
	put(p, x, y)
end

local function findQuests()
	local before = questsUsed
	questsUsed = 0
	if A.db.mapQuestie ~= false and mapID and QuestieLoader and Questie and Questie.started then
		local ok, map = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieMap")
		if ok and map then
			for _, ids in pairs(map.manualFrames or {}) do   -- by kind, then by who it is
				for _, list in pairs(ids) do
					for _, name in pairs(list) do questieIcon(name) end
				end
			end
			for _, list in pairs(map.questIdFrames or {}) do
				for _, name in pairs(list) do questieIcon(name) end
			end
		end
	end
	for i = questsUsed + 1, before do quests[i]:Hide() end
end

-- The places' names, over the terrain (the drawn map has them painted on). Where two would
-- run into each other, only the first shows until you zoom in.
local names, namesUsed = {}, 0
local function findNames()
	local list = view.ground and A.MAP_NAMES[ask(C_Map.GetMapArtID, mapID) or 0] or {}
	local n = 0
	for i = 1, #list, 3 do
		local name = ask(C_Map.GetAreaInfo, list[i])
		if name and name ~= "" then
			n = n + 1
			local fs = names[n]
			if not fs then
				fs = sheet:CreateFontString(nil, "OVERLAY")
				fs:SetFont(A.FONT_BODY, A.FS(12), "OUTLINE")
				fs:SetTextColor(1, 0.86, 0.5)
				names[n] = fs
			end
			fs:SetText(name)
			fs.x, fs.y = list[i + 1] / W, list[i + 2] / H
		end
	end
	for i = n + 1, namesUsed do names[i]:Hide() end
	namesUsed = n
end
local function placeNames()
	local taken = {}
	for i = 1, namesUsed do
		local fs = names[i]
		local x, y = fs.x * W * scale, fs.y * H * scale
		local w, h = fs:GetStringWidth() / 2 + 3, A.FS(12) / 2 + 2
		local free = true
		for _, t in ipairs(taken) do
			if math.abs(t[1] - x) < t[3] + w and math.abs(t[2] - y) < t[4] + h then free = false break end
		end
		if free then
			taken[#taken + 1] = { x, y, w, h }
			put(fs, fs.x, fs.y)
		else
			fs:Hide()
		end
	end
end

---------------------------------------------------------------------------
-- The view
---------------------------------------------------------------------------
-- how far it can zoom out: the whole map in sight
local function minZoom(w, h) return math.min(w / W, h / H) / math.max(w / W, h / H) end

-- one direction: the view's corner, kept on the map; a map smaller than the view is centered
local function corner(mid, whole, size)
	if whole <= size then return (whole - size) / 2 end
	return math.max(0, math.min(whole - size, mid * whole - size / 2))
end

local function layout()
	if not mapID then return end
	local w, h = view:GetSize()
	if w < 10 or h < 10 then return end
	zoom = math.max(minZoom(w, h), math.min(MAX_ZOOM, zoom))
	scale = math.max(w / W, h / H) * zoom
	left, top = corner(cx, W * scale, w), corner(cy, H * scale, h)
	-- where it really is, so a drag doesn't have to come back from past the edge
	cx, cy = (left + w / 2) / (W * scale), (top + h / 2) / (H * scale)
	canvas:SetScale(scale)
	canvas:ClearAllPoints()
	canvas:SetPoint("TOPLEFT", view, "TOPLEFT", -left / scale, top / scale)
	sheet:ClearAllPoints()
	sheet:SetPoint("TOPLEFT", view, "TOPLEFT", -left, top)
	-- what is on it only moves with a change of scale
	if view.placed ~= scale then
		view.placed = scale
		for _, p in ipairs(places) do put(p, p.x, p.y) end
		for i = 1, questsUsed do put(quests[i], quests[i].x, quests[i].y) end
		placeNames()
	end
end

local function home() aim = true end
local function defaultZoom()
	if dungeonNow() then
		zoom, cx, cy = 0, 0.5, 0.5   -- all of it
	else
		zoom = (A.db.mapZoom or 100) / 100
	end
end

local function center()
	local x, y
	if follow or aim then x, y = posOf("player") end
	if x then
		cx, cy = x, y
		if aim then aim, follow = false, A.db.mapFollow ~= false end
	end
	layout()
	placeUnits()
	back:SetShown(not follow and (not dungeon or posOf("player") ~= nil))
end

local function onMap()
	findPlaces()
	findQuests()
	findNames()
	view.placed = nil
end

-- The dungeon's floor. Where the game tells yours, going to another one turns the page.
local function refreshDungeon(floors, name, id, force)
	local entered = floors ~= dungeon
	local new = not entered and page or 1
	if entered or id ~= view.asked then
		for i, f in ipairs(floors) do
			if f.map and f.map == id then new = i break end
		end
	end
	view.asked = id
	if not entered and new == page and not force then return end
	local turned = entered or new ~= page
	dungeon, page = floors, new
	drawFloor(floors[new])
	canvas:Show()
	over:Show()
	if entered then defaultZoom() end
	if turned then home() end
	local part = floors[new].name
	label:SetText(part and name and part ~= name and (name .. ": " .. part) or part or name or "")
	look:Hide()
	pager:SetShown(#floors > 1)
	pager.count:SetText(new .. " / " .. #floors)
	onMap()
	center()
end

-- The map you are on; where it has no art (some indoor places), the one around it.
local function refresh(force)
	local id = ask(C_Map.GetBestMapForUnit, "player")
	local floors, name = dungeonNow()
	if floors then return refreshDungeon(floors, name, id, force) end
	if dungeon then   -- out again
		dungeon, page, mapID = nil, nil, nil
		pager:Hide()
		defaultZoom()
	end
	if not force and id == view.asked and mapID then return end
	view.asked = id
	local shown
	local was = mapID
	while id and id > 0 do
		if (id == mapID and not force) or drawMap(id) then shown = id break end
		local info = ask(C_Map.GetMapInfo, id)
		id = info and info.parentMapID
	end
	canvas:SetShown(shown ~= nil)
	over:SetShown(shown ~= nil)
	if not shown then
		mapID = nil
		label:SetText("No map of this place")
		return
	end
	if shown ~= was then home() end   -- another zone
	local info = ask(C_Map.GetMapInfo, shown)
	label:SetText(info and info.name or "")
	onMap()
	look:SetShown(hasGround(shown))
	look:SetText(view.ground and "Drawn map" or "Terrain")
	center()
end

-- after a change in the settings
function A.RefreshMapTab()
	if view and view:IsVisible() then refresh(true) end
end
function A.ResetMapTab()   -- as when it is opened
	defaultZoom()
	home()
	A.RefreshMapTab()
end

local function build()
	view = CreateFrame("Frame", nil, host)
	view:SetClipsChildren(true)
	view:Hide()
	canvas = CreateFrame("Frame", nil, view)
	canvas.sea = canvas:CreateTexture(nil, "BACKGROUND")
	canvas.sea:SetAllPoints()
	canvas.sea:SetColorTexture(4 / 255, 6 / 255, 4 / 255)   -- as in the pictures
	over = CreateFrame("Frame", nil, view)
	over:SetAllPoints()
	sheet = CreateFrame("Frame", nil, over)
	sheet:SetSize(1, 1)
	local text = CreateFrame("Frame", nil, view)
	text:SetAllPoints()
	label = text:CreateFontString(nil, "OVERLAY")
	label:SetFont(A.FONT_TITLE, A.FS(14), "OUTLINE")
	label:SetPoint("TOPLEFT", 8, -7)
	label:SetTextColor(1, 0.92, 0.74)

	local function button(title, point, x, y)
		local b = CreateFrame("Button", nil, text)
		local fs = b:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_BODY, A.FS(12), "OUTLINE")
		fs:SetPoint("CENTER")
		fs:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		function b:SetText(t)
			fs:SetText(t)
			self:SetSize(fs:GetStringWidth() + 12, 20)
		end
		b:SetText(title)
		b:SetPoint(point, x, y)
		b:SetScript("OnEnter", function() fs:SetTextColor(1, 1, 1) end)
		b:SetScript("OnLeave", function() fs:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end)
		return b
	end
	back = button("Back to you", "TOPRIGHT", -4, -4)
	back:Hide()
	look = button("Terrain", "BOTTOMRIGHT", -4, 4)
	look:SetScript("OnClick", function()
		A.db.mapTerrain = not A.db.mapTerrain or nil
		refresh(true)
	end)
	back:SetScript("OnClick", function() home(); center() end)

	pager = CreateFrame("Frame", nil, text)
	pager:SetSize(90, 20)
	pager:SetPoint("BOTTOMLEFT", 4, 4)
	pager:Hide()
	pager.count = pager:CreateFontString(nil, "OVERLAY")
	pager.count:SetFont(A.FONT_BODY, A.FS(12), "OUTLINE")
	pager.count:SetPoint("CENTER")
	pager.count:SetTextColor(1, 0.92, 0.74)
	local function turn(title, side, by)
		local b = button(title, "CENTER", 0, 0)
		b:SetParent(pager)
		b:SetSize(24, 20)
		b:ClearAllPoints()
		b:SetPoint(side, pager, side)
		b:SetScript("OnClick", function()
			if not dungeon then return end
			page = (page - 1 + by) % #dungeon + 1
			home()
			refresh(true)
		end)
	end
	turn("<", "LEFT", -1)
	turn(">", "RIGHT", 1)

	-- around the cursor: what is under it stays under it
	view:EnableMouseWheel(true)
	view:SetScript("OnMouseWheel", function(_, dir)
		if not mapID then return end
		local s = view:GetEffectiveScale()
		local mx, my = GetCursorPosition()
		mx, my = mx / s - view:GetLeft(), view:GetTop() - my / s
		local px, py = (left + mx) / (W * scale), (top + my) / (H * scale)
		local w, h = view:GetSize()
		zoom = math.max(minZoom(w, h), math.min(MAX_ZOOM, zoom * (dir > 0 and 1.2 or 1 / 1.2)))
		if not follow or (dungeon and not posOf("player")) then
			local new = math.max(w / W, h / H) * zoom
			cx, cy = px + (w / 2 - mx) / (W * new), py + (h / 2 - my) / (H * new)
		end
		center()
	end)
	view:EnableMouse(true)
	local fromX, fromY, fromCX, fromCY
	view:SetScript("OnMouseDown", function(_, b)
		if b == "LeftButton" and mapID then
			fromX, fromY = GetCursorPosition()
			fromCX, fromCY = cx, cy
		end
	end)
	view:SetScript("OnMouseUp", function(_, b)
		if b == "RightButton" and mapID then
			if dungeon and not posOf("player") then defaultZoom() end   -- nobody to go back to: all of it
			home()
			center()
		end
		fromX = nil
	end)

	local since, sinceMap = 0, 0
	view:SetScript("OnUpdate", function(_, dt)
		if fromX and mapID then
			local x, y = GetCursorPosition()
			local s = view:GetEffectiveScale()
			local dx, dy = (x - fromX) / s, (y - fromY) / s
			if not follow or math.abs(dx) + math.abs(dy) > 4 then
				follow, aim = false, false
				cx, cy = fromCX - dx / (W * scale), fromCY + dy / (H * scale)
				center()
			end
			return
		end
		since, sinceMap = since + dt, sinceMap + dt
		if sinceMap > 1 then
			sinceMap = 0
			refresh()
			if mapID then findQuests() end   -- Questie draws bit by bit, and as quests change
		end
		if since > 0.05 then
			since = 0
			if mapID then center() end
		end
	end)
	view:SetScript("OnSizeChanged", layout)
	-- On another tab the view is hidden: no updates run then, and it listens to nothing.
	local EVENTS = { "MAP_EXPLORATION_UPDATED", "USER_WAYPOINT_UPDATED", "PLAYER_DEAD", "PLAYER_ALIVE",
		"PLAYER_UNGHOST", "CORPSE_POSITION_UPDATE" }
	-- opened again: on you
	view:SetScript("OnShow", function()
		fromX = nil
		defaultZoom()
		home()
		for _, e in ipairs(EVENTS) do pcall(view.RegisterEvent, view, e) end
		refresh(true)
	end)
	view:SetScript("OnHide", function()
		fromX = nil
		view:UnregisterAllEvents()
	end)
	view:SetScript("OnEvent", function(_, e)
		if e == "MAP_EXPLORATION_UPDATED" then refresh(true)
		elseif mapID then findPlaces(); view.placed = nil; layout() end
	end)
end

---------------------------------------------------------------------------
-- The tab and its key
---------------------------------------------------------------------------
-- closed by you: its frame may be another window's now
local function ours() return host and A.char.chatKeys[host:GetName()] == KEY end

local function embed()
	if A.db.modules.chat == false or not A.EnsureChatWindow then return end
	host = A.EnsureChatWindow(KEY, "Map")
	if not host then
		if view then view:Hide() end
		return
	end
	if not view then build() end
	view:SetParent(host)
	view:ClearAllPoints()
	-- up to the frame's iron, over the scroll bar
	view:SetPoint("TOPLEFT", host, "TOPLEFT", -3, 1)
	view:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 3, -1)
	local level = host:GetFrameLevel()
	local edge = host.oxBorder
	if edge then edge:SetFrameLevel(level + 20) end
	view:SetFrameLevel(level + 8)
	canvas:SetFrameLevel(level + 9)
	over:SetFrameLevel(level + 10)
	sheet:SetFrameLevel(level + 10)
	back:GetParent():SetFrameLevel(level + 16)
	view:Show()
end

local key = CreateFrame("Button", "OxUIMapTabKey", UIParent)
key:RegisterForClicks("AnyDown")
key:SetScript("OnClick", function()
	if not ours() then return end
	if host:IsVisible() then
		FCF_SelectDockFrame(before and before ~= host and before or ChatFrame1)
	else
		if A.char.chatHidden then A.SetChatHidden(false) end
		before = FCFDock_GetSelectedWindow and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK) or ChatFrame1
		FCF_SelectDockFrame(host)
	end
end)

-- The key(s) of Blizzard's zone map lead here while the tab is there.
local bound = ""
local function bind()
	if InCombatLockdown() then return end   -- again after it
	local keys = ours() and { GetBindingKey("TOGGLEBATTLEFIELDMINIMAP") } or {}
	local now = table.concat(keys, " ")
	if now == bound then return end
	bound = now
	ClearOverrideBindings(key)
	for _, k in ipairs(keys) do SetOverrideBindingClick(key, false, k, "OxUIMapTabKey") end
end

A.Module("maptab", function()
	local function start() embed(); bind() end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:RegisterEvent("UPDATE_BINDINGS")
	ev:SetScript("OnEvent", function(self, e)
		if e ~= "PLAYER_ENTERING_WORLD" then bind() return end
		self:UnregisterEvent(e)
		C_Timer.After(2.5, start)   -- after the chat's own windows, the meter and the errors
	end)
	if A.SetupChatTabs then hooksecurefunc(A, "SetupChatTabs", start) end   -- "Rebuild chat tabs"
	if FCF_Close then
		hooksecurefunc("FCF_Close", function()
			if host and not ours() then
				host = nil
				view:Hide()
				bind()
			end
		end)
	end
end)
