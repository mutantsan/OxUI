-- OxUI Nameplates: enemy nameplates in the OxUI look. Blizzard keeps the plates
-- themselves (placement, stacking, clicking, range); on every plate of a unit you
-- can attack, OxUI hides Blizzard's drawing and shows its own:
--   * health bar in the reaction color (class color for enemy players), grey when
--     someone else tapped it, a thin frame that turns amber on your target and red
--     when the mob is after you
--   * name, level in its difficulty color (skull for bosses), elite/rare mark
--   * cast bar with icon and spell name (grey with a shield when it can't be
--     interrupted); red for a moment when someone interrupts it, with their name
--   * your own debuffs on it, with their timers
--   * your combo points on your target (rogue, cat form), under the health bar
--   * threat, in a group or with a pet out: a glow around the health bar, yellow to
--     red, before you pull the mob (or, as the tank, before you lose it), and your
--     threat in percent beside it
--   * raid marker; plates other than your target fade a little
-- Friendly units get just their name (and an NPC's title), or a full plate, or
-- Blizzard's own, as set. With Plater loaded this part stays out of the way.

local _, A = ...

local CAST_H, AURA = 8, 22
local MAX_AURAS = 8   -- built; the setting shows up to this many
local function S() return A.db.np end

local function secret(v) return issecretvalue and issecretvalue(v) end
local function readable(v) return v ~= nil and not secret(v) end
local function flag(fn, ...)
	local ok, v = pcall(fn, ...)
	if ok and readable(v) then return v end
end

local plates = {}   -- unit token -> our frame (only while it shows a unit)

-- The time left on a debuff: small and in the top left corner, so the icon stays readable.
-- One font for all of them: a new size reaches the icons already made, also in combat.
local timeFont, timeSize
local function sizeTime()
	local size = A.FS(A.Tune("np.auraTime"))
	if size == timeSize then return end
	timeSize = size
	timeFont = timeFont or CreateFont("OxUIPlateTimeFont")
	timeFont:SetFont(A.FONT_BODY, size, "OUTLINE")
	timeFont:SetTextColor(1, 1, 1)
end
local function skinTime(icon, cd)
	sizeTime()
	pcall(cd.SetCountdownFont, cd, "OxUIPlateTimeFont")
	local ok, time = pcall(cd.GetCountdownFontString, cd)
	if ok and time then
		time:ClearAllPoints()
		time:SetPoint("TOPLEFT", icon, "TOPLEFT", 1, -1)
	end
end

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------
local function healthColor(unit)
	if S().classColors and flag(UnitIsPlayer, unit) then
		local _, class = UnitClass(unit)
		if readable(class) then
			local r, g, b = A.ClassColor(class)
			if r then return r, g, b end
		end
	end
	if flag(UnitIsTapDenied, unit) then return A.C.tapped[1], A.C.tapped[2], A.C.tapped[3] end
	local r = flag(UnitReaction, unit, "player")
	local c = (not r or r <= 3) and A.C.hostile or r == 4 and A.C.neutral or A.C.friendly
	return c[1], c[2], c[3]
end

local CLASSIFICATION = { elite = "+", rareelite = "R+", rare = "R", worldboss = "" }

---------------------------------------------------------------------------
-- Building one plate's frame (once per Blizzard plate; plates are reused)
---------------------------------------------------------------------------
local function build(plate)
	local f = CreateFrame("Frame", nil, plate)
	f:SetSize(S().width, S().height)
	f:SetPoint("CENTER", plate, "CENTER", 0, 0)
	f:SetFrameLevel(plate:GetFrameLevel() + 5)
	f:EnableMouse(false)

	local hp = CreateFrame("StatusBar", nil, f)
	hp:SetAllPoints()
	A.BarFill(hp, "health")   -- the texture of the unit frames, the color by reaction
	hp:SetMinMaxValues(0, 1)
	local bg = hp:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.trough[1], A.C.trough[2], A.C.trough[3], 0.9)
	f.hp = hp

	f.edge = A.Frame(hp, 8, true)
	f.edge:SetPoint("TOPLEFT", -1, 1)
	f.edge:SetPoint("BOTTOMRIGHT", 1, -1)
	f.edge:SetFrameLevel(hp:GetFrameLevel() + 2)

	-- threat: a band just outside the frame line, and the percent right of the bar
	local band = {}
	for i = 1, 4 do band[i] = hp:CreateTexture(nil, "BACKGROUND", nil, -8) end
	band[1]:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", -3, 1); band[1]:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", 3, 1)
	band[2]:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", -3, -1); band[2]:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 3, -1)
	band[3]:SetPoint("TOPRIGHT", hp, "TOPLEFT", -1, 1); band[3]:SetPoint("BOTTOMRIGHT", hp, "BOTTOMLEFT", -1, -1)
	band[4]:SetPoint("TOPLEFT", hp, "TOPRIGHT", 1, 1); band[4]:SetPoint("BOTTOMLEFT", hp, "BOTTOMRIGHT", 1, -1)
	for i, t in ipairs(band) do
		if i <= 2 then t:SetHeight(2) else t:SetWidth(2) end
		t:SetColorTexture(1, 1, 1, 1)
		t:Hide()
	end
	f.band = band
	f.threat = hp:CreateFontString(nil, "OVERLAY")
	f.threat:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	f.threat:SetPoint("LEFT", hp, "RIGHT", 6, 0)

	f.pct = hp:CreateFontString(nil, "OVERLAY")
	f.pct:SetFont(A.FONT_BODY, A.FS(8), "OUTLINE")
	f.pct:SetPoint("RIGHT", hp, "RIGHT", -2, 0)
	f.pct:SetTextColor(1, 1, 1)
	f.pct:SetParent(f.edge)   -- above the frame line

	f.name = f:CreateFontString(nil, "OVERLAY")
	A.SetNameFont(f.name, A.FONT_BODY, A.FS(10), "OUTLINE")
	f.name:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", 0, 3)
	f.name:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", -24, 3)
	f.name:SetJustifyH("LEFT")
	f.name:SetWordWrap(false)

	-- "Paladin Trainer" under a friendly NPC's name (name-only plates)
	f.title = f:CreateFontString(nil, "OVERLAY")
	A.SetNameFont(f.title, A.FONT_BODY, A.FS(10), "OUTLINE")
	f.title:SetPoint("TOP", f.name, "BOTTOM", 0, -1)
	f.title:SetWordWrap(false)
	f.title:Hide()

	f.level = f:CreateFontString(nil, "OVERLAY")
	f.level:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	f.level:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", 0, 3)
	f.level:SetJustifyH("RIGHT")

	f.skull = f:CreateTexture(nil, "OVERLAY")
	f.skull:SetSize(12, 12)
	f.skull:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", 0, 2)
	f.skull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
	f.skull:Hide()

	f.raid = f:CreateTexture(nil, "OVERLAY")
	f.raid:SetSize(18, 18)
	f.raid:SetPoint("RIGHT", hp, "LEFT", -6, 0)
	f.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	f.raid:Hide()

	-- cast bar under the health bar
	local cb = CreateFrame("StatusBar", nil, f)
	cb:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", CAST_H + 3, -4)
	cb:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 0, -4)
	cb:SetHeight(CAST_H)
	A.BarFill(cb, "cast")
	cb:SetMinMaxValues(0, 1)
	local cbg = cb:CreateTexture(nil, "BACKGROUND")
	cbg:SetAllPoints()
	cbg:SetColorTexture(A.C.trough[1], A.C.trough[2], A.C.trough[3], 0.9)
	local cedge = A.Frame(cb, 8, true)
	cedge:SetPoint("TOPLEFT", -1, 1)
	cedge:SetPoint("BOTTOMRIGHT", 1, -1)
	cb.icon = cb:CreateTexture(nil, "ARTWORK")
	cb.icon:SetSize(CAST_H + 2, CAST_H + 2)
	cb.icon:SetPoint("RIGHT", cb, "LEFT", -2, 0)
	cb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	cb.text = cb:CreateFontString(nil, "OVERLAY")
	cb.text:SetFont(A.FONT_BODY, A.FS(8), "OUTLINE")
	cb.text:SetPoint("LEFT", 2, 0)
	cb.text:SetPoint("RIGHT", -2, 0)
	cb.text:SetJustifyH("LEFT")
	cb.text:SetWordWrap(false)
	cb.text:SetParent(cedge)
	cb:Hide()
	A.CastExtras(cb, 8)
	f.cast = cb
	f.sizedCast = CAST_H

	-- your debuffs above the name
	f.auras = {}
	for i = 1, MAX_AURAS do
		local a = CreateFrame("Frame", nil, f)
		a:SetSize(AURA, AURA * 0.8)
		a:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", (i - 1) * (AURA + 3), 17)
		a.icon = a:CreateTexture(nil, "ARTWORK")
		a.icon:SetAllPoints()
		a.icon:SetTexCoord(0.08, 0.92, 0.2, 0.8)
		local e = A.Frame(a, 8, true)
		e:SetPoint("TOPLEFT", -1, 1)
		e:SetPoint("BOTTOMRIGHT", 1, -1)
		a.cd = CreateFrame("Cooldown", nil, a, "CooldownFrameTemplate")
		a.cd:SetAllPoints()
		a.cd:SetDrawEdge(false)
		a.cd:SetReverse(true)
		if a.cd.SetHideCountdownNumbers then a.cd:SetHideCountdownNumbers(false) end
		skinTime(a, a.cd)
		a.count = e:CreateFontString(nil, "OVERLAY")
		a.count:SetFont(A.FONT_BODY, A.FS(8), "OUTLINE")
		a.count:SetPoint("BOTTOMRIGHT", 1, -1)
		a:Hide()
		f.auras[i] = a
	end

	-- the same row, filled by the client itself: works in combat, where reading
	-- auras is refused (the icons above stay as the fallback)
	local row = A.AuraContainer(f, { filter = "HARMFUL|PLAYER", w = AURA, h = math.floor(AURA * 0.8),
		max = math.max(1, math.min(S().auras or 5, MAX_AURAS)), onButton = skinTime })
	if row then
		row:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", 0, 17)
		f.auraRow = row
		f.sizedAura = AURA * 100 + math.max(1, math.min(S().auras or 5, MAX_AURAS))
	end

	f:Hide()
	return f
end

---------------------------------------------------------------------------
-- Updates
---------------------------------------------------------------------------
local function updateHealth(f)
	local u = f.unit
	pcall(f.hp.SetMinMaxValues, f.hp, 0, UnitHealthMax(u))
	pcall(f.hp.SetValue, f.hp, UnitHealth(u))
	f.hp:SetStatusBarColor(healthColor(u))
	local cur, max = UnitHealth(u), UnitHealthMax(u)
	local mode = S().healthText
	if mode == "none" then f.pct:SetText("") return end
	if readable(cur) and readable(max) then
		if max <= 0 or cur >= max then f.pct:SetText("") return end
		local pct = math.floor(cur / max * 100 + 0.5)
		local val = AbbreviateNumbers and AbbreviateNumbers(cur) or tostring(cur)
		if mode == "value" then f.pct:SetText(val)
		elseif mode == "both" then f.pct:SetFormattedText("%s · %d%%", val, pct)
		else f.pct:SetFormattedText("%d%%", pct) end
	else
		-- hidden values: the client may still format them for us
		local curve = CurveConstants and CurveConstants.ScaleTo100
		local okP, p = pcall(UnitHealthPercent or error, u, true, curve)
		local okV, val = pcall(function() return AbbreviateNumbers(cur) end)
		if not okV then okV, val = pcall(function() return BreakUpLargeNumbers(cur) end) end
		local done
		if mode == "both" and okV and okP then
			done = pcall(f.pct.SetFormattedText, f.pct, "%s · %.0f%%", val, p)
		end
		if not done and mode == "value" and okV then
			done = pcall(f.pct.SetFormattedText, f.pct, "%s", val)
		end
		if not done and okP then done = pcall(f.pct.SetFormattedText, f.pct, "%.0f%%", p) end
		if not done then f.pct:SetText("") end
	end
end

-- A unit's name for the plate. Forever players have two names; UnitName's
-- second value carries the last one (np.fullNames shows it).
local function plateName(u)
	local first, last = UnitName(u)
	if S().fullNames ~= false and readable(last) and last ~= "" and flag(UnitIsPlayer, u) then
		local ok, full = pcall(function() return first .. " " .. last end)
		if ok then return full end
	end
	return first
end

local function updateName(f)
	local u = f.unit
	pcall(f.name.SetText, f.name, plateName(u))
	f.name:SetTextColor(0.92, 0.9, 0.85)
	local lvl = flag(UnitLevel, u)
	local cls = flag(UnitClassification, u)
	if not S().level then f.level:SetText(""); f.skull:Hide() return end
	if lvl == -1 or cls == "worldboss" then
		f.level:SetText(""); f.skull:Show()
	else
		f.skull:Hide()
		if lvl then
			f.level:SetText(lvl .. (CLASSIFICATION[cls] or ""))
			local c = GetCreatureDifficultyColor and GetCreatureDifficultyColor(lvl)
			if c then f.level:SetTextColor(c.r, c.g, c.b) else f.level:SetTextColor(1, 0.82, 0) end
		else
			f.level:SetText("")
		end
	end
end

-- Raid marker. Readable: our own icon. Hidden by the client (a secret value):
-- borrow the icon Blizzard draws on its own plate, which copes with that.
local function blizzRaid(plate)
	local uf = plate and plate.UnitFrame
	if not uf then return end
	return uf.RaidTargetFrame or uf.raidTargetFrame or uf.RaidTargetIcon or uf.raidTargetIcon
end

local function lend(f, on)
	local plate = f:GetParent()
	local r = blizzRaid(plate)
	if not r then return false end
	if on then
		-- Blizzard's plate parts can't be measured (GetPoint is refused); only move them
		if not r.oxParent then r.oxParent = plate.UnitFrame end
		r:SetParent(f)
		r:ClearAllPoints()
		r:SetPoint("RIGHT", f.hp, "LEFT", -4, 0)
		r:SetAlpha(1)
		f.borrowed = r
	elseif f.borrowed then
		local b = f.borrowed
		f.borrowed = nil
		if b.oxParent then
			b:SetParent(b.oxParent)
			b:ClearAllPoints()
			-- back beside Blizzard's health bar, roughly where it was
			local hb = b.oxParent.healthBar or b.oxParent.HealthBarsContainer or b.oxParent
			b:SetPoint("RIGHT", hb, "LEFT", -5, 0)
		end
	end
	return true
end

-- Questie's quest icon (loot bag, sword...) hangs on the plate, placed for
-- Blizzard's layout. Ours: left of the health bar and level with it, or left of
-- the name on name-only plates; further out when a raid marker is there. The
-- X and Y offsets in Questie's settings still count, from its defaults on.
-- Same point name as Questie uses ("LEFT"), so each replaces the other's.
local QX, QY = -17, -7   -- Questie's defaults
local function placeQuestIcon(plate)
	local f = plate.ox
	if not (Questie and plate.oxActive and f) then return end
	local db = Questie.db and Questie.db.profile or {}
	for _, q in ipairs({ plate:GetChildren() }) do
		if q.lastIcon and q.Icon and q:IsShown() then
			if not q.oxPlaced then
				q.oxPlaced = true
				hooksecurefunc(q, "SetPoint", function(self)
					local p = self:GetParent()
					if not self.oxPlacing and p and p.ox then pcall(placeQuestIcon, p) end
				end)
			end
			local x = (db.nameplateX or QX) - QX - q:GetWidth() - 4
			local y = (db.nameplateY or QY) - QY
			if f.raid:IsShown() then x = x - 22 end
			q.oxPlacing = true
			if f.nameOnly then
				local ok, half = pcall(function() return math.min(f.name:GetStringWidth(), f.name:GetWidth()) / 2 end)
				q:SetPoint("LEFT", f.name, "CENTER", x - (ok and half or S().width / 2), y)
			else
				q:SetPoint("LEFT", f.hp, "LEFT", x, y)
			end
			q.oxPlacing = nil
		end
	end
end

local function updateRaid(f)
	-- once this and Questie's own work are done
	if Questie then C_Timer.After(0, function() pcall(placeQuestIcon, f:GetParent()) end) end
	local ok, i = pcall(GetRaidTargetIndex, f.unit)
	if ok and readable(i) then
		lend(f, false)
		if i and i >= 1 and i <= 8 then
			local c = (i - 1) % 4
			local r = math.floor((i - 1) / 4)
			f.raid:SetTexCoord(c * 0.25, (c + 1) * 0.25, r * 0.25, (r + 1) * 0.25)
			f.raid:Show()
		else
			f.raid:Hide()
		end
		return
	end
	f.raid:Hide()
	lend(f, ok)   -- hidden value: Blizzard's icon knows
end

-- Threat. The setting: "auto" (by your group role), "dps", "tank" or "off".
-- Damage and healers see how close they are to pulling the mob; the tank, how close
-- the next one is to taking it. Alone there is nobody to share threat with.
local THREAT = { { 1, 0.9, 0.2 }, { 1, 0.5, 0.05 }, { 1, 0.1, 0.1 } }   -- close, very close, on you / lost
local threatWarn = 80   -- percent

local function threatMode()
	local m = S().threat or "auto"
	if m == "auto" then
		m = UnitGroupRolesAssigned and flag(UnitGroupRolesAssigned, "player") == "TANK" and "tank" or "dps"
	end
	return m
end

local function threatOn()
	return threatMode() ~= "off" and (IsInGroup() or UnitExists("pet")) and true or false
end

local function paintBand(f, r, g, b, a)
	for _, t in ipairs(f.band) do
		if r then t:SetVertexColor(r, g, b, a or 1) end
		t:SetShown(r ~= nil)
	end
end

-- level: 0 none, 1-3 as THREAT; pct: number to show, or nil
local function drawThreat(f, level, pct)
	local c = THREAT[level]
	if c then paintBand(f, c[1], c[2], c[3]) else paintBand(f) end
	if c then f.threat:SetTextColor(c[1], c[2], c[3]) else f.threat:SetTextColor(0.8, 0.8, 0.8) end
	f.threat:SetText("")
	if pct ~= nil and S().threatPct ~= false then pcall(f.threat.SetFormattedText, f.threat, "%.0f%%", pct) end
end

local function updateThreat(f)
	local u = f.unit
	if f.nameOnly or not threatOn() or flag(UnitIsPlayer, u) or flag(UnitIsDead, u) then return drawThreat(f, 0) end
	if threatMode() == "tank" then
		-- mobs fighting us only: not those of strangers nearby
		local t = u .. "target"
		local ours = flag(UnitIsUnit, t, "player") or flag(UnitInParty, t) or flag(UnitInRaid, t)
		local okS, mine = pcall(UnitThreatSituation, "player", u)
		if not (ours or okS and mine ~= nil) or flag(UnitAffectingCombat, u) == false then return drawThreat(f, 0) end
		local ok, status = pcall(UnitThreatLeadSituation, "player", u)
		if not ok or status == nil then return drawThreat(f, 0) end
		return drawThreat(f, readable(status) and status or 0)
	end
	local ok, status = pcall(UnitThreatSituation, "player", u)
	if not ok or status == nil then return drawThreat(f, 0) end   -- not on its list
	local okD, _, _, scaled = pcall(UnitDetailedThreatSituation, "player", u)
	if not okD then scaled = nil end
	if not readable(status) then return drawThreat(f, 0, scaled) end   -- hidden by the client: it can still print the percent
	if status >= 2 then return drawThreat(f, 3) end   -- it is on you: no percent needed
	local level = status == 1 and 2 or readable(scaled) and scaled >= threatWarn and 1 or 0
	drawThreat(f, level, scaled)
end

-- The liquid in the health bar moves on your target only, on every plate or on none.
local function updateFlow(f, isTarget)
	local mode = S().flow or "target"
	A.StillFlow(f.hp, not (mode == "all" or (mode == "target" and isTarget)))
end

-- Edge: amber on your target, red when the mob is after you, plain otherwise. For a
-- tank in a group that is as it should be: no red, the threat glow tells the rest.
local function updateEdge(f)
	local u = f.unit
	local isTarget = flag(UnitIsUnit, u, "target")
	local onMe = flag(UnitIsUnit, u .. "target", "player")
	local c
	if isTarget then c = A.C.amber
	elseif onMe and flag(UnitAffectingCombat, u) and not (threatOn() and threatMode() == "tank") then c = { 0.9, 0.25, 0.2 }
	else c = A.C.gold end
	f.edge:SetBackdropBorderColor(c[1], c[2], c[3], 1)
	updateFlow(f, isTarget)
	local hasTarget = UnitExists("target")
	f:SetAlpha((isTarget or not hasTarget) and 1 or S().fade / 100)
	f:SetScale(isTarget and S().targetScale / 100 or 1)
	if isTarget then f:SetFrameLevel(f:GetParent():GetFrameLevel() + 20) else f:SetFrameLevel(f:GetParent():GetFrameLevel() + 5) end
end

local function updateAuras(f)
	local u, n = f.unit, 0
	if f.auraRow then
		for i = 1, MAX_AURAS do f.auras[i]:Hide() end
		return
	end
	if C_UnitAuras then
		for _, d in ipairs((A.UnitAuras(u, "HARMFUL", 40))) do
			if A.MyDebuff(d) then
			n = n + 1
			if n > math.min(S().auras, MAX_AURAS) then n = n - 1 break end
			local a = f.auras[n]
			pcall(a.icon.SetTexture, a.icon, d.icon)
			local shown = false
			if C_UnitAuras.GetAuraDuration and d.auraInstanceID then
				local okD, dur = pcall(C_UnitAuras.GetAuraDuration, u, d.auraInstanceID)
				if okD and dur and a.cd.SetCooldownFromDurationObject then
					shown = pcall(a.cd.SetCooldownFromDurationObject, a.cd, dur, true)
				end
			end
			if not shown then
				local okT = pcall(function()
					if d.duration and d.duration > 0 then a.cd:SetCooldown(d.expirationTime - d.duration, d.duration) else a.cd:Clear() end
				end)
				if not okT then a.cd:Clear() end
			end
			local okC = pcall(function()
				if d.applications and d.applications > 1 then a.count:SetText(d.applications) else a.count:SetText("") end
			end)
			if not okC then a.count:SetText("") end
			a:Show()
			end
		end
	end
	for i = n + 1, MAX_AURAS do f.auras[i]:Hide() end
end

-- Cast bar: same approach as the target frame's (times may be secret: the bar
-- runs from a duration object when the client gives one).
local function startCast(f, channel)
	local cb, u = f.cast, f.unit
	local name, tex, s, e, notInt, _
	local ok = pcall(function()
		if channel then name, _, tex, s, e, _, notInt = UnitChannelInfo(u)
		else name, _, tex, s, e, _, _, notInt = UnitCastingInfo(u) end
	end)
	if not ok or not name then return false end
	cb.s, cb.e, cb.channel, cb.t0, cb.est, cb.timer = s, e, channel, GetTime(), nil, false
	cb.dur = nil
	local durFn = channel and UnitChannelDuration or UnitCastingDuration
	if cb.SetTimerDuration and durFn then
		local okD, d = pcall(durFn, u)
		if okD and d then
			cb.dur = d
			local dir = Enum.StatusBarTimerDirection
			local interp = Enum.StatusBarInterpolation
			cb.timer = pcall(cb.SetTimerDuration, cb, d, interp and interp.Immediate or 0,
				dir and (channel and dir.RemainingTime or dir.ElapsedTime) or nil) and true or false
		end
	end
	if not cb.timer then
		local okI, info = pcall(C_Spell.GetSpellInfo, name)
		if okI and info then pcall(function() if info.castTime > 0 then cb.est = info.castTime end end) end
	end
	pcall(cb.text.SetText, cb.text, name)
	pcall(cb.icon.SetTexture, cb.icon, tex)
	A.EndKick(cb)
	A.PaintKickable(cb, notInt)
	cb:Show()
	return true
end

local function updateCast(f)
	if S().cast and (startCast(f, false) or startCast(f, true) or f.cast.kickEnds) then return end
	f.cast:Hide()
end

local function castTick(self)
	if A.KickTick(self) then return end
	A.CastTime(self)
	if self.timer then return end
	local ok, v = pcall(function()
		local p = (GetTime() * 1000 - self.s) / (self.e - self.s)
		return self.channel and (1 - p) or p
	end)
	if not ok then
		local el = GetTime() - self.t0
		if self.est then
			v = el * 1000 / self.est
			if self.channel then v = 1 - v end
		else
			v = 1 - math.exp(-el / 1.2)
			if self.channel then v = 1 - v end
		end
		v = math.max(0, math.min(1, v))
	elseif v > 1.05 or v < -0.05 then
		self:Hide() return
	end
	self:SetValue(v)
end

-- Combo points: small diamonds under your target's health bar, below the cast bar
-- while there is one. Nothing at none: the big ones have the empty sockets.
-- Shape and color as chosen for those, unless that is switched off.
local PIP, PIP_STEP = 8, 14
local CLASS = select(2, UnitClass("player"))
local COMBO_CLASS = CLASS == "ROGUE" or CLASS == "DRUID"

local function placePips(f)
	f.pips:ClearAllPoints()
	f.pips:SetPoint("TOP", f.hp, "BOTTOM", 0, f.cast:IsShown() and -(CAST_H + 7) or -3)
end

local function drawPips(f, lit, max)
	local row = f.pips
	if lit <= 0 then
		if row then row:Hide() end
		return
	end
	if not row then
		row = CreateFrame("Frame", nil, f)
		row.pip = {}
		f.pips = row
		f.cast:HookScript("OnShow", function() placePips(f) end)
		f.cast:HookScript("OnHide", function() placePips(f) end)
	end
	row:SetSize(max * PIP_STEP, PIP + 4)
	local look = A.db.combo.plates ~= false and A.db.combo or {}
	local shape, color = look.shape or "diamond", look.color or "style"
	for i = 1, math.max(max, #row.pip) do
		local p = row.pip[i]
		if not p then
			p = { row:CreateTexture(nil, "BORDER"), row:CreateTexture(nil, "ARTWORK") }
			for k, t in ipairs(p) do
				t:SetPoint("CENTER", row, "LEFT", (i - 0.5) * PIP_STEP, 0)
			end
			row.pip[i] = p
		end
		if p.shape ~= shape then
			p.shape = shape
			A.ComboShape(p[1], shape, PIP, -3, PIP_STEP)
			A.ComboShape(p[2], shape, PIP, 0, PIP_STEP)
			p[1]:SetVertexColor(0, 0, 0, 0.85)
		end
		if i <= lit then
			local r, g, b = A.ComboColor(color, i, max)
			p[2]:SetVertexColor(r, g, b, 1)
		else
			p[2]:SetVertexColor(A.C.trough[1], A.C.trough[2], A.C.trough[3], 1)
		end
		p[1]:SetShown(i <= max)
		p[2]:SetShown(i <= max)
	end
	placePips(f)
	row:Show()
end

local function updatePips(f)
	if not COMBO_CLASS then return end
	local lit, max = 0, 0
	if S().combo ~= false and not f.nameOnly and flag(UnitIsUnit, f.unit, "target")
		and (CLASS == "ROGUE" or flag(function() return (select(2, UnitPowerType("player"))) end) == "ENERGY") then
		lit, max = A.ComboOnTarget()
	end
	drawPips(f, max > 0 and lit or 0, max)
end

-- sizes from the settings; on build and whenever a setting changes
local function layout(f)
	local s = S()
	sizeTime()
	f:SetSize(s.width, s.height)
	-- an object is a bare name on "Full plate" too: there it follows the plates' name size
	local friend = f.nameOnly and (s.friendlyMode or "name") == "name"
	A.SetNameFont(f.name, A.FONT_BODY, A.FS(friend and (s.friendNameSize or 12) or s.nameSize), "OUTLINE")
	A.SetNameFont(f.title, A.FONT_BODY, A.FS(math.max(7, (s.friendNameSize or 12) - 2)), "OUTLINE")
	f.level:SetFont(A.FONT_BODY, A.FS(s.nameSize), "OUTLINE")
	f.pct:SetFont(A.FONT_BODY, A.FS(math.max(7, s.height - 2)), "OUTLINE")
	f.threat:SetFont(A.FONT_BODY, A.FS(s.nameSize), "OUTLINE")
	local up = A.FS(s.nameSize) + 7   -- clear of the name, whatever its size
	if f.auraRow and f.auraUp ~= up then
		f.auraUp = up
		f.auraRow:ClearAllPoints()
		f.auraRow:SetPoint("BOTTOMLEFT", f.hp, "TOPLEFT", 0, up)
	end
	for i, a in ipairs(f.auras) do
		a:SetSize(AURA, AURA * 0.8)
		a:ClearAllPoints()
		a:SetPoint("BOTTOMLEFT", f.hp, "TOPLEFT", (i - 1) * (AURA + 3), up)
	end
	-- adjustment sizes (cheap to set again; plates built earlier catch up here)
	local shown = math.max(1, math.min(s.auras or 5, MAX_AURAS))
	if f.sizedAura ~= AURA * 100 + shown then
		f.sizedAura = AURA * 100 + shown
		if f.auraRow and f.auraRow.oxResize then f.auraRow.oxResize(AURA, math.floor(AURA * 0.8), shown) end
	end
	if f.sizedCast ~= CAST_H then
		f.sizedCast = CAST_H
		local cb = f.cast
		cb:SetHeight(CAST_H)
		cb:ClearAllPoints()
		cb:SetPoint("TOPLEFT", f.hp, "BOTTOMLEFT", CAST_H + 3, -4)
		cb:SetPoint("TOPRIGHT", f.hp, "BOTTOMRIGHT", 0, -4)
		cb.icon:SetSize(CAST_H + 2, CAST_H + 2)
	end
end

-- Friendly units in "name" mode: just the name, class-colored for players and
-- green for NPCs; no bar, level, cast bar or debuffs.
local FRIEND_NAME = { 0.55, 0.9, 0.5 }
local function nameMode(f, on)
	if f.oxNameOnly == on then return end
	f.oxNameOnly = on
	f.name:ClearAllPoints()
	if on then
		f.hp:Hide(); f.level:Hide(); f.skull:Hide(); f.cast:Hide()
		for _, a in ipairs(f.auras) do a:Hide() end
		f.name:SetPoint("CENTER", f, "CENTER", 0, 0)
		f.name:SetWidth(S().width + 60)
		f.name:SetJustifyH("CENTER")
	else
		f.hp:Show(); f.level:Show(); f.title:Hide()
		f.name:SetPoint("BOTTOMLEFT", f.hp, "TOPLEFT", 0, 3)
		f.name:SetPoint("BOTTOMRIGHT", f.hp, "TOPRIGHT", -24, 3)
		f.name:SetJustifyH("LEFT")
	end
end

-- An NPC's title ("Paladin Trainer"): only its tooltip has it, on the line
-- between the name and the level. Your standing with its faction ("Honored")
-- can sit there too, and is no title.
local LEVEL_WORD = (TOOLTIP_UNIT_LEVEL or "Level %s"):gsub("%%.*", ""):gsub("%s+$", "")
local STANDING = {}
for i = 1, 8 do
	for _, suffix in ipairs({ "", "_FEMALE" }) do
		local label = _G["FACTION_STANDING_LABEL" .. i .. suffix]
		if label then STANDING[label] = true end
	end
end
local function npcTitle(u)
	if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return end
	if flag(UnitIsPlayer, u) ~= false then return end
	local data = flag(C_TooltipInfo.GetUnit, u)
	local lines = data and data.lines
	if not readable(lines) or LEVEL_WORD == "" then return end
	local function text(i)
		local t = lines[i] and lines[i].leftText
		return readable(t) and type(t) == "string" and t or ""
	end
	local title
	for i = 2, #lines do
		local t = text(i)
		if t:find(LEVEL_WORD, 1, true) then return title end
		if not title and t ~= "" and not STANDING[t] then title = t end
	end
end

local function updateFriendName(f)
	local u = f.unit
	pcall(f.name.SetText, f.name, plateName(u))
	local c = FRIEND_NAME
	if flag(UnitIsPlayer, u) then
		local _, class = UnitClass(u)
		if readable(class) then
			local r, g, b = A.ClassColor(class)
			if r then c = { r, g, b } end
		end
	end
	f.name:SetTextColor(c[1], c[2], c[3])
	local ok, title = pcall(npcTitle, u)
	title = ok and title or nil
	f.title:SetText(title and "<" .. title .. ">" or "")
	f.title:SetTextColor(c[1], c[2], c[3])
	f.title:SetShown(title ~= nil)
end

local function updateAll(f)
	layout(f)
	nameMode(f, f.nameOnly == true)
	updatePips(f)
	if f.nameOnly then
		updateFriendName(f); updateRaid(f); updateEdge(f)
		return
	end
	updateHealth(f); updateName(f); updateRaid(f); updateEdge(f); updateThreat(f); updateAuras(f); updateCast(f)
end

---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Taking over Blizzard's drawing on enemy plates (and giving it back)
---------------------------------------------------------------------------
local function hideBlizzard(plate)
	local uf = plate.UnitFrame
	if not uf then return end
	if not uf.oxHook then
		uf.oxHook = true
		hooksecurefunc(uf, "Show", function(self) if plate.oxActive then self:SetAlpha(0) end end)
		hooksecurefunc(uf, "SetAlpha", function(self, a)
			if not plate.oxActive or self.oxSetting then return end
			local ok, up = pcall(function() return a > 0 end)   -- the alpha may be a secret value
			if not ok or up then
				self.oxSetting = true; self:SetAlpha(0); self.oxSetting = nil
			end
		end)
	end
	uf.oxSetting = true; uf:SetAlpha(0); uf.oxSetting = nil
end

local function showBlizzard(plate)
	local uf = plate.UnitFrame
	if uf then uf.oxSetting = true; uf:SetAlpha(1); uf.oxSetting = nil end
end

-- something broke on this plate: give it back to Blizzard, say so once
local reported
local function fail(plate, err)
	plate.oxActive = false
	if plate.ox then plate.ox:Hide() end
	showBlizzard(plate)
	A.LogError("nameplates", err)   -- kept in the error log
	if not reported then
		reported = true
		A.Print("nameplates hit an error; Blizzard's plates are shown instead: " .. tostring(err) .. " (/ox, Bug grabber)")
	end
end

-- the client's debuff row: on for full plates, off with "Your debuffs shown" at none
local function pointAuras(f, unit)
	if f.auraRow then f.auraRow.oxSetUnit(not f.nameOnly and (S().auras or 0) > 0 and unit or nil) end
end

-- A mailbox, a herb, a chest: the game gives the one you face a plate too. No health there.
local function isObject(unit)
	if UnitIsGameObject and flag(UnitIsGameObject, unit) then return true end
	local guid = flag(UnitGUID, unit)
	return type(guid) == "string" and guid:find("^GameObject") ~= nil
end

local function added(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
	-- only units you can fight; unreadable: treat by reaction
	local enemy = flag(UnitCanAttack, "player", unit)
	if enemy == nil then
		local r = flag(UnitReaction, unit, "player")
		enemy = r ~= nil and r <= 4
	end
	local object = isObject(unit)
	if object then enemy = false end
	local mode = S().friendlyMode or (S().friendly == false and "blizzard") or "name"
	if not enemy and mode == "blizzard" then
		plate.oxActive = false
		if plate.ox then plate.ox:Hide() end
		showBlizzard(plate)
		return
	end
	local okB, f = pcall(function() return plate.ox or build(plate) end)
	if not okB then return fail(plate, f) end
	plate.ox = f
	f.unit = unit
	f.nameOnly = object or not enemy and mode == "name"
	local okU, err = pcall(updateAll, f)
	if not okU then return fail(plate, err) end
	plate.oxActive = true
	A.plateScale = plate:GetEffectiveScale()   -- for the previews
	f.cast:SetScript("OnUpdate", not f.nameOnly and castTick or nil)
	plates[unit] = f
	hideBlizzard(plate)
	pointAuras(f, unit)
	f:Show()
end

local function removed(unit)
	local f = plates[unit]
	plates[unit] = nil
	if f then
		f:Hide()
		f.cast:Hide()
		f.cast:SetScript("OnUpdate", nil)
		lend(f, false)
		if f.auraRow then f.auraRow.oxSetUnit(nil) end
		local plate = f:GetParent()
		plate.oxActive = false
		showBlizzard(plate)
	end
end

---------------------------------------------------------------------------
-- Preview: made-up plates beside the settings window, drawn by the same
-- builder and layout, following every setting on the page.
---------------------------------------------------------------------------
local SAMPLES = {
	{ name = "Defias Pillager", level = 14, tag = "", hp = 0.64, health = "412", react = "hostile", target = true, threat = true,
	  cast = { "Fireball", "Spell_Fire_FlameBolt" },
	  auras = { "Ability_Rogue_Rupture", "Ability_Gouge", "Spell_Nature_CorrosiveBreath", "Ability_Warrior_Sunder",
	            "Spell_Shadow_CurseOfTounges", "Spell_Fire_Immolation", "Spell_Frost_FrostNova", "Spell_Shadow_ShadowWordPain" } },
	{ name = "Young Wolf", level = 17, tag = "+", hp = 0.9, health = "1.1K", react = "neutral" },
	{ name = "Elunara", last = "Moonwhisper", level = 18, tag = "", hp = 0.8, health = "980", react = "friendly", class = "PRIEST", friend = true },
}

local STAGE_PCT = { [0] = 45, [1] = 85, [2] = 97 }   -- on you: no percent
local function drawSample(f, d)
	local s = S()
	local mode = s.friendlyMode or "name"
	if d.friend and mode == "blizzard" then f:Hide() return end
	f.nameOnly = d.friend and mode == "name" or false
	layout(f)
	nameMode(f, f.nameOnly)
	f:SetAlpha(d.target and 1 or s.fade / 100)
	f:SetScale(d.target and s.targetScale / 100 or 1)
	f.name:SetText(d.last and s.fullNames ~= false and (d.name .. " " .. d.last) or d.name)
	local cr, cg, cb
	if d.class then cr, cg, cb = A.ClassColor(d.class) end
	f:Show()
	if f.nameOnly then
		f.name:SetTextColor(cr or FRIEND_NAME[1], cg or FRIEND_NAME[2], cb or FRIEND_NAME[3])
		return
	end
	f.name:SetTextColor(0.92, 0.9, 0.85)
	f.level:SetText(s.level and (d.level .. d.tag) or "")
	f.level:SetTextColor(1, 0.82, 0)

	local c = A.C[d.react]
	if s.classColors and cr then c = { cr, cg, cb } end
	f.hp:SetMinMaxValues(0, 1)
	f.hp:SetValue(d.hp)
	f.hp:SetStatusBarColor(c[1], c[2], c[3])
	local pct = math.floor(d.hp * 100 + 0.5) .. "%"
	f.pct:SetText(s.healthText == "none" and "" or s.healthText == "value" and d.health
		or s.healthText == "both" and (d.health .. " · " .. pct) or pct)
	local e = d.target and A.C.amber or A.C.gold
	f.edge:SetBackdropBorderColor(e[1], e[2], e[3], 1)
	updateFlow(f, d.target)

	-- the first plate goes through every threat stage, two seconds each
	drawThreat(f, 0)
	f:SetScript("OnUpdate", d.threat and threatMode() ~= "off" and function(self)
		local stage = math.floor(GetTime() / 2) % 4
		if self.stage == stage then return end
		self.stage = stage
		drawThreat(self, stage, threatMode() == "dps" and STAGE_PCT[stage] or nil)
	end or nil)
	f.stage = nil

	for i, a in ipairs(f.auras) do
		local icon = d.auras and i <= (s.auras or 5) and d.auras[i]
		if icon then
			a.icon:SetTexture("Interface\\Icons\\" .. icon)
			a.cd:SetCooldown(GetTime() - i, 20 + i)
		end
		a:SetShown(icon and true or false)
	end
	if d.cast and s.cast then
		f.cast.text:SetText(d.cast[1])
		f.cast.icon:SetTexture("Interface\\Icons\\" .. d.cast[2])
		f.cast:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		f.cast:SetScript("OnUpdate", function(self)
			self:SetValue(GetTime() % 3 / 3)
			self.left:SetFormattedText("%.1f", 3 - GetTime() % 3)
		end)
		f.cast:Show()
	else
		f.cast:Hide()
	end
	drawPips(f, d.target and COMBO_CLASS and s.combo ~= false and 3 or 0, 5)
end

local preview = A.SidePreview(function(board)
	board.plates = {}
	for i in ipairs(SAMPLES) do
		local p = CreateFrame("Frame", nil, board)
		p:SetSize(10, 10)
		board.plates[i] = { p, build(p) }
	end
end, function(board)
	local k = A.PlateScaleIn(board)
	for i, d in ipairs(SAMPLES) do
		local p, f = board.plates[i][1], board.plates[i][2]
		p:SetScale(k)
		p:ClearAllPoints()
		p:SetPoint("LEFT", board, "LEFT", S().width * 0.75, (2 - i) * (70 + S().height + S().nameSize))
		drawSample(f, d)
	end
end)

function A.PreviewNameplates()
	if A.db.modules.nameplates == false then A.Print("the nameplates part is off") return end
	if A.nameplatesOff then A.Print("another nameplate addon draws the plates") return end
	preview.toggle()
end

-- the settings page calls this after every change
function A.NameplatesRefresh()
	preview.refresh()
	for u, f in pairs(plates) do
		local ok, err = pcall(updateAll, f)
		if ok then pointAuras(f, u) else removed(u); fail(f:GetParent(), err) end
	end
end

-- every plate on screen handed over again (friendly plates switched on/off)
function A.NameplatesReadd()
	preview.refresh()
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
	for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
		local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		if u then removed(u); added(u) end
	end
end

---------------------------------------------------------------------------
-- Friendly NPCs have no plate by default, only the game's big floating name;
-- the highlighter's soft interact gives one to whichever NPC you face, so that
-- one alone would change looks. In "name only" mode every friendly NPC gets a
-- plate. The game's own value is kept (A.db.npNPCSaved) and put back when this
-- is off. The setting can't change in combat: it waits.
---------------------------------------------------------------------------
local NPC_CVAR = "nameplateShowFriendlyNPCs"
local cvarWait = CreateFrame("Frame")
function A.NameplatesNPCs()
	if not (A.db and C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then return end
	if InCombatLockdown() then cvarWait:RegisterEvent("PLAYER_REGEN_ENABLED") return end
	local s = S()
	local mode = s.friendlyMode or (s.friendly == false and "blizzard") or "name"
	local want = A.db.modules.nameplates ~= false and not A.nameplatesOff
		and mode == "name" and s.friendNPCs ~= false
	if want then
		local ok, cur = pcall(C_CVar.GetCVar, NPC_CVAR)
		if not ok or not readable(cur) then return end
		if A.db.npNPCSaved == nil then A.db.npNPCSaved = cur end
		if cur ~= "1" then pcall(C_CVar.SetCVar, NPC_CVAR, "1") end
	elseif A.db.npNPCSaved ~= nil then
		pcall(C_CVar.SetCVar, NPC_CVAR, A.db.npNPCSaved)
		A.db.npNPCSaved = nil
	end
end
cvarWait:RegisterEvent("PLAYER_LOGIN")
cvarWait:SetScript("OnEvent", function(self, e)
	self:UnregisterEvent(e)
	C_Timer.After(0, A.NameplatesNPCs)   -- once every part has started
end)

---------------------------------------------------------------------------
A.Tunable("Nameplates", "np.castH", "Cast bar height", 8, 4, 16, 1, { fmt = A.PX, live = function(v)
	CAST_H = v
	A.NameplatesRefresh()
end })
A.Tunable("Nameplates", "np.aura", "Debuff icon size", 22, 10, 32, 1, { fmt = A.PX, live = function(v)
	AURA = v
	A.NameplatesRefresh()
end })

A.Tunable("Nameplates", "np.auraTime", "Debuff timer size", 9, 6, 20, 1, { fmt = A.PX, live = function()
	A.NameplatesRefresh()
end })
A.Tunable("Nameplates", "np.threatWarn", "Threat warning from", 80, 50, 100, 5, { fmt = function(v) return v .. "%" end, live = function(v)
	threatWarn = v
	A.NameplatesRefresh()
end })

A.Module("nameplates", function()
	CAST_H, AURA, threatWarn = A.Tune("np.castH"), A.Tune("np.aura"), A.Tune("np.threatWarn")
	if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
	-- Plater draws every plate itself; two addons on the same plates would fight
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if loaded and (loaded("Plater") or loaded("Kui_Nameplates") or loaded("TidyPlates_ThreatPlates")) then
		A.nameplatesOff = true
		return
	end

	-- one plate's unit event (named, so no closure is made per event)
	local function dispatch(f, e, unit, spellID, by)
		if f.nameOnly then
			if e == "UNIT_NAME_UPDATE" then updateFriendName(f)
			elseif e == "UNIT_TARGET" then updateEdge(f)
			elseif e == "UNIT_FACTION" then removed(unit); added(unit) end
			return
		end
		if e == "UNIT_HEALTH" or e == "UNIT_MAXHEALTH" or e == "UNIT_FLAGS" then
			updateHealth(f)
			if e == "UNIT_FLAGS" then updateThreat(f) end   -- into or out of combat, dead
			if f.pips and f.pips:IsShown() then updatePips(f) end   -- it died
		elseif e == "UNIT_AURA" then updateAuras(f)
		elseif e == "UNIT_FACTION" then
			-- became friendly (or hostile): hand the plate over again
			removed(unit); added(unit)
		elseif e == "UNIT_NAME_UPDATE" or e == "UNIT_LEVEL" or e == "UNIT_CLASSIFICATION_CHANGED" then updateName(f)
		elseif e == "UNIT_TARGET" or e == "UNIT_THREAT_LIST_UPDATE" then updateEdge(f); updateThreat(f)
		else
			updateCast(f)
			if S().cast and A.IsKick(e, by) then A.ShowKick(f.cast, unit, spellID, by) end
		end
	end

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("NAME_PLATE_UNIT_ADDED")
	ev:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	ev:RegisterEvent("PLAYER_TARGET_CHANGED")
	ev:RegisterEvent("RAID_TARGET_UPDATE")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_NAME_UPDATE", "UNIT_LEVEL",
	                     "UNIT_FACTION", "UNIT_FLAGS", "UNIT_TARGET", "UNIT_THREAT_LIST_UPDATE", "UNIT_CLASSIFICATION_CHANGED",
	                     "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
	                     "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
	                     "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
	                     "UNIT_SPELLCAST_CHANNEL_UPDATE",
	                     "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	-- your own standing changed (these name you, not the mob), or who you share threat with
	local own = CreateFrame("Frame")
	pcall(own.RegisterUnitEvent, own, "UNIT_THREAT_SITUATION_UPDATE", "player")
	pcall(own.RegisterUnitEvent, own, "UNIT_PET", "player")
	for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED" }) do pcall(own.RegisterEvent, own, e) end
	own:SetScript("OnEvent", function()
		for _, f in pairs(plates) do pcall(updateEdge, f); pcall(updateThreat, f) end
	end)
	ev:SetScript("OnEvent", function(_, e, unit, _, spellID, by)
		if e == "NAME_PLATE_UNIT_ADDED" then added(unit) return end
		if e == "NAME_PLATE_UNIT_REMOVED" then removed(unit) return end
		if e == "PLAYER_TARGET_CHANGED" or e == "PLAYER_REGEN_ENABLED" or e == "PLAYER_REGEN_DISABLED" then
			for _, f in pairs(plates) do pcall(updateEdge, f); pcall(updateThreat, f); pcall(updatePips, f) end
			return
		end
		if e == "RAID_TARGET_UPDATE" then
			for _, f in pairs(plates) do pcall(updateRaid, f) end
			return
		end
		-- unit events come for every unit in the world; only plates go on
		local f = unit and plates[unit]
		if not f then return end
		local ok, err = pcall(dispatch, f, e, unit, spellID, by)
		if not ok then removed(unit); fail(f:GetParent(), err) end
	end)
	if COMBO_CLASS then
		A.OnCombo(function()
			for _, f in pairs(plates) do pcall(updatePips, f) end
		end)
	end
	-- plates already up (a /reload with mobs around)
	for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
		local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		if u then added(u) end
	end
end)
