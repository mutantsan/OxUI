-- OxUI Unit Frames: player, target, target of target.
--
--   ╔═══════╤════════════════════════════╗
--   ║       │ Name               Elite 60║  <- parchment strip
--   ║portrait│ 3,240 / 4,000        81% ║  <- big health bar
--   ║       │ 2,100 / 3,000        70% ║  <- power bar
--   ╚═══════╧════════════════════════════╝
--
-- Blizzard's player, pet and target frames are retired; a small pet frame sits under the player. Target gets a cast bar and
-- auras (your debuffs on enemies, buffs on friends); the player gets combo
-- point gems when the class uses them. Values may be "secret" on this client,
-- so numbers go straight into widgets, and any math is done only on readable values.

local _, A = ...

-- All colors come from the style palette (Core A.C): the same tables, filled in at load.
local GREEN  = A.C.health
local BAR_BG = A.C.trough   -- style palette (Core); same tables, filled in at load
local BLOOD  = A.C.blood    -- "Blood health bars": deep crimson fill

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
	-- left of center, its debuff column clear of the player frame (which ends at x -370)
	party  = { "TOPRIGHT", "UIParent", "CENTER", -510, 60 },
	-- under the player; lower for classes with combo gems in between
	pet    = { "TOPLEFT", "OxUI_player", "BOTTOMLEFT", 0,
	           (select(2, UnitClass("player")) == "ROGUE" or select(2, UnitClass("player")) == "DRUID") and -40 or -16 },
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
	local c = (C_ClassColor and C_ClassColor.GetClassColor(class)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
	return c and { c.r, c.g, c.b }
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
	bar.left:SetFont(A.FONT_BODY, fontSize, "OUTLINE")
	bar.left:SetPoint("LEFT", 5, 0)
	bar.right = holder:CreateFontString(nil, "OVERLAY")
	bar.right:SetFont(A.FONT_BODY, fontSize, "OUTLINE")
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

		f.raid = f:CreateTexture(nil, "OVERLAY")
		f.raid:SetSize(18, 18)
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

	-- Name strip
	local strip = CreateFrame("Frame", nil, area)
	strip:SetPoint("TOPLEFT")
	strip:SetPoint("TOPRIGHT")
	strip:SetHeight(opts.nameH)
	A.Parchment(strip)
	f.name = strip:CreateFontString(nil, "OVERLAY")
	f.name:SetFont(A.FONT_BODY, opts.nameFont or (opts.nameH >= 16 and 12 or 10), "")
	f.name:SetPoint("LEFT", 5, 0)
	f.name:SetWordWrap(false)
	f.name:SetJustifyH("LEFT")
	A.Ink(f.name)
	f.level = strip:CreateFontString(nil, "OVERLAY")
	f.level:SetFont(A.FONT_BODY, opts.nameFont or (opts.nameH >= 16 and 12 or 10), "")
	f.level:SetPoint("RIGHT", -5, 0)
	A.Ink(f.level)
	f.name:SetPoint("RIGHT", f.level, "LEFT", -4, 0)
	rule(area, strip, nil, true)

	f.hp = newBar(area, opts.hpH, opts.hpFont)
	if A.db.bloodHealth ~= false then
		f.hp:SetStatusBarTexture(A.BLOOD)
		-- the reaction color moves to a thin strip along the top of the bar
		f.hp.react = f.hp:CreateTexture(nil, "ARTWORK", nil, 7)
		f.hp.react:SetPoint("TOPLEFT")
		f.hp.react:SetPoint("TOPRIGHT")
		f.hp.react:SetHeight(2)
	end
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
	local name = UnitName(u)
	f.name:SetText(readable(name) and name or "")
	-- players: name in their class color
	local cc = flag(UnitIsPlayer, u) and classColor(u)
	if A.Flat() then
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
			if A.Flat() then f.level:SetTextColor(1, 0.4, 0.35) else f.level:SetTextColor(r[1] * 0.85, r[2] * 0.85, r[3] * 0.85) end
		else
			f.level:SetText(tag .. lvl)
			local c = f.key ~= "player" and GetCreatureDifficultyColor and GetCreatureDifficultyColor(lvl)
			if c then
				-- darkened for ink on paper; flat themes have dark strips, so full color there
				local k = A.Flat() and 1 or 0.62
				f.level:SetTextColor(c.r * k, c.g * k, c.b * k)
			else
				f.level:SetTextColor(A.C.ink[1], A.C.ink[2], A.C.ink[3])
			end
		end
	else
		f.level:SetText(tag)
	end
end

local function updateHealth(f)
	updateHeal(f)
	local u = f.unit
	local cur, max = UnitHealth(u), UnitHealthMax(u)
	local c = healthColor(u, f.key)
	if f.hp.react then
		f.hp:SetStatusBarColor(BLOOD[1], BLOOD[2], BLOOD[3])
		f.hp.react:SetColorTexture(c[1], c[2], c[3], 1)
	else
		f.hp:SetStatusBarColor(c[1], c[2], c[3])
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
	local i = GetRaidTargetIndex(f.unit)
	if readable(i) and i then
		SetRaidTargetIconTexture(f.raid, i)
		f.raid:Show()
	else
		f.raid:Hide()
	end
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
	UNIT_PORTRAIT_MODEL_UPDATE = updatePortrait, UNIT_MODEL_CHANGED = updatePortrait,
}

local function wire(f)
	for e in pairs(UNIT_EVENTS) do pcall(f.RegisterUnitEvent, f, e, f.unit) end
	f:RegisterEvent("RAID_TARGET_UPDATE")
	f:SetScript("OnEvent", function(self, event, ...)
		local fn = UNIT_EVENTS[event]
		if fn then fn(self)
		elseif event == "RAID_TARGET_UPDATE" then updateRaidIcon(self)
		else updateAll(self) end
	end)
	f:HookScript("OnShow", updateAll)
	f:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
end

---------------------------------------------------------------------------
-- Player extras: combat icon, combo point gems
---------------------------------------------------------------------------
-- Combo points: faceted amber gems centered under the player frame. They light
-- only while you have a living target: in this world the points sit on the
-- target, and a killing blow would otherwise leave one lit on the corpse.
local GEM, STEP = 16, 26          -- diamond side (it shows ~23px wide when turned), spacing

local function buildCombo(f)
	local holder = CreateFrame("Frame", nil, f)
	holder:SetSize(10, 26)
	holder:SetPoint("TOP", f, "BOTTOM", 0, -8)
	holder.gems = {}

	local function diamond(g, layer, sub, size, r, gg, b, a)
		local t = g:CreateTexture(nil, layer, nil, sub)
		t:SetPoint("CENTER")
		t:SetSize(size, size)
		t:SetColorTexture(r, gg, b, a or 1)
		t:SetRotation(math.rad(45))
		return t
	end

	local function gem(i)
		local g = holder.gems[i]
		if g then return g end
		g = CreateFrame("Frame", nil, holder)
		g:SetSize(STEP, STEP)
		diamond(g, "BACKGROUND", 0, GEM + 3, 0, 0, 0, 0.55)                  -- shadow
		diamond(g, "BORDER", 0, GEM, 1.00, 0.84, 0.46)                        -- gold setting
		diamond(g, "BORDER", 1, GEM - 3, 0.62, 0.42, 0.14)                    -- setting, lower bevel
		diamond(g, "ARTWORK", 0, GEM - 5, 0.16, 0.09, 0.04)                   -- socket
		g.fill = diamond(g, "ARTWORK", 1, GEM - 7, A.C.amber[1], A.C.amber[2], A.C.amber[3])
		g.core = diamond(g, "ARTWORK", 2, GEM - 11, 1.00, 0.86, 0.50)         -- lit core
		g.shine = g:CreateTexture(nil, "OVERLAY")
		g.shine:SetSize(3, 3)
		g.shine:SetPoint("CENTER", -2, 3)
		g.shine:SetColorTexture(1, 1, 0.92, 0.9)

		local pop = g:CreateAnimationGroup()
		local sc = pop:CreateAnimation("Scale")
		sc:SetScaleFrom(1.45, 1.45)
		sc:SetScaleTo(1, 1)
		sc:SetDuration(0.18)
		sc:SetSmoothing("OUT")
		sc:SetOrigin("CENTER", 0, 0)
		g.pop = pop
		holder.gems[i] = g
		return g
	end

	local CP = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
	local _, class = UnitClass("player")
	local lastLit = 0

	local function update()
		local max = UnitPowerMax("player", CP)
		local uses = class == "ROGUE" or (class == "DRUID" and select(2, UnitPowerType("player")) == "ENERGY")
		if not uses or not readable(max) or max <= 0 then holder:Hide() return end
		holder:Show()

		local lit = 0
		local cur = UnitPower("player", CP)
		local living = UnitExists("target") and not flag(UnitIsDead, "target")
		if living and readable(cur) then lit = cur end

		holder:SetWidth(max * STEP)
		for i = 1, math.max(max, #holder.gems) do
			local g = gem(i)
			if i > max then g:Hide() else
				g:Show()
				g:ClearAllPoints()
				g:SetPoint("LEFT", holder, "LEFT", (i - 1) * STEP, 0)
				local on = i <= lit
				if on then
					g.fill:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
				else
					g.fill:SetColorTexture(BAR_BG[1], BAR_BG[2], BAR_BG[3], 1)
				end
				g.core:SetShown(on)
				g.shine:SetShown(on)
				if on and i > lastLit then g.pop:Play() end
			end
		end
		lastLit = lit
	end

	local ev = CreateFrame("Frame", nil, holder)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_MAXPOWER", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_DISPLAYPOWER", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_FLAGS", "target")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
	ev:RegisterEvent("PLAYER_TARGET_CHANGED")
	ev:SetScript("OnEvent", update)
	update()
end

-- Campfire: warm firelight on the portrait while you rest by a fire ("Campfire
-- Nearby", or Cozy Fire): orange firelight rising from the bottom edge, a hot
-- ember rim, sparks drifting up, all flickering; the buff's icon in the corner.
local CAMPFIRE = { "^Campfire Nearby$", "^Cozy Fire$" }

local function buildCampfire(f)
	local p = f.portrait
	if not p then return end
	local H = p:GetHeight()
	-- one holder so the whole fire flickers together
	local fire = CreateFrame("Frame", nil, f)
	fire:SetAllPoints(p)
	fire:SetFrameLevel(f:GetFrameLevel() + 4)
	fire:SetClipsChildren(true)

	-- firelight from below: plain color bands, deep orange at the bottom fading out
	local BANDS = 10
	for i = 1, BANDS do
		local t = fire:CreateTexture(nil, "OVERLAY")
		local frac = (i - 1) / BANDS
		t:SetPoint("BOTTOMLEFT", fire, "BOTTOMLEFT", 0, H * 0.6 * frac)
		t:SetPoint("BOTTOMRIGHT", fire, "BOTTOMRIGHT", 0, H * 0.6 * frac)
		t:SetHeight(H * 0.6 / BANDS + 1)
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
	local l = line("BOTTOMLEFT", "LEFT", 1); l:SetPoint("TOPLEFT", fire, "LEFT", 0, -H * 0.1)
	local r = line("BOTTOMRIGHT", "RIGHT", 1); r:SetPoint("TOPRIGHT", fire, "RIGHT", 0, -H * 0.1)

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
		e:SetPoint("BOTTOM", fire, "BOTTOMLEFT", p:GetWidth() * sp[1], 2)
		local g = e:CreateAnimationGroup()
		g:SetLooping("REPEAT")
		local up = g:CreateAnimation("Translation")
		up:SetOffset(math.random(-4, 4), H * 0.7)
		up:SetDuration(sp[2]); up:SetStartDelay(sp[3])
		local fade = g:CreateAnimation("Alpha")
		fade:SetFromAlpha(1); fade:SetToAlpha(0)
		fade:SetDuration(sp[2]); fade:SetStartDelay(sp[3])
		sparks[#sparks + 1] = g
	end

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
			local d = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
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
	buildCombo(f)
end

---------------------------------------------------------------------------
-- Target extras: cast bar, auras
---------------------------------------------------------------------------
local MAX_AURAS, AURA_SZ = 12, 24

local function buildCastBar(f)
	local cb = CreateFrame("StatusBar", nil, f)
	cb:SetStatusBarTexture(A.BAR)
	cb:SetHeight(14)
	-- right under the frame, or under the aura row when the target has auras.
	-- Iron: icon at the frame's left edge, then the casing (its finials reach
	-- ~27px past the bar), ending just inside the frame's right edge.
	function cb.place(hasAuras)
		local y = hasAuras and -(8 + AURA_SZ + 14) or -12
		cb:ClearAllPoints()
		cb:SetPoint("TOPLEFT", f, "BOTTOMLEFT", A.Iron() and 54 or 18, y)
		cb:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", A.Iron() and -28 or 0, y)
	end
	cb.place(false)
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
	cb.text:SetFont(A.FONT_BODY, 10, "OUTLINE")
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
		cb.t0, cb.est, cb.timer = GetTime(), nil, false
		-- this client hands out the target's cast times as secret values: let
		-- the status bar run the timer itself from a duration object if it can
		local durFn = channel and UnitChannelDuration or UnitCastingDuration
		if cb.SetTimerDuration and durFn then
			local ok, d = pcall(durFn, unit)
			if ok and d then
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
		local ok, locked = pcall(function() return notInt and true or false end)
		if ok and locked then cb:SetStatusBarColor(0.66, 0.64, 0.60) else cb:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end
		cb:Show()
		return true
	end
	local function refresh()
		if not (start(false) or start(true)) then cb:Hide() end
	end
	cb:SetScript("OnUpdate", function(self)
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
	                     "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
		pcall(ev.RegisterUnitEvent, ev, e, unit)
	end
	ev:RegisterEvent("PLAYER_TARGET_CHANGED")
	ev:SetScript("OnEvent", refresh)
end

local function buildAuras(f)
	local row = CreateFrame("Frame", nil, f)
	row:SetPoint("TOPLEFT", f, "BOTTOMLEFT", -2, -8)
	row:SetSize(MAX_AURAS * (AURA_SZ + 3), AURA_SZ)
	row.buttons = {}

	for i = 1, MAX_AURAS do
		local b = CreateFrame("Frame", nil, row)
		b:SetSize(AURA_SZ, AURA_SZ)
		b:SetPoint("LEFT", (i - 1) * (AURA_SZ + 3), 0)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local be = A.Frame(b, 8, true)
		be:SetAllPoints()
		be:SetFrameLevel(b:GetFrameLevel() + 2)
		b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		b.cd:SetAllPoints(b.icon)
		b.cd:SetReverse(true)
		-- countdown numbers do not fit 24px icons; they ran into each other
		if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
		if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end
		b.count = b:CreateFontString(nil, "OVERLAY")
		b.count:SetFont(A.FONT_BODY, 10, "OUTLINE")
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

	local function update()
		local unit = f.unit
		local hostile = flag(UnitCanAttack, "player", unit)
		local filter = (hostile == false) and "HELPFUL" or "HARMFUL"   -- yours picked below (A.MyDebuff)
		local shown = 0
		if UnitExists(unit) and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
			for i = 1, 40 do
				if shown >= MAX_AURAS then break end
				local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
				if not ok or not data then break end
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
		for i = shown + 1, MAX_AURAS do row.buttons[i]:Hide() end
		if f.castBar then f.castBar.place(shown > 0) end
	end

	local ev = CreateFrame("Frame", nil, f)
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", f.unit)
	ev:RegisterEvent("PLAYER_TARGET_CHANGED")
	ev:SetScript("OnEvent", update)
end

---------------------------------------------------------------------------
-- Retire Blizzard's frames
---------------------------------------------------------------------------
local function retireBlizzard()
	-- The cast bar can hang off the player frame; keep it alive.
	if PlayerCastingBarFrame and PlayerCastingBarFrame:GetParent() == PlayerFrame then
		PlayerCastingBarFrame:SetParent(UIParent)
	end
	for _, fr in ipairs({ PlayerFrame, TargetFrame, PetFrame, ComboFrame }) do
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
local function place(f)
	local p = A.db.pos[f.key] or DEFAULT_POS[f.key]
	f:ClearAllPoints()
	f:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
end

local LABEL = { player = "Player", target = "Target", tot = "Target of target", pet = "Pet", party = "Party" }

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

local function partyDebuffs(f)
	local row = CreateFrame("Frame", nil, f)
	row:SetPoint("LEFT", f, "RIGHT", 10, 0)
	row:SetSize(DEBUFFS * (DEBUFF_SZ + 3), DEBUFF_SZ)
	row.buttons = {}
	for i = 1, DEBUFFS do
		local b = CreateFrame("Frame", nil, row)
		b:SetSize(DEBUFF_SZ, DEBUFF_SZ)
		b:SetPoint("LEFT", (i - 1) * (DEBUFF_SZ + 3), 0)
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
		b.count:SetFont(A.FONT_BODY, 10, "OUTLINE")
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

	local function update()
		local shown = 0
		if UnitExists(f.unit) and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
			for i = 1, 40 do
				if shown >= DEBUFFS then break end
				local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, f.unit, i, "HARMFUL")
				if not ok or not d then break end
				shown = shown + 1
				local b = row.buttons[shown]
				pcall(b.icon.SetTexture, b.icon, d.icon)
				b.auraID = d.auraInstanceID
				if not pcall(function() b.count:SetText(d.applications > 1 and d.applications or "") end) then b.count:SetText("") end
				if not pcall(function()
					if d.duration > 0 then b.cd:SetCooldown(d.expirationTime - d.duration, d.duration) else b.cd:Clear() end
				end) then b.cd:Clear() end
				-- edge in the debuff type's color (magic blue, poison green...), so you see what you can dispel
				local okC, c = pcall(function() return d.dispelName and DebuffTypeColor and DebuffTypeColor[d.dispelName] end)
				if okC and c then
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
	ev:SetScript("OnEvent", update)
	f:HookScript("OnShow", update)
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
		function f:UpdateExtra()
			self.lead:SetShown(flag(UnitIsGroupLeader, self.unit) == true)
		end
		partyDebuffs(f)
		RegisterUnitWatch(f)
		header.members[i] = f
	end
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

	-- /ox unlock: show all four (empty) so the group can be placed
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
local function build()
	retireBlizzard()

	-- the fine-tuning values (A.Tune) for the big and small frames
	local T = A.Tune
	local function big(portrait, w)
		return { width = T(w), portrait = portrait, nameH = T("uf.nameH"), hpH = T("uf.hpH"), powH = T("uf.powH"),
		         hpFont = T("uf.hpFont"), powFont = T("uf.powFont"), nameFont = T("uf.nameFont") }
	end
	local function small()
		return { width = T("uf.smallW"), nameH = 14, hpH = T("uf.smallHpH"), powH = 5,
		         hpFont = T("uf.smallFont"), powFont = 8, compact = true }
	end
	local player = create("player", "player", big("LEFT", "uf.playerW"))
	wire(player)
	player:RegisterEvent("PLAYER_ENTERING_WORLD")
	playerExtras(player)

	local target = create("target", "target", big("RIGHT", "uf.targetW"))
	wire(target)
	target:RegisterEvent("PLAYER_TARGET_CHANGED")
	RegisterUnitWatch(target)
	buildCastBar(target)
	buildAuras(target)

	local tot = create("tot", "targettarget", small())
	wire(tot)
	tot:RegisterEvent("PLAYER_TARGET_CHANGED")
	pcall(tot.RegisterUnitEvent, tot, "UNIT_TARGET", "target")
	RegisterUnitWatch(tot)
	-- targettarget has no events of its own; poll lightly while shown
	local acc = 0
	tot:HookScript("OnUpdate", function(self, el)
		acc = acc + el
		if acc > 0.2 then acc = 0; updateAll(self) end
	end)

	local pet = create("pet", "pet", small())
	wire(pet)
	pcall(pet.RegisterUnitEvent, pet, "UNIT_PET", "player")
	RegisterUnitWatch(pet)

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
end

local P = "Unit frames"
A.Tunable(P, "uf.playerW",  "Player frame width", 270, 180, 400, 2, { fmt = A.PX })
A.Tunable(P, "uf.targetW",  "Target frame width", 270, 180, 400, 2, { fmt = A.PX })
A.Tunable(P, "uf.nameH",    "Name strip height", 18, 12, 28, 1, { fmt = A.PX })
A.Tunable(P, "uf.nameFont", "Name text size", 12, 8, 18, 1)
A.Tunable(P, "uf.hpH",      "Health bar height", 26, 12, 48, 1, { fmt = A.PX })
A.Tunable(P, "uf.hpFont",   "Health text size", 13, 8, 22, 1)
A.Tunable(P, "uf.powH",     "Power bar height", 16, 4, 32, 1, { fmt = A.PX })
A.Tunable(P, "uf.powFont",  "Power text size", 11, 7, 18, 1)
A.Tunable(P, "uf.smallW",   "Pet and target-of-target width", 130, 80, 240, 2, { fmt = A.PX })
A.Tunable(P, "uf.smallHpH", "Pet and target-of-target health height", 16, 8, 32, 1, { fmt = A.PX })
A.Tunable(P, "uf.smallFont","Pet and target-of-target text size", 10, 7, 16, 1)
A.Tunable(P, "uf.auraSz",   "Target aura size", 24, 14, 40, 1, { fmt = A.PX })
A.Tunable(P, "uf.auraMax",  "Target auras shown", 12, 0, 16, 1)
A.Tunable(P, "uf.gem",      "Combo point gem size", 16, 10, 28, 1, { fmt = A.PX })
A.Tunable(P, "uf.gemStep",  "Combo point spacing", 26, 16, 44, 1, { fmt = A.PX })
A.Tunable(P, "uf.partyW",   "Party frame width", 180, 120, 300, 2, { fmt = A.PX })
A.Tunable(P, "uf.partyGap", "Party frame spacing", 14, 4, 40, 1, { fmt = A.PX })
A.Tunable(P, "uf.debuffSz", "Party debuff size", 22, 12, 36, 1, { fmt = A.PX })

A.Module("unitframes", function()
	local T = A.Tune
	AURA_SZ, MAX_AURAS = T("uf.auraSz"), T("uf.auraMax")
	GEM, STEP = T("uf.gem"), T("uf.gemStep")
	PARTY.width, PARTY_GAP, DEBUFF_SZ = T("uf.partyW"), T("uf.partyGap"), T("uf.debuffSz")
	if InCombatLockdown() then
		local w = CreateFrame("Frame")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); build() end)
	else
		build()
	end
end)
