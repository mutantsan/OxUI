-- OxUI Cooldowns: a combat panel above the action bars, under the unit
-- frames. Top to bottom:
--   * seal: the active Seal's icon and a bar with its time left ("No seal" in
--     red, pulsing in combat, when there is none)
--   * important cooldowns: only the ones you know; sweep + seconds left, dimmed
--     when unusable (no mana, wrong target), bright when ready
--   * swing timer: time to the next melee swing while auto-attacking
--   * the cast bar, built in (its slot shows an empty casing when idle)
-- Faded out of combat. Moves with /ox unlock (the cast bar moves with it).
--
-- Swing timer note: this client has no combat log, so swings are read from the
-- target's UNIT_COMBAT events (physical hits / misses while you auto-attack,
-- debounced against your weapon speed). Solo it is exact; in a group another
-- player's melee on the same target can occasionally reset it.

local _, A = ...

-- Per class: seal-style buff to track (name prefix) and cooldowns by spell name.
local CLASS = {
	PALADIN = {
		buff = "Seal of",
		stance = true,   -- show the active aura (Blizzard's stance bar) first in the seal row
		-- blessings on you (Greater ones too); a glowing reminder when there is none
		blessings = { "Might", "Kings", "Wisdom", "Salvation", "Light", "Sanctuary" },
		cds = {
			"Holy Strike", "Judgement", "Hammer of Justice", "Consecration", "Exorcism", "Holy Shock",
			"Hammer of Wrath", "Holy Wrath", "Divine Favor", "Repentance",
			"Blessing of Protection", "Divine Protection", "Divine Shield", "Lay on Hands",
		},
		max = 10,
	},
}

local ICON, GAP, W = 30, 4, 350
local SWING_H = 6
local TOP_SZ = 24   -- aura + blessing icons, in their own row above the seal

local blessIcons = {}
local lower   -- holds the seal row and everything under it; drops when the top row shows
local panel, auraIcon, sealIcon, sealBar, sealName, sealTime, sealEdge, swing, swingText, castSlot
local buttons = {}
local conf

---------------------------------------------------------------------------
-- Spells
---------------------------------------------------------------------------
local function spellInfo(name)
	if C_Spell and C_Spell.GetSpellInfo then
		local i = C_Spell.GetSpellInfo(name)
		if i then return i.spellID, i.iconID end
	elseif GetSpellInfo then
		local _, _, icon, _, _, _, id = GetSpellInfo(name)
		return id, icon
	end
end

local function known(id)
	if not id then return false end
	if IsPlayerSpell and IsPlayerSpell(id) then return true end
	if IsSpellKnown and IsSpellKnown(id) then return true end
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		local ok, k = pcall(C_SpellBook.IsSpellKnown, id)
		return ok and k
	end
	return false
end

local function cooldownOf(id)
	if C_Spell and C_Spell.GetSpellCooldown then
		local c = C_Spell.GetSpellCooldown(id)
		if c then return c.startTime, c.duration end
	elseif GetSpellCooldown then
		return GetSpellCooldown(id)
	end
end

local function usable(id)
	if C_Spell and C_Spell.IsSpellUsable then return C_Spell.IsSpellUsable(id) end
	if IsUsableSpell then return IsUsableSpell(id) end
	return true
end

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------
local function iconButton(parent)
	local b = CreateFrame("Frame", nil, parent)
	b:SetSize(ICON, ICON)
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetAllPoints(b.icon)
	b.cd:SetDrawEdge(false)
	pcall(b.cd.SetHideCountdownNumbers, b.cd, false)
	pcall(b.cd.SetCountdownFont, b.cd, "GameFontHighlightOutline")
	b.edge = A.Frame(b, 8, true)
	b.edge:SetAllPoints()
	b.edge:SetFrameLevel(b.cd:GetFrameLevel() + 1)
	return b
end

local function plainBar(parent, h)
	local f = CreateFrame("StatusBar", nil, parent)
	f:SetHeight(h)
	f:SetStatusBarTexture(A.BAR)
	f:SetMinMaxValues(0, 1)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local e = A.Wrap(f, f, 8, true)
	e:SetFrameLevel(f:GetFrameLevel() + 2)
	f.edge = e
	return f
end

local function build()
	-- no box: the parts float, like a HUD
	panel = CreateFrame("Frame", "OxUICooldowns", UIParent)
	panel:SetSize(W, 10)
	panel:SetFrameStrata("LOW")
	panel:SetMovable(true)
	panel:SetClampedToScreen(true)

	-- top row: active aura (stance) and blessings, small, above the seal
	lower = CreateFrame("Frame", nil, panel)
	lower:SetSize(W, 1)
	lower:SetPoint("TOPLEFT", 0, 0)
	auraIcon = iconButton(panel)
	auraIcon:SetSize(TOP_SZ, TOP_SZ)
	auraIcon:SetPoint("TOPLEFT", 0, 0)
	auraIcon.off = auraIcon:CreateTexture(nil, "OVERLAY")
	auraIcon.off:SetPoint("TOPLEFT", -2, 2)
	auraIcon.off:SetPoint("BOTTOMRIGHT", 2, -2)
	auraIcon.off:SetColorTexture(0.85, 0.15, 0.1, 0.35)
	auraIcon.off:SetBlendMode("ADD")
	auraIcon.off:Hide()   -- the red tint gave way to the amber pulse below
	-- no aura up: the same pulsing amber glow as a missing blessing
	auraIcon.glow = auraIcon:CreateTexture(nil, "OVERLAY", nil, 7)
	auraIcon.glow:SetPoint("TOPLEFT", -4, 4)
	auraIcon.glow:SetPoint("BOTTOMRIGHT", 4, -4)
	auraIcon.glow:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.55)
	auraIcon.glow:SetBlendMode("ADD")
	auraIcon.glow:Hide()
	do
		local g = auraIcon.glow:CreateAnimationGroup()
		g:SetLooping("BOUNCE")
		local ga = g:CreateAnimation("Alpha")
		ga:SetFromAlpha(1); ga:SetToAlpha(0.2); ga:SetDuration(0.55)
		auraIcon.glow.pulse = g
	end
	auraIcon:EnableMouse(true)
	auraIcon:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if self.form then GameTooltip:SetShapeshift(self.form) else GameTooltip:AddLine("No aura", 1, 0.45, 0.35) end
		GameTooltip:Show()
	end)
	auraIcon:SetScript("OnLeave", GameTooltip_Hide)
	auraIcon:Hide()

	-- blessings: up to 3 shown; slot 1 doubles as the glowing "missing" reminder
	for i = 1, 3 do
		local b = iconButton(panel)
		b:SetSize(TOP_SZ, TOP_SZ)
		b:Hide()
		b.glow = b:CreateTexture(nil, "OVERLAY", nil, 7)
		b.glow:SetPoint("TOPLEFT", -4, 4)
		b.glow:SetPoint("BOTTOMRIGHT", 4, -4)
		b.glow:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.55)
		b.glow:SetBlendMode("ADD")
		b.glow:Hide()
		local g = b.glow:CreateAnimationGroup()
		g:SetLooping("BOUNCE")
		local ga = g:CreateAnimation("Alpha")
		ga:SetFromAlpha(1); ga:SetToAlpha(0.2); ga:SetDuration(0.55)
		b.glow.pulse = g
		b:EnableMouse(true)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if self.missing then
				GameTooltip:AddLine("No blessing", 1, 0.7, 0.3)
				GameTooltip:AddLine("Bless yourself: " .. (self.missing or ""), 1, 1, 1)
			elseif self.auraIndex then
				GameTooltip:SetUnitBuff("player", self.auraIndex)
			end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		-- time left only in the last 10 minutes; the sweep alone before that
		function b.showTime()
			local ok, near = pcall(function() return b.expires and b.expires - GetTime() < 600 end)
			pcall(b.cd.SetHideCountdownNumbers, b.cd, not (ok and near))
		end
		blessIcons[i] = b
	end

	-- seal row (full width): icon, then the seal bar with the swing timer tucked under it
	sealIcon = iconButton(panel)
	sealIcon:SetPoint("TOPLEFT", lower, "TOPLEFT", 0, 0)
	sealBar = plainBar(panel, 17)
	sealBar:SetPoint("TOPLEFT", sealIcon, "TOPRIGHT", 7, -2)
	sealBar:SetPoint("RIGHT", panel, "RIGHT", -2, 0)
	sealBar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	local txt = CreateFrame("Frame", nil, sealBar)
	txt:SetAllPoints()
	txt:SetFrameLevel(sealBar.edge:GetFrameLevel() + 1)
	sealName = txt:CreateFontString(nil, "OVERLAY")
	sealName:SetFont(A.FONT_BODY, 11, "OUTLINE")
	sealName:SetPoint("LEFT", 6, 0)
	sealName:SetTextColor(1, 0.95, 0.85)
	sealTime = txt:CreateFontString(nil, "OVERLAY")
	sealTime:SetFont(A.FONT_BODY, 11, "OUTLINE")
	sealTime:SetPoint("RIGHT", -6, 0)
	sealTime:SetTextColor(1, 0.95, 0.85)
	-- red pulse for "no seal" in combat
	sealEdge = sealIcon:CreateTexture(nil, "OVERLAY")
	sealEdge:SetPoint("TOPLEFT", -3, 3)
	sealEdge:SetPoint("BOTTOMRIGHT", 3, -3)
	sealEdge:SetColorTexture(0.85, 0.15, 0.1, 0.45)
	sealEdge:SetBlendMode("ADD")
	sealEdge:Hide()
	local pulse = sealEdge:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local a = pulse:CreateAnimation("Alpha")
	a:SetFromAlpha(1); a:SetToAlpha(0.15); a:SetDuration(0.6)
	sealEdge.pulse = pulse

	swing = plainBar(panel, SWING_H)
	-- same width as the seal bar, both edges aligned; the fill alone shows the timing
	swing:SetPoint("BOTTOMLEFT", sealIcon, "BOTTOMRIGHT", 7, 1)
	swing:SetPoint("RIGHT", sealBar, "RIGHT", 0, 0)
	swing:SetStatusBarColor(A.C.steel[1], A.C.steel[2], A.C.steel[3])
	swing:SetValue(0)
	swingText = swing:CreateFontString(nil, "OVERLAY")
	swingText:SetFont(A.FONT_BODY, 10, "OUTLINE")
	swingText:SetPoint("LEFT", swing, "RIGHT", 6, 0)
	swingText:Hide()
	swingText:SetTextColor(0.85, 0.88, 0.92)
	swing:SetAlpha(0.35)

	-- cooldown row, centered (laid out in rebuild)
	for i = 1, conf.max do
		local b = iconButton(panel)
		b:Hide()
		buttons[i] = b
	end

	-- cast bar slot (no idle casing: it appears only while casting)
	castSlot = CreateFrame("Frame", nil, panel)
	castSlot:SetSize(260, 16)
	castSlot:SetPoint("TOPLEFT", lower, "TOPLEFT", (W - 260) / 2 + 20, -(ICON + 10 + ICON + 22))

	panel:SetHeight(ICON + 10 + ICON + 22 + 16)
end

---------------------------------------------------------------------------
-- Updates
---------------------------------------------------------------------------
local list = {}   -- { id, icon } of known cooldowns

local function rebuild()
	wipe(list)
	for _, name in ipairs(conf.cds) do
		local id, icon = spellInfo(name)
		if known(id) and #list < conf.max then list[#list + 1] = { id = id, icon = icon } end
	end
	local n = #list
	local x0 = (W - (n * ICON + (n - 1) * GAP)) / 2
	for i, b in ipairs(buttons) do
		local s = list[i]
		b:SetShown(s ~= nil)
		if s then
			b.icon:SetTexture(s.icon); b.spell = s.id
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", lower, "TOPLEFT", x0 + (i - 1) * (ICON + GAP), -(ICON + 10))
		end
	end
end

local function updateCooldowns()
	for _, b in ipairs(buttons) do
		if b:IsShown() and b.spell then
			local start, dur = cooldownOf(b.spell)
			-- ignore the global cooldown; secret values go to the widget as they are
			local ok, onCD = pcall(function() return dur and dur > 1.5 end)
			if ok and not onCD then
				b.cd:Clear()
			elseif start and dur then
				pcall(b.cd.SetCooldown, b.cd, start, dur)
			end
			local okU, u, noMana = pcall(usable, b.spell)
			local dim = (ok and onCD) or (okU and not u)
			b.icon:SetDesaturated(ok and onCD or false)
			if okU and noMana then
				b.icon:SetVertexColor(0.45, 0.55, 1)
			elseif dim then
				b.icon:SetVertexColor(0.55, 0.55, 0.55)
			else
				b.icon:SetVertexColor(1, 1, 1)
			end
		end
	end
end

-- Aura: the active form on Blizzard's stance bar (your own aura, not a party member's)
-- Seal row, left to right: aura, blessings, seal icon, seal bar.
local function layoutRow()
	-- top row: aura, then blessings, left-aligned over the seal icon
	local prev
	local function put(f)
		f:ClearAllPoints()
		if prev then f:SetPoint("TOPLEFT", prev, "TOPRIGHT", 4, 0) else f:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0) end
		prev = f
	end
	if auraIcon:IsShown() then put(auraIcon) end
	for _, b in ipairs(blessIcons) do if b:IsShown() then put(b) end end
	-- the rest sits under it, or at the top when the row is empty; the panel's
	-- bottom stays put so nothing moves toward the action bars
	local top = prev and (TOP_SZ + 6) or 0
	lower:ClearAllPoints()
	lower:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -top)
	C_Timer.NewTicker(5, function()
		for _, b in ipairs(blessIcons) do if b:IsShown() and b.expires then b.showTime() end end
	end)
	panel:SetHeight(top + ICON + 10 + ICON + 22 + 16)
end

-- Blessings on you, by the names in conf.blessings (Greater ones count).
local function updateBlessings()
	if not conf.blessings then return end
	local found = {}
	local i = 1
	while #found < 3 do
		local d = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not d then break end
		local ok, kind = pcall(function()
			local which = d.name and d.name:match("Blessing of (%a+)")
			for _, k in ipairs(conf.blessings) do if which == k then return k end end
		end)
		if ok and kind then found[#found + 1] = { d = d, index = i, kind = kind } end
		i = i + 1
	end
	for n, b in ipairs(blessIcons) do
		local f = found[n]
		b.missing, b.auraIndex, b.expires = nil, nil, nil
		b.glow:Hide(); b.glow.pulse:Stop()
		if f then
			b.icon:SetTexture(f.d.icon)
			b.icon:SetDesaturated(false)
			b.auraIndex = f.index
			local ok = pcall(function()
				if f.d.duration and f.d.duration > 0 then
					b.cd:SetCooldown(f.d.expirationTime - f.d.duration, f.d.duration)
				else
					b.cd:Clear()
				end
			end)
			if not ok then b.cd:Clear() end
			pcall(function() if f.d.duration > 0 then b.expires = f.d.expirationTime + 0 end end)
			b.showTime()
			A.char.lastBlessing = "Blessing of " .. f.kind
			b:Show()
		elseif n == 1 then
			-- none at all: the one you last had (or Might), glowing
			local want = A.char.lastBlessing or "Blessing of Might"
			local _, icon = spellInfo(want)
			if not icon then _, icon = spellInfo("Blessing of Might") end
			if icon then
				b.icon:SetTexture(icon)
				b.icon:SetDesaturated(true)
				b.cd:Clear()
				b.missing = want
				if A.db.cdPulse ~= false then b.glow:Show(); b.glow.pulse:Play() end
				b:Show()
			else
				b:Hide()   -- no blessing learned yet
			end
		else
			b:Hide()
		end
	end
	layoutRow()
end

local function updateAura()
	if not conf.stance then return end
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	if n == 0 then
		auraIcon:Hide()
		layoutRow()
		return
	end
	auraIcon:Show()
	layoutRow()
	-- the stance bar shows a generic "active" glow for the current form; use
	-- the aura spell's own icon so you can tell which one is up
	local function formIcon(i)
		local icon, _, _, spellID = GetShapeshiftFormInfo(i)
		if spellID then
			local ok, t = pcall(C_Spell.GetSpellTexture, spellID)
			if ok and t then return t end
			if GetSpellTexture then
				ok, t = pcall(GetSpellTexture, spellID)
				if ok and t then return t end
			end
		end
		return icon
	end
	local active
	for i = 1, n do
		local _, isActive = GetShapeshiftFormInfo(i)
		if isActive then active = i; auraIcon.icon:SetTexture(formIcon(i)) end
	end
	auraIcon.form = active
	if not active then auraIcon.icon:SetTexture(formIcon(1)) end
	auraIcon.icon:SetDesaturated(not active)
	auraIcon.off:Hide()
	if active then
		auraIcon.glow:Hide(); auraIcon.glow.pulse:Stop()
	elseif A.db.cdPulse == false then
		auraIcon.glow:Hide(); auraIcon.glow.pulse:Stop()
	elseif not auraIcon.glow:IsShown() then
		auraIcon.glow:Show(); auraIcon.glow.pulse:Play()
	end
end

-- Seal: the player's buff whose name starts with conf.buff
local seal = {}
local function updateSeal()
	seal.name, seal.exp, seal.dur = nil, nil, nil
	local i = 1
	while true do
		local d = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not d then break end
		local ok, match = pcall(function() return d.name and d.name:find("^" .. conf.buff) ~= nil end)
		if ok and match then
			seal.name, seal.icon, seal.exp, seal.dur = d.name, d.icon, d.expirationTime, d.duration
			break
		end
		i = i + 1
	end
	if seal.name then
		sealIcon.icon:SetTexture(seal.icon)
		sealIcon.icon:SetDesaturated(false)
		sealName:SetText((seal.name:gsub("^Seal of ", "")))
		sealName:SetTextColor(1, 0.95, 0.85)
		sealBar:Show()
		sealEdge:Hide(); sealEdge.pulse:Stop()
	else
		sealIcon.icon:SetTexture("Interface\\Icons\\Spell_Holy_RighteousnessAura")
		sealIcon.icon:SetDesaturated(true)
		-- no seal: no bar; the greyed icon (pulsing in combat) is the reminder
		sealBar:Hide()
		local fight = InCombatLockdown() and A.db.cdPulse ~= false
		sealEdge:SetShown(fight)
		if fight then sealEdge.pulse:Play() else sealEdge.pulse:Stop() end
	end
end

local function tickSeal()
	if not seal.name then return end
	local ok, left, frac = pcall(function()
		if not (seal.dur and seal.dur > 0) then error("no duration") end
		local l = seal.exp - GetTime()
		return l, l / seal.dur
	end)
	if ok then
		sealBar:SetValue(math.max(0, math.min(1, frac)))
		sealTime:SetFormattedText("%ds", math.max(0, math.ceil(left)))
		-- last 5 seconds go red
		if left < 5 then sealBar:SetStatusBarColor(0.80, 0.30, 0.18)
		else sealBar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end
	else
		sealBar:SetValue(1)
		sealTime:SetText("")
	end
end

-- Swing timer
local attacking, lastSwing, speed = false, nil, nil
local MELEE = { WOUND = true, MISS = true, DODGE = true, PARRY = true, BLOCK = true, ABSORB = true, RESIST = true, DEFLECT = true, EVADE = true, IMMUNE = true }

-- Speed, best source first:
--   1. UnitAttackSpeed (includes haste) when the client lets us read it
--   2. measured gaps between your swings, kept only when close to the weapon
--   3. the main-hand weapon's tooltip ("Speed 1.80"), always readable
local learned, tipSpeed
local function readTooltipSpeed()
	tipSpeed = nil
	local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and C_TooltipInfo.GetInventoryItem("player", 16)
	for _, line in ipairs(data and data.lines or {}) do
		for k = 1, 2 do
			local t = k == 1 and line.rightText or line.leftText   -- either may be missing
			-- "Speed 1.80" (any one-word label, decimal point or comma)
			local ok, v = pcall(function()
				local num = t and t:match("^%a+%s+(%d+[%.,]%d+)$")
				return num and tonumber((num:gsub(",", ".")))
			end)
			if ok and v and v > 0.8 and v < 5 then tipSpeed = v return end
		end
	end
end

local function weaponSpeed()
	local ok, s = pcall(UnitAttackSpeed, "player")
	if ok and s and not (issecretvalue and issecretvalue(s)) and s > 0 then return s, true end
	if learned then return learned, true end
	if tipSpeed then return tipSpeed, true end
	return 2.5, false
end

local debug = false
function A.SwingDebug()
	debug = not debug
	A.Print("swing debug " .. (debug and "on: hits on your target print here" or "off"))
end

local function onTargetCombat(action, damageType)
	local now = GetTime()
	if debug then
		local a = (issecretvalue and issecretvalue(action)) and "<secret>" or tostring(action)
		local t = (issecretvalue and issecretvalue(damageType)) and "<secret>" or tostring(damageType)
		A.Print(format("UNIT_COMBAT target %s school %s  +%.2fs  attacking=%s", a, t,
			lastSwing and now - lastSwing or 0, tostring(attacking)))
	end
	if not attacking then return end
	local okA, isMelee = pcall(function() return MELEE[action] end)
	if not okA or not isMelee then return end
	-- spells (judgements, seal procs) are holy; melee is physical (school 1)
	local okT, physical = pcall(function() return damageType == nil or damageType == 1 end)
	if okT and not physical then return end
	local s, sure = weaponSpeed()
	if lastSwing then
		local gap = now - lastSwing
		-- the same swing twice (seal proc lands with it), or someone else's hit;
		-- with no trustworthy speed yet, only collapse near-simultaneous events
		if gap < (sure and s * 0.7 or 0.9) then return end
		-- learn the real speed (haste) from gaps close to the weapon's own speed;
		-- a missed reading makes a double gap, which is ignored
		local base = tipSpeed or learned
		if base and math.abs(gap - base) < base * 0.3 then
			learned = learned and (learned * 0.7 + gap * 0.3) or gap
		elseif not base and gap > 1.0 and gap < 4.0 then
			learned = gap
		end
	end
	lastSwing, speed = now, s
end

local function tickSwing()
	if not attacking or not lastSwing then
		swing:SetValue(0)
		swingText:SetText("")
		swing:SetAlpha(attacking and 0.7 or 0.35)
		return
	end
	local s = speed or weaponSpeed()
	local t = GetTime() - lastSwing
	if t > s * 2.2 then lastSwing = nil return end   -- lost track (out of range, stunned)
	swing:SetAlpha(1)
	swing:SetValue(math.min(1, t / s))
	swingText:SetFormattedText("%.1f", math.max(0, s - t))
end

---------------------------------------------------------------------------
-- Placement and move mode
---------------------------------------------------------------------------
local function place()
	if not panel then return end
	panel:ClearAllPoints()
	local p = A.db.pos.cooldowns
	if p then
		panel:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
		return
	end
	local top, cx = A.ActionBarsTop and A.ActionBarsTop()
	if top and cx then
		panel:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cx, top + 10)
	else
		panel:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 200)
	end
end
A.PlaceCooldowns = place

-- settings window: pulse on missing buffs toggled
function A.CooldownsRefresh()
	if not panel then return end
	updateBlessings(); updateAura(); updateSeal()
end

local handle
local function move(cmd)
	if cmd == "reset" then A.db.pos.cooldowns = nil; place() return end
	if not handle then
		handle = CreateFrame("Frame", nil, UIParent)
		handle:SetAllPoints(panel)
		handle:SetFrameStrata("DIALOG")
		handle:EnableMouse(true)
		handle:RegisterForDrag("LeftButton")
		local t = handle:CreateTexture(nil, "BACKGROUND")
		t:SetAllPoints()
		t:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.3)
		local l = handle:CreateFontString(nil, "OVERLAY")
		l:SetFont(A.FONT_TITLE, 14, "OUTLINE")
		l:SetPoint("CENTER")
		l:SetText("Cooldowns")
		handle:SetScript("OnDragStart", function() panel:StartMoving() end)
		handle:SetScript("OnDragStop", function()
			panel:StopMovingOrSizing()
			local point, _, rel, x, y = panel:GetPoint(1)
			A.db.pos.cooldowns = { point, "UIParent", rel, math.floor(x + 0.5), math.floor(y + 0.5) }
		end)
	end
	handle:SetShown(cmd == "unlock")
	if cmd == "unlock" then panel:SetAlpha(1) end
end

local function fade()
	if not panel then return end
	local fight = InCombatLockdown() or attacking
	panel:Show()
	panel:SetAlpha(fight and 1 or (A.db.cdFadeOOC == false and 1 or 0.55))
end

---------------------------------------------------------------------------
A.Module("cooldowns", function()
	local _, class = UnitClass("player")
	conf = CLASS[class]
	if not conf then return end   -- only classes with a list (paladin for now)

	build()
	rebuild()
	place()
	-- the cast bar moves into the panel
	A.castSlot = castSlot
	if A.PlaceCastBar then A.PlaceCastBar() end

	local acc = 0
	panel:SetScript("OnUpdate", function(_, el)
		tickSwing()
		acc = acc + el
		if acc > 0.1 then acc = 0; tickSeal() end
	end)

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB",
	                     "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UNIT_POWER_FREQUENT",
	                     "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	                     "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT",
	                     "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
	local tc = CreateFrame("Frame")
	pcall(tc.RegisterUnitEvent, tc, "UNIT_COMBAT", "target")
	tc:SetScript("OnEvent", function(_, _, _, action, _, _, damageType) onTargetCombat(action, damageType) end)
	local sp = CreateFrame("Frame")
	pcall(sp.RegisterUnitEvent, sp, "UNIT_ATTACK_SPEED", "player")
	sp:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	sp:RegisterEvent("PLAYER_ENTERING_WORLD")
	sp:SetScript("OnEvent", function(_, e, slot)
		if e ~= "UNIT_ATTACK_SPEED" and (e == "PLAYER_ENTERING_WORLD" or slot == 16) then
			learned = nil
			C_Timer.After(0.5, readTooltipSpeed)
		end
		speed = weaponSpeed()
	end)

	ev:SetScript("OnEvent", function(_, e, unit)
		if e == "UNIT_POWER_FREQUENT" and unit ~= "player" then return end
		if e == "SPELLS_CHANGED" or e == "LEARNED_SPELL_IN_TAB" or e == "PLAYER_ENTERING_WORLD" then
			rebuild()
			place()
		end
		if e == "PLAYER_ENTER_COMBAT" then attacking, lastSwing = true, nil end   -- first hit starts the clock
		if e == "PLAYER_LEAVE_COMBAT" then attacking, lastSwing = false, nil end
		if e == "UNIT_AURA" or e == "PLAYER_ENTERING_WORLD" or e == "PLAYER_REGEN_DISABLED" or e == "PLAYER_REGEN_ENABLED" then
			updateSeal()
		end
		if e:find("SHAPESHIFT") or e == "PLAYER_ENTERING_WORLD" or e == "SPELLS_CHANGED" or e == "UNIT_AURA" then
			updateAura()
			updateBlessings()
		end
		updateCooldowns()
		fade()
	end)

	-- ride along with /ox unlock | lock | reset
	local orig = A.MoveMode
	A.MoveMode = function(cmd)
		if orig then orig(cmd) end
		move(cmd)
		if cmd ~= "unlock" then fade() end
	end
end)
