-- OxUI Timers: everything that runs out, in place of Blizzard's bars.
--   * breath, fatigue and Feign Death: the cast bar's look and size
--     (A.CastBarFrame), at the top of the screen, stacked downward
--   * timed quests: a stopwatch and a bar under the minimap, as wide as it
-- Each has a switch (A.db.timers) and a place of its own in Move frames.

local _, A = ...

local BLUE, AMBER = A.C.steel, A.C.amber

-- by the game's name for the timer
local KINDS = {
	BREATH     = { label = BREATH_LABEL or "Breath", icon = "Spell_Shadow_DemonBreath", color = A.C.mana, water = true },
	EXHAUSTION = { label = EXHAUSTION_LABEL or "Fatigue", icon = "Spell_Nature_Sleep", color = AMBER },
	FEIGNDEATH = { label = FEIGNDEATH_LABEL or "Feign Death", icon = "Ability_Rogue_FeignDeath", color = BLUE },
}
local OTHER = { label = "", icon = "INV_Misc_PocketWatch_01", color = AMBER }

---------------------------------------------------------------------------
-- Breath, fatigue, Feign Death
---------------------------------------------------------------------------
local holder
local rows = {}         -- kind -> its bar
local preview = false   -- frames unlocked: a sample stands in for the real ones

-- the iron casing and the icon frame reach past the bar
local function step()
	local h = A.Tune("cb.h")
	return A.Iron() and math.max(h + 18, h * 32 / 12 + 2) or h + 18
end

local function place()
	if not holder then return end
	local p = A.db.pos.timerbars
	holder:ClearAllPoints()
	if p then holder:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	else holder:SetPoint("TOP", UIParent, "TOP", 0, -110) end
end

local function placeRow(row)
	row:ClearAllPoints()
	row:SetPoint("TOP", holder, "TOP", 0, -(row.slot - 1) * step())
end

-- the first place no bar is using; bars on screen never jump
local function freeSlot()
	local used = {}
	for _, r in pairs(rows) do
		if r:IsShown() then used[r.slot] = true end
	end
	local i = 1
	while used[i] do i = i + 1 end
	return i
end

local function show(row, ms, max)
	local p = max > 0 and math.max(0, math.min(1, ms / max)) or 0
	row.bar:SetValue(p)
	row.spark:SetShown(p > 0 and p < 1)
	row.spark:ClearAllPoints()
	row.spark:SetPoint("CENTER", row.bar, "LEFT", row:GetWidth() * p, 0)
	local s = math.max(0, ms / 1000)
	if s >= 60 then
		row.timer:SetFormattedText("%d:%02d", math.floor(s / 60), math.floor(s % 60))
	else
		row.timer:SetFormattedText("%.1f", s)
	end
end

-- The game is asked every frame: that covers pauses and breath coming back.
local function onUpdate(row)
	if row.fading or row.still then return end
	if row.demoEnd then
		show(row, (row.demoEnd - GetTime()) * 1000, row.max)
		return
	end
	pcall(function()
		local ms = GetMirrorTimerProgress(row.kind)
		-- coming back, it counts on past the full time until the game ends it
		if ms and row.max and row.max > 0 then ms = math.min(ms, row.max) end
		if ms then show(row, ms, row.max) end
	end)
end

local function start(kind, ms, max, label)
	local k = KINDS[kind] or OTHER
	local row = rows[kind]
	if not row then
		row = A.CastBarFrame(nil, holder)
		row.kind = kind
		row:SetScript("OnUpdate", onUpdate)
		rows[kind] = row
	end
	if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(row) end
	if not row:IsShown() then row.slot = freeSlot() end
	row.max, row.demoEnd, row.fading, row.still = max, nil, false, false
	row.name:SetText(label or k.label)
	row.icon:SetTexture("Interface\\Icons\\" .. k.icon)
	if k.water then
		A.PowerFill(row.bar, "BREATH", k.color)
		row.spark:SetDesaturated(true)   -- a white glint, not a golden one
	else
		row.bar:SetStatusBarColor(k.color[1], k.color[2], k.color[3])
	end
	placeRow(row)
	show(row, ms, max)
	row:SetAlpha(1)
	row:Show()
	return row
end

local function stop(row)
	if not row or not row:IsShown() or row.fading then return end
	row.fading, row.demoEnd = true, nil
	row.spark:Hide()
	A.FadeOut(row, 0.35)
end

local function clear()
	for _, row in pairs(rows) do
		if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(row) end
		row.demoEnd = nil
		row:Hide()
	end
end

-- whatever is running right now (after a loading screen or Move frames)
local function rescan()
	clear()
	for i = 1, 3 do
		pcall(function()
			local kind, ms, max, _, _, label = GetMirrorTimerInfo(i)
			if kind and kind ~= "UNKNOWN" then start(kind, ms, max, label) end
		end)
	end
end

local function onEvent(_, e, kind, ms, max, _, _, label)
	if preview then return end   -- rescan() catches up on lock
	if e == "MIRROR_TIMER_START" then
		start(kind, ms, max, label)
	elseif e == "MIRROR_TIMER_STOP" then
		stop(rows[kind])
	else
		rescan()
	end
end

-- all three for a few seconds; a real one takes its bar over
local function previewBars()
	if not holder or preview then return end
	for _, d in ipairs({ { "BREATH", 42, 60 }, { "EXHAUSTION", 25, 60 }, { "FEIGNDEATH", 290, 360 } }) do
		local old = rows[d[1]]
		if not (old and old:IsShown()) then
			local row = start(d[1], d[2] * 1000, d[3] * 1000)
			local ends = GetTime() + d[2]
			row.demoEnd = ends
			C_Timer.After(6, function()
				if row.demoEnd == ends then stop(row) end
			end)
		end
	end
end

-- called by the cast bar's size settings
function A.ResizeTimerBars()
	if not holder then return end
	holder:SetSize(A.Tune("cb.w"), A.Tune("cb.h"))
	for _, row in pairs(rows) do
		row.Resize()
		if row.slot then placeRow(row) end
	end
end

local function buildBars()
	if not (GetMirrorTimerInfo and GetMirrorTimerProgress) then return end
	if MirrorTimerContainer then
		MirrorTimerContainer:UnregisterAllEvents()
		A.Retire(MirrorTimerContainer)
	end
	holder = CreateFrame("Frame", "OxUITimerBars", UIParent)
	holder:SetFrameStrata("MEDIUM")
	holder:SetSize(A.Tune("cb.w"), A.Tune("cb.h"))
	place()

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "MIRROR_TIMER_START", "MIRROR_TIMER_STOP", "PLAYER_ENTERING_WORLD" }) do
		ev:RegisterEvent(e)
	end
	ev:SetScript("OnEvent", onEvent)

	A.RegisterMover({
		key = "timerbars", label = "Breath, fatigue, Feign Death", target = holder, place = place,
		onUnlock = function()
			preview = true
			clear()
			start("BREATH", 36000, 60000).still = true
		end,
		onLock = function()
			if not preview then return end
			preview = false
			rescan()
		end,
	})
end

---------------------------------------------------------------------------
-- Timed quests: a stopwatch and a bar that runs out toward the left, one per
-- quest, in place of Blizzard's "Quest Timers" window. The rest is on hover.
-- They sit right under the minimap, as wide as it; several share that width.
---------------------------------------------------------------------------
local TIMER_W, TIMER_H, TIMER_ICON = 210, 12, 16   -- TIMER_W: without a minimap to go by
local timerHolder, timerRows = nil, {}
local timerSample = false      -- move mode with no timed quest: a made-up one
local justAccepted = {}        -- quest id -> when, to know its full time

-- every timed quest: { id, seconds left }
local function readTimers()
	local list = {}
	if C_QuestLog and C_QuestLog.GetQuestTimers then
		for _, t in ipairs(C_QuestLog.GetQuestTimers() or {}) do
			if t.questID and (t.questTimer or 0) > 0 then list[#list + 1] = { t.questID, t.questTimer } end
		end
	elseif GetQuestTimers and GetQuestIndexForTimer then
		for i, left in ipairs({ GetQuestTimers() }) do
			local q = C_QuestLog.GetInfo(GetQuestIndexForTimer(i) or 0)
			if q and q.questID and left > 0 then list[#list + 1] = { q.questID, left } end
		end
	end
	return list
end

-- The client tells the time left, never the full time. Seen from the start it is
-- known (kept in OxUICharDB.questTime); else the next usual limit is our guess.
local LIMITS = { 1, 2, 3, 5, 10, 15, 20, 25, 30, 45, 60, 90, 120, 180, 240, 360, 720, 1440 }
local function fullTime(id, left)
	A.char.questTime = A.char.questTime or {}
	local known = A.char.questTime
	local at = justAccepted[id]
	if at and GetTime() - at < 5 then
		known[id] = math.ceil((left - 1) / 60) * 60   -- a second may have passed
		justAccepted[id] = nil
	elseif not known[id] or known[id] < left then
		known[id] = left
		for _, m in ipairs(LIMITS) do
			if m * 60 >= left then known[id] = m * 60 break end
		end
	end
	return known[id]
end

local function clock(sec)
	sec = math.max(0, math.ceil(sec))
	local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
	if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
	return ("%d:%02d"):format(m, s)
end

local function timerTooltip(row)
	GameTooltip:SetOwner(row, "ANCHOR_LEFT")
	local dim = A.C.text
	local title = row.id and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(row.id)
	GameTooltip:AddLine(title or "Timed quest", A.C.amber[1], A.C.amber[2], A.C.amber[3])
	GameTooltip:AddDoubleLine("Time left", clock(row.ends - GetTime()), dim[1], dim[2], dim[3], 1, 1, 1)
	for _, o in ipairs(row.id and C_QuestLog.GetQuestObjectives(row.id) or {}) do
		if o.text and o.text ~= "" then
			local c = o.finished and { 0.50, 0.77, 0.42 } or dim
			GameTooltip:AddLine("- " .. o.text, c[1], c[2], c[3], true)
		end
	end
	GameTooltip:Show()
end

local function tickRow(row)
	local left = math.max(0, row.ends - GetTime())
	row.bar:SetValue(math.min(1, left / row.full))
	row.time:SetText(clock(left))
	local c = left < 60 and A.C.hostile or A.C.steel
	row.bar:SetStatusBarColor(c[1], c[2], c[3])
end

local function timerRow(i)
	local row = timerRows[i]
	if row then return row end
	row = CreateFrame("Frame", nil, timerHolder)
	timerRows[i] = row
	row:SetHeight(TIMER_ICON)
	row:EnableMouse(true)

	local icon = row:CreateTexture(nil, "ARTWORK")
	icon:SetSize(TIMER_ICON, TIMER_ICON)
	icon:SetPoint("LEFT")
	icon:SetTexture("Interface\\Icons\\INV_Misc_PocketWatch_01")
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	A.Wrap(row, icon, 8, true)

	local bar = CreateFrame("StatusBar", nil, row)
	bar:SetHeight(TIMER_H)
	-- the forged casing reaches past the bar at both ends
	bar:SetPoint("LEFT", icon, "RIGHT", A.Iron() and 28 or 6, 0)
	bar:SetPoint("RIGHT", A.Iron() and -23 or 0, 0)
	A.BarFill(bar, "timer")
	bar:SetMinMaxValues(0, 1)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local edge = A.Iron() and A.BarCase(bar, row, TIMER_H) or A.Wrap(row, bar, 12)
	edge:SetFrameLevel(bar:GetFrameLevel() + 3)
	local over = CreateFrame("Frame", nil, row)   -- the time, above the casing
	over:SetAllPoints(bar)
	over:SetFrameLevel(bar:GetFrameLevel() + 5)
	row.time = over:CreateFontString(nil, "OVERLAY")
	row.time:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	row.time:SetPoint("CENTER")
	row.time:SetTextColor(1, 0.95, 0.85)
	row.bar = bar

	row:SetScript("OnEnter", timerTooltip)
	row:SetScript("OnLeave", GameTooltip_Hide)
	local wait = 0
	row:SetScript("OnUpdate", function(self, elapsed)
		wait = wait + elapsed
		if wait < 0.2 then return end
		wait = 0
		if self.id and self.ends <= GetTime() then self:Hide() return end
		local was = self.time:GetText()
		tickRow(self)
		if self.time:GetText() ~= was and GameTooltip:IsOwned(self) then timerTooltip(self) end
	end)
	return row
end

-- Questie's own tracker, when it is on, shows the time there
local function questieTracks()
	local p = Questie and Questie.db and Questie.db.profile
	return p and p.trackerEnabled
end

-- Room between the map and the quest tracker's header, in UIParent units; nil when
-- the tracker isn't right below the map.
local function roomBelow(map)
	local head = ObjectiveTrackerFrame and ObjectiveTrackerFrame.Header
	if not (head and head:IsVisible() and head:GetTop() and map:GetBottom()) then return end
	local ui, hs, ms = UIParent:GetEffectiveScale(), head:GetEffectiveScale(), map:GetEffectiveScale()
	if head:GetRight() * hs < map:GetLeft() * ms or head:GetLeft() * hs > map:GetRight() * ms then return end
	local room = (map:GetBottom() * ms - head:GetTop() * hs) / ui - 4   -- 4: the header's own frame
	if room > 0 and room < 60 then return room end
end

local function placeTimers()
	local map = A.MinimapEdge
	if map and not map:IsVisible() then map = nil end
	local o = A.Outset(8)   -- the edges of icon and bar line up with the map's
	local w = map and (map:GetWidth() or 0) * map:GetEffectiveScale() / UIParent:GetEffectiveScale() or 0
	local p = A.db.pos.timedquests
	local room = map and not p and roomBelow(map)
	if room and A.OwnArt() then o = o + 12 end   -- clear of the map's spikes
	-- the row with its casing; a little smaller when the gap is tight
	local tall = math.max(TIMER_ICON + 4, A.Iron() and TIMER_H * 28 / 12 or TIMER_H + 6)
	local s = room and math.max(0.7, math.min(1, room / tall)) or 1
	timerHolder:SetScale(s)
	timerHolder:SetSize((w > 80 and w - 2 * o or TIMER_W) / s, TIMER_ICON)
	timerHolder:ClearAllPoints()
	if p then
		timerHolder:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	elseif room then   -- in the middle of the gap
		timerHolder:SetPoint("LEFT", map, "BOTTOMLEFT", o / s, -room / 2 / s)
	elseif map then
		timerHolder:SetPoint("TOPLEFT", map, "BOTTOMLEFT", o, A.Iron() and -12 or -6)
	else
		timerHolder:SetPoint("BOTTOMRIGHT", ObjectiveTrackerFrame or UIParent, "TOPRIGHT", 0, 12)
	end
end

local function drawTimers()
	if not timerHolder then return end
	local list = questieTracks() and {} or readTimers()
	if #list == 0 and timerSample then list[1] = { nil, 1600 } end
	if #list > 0 and not A.moving then placeTimers() end   -- the tracker may have moved
	local gap = 8
	local w = (timerHolder:GetWidth() - (#list - 1) * gap) / math.max(1, #list)
	for i, t in ipairs(list) do
		local row = timerRow(i)
		row:SetWidth(w)
		row:SetPoint("LEFT", (i - 1) * (w + gap), 0)
		row.id, row.ends = t[1], GetTime() + t[2]
		row.full = row.id and fullTime(row.id, t[2]) or 2700
		tickRow(row)
		row:Show()
	end
	for i = #list + 1, #timerRows do timerRows[i]:Hide() end
end

local function buildTimers()
	-- no way to read the timers: Blizzard's window stays
	if not (C_QuestLog and (C_QuestLog.GetQuestTimers or (GetQuestTimers and GetQuestIndexForTimer))) then return end
	timerHolder = CreateFrame("Frame", "OxUIQuestTimers", UIParent)
	placeTimers()
	if A.MinimapEdge then
		A.MinimapEdge:HookScript("OnSizeChanged", function() placeTimers(); drawTimers() end)
	end
	A.RegisterMover({ key = "timedquests", label = "Quest timers", target = timerHolder, place = placeTimers,
		onUnlock = function() timerSample = true; drawTimers() end,
		onLock = function() timerSample = false; drawTimers() end })

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, e, a, b)
		if e == "PLAYER_ENTERING_WORLD" then
			A.Retire(QuestTimerFrame)
			placeTimers()
		elseif e == "QUEST_ACCEPTED" then
			local id = b or a   -- the quest id comes last
			if id then justAccepted[id] = GetTime() end
		elseif e == "QUEST_REMOVED" then
			if a and A.char.questTime then A.char.questTime[a] = nil end
		end
		drawTimers()
	end)
end

-- Preview buttons, one per section of the page: "bars" or "quests", for a few seconds.
function A.PreviewTimers(which)
	if A.moving then return end
	if which == "bars" then previewBars() return end
	if not timerHolder then return end
	timerSample = true
	drawTimers()
	C_Timer.After(6, function()
		if A.moving then return end   -- Move frames shows the sample too, and clears it
		timerSample = false
		drawTimers()
	end)
end

A.Module("timers", function()
	if A.db.timers.bars then buildBars() end
	if A.db.timers.quests then buildTimers() end
end)
