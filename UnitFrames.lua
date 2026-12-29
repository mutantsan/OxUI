-- OxUI Unit Frames: player, target, target of target, focus.
--
--   ╔═══════╤════════════════════════════╗
--   ║       │ Name               Elite 60║  <- parchment strip
--   ║portrait│ 3,240 / 4,000        81% ║  <- big health bar
--   ║       │ 2,100 / 3,000        70% ║  <- power bar
--   ╚═══════╧════════════════════════════╝
--
-- Blizzard's player, pet and target frames are retired; a small pet frame sits under the player. Target gets a cast bar and
-- auras (your debuffs on enemies, buffs on friends);
-- so does the smaller focus frame (the unit you /focus). Values may be "secret" on this client,
-- so numbers go straight into widgets, and any math is done only on readable values.

local _, A = ...

-- All colors come from the style palette (Core A.C): the same tables, filled in at load.
local GREEN  = A.C.health
local BAR_BG = A.C.trough   -- style palette (Core); same tables, filled in at load
local BLOOD  = A.C.blood    -- health bars: deep crimson fill

local POWER = {
	MANA   = A.C.mana,
	RAGE   = A.C.rage,
	ENERGY = A.C.energy,
	FOCUS  = A.C.focus,
}

local REACTION = {
	hostile  = A.C.hostile,
	neutral  = A.C.neutral,
	friendly = A.C.friendly,
	tapped   = A.C.tapped,
}

local DEFAULT_POS = {
	player = { "CENTER", "UIParent", "CENTER", -235, -200 },
	target = { "CENTER", "UIParent", "CENTER", 235, -200 },
	tot    = { "CENTER", "UIParent", "CENTER", 450, -207 },
	focus  = { "CENTER", "UIParent", "CENTER", 235, -72 },   -- over the target, room for its auras and the target's cast bar between
	-- left of center, its debuff column clear of the player frame (which ends at x -370)
	party  = { "TOPRIGHT", "UIParent", "CENTER", -510, 60 },
	pet    = { "TOPLEFT", "OxUI_player", "BOTTOMLEFT", 0, -16 },   -- under the player
}

local frames = {}

---------------------------------------------------------------------------
-- Secret-safe helpers
---------------------------------------------------------------------------
local function secret(v) return issecretvalue and issecretvalue(v) end
local function readable(v) return v ~= nil and not secret(v) end

local function abbr(v)
	if v >= 1e6 then return format("%.1fm", v / 1e6) end
	if v >= 1e5 then return format("%.0fk", v / 1e3) end
	if v >= 1e4 then return format("%.1fk", v / 1e3) end
	return BreakUpLargeNumbers and BreakUpLargeNumbers(v) or tostring(v)
end

local function setValues(bar, cur, max)
	pcall(bar.SetMinMaxValues, bar, 0, max or 1)
	pcall(bar.SetValue, bar, cur or 0)
end

local function valueText(fs, cur, max, compact)
	if readable(cur) and readable(max) then
		fs:SetText(compact and abbr(cur) or (abbr(cur) .. " / " .. abbr(max)))
		return
	end
	local fmt = compact and "%s" or "%s / %s"
	if AbbreviateNumbers and pcall(fs.SetFormattedText, fs, fmt, AbbreviateNumbers(cur), AbbreviateNumbers(max)) then return end
	if pcall(fs.SetFormattedText, fs, fmt, cur, max) then return end
	fs:SetText("")
end

local function percentText(fs, unit, cur, max, isPower)
	if readable(cur) and readable(max) then
		if max > 0 then fs:SetFormattedText("%d%%", math.floor(cur / max * 100 + 0.5)) else fs:SetText("") end
		return
	end
	local curve = CurveConstants and CurveConstants.ScaleTo100
	local ok, p
	if isPower and UnitPowerPercent then
		ok, p = pcall(UnitPowerPercent, unit, nil, false, curve)
	elseif not isPower and UnitHealthPercent then
		ok, p = pcall(UnitHealthPercent, unit, true, curve)
	end
	if ok and pcall(fs.SetFormattedText, fs, "%.0f%%", p) then return end
	fs:SetText("")
end

local function flag(fn, unit, ...)
	local ok, v = pcall(fn, unit, ...)
	if ok and readable(v) then return v end
end

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------
local function classColor(unit)
	local _, class = UnitClass(unit)
	if not readable(class) then return end
	local r, g, b = A.ClassColor(class)
	return r and { r, g, b }
end

-- Class colors on paper: darken each one just enough for 4.5:1 against the
-- darker parts of the paper (rogue yellow and priest white need the most).
local PAPER_LUM = 0.42   -- relative luminance of the paper's mid tone
local function lum(c)
	local function f(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * f(c[1]) + 0.7152 * f(c[2]) + 0.0722 * f(c[3])
end
local inked = {}
local function inkOnPaper(c)
	local key = format("%.3f%.3f%.3f", c[1], c[2], c[3])
	if inked[key] then return inked[key] end
	local k = 1
	while k > 0.15 and (PAPER_LUM + 0.05) / (lum({ c[1] * k, c[2] * k, c[3] * k }) + 0.05) < 4.5 do k = k - 0.02 end
	inked[key] = { c[1] * k, c[2] * k, c[3] * k }
	return inked[key]
end

local function healthColor(unit, key)
	if key == "player" then return GREEN end
	if flag(UnitIsTapDenied, unit) then return REACTION.tapped end
	local r = flag(UnitReaction, unit, "player")
	if not r then return GREEN end
	return r <= 3 and REACTION.hostile or r == 4 and REACTION.neutral or REACTION.friendly
end

local function powerColor(unit)
	local _, token = UnitPowerType(unit)
	if readable(token) then
		if POWER[token] then return POWER[token] end
		local c = PowerBarColor and PowerBarColor[token]
		if c then return { c.r, c.g, c.b } end
	end
	return POWER.MANA
end

---------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------
local function newBar(parent, height, fontSize)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetHeight(height)
	bar:SetStatusBarTexture(A.BAR)

	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(BAR_BG[1], BAR_BG[2], BAR_BG[3], 1)


	local holder = CreateFrame("Frame", nil, bar)
	holder:SetAllPoints()
	holder:SetFrameLevel(bar:GetFrameLevel() + 2)

	bar.left = holder:CreateFontString(nil, "OVERLAY")
	bar.left:SetFont(A.FONT_BODY, A.FS(fontSize), "OUTLINE")
	bar.left:SetPoint("LEFT", 5, 0)
	bar.right = holder:CreateFontString(nil, "OVERLAY")
	bar.right:SetFont(A.FONT_BODY, A.FS(fontSize), "OUTLINE")
	bar.right:SetPoint("RIGHT", -5, 0)
	return bar
end

local function rule(parent, a, b, horizontal)
	local t = parent:CreateTexture(nil, "OVERLAY")
	t:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 1)
	if horizontal then
		t:SetHeight(1)
		t:SetPoint("TOPLEFT", a, "BOTTOMLEFT")
		t:SetPoint("TOPRIGHT", a, "BOTTOMRIGHT")
	else
		t:SetWidth(2)
		t:SetPoint("TOP", a, "TOP")
		t:SetPoint("BOTTOM", a, "BOTTOM")
	end
	return t
end

-- Incoming heals: two bars that start where the health fill ends. The wider
-- one is every heal on its way (others' too), the brighter one on top is yours,
-- so a heal you are casting shows as the bright part. Values go straight into
-- the bars (they may be secret); the health bar clips what would overheal.
local function addHealPrediction(f)
	local hp = f.hp
	hp:SetClipsChildren(true)
	local fill = hp:GetStatusBarTexture()
	local function healBar(level, alpha, k)
		local b = CreateFrame("StatusBar", nil, hp)
		b:SetFrameLevel(hp:GetFrameLevel() + level)
		b:SetStatusBarTexture(A.WHITE)
		b:SetPoint("TOPLEFT", fill, "TOPRIGHT")
		b:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT")
		b:SetMinMaxValues(0, 1)
		b:SetValue(0)
		local c = A.C.friendly
		b:SetStatusBarColor(math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), alpha)
		b:Hide()
		return b
	end
	hp.healAll  = healBar(1, 0.45, 1.25)
	hp.healMine = healBar(1, 0.80, 1.45)
	hp.healMine:SetFrameLevel(hp.healAll:GetFrameLevel() + 1)
	-- same width as the whole bar, so a value of max health fills the full length
	hp:HookScript("OnSizeChanged", function(self, w)
		self.healAll:SetWidth(w); self.healMine:SetWidth(w)
	end)
end

local function updateHeal(f)
	local hp = f.hp
	if not hp.healAll then return end
	local u = f.unit
	local w = hp:GetWidth()
	hp.healAll:SetWidth(w); hp.healMine:SetWidth(w)
	local max = UnitHealthMax(u)
	local function put(bar, ok, v)
		if ok and v ~= nil and pcall(bar.SetMinMaxValues, bar, 0, max) and pcall(bar.SetValue, bar, v) then
			-- hide when it is plainly zero; a secret value just stays shown (0 draws nothing)
			local okZ, zero = pcall(function() return v <= 0 end)
			bar:SetShown(not (okZ and zero))
		else
			bar:Hide()
		end
	end
	if not UnitGetIncomingHeals or flag(UnitIsDead, u) then hp.healAll:Hide(); hp.healMine:Hide() return end
	put(hp.healAll, pcall(UnitGetIncomingHeals, u))
	put(hp.healMine, pcall(UnitGetIncomingHeals, u, "player"))
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
--   opts: width, portrait = "LEFT" | "RIGHT" | nil, nameH, hpH, powH, hpFont, powFont, compact
local function create(key, unit, opts)
	local f = CreateFrame("Button", "OxUI_" .. key, opts.parent or UIParent, "SecureUnitButtonTemplate")
	f.key, f.unit, f.opts = key, unit, opts
	local h = opts.nameH + opts.hpH + opts.powH + 2
	f:SetSize(opts.width, h)
	f:SetAttribute("unit", unit)
	f:SetAttribute("*type1", "target")
	f:SetAttribute("*type2", "togglemenu")
	f:RegisterForClicks("AnyUp")
	f:SetMovable(true)
	f:SetClampedToScreen(true)

	local bg = A.Panel(f, 0.95)
	bg:SetAllPoints()

	-- Bars area, leaving room for a square portrait on one side
	local area = CreateFrame("Frame", nil, f)
	area:SetPoint("TOP")
	area:SetPoint("BOTTOM")
	if opts.portrait == "LEFT" then
		area:SetPoint("LEFT", h + 2, 0)
		area:SetPoint("RIGHT")
	elseif opts.portrait == "RIGHT" then
		area:SetPoint("LEFT")
		area:SetPoint("RIGHT", -(h + 2), 0)
	else
		area:SetPoint("LEFT")
		area:SetPoint("RIGHT")
	end

	if opts.portrait then
		local p = f:CreateTexture(nil, "ARTWORK")
		p:SetSize(h, h)
		p:SetPoint(opts.portrait)
		p:SetTexCoord(0.14, 0.86, 0.14, 0.86)
		f.portrait = p
		local div = f:CreateTexture(nil, "OVERLAY")
		div:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 1)
		div:SetWidth(2)
		div:SetPoint("TOP")
		div:SetPoint("BOTTOM")
		div:SetPoint(opts.portrait == "LEFT" and "LEFT" or "RIGHT", p,
			opts.portrait == "LEFT" and "RIGHT" or "LEFT", 0, 0)

		-- raid mark, above the frame's border (level + 8)
		local over = CreateFrame("Frame", nil, f)
		over:SetAllPoints()
		over:SetFrameLevel(f:GetFrameLevel() + 10)
		f.raid = over:CreateTexture(nil, "OVERLAY")
		f.raid:SetSize(22, 22)
		f.raid:SetPoint("CENTER", p, "TOP", 0, 0)
		f.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
		f.raid:Hide()

		f.combat = f:CreateTexture(nil, "OVERLAY")
		f.combat:SetSize(16, 16)
		f.combat:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -1, 1)
		f.combat:SetTexture("Interface\\Icons\\Ability_DualWield")
		f.combat:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		f.combat:Hide()
	end

	f.area = area
	-- Name strip
	local strip = CreateFrame("Frame", nil, area)
	f.strip = strip
	strip:SetPoint("TOPLEFT")
	strip:SetPoint("TOPRIGHT")
	strip:SetHeight(opts.nameH)
	A.Parchment(strip)
	f.name = strip:CreateFontString(nil, "OVERLAY")
	A.SetNameFont(f.name, A.FONT_BODY, A.FS(opts.nameFont or (opts.nameH >= 16 and 12 or 10)), "")
	f.name:SetPoint("LEFT", 5, 0)
	f.name:SetWordWrap(false)
	f.name:SetJustifyH("LEFT")
	A.Ink(f.name)
	f.level = strip:CreateFontString(nil, "OVERLAY")
	f.level:SetFont(A.FONT_BODY, A.FS(opts.nameFont or (opts.nameH >= 16 and 12 or 10)), "")
	f.level:SetPoint("RIGHT", -5, 0)
	A.Ink(f.level)
	f.name:SetPoint("RIGHT", f.level, "LEFT", -4, 0)
	rule(area, strip, nil, true)

	f.hp = newBar(area, opts.hpH, opts.hpFont)
	f.hp:SetStatusBarTexture(A.BLOOD)
	-- the reaction color moves to a thin strip along the top of the bar
	f.hp.react = f.hp:CreateTexture(nil, "ARTWORK", nil, 7)
	f.hp.react:SetPoint("TOPLEFT")
	f.hp.react:SetPoint("TOPRIGHT")
	f.hp.react:SetHeight(2)
	addHealPrediction(f)
	f.hp:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -1)
	f.hp:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, -1)
	rule(area, f.hp, nil, true)

	f.pow = newBar(area, opts.powH, opts.powFont)
	f.pow:SetPoint("TOPLEFT", f.hp, "BOTTOMLEFT", 0, -1)
	f.pow:SetPoint("TOPRIGHT", f.hp, "BOTTOMRIGHT", 0, -1)

	-- Gold frame
	local border = A.Frame(f, opts.compact and 13 or 16)
	border:SetPoint("TOPLEFT", -4, 4)
	border:SetPoint("BOTTOMRIGHT", 4, -4)
	border:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	border:SetFrameLevel(f:GetFrameLevel() + 8)
	f.border = border

	if not opts.parent then frames[key] = f end   -- party members move with their group frame
	return f
end

---------------------------------------------------------------------------
-- Updates
---------------------------------------------------------------------------
local CLASSIFICATION = { elite = "Elite", rareelite = "Rare Elite", rare = "Rare", worldboss = "Boss" }

local function updateName(f)
	local u = f.unit
	-- characters have two names here; UnitName's second value is the last one
	local name, last = UnitName(u)
	if A.db.ufFullNames ~= false and readable(last) and last ~= "" and flag(UnitIsPlayer, u) then
		local ok, full = pcall(function() return name .. " " .. last end)
		if ok then name = full end
	end
	if name == nil or not pcall(f.name.SetText, f.name, name) then f.name:SetText("") end
	-- players: name in their class color
	local cc = flag(UnitIsPlayer, u) and classColor(u)
	if A.DarkStrips() then
		-- dark name strip: plain white reads best (darkened class colors vanished)
		f.name:SetTextColor(1, 1, 1)
	elseif cc then
		local ink = inkOnPaper(cc)
		f.name:SetTextColor(ink[1], ink[2], ink[3])
	else
		f.name:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
	end

	local lvl = UnitLevel(u)
	local tag = ""
	if f.key ~= "player" then
		local c = flag(UnitClassification, u)
		if c and CLASSIFICATION[c] then tag = CLASSIFICATION[c] .. " " end
	end
	if readable(lvl) then
		if lvl < 0 then
			f.level:SetText(tag .. "??")
			local r = A.C.hostile
			if A.DarkStrips() then f.level:SetTextColor(1, 0.4, 0.35) else f.level:SetTextColor(r[1] * 0.85, r[2] * 0.85, r[3] * 0.85) end
		else
			f.level:SetText(tag .. lvl)
			local c = f.key ~= "player" and GetCreatureDifficultyColor and GetCreatureDifficultyColor(lvl)
			if c then
				-- darkened for ink on paper; flat themes have dark strips, so full color there
				local k = A.DarkStrips() and 1 or 0.62
				f.level:SetTextColor(c.r * k, c.g * k, c.b * k)
			else
				f.level:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
			end
		end
	elseif lvl == nil or tag ~= "" or not pcall(f.level.SetText, f.level, lvl) then
		f.level:SetText(tag)
	end
end

local function updateHealth(f)
	updateHeal(f)
	local u = f.unit
	local cur, max = UnitHealth(u), UnitHealthMax(u)
	local c = healthColor(u, f.key)
	if c == REACTION.tapped then
		-- someone else tagged it: the whole bar goes grey
		f.hp:SetStatusBarColor(c[1], c[2], c[3])
		f.hp.react:SetColorTexture(c[1], c[2], c[3], 1)
	else
		f.hp:SetStatusBarColor(BLOOD[1], BLOOD[2], BLOOD[3])
		f.hp.react:SetColorTexture(c[1], c[2], c[3], 1)
	end
	setValues(f.hp, cur, max)

	local state
	if flag(UnitIsConnected, u) == false then state = "Offline"
	elseif flag(UnitIsGhost, u) then state = "Ghost"
	elseif flag(UnitIsDead, u) then state = "Dead" end
	if state then
		f.hp.left:SetText(state)
		f.hp.right:SetText("")
		setValues(f.hp, 0, 1)
		return
	end
	valueText(f.hp.left, cur, max, f.opts.compact)
	percentText(f.hp.right, u, cur, max, false)
end

local function updatePower(f)
	local u = f.unit
	local cur, max = UnitPower(u), UnitPowerMax(u)
	local c = powerColor(u)
	f.pow:SetStatusBarColor(c[1], c[2], c[3])
	setValues(f.pow, cur, max)
	local none = readable(max) and max == 0
	if not none then
		local ok, z = pcall(function() return max == 0 end)
		none = ok and z
	end
	-- learn it per mob: out of combat the numbers are readable, in combat they
	-- often aren't; what a mob had before still holds then
	if not flag(UnitIsPlayer, u) then
		local name = flag(UnitName, u)
		local known = A.db.noPower or {}
		A.db.noPower = known
		if name then
			if readable(max) then
				known[name] = (max == 0) or nil
			elseif known[name] then
				none = true
			end
		end
	end
	if not none and not flag(UnitIsPlayer, u) then
		-- NPC class says it: warriors and rogues (beasts count as warriors) never
		-- have mana on this world, even when the numbers are hidden
		local _, class = UnitClass(u)
		if readable(class) and (class == "WARRIOR" or class == "ROGUE") then none = true end
		-- and mobs never fill rage or energy here (this client reports beasts as rage)
		local _, token = UnitPowerType(u)
		if readable(token) and (token == "RAGE" or token == "ENERGY") then none = true end
	end
	if not none and not flag(UnitIsPlayer, u) then
		-- NPCs without mana (most beasts and melee mobs) report power type mana with max 0;
		-- when the numbers are hidden, a 0% bar that never moves is the giveaway
		local ok, p = pcall(UnitPowerPercent or function() return nil end, u, nil, false)
		none = ok and readable(p) and p == 0 and select(2, UnitPowerType(u)) == "MANA"
	end
	-- no power at all: drop the bar, the health bar takes its room
	if f.key ~= "player" and f.opts.hpH then
		if none and not f.powHidden then
			f.powHidden = true
			f.pow:Hide()
			f.hp:SetHeight(f.opts.hpH + f.opts.powH + 1)
		elseif not none and f.powHidden then
			f.powHidden = false
			f.hp:SetHeight(f.opts.hpH)
			f.pow:Show()
		end
	end
	if none then
		f.pow.left:SetText("")
		f.pow.right:SetText("")
		return
	end
	if f.opts.compact then
		f.pow.left:SetText("")
		f.pow.right:SetText("")
	else
		valueText(f.pow.left, cur, max, false)
		percentText(f.pow.right, u, cur, max, true)
	end
end

local function updatePortrait(f)
	if not f.portrait then return end
	SetPortraitTexture(f.portrait, f.unit)
end

local function updateRaidIcon(f)
	if not f.raid then return end
	local ok, i = pcall(GetRaidTargetIndex, f.unit)
	-- the number can be hidden from us (secret): the client then picks the icon
	-- out of the sheet (4 x 4) itself
	local shown = false
	if ok and (secret(i) or i) then
		shown = f.raid.SetSpriteSheetCell ~= nil and pcall(f.raid.SetSpriteSheetCell, f.raid, i, 4, 4)
		if not shown and readable(i) then
			SetRaidTargetIconTexture(f.raid, i)
			shown = true
		end
	end
	f.raid:SetShown(shown)
end

local function updateAll(f)
	if not UnitExists(f.unit) then return end
	updateName(f)
	updateHealth(f)
	updatePower(f)
	updatePortrait(f)
	updateRaidIcon(f)
	if f.UpdateExtra then f:UpdateExtra() end
end

local UNIT_EVENTS = {
	UNIT_HEALTH = updateHealth, UNIT_MAXHEALTH = updateHealth, UNIT_CONNECTION = updateHealth,
	UNIT_FACTION = updateHealth, UNIT_HEAL_PREDICTION = updateHeal,
	UNIT_POWER_UPDATE = updatePower, UNIT_POWER_FREQUENT = updatePower, UNIT_MAXPOWER = updatePower,
	UNIT_DISPLAYPOWER = updatePower,
	UNIT_NAME_UPDATE = updateName, UNIT_LEVEL = updateName, UNIT_CLASSIFICATION_CHANGED = updateName,
	-- UNIT_PORTRAIT_UPDATE is the one that fires once the client has the face
	-- loaded; at login that is after PLAYER_ENTERING_WORLD
	UNIT_PORTRAIT_UPDATE = updatePortrait, UNIT_PORTRAIT_MODEL_UPDATE = updatePortrait,
	UNIT_MODEL_CHANGED = updatePortrait,
}

local function wire(f)
	for e in pairs(UNIT_EVENTS) do pcall(f.RegisterUnitEvent, f, e, f.unit) end
	f:RegisterEvent("RAID_TARGET_UPDATE")
	-- after a reload the group and target are already there: no roster or target
	-- event comes, and the frame, shown from the start, gets no OnShow either
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	if f.portrait then pcall(f.RegisterEvent, f, "PORTRAITS_UPDATED") end
	f:SetScript("OnEvent", function(self, event, ...)
		local fn = UNIT_EVENTS[event]
		if fn then fn(self)
		elseif event == "RAID_TARGET_UPDATE" then updateRaidIcon(self)
		elseif event == "PORTRAITS_UPDATED" then updatePortrait(self)
		else
			updateAll(self)
			-- once more when the client has everyone's data
			if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(1, function() updateAll(self) end) end
		end
	end)
	f:HookScript("OnShow", updateAll)
	f:SetScript("OnEnter", function(self)
		if A.UnitTipsHidden() then return end
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
end

---------------------------------------------------------------------------
-- Player extras: campfire, PvP, combat icon
---------------------------------------------------------------------------
-- Campfire: warm firelight on the portrait while you rest by a fire ("Campfire
-- Nearby", or Cozy Fire): orange firelight rising from the bottom edge, a hot
-- ember rim, sparks drifting up, all flickering; the buff's icon in the corner.
local CAMPFIRE = { "^Campfire Nearby$", "^Cozy Fire$" }

local function buildCampfire(f)
	local p = f.portrait
	if not p then return end
	-- one holder so the whole fire flickers together
	local fire = CreateFrame("Frame", nil, f)
	fire:SetAllPoints(p)
	fire:SetFrameLevel(f:GetFrameLevel() + 4)
	fire:SetClipsChildren(true)

	-- firelight from below: plain color bands, deep orange at the bottom fading out
	-- (placed and sized in layout below, like everything that follows the portrait's size)
	local BANDS, bands = 10, {}
	for i = 1, BANDS do
		local t = fire:CreateTexture(nil, "OVERLAY")
		bands[i] = t
		local frac = (i - 1) / BANDS
		local k = 1 - frac
		t:SetColorTexture(1, 0.28 + 0.35 * frac, 0.04, 0.5 * k * k)
	end
	-- ember edge: thin hot lines along the sides and bottom
	local function line(p1, p2, w, h)
		local t = fire:CreateTexture(nil, "OVERLAY", nil, 1)
		t:SetPoint(p1); t:SetPoint(p2)
		if w then t:SetWidth(w) end
		if h then t:SetHeight(h) end
		t:SetColorTexture(1, 0.45, 0.1, 0.7)
		return t
	end
	line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
	local l = line("BOTTOMLEFT", "LEFT", 1)
	local r = line("BOTTOMRIGHT", "RIGHT", 1)

	-- flicker: uneven steps, so it never reads as a plain pulse
	local fl = fire:CreateAnimationGroup()
	fl:SetLooping("REPEAT")
	local steps = { { 1, 0.7, 0.18 }, { 0.7, 0.95, 0.12 }, { 0.95, 0.78, 0.22 }, { 0.78, 1, 0.16 }, { 1, 0.85, 0.1 }, { 0.85, 1, 0.2 } }
	for i, st in ipairs(steps) do
		local an = fl:CreateAnimation("Alpha")
		an:SetFromAlpha(st[1]); an:SetToAlpha(st[2]); an:SetDuration(st[3]); an:SetOrder(i)
	end

	-- sparks: tiny embers drifting up and fading, each on its own rhythm
	local sparks = {}
	local SPARK = { { 0.25, 1.6, 0 }, { 0.6, 2.1, 0.7 }, { 0.8, 1.8, 1.3 }, { 0.4, 2.4, 0.4 }, { 0.15, 2.0, 1.6 } }
	for _, sp in ipairs(SPARK) do
		local e = fire:CreateTexture(nil, "OVERLAY", nil, 2)
		e:SetSize(2, 2)
		e:SetColorTexture(1, 0.75, 0.3, 1)
		local g = e:CreateAnimationGroup()
		g:SetLooping("REPEAT")
		local up = g:CreateAnimation("Translation")
		up:SetDuration(sp[2]); up:SetStartDelay(sp[3])
		local fade = g:CreateAnimation("Alpha")
		fade:SetFromAlpha(1); fade:SetToAlpha(0)
		fade:SetDuration(sp[2]); fade:SetStartDelay(sp[3])
		g.dot, g.at, g.up, g.drift = e, sp[1], up, math.random(-4, 4)
		sparks[#sparks + 1] = g
	end

	-- again whenever the frame gets a new size (resizeFrame)
	local function layout()
		local W, H = p:GetSize()
		for i, t in ipairs(bands) do
			local y = H * 0.6 * (i - 1) / BANDS
			t:SetPoint("BOTTOMLEFT", fire, "BOTTOMLEFT", 0, y)
			t:SetPoint("BOTTOMRIGHT", fire, "BOTTOMRIGHT", 0, y)
			t:SetHeight(H * 0.6 / BANDS + 1)
		end
		l:SetPoint("TOPLEFT", fire, "LEFT", 0, -H * 0.1)
		r:SetPoint("TOPRIGHT", fire, "RIGHT", 0, -H * 0.1)
		for _, g in ipairs(sparks) do
			g.dot:SetPoint("BOTTOM", fire, "BOTTOMLEFT", W * g.at, 2)
			g.up:SetOffset(g.drift, H * 0.7)
		end
	end
	layout()
	f.layoutCampfire = layout

	local icon = fire:CreateTexture(nil, "OVERLAY", nil, 3)   -- above the firelight
	icon:SetSize(14, 14)
	icon:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 2, 2)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	local function show(on, tex)
		fire:SetShown(on); icon:SetShown(on)
		if on then
			if tex then icon:SetTexture(tex) end
			if not fl:IsPlaying() then fl:Play() end
			for _, g in ipairs(sparks) do if not g:IsPlaying() then g:Play() end end
		else
			fl:Stop()
			for _, g in ipairs(sparks) do g:Stop() end
		end
	end
	show(false)

	local function update()
		local unsure = false
		for i = 1, 40 do
			local d, blocked = A.AuraByIndex("player", i, "HELPFUL")
			if blocked then unsure = true break end
			if not d then break end
			local ok, hit = pcall(function()
				for _, pat in ipairs(CAMPFIRE) do if d.name:find(pat) then return true end end
			end)
			if not ok then unsure = true
			elseif hit then show(true, d.icon) return end
		end
		if not unsure then show(false) end   -- names hidden right now: keep it as it is
	end
	local ev = CreateFrame("Frame", nil, f)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", update)
	update()
end

-- PvP flag: the faction badge on the portrait's top-left corner while you are
-- flagged (the free-for-all badge in FFA zones). Hover it for the time left.
local function buildPvP(f)
	local p = f.portrait
	if not p then return end
	local b = CreateFrame("Frame", nil, f)
	b:SetSize(24, 24)
	b:SetPoint("CENTER", p, "TOPLEFT", 3, -3)
	b:SetFrameLevel(f:GetFrameLevel() + 6)
	if A.OwnArt() and f.border then
		-- these frames are thick: on their very corner, above them, instead of half under
		b:SetSize(20, 20)
		b:ClearAllPoints()
		b:SetPoint("CENTER", f.border, "TOPLEFT", 3, -5)
		b:SetFrameLevel(f:GetFrameLevel() + 10)
		b:SetScript("OnShow", function() f.border.SetBadged(true) end)
		b:SetScript("OnHide", function() f.border.SetBadged(false) end)
		f.border.SetBadged(b:IsShown())
	end
	local t = b:CreateTexture(nil, "OVERLAY")
	t:SetAllPoints()
	t:SetTexCoord(0, 0.62, 0, 0.62)   -- the badge sits in the art's top-left
	b:EnableMouse(true)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(UnitIsPVPFreeForAll("player") and "Free-for-all PvP" or "PvP flagged", 1, 0.82, 0.4)
		local ms = GetPVPTimer and GetPVPTimer()
		if ms and ms > 0 and ms < 301000 then
			GameTooltip:AddLine(format("Ends in %d:%02d unless you fight", math.floor(ms / 60000), math.floor(ms / 1000) % 60), 0.9, 0.9, 0.9)
		elseif IsPVPTimerRunning and not IsPVPTimerRunning() then
			GameTooltip:AddLine("Stays on (toggled on, or in hostile territory)", 0.9, 0.9, 0.9)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	local function update()
		if A.Hidden("pvpicon") then b:Hide() return end
		local ok, ffa, on, faction = pcall(function()
			return UnitIsPVPFreeForAll("player"), UnitIsPVP("player"), UnitFactionGroup("player")
		end)
		if not ok then return end
		if ffa then
			t:SetTexture("Interface\\TargetingFrame\\UI-PVP-FFA"); b:Show()
		elseif on and (faction == "Alliance" or faction == "Horde") then
			t:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. faction); b:Show()
		else
			b:Hide()
		end
	end
	local ev = CreateFrame("Frame", nil, f)
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("PLAYER_FLAGS_CHANGED")
	ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_FACTION", "player")
	ev:SetScript("OnEvent", update)
	update()
	A.UpdatePvPIcon = update
end

local function playerExtras(f)
	buildCampfire(f)
	buildPvP(f)
	local ev = CreateFrame("Frame", nil, f)
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, e)
		local fight = e == "PLAYER_REGEN_DISABLED"
		f.combat:SetShown(fight and not A.Hidden("combaticon"))
		local c = fight and { 1, 0.45, 0.3 } or A.C.gold
		f.border:SetBackdropBorderColor(c[1], c[2], c[3], 1)
	end)
end

---------------------------------------------------------------------------
-- Target and focus extras: cast bar, auras. f.changed: the event for "another unit now".
---------------------------------------------------------------------------
local AURAS = { target = { sz = 24, max = 12 }, focus = { sz = 20, max = 8 } }   -- icon size, how many
local AURA_CAP = 16                -- the slider's top: buttons made up front
local auraRows = {}                -- [frame key] = function: lay the row out again and refill it
local function refreshAuras() for _, fn in pairs(auraRows) do fn() end end

local function buildCastBar(f)
	local cb = CreateFrame("StatusBar", nil, f)
	cb:SetStatusBarTexture(A.BAR)
	cb:SetHeight(14)
	-- above the frame, clear of the raid mark (11px over the portrait): below are
	-- the auras, and the class panel reaches under the frame.
	-- Iron: icon at the frame's left edge, then the casing (its finials reach
	-- ~27px past the bar), ending just inside the frame's right edge.
	cb:SetPoint("BOTTOMLEFT", f, "TOPLEFT", A.Iron() and 54 or 18, 14)
	cb:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", A.Iron() and -28 or 0, 14)
	f.castBar = cb
	cb:SetMinMaxValues(0, 1)
	local bg = cb:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(BAR_BG[1], BAR_BG[2], BAR_BG[3], 1)
	cb.icon = cb:CreateTexture(nil, "ARTWORK")
	cb.icon:SetSize(14, 14)
	cb.icon:SetPoint("RIGHT", cb, "LEFT", -2, 0)
	cb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	cb.text = cb:CreateFontString(nil, "OVERLAY")
	cb.text:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	cb.text:SetPoint("LEFT", 4, 0)
	cb.text:SetPoint("RIGHT", -4, 0)
	cb.text:SetJustifyH("LEFT")
	if A.Iron() then
		A.BarCase(cb, nil, 14)
		local ie = A.Frame(cb, 8, true)
		ie:SetPoint("TOPLEFT", cb.icon, "TOPLEFT", -3, 3)
		ie:SetPoint("BOTTOMRIGHT", cb.icon, "BOTTOMRIGHT", 3, -3)
		cb.icon:ClearAllPoints()
		cb.icon:SetPoint("TOPLEFT", cb, "TOPLEFT", -50, 0)   -- 4px in from the frame's left edge
	else
		local edge = A.Frame(cb, 8, true)
		edge:SetPoint("TOPLEFT", cb.icon, "TOPLEFT", -3, 3)
		edge:SetPoint("BOTTOMRIGHT", 3, -3)
	end
	A.CastExtras(cb, 10)
	cb:Hide()

	local unit = f.unit
	local function start(channel)
		local name, _, tex, s, e, notInt
		if channel then
			name, _, tex, s, e, _, notInt = UnitChannelInfo(unit)
		else
			name, _, tex, s, e, _, _, notInt = UnitCastingInfo(unit)
		end
		if not name then return false end
		cb.s, cb.e, cb.channel = s, e, channel
		cb.t0, cb.est, cb.timer, cb.dur = GetTime(), nil, false, nil
		-- this client hands out the target's cast times as secret values: let
		-- the status bar run the timer itself from a duration object if it can
		local durFn = channel and UnitChannelDuration or UnitCastingDuration
		if cb.SetTimerDuration and durFn then
			local ok, d = pcall(durFn, unit)
			if ok and d then
				cb.dur = d
				local dir = Enum.StatusBarTimerDirection
				local interp = Enum.StatusBarInterpolation
				cb.timer = pcall(cb.SetTimerDuration, cb, d,
					interp and interp.Immediate or 0,
					dir and (channel and dir.RemainingTime or dir.ElapsedTime) or nil) and true or false
			end
		end
		-- last resort: the spell's listed cast time, timed from now
		if not cb.timer then
			local ok, info = pcall(C_Spell.GetSpellInfo, name)
			if ok and info then
				pcall(function() if info.castTime > 0 then cb.est = info.castTime end end)
			end
		end
		pcall(cb.text.SetText, cb.text, name)
		pcall(cb.icon.SetTexture, cb.icon, tex)
		A.EndKick(cb)
		A.PaintKickable(cb, notInt)
		cb:Show()
		return true
	end
	local function refresh(_, e, _, _, spellID, by)
		if e == f.changed then A.EndKick(cb) end
		if not (start(false) or start(true) or cb.kickEnds) then cb:Hide() end
		if A.IsKick(e, by) then A.ShowKick(cb, unit, spellID, by) end
	end
	cb:SetScript("OnUpdate", function(self)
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
				v = math.max(0, math.min(1, v))
			else
				-- no timing at all: an easing fill that shows the cast is live
				v = 1 - math.exp(-el / 1.2)
				if self.channel then v = 1 - v end
			end
			self:SetValue(v)
			return
		end
		if v > 1.05 or v < -0.05 then self:Hide() return end
		self:SetValue(v)
	end)

	local ev = CreateFrame("Frame", nil, f)
	for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
	                     "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
	                     "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
	                     "UNIT_SPELLCAST_CHANNEL_UPDATE",
	                     "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
		pcall(ev.RegisterUnitEvent, ev, e, unit)
	end
	ev:RegisterEvent(f.changed)
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", refresh)
end

local function buildAuras(f)
	local cfg = AURAS[f.key]
	local row = CreateFrame("Frame", nil, f)
	row:SetPoint("TOPLEFT", f, "BOTTOMLEFT", -2, -8)
	row.buttons = {}
	f.auraButtons = row.buttons

	for i = 1, AURA_CAP do
		local b = CreateFrame("Frame", nil, row)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local be = A.Frame(b, 8, true)
		be:SetAllPoints()
		be:SetFrameLevel(b:GetFrameLevel() + 2)
		b.edge = be
		b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		b.cd:SetAllPoints(b.icon)
		b.cd:SetReverse(true)
		-- countdown numbers do not fit 24px icons; they ran into each other
		if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
		if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end
		b.count = b:CreateFontString(nil, "OVERLAY")
		b.count:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
		b.count:SetPoint("BOTTOMRIGHT", -1, 1)
		b:EnableMouse(true)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
			if self.auraID and GameTooltip.SetUnitAuraByAuraInstanceID then
				pcall(GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip, f.unit, self.auraID)
			end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:Hide()
		row.buttons[i] = b
	end
	local function layout()
		row:SetSize(math.max(1, cfg.max) * (cfg.sz + 3), cfg.sz)
		for i, b in ipairs(row.buttons) do
			b:SetSize(cfg.sz, cfg.sz)
			b:ClearAllPoints()
			b:SetPoint("LEFT", (i - 1) * (cfg.sz + 3), 0)
			b.edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
		end
	end
	layout()

	-- Rows the client fills itself (works in combat, where reading auras is refused).
	-- Enemies: your debuffs, then other people's, smaller, then buffs, the ones to purge
	-- with a blue edge. Friends: debuffs, edged in their type's color, then buffs.
	local function size(g)
		local sz = g.small and math.floor(cfg.sz * 0.8 + 0.5) or cfg.sz
		return sz, sz, (not g.setting or A.db[g.setting] ~= false) and cfg.max or 0
	end
	local function mk(groups)
		for _, g in ipairs(groups) do g.w, g.h, g.max = size(g) end
		local c = A.AuraContainer(row, { groups = groups, anchor = "TOPLEFT", down = true,
			lineSize = f:GetWidth() + 4, tooltip = true, numbers = false, countSize = 10 })
		if not c then return end
		c:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
		function c.refit()
			pcall(c.SetFlowLayoutMaximumLineSize, c, f:GetWidth() + 4)
			for _, g in ipairs(groups) do c.oxSizeGroup(g, size(g)) end
		end
		return c
	end
	local harmRow = mk({
		{ key = "mine", filter = "HARMFUL|PLAYER" },
		{ key = "others", filter = "HARMFUL|!PLAYER", small = true, setting = "ufOthersDebuffs" },
		{ key = "buffs", filter = "HELPFUL", dispel = true, groupGap = 10, setting = "ufEnemyBuffs" },
	})
	local helpRow = mk({
		{ key = "debuffs", filter = "HARMFUL", dispel = true, setting = "ufFriendDebuffs" },
		{ key = "buffs", filter = "HELPFUL", groupGap = 10 },
	})

	-- Preview: made-up ones in the same order and sizes
	function f.sampleRow(d)
		local n, x = 0, 0
		local function put(list, gap, small, magic)
			for i, icon in ipairs(list or {}) do
				if i > cfg.max or n >= AURA_CAP then return end
				local sz = small and math.floor(cfg.sz * 0.8 + 0.5) or cfg.sz
				if i == 1 and x > 0 then x = x + gap end
				n = n + 1
				local b = row.buttons[n]
				b:SetSize(sz, sz)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", x, 0)
				x = x + sz + 3
				local c = magic and A.DispelColor("Magic")
				if c then b.edge:SetBackdropBorderColor(c.r, c.g, c.b, 1) end
				b.icon:SetTexture("Interface\\Icons\\" .. icon)
				b.auraID = nil
				b.count:SetText("")
				b.cd:SetCooldown(GetTime() - n, 20 + n)
				b:Show()
			end
		end
		layout()
		for _, b in ipairs(row.buttons) do b:Hide() end
		put(d.auras, 0)
		if A.db.ufOthersDebuffs ~= false then put(d.others, 0, true) end
		if A.db.ufEnemyBuffs ~= false then put(d.buffs, 10, false, true) end
	end

	local function update(_, event)
		-- the client keeps its own rows up to date; only a new target needs us
		if harmRow and helpRow and event == "UNIT_AURA" then return end
		local unit = f.unit
		local hostile = flag(UnitCanAttack, "player", unit)
		local filter = (hostile == false) and "HELPFUL" or "HARMFUL"   -- yours picked below (A.MyDebuff)
		if harmRow and helpRow then
			for i = 1, AURA_CAP do row.buttons[i]:Hide() end
			local exists = UnitExists(unit)
			harmRow.oxSetUnit(exists and filter == "HARMFUL" and unit or nil)
			helpRow.oxSetUnit(exists and filter == "HELPFUL" and unit or nil)
			return
		end
		local shown = 0
		if UnitExists(unit) and C_UnitAuras then
			for _, data in ipairs((A.UnitAuras(unit, filter, 40))) do
				if shown >= cfg.max then break end
				if filter == "HELPFUL" or A.MyDebuff(data) then
				shown = shown + 1
				local b = row.buttons[shown]
				pcall(b.icon.SetTexture, b.icon, data.icon)
				b.auraID = data.auraInstanceID
				if not pcall(function()
					b.count:SetText(data.applications > 1 and data.applications or "")
				end) then b.count:SetText("") end
				-- timer: exact when readable, else a duration object (in combat)
				local timed = false
				if C_UnitAuras.GetAuraDuration and data.auraInstanceID and b.cd.SetCooldownFromDurationObject then
					local okD, dur = pcall(C_UnitAuras.GetAuraDuration, unit, data.auraInstanceID)
					if okD and dur then timed = pcall(b.cd.SetCooldownFromDurationObject, b.cd, dur, true) end
				end
				if not timed and not pcall(function()
					if data.duration > 0 then
						b.cd:SetCooldown(data.expirationTime - data.duration, data.duration)
					else
						b.cd:Clear()
					end
				end) then b.cd:Clear() end
				b:Show()
				end
			end
		end
		for i = shown + 1, AURA_CAP do row.buttons[i]:Hide() end
	end

	local ev = CreateFrame("Frame", nil, f)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", f.unit)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_FACTION", f.unit)   -- friend turned enemy: a duel, mind control
	ev:RegisterEvent(f.changed)
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")

	-- adjustments: new icon size / count, applied to what's on screen; the client
	-- refuses that in combat, so then it waits for the end of the fight
	local function refit()
		if InCombatLockdown() then ev:RegisterEvent("PLAYER_REGEN_ENABLED") return end
		ev:UnregisterEvent("PLAYER_REGEN_ENABLED")
		for _, c in ipairs({ harmRow or false, helpRow or false }) do
			if c then c.refit() end
		end
	end
	ev:SetScript("OnEvent", function(self, event)
		if event == "PLAYER_REGEN_ENABLED" then refit() end
		update(self, event)
	end)
	auraRows[f.key] = function()
		layout()
		refit()
		update()
	end
end

---------------------------------------------------------------------------
-- Retire Blizzard's frames
---------------------------------------------------------------------------
local function retireBlizzard()
	-- The cast bar can hang off the player frame; keep it alive.
	if PlayerCastingBarFrame and PlayerCastingBarFrame:GetParent() == PlayerFrame then
		PlayerCastingBarFrame:SetParent(UIParent)
	end
	local list = { PlayerFrame, TargetFrame, PetFrame }   -- (no gaps: ipairs stops at one)
	if ComboFrame then list[#list + 1] = ComboFrame end
	if FocusFrame and A.db.focusFrame ~= false then list[#list + 1] = FocusFrame end
	for _, fr in ipairs(list) do
		if fr then
			fr:UnregisterAllEvents()
			A.Retire(fr)
		end
	end
end

-- Blizzard's party frames (both kinds: portraits and "raid-style"); raid frames stay.
local function retireBlizzardParty()
	local list = { PartyFrame, CompactPartyFrame }
	for i = 1, 4 do list[#list + 1] = _G["PartyMemberFrame" .. i] end
	for _, fr in pairs(list) do
		if fr and not fr.oxRetired then
			pcall(fr.UnregisterAllEvents, fr)
			A.Retire(fr)
		end
	end
end

---------------------------------------------------------------------------
-- Positions and move mode
---------------------------------------------------------------------------
local lift = 0   -- room for the debuffs on top of the target frame (Debuffs.lua)
local function place(f)
	local p = A.db.pos[f.key] or DEFAULT_POS[f.key]
	f:ClearAllPoints()
	f:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4],
		p[5] + (f.key == "focus" and not A.db.pos.focus and lift or 0))
end

-- The focus frame, over the target frame unless you moved it, goes up by that much.
local liftLater
function A.LiftFocus(h)
	if h == lift and not liftLater then return end
	lift = h
	if not frames.focus or A.moving then return end
	if not InCombatLockdown() then place(frames.focus) return end
	if liftLater then return end   -- the focus frame can't move in combat
	liftLater = CreateFrame("Frame")
	liftLater:RegisterEvent("PLAYER_REGEN_ENABLED")
	liftLater:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		liftLater = nil
		place(frames.focus)
	end)
end

local LABEL = { player = "Player", target = "Target", tot = "Target of target", focus = "Focus", pet = "Pet", party = "Party" }

-- One handle each in the shared move mode (Core); hidden units show empty while unlocked.
local function registerMovers()
	for key, f in pairs(frames) do
		A.RegisterMover({
			key = key, label = LABEL[key] or key, target = f,
			place = function() place(f) end,
			onUnlock = f.onUnlock or (key ~= "player" and function() UnregisterUnitWatch(f); f:Show() end) or nil,
			onLock = f.onLock or (key ~= "player" and function() RegisterUnitWatch(f) end) or nil,
		})
	end
end

---------------------------------------------------------------------------
-- Party: four small frames stacked under each other, in the same look. Hidden
-- in raids (Blizzard's raid frames take over there). Each member shows their
-- debuffs to the right and fades when out of range.
---------------------------------------------------------------------------
local PARTY = { width = 180, portrait = "LEFT", nameH = 14, hpH = 20, powH = 6, hpFont = 11, powFont = 8, compact = true }
local PARTY_GAP = 14            -- between frames, room for both frames' borders
local DEBUFFS, DEBUFF_SZ = 4, 22
local partyRows = {}               -- each member's debuff row, for live resizing

local function layoutDebuffs(row)
	row:SetSize(DEBUFFS * (DEBUFF_SZ + 3), DEBUFF_SZ)
	for i, b in ipairs(row.buttons) do
		b:SetSize(DEBUFF_SZ, DEBUFF_SZ)
		b:ClearAllPoints()
		b:SetPoint("LEFT", (i - 1) * (DEBUFF_SZ + 3), 0)
	end
	if row.filled then row.filled.oxResize(DEBUFF_SZ, DEBUFF_SZ, DEBUFFS) end
end

local function partyDebuffs(f)
	local row = CreateFrame("Frame", nil, f)
	row:SetPoint("LEFT", f, "RIGHT", 10, 0)
	row.buttons = {}
	partyRows[#partyRows + 1] = row
	for i = 1, DEBUFFS do
		local b = CreateFrame("Frame", nil, row)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.edge = A.Frame(b, 8, true)
		b.edge:SetAllPoints()
		b.edge:SetFrameLevel(b:GetFrameLevel() + 2)
		b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		b.cd:SetAllPoints(b.icon)
		b.cd:SetReverse(true)
		if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
		if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end
		b.count = b:CreateFontString(nil, "OVERLAY")
		b.count:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
		b.count:SetPoint("BOTTOMRIGHT", -1, 1)
		b:EnableMouse(true)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
			if self.auraID and GameTooltip.SetUnitAuraByAuraInstanceID then
				pcall(GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip, f.unit, self.auraID)
			end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:Hide()
		row.buttons[i] = b
	end
	-- In combat addon code can't read auras: the client fills this row instead, and
	-- colors it. Out of combat ours shows.
	local c = A.AuraContainer(row, { filter = "HARMFUL", w = DEBUFF_SZ, h = DEBUFF_SZ, max = DEBUFFS,
		anchor = "TOPLEFT", down = true, tooltip = true, numbers = false, countSize = 10, dispel = true })
	if c then c:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0) end
	row.filled = c
	layoutDebuffs(row)

	local filling = false
	local function update(_, event)
		local exists = UnitExists(f.unit)
		-- (the event comes just before the lockdown it announces)
		local fight = event == "PLAYER_REGEN_DISABLED" or InCombatLockdown()
		if c and fight and filling and event == "UNIT_AURA" then return end   -- it keeps itself up to date
		local list, how = {}, nil
		if exists and not (c and fight) then list, how = A.UnitAuras(f.unit, "HARMFUL", 40) end
		-- refused, or only yours: not the whole list
		filling = c ~= nil and exists and (fight or how == nil or how:find("+player", 1, true) ~= nil)
		if c then c.oxSetUnit(filling and f.unit or nil) end
		local shown = 0
		if exists and not filling then
			for _, d in ipairs(list) do
				if shown >= DEBUFFS then break end
				shown = shown + 1
				local b = row.buttons[shown]
				pcall(b.icon.SetTexture, b.icon, d.icon)
				b.auraID = d.auraInstanceID
				if not pcall(function() b.count:SetText(d.applications > 1 and d.applications or "") end) then b.count:SetText("") end
				if not pcall(function()
					if d.duration > 0 then b.cd:SetCooldown(d.expirationTime - d.duration, d.duration) else b.cd:Clear() end
				end) then b.cd:Clear() end
				-- edge in the debuff type's color (magic blue, poison green...), so you see what you can dispel
				local c = A.DispelColor(d.dispelName)
				if c then
					b.edge:SetBackdropBorderColor(c.r, c.g, c.b, 1)
				else
					b.edge:SetBackdropBorderColor(A.C.edge2[1], A.C.edge2[2], A.C.edge2[3], 1)
				end
				b:Show()
			end
		end
		for i = shown + 1, DEBUFFS do row.buttons[i]:Hide() end
	end
	local ev = CreateFrame("Frame", nil, f)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", f.unit)
	ev:RegisterEvent("GROUP_ROSTER_UPDATE")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", update)
	f:HookScript("OnShow", update)
	return row
end

-- Role (tank / healer / damage), when the group has them set: the bare icon inside
-- the portrait's bottom-left corner, above the frame's border.
local ROLE_SZ = 18
local ROLE_ATLAS = {   -- the large icon, else the tiny one
	TANK    = { "groupfinder-icon-role-large-tank", "roleicon-tiny-tank" },
	HEALER  = { "groupfinder-icon-role-large-heal", "roleicon-tiny-healer" },
	DAMAGER = { "groupfinder-icon-role-large-dps", "roleicon-tiny-dps" },
}
local function roleAtlas(role)
	local info = C_Texture and C_Texture.GetAtlasInfo
	for _, atlas in ipairs(role and ROLE_ATLAS[role] or {}) do
		if not info or info(atlas) then return atlas end
	end
end
local function partyRole(f)
	local b = CreateFrame("Frame", nil, f)
	b:SetSize(ROLE_SZ, ROLE_SZ)
	b:SetPoint("BOTTOMLEFT", f.portrait, "BOTTOMLEFT", 0, 0)
	b:SetFrameLevel(f:GetFrameLevel() + 10)
	b:EnableMouse(false)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b:Hide()
	f.role = b
	function f.showRole(role)
		local atlas = roleAtlas(role)
		b:SetShown(atlas ~= nil and pcall(b.icon.SetAtlas, b.icon, atlas))
	end
	function f.updateRole()
		f.showRole(UnitGroupRolesAssigned and flag(UnitGroupRolesAssigned, f.unit))
	end
end

-- Your own buffs on them (heals over time, blessings, shields): up to three small
-- icons in the health bar's top-right corner. The client fills the row itself
-- where it can (that works in combat); else read out of combat.
local PARTY_BUFFS, PARTY_BUFF_SZ = 3, 14
local function partyBuffs(f)
	local c = A.AuraContainer(f.hp, { filter = "HELPFUL|PLAYER", w = PARTY_BUFF_SZ, h = PARTY_BUFF_SZ,
		max = PARTY_BUFFS, anchor = "TOPRIGHT", left = true, down = true, gap = 2, numbers = false, countSize = 8 })
	if c then
		c:SetPoint("TOPRIGHT", f.hp, "TOPRIGHT", -2, -2)
		c:SetFrameLevel(f.hp:GetFrameLevel() + 6)
		local function point() c.oxSetUnit(UnitExists(f.unit) and f.unit or nil) end
		f:HookScript("OnShow", point)
		local ev = CreateFrame("Frame", nil, f)
		ev:RegisterEvent("GROUP_ROSTER_UPDATE")
		ev:RegisterEvent("PLAYER_ENTERING_WORLD")
		ev:SetScript("OnEvent", point)
		return
	end
	local icons = {}
	for i = 1, PARTY_BUFFS do
		local t = f.hp:CreateTexture(nil, "OVERLAY", nil, 6)
		t:SetSize(PARTY_BUFF_SZ, PARTY_BUFF_SZ)
		t:SetPoint("TOPRIGHT", f.hp, "TOPRIGHT", -2 - (i - 1) * (PARTY_BUFF_SZ + 2), -2)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:Hide()
		icons[i] = t
	end
	local function update()
		if InCombatLockdown() then return end   -- refused in combat: keep what shows
		local n = 0
		if UnitExists(f.unit) then
			for _, d in ipairs((A.UnitAuras(f.unit, "HELPFUL|PLAYER", 40))) do
				if n >= PARTY_BUFFS then break end
				n = n + 1
				if not pcall(icons[n].SetTexture, icons[n], d.icon) then n = n - 1 end
			end
		end
		for i = 1, PARTY_BUFFS do icons[i]:SetShown(i <= n) end
	end
	local ev = CreateFrame("Frame", nil, f)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", f.unit)
	ev:RegisterEvent("GROUP_ROSTER_UPDATE")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", update)
	f:HookScript("OnShow", update)
end

-- Made-up buffs and debuffs for the preview. The client's own rows can't be filled
-- by hand, so the buffs get stand-in icons in the same spot. nil clears them.
local function partySampleAuras(f, row)
	local top = CreateFrame("Frame", nil, f.hp)
	top:SetAllPoints()
	top:SetFrameLevel(f.hp:GetFrameLevel() + 6)
	top:Hide()
	local icons = {}
	for i = 1, PARTY_BUFFS do
		local t = top:CreateTexture(nil, "ARTWORK")
		t:SetSize(PARTY_BUFF_SZ, PARTY_BUFF_SZ)
		t:SetPoint("TOPRIGHT", -2 - (i - 1) * (PARTY_BUFF_SZ + 2), -2)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		icons[i] = t
	end
	function f.sampleAuras(buffs, debuffs)
		top:SetShown(buffs ~= nil)
		for i, t in ipairs(icons) do
			local icon = buffs and buffs[i]
			if icon then t:SetTexture("Interface\\Icons\\" .. icon) end
			t:SetShown(icon ~= nil)
		end
		if not debuffs and UnitExists(f.unit) then return end   -- somebody real by now: theirs
		for i, b in ipairs(row.buttons) do
			local d = debuffs and debuffs[i]
			if d then
				local c = A.DispelColor(d[2])
				b.icon:SetTexture("Interface\\Icons\\" .. d[1])
				b.edge:SetBackdropBorderColor(c and c.r or A.C.edge2[1], c and c.g or A.C.edge2[2], c and c.b or A.C.edge2[3], 1)
				b.auraID = nil
				b.count:SetText(d[3] or "")
				b.cd:SetCooldown(GetTime() - i * 2, 20 + i)
			end
			b:SetShown(d ~= nil)
		end
	end
end

-- Ready check: a tick, cross or question mark over each portrait while it runs,
-- fading a few seconds after it ends.
local READY = {
	ready    = READY_CHECK_READY_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-Ready",
	notready = READY_CHECK_NOT_READY_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-NotReady",
	waiting  = READY_CHECK_WAITING_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-Waiting",
}
local function partyReadyCheck(header)
	for _, f in ipairs(header.members) do
		local t = f:CreateTexture(nil, "OVERLAY", nil, 7)
		t:SetSize(26, 26)
		t:SetPoint("CENTER", f.portrait, "CENTER")
		t:Hide()
		f.ready = t
	end
	local fading
	local function paint(final)
		for _, f in ipairs(header.members) do
			local ok, st = pcall(GetReadyCheckStatus, f.unit)
			st = ok and readable(st) and st or nil
			-- when it ends, no answer counts as not ready
			if final and st == "waiting" then st = "notready" end
			if st and READY[st] then
				f.ready:SetTexture(READY[st])
				f.ready:SetAlpha(1)
				f.ready:Show()
			elseif not final then
				f.ready:Hide()
			end
		end
	end
	local ev = CreateFrame("Frame", nil, header)
	ev:RegisterEvent("READY_CHECK")
	ev:RegisterEvent("READY_CHECK_CONFIRM")
	ev:RegisterEvent("READY_CHECK_FINISHED")
	ev:SetScript("OnEvent", function(_, e)
		if not GetReadyCheckStatus then return end
		if e == "READY_CHECK" and fading then fading:Cancel(); fading = nil end
		if e ~= "READY_CHECK_FINISHED" then paint(false) return end
		paint(true)
		fading = C_Timer.NewTimer(6, function()
			fading = nil
			for _, f in ipairs(header.members) do f.ready:Hide() end
		end)
	end)
end

-- Shown while its unit exists. Hidden first, so a unit that is already there
-- (a reload in a group) brings an OnShow, which fills the frame.
local function watch(f)
	f:Hide()
	RegisterUnitWatch(f)
end

local function buildParty()
	local header = CreateFrame("Frame", "OxUI_party", UIParent, "SecureHandlerStateTemplate")
	header.key, header.opts = "party", { compact = true }
	local fh = PARTY.nameH + PARTY.hpH + PARTY.powH + 2
	header:SetSize(PARTY.width, 4 * fh + 3 * PARTY_GAP)
	header:SetMovable(true)
	header:SetClampedToScreen(true)
	header.members = {}
	for i = 1, 4 do
		local o = {}
		for k, v in pairs(PARTY) do o[k] = v end
		o.parent = header
		local f = create("party" .. i, "party" .. i, o)
		f:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -(i - 1) * (fh + PARTY_GAP))
		wire(f)
		f:RegisterEvent("GROUP_ROSTER_UPDATE")
		f:RegisterEvent("PARTY_LEADER_CHANGED")
		-- leader crown on the portrait's top-left
		f.lead = f:CreateTexture(nil, "OVERLAY")
		f.lead:SetSize(14, 14)
		f.lead:SetPoint("CENTER", f.portrait, "TOPLEFT", 2, -2)
		f.lead:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
		f.lead:Hide()
		partyRole(f)
		f:RegisterEvent("PLAYER_ROLES_ASSIGNED")
		function f:UpdateExtra()
			self.lead:SetShown(flag(UnitIsGroupLeader, self.unit) == true)
			self.updateRole()
		end
		local row = partyDebuffs(f)
		partyBuffs(f)
		partySampleAuras(f, row)
		watch(f)
		header.members[i] = f
	end
	partyReadyCheck(header)
	-- the whole group hides in raids
	local vis = "[group:raid] hide; show"
	RegisterStateDriver(header, "visibility", vis)

	-- out of range: faded (the answer may be secret; the frame can take it as is)
	local acc = 0
	header:SetScript("OnUpdate", function(_, el)
		acc = acc + el
		if acc < 0.4 then return end
		acc = 0
		for _, f in ipairs(header.members) do
			if f:IsShown() and UnitExists(f.unit) then
				local ok, inRange, checked = pcall(UnitInRange, f.unit)
				if ok and readable(inRange) and readable(checked) then
					f:SetAlpha((not checked or inRange) and 1 or 0.45)
				elseif ok and f.SetAlphaFromBoolean then
					pcall(f.SetAlphaFromBoolean, f, inRange, 1, 0.45)
				end
			end
		end
	end)

	-- Move frames: show all four (empty) so the group can be placed
	function header.onUnlock()
		UnregisterStateDriver(header, "visibility")
		header:Show()
		for _, f in ipairs(header.members) do UnregisterUnitWatch(f); f:Show() end
	end
	function header.onLock()
		for _, f in ipairs(header.members) do RegisterUnitWatch(f) end
		RegisterStateDriver(header, "visibility", vis)
	end
	frames.party = header
	return header
end

---------------------------------------------------------------------------
-- the adjustment values (A.Tune) for the big and small frames
local function big(portrait, w)
	local T = A.Tune
	return { width = T(w), portrait = portrait, nameH = T("uf.nameH"), hpH = T("uf.hpH"), powH = T("uf.powH"),
	         hpFont = T("uf.hpFont"), powFont = T("uf.powFont"), nameFont = T("uf.nameFont") }
end
local function small()
	local T = A.Tune
	return { width = T("uf.smallW"), nameH = 14, hpH = T("uf.smallHpH"), powH = 5,
	         hpFont = T("uf.smallFont"), powFont = 8, compact = true }
end

local function focusSize()
	local T = A.Tune
	return { width = T("uf.focusW"), portrait = "RIGHT", nameH = 16, hpH = T("uf.focusHpH"), powH = 7,
	         hpFont = T("uf.focusFont"), powFont = 8, nameFont = 11, compact = true }
end

-- New sizes for a frame already built (outside combat: these are secure frames).
local function resizeFrame(f, opts)
	if not f or not f.area then return end
	for k, v in pairs(opts) do f.opts[k] = v end
	opts = f.opts
	local h = opts.nameH + opts.hpH + opts.powH + 2
	f:SetSize(opts.width, h)
	if f.portrait then
		f.portrait:SetSize(h, h)
		if f.layoutCampfire then f.layoutCampfire() end
		f.area:ClearAllPoints()
		f.area:SetPoint("TOP"); f.area:SetPoint("BOTTOM")
		if opts.portrait == "LEFT" then
			f.area:SetPoint("LEFT", h + 2, 0); f.area:SetPoint("RIGHT")
		else
			f.area:SetPoint("LEFT"); f.area:SetPoint("RIGHT", -(h + 2), 0)
		end
	end
	f.strip:SetHeight(opts.nameH)
	f.hp:SetHeight(f.powHidden and opts.hpH + opts.powH + 1 or opts.hpH)   -- no power: its room too
	f.pow:SetHeight(opts.powH)
	local nf = A.FS(opts.nameFont or (opts.nameH >= 16 and 12 or 10))
	A.SetNameFont(f.name, A.FONT_BODY, nf, "")
	f.level:SetFont(A.FONT_BODY, nf, "")
	for _, b in ipairs({ { f.hp, opts.hpFont }, { f.pow, opts.powFont } }) do
		b[1].left:SetFont(A.FONT_BODY, A.FS(b[2]), "OUTLINE")
		b[1].right:SetFont(A.FONT_BODY, A.FS(b[2]), "OUTLINE")
	end
	updateAll(f)
end

-- settings window: full names switched
function A.RefreshUnitNames()
	for _, f in pairs(frames) do
		for _, m in ipairs(f.members or { f }) do
			if UnitExists(m.unit) then updateName(m) end
		end
	end
end

local pendingResize
function A.ResizeUnitFrames()
	if InCombatLockdown() then
		if not pendingResize then
			pendingResize = CreateFrame("Frame")
			pendingResize:SetScript("OnEvent", function(self)
				self:UnregisterAllEvents()
				A.ResizeUnitFrames()
			end)
		end
		pendingResize:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	resizeFrame(frames.player, big("LEFT", "uf.playerW"))
	resizeFrame(frames.target, big("RIGHT", "uf.targetW"))
	resizeFrame(frames.tot, small())
	resizeFrame(frames.pet, small())
	resizeFrame(frames.focus, focusSize())
	local header = frames.party
	if header and header.members then
		PARTY.width, PARTY_GAP = A.Tune("uf.partyW"), A.Tune("uf.partyGap")
		local fh = PARTY.nameH + PARTY.hpH + PARTY.powH + 2
		header:SetSize(PARTY.width, 4 * fh + 3 * PARTY_GAP)
		for i, f in ipairs(header.members) do
			resizeFrame(f, { width = PARTY.width })
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -(i - 1) * (fh + PARTY_GAP))
		end
	end
	refreshAuras()   -- their lines are as wide as the frame
	if A.RepaintUnitPreview then A.RepaintUnitPreview() end
end

---------------------------------------------------------------------------
-- Preview: the target, target of target, focus, pet and party frames where they sit,
-- filled with made-up units. Frames that show somebody real are left alone.
-- These are secure frames: outside combat only, and put back when one starts.
---------------------------------------------------------------------------
local SAMPLES = {
	target = { name = "Hogger", level = "Elite 11", icon = "Ability_Mount_WhiteDireWolf", hp = 0.62, max = 1240, react = "hostile",
	           pow = 0.4, powMax = 300, power = "MANA", cast = true,
	           auras = { "Ability_Rogue_Rupture", "Ability_Gouge" }, others = { "Ability_Warrior_Sunder", "Spell_Fire_Immolation" },
	           buffs = { "Spell_Holy_PowerWordShield" } },
	tot    = { name = "Borin", level = "12", hp = 0.85, max = 900, react = "friendly", pow = 0.3, powMax = 100, power = "RAGE" },
	pet    = { name = "Wolf", level = "12", hp = 1, max = 640, react = "friendly", pow = 0.8, powMax = 100, power = "FOCUS" },
	focus  = { name = "Defias Conjurer", level = "13", icon = "Spell_Frost_FrostBolt02", hp = 0.9, max = 420, react = "hostile", pow = 0.7, powMax = 600, power = "MANA",
	           cast = true, auras = { "Spell_Nature_Polymorph" }, others = { "Spell_Shadow_ShadowWordPain" }, buffs = { "Spell_Frost_FrostArmor02" } },
	{ name = "Borin Stonehelm", class = "WARRIOR", level = "17", hp = 0.45, max = 1650, react = "friendly", pow = 0.6, powMax = 100, power = "RAGE", lead = true, role = "TANK",
	  buffs = { "Spell_Holy_Renew", "Spell_Holy_PowerWordShield" },
	  debuffs = { { "Ability_Warrior_Sunder", nil, 3 }, { "Spell_Shadow_ShadowWordPain", "Magic" }, { "Ability_Poisons", "Poison" } } },
	{ name = "Elunara Moonwhisper", class = "PRIEST", level = "18", hp = 0.92, max = 1100, react = "friendly", pow = 0.7, powMax = 1500, power = "MANA", role = "HEALER",
	  buffs = { "Spell_Holy_WordFortitude" }, debuffs = { { "Spell_Shadow_CurseOfTounges", "Curse" } } },
	{ name = "Zulmara Vex", class = "MAGE", level = "16", hp = 1, max = 940, react = "friendly", pow = 0.35, powMax = 1400, power = "MANA", role = "DAMAGER",
	  buffs = { "Spell_Holy_WordFortitude", "Spell_Holy_Renew", "Spell_Nature_Rejuvenation" } },
	{ name = "Wren Holloway", class = "ROGUE", level = "17", hp = 0.7, max = 1200, react = "friendly", pow = 0.9, powMax = 100, power = "ENERGY", role = "DAMAGER",
	  buffs = { "Spell_Holy_Renew" }, debuffs = { { "Ability_Gouge" }, { "Spell_Nature_NullifyDisease", "Disease" } } },
}
local SOLO = { "target", "tot", "focus", "pet" }
local previewing   -- { timer, ... } while the samples show

local function paintSample(f, d)
	f:SetAlpha(1)
	f.name:SetText(d.name)
	local r, g, b
	if d.class then r, g, b = A.ClassColor(d.class) end
	local ink = A.DarkStrips() and { 1, 1, 1 } or r and inkOnPaper({ r, g, b }) or A.C.ink
	f.name:SetTextColor(ink[1], ink[2], ink[3])
	f.level:SetText(d.level)
	f.level:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
	if f.portrait then
		f.portrait:SetTexture("Interface\\Icons\\" .. (d.icon or "ClassIcon_" .. d.class:sub(1, 1) .. d.class:sub(2):lower()))
	end
	if f.powHidden then
		f.powHidden = false
		f.hp:SetHeight(f.opts.hpH)
		f.pow:Show()
	end
	local c = REACTION[d.react]
	f.hp:SetStatusBarColor(BLOOD[1], BLOOD[2], BLOOD[3])
	f.hp.react:SetColorTexture(c[1], c[2], c[3], 1)
	f.hp.healAll:Hide(); f.hp.healMine:Hide()
	local hp, pow = math.floor(d.max * d.hp), math.floor(d.powMax * d.pow)
	setValues(f.hp, hp, d.max)
	valueText(f.hp.left, hp, d.max, f.opts.compact)
	percentText(f.hp.right, nil, hp, d.max, false)
	c = POWER[d.power]
	f.pow:SetStatusBarColor(c[1], c[2], c[3])
	setValues(f.pow, pow, d.powMax)
	if f.opts.compact then
		f.pow.left:SetText(""); f.pow.right:SetText("")
	else
		valueText(f.pow.left, pow, d.powMax, false)
		percentText(f.pow.right, nil, pow, d.powMax, true)
	end
	if f.lead then f.lead:SetShown(d.lead == true) end
	if f.showRole then f.showRole(d.role) end
	if f.sampleAuras then f.sampleAuras(d.buffs or {}, d.debuffs or {}) end
	if d.auras and f.sampleRow then f.sampleRow(d) end
	if d.cast and f.castBar then
		local cb = f.castBar
		cb.text:SetText("Rushing Charge")
		cb.icon:SetTexture("Interface\\Icons\\Ability_Warrior_Charge")
		cb:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		cb.s, cb.e, cb.channel, cb.timer = GetTime() * 1000, (GetTime() + 15) * 1000, false, false
		cb.dur = nil
		cb:Show()
	end
end

local function paintSamples()
	for _, key in ipairs(SOLO) do
		local f = frames[key]
		if f and not UnitExists(f.unit) then paintSample(f, SAMPLES[key]) end
	end
	for i, f in ipairs(frames.party and frames.party.members or {}) do
		if not UnitExists(f.unit) then paintSample(f, SAMPLES[i]) end
	end
end

function A.EndUnitPreview()
	if not previewing then return end
	previewing:Cancel()
	previewing = nil
	for _, key in ipairs(SOLO) do
		local f = frames[key]
		if f then
			if f.castBar and not UnitExists(f.unit) then f.castBar:Hide() end
			RegisterUnitWatch(f)
			updateAll(f)
		end
	end
	refreshAuras()
	if frames.party then
		for _, f in ipairs(frames.party.members) do f.sampleAuras(); updateAll(f) end
		frames.party.onLock()
	end
end

function A.PreviewUnitFrames()
	if previewing then A.EndUnitPreview() return end
	if InCombatLockdown() then A.Print("can't do that in combat") return end
	if A.moving then A.Print("lock the frames first") return end
	if not frames.target then return end
	for _, key in ipairs(SOLO) do
		if frames[key] then
			UnregisterUnitWatch(frames[key])
			frames[key]:Show()
		end
	end
	if frames.party then frames.party.onUnlock() end
	paintSamples()
	previewing = C_Timer.NewTimer(15, A.EndUnitPreview)
end

-- a size changed while the samples show
function A.RepaintUnitPreview() if previewing then paintSamples() end end

local previewGuard = CreateFrame("Frame")
previewGuard:RegisterEvent("PLAYER_REGEN_DISABLED")   -- comes just before the frames lock
previewGuard:SetScript("OnEvent", A.EndUnitPreview)

-- A hunter's pet: Blizzard's own happiness face, right of the frame. Its tooltip has
-- the damage it does, the loyalty and what it eats. Hidden for other pets.
local function petHappiness(f)
	if select(2, UnitClass("player")) ~= "HUNTER" then return end
	local ok, face = pcall(CreateFrame, "Frame", nil, f, "PetFrameHappinessTemplate")
	if not ok or not face.UpdateHappiness then
		A.LogError("pet happiness", ok and "no template" or face)
		return
	end
	face:SetPoint("LEFT", f, "RIGHT", 6, 0)
	face:Hide()
	-- it follows UNIT_HAPPINESS and UNIT_PET itself; this is for login and a new pet
	function f:UpdateExtra() face:UpdateHappiness() end
end

local function build()
	retireBlizzard()
	local player = create("player", "player", big("LEFT", "uf.playerW"))
	wire(player)
	playerExtras(player)

	local target = create("target", "target", big("RIGHT", "uf.targetW"))
	wire(target)
	target.changed = "PLAYER_TARGET_CHANGED"
	target:RegisterEvent(target.changed)
	watch(target)
	buildCastBar(target)
	buildAuras(target)

	local tot = create("tot", "targettarget", small())
	wire(tot)
	tot:RegisterEvent("PLAYER_TARGET_CHANGED")
	pcall(tot.RegisterUnitEvent, tot, "UNIT_TARGET", "target")
	watch(tot)
	-- targettarget has no events of its own; poll lightly while shown
	local acc = 0
	tot:HookScript("OnUpdate", function(self, el)
		acc = acc + el
		if acc > 0.2 then acc = 0; updateAll(self) end
	end)

	local pet = create("pet", "pet", small())
	wire(pet)
	pcall(pet.RegisterUnitEvent, pet, "UNIT_PET", "player")
	petHappiness(pet)
	watch(pet)

	if A.db.focusFrame ~= false then
		local focus = create("focus", "focus", focusSize())
		wire(focus)
		focus.changed = "PLAYER_FOCUS_CHANGED"
		focus:RegisterEvent(focus.changed)
		watch(focus)
		buildCastBar(focus)
		buildAuras(focus)
	end

	if A.db.partyFrames ~= false then
		retireBlizzardParty()
		buildParty()
		-- raid-style party frames are made on demand; retire them when they appear
		local w = CreateFrame("Frame")
		w:RegisterEvent("GROUP_ROSTER_UPDATE")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function() if not InCombatLockdown() then retireBlizzardParty() end end)
	end

	for _, f in pairs(frames) do place(f) end
	registerMovers()
	updateAll(player)
	refreshAuras()
end

local P = "Unit frames"
local MAIN, SMALL, FOCUS, GROUP = "Player and target", "Pet and target of target", "Focus", "Party"
A.Tunable(P, "uf.playerW",  "Player frame width", 270, 180, 400, 2, { group = MAIN, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.targetW",  "Target frame width", 270, 180, 400, 2, { group = MAIN, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.nameH",    "Name strip height", 18, 12, 28, 1, { group = MAIN, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.nameFont", "Name text size", 12, 8, 18, 1, { group = MAIN, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.hpH",      "Health bar height", 26, 12, 48, 1, { group = MAIN, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.hpFont",   "Health text size", 13, 8, 22, 1, { group = MAIN, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.powH",     "Power bar height", 16, 4, 32, 1, { group = MAIN, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.powFont",  "Power text size", 11, 7, 18, 1, { group = MAIN, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.smallW",   "Width", 130, 80, 240, 2, { group = SMALL, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.smallHpH", "Health bar height", 16, 8, 32, 1, { group = SMALL, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.smallFont","Text size", 10, 7, 16, 1, { group = SMALL, live = function() A.ResizeUnitFrames() end })
local function readAuras()
	AURAS.target.sz, AURAS.target.max = A.Tune("uf.auraSz"), A.Tune("uf.auraMax")
	AURAS.focus.sz, AURAS.focus.max = A.Tune("uf.focusAuraSz"), A.Tune("uf.focusAuraMax")
end
local function liveAuras()
	readAuras()
	refreshAuras()
	A.RepaintUnitPreview()
end
A.RefreshTargetAuras = liveAuras
A.Tunable(P, "uf.auraSz",   "Target aura size", 24, 14, 40, 1, { group = MAIN, fmt = A.PX, live = liveAuras })
A.Tunable(P, "uf.auraMax",  "Target auras shown, of each kind", 12, 0, AURA_CAP, 1, { group = MAIN, live = liveAuras })
A.Tunable(P, "uf.focusW",   "Width", 200, 120, 400, 2, { group = FOCUS, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.focusHpH", "Health bar height", 20, 10, 48, 1, { group = FOCUS, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.focusFont","Text size", 11, 7, 18, 1, { group = FOCUS, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.focusAuraSz", "Aura size", 20, 14, 40, 1, { group = FOCUS, fmt = A.PX, live = liveAuras })
A.Tunable(P, "uf.focusAuraMax", "Auras shown, of each kind", 8, 0, AURA_CAP, 1, { group = FOCUS, live = liveAuras })
A.Tunable(P, "uf.partyW",   "Width", 180, 120, 300, 2, { group = GROUP, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.partyGap", "Spacing", 14, 4, 40, 1, { group = GROUP, fmt = A.PX, live = function() A.ResizeUnitFrames() end })
A.Tunable(P, "uf.roleSz",   "Role icon size", 18, 12, 32, 1, { group = GROUP, fmt = A.PX, live = function(v)
	ROLE_SZ = v
	for _, f in ipairs(frames.party and frames.party.members or {}) do f.role:SetSize(v, v) end
end })
A.Tunable(P, "uf.debuffSz", "Debuff size", 22, 12, 36, 1, { group = GROUP, fmt = A.PX, live = function(v)
	DEBUFF_SZ = v
	for _, row in ipairs(partyRows) do layoutDebuffs(row) end
end })

A.Module("unitframes", function()
	local T = A.Tune
	readAuras()
	ROLE_SZ = T("uf.roleSz")
	PARTY.width, PARTY_GAP, DEBUFF_SZ = T("uf.partyW"), T("uf.partyGap"), T("uf.debuffSz")
	if InCombatLockdown() then
		local w = CreateFrame("Frame")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); build() end)
	else
		build()
	end
end)
