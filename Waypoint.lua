-- OxUI Waypoint: a pillar of light in the world where the quest you follow
-- wants you, with its distance. The game itself works out where that is on the
-- screen (C_Navigation, the "super tracked" quest, map pin or corpse) and moves
-- an invisible frame there; Blizzard's small icon on it is replaced by ours.
-- Out of view, a gem with an arrow at the screen's edge says where to turn.
-- Followed: the quest you click in the tracker or start tracking in the quest
-- log, besides Blizzard's own ways (its Focus menu entry, map pins).
-- For quests the game has no position for, OxUI puts the map's own pin there
-- (from the client's map data, else Questie's) and follows that.

local _, A = ...

local GEM = A.MEDIA .. "gem"
local FACE = { 0.10, 0.075, 0.055 }
local PILLAR_YD, WIDE_YD = 45, 5       -- the pillar's size in the world
local EDGE_X, EDGE_Y = 500, 200        -- the ellipse the gem keeps to when the spot is out of view
local ARROW_R = 34

local function readable(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
local function ask(fn, ...)
	if not fn then return end
	local ok, v = pcall(fn, ...)
	if ok and readable(v) then return v end
end
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

---------------------------------------------------------------------------
-- The marker: pillar, gem, texts. Its middle is the spot.
---------------------------------------------------------------------------
local function buildMarker(parent)
	local m = CreateFrame("Frame", nil, parent)
	m:SetSize(2, 2)

	-- the light has a frame of its own, to fade as one
	m.glow = CreateFrame("Frame", nil, m)
	m.glow:SetAllPoints()
	local function light(file, layer, wrap)
		local t = m.glow:CreateTexture(nil, layer)
		t:SetTexture(A.MEDIA .. file, wrap, wrap)
		t:SetBlendMode("ADD")
		return t
	end
	m.beam = light("beam", "BORDER")
	m.streaks = light("beam-streaks", "ARTWORK", "REPEAT")

	local badge = CreateFrame("Frame", nil, m)
	badge:SetFrameLevel(m.glow:GetFrameLevel() + 2)
	m.badge = badge
	local rim = badge:CreateTexture(nil, "BACKGROUND")
	rim:SetAllPoints()
	rim:SetTexture(GEM)
	m.rim = rim
	local face = badge:CreateTexture(nil, "BORDER")
	face:SetPoint("CENTER")
	face:SetTexture(GEM)
	face:SetVertexColor(FACE[1], FACE[2], FACE[3], 1)
	m.face = face
	m.icon = badge:CreateTexture(nil, "OVERLAY")
	m.icon:SetPoint("CENTER")
	-- the marker moves by parts of a pixel: rounded one by one, its pieces would drift apart
	for _, t in ipairs({ rim, face, m.icon }) do
		t:SetSnapToPixelGrid(false)
		t:SetTexelSnappingBias(0)
	end
	-- the light rises from behind the gem
	m.beam:SetPoint("BOTTOM", badge, "CENTER")
	m.streaks:SetPoint("BOTTOM", badge, "CENTER")

	m.arrow = badge:CreateTexture(nil, "ARTWORK")
	m.arrow:SetAtlas("Navigation-Tracked-Arrow", true)
	m.arrow:SetDesaturated(true)
	m.arrow:Hide()

	local function text()
		local fs = badge:CreateFontString(nil, "OVERLAY")
		fs:SetShadowColor(0, 0, 0, 1)
		fs:SetShadowOffset(1, -1)
		return fs
	end
	m.dist = text()
	m.dist:SetPoint("TOP", m, "CENTER", 0, -12)
	m.name = text()
	m.name:SetPoint("TOP", m.dist, "BOTTOM", 0, -2)
	return m
end

-- colors, sizes and fonts, from the style and the sliders
local function dress(m)
	local c, size, font = A.C.amber, A.Tune("wp.gem"), A.FS(A.Tune("wp.font"))
	local op = A.Tune("wp.op") / 100
	m.beam:SetVertexColor(c[1], c[2], c[3], op)
	m.streaks:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], op * 0.7), CreateColor(c[1], c[2], c[3], 0))
	m.rim:SetVertexColor(c[1], c[2], c[3], 1)
	m.arrow:SetVertexColor(c[1], c[2], c[3], 1)
	m.badge:SetSize(size, size)
	m.face:SetSize(size * 0.79, size * 0.79)
	m.icon:SetSize(size * 0.5, size * 0.5)
	m.dist:SetFont(A.FONT_BODY, font, "OUTLINE")
	m.dist:SetTextColor(c[1], c[2], c[3])
	m.name:SetFont(A.FONT_BODY, font, "OUTLINE")
	m.name:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
end

-- what the gem carries: "?" to hand in, "!" to do, a skull for your corpse, a dot otherwise
local function setKind(m, kind)
	if kind == "corpse" then
		m.icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
		m.icon:SetVertexColor(1, 1, 1)
	else
		m.icon:SetTexture(kind == "done" and A.MEDIA .. "sign-done" or kind == "quest" and A.MEDIA .. "sign-quest" or GEM)
		m.icon:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	end
end

-- in view (pillar) or not (gem and arrow only)
local function setEdge(m, edge)
	local pillar = not edge and A.db.wpPillar ~= false
	m.glow:SetShown(pillar)
	m.dist:SetShown(not edge)
	m.name:SetShown(not edge and A.db.wpName ~= false)
	m.arrow:SetShown(edge)
	m.badge:ClearAllPoints()
	if edge then m.badge:SetPoint("CENTER") else m.badge:SetPoint("BOTTOM", m, "CENTER", 0, 6) end
end

local function shapePillar(m, w, h, strength, now)
	m.beam:SetSize(w, h)
	m.streaks:SetSize(w, h)
	m.glow:SetAlpha(strength)
	-- light rising through it
	local v, rep = (now * 0.12) % 1, clamp(h / 260, 0.5, 3)
	m.streaks:SetTexCoord(0, 1, v, v + rep)
end

---------------------------------------------------------------------------
-- The live one
---------------------------------------------------------------------------
local mark, nav, onEdge
local grown, alpha, textAt, shownYd = 0, 0, 0, nil

-- Yards to the spot; nil while the game has none. This is the test for a working
-- target: on Forever C_Navigation.GetTargetState stays "Invalid" even when it works.
local function distance()
	if not ask(C_SuperTrack.IsSuperTrackingAnything) then return end
	local yd = tonumber((ask(C_Navigation.GetDistance)))
	if yd and yd > 0 then return yd end
end

-- The game keeps its frame on the screen: near the border means out of view.
-- Coming back takes a little more, so it doesn't flicker between the two.
local function outOfView()
	local ok, x, y = pcall(nav.GetCenter, nav)
	if not (ok and readable(x) and readable(y)) then return false end
	local w, h = GetScreenWidth(), GetScreenHeight()
	return math.min(x / w, 1 - x / w, y / h, 1 - y / h) < (onEdge and 0.14 or 0.125)
end

local function refreshTarget()
	if not mark then return end
	local kinds = Enum.SuperTrackingType
	local kind = ask(C_SuperTrack.GetHighestPrioritySuperTrackingType)
	local quest = ask(C_SuperTrack.GetSuperTrackedQuestID)
	local name
	local pin = A.char.wpPin
	if pin and kind == kinds.UserWaypoint then kind, quest = kinds.Quest, pin.quest end
	if kind == kinds.Quest and quest and quest ~= 0 then
		name = ask(C_QuestLog.GetTitleForQuestID, quest)
		setKind(mark, (ask(C_QuestLog.ReadyForTurnIn, quest) or ask(C_QuestLog.IsComplete, quest)) and "done" or "quest")
	else
		setKind(mark, kind == kinds.Corpse and "corpse" or "pin")
		if kind ~= kinds.Corpse then name = ask(C_SuperTrack.GetSuperTrackedItemName) end
	end
	mark.name:SetText(name or "")
	-- ForeverDungeonJournal measures your place in a dungeon with map pins: not for show
	mark.quiet = kind == kinds.MapPin and IsInInstance() and true or false
end

-- on the ellipse, toward the spot, with the arrow outward
local function placeOnEdge()
	local okN, nx, ny = pcall(nav.GetCenter, nav)
	local cx, cy = WorldFrame:GetCenter()
	if not (okN and readable(nx) and readable(ny) and cx) then return false end
	local s = UIParent:GetEffectiveScale()
	local dx, dy = nx - cx / s, ny - cy / s
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 1 then return false end
	local k = EDGE_X * EDGE_Y / math.sqrt(EDGE_X * EDGE_X * dy * dy + EDGE_Y * EDGE_Y * dx * dx)
	mark:ClearAllPoints()
	mark:SetPoint("CENTER", WorldFrame, "CENTER", dx * k, dy * k)
	mark.arrow:SetPoint("CENTER", mark.badge, "CENTER", dx / len * ARROW_R, dy / len * ARROW_R)
	mark.arrow:SetRotation(math.atan2(dy, dx) - math.pi / 2)
	return true
end

local function onUpdate(_, el)
	local now = GetTime()
	if not nav then return end
	local yd = distance()
	local want = yd and not mark.quiet and 1 or 0
	-- you are there: all of it goes, fading over the 10 yards before
	local near = A.db.wpNear or 10
	if want > 0 and near > 0 then want = clamp((yd - near) / 10, 0, 1) end

	local edge = outOfView()
	if edge ~= onEdge then
		onEdge = edge
		setEdge(mark, edge)
		if not edge then
			mark:ClearAllPoints()
			mark:SetPoint("CENTER", nav, "CENTER")
		end
	end
	if edge and want > 0 and not placeOnEdge() then want = 0 end

	alpha = alpha + (want - alpha) * math.min(1, el * 8)
	mark:SetAlpha(alpha)
	if alpha < 0.01 or edge then return end

	if now >= textAt then
		textAt = now + 0.1
		local r = yd and math.floor(yd + 0.5)
		if r ~= shownYd then
			shownYd = r
			mark.dist:SetText(r and (r .. " yd") or "")
		end
	end

	if A.db.wpPillar == false then return end
	-- as tall as something that size would look from here, within reason
	grown = math.min(1, grown + el * 2)
	local screen = UIParent:GetHeight()
	local perYd = screen / ((yd or 100) + 12)   -- the camera hangs back a little
	-- the height setting also raises the least it shrinks to, for spots far away
	local h = math.min(math.max(PILLAR_YD * perYd, 110) * A.Tune("wp.h") / 100, screen * 1.5)
	local w = clamp(WIDE_YD * perYd, 26, 150) * A.Tune("wp.size") / 100
	-- gone once you are near, fading over the 40 yards before that
	local gone = A.db.wpPillarNear or 40
	local strength = gone > 0 and clamp(((yd or 100) - gone) / 40, 0, 1) or 1
	local ease = 1 - (1 - grown) * (1 - grown)
	shapePillar(mark, w, h * ease, strength, now)
end

local function attach()
	nav = ask(C_Navigation.GetFrame)
	onEdge, shownYd = nil, nil
	mark:ClearAllPoints()
	alpha = 0
	mark:SetAlpha(0)
	mark:SetShown(nav ~= nil)
	if nav then mark:SetPoint("CENTER", nav, "CENTER") end
end

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------
-- a still one beside the settings window
local preview = A.SidePreview(function(f)
	f.mark = buildMarker(f)
	f.mark:SetPoint("LEFT", f, "LEFT", 110, -110)
	f.mark:SetScript("OnUpdate", function(m)
		if A.db.wpPillar == false then return end
		shapePillar(m, 44 * A.Tune("wp.size") / 100, math.min(220 * A.Tune("wp.h") / 100, 700), 1, GetTime())
	end)
end, function(f)
	dress(f.mark)
	setKind(f.mark, "quest")
	setEdge(f.mark, false)
	f.mark.dist:SetText("120 yd")
	f.mark.name:SetText("The Defias Brotherhood")
end)
A.PreviewWaypoint = preview.toggle

function A.WaypointRefresh()
	if mark then
		dress(mark)
		refreshTarget()
		onEdge = nil   -- laid out anew on the next frame
	end
	preview.refresh()
end

local P = "Waypoint"
A.Tunable(P, "wp.h",    "Pillar height", 150, 50, 600, 10, { fmt = A.PCT, live = A.WaypointRefresh })
A.Tunable(P, "wp.size", "Pillar width", 100, 50, 300, 5, { fmt = A.PCT, live = A.WaypointRefresh })
A.Tunable(P, "wp.op",   "Pillar brightness", 85, 20, 100, 5, { fmt = A.PCT, live = A.WaypointRefresh })
A.Tunable(P, "wp.gem",  "Gem size", 34, 20, 60, 1, { fmt = A.PX, live = A.WaypointRefresh })
A.Tunable(P, "wp.font", "Text size", 12, 8, 20, 1, { live = A.WaypointRefresh })

---------------------------------------------------------------------------
-- Following a quest
---------------------------------------------------------------------------
-- Our map pin is A.char.wpPin = { quest, map, x, y, prev = your own pin, sig }:
-- saved, since the game keeps its pin over a reload.
local failed, asked, placing = {}, nil, false

local function invalid() return not distance() end
local function trackedQuest()
	local q = ask(C_SuperTrack.GetSuperTrackedQuestID)
	if q and q ~= 0 then return q end
end

local function mapPin()
	local p = ask(C_Map.GetUserWaypoint)
	if p and p.position then return { map = p.uiMapID, x = p.position.x, y = p.position.y } end
end
local function samePin(a, b)
	return a and b and a.map == b.map and math.abs(a.x - b.x) < 0.002 and math.abs(a.y - b.y) < 0.002
end
local function setMapPin(p)
	return pcall(function() C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(p.map, p.x, p.y)) end)
end

local function usable(map, x, y)
	return readable(map) and readable(x) and readable(y) and x > 0 and y > 0 and x <= 1 and y <= 1
		and ask(C_Map.CanSetUserWaypointOnMap, map) and true or false
end

local function byClient(quest)
	local ok, map, x, y = pcall(C_QuestLog.GetNextWaypoint, quest)
	if ok and usable(map, x, y) then return map, x, y end
	-- the quest's spot on its own map, yours, and the ones around it
	local maps = { (ask(GetQuestUiMapID, quest)) }
	local m = ask(C_Map.GetBestMapForUnit, "player")
	while m and m > 0 and #maps < 8 do
		maps[#maps + 1] = m
		local info = ask(C_Map.GetMapInfo, m)
		m = info and info.parentMapID
	end
	for _, id in ipairs(maps) do
		for _, q in ipairs(id > 0 and ask(C_QuestLog.GetQuestsOnMap, id) or {}) do
			if q.questID == quest and usable(id, q.x, q.y) then return id, q.x, q.y end
		end
	end
end

local function byQuestie(quest)
	if not (QuestieLoader and Questie and Questie.started) then return end
	local q = QuestieLoader:ImportModule("QuestieDB").GetQuest(quest)
	if not q then return end
	local spawn, zone = QuestieLoader:ImportModule("DistanceUtils").GetNearestSpawnForQuest(q)
	local map = spawn and QuestieLoader:ImportModule("ZoneDB"):GetUiMapIdByAreaId(zone)
	if map and usable(map, spawn[1] / 100, spawn[2] / 100) then return map, spawn[1] / 100, spawn[2] / 100 end
end

local function locate(quest)
	for _, fn in ipairs({ byClient, byQuestie }) do
		local ok, map, x, y = pcall(fn, quest)
		if ok and map then return map, x, y end
	end
end

-- which objectives are done: the spot is looked up again when this changes
local function progress(quest)
	local t = { tostring(ask(C_QuestLog.IsComplete, quest)) }
	for _, o in ipairs(ask(C_QuestLog.GetQuestObjectives, quest) or {}) do t[#t + 1] = tostring(o.finished) end
	return table.concat(t, ",")
end

-- Blizzard's icon, though hidden, stops following a map pin on arrival; ours stays
local function keepOnArrival(keep)
	if SuperTrackedFrame then
		SuperTrackedFrame[keep and "UnregisterEvent" or "RegisterEvent"](SuperTrackedFrame, "NAVIGATION_DESTINATION_REACHED")
	end
end

local function dropPin()
	local p = A.char.wpPin
	if not p then return end
	A.char.wpPin = nil
	keepOnArrival(false)
	if not samePin(p, mapPin()) then return end   -- you have put your own since
	placing = true
	if ask(C_SuperTrack.IsSuperTrackingUserWaypoint) then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false) end
	pcall(C_Map.ClearUserWaypoint)
	if p.prev then setMapPin(p.prev) end
	placing = false
end

-- The quest our pin stands for: followed, though the game itself follows only the pin.
function A.WaypointQuest() return mark and A.char.wpPin and A.char.wpPin.quest or nil end
function A.WaypointStop()
	dropPin()
	if trackedQuest() then pcall(C_SuperTrack.SetSuperTrackedQuestID, 0) end
end

local function giveUp(quest, why)
	failed[quest] = true
	if asked == quest then
		A.Print("no way to show for " .. (ask(C_QuestLog.GetTitleForQuestID, quest) or "this quest") .. ": " .. why)
	end
end

local function placePin(quest)
	local map, x, y = locate(quest)
	if not map then return giveUp(quest, "its place isn't known") end
	local old, cur = A.char.wpPin, mapPin()
	local prev = cur
	if old and samePin(old, cur) then prev = old.prev end
	local p = { quest = quest, map = map, x = x, y = y, prev = prev, sig = progress(quest) }
	placing = true
	A.char.wpPin = p
	if trackedQuest() then pcall(C_SuperTrack.SetSuperTrackedQuestID, 0) end
	setMapPin(p)
	pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
	keepOnArrival(true)
	placing = false
	refreshTarget()
	C_Timer.After(1.5, function()
		if A.char.wpPin ~= p or not invalid() then return end
		dropPin()
		giveUp(quest, ("the game doesn't navigate there (map %d, %.1f, %.1f)"):format(map, x * 100, y * 100))
		pcall(C_SuperTrack.SetSuperTrackedQuestID, quest)
	end)
end

-- a moment after a quest is followed: does the game know where it is?
local checking
local function check(delay)
	if checking then return end
	checking = true
	C_Timer.After(delay or 1.5, function()
		checking = false
		local q = trackedQuest()
		if q and not failed[q] and not IsInInstance() and invalid() then placePin(q) end
	end)
end

-- the pin stands for a quest no longer: another was chosen, or yours moved it
local function reviewPin()
	local p = A.char.wpPin
	if not p or placing then return end
	if trackedQuest() or not ask(C_SuperTrack.IsSuperTrackingUserWaypoint) or not samePin(p, mapPin()) then dropPin() end
end

local moving
local function onProgress()
	local p = A.char.wpPin
	if not p or moving or progress(p.quest) == p.sig then return end
	moving = true
	C_Timer.After(0.5, function()   -- Questie counts it first
		moving = false
		if A.char.wpPin ~= p then return end
		p.sig = progress(p.quest)
		local map, x, y = locate(p.quest)
		if map and not samePin(p, { map = map, x = x, y = y }) then placePin(p.quest) end
	end)
end

-- again: a second click on the quest that is shown stops it
local function follow(questID, again)
	if not readable(questID) then return end
	local p = A.char.wpPin
	if p and p.quest == questID then
		if again then dropPin() end
		return
	end
	asked, failed[questID] = questID, nil
	if trackedQuest() == questID then
		if invalid() then check(0) elseif again then pcall(C_SuperTrack.SetSuperTrackedQuestID, 0) end
		return
	end
	pcall(C_SuperTrack.SetSuperTrackedQuestID, questID)
	check()
end

-- after Blizzard's own click handler, which opens the quest's details
local function onTrackerClick(_, block, button)
	if button == "RightButton" or IsModifiedClick("QUESTWATCHTOGGLE") or IsModifiedClick("CHATLINK") then return end
	if block and block.id then follow(block.id, true) end
end

local function enable()
	if not (C_Navigation and C_Navigation.GetFrame and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID
		and Enum.SuperTrackingType) then return end
	-- the game's own switch for this; not every client has it
	pcall(C_CVar.SetCVar, "showInGameNavigation", "1")

	-- these two were adjustment sliders for a while
	local t = A.db.tune or {}
	if t["wp.near"] then A.db.wpPillarNear, t["wp.near"] = t["wp.near"], nil end
	if t["wp.gone"] then A.db.wpNear, t["wp.gone"] = t["wp.gone"], nil end

	mark = buildMarker(UIParent)
	mark:SetFrameStrata("BACKGROUND")
	mark:SetScript("OnUpdate", onUpdate)
	dress(mark)
	refreshTarget()
	attach()
	A.Retire(SuperTrackedFrame)

	for _, name in ipairs({ "QuestObjectiveTracker", "CampaignQuestObjectiveTracker" }) do
		local t = _G[name]
		if t and t.OnBlockHeaderClick then hooksecurefunc(t, "OnBlockHeaderClick", onTrackerClick) end
	end

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "NAVIGATION_FRAME_CREATED", "NAVIGATION_FRAME_DESTROYED", "SUPER_TRACKING_CHANGED",
		"QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
	ev:SetScript("OnEvent", function(_, e, questID, added)
		if e == "NAVIGATION_FRAME_DESTROYED" then
			nav = nil
			mark:Hide()
			mark:ClearAllPoints()
		elseif e == "NAVIGATION_FRAME_CREATED" or e == "PLAYER_ENTERING_WORLD" then
			if e == "PLAYER_ENTERING_WORLD" then
				if A.char.wpPin then keepOnArrival(true) end
				C_Timer.After(3, function() reviewPin(); check() end)   -- quests and Questie are loaded by then
			end
			refreshTarget()
			attach()
		elseif e == "QUEST_REMOVED" or e == "QUEST_TURNED_IN" then
			if A.char.wpPin and A.char.wpPin.quest == questID then dropPin() end
		elseif e == "QUEST_WATCH_LIST_CHANGED" then
			-- tracked by hand in the quest log; quests also start being tracked on their own
			if added == true and QuestMapFrame and QuestMapFrame:IsVisible() then follow(questID) end
			if added == false and A.char.wpPin and A.char.wpPin.quest == questID then dropPin() end
		else
			if e == "SUPER_TRACKING_CHANGED" then
				if not nav then attach() end
				reviewPin()
				check()
				grown, alpha = 0, 0
				mark:SetAlpha(0)
			else
				onProgress()
			end
			refreshTarget()
		end
	end)
end

-- at login: the character's own game settings are loaded by then, and so is the tracker
A.Module("waypoint", function()
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		local ok, err = pcall(enable)
		if not ok then A.LogError("module waypoint", err) end
	end)
end)
