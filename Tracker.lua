-- OxUI Quest Tracker: Blizzard's objective tracker, restyled.
--   * "All Objectives" is a parchment title strip in an iron frame; section
--     headers ("Quests", ...) are light: amber small caps, a gem and a fading rule
--   * each quest gets a level gem in its difficulty color (the "[8]" prefix is
--     lifted out of the title), a warm title, and a faint rule above it
--   * objective dashes become small amber diamonds, counts ("0/5") are picked
--     out in amber (green when done), text is warm instead of white
--   * sections sit on a dark wash that fades toward the right
--   * timed quests: a stopwatch and a bar that runs out, instead of Blizzard's window
-- Blizzard keeps building the tracker; we restyle whatever it lays out.

local _, A = ...

-- Font strings sized by an adjustment slider, so the slider can resize them live.
local fonted = setmetatable({}, { __mode = "k" })
local function trackFont(fs, font, key)
	fs:SetFont(font, A.FS(A.Tune(key)), "")
	fonted[fs] = { font, key }
end
local preview

-- Objective lines keep the game's typeface, in our size. Its shared font object
-- is resized first, so Blizzard measures the lines right when it lays them out;
-- lines that don't follow that object are set one by one.
local lineTexts = setmetatable({}, { __mode = "k" })
local function sizeFont(f, size)
	local file, cur, flags = f:GetFont()
	if file and math.abs((cur or 0) - size) > 0.1 then f:SetFont(file, size, flags or "") end
end
local function sizeLines()
	local size = A.FS(A.Tune("tr.objFont"))
	if A.db.modules.tracker ~= false then
		if ObjectiveTrackerLineFont then sizeFont(ObjectiveTrackerLineFont, size) end
		-- quest titles: our wider font wraps sooner, so measure them in it too
		local head = ObjectiveTrackerHeaderFont
		if head then
			local want = A.FS(A.Tune("tr.titleFont"))
			local file, cur = head:GetFont()
			if file ~= A.FONT_BODY or math.abs((cur or 0) - want) > 0.1 then head:SetFont(A.FONT_BODY, want, "") end
		end
	end
	for fs in pairs(lineTexts) do sizeFont(fs, size) end
end

local function refreshFonts()
	sizeLines()
	for fs, f in pairs(fonted) do fs:SetFont(f[1], A.FS(A.Tune(f[2])), "") end
	preview.refresh()   -- other heights, laid out anew
end

-- Quest icons sit left of Blizzard's header edge; headers and backing reach
-- out this far so the column lines up.
local INDENT = 16
local DIAMOND = A.MEDIA .. "diamond"   -- 16px art, for the small dots
local GEM = A.MEDIA .. "gem"           -- 64px, for the level gem

local SECTIONS = {
	"ScenarioObjectiveTracker", "UIWidgetObjectiveTracker", "CampaignQuestObjectiveTracker",
	"QuestObjectiveTracker", "AdventureObjectiveTracker", "AchievementObjectiveTracker",
	"MonthlyActivitiesObjectiveTracker", "ProfessionsRecipeTracker", "BonusObjectiveTracker",
	"WorldQuestObjectiveTracker", "InitiativeTasksObjectiveTracker",
}

-- text colors
local TITLE    = { 0.98, 0.88, 0.66 }
local TITLE_HI = { 1.00, 0.96, 0.84 }
local OBJ      = { 0.86, 0.81, 0.71 }
local OBJ_HI   = { 1.00, 0.95, 0.85 }
local OBJ_DONE = { 0.55, 0.53, 0.48 }
local COUNT    = "ffffb84a"   -- amber
local COUNT_OK = "ff7fc46a"   -- soft green
local BADGE    = { 0.10, 0.075, 0.055 }   -- the level gem's face
local BUTTON   = { 0.42, 0.28, 0.14 }     -- the fold button, on paper

-- flat themes: the same steps in the theme's own text and accent colors
local function themeColors()
	if not A.Flat() then return end
	local t = A.C.text
	local function shade(k) return { t[1] * k, t[2] * k, t[3] * k } end
	local function code(c) return ("ff%02x%02x%02x"):format(c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5) end
	TITLE, TITLE_HI = t, { 1, 1, 1 }
	OBJ, OBJ_HI, OBJ_DONE = shade(0.85), { 1, 1, 1 }, shade(0.55)
	COUNT = code(A.C.amber)
	if A.Style() == "bw" then COUNT_OK = "ffffffff" end
	BADGE, BUTTON = A.C.slot, A.C.ink
end

local function gradient(t, dir, r, g, b, a1, a2)
	t:SetColorTexture(1, 1, 1, 1)
	t:SetGradient(dir, CreateColor(r, g, b, a1), CreateColor(r, g, b, a2))
end

local function gem(parent, size, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexture(DIAMOND)
	t:SetSize(size, size)
	return t
end

-- Blizzard's minimize buttons are red; make them quiet metal.
local function tintButton(btn, c)
	if not btn or btn.oxTint then return end
	btn.oxTint = true
	local function apply()
		for _, r in ipairs({ btn:GetRegions() }) do
			if r.SetDesaturated then
				r:SetDesaturated(true)
				r:SetVertexColor(c[1], c[2], c[3])
			end
		end
	end
	apply()
	for _, m in ipairs({ "SetNormalAtlas", "SetPushedAtlas", "SetNormalTexture", "SetPushedTexture" }) do
		if btn[m] then hooksecurefunc(btn, m, apply) end
	end
end

local function keepColor(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
	hooksecurefunc(fs, "SetTextColor", function(t, r, g, b)
		if r ~= c[1] or g ~= c[2] or b ~= c[3] then t:SetTextColor(c[1], c[2], c[3]) end
	end)
end

---------------------------------------------------------------------------
-- Headers
---------------------------------------------------------------------------

local softFolded = false   -- our login fold, see restoreFold
local applySoftFold, applyBackdrop

function A.TrackerCollapsed()
	if softFolded then return true end
	local t = ObjectiveTrackerFrame
	if not t then return false end
	if t.IsCollapsed then
		local ok, c = pcall(t.IsCollapsed, t)
		if ok then return c and true or false end
	end
	return (t.isCollapsed or t.collapsed) and true or false
end

-- sample: the preview's header, which never folds
local function styleTitle(h, sample)
	local strip = h:CreateTexture(nil, "BACKGROUND", nil, -7)
	strip:SetPoint("TOPLEFT", -INDENT, -1)
	strip:SetPoint("BOTTOMRIGHT", 2, 1)
	strip:SetTexture(A.PARCHMENT)

	local edge = A.Frame(h, 12, false)
	local o = A.Outset(12)
	edge:SetPoint("TOPLEFT", strip, "TOPLEFT", -o, o)
	edge:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", o, -o)
	edge:SetFrameLevel(math.max(0, h:GetFrameLevel() - 1))

	local text = h.Text or h.text
	if text then
		trackFont(text, A.FONT_TITLE, "tr.headFont")
		-- flush with the strip's left edge (Blizzard leaves a wide indent)
		text:ClearAllPoints()
		text:SetPoint("LEFT", strip, "LEFT", 6, 0)
		A.Ink(text)
		keepColor(text, A.C.ink)
	end
	if sample then return end
	tintButton(h.MinimizeButton, BUTTON)

	-- folded: the strip fades back until the mouse comes near it
	local tracker = h:GetParent()
	local collapsed = A.TrackerCollapsed
	local want = 1
	local function fade()
		local to = (collapsed() and not h:IsMouseOver(4, -4, -4, 4)) and 0.35 or 1
		if to == want then return end
		want = to
		local from = h:GetAlpha()
		if UIFrameFade then
			UIFrameFade(h, { mode = to > from and "IN" or "OUT", timeToFade = to > from and 0.18 or 0.4,
				startAlpha = from, endAlpha = to })
		else
			h:SetAlpha(to)
		end
	end
	-- driven by events, no polling: fold changes (A.TrackerFade from the
	-- tracker hooks) and the mouse entering or leaving the header
	A.TrackerFade = fade
	if not h:IsMouseEnabled() and h.SetMouseMotionEnabled then h:SetMouseMotionEnabled(true) end
	local function later() C_Timer.After(0.05, fade) end   -- header -> its button fires leave, then enter
	for _, f in ipairs({ h, h.MinimizeButton }) do
		if f then
			f:HookScript("OnEnter", fade)
			f:HookScript("OnLeave", later)
		end
	end
	fade()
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
	bar:SetStatusBarTexture(A.BAR)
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

local function drawTimers()
	if not timerHolder then return end
	local list = questieTracks() and {} or readTimers()
	if #list == 0 and timerSample then list[1] = { nil, 1600 } end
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

local function placeTimers()
	local map = A.MinimapEdge
	if map and not map:IsVisible() then map = nil end
	local o = A.Outset(8)   -- the edges of icon and bar line up with the map's
	local w = map and (map:GetWidth() or 0) * map:GetEffectiveScale() / UIParent:GetEffectiveScale() or 0
	timerHolder:SetSize(w > 80 and w - 2 * o or TIMER_W, TIMER_ICON)
	timerHolder:ClearAllPoints()
	local p = A.db.pos.timedquests
	if p then
		timerHolder:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	elseif map then
		timerHolder:SetPoint("TOPLEFT", map, "BOTTOMLEFT", o, A.Iron() and -12 or -6)
	else
		timerHolder:SetPoint("BOTTOMRIGHT", ObjectiveTrackerFrame or UIParent, "TOPRIGHT", 0, 12)
	end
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

local function styleSection(h)
	local text = h.Text or h.text
	if text then
		trackFont(text, A.FONT_BODY, "tr.sectionFont")
		text:SetShadowColor(0, 0, 0, 0.9)
		text:SetShadowOffset(1, -1)
		keepColor(text, A.C.amber)
		-- header labels in capitals
		local busy
		local function caps(fs, s)
			if busy or type(s) ~= "string" or s == "" then return end
			local up = s:upper()
			if up ~= s then busy = true; fs:SetText(up); busy = false end
		end
		hooksecurefunc(text, "SetText", caps)
		caps(text, text:GetText())

		local g = gem(h, 9)
		g:SetPoint("RIGHT", text, "LEFT", -4, 0)
		g:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	end

	local rule = h:CreateTexture(nil, "ARTWORK")
	rule:SetHeight(1)
	rule:SetPoint("BOTTOMLEFT", -INDENT, 1)
	rule:SetPoint("BOTTOMRIGHT", 2, 1)
	gradient(rule, "HORIZONTAL", A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.85, 0)
	tintButton(h.MinimizeButton, A.C.bronze)
end

local function styleHeader(h, big)
	if not h or h.ox then return end
	h.ox = true
	if h.Background then h.Background:SetAlpha(0) end
	if h.Shadow then h.Shadow:SetAlpha(0) end
	if big then styleTitle(h) else styleSection(h) end
end

local function backSection(m)
	if not m or m.oxBack then return end
	local bg = m:CreateTexture(nil, "BACKGROUND", nil, -8)
	if m.Header then
		bg:SetPoint("TOPLEFT", m.Header, "BOTTOMLEFT", -INDENT, 0)
	else
		bg:SetPoint("TOPLEFT", m, "TOPLEFT", -INDENT, 0)
	end
	bg:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", 6, -6)
	local u = A.C.umber
	gradient(bg, "HORIZONTAL", u[1], u[2], u[3], 0.82, 0.38)
	-- a thin bronze spine down the left edge
	local spine = m:CreateTexture(nil, "BACKGROUND", nil, -7)
	spine:SetWidth(1)
	spine:SetPoint("TOPLEFT", bg, "TOPLEFT")
	spine:SetPoint("BOTTOMLEFT", bg, "BOTTOMLEFT")
	gradient(spine, "VERTICAL", A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0, 0.6)
	m.oxBack, m.oxSpine = bg, spine
end

---------------------------------------------------------------------------
-- Quest blocks
---------------------------------------------------------------------------

local function conColor(level)
	if GetQuestDifficultyColor then
		local c = GetQuestDifficultyColor(level)
		if c then return c.r, c.g, c.b end
	end
	return A.C.amber[1], A.C.amber[2], A.C.amber[3]
end

local function titleColor(block, fs)
	local c = block:IsMouseOver() and TITLE_HI or TITLE
	block.oxColoring = true
	fs:SetTextColor(c[1], c[2], c[3])
	block.oxColoring = false
end

local badges = {}   -- every level gem made, for live resizing
local function sizeBadge(badge, bs)
	badge:SetSize(bs, bs)
	badge.face:SetSize(bs * 22 / 28, bs * 22 / 28)
end

local function styleBlock(block)
	local fs = block.HeaderText
	if not fs or block.ox then return end
	block.ox = true

	-- level gem, in the gutter left of the title
	-- a faceted diamond: difficulty-colored rim, dark face, number in the middle
	local badge = CreateFrame("Frame", nil, block)
	local bs = A.Tune("tr.badge")
	badge:SetSize(bs, bs)
	badge:SetPoint("CENTER", fs, "LEFT", -17, 0)
	local bd = badge:CreateTexture(nil, "BACKGROUND")
	bd:SetAllPoints()
	bd:SetTexture(GEM)
	local bf = badge:CreateTexture(nil, "BORDER")
	bf:SetPoint("CENTER")
	bf:SetSize(bs * 22 / 28, bs * 22 / 28)
	bf:SetTexture(GEM)
	bf:SetVertexColor(BADGE[1], BADGE[2], BADGE[3], 1)
	local num = badge:CreateFontString(nil, "OVERLAY")
	num:SetFont(A.FONT_BODY, A.FS(9), "")
	num:SetPoint("CENTER", 0, 0)
	num:SetShadowColor(0, 0, 0, 1); num:SetShadowOffset(1, -1)
	badge:Hide()
	block.oxBadge = badge
	badge.face = bf
	badges[#badges + 1] = badge

	trackFont(fs, A.FONT_BODY, "tr.titleFont")
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)

	local busy
	local function retitle(f, s)
		if busy or type(s) ~= "string" then return end
		-- the title may come wrapped in a color code (Questie colors titles by
		-- difficulty that way): "|cffff8040[11] Deaths in the Family|r"
		local plain = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		local lvl, rest = plain:match("^%s*%[(%d+[%+%a]?)%]%s*(.*)$")
		if lvl then
			local r, g, b = conColor(tonumber(lvl:match("%d+")))
			local hex = s:match("|c%x%x(%x%x%x%x%x%x)")
			if hex then
				r = tonumber(hex:sub(1, 2), 16) / 255
				g = tonumber(hex:sub(3, 4), 16) / 255
				b = tonumber(hex:sub(5, 6), 16) / 255
			end
			num:SetText(lvl)
			num:SetTextColor(r, g, b)
			bd:SetVertexColor(r * 0.85, g * 0.85, b * 0.85, 1)
			num:SetFont(A.FONT_BODY, A.FS(#lvl > 2 and 8 or 10), "")
			badge:Show()
			busy = true; f:SetText(rest); busy = false
		else
			badge:Hide()
		end
		titleColor(block, f)
	end
	hooksecurefunc(fs, "SetText", retitle)
	hooksecurefunc(fs, "SetTextColor", function(f)
		if not block.oxColoring then titleColor(block, f) end
	end)
	retitle(fs, fs:GetText())

	-- faint rule above each quest
	local rule = block:CreateTexture(nil, "BACKGROUND")
	rule:SetHeight(1)
	rule:SetPoint("BOTTOMLEFT", block, "TOPLEFT", 0, 4)
	rule:SetPoint("BOTTOMRIGHT", block, "TOPRIGHT", -20, 4)
	gradient(rule, "HORIZONTAL", A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.3, 0)
	block.oxRule = rule
end

local function remapObjective(fs, r, g, b)
	-- Blizzard's tracker colors are greys (normal / highlight / complete);
	-- anything tinted (failed red, etc.) is left alone
	if math.abs(r - g) > 0.02 or math.abs(g - b) > 0.02 then return end
	local c = r >= 0.95 and OBJ_HI or (r >= 0.7 and OBJ or OBJ_DONE)
	fs.oxColoring = true
	fs:SetTextColor(c[1], c[2], c[3])
	fs.oxColoring = false
end

local function styleLine(line)
	local fs = line.Text
	if not fs or line.ox then return end
	line.ox = true
	lineTexts[fs] = true

	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	hooksecurefunc(fs, "SetTextColor", function(f, r, g, b)
		if not f.oxColoring then remapObjective(f, r, g, b) end
	end)
	remapObjective(fs, fs:GetTextColor())

	-- counts in amber, green once done
	local busy
	local function recount(f, s)
		if busy or type(s) ~= "string" then return end
		if s:find("|c" .. COUNT, 1, true) or s:find("|c" .. COUNT_OK, 1, true) then return end
		-- a leading color code (if any) is kept for the rest of the line
		local cc, body = s:match("^(|c%x%x%x%x%x%x%x%x)(.*)$")
		body = body or s
		local pre, a, b, post = body:match("^([%s%-]*)(%d+)%s*/%s*(%d+)(.*)$")
		if not a then return end
		local col = tonumber(a) >= tonumber(b) and COUNT_OK or COUNT
		busy = true
		f:SetText(pre .. "|c" .. col .. a .. "/" .. b .. "|r" .. (cc or "") .. post)
		busy = false
	end
	hooksecurefunc(fs, "SetText", recount)
	recount(fs, fs:GetText())

	if line.Dash then
		line.Dash:SetAlpha(0)
		local d = gem(line, 7)
		d:SetPoint("CENTER", line.Dash, "LEFT", 1, 0)
		d:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.9)
		line.oxDot = d
	end
end

local function refreshLine(line)
	if line.oxDot then
		local s = line.Dash:GetText()
		line.oxDot:SetShown(line.Dash:IsShown() and s ~= nil and s:find("%S") ~= nil)
	end
end

-- Walk whatever Blizzard has laid out: blocks have HeaderText, lines have Text
-- plus a Dash or a check Icon.
local function walkBlocks(container, blocks)
	if not container then return end
	for _, child in ipairs({ container:GetChildren() }) do
		if child.HeaderText then
			styleBlock(child)
			if child:IsVisible() then blocks[#blocks + 1] = child end
			for _, line in ipairs({ child:GetChildren() }) do
				if line.Text and (line.Dash or line.Icon) then
					styleLine(line)
					refreshLine(line)
				end
			end
		end
	end
end

local function sectionFolded(m)
	if m.IsCollapsed then
		local ok, c = pcall(m.IsCollapsed, m)
		if ok and c then return true end
	end
	if m.isCollapsed or m.collapsed then return true end
	local cf = m.ContentsFrame
	return cf ~= nil and not cf:IsVisible()
end

-- A quest laid out before our fonts were on it can be a line too short, and the
-- next one runs into it. Lines and quests hang below each other, so making the
-- short one taller moves the rest down. Heights only: nothing of Blizzard's is
-- called or written, and the next layout sets its own again.
local function taller(f, h)
	if h <= f:GetHeight() + 1 or (InCombatLockdown() and f:IsProtected()) then return 0 end
	local more = h - f:GetHeight()
	f:SetHeight(h)
	return more
end
local function fitBlocks(m, blocks)
	local more = 0
	for _, b in ipairs(blocks) do
		local low = b.HeaderText:GetBottom()
		for _, line in ipairs({ b:GetChildren() }) do
			if line.Text and (line.Dash or line.Icon) and line:IsVisible() then
				taller(line, line.Text:GetStringHeight())
				local lb = line:GetBottom()
				if lb and (not low or lb < low) then low = lb end
			end
		end
		local top = b:GetTop()
		if top and low then more = more + taller(b, top - low) end
	end
	-- the section grows along, for the one below it
	if more > 0 then taller(m, m:GetHeight() + more) end
end

local function styleModule(m)
	local blocks = {}
	walkBlocks(m, blocks)
	walkBlocks(m.ContentsFrame, blocks)
	sizeLines()
	pcall(fitBlocks, m, blocks)
	-- no rule above the first quest: the header's rule is there
	local top, first = -math.huge, nil
	for _, b in ipairs(blocks) do
		b.oxRule:Show()
		local t = b:GetTop()
		if t and t > top then top, first = t, b end
	end
	if first then first.oxRule:Hide() end
	-- The wash ends under the lowest quest actually showing (a folded section
	-- can keep its old height); folded or empty sections get none at all.
	if m.oxBack then
		local low
		for _, b in ipairs(blocks) do
			local bt = b:GetBottom()
			if bt and (not low or bt < low) then low = bt end
		end
		local mt = m:GetTop()
		local any = low ~= nil and mt ~= nil and not sectionFolded(m)
		if any then
			m.oxBack:ClearAllPoints()
			if m.Header then
				m.oxBack:SetPoint("TOPLEFT", m.Header, "BOTTOMLEFT", -INDENT, 0)
			else
				m.oxBack:SetPoint("TOPLEFT", m, "TOPLEFT", -INDENT, 0)
			end
			m.oxBack:SetPoint("BOTTOMRIGHT", m, "TOPRIGHT", 6, (low - mt) - 6)
		end
		m.oxBack:SetShown(any)
		m.oxSpine:SetShown(any)
	end
end

local function styleAll()
	local tracker = ObjectiveTrackerFrame
	if not tracker then return end
	styleHeader(tracker.Header, true)
	for _, name in ipairs(SECTIONS) do
		local m = _G[name]
		if m then
			styleHeader(m.Header, false)
			backSection(m)
			styleModule(m)
		end
	end
	-- older layout
	local blocks = ObjectiveTrackerBlocksFrame
	if blocks then
		for _, key in ipairs({ "QuestHeader", "AchievementHeader", "ScenarioHeader", "CampaignQuestHeader" }) do
			styleHeader(blocks[key], false)
		end
		styleModule(blocks)
	end
end

-- Blizzard relayouts the tracker often; restyle once on the next frame.
local pending
local function queue()
	if pending then return end
	pending = true
	C_Timer.After(0, function()
		pending = false
		styleAll()
		applySoftFold()
		applyBackdrop()
		if A.TrackerFade then A.TrackerFade() end   -- folded or opened: fade the strip to match
	end)
end

local function hookUpdates()
	local function hook(obj, method)
		if obj and type(obj[method]) == "function" then hooksecurefunc(obj, method, queue) end
	end
	hook(ObjectiveTrackerFrame, "Update")
	hook(ObjectiveTrackerFrame, "SetCollapsed")
	local mh = ObjectiveTrackerFrame and ObjectiveTrackerFrame.Header
	if mh and mh.MinimizeButton then mh.MinimizeButton:HookScript("OnClick", queue) end
	for _, name in ipairs(SECTIONS) do
		local m = _G[name]
		hook(m, "LayoutContents")
		hook(m, "SetCollapsed")
		if m and m.Header and m.Header.MinimizeButton then
			m.Header.MinimizeButton:HookScript("OnClick", queue)
		end
		hook(m, "EndLayout")
	end
	if ObjectiveTracker_Update then hooksecurefunc("ObjectiveTracker_Update", queue) end
end

-- Folded or open survives /reload and relogs (per character); folded until
-- you open it. Blizzard opens it again on every login.
--
-- Clicking Blizzard's fold button (or SetCollapsed) from addon code taints the
-- tracker: its fold state becomes OxUI's, and its aura check then fails in
-- combat ("Auras cannot be accessed when secret while tainted by OxUI"). So the
-- login fold is only a look: the sections go transparent and ignore the mouse,
-- and a "+" of ours covers the fold button. Clicking it brings them back, and
-- from then on Blizzard's own button does the folding.
local muted = setmetatable({}, { __mode = "k" })   -- frame -> { click, motion } before we muted it
local alphas = {}                                  -- section -> alpha before we hid it
local plus

local function locked(f) return InCombatLockdown() and f:IsProtected() end

local function mute(f)
	if f:IsForbidden() then return end
	if not locked(f) then
		local click, motion = f:IsMouseClickEnabled(), f:IsMouseMotionEnabled()
		if click or motion then
			local was = muted[f]
			muted[f] = { click or (was and was[1]) or false, motion or (was and was[2]) or false }
			f:EnableMouse(false)
		end
	end
	for _, c in ipairs({ f:GetChildren() }) do mute(c) end
end

local function unmute()
	for f, was in pairs(muted) do
		if not locked(f) then
			f:SetMouseClickEnabled(was[1])
			f:SetMouseMotionEnabled(was[2])
			muted[f] = nil
		end
	end
end

local function hideSection(f)
	if not f then return end
	if not alphas[f] then alphas[f] = f:GetAlpha() end
	f:SetAlpha(0)
	mute(f)
end

-- Runs after every layout while folded: new quest lines need muting too.
function applySoftFold()
	if not softFolded then return end
	for _, name in ipairs(SECTIONS) do hideSection(_G[name]) end
	hideSection(ObjectiveTrackerBlocksFrame)
end

-- Blizzard's own backdrop (Edit Mode's tracker opacity): whatever opacity it
-- was last given while the tracker is open, nothing while it is folded. Edit
-- Mode sets it after we load, so it is followed rather than read once.
local backdrop, wantedAlpha, settingAlpha
function applyBackdrop()
	if not backdrop then return end
	settingAlpha = true
	backdrop:SetAlpha(A.TrackerCollapsed() and 0 or wantedAlpha)
	settingAlpha = false
end

local function followBackdrop()
	backdrop = ObjectiveTrackerFrame and ObjectiveTrackerFrame.NineSlice
	if not backdrop then return end
	wantedAlpha = backdrop:GetAlpha()
	hooksecurefunc(backdrop, "SetAlpha", function(_, a)
		if settingAlpha then return end
		wantedAlpha = a
		applyBackdrop()
	end)
end

local function softUnfold()
	if not softFolded then return end
	softFolded = false
	for f, a in pairs(alphas) do f:SetAlpha(a) end
	wipe(alphas)
	unmute()
	plus:Hide()
	ObjectiveTrackerFrame.Header.MinimizeButton:SetAlpha(1)
	A.char.trackerOpen = true
	queue()
end

local function makePlus(h, btn)
	plus = CreateFrame("Button", nil, h)
	plus:SetAllPoints(btn)
	plus:SetFrameLevel(btn:GetFrameLevel() + 5)
	local c = A.C.ink
	for _, wh in ipairs({ { 10, 2 }, { 2, 10 } }) do
		local t = plus:CreateTexture(nil, "ARTWORK")
		t:SetSize(wh[1], wh[2])
		t:SetPoint("CENTER")
		t:SetColorTexture(c[1], c[2], c[3], 1)
	end
	plus:SetScript("OnClick", softUnfold)
	local function fade() if A.TrackerFade then A.TrackerFade() end end
	plus:SetScript("OnEnter", fade)
	plus:SetScript("OnLeave", function() C_Timer.After(0.05, fade) end)
end

local function restoreFold()
	local t = ObjectiveTrackerFrame
	local h = t and t.Header
	local btn = h and h.MinimizeButton
	if not btn then return end
	btn:HookScript("OnClick", function()
		C_Timer.After(0, function() A.char.trackerOpen = not A.TrackerCollapsed() end)
	end)
	if A.char.trackerOpen or A.TrackerCollapsed() then return end
	makePlus(h, btn)
	btn:SetAlpha(0)
	softFolded = true
	applySoftFold()
	applyBackdrop()
end

---------------------------------------------------------------------------
-- Preview: a made-up quest list beside the settings window. Frames shaped like
-- Blizzard's (Header, HeaderText, Text, Dash), styled by the functions above.
---------------------------------------------------------------------------
local PREVIEW_W = 235
-- level: compared to yours, for the difficulty colors
local SAMPLES = {
	{ "Deaths in the Family", 0, { "3/8 Rot Hide Graverobber slain", "8/8 Embalming Ichor" } },
	{ "The Weaver", 3, { "0/1 Head of Archmage Ataeric" } },
	{ "Wild Hearts", -4, { "Bring the hearts to Apothecary Renferrel" } },
}
local function sampleText(parent, width)
	local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fs:SetJustifyH("LEFT")
	if width then fs:SetWidth(width) end
	return fs
end

preview = A.SidePreview(function(board)
	local all = CreateFrame("Frame", nil, board)
	all:SetWidth(PREVIEW_W)
	board.all = all

	local title = CreateFrame("Frame", nil, all)
	title:SetSize(PREVIEW_W, 26)
	title:SetPoint("TOPLEFT")
	title.Text = sampleText(title)
	title.Text:SetText(TRACKER_ALL_OBJECTIVES or "All Objectives")
	styleTitle(title, true)

	local m = CreateFrame("Frame", nil, all)
	m:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
	m:SetWidth(PREVIEW_W)
	m.Header = CreateFrame("Frame", nil, m)
	m.Header:SetSize(PREVIEW_W, 26)
	m.Header:SetPoint("TOPLEFT")
	m.Header.Text = sampleText(m.Header)
	m.Header.Text:SetPoint("LEFT", 4, 0)
	m.Header.Text:SetText(TRACKER_HEADER_QUESTS or "Quests")
	styleHeader(m.Header, false)
	backSection(m)
	all.section = m

	all.blocks = {}
	for i, q in ipairs(SAMPLES) do
		local b = CreateFrame("Frame", nil, m)
		b:SetWidth(PREVIEW_W - 20)
		b.HeaderText = sampleText(b, PREVIEW_W - 30)
		b.HeaderText:SetPoint("TOPLEFT")
		styleBlock(b)
		b.oxRule:SetShown(i > 1)
		b.lines = {}
		for j, s in ipairs(q[3]) do
			local l = CreateFrame("Frame", nil, b)
			l:SetWidth(PREVIEW_W - 20)
			l.Dash = sampleText(l)
			l.Dash:SetPoint("TOPLEFT", 0, 0)
			l.Dash:SetText("- ")
			l.Text = sampleText(l, PREVIEW_W - 40)
			l.Text:SetPoint("TOPLEFT", 10, 0)
			if ObjectiveTrackerLineFont then l.Text:SetFontObject(ObjectiveTrackerLineFont) end
			l.Text:SetText(s)
			styleLine(l)
			-- Blizzard's greys: to do, done
			local have, need = s:match("^(%d+)/(%d+)")
			local grey = have and have == need and 0.6 or 0.8
			l.Text:SetTextColor(grey, grey, grey)
			b.lines[j] = l
		end
		all.blocks[i] = b
	end
end, function(board)
	sizeLines()
	local all = board.all
	local real = ObjectiveTrackerFrame or UIParent
	all:SetScale(real:GetEffectiveScale() / board:GetEffectiveScale())
	local mine = UnitLevel("player")
	local y = 36   -- below the section header
	for i, b in ipairs(all.blocks) do
		local q = SAMPLES[i]
		b.HeaderText:SetText("[" .. math.max(1, mine + q[2]) .. "] " .. q[1])
		local h = b.HeaderText:GetStringHeight() + 4
		for _, l in ipairs(b.lines) do
			local lh = l.Text:GetStringHeight()
			l:SetHeight(lh)
			l:ClearAllPoints()
			l:SetPoint("TOPLEFT", 0, -h)
			h = h + lh + 4
		end
		b:SetHeight(h)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", all.section, "TOPLEFT", 20, -y)
		y = y + h + 10
	end
	all.section:SetHeight(y - 10)
	all:SetHeight(26 + 6 + y - 10)
	all:ClearAllPoints()
	all:SetPoint("LEFT", board, "LEFT", INDENT + 8, 0)
end)
A.PreviewTracker = preview.toggle

-- quests may need more room at the new size
local function refreshText()
	refreshFonts()
	if A.db.modules.tracker ~= false then queue() end
end

local P = "Quest tracker"
A.Tunable(P, "tr.headFont",    "Header text size", 13, 9, 20, 1, { live = refreshFonts })
A.Tunable(P, "tr.sectionFont", "Section text size", 12, 8, 18, 1, { live = refreshFonts })
A.Tunable(P, "tr.titleFont",   "Quest title text size", 12, 8, 18, 1, { live = refreshText })
A.Tunable(P, "tr.objFont",     "Objective text size", 12, 8, 20, 1, { live = refreshText })
A.Tunable(P, "tr.badge",       "Level gem size", 28, 18, 40, 1, { fmt = A.PX, live = function(v)
	for _, b in ipairs(badges) do sizeBadge(b, v) end
end })

A.Module("tracker", function()
	themeColors()
	sizeLines()   -- before the first layout
	hookUpdates()
	followBackdrop()
	restoreFold()
	-- moved in move mode: our spot wins over Edit Mode's; reset hands it back
	local t = ObjectiveTrackerFrame
	A.PinMover("tracker", "Quest tracker", t, {
		-- the handle covers the header strip; the list below can be tall even when folded
		cover = function() return t.Header or t end,
	})
	buildTimers()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("QUEST_LOG_UPDATE")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, e)
		if e == "PLAYER_REGEN_ENABLED" then
			-- opened in combat: protected bits get their mouse back now
			if not softFolded then unmute() return end
		end
		queue()
		if e == "PLAYER_ENTERING_WORLD" then C_Timer.After(2, queue) end
	end)
end)
