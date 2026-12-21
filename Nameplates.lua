-- OxUI Nameplates: enemy nameplates in the OxUI look. Blizzard keeps the plates
-- themselves (placement, stacking, clicking, range); on every plate of a unit you
-- can attack, OxUI hides Blizzard's drawing and shows its own:
--   * health bar in the reaction color (class color for enemy players), grey when
--     someone else tapped it, a thin frame that turns amber on your target and red
--     when the mob is after you
--   * name, level in its difficulty color (skull for bosses), elite/rare mark
--   * cast bar with icon and spell name (grey when it can't be interrupted)
--   * your own debuffs on it, with their timers
--   * raid marker; plates other than your target fade a little
-- Friendly plates stay Blizzard's. With Plater loaded this part stays out of the way.

local _, A = ...

local CAST_H, AURA = 8, 18
local MAX_AURAS = 8   -- built; the setting shows up to this many
local function S() return A.db.np end

local function secret(v) return issecretvalue and issecretvalue(v) end
local function readable(v) return v ~= nil and not secret(v) end
local function flag(fn, ...)
	local ok, v = pcall(fn, ...)
	if ok and readable(v) then return v end
end

local plates = {}   -- unit token -> our frame (only while it shows a unit)

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------
local function healthColor(unit)
	if S().classColors and flag(UnitIsPlayer, unit) then
		local _, class = UnitClass(unit)
		if readable(class) then
			local c = (C_ClassColor and C_ClassColor.GetClassColor(class)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
			if c then return c.r, c.g, c.b end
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
	hp:SetStatusBarTexture(A.BAR)
	hp:SetMinMaxValues(0, 1)
	local bg = hp:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.trough[1], A.C.trough[2], A.C.trough[3], 0.9)
	f.hp = hp

	f.edge = A.Frame(hp, 8, true)
	f.edge:SetPoint("TOPLEFT", -1, 1)
	f.edge:SetPoint("BOTTOMRIGHT", 1, -1)
	f.edge:SetFrameLevel(hp:GetFrameLevel() + 2)

	f.pct = hp:CreateFontString(nil, "OVERLAY")
	f.pct:SetFont(A.FONT_BODY, 8, "OUTLINE")
	f.pct:SetPoint("RIGHT", hp, "RIGHT", -2, 0)
	f.pct:SetTextColor(1, 1, 1)
	f.pct:SetParent(f.edge)   -- above the frame line

	f.name = f:CreateFontString(nil, "OVERLAY")
	f.name:SetFont(A.FONT_BODY, 10, "OUTLINE")
	f.name:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", 0, 3)
	f.name:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", -24, 3)
	f.name:SetJustifyH("LEFT")
	f.name:SetWordWrap(false)

	f.level = f:CreateFontString(nil, "OVERLAY")
	f.level:SetFont(A.FONT_BODY, 10, "OUTLINE")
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
	cb:SetStatusBarTexture(A.BAR)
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
	cb.text:SetFont(A.FONT_BODY, 8, "OUTLINE")
	cb.text:SetPoint("LEFT", 2, 0)
	cb.text:SetPoint("RIGHT", -2, 0)
	cb.text:SetJustifyH("LEFT")
	cb.text:SetWordWrap(false)
	cb.text:SetParent(cedge)
	cb:Hide()
	f.cast = cb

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
		a.count = e:CreateFontString(nil, "OVERLAY")
		a.count:SetFont(A.FONT_BODY, 8, "OUTLINE")
		a.count:SetPoint("BOTTOMRIGHT", 1, -1)
		a:Hide()
		f.auras[i] = a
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

local function updateName(f)
	local u = f.unit
	pcall(f.name.SetText, f.name, UnitName(u))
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

local function updateRaid(f)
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

-- Edge: amber on your target, red when the mob is after you, plain otherwise.
local function updateEdge(f)
	local u = f.unit
	local isTarget = flag(UnitIsUnit, u, "target")
	local onMe = flag(UnitIsUnit, u .. "target", "player")
	local c
	if isTarget then c = A.C.amber
	elseif onMe and flag(UnitAffectingCombat, u) then c = { 0.9, 0.25, 0.2 }
	else c = A.C.gold end
	f.edge:SetBackdropBorderColor(c[1], c[2], c[3], 1)
	local hasTarget = UnitExists("target")
	f:SetAlpha((isTarget or not hasTarget) and 1 or S().fade / 100)
	f:SetScale(isTarget and S().targetScale / 100 or 1)
	if isTarget then f:SetFrameLevel(f:GetParent():GetFrameLevel() + 20) else f:SetFrameLevel(f:GetParent():GetFrameLevel() + 5) end
end

local function updateAuras(f)
	local u, n = f.unit, 0
	if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
		for i = 1, 40 do
			local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, u, i, "HARMFUL")
			if not ok or not d then break end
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
	local durFn = channel and UnitChannelDuration or UnitCastingDuration
	if cb.SetTimerDuration and durFn then
		local okD, d = pcall(durFn, u)
		if okD and d then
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
	local okL, locked = pcall(function() return notInt and true or false end)
	if okL and locked then cb:SetStatusBarColor(0.6, 0.6, 0.6) else cb:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end
	cb:Show()
	return true
end

local function updateCast(f)
	if not S().cast or not (startCast(f, false) or startCast(f, true)) then f.cast:Hide() end
end

local function castTick(self)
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

-- sizes from the settings; on build and whenever a setting changes
local function layout(f)
	local s = S()
	f:SetSize(s.width, s.height)
	f.name:SetFont(A.FONT_BODY, s.nameSize, "OUTLINE")
	f.level:SetFont(A.FONT_BODY, s.nameSize, "OUTLINE")
	f.pct:SetFont(A.FONT_BODY, math.max(7, s.height - 2), "OUTLINE")
	local up = s.nameSize + 7
	for i, a in ipairs(f.auras) do
		a:ClearAllPoints()
		a:SetPoint("BOTTOMLEFT", f.hp, "TOPLEFT", (i - 1) * (AURA + 3), up)
	end
end

local function updateAll(f)
	layout(f)
	updateHealth(f); updateName(f); updateRaid(f); updateEdge(f); updateAuras(f); updateCast(f)
end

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
	-- kept in the saved settings too, so it can be read after a /reload
	A.db.npError = tostring(err) .. (debugstack and ("\n" .. debugstack(2, 6, 0)) or "")
	if not reported then
		reported = true
		A.Print("nameplates hit an error; Blizzard's plates are shown instead. Tell Claude: " .. tostring(err))
	end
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
	if not enemy then
		plate.oxActive = false
		if plate.ox then plate.ox:Hide() end
		showBlizzard(plate)
		return
	end
	local okB, f = pcall(function() return plate.ox or build(plate) end)
	if not okB then return fail(plate, f) end
	plate.ox = f
	f.unit = unit
	local okU, err = pcall(updateAll, f)
	if not okU then return fail(plate, err) end
	plate.oxActive = true
	f.cast:SetScript("OnUpdate", castTick)
	plates[unit] = f
	hideBlizzard(plate)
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
		local plate = f:GetParent()
		plate.oxActive = false
		showBlizzard(plate)
	end
end

-- the settings page calls this after every change
function A.NameplatesRefresh()
	for u, f in pairs(plates) do
		local ok, err = pcall(updateAll, f)
		if not ok then removed(u); fail(f:GetParent(), err) end
	end
end

---------------------------------------------------------------------------
A.Tunable("Nameplates", "np.castH", "Cast bar height", 8, 4, 16, 1, { fmt = A.PX })
A.Tunable("Nameplates", "np.aura", "Debuff icon size", 18, 10, 32, 1, { fmt = A.PX })

A.Module("nameplates", function()
	-- an error is kept across /reload so it can be read, and dropped at the next login
	local clr = CreateFrame("Frame")
	clr:RegisterEvent("PLAYER_ENTERING_WORLD")
	clr:SetScript("OnEvent", function(self, _, initial)
		self:UnregisterAllEvents()
		if initial then A.db.npError = nil end
	end)
	CAST_H, AURA = A.Tune("np.castH"), A.Tune("np.aura")
	if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
	-- Plater draws every plate itself; two addons on the same plates would fight
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if loaded and (loaded("Plater") or loaded("Kui_Nameplates") or loaded("TidyPlates_ThreatPlates")) then
		A.nameplatesOff = true
		return
	end

	-- one plate's unit event (named, so no closure is made per event)
	local function dispatch(f, e, unit)
		if e == "UNIT_HEALTH" or e == "UNIT_MAXHEALTH" then updateHealth(f)
		elseif e == "UNIT_AURA" then updateAuras(f)
		elseif e == "UNIT_FACTION" then
			-- became friendly (or hostile): hand the plate over again
			removed(unit); added(unit)
		elseif e == "UNIT_NAME_UPDATE" or e == "UNIT_LEVEL" or e == "UNIT_CLASSIFICATION_CHANGED" then updateName(f)
		elseif e == "UNIT_TARGET" or e == "UNIT_THREAT_LIST_UPDATE" then updateEdge(f)
		else updateCast(f) end
	end

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("NAME_PLATE_UNIT_ADDED")
	ev:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	ev:RegisterEvent("PLAYER_TARGET_CHANGED")
	ev:RegisterEvent("RAID_TARGET_UPDATE")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_NAME_UPDATE", "UNIT_LEVEL",
	                     "UNIT_FACTION", "UNIT_TARGET", "UNIT_THREAT_LIST_UPDATE", "UNIT_CLASSIFICATION_CHANGED",
	                     "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
	                     "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
	                     "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
	                     "UNIT_SPELLCAST_CHANNEL_UPDATE",
	                     "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	ev:SetScript("OnEvent", function(_, e, unit)
		if e == "NAME_PLATE_UNIT_ADDED" then added(unit) return end
		if e == "NAME_PLATE_UNIT_REMOVED" then removed(unit) return end
		if e == "PLAYER_TARGET_CHANGED" or e == "PLAYER_REGEN_ENABLED" or e == "PLAYER_REGEN_DISABLED" then
			for _, f in pairs(plates) do pcall(updateEdge, f) end
			return
		end
		if e == "RAID_TARGET_UPDATE" then
			for _, f in pairs(plates) do pcall(updateRaid, f) end
			return
		end
		-- unit events come for every unit in the world; only plates go on
		local f = unit and plates[unit]
		if not f then return end
		local ok, err = pcall(dispatch, f, e, unit)
		if not ok then removed(unit); fail(f:GetParent(), err) end
	end)
	-- plates already up (a /reload with mobs around)
	for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
		local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		if u then added(u) end
	end
end)
