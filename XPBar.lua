-- OxUI XP Bar: Blizzard's status tracking bars are replaced by one jeweled
-- bar centered under the main action bar.
--   * experience in steel blue inside a forged casing, rested XP as a paler run ahead of it
--   * tick marks every 10%, fill glides instead of jumping
--   * hover: a tooltip with level, numbers, percent, to go, rested, reputation,
--     and this session: experience gained, per hour, time to the next level
--   * while leveling, a watched reputation ("Show as Experience Bar") runs as a
--     strip in the bottom half of the same trough, in its standing's color
--   * at max level (or XP off) it shows the watched reputation instead

local _, A = ...

local H        = 12
local XP_COLOR = A.C.steel
local RESTED   = { 0.58, 0.74, 0.88, 0.45 }   -- pale steel run ahead of the fill

local REP_H    = 6                          -- rep strip height while leveling: half the trough

local bar, fill, rested, repFill
local target, shown = 0, 0

local function fmt(n)
	return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

local function maxLevel()
	local max = GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion()
		or (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
	return UnitLevel("player") >= max or (IsXPUserDisabled and IsXPUserDisabled())
end

local info = {}   -- what the tooltip shows, filled by update()

-- This session: from login to logout, kept over a /reload (OxUICharDB.xpSession).
local session
local function startSession(login)
	local s = A.char.xpSession
	if login or type(s) ~= "table" then
		s = { start = time(), gained = 0, levels = 0 }
		A.char.xpSession = s
	end
	session = s
end

local function sample()
	local cur, max = UnitXP("player"), UnitXPMax("player")
	if not session or max <= 0 then return end
	local was, wasMax = session.cur, session.max
	if was and (cur < was or max ~= wasMax) then   -- a new level: the rest of the old one, and this one so far
		session.gained = session.gained + math.max(0, wasMax - was) + cur
		session.levels = session.levels + 1
	elseif was then
		session.gained = session.gained + cur - was
	end
	session.cur, session.max = cur, max
end

-- a moment later: at a new level the numbers don't all change at once
local waiting
local function track()
	if waiting then return end
	waiting = true
	C_Timer.After(0.5, function() waiting = nil; sample() end)
end

local function span(sec)
	local m = math.floor(sec / 60 + 0.5)
	if m < 1 then return "under 1m" end
	if m < 60 then return m .. "m" end
	return format("%dh %02dm", math.floor(m / 60), m % 60)
end

-- Watched faction: name, standing label, value and span within the standing, color.
local function watched()
	local data = C_Reputation and C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
	if not data or not data.name or data.name == "" then return end
	local lo, hi, v = data.currentReactionThreshold or 0, data.nextReactionThreshold or 1, data.currentStanding or 0
	local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[data.reaction] or { r = 0.4, g = 0.7, b = 0.3 }
	local standing = _G["FACTION_STANDING_LABEL" .. (data.reaction or 4)] or ""
	return data.name, standing, v - lo, math.max(1, hi - lo), c
end

-- XP fills the whole trough, or leaves the bottom strip to the reputation.
local function layout(b, withRep)
	for _, f in ipairs({ b.fill, b.rested }) do
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT")
		f:SetPoint("TOPRIGHT")
		f:SetPoint("BOTTOM", b, "BOTTOM", 0, withRep and REP_H or 0)
	end
	b.repFill:SetShown(withRep)
	b.repLine:SetShown(withRep)
end

local function update()
	if not maxLevel() then
		local cur, max = UnitXP("player"), UnitXPMax("player")
		local rest = GetXPExhaustion() or 0
		track()
		if max <= 0 then max = 1 end
		fill:SetStatusBarColor(XP_COLOR[1], XP_COLOR[2], XP_COLOR[3])
		fill:SetMinMaxValues(0, max)
		rested:SetMinMaxValues(0, max)
		rested:SetValue(math.min(cur + rest, max))
		rested:SetShown(rest > 0)
		target = cur
		info = { xp = { level = UnitLevel("player"), cur = cur, max = max, rest = rest } }
		local rname, standing, rv, rspan, c = watched()
		layout(bar, rname ~= nil)
		if rname then
			repFill:SetStatusBarColor(c.r, c.g, c.b)
			repFill:SetMinMaxValues(0, rspan)
			repFill:SetValue(rv)
			info.rep = { name = rname, standing = standing, cur = rv, max = rspan, c = c }
		end
		bar:Show()
		return
	end

	local rname, standing, rv, rspan, c = watched()
	if not rname then bar:Hide() return end
	layout(bar, false)
	fill:SetStatusBarColor(c.r, c.g, c.b)
	fill:SetMinMaxValues(0, rspan)
	rested:Hide()
	target = rv
	info = { rep = { name = rname, standing = standing, cur = rv, max = rspan, c = c } }
	bar:Show()
end

-- Line the bar up under the main action bar, whatever Edit Mode did with it.
local function place()
	if InCombatLockdown() then return end
	local main = MainActionBar or MainMenuBar
	local ui = UIParent:GetEffectiveScale()
	bar:ClearAllPoints()
	if main and main:GetCenter() then
		local s = main:GetEffectiveScale() / ui
		local cx = main:GetCenter() * s
		local w = main:GetWidth() * s
		bar:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cx, 14)
		bar:SetWidth(math.max(200, w - 8))
		local p = A.db.pos.xpbar   -- dragged in move mode: keep the width, move the bar
		if p then bar:ClearAllPoints(); bar:SetPoint(p[1], UIParent, p[3], p[4], p[5]) end
	else
		bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 14)
		bar:SetWidth(520)
	end
end

function A.PlaceXPBar() if bar then place() end end
-- How far up from the screen's bottom the bar reaches, casing included; nil when it
-- is off or was moved elsewhere.
function A.XPBarTop()
	if not bar or A.db.pos.xpbar then return end
	return math.ceil(14 + H + (A.Iron() and H * 10 / 12 or 4))
end

-- one bar's art; the preview draws its samples with it too
local function make(name, parent)
	local bar = CreateFrame("Frame", name, parent)
	bar:SetHeight(H)

	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)

	local rested = CreateFrame("StatusBar", nil, bar)
	rested:SetAllPoints()
	rested:SetStatusBarTexture(A.BAR)
	rested:SetStatusBarColor(RESTED[1], RESTED[2], RESTED[3], RESTED[4])

	local fill = CreateFrame("StatusBar", nil, bar)
	fill:SetAllPoints()
	fill:SetStatusBarTexture(A.BAR)
	fill:SetFrameLevel(rested:GetFrameLevel() + 1)

	-- reputation strip along the bottom, with a dark seam above it
	local repFill = CreateFrame("StatusBar", nil, bar)
	repFill:SetPoint("BOTTOMLEFT")
	repFill:SetPoint("BOTTOMRIGHT")
	repFill:SetHeight(REP_H)
	repFill:SetStatusBarTexture(A.BAR)
	repFill:SetFrameLevel(fill:GetFrameLevel())
	local repLine = repFill:CreateTexture(nil, "OVERLAY")
	repLine:SetHeight(1)
	repLine:SetPoint("LEFT", repFill, "TOPLEFT")      -- straddles the boundary
	repLine:SetPoint("RIGHT", repFill, "TOPRIGHT")
	repLine:SetColorTexture(0.08, 0.06, 0.04, 1)
	repFill:Hide()
	repLine:Hide()

	-- tick marks every 10%
	local ticks = CreateFrame("Frame", nil, bar)
	ticks:SetAllPoints()
	ticks:SetFrameLevel(fill:GetFrameLevel() + 1)
	for i = 1, 9 do
		local t = ticks:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(0.20, 0.12, 0.05, 0.55)
		t:SetWidth(1)
		ticks:HookScript("OnSizeChanged", function(_, w)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", bar, "TOPLEFT", w * i / 10, 0)
			t:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", w * i / 10, 0)
		end)
	end

	local edge
	if A.Iron() then
		edge = A.BarCase(bar, nil, H)
	else
		edge = A.Wrap(bar, bar, 12)
	end
	edge:SetFrameLevel(ticks:GetFrameLevel() + 2)
	bar.oxEdge = edge
	bar.fill, bar.rested, bar.repFill, bar.repLine = fill, rested, repFill, repLine
	return bar
end

local function build()
	bar = make("OxUIXPBar", UIParent)
	bar:SetFrameStrata("LOW")
	fill, rested, repFill = bar.fill, bar.rested, bar.repFill

	bar:EnableMouse(true)
	bar:SetScript("OnEnter", function(self)
		local tt = GameTooltip
		tt:SetOwner(self, "ANCHOR_TOP", 0, 6)
		local acc, dim = A.C.amber, { 0.70, 0.70, 0.70 }
		local function pct(a, b) return format("%d%%", math.floor(a / b * 100)) end
		local x = info.xp
		if x then
			tt:AddDoubleLine("Experience", "Level " .. x.level, acc[1], acc[2], acc[3], 1, 1, 1)
			tt:AddDoubleLine(fmt(x.cur) .. " / " .. fmt(x.max), pct(x.cur, x.max), 1, 1, 1, 1, 1, 1)
			tt:AddDoubleLine("To level", fmt(x.max - x.cur), dim[1], dim[2], dim[3], 1, 1, 1)
			if x.rest > 0 then
				tt:AddDoubleLine("Rested", fmt(x.rest) .. "  (" .. pct(x.rest, x.max) .. ")",
					dim[1], dim[2], dim[3], RESTED[1], RESTED[2], RESTED[3])
			end
			if session then
				local played = math.max(0, time() - session.start)
				local function row(label, value) tt:AddDoubleLine(label, value, dim[1], dim[2], dim[3], 1, 1, 1) end
				tt:AddLine(" ")
				tt:AddDoubleLine("This session", span(played), acc[1], acc[2], acc[3], 1, 1, 1)
				row("Gained", fmt(session.gained))
				if session.levels > 0 then row("Levels", "+" .. session.levels) end
				if session.gained > 0 and played >= 60 then   -- before a minute the rate means nothing
					local rate = session.gained / played
					row("Per hour", fmt(math.floor(rate * 3600 + 0.5)))
					row("Next level in", span((x.max - x.cur) / rate))
				end
			end
		end
		local r = info.rep
		if r then
			if x then tt:AddLine(" ") end
			tt:AddDoubleLine(r.name, r.standing, acc[1], acc[2], acc[3], r.c.r, r.c.g, r.c.b)
			tt:AddDoubleLine(fmt(r.cur) .. " / " .. fmt(r.max), pct(r.cur, r.max), 1, 1, 1, 1, 1, 1)
			tt:AddDoubleLine("To next standing", fmt(r.max - r.cur), dim[1], dim[2], dim[3], 1, 1, 1)
		end
		tt:Show()
	end)
	bar:SetScript("OnLeave", GameTooltip_Hide)

	-- glide toward the real value
	bar:SetScript("OnUpdate", function(_, el)
		if shown ~= target then
			local d = target - shown
			if math.abs(d) < 1 or d < 0 then shown = target else shown = shown + d * math.min(1, el * 6) end
			fill:SetValue(shown)
		end
	end)
end

-- heights apply at once: the bar, the reputation strip and the iron casing
local function size(b)
	b:SetHeight(H)
	b.repFill:SetHeight(REP_H)
	if b.oxEdge.SetBarHeight then b.oxEdge.SetBarHeight(H) end
end

---------------------------------------------------------------------------
-- Preview: the bar's three states beside the settings window
---------------------------------------------------------------------------
local SAMPLES = {   -- xp, rested up to, reputation (parts of the bar), its standing
	{ "Leveling, with rested experience", xp = 0.42, rest = 0.7 },
	{ "Leveling, with a watched reputation", xp = 0.42, rest = 0.7, rep = 0.6, standing = 6 },
	{ "At the highest level: reputation only", rep = 0.6, standing = 6 },
}
local preview = A.SidePreview(function(board)
	board.bars = {}
	for i, d in ipairs(SAMPLES) do
		local b = make(nil, board)
		b:SetWidth(320)
		for _, f in ipairs({ b.fill, b.rested, b.repFill }) do f:SetMinMaxValues(0, 1) end
		b.label = b:CreateFontString(nil, "OVERLAY")
		b.label:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
		b.label:SetPoint("BOTTOM", b, "TOP", 0, 12)
		b.label:SetText(d[1])
		b.label:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		board.bars[i] = b
	end
end, function(board)
	local k = UIParent:GetEffectiveScale() / board:GetEffectiveScale()
	for i, d in ipairs(SAMPLES) do
		local b = board.bars[i]
		size(b)
		b:SetScale(k)
		b:ClearAllPoints()
		b:SetPoint("LEFT", board, "LEFT", 30, ((#SAMPLES + 1) / 2 - i) * (H + 56))   -- 30: the casing's tip
		local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[d.standing] or { r = 0.4, g = 0.7, b = 0.3 }
		layout(b, d.xp ~= nil and d.rep ~= nil)
		b.rested:SetShown(d.rest ~= nil)
		b.rested:SetValue(d.rest or 0)
		b.fill:SetValue(d.xp or d.rep)
		if d.xp then b.fill:SetStatusBarColor(XP_COLOR[1], XP_COLOR[2], XP_COLOR[3])
		else b.fill:SetStatusBarColor(c.r, c.g, c.b) end
		b.repFill:SetValue(d.rep or 0)
		b.repFill:SetStatusBarColor(c.r, c.g, c.b)
	end
end)
A.PreviewXPBar = preview.toggle

local function resize()
	H, REP_H = A.Tune("xp.h"), A.Tune("xp.repH")
	preview.refresh()
	if not bar then return end
	size(bar)
	update()
	place()
end
A.Tunable("XP bar", "xp.h", "Height", 12, 6, 30, 1, { fmt = A.PX, live = resize })
A.Tunable("XP bar", "xp.repH", "Reputation strip height (while leveling)", 6, 2, 15, 1, { fmt = A.PX, live = resize })

A.Module("xpbar", function()
	H, REP_H = A.Tune("xp.h"), A.Tune("xp.repH")
	-- Blizzard's XP / reputation bars: hidden where they are, not re-parented.
	-- Their code calls back into its parents (Edit Mode, the manager), and moved
	-- under our hidden frame those calls hit nothing ("attempt to call a nil value").
	for _, f in ipairs({ StatusTrackingBarManager, MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
		if f then
			f:Hide()
			f:SetAlpha(0)
			if f.EnableMouse then f:EnableMouse(false) end
			if not f.oxKeepHidden then
				f.oxKeepHidden = true
				hooksecurefunc(f, "Show", function(self) self:Hide() end)
			end
		end
	end
	build()
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP",
	                     "UPDATE_FACTION", "DISABLE_XP_GAIN", "ENABLE_XP_GAIN", "EDIT_MODE_LAYOUTS_UPDATED",
	                     "PLAYER_REGEN_ENABLED" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, e, login)
		if e == "PLAYER_ENTERING_WORLD" and (login or not session) then startSession(login) end
		if e == "PLAYER_ENTERING_WORLD" or e == "EDIT_MODE_LAYOUTS_UPDATED" or e == "PLAYER_REGEN_ENABLED" then
			place()
			C_Timer.After(1, place)
		end
		update()
		if e == "PLAYER_ENTERING_WORLD" then shown = target; fill:SetValue(shown) end
	end)
	-- ticking "Show as Experience Bar" may not fire UPDATE_FACTION everywhere
	local function later() C_Timer.After(0.1, update) end
	if C_Reputation then
		for _, m in ipairs({ "SetWatchedFactionByIndex", "SetWatchedFactionByID", "SetWatchedFaction" }) do
			if C_Reputation[m] then hooksecurefunc(C_Reputation, m, later) end
		end
	end
	if SetWatchedFactionIndex then hooksecurefunc("SetWatchedFactionIndex", later) end
	place()
	update()
	A.RegisterMover({ key = "xpbar", label = "Experience bar", target = bar, place = place })
end)
