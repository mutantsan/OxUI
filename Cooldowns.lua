-- OxUI Cooldowns: a class panel above the action bars, under the unit frames.
-- Top to bottom:
--   * top row (small icons): stance / aura / form, paladin blessings, the
--     class's self-buffs (glowing reminder when one is missing), shaman totems
--   * main row: an icon and a bar for the class's key timer (seal, Slice and
--     Dice, Battle Shout, weapon imbue), with the attack timer tucked under it.
--     Classes without one get the attack timer as the main bar.
--   * important cooldowns: only the ones you know; sweep + seconds left, dimmed
--     when unusable (no mana, wrong target), bright when ready
--   * the cast bar, built in
-- Faded out of combat. Moves with /ox unlock (the cast bar moves with it).
--
-- Attack timer: whichever is running, in this order
--   * Auto Shot / wand (Shoot): from your own UNIT_SPELLCAST_SUCCEEDED
--   * melee swing: this client has no combat log, so swings are read from the
--     target's UNIT_COMBAT events (physical hits / misses while you auto-attack,
--     debounced against your weapon speed). Solo it is exact; in a group
--     another player's melee on the same target can now and then reset it.
--   * five-second rule (mana users): 5s after a spell that cost mana, when
--     spirit regen starts again

local _, A = ...

local I = "Interface\\Icons\\"

-- Per class:
--   stance      show the active stance / aura / form first in the top row
--   stanceNeed  glow when no form is up (paladin aura, warrior stance)
--   blessings   paladin: blessings on you (special: up to 3, remembered)
--   groups      self-buffs: match = name patterns, cast = spells to remind with
--               (first known; the last one you had wins)
--   totems      shaman: the four totem slots
--   bar         main timer: kind "buff" (match/strip/icon/pulse) or "imbue"
--   cds         cooldowns by spell name, in priority order (the first `max` known)
local CLASS = {
	PALADIN = {
		stance = true, stanceNeed = true,
		blessings = { "Might", "Kings", "Wisdom", "Salvation", "Light", "Sanctuary" },
		bar = { match = { "^Seal of " }, strip = "^Seal of ", icon = I .. "Spell_Holy_RighteousnessAura", pulse = true },
		cds = {
			"Holy Strike", "Judgement", "Hammer of Justice", "Consecration", "Exorcism", "Holy Shock",
			"Hammer of Wrath", "Holy Wrath", "Divine Favor", "Repentance",
			"Blessing of Protection", "Divine Protection", "Divine Shield", "Lay on Hands",
		},
	},
	WARRIOR = {
		stance = true, stanceNeed = true,
		bar = { match = { "^Battle Shout$" }, icon = I .. "Ability_Warrior_BattleShout", pulse = true },
		cds = {
			"Overpower", "Revenge", "Shield Slam", "Mortal Strike", "Bloodthirst", "Whirlwind",
			"Charge", "Intercept", "Pummel", "Shield Bash", "Bloodrage", "Berserker Rage",
			"Death Wish", "Sweeping Strikes", "Recklessness", "Shield Wall", "Retaliation",
			"Last Stand", "Intimidating Shout", "Disarm", "Taunt",
		},
	},
	ROGUE = {
		bar = { match = { "^Slice and Dice$" }, icon = I .. "Ability_Rogue_SliceDice" },
		cds = {
			"Kick", "Gouge", "Kidney Shot", "Blind", "Sprint", "Evasion", "Vanish",
			"Adrenaline Rush", "Blade Flurry", "Cold Blood", "Preparation", "Premeditation",
			"Riposte", "Ghostly Strike", "Feint", "Distract",
		},
	},
	HUNTER = {
		groups = {
			{ key = "aspect", match = { "^Aspect of " }, cast = { "Aspect of the Hawk", "Aspect of the Monkey" } },
			{ key = "trueshot", match = { "^Trueshot Aura$" }, cast = { "Trueshot Aura" } },
		},
		cds = {
			"Aimed Shot", "Multi-Shot", "Arcane Shot", "Concussive Shot", "Rapid Fire",
			"Bestial Wrath", "Intimidation", "Scatter Shot", "Wyvern Sting", "Counterattack",
			"Mongoose Bite", "Raptor Strike", "Disengage", "Feign Death", "Freezing Trap",
		},
	},
	MAGE = {
		groups = {
			{ key = "armor", match = { "^Frost Armor$", "^Ice Armor$", "^Mage Armor$" },
			  cast = { "Mage Armor", "Ice Armor", "Frost Armor" } },
			{ key = "int", match = { "^Arcane Intellect$", "^Arcane Brilliance$" }, cast = { "Arcane Intellect" } },
		},
		cds = {
			"Fire Blast", "Frost Nova", "Cone of Cold", "Counterspell", "Blink", "Blast Wave",
			"Ice Barrier", "Presence of Mind", "Arcane Power", "Combustion", "Cold Snap",
			"Ice Block", "Evocation", "Fire Ward", "Frost Ward",
		},
	},
	PRIEST = {
		groups = {
			{ key = "fort", match = { "Fortitude$" }, cast = { "Power Word: Fortitude" } },
			{ key = "inner", match = { "^Inner Fire$" }, cast = { "Inner Fire" } },
		},
		cds = {
			"Mind Blast", "Power Word: Shield", "Psychic Scream", "Silence", "Fade",
			"Inner Focus", "Power Infusion", "Desperate Prayer", "Fear Ward", "Holy Nova",
		},
	},
	WARLOCK = {
		groups = {
			{ key = "armor", match = { "^Demon Armor$", "^Demon Skin$" }, cast = { "Demon Armor", "Demon Skin" } },
		},
		cds = {
			"Shadowburn", "Conflagrate", "Death Coil", "Howl of Terror", "Amplify Curse",
			"Shadow Ward", "Fel Domination", "Curse of Doom", "Inferno", "Soul Fire",
		},
	},
	DRUID = {
		stance = true, stanceNeed = false,   -- caster form is a normal state
		groups = {
			{ key = "motw", match = { "of the Wild$" }, cast = { "Mark of the Wild" } },
		},
		cds = {
			"Bash", "Feral Charge", "Tiger's Fury", "Enrage", "Frenzied Regeneration",
			"Faerie Fire (Feral)", "Dash", "Barkskin", "Innervate", "Nature's Swiftness",
			"Swiftmend", "Rebirth", "Hurricane", "Tranquility", "Challenging Roar",
		},
	},
	SHAMAN = {
		totems = true,
		groups = {
			{ key = "shield", match = { "^Lightning Shield$" }, cast = { "Lightning Shield" } },
		},
		bar = { kind = "imbue", icon = I .. "Spell_Nature_RockBiter", pulse = true,
		        cast = { "Windfury Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Rockbiter Weapon" } },
		cds = {
			"Earth Shock", "Stormstrike", "Elemental Mastery", "Nature's Swiftness",
			"Grounding Totem", "Fire Nova Totem", "Earthbind Totem", "Mana Tide Totem",
			"Chain Lightning", "Reincarnation",
		},
	},
}

local MAX_CDS = 10
local MANA_ICON = I .. "Spell_Nature_ManaRegenTotem"
local AUTO_SPELL = { [75] = "Auto Shot", [5019] = "Shoot" }   -- by ID; names as fallback below

local ICON, GAP, W = 30, 4, 350
local SWING_H = 6
local TOP_SZ = 24   -- top row icons

local panel, lower, auraIcon, mainIcon, mainBar, mainName, mainTime, mainEdge, swing, swingText, castSlot
local blessIcons, groupIcons, totemIcons, buttons = {}, {}, {}, {}
local conf, class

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

-- first known spell of a list; `prefer` (the one you used last) goes first
local function firstKnown(list, prefer)
	if prefer then
		local id, icon = spellInfo(prefer)
		if known(id) then return prefer, icon end
	end
	for _, name in ipairs(list or {}) do
		local id, icon = spellInfo(name)
		if known(id) then return name, icon end
	end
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

local function matches(name, list)
	for _, p in ipairs(list) do if name:find(p) then return true end end
	return false
end

-- Player buff matching any pattern. Returns data, index; or nil, uncertain
-- (uncertain: some names could not be read, e.g. secret in combat).
local function findBuff(list)
	local unsure = false
	for i = 1, 40 do
		local d = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not d then break end
		local ok, hit = pcall(matches, d.name, list)
		if not ok then unsure = true
		elseif hit then return d, i end
	end
	return nil, unsure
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

-- Small top-row icon with a pulsing amber "missing" glow and a tooltip.
local function topIcon(onEnter)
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
	function b.setGlow(on)
		on = on and A.db.cdPulse ~= false
		if on and not b.glow:IsShown() then b.glow:Show(); b.glow.pulse:Play()
		elseif not on then b.glow:Hide(); b.glow.pulse:Stop() end
	end
	-- time left only in the last 10 minutes; the sweep alone before that
	function b.showTime()
		local ok, near = pcall(function() return b.expires and b.expires - GetTime() < 600 end)
		pcall(b.cd.SetHideCountdownNumbers, b.cd, not (ok and near))
	end
	b:EnableMouse(true)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		onEnter(self)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

-- buff found -> icon, sweep, tooltip; or a glowing reminder of `want`
local function showBuff(b, d, index)
	b.missing, b.auraIndex, b.expires = nil, index, nil
	b.icon:SetTexture(d.icon)
	b.icon:SetDesaturated(false)
	if not pcall(function()
		if d.duration and d.duration > 0 then
			b.cd:SetCooldown(d.expirationTime - d.duration, d.duration)
			b.expires = d.expirationTime + 0
		else
			b.cd:Clear()
		end
	end) then b.cd:Clear() end
	b.showTime()
	b.setGlow(false)
	b:Show()
end

local function showMissing(b, want, icon)
	b.missing, b.auraIndex, b.expires = want, nil, nil
	b.icon:SetTexture(icon)
	b.icon:SetDesaturated(true)
	b.cd:Clear()
	b.setGlow(true)
	b:Show()
end

local function buffTooltip(self)
	if self.missing then
		GameTooltip:AddLine("Missing", 1, 0.7, 0.3)
		GameTooltip:AddLine("Cast " .. self.missing, 1, 1, 1)
	elseif self.auraIndex then
		GameTooltip:SetUnitBuff("player", self.auraIndex)
	end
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

	lower = CreateFrame("Frame", nil, panel)
	lower:SetSize(W, 1)
	lower:SetPoint("TOPLEFT", 0, 0)

	-- top row: stance, blessings, self-buffs, totems (placed by layoutRow)
	auraIcon = topIcon(function(self)
		if self.form then GameTooltip:SetShapeshift(self.form)
		else GameTooltip:AddLine(class == "WARRIOR" and "No stance" or "No aura", 1, 0.45, 0.35) end
	end)
	for i = 1, 3 do
		blessIcons[i] = topIcon(function(self)
			if self.missing then
				GameTooltip:AddLine("No blessing", 1, 0.7, 0.3)
				GameTooltip:AddLine("Bless yourself: " .. self.missing, 1, 1, 1)
			elseif self.auraIndex then
				GameTooltip:SetUnitBuff("player", self.auraIndex)
			end
		end)
	end
	for i in ipairs(conf.groups or {}) do groupIcons[i] = topIcon(buffTooltip) end
	if conf.totems then
		for i = 1, 4 do
			local b = topIcon(function(self)
				if GameTooltip.SetTotem then GameTooltip:SetTotem(self.slot) else GameTooltip:AddLine(self.name or "") end
			end)
			b.slot = i
			totemIcons[i] = b
		end
	end
	C_Timer.NewTicker(5, function()
		for _, list in ipairs({ blessIcons, groupIcons }) do
			for _, b in ipairs(list) do if b:IsShown() and b.expires then b.showTime() end end
		end
	end)

	-- main row (full width): icon, then the main bar with the attack timer under it
	mainIcon = iconButton(panel)
	mainIcon:SetPoint("TOPLEFT", lower, "TOPLEFT", 0, 0)
	mainBar = plainBar(panel, 17)
	mainBar:SetPoint("TOPLEFT", mainIcon, "TOPRIGHT", 7, -2)
	mainBar:SetPoint("RIGHT", panel, "RIGHT", -2, 0)
	mainBar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	local txt = CreateFrame("Frame", nil, mainBar)
	txt:SetAllPoints()
	txt:SetFrameLevel(mainBar.edge:GetFrameLevel() + 1)
	mainName = txt:CreateFontString(nil, "OVERLAY")
	mainName:SetFont(A.FONT_BODY, 11, "OUTLINE")
	mainName:SetPoint("LEFT", 6, 0)
	mainName:SetTextColor(1, 0.95, 0.85)
	mainTime = txt:CreateFontString(nil, "OVERLAY")
	mainTime:SetFont(A.FONT_BODY, 11, "OUTLINE")
	mainTime:SetPoint("RIGHT", -6, 0)
	mainTime:SetTextColor(1, 0.95, 0.85)
	-- red pulse for a missing key buff in combat
	mainEdge = mainIcon:CreateTexture(nil, "OVERLAY")
	mainEdge:SetPoint("TOPLEFT", -3, 3)
	mainEdge:SetPoint("BOTTOMRIGHT", 3, -3)
	mainEdge:SetColorTexture(0.85, 0.15, 0.1, 0.45)
	mainEdge:SetBlendMode("ADD")
	mainEdge:Hide()
	local pulse = mainEdge:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local a = pulse:CreateAnimation("Alpha")
	a:SetFromAlpha(1); a:SetToAlpha(0.15); a:SetDuration(0.6)
	mainEdge.pulse = pulse

	swing = plainBar(panel, SWING_H)
	-- same width as the main bar, both edges aligned; the fill alone shows the timing
	swing:SetPoint("BOTTOMLEFT", mainIcon, "BOTTOMRIGHT", 7, 1)
	swing:SetPoint("RIGHT", mainBar, "RIGHT", 0, 0)
	swing:SetStatusBarColor(A.C.steel[1], A.C.steel[2], A.C.steel[3])
	swing:SetValue(0)
	swingText = swing:CreateFontString(nil, "OVERLAY")
	swingText:SetFont(A.FONT_BODY, 10, "OUTLINE")
	swingText:SetPoint("LEFT", swing, "RIGHT", 6, 0)
	swingText:Hide()
	swing:SetAlpha(0.35)
	-- no key buff for this class: the attack timer is the main bar
	swing:SetShown(conf.bar ~= nil)

	-- cooldown row, centered (laid out in rebuild)
	for i = 1, MAX_CDS do
		local b = iconButton(panel)
		b:Hide()
		buttons[i] = b
	end

	-- cast bar slot (no idle casing: it appears only while casting)
	castSlot = CreateFrame("Frame", nil, panel)
	castSlot:SetSize(260, 16)
	castSlot:SetPoint("TOPLEFT", lower, "TOPLEFT", (W - A.Tune("cb.w")) / 2 + 20, -(ICON + 10 + ICON + 22))

	panel:SetHeight(ICON + 10 + ICON + 22 + 16)
end

---------------------------------------------------------------------------
-- Cooldowns
---------------------------------------------------------------------------
local list = {}   -- { id, icon } of known cooldowns

local function rebuild()
	wipe(list)
	for _, name in ipairs(conf.cds) do
		local id, icon = spellInfo(name)
		if known(id) and #list < MAX_CDS then list[#list + 1] = { id = id, icon = icon } end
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

local function plainVal(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end

-- Greyed while the sweep runs: driven by the cooldown frame itself, which knows
-- even when the numbers are hidden from us (in combat on this client).
local function watchSweep(b)
	if b.oxWatch then return end
	b.oxWatch = true
	local function paint()
		local on = b.cd:IsShown()
		b.onCD = on
		b.icon:SetDesaturated(on)
		if b.noMana then b.icon:SetVertexColor(0.45, 0.55, 1)
		elseif on or b.unusable then b.icon:SetVertexColor(0.55, 0.55, 0.55)
		else b.icon:SetVertexColor(1, 1, 1) end
	end
	b.paint = paint
	b.cd:HookScript("OnShow", paint)
	b.cd:HookScript("OnHide", paint)
	b.cd:HookScript("OnCooldownDone", function() b.cd:Hide(); paint() end)
end

-- One button's cooldown. Readable numbers: as before (the global cooldown is
-- ignored). Hidden numbers (combat): the client's duration object goes straight
-- into the sweep, which runs it without us reading anything.
local function applyCooldown(b)
	local info = C_Spell and C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(b.spell)
	local start, dur
	if info then start, dur = info.startTime, info.duration else start, dur = cooldownOf(b.spell) end
	if plainVal(dur) and plainVal(start) then
		if dur > 1.5 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
		return
	end
	-- hidden: the global cooldown flag is usually still readable
	if info and plainVal(info.isOnGCD) and info.isOnGCD then return end   -- keep what is shown
	local getDur = C_Spell and C_Spell.GetSpellCooldownDuration
	if getDur and b.cd.SetCooldownFromDurationObject then
		local ok, d = pcall(getDur, b.spell)
		if ok and d and pcall(b.cd.SetCooldownFromDurationObject, b.cd, d, true) then return end
	end
	-- last try: hand the hidden numbers over as they are
	if start and dur then pcall(b.cd.SetCooldown, b.cd, start, dur) end
end

local function updateCooldowns()
	for _, b in ipairs(buttons) do
		if b:IsShown() and b.spell then
			watchSweep(b)
			applyCooldown(b)
			-- usable / out of mana: only when the answer is readable
			local okU, u, noMana = pcall(usable, b.spell)
			b.unusable = okU and plainVal(u) and not u or false
			b.noMana = okU and plainVal(noMana) and noMana or false
			b.paint()
		end
	end
end

---------------------------------------------------------------------------
-- Top row
---------------------------------------------------------------------------
-- Left to right: stance, blessings, self-buffs, totems; the rest of the panel
-- sits under it, or at the top when the row is empty. The panel's bottom stays
-- put, so nothing moves toward the action bars.
local function layoutRow()
	local prev
	local function put(f)
		f:ClearAllPoints()
		if prev then f:SetPoint("TOPLEFT", prev, "TOPRIGHT", 4, 0) else f:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0) end
		prev = f
	end
	if auraIcon:IsShown() then put(auraIcon) end
	for _, l in ipairs({ blessIcons, groupIcons, totemIcons }) do
		for _, b in ipairs(l) do if b:IsShown() then put(b) end end
	end
	local top = prev and (TOP_SZ + 6) or 0
	lower:ClearAllPoints()
	lower:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -top)
	panel:SetHeight(top + ICON + 10 + ICON + 22 + 16)
end

-- Blessings on you, by the names in conf.blessings (Greater ones count).
local function updateBlessings()
	if not conf.blessings then return end
	local found, unsure = {}, false
	for i = 1, 40 do
		if #found >= 3 then break end
		local d = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not d then break end
		local ok, kind = pcall(function()
			local which = d.name and d.name:match("Blessing of (%a+)")
			for _, k in ipairs(conf.blessings) do if which == k then return k end end
		end)
		if not ok then unsure = true
		elseif kind then found[#found + 1] = { d = d, index = i, kind = kind } end
	end
	if #found == 0 and unsure then return end   -- names unreadable right now: keep what is shown
	for n, b in ipairs(blessIcons) do
		local f = found[n]
		if f then
			showBuff(b, f.d, f.index)
			A.char.lastBlessing = "Blessing of " .. f.kind
		elseif n == 1 then
			-- none at all: the one you last had (or Might), glowing
			local want = A.char.lastBlessing or "Blessing of Might"
			local _, icon = spellInfo(want)
			if not icon then _, icon = spellInfo("Blessing of Might") end
			if icon then showMissing(b, want, icon) else b:Hide() end   -- no blessing learned yet
		else
			b:Hide()
		end
	end
end

-- Self-buffs: shown while up; a glowing reminder when missing and you know a spell for it.
local function updateGroups()
	if not conf.groups then return end
	A.char.lastBuff = A.char.lastBuff or {}
	for i, g in ipairs(conf.groups) do
		local b = groupIcons[i]
		local d, index = findBuff(g.match)
		if d then
			showBuff(b, d, index)
			pcall(function() A.char.lastBuff[g.key] = d.name .. "" end)
		elseif index ~= true then   -- index is "uncertain" here; keep the icon as it is
			local want, icon = firstKnown(g.cast, A.char.lastBuff[g.key])
			if want then showMissing(b, want, icon) else b:Hide() end
		end
	end
end

local function updateTotems()
	if not conf.totems or not GetTotemInfo then return end
	for i, b in ipairs(totemIcons) do
		local ok, have, name, start, dur, icon = pcall(GetTotemInfo, i)
		local okS, show = pcall(function() return ok and have and name and name ~= "" end)
		if okS and show then
			b.name = name
			b.icon:SetTexture(icon)
			if not pcall(b.cd.SetCooldown, b.cd, start, dur) then b.cd:Clear() end
			pcall(b.cd.SetHideCountdownNumbers, b.cd, false)
			b:Show()
		else
			b:Hide()
		end
	end
end

-- Stance / aura / form: the active one on Blizzard's stance bar, with the
-- spell's own icon (the bar shows a generic "active" glow for it).
local function updateAura()
	if not conf.stance then return end
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	if n == 0 then auraIcon:Hide() return end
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
	if not active and not conf.stanceNeed then auraIcon:Hide() return end   -- druid in caster form
	auraIcon:Show()
	if not active then auraIcon.icon:SetTexture(formIcon(1)) end
	auraIcon.icon:SetDesaturated(not active)
	auraIcon.setGlow(not active)
end

local function updateTop()
	updateAura(); updateBlessings(); updateGroups(); updateTotems()
	layoutRow()
end

---------------------------------------------------------------------------
-- Main bar: the class's key timer
---------------------------------------------------------------------------
local main = {}

-- weapon imbue: name from the weapon's tooltip ("Flametongue 3 (5 min)")
local function imbueName()
	local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and C_TooltipInfo.GetInventoryItem("player", 16)
	for _, line in ipairs(data and data.lines or {}) do
		local ok, n = pcall(function()
			local t = line.leftText and line.leftText:match("^(.-) %(%d+ %a+%)$")
			return t and (t:gsub(" %d+$", ""))
		end)
		if ok and n and n ~= "" then return n end
	end
end

local durs = {}   -- last readable duration per buff name (seals 30s); times casts when auras are unreadable
local function plainNum(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end

-- Draw the main row from `main`.
local function renderMain()
	local bar = conf.bar
	if main.name then
		mainIcon.icon:SetTexture(main.icon)
		mainIcon.icon:SetDesaturated(false)
		local label = main.name
		if bar.strip then pcall(function() label = label:gsub(bar.strip, "") end) end
		pcall(mainName.SetText, mainName, label)
		mainBar:Show()
		mainEdge:Hide(); mainEdge.pulse:Stop()
	else
		local icon = bar.icon
		if bar.cast then
			local _, ic = firstKnown(bar.cast, A.char.lastImbue)
			icon = ic or icon
		end
		mainIcon.icon:SetTexture(icon)
		mainIcon.icon:SetDesaturated(true)
		-- missing: no bar; the greyed icon (pulsing in combat) is the reminder
		mainBar:Hide()
		local fight = bar.pulse and InCombatLockdown() and A.db.cdPulse ~= false
		mainEdge:SetShown(fight or false)
		if fight then mainEdge.pulse:Play() else mainEdge.pulse:Stop() end
	end
end

local function updateImbue()
	local was = main.name
	main.name, main.exp, main.dur, main.icon = nil, nil, nil, nil
	local ok, has, ms = pcall(GetWeaponEnchantInfo)
	local okH, up = pcall(function() return ok and has and ms and ms > 0 end)
	if okH and up then
		local left = ms / 1000
		-- duration is not given: imbues last 5 minutes (30 for longer ones)
		main.dur = left > 300 and 1800 or 300
		main.exp = GetTime() + left
		main.name = imbueName() or was or "Imbue"
		local _, icon = spellInfo(main.name .. " Weapon")
		main.icon = icon or GetInventoryItemTexture("player", 16)
		A.char.lastImbue = main.name .. " Weapon"
	end
end

-- Key buff. Exact times from the aura when readable; otherwise the bar runs
-- from your own cast (mainFromCast), so a recast in combat restarts it.
local function updateBuff()
	local bar = conf.bar
	local now = GetTime()
	local d, unsure = findBuff(bar.match)
	if d then
		local okN, name = pcall(function() return d.name .. "" end)
		if okN and plainNum(d.expirationTime) and plainNum(d.duration) and d.duration > 0 then
			main.exp, main.dur = d.expirationTime, d.duration
			durs[name] = d.duration
			main.castAt = nil
		elseif not (main.castAt and main.name == name) then
			-- times hidden and no cast of ours to go by: no countdown
			main.exp, main.dur = nil, nil
		end
		main.name, main.icon = okN and name or main.name, d.icon
		main.auraID = d.auraInstanceID
		return
	end
	-- not found by name; if names are unreadable, trust our last cast while it should still run
	if unsure == true and main.name and main.exp then
		local ok, running = pcall(function() return main.exp > now end)
		-- the aura we last saw is gone (Judgement used it, or it was recast): only
		-- a cast of ours in the last moment keeps the bar
		local get = C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID
		local gone = main.auraID and get and not main.castAt and get("player", main.auraID) == nil
		if gone and main.castAt == nil then running = false end
		if ok and running then return end
	end
	main.name, main.exp, main.dur, main.icon, main.castAt = nil, nil, nil, nil, nil
end

local function updateMain()
	local bar = conf.bar
	if not bar then return end
	if bar.kind == "imbue" then updateImbue() else updateBuff() end
	renderMain()
end

local function spellName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	if GetSpellInfo then return (GetSpellInfo(id)) end
end

-- Your own cast of the key buff (Seal of X, Battle Shout, Slice and Dice):
-- restart the bar now with the duration last read from the aura.
local function mainFromCast(spellID)
	local bar = conf.bar
	if not bar or bar.kind == "imbue" then return end
	local ok, name = pcall(function()
		local n = spellName(spellID)
		return n and matches(n, bar.match) and (n .. "") or nil
	end)
	if not (ok and name) then return end
	local now = GetTime()
	main.name, main.castAt, main.auraID = name, now, nil
	main.dur = durs[name] or (main.name == name and main.dur) or bar.dur or 30
	main.exp = now + main.dur
	local okI, icon = pcall(function() return C_Spell.GetSpellTexture(spellID) end)
	if okI and icon then main.icon = icon end
	renderMain()
	-- the aura may land a moment later with exact times
	C_Timer.After(0.2, updateMain)
end

local function tickMain()
	if not conf.bar or not main.name then return end
	local ok, left, frac = pcall(function()
		if not (main.dur and main.dur > 0) then error("no duration") end
		local l = main.exp - GetTime()
		return l, l / main.dur
	end)
	if ok then
		mainBar:SetValue(math.max(0, math.min(1, frac)))
		if left >= 60 then mainTime:SetFormattedText("%dm", math.ceil(left / 60))
		else mainTime:SetFormattedText("%ds", math.max(0, math.ceil(left))) end
		-- last 5 seconds go red
		if left < 5 then mainBar:SetStatusBarColor(0.80, 0.30, 0.18)
		else mainBar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end
	else
		mainBar:SetValue(1)
		mainTime:SetText("")
	end
end

---------------------------------------------------------------------------
-- Attack timer: Auto Shot / wand, melee swing, five-second rule
---------------------------------------------------------------------------
local attacking, lastSwing, speed = false, nil, nil
local shooting, lastShot, shotName = false, nil, nil
local fsr   -- time of the last spell that cost mana
local timerIdle = false  -- nothing to time: the panel looks four times a second instead of every frame
local MELEE = { WOUND = true, MISS = true, DODGE = true, PARRY = true, BLOCK = true, ABSORB = true, RESIST = true, DEFLECT = true, EVADE = true, IMMUNE = true }

-- "Speed 1.80" on a weapon's tooltip (any one-word label, decimal point or comma)
local function tooltipSpeed(slot)
	local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and C_TooltipInfo.GetInventoryItem("player", slot)
	for _, line in ipairs(data and data.lines or {}) do
		for k = 1, 2 do
			local t = k == 1 and line.rightText or line.leftText   -- either may be missing
			local ok, v = pcall(function()
				local num = t and t:match("^%a+%s+(%d+[%.,]%d+)$")
				return num and tonumber((num:gsub(",", ".")))
			end)
			if ok and v and v > 0.8 and v < 5 then return v end
		end
	end
end

-- Speed, best source first:
--   1. UnitAttackSpeed / UnitRangedDamage (includes haste) when readable
--   2. measured gaps, kept only when close to the weapon's own speed
--   3. the weapon's tooltip, always readable
local learned, tipSpeed, learnedR, tipSpeedR
local function readTooltipSpeeds()
	tipSpeed, tipSpeedR = tooltipSpeed(16), tooltipSpeed(18)
end

local function plain(v) return v and not (issecretvalue and issecretvalue(v)) end

local function weaponSpeed()
	local ok, s = pcall(UnitAttackSpeed, "player")
	if ok and plain(s) and s > 0 then return s, true end
	if learned then return learned, true end
	if tipSpeed then return tipSpeed, true end
	return 2.5, false
end

local function rangedSpeed()
	local ok, s = pcall(UnitRangedDamage, "player")
	if ok and plain(s) and s > 0 then return s, true end
	if learnedR then return learnedR, true end
	if tipSpeedR then return tipSpeedR, true end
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
	-- spells (judgements, seal procs, shocks) have a school; melee is physical (school 1)
	local okT, physical = pcall(function() return damageType == nil or damageType == 1 end)
	if okT and not physical then return end
	local s, sure = weaponSpeed()
	if lastSwing then
		local gap = now - lastSwing
		-- the same swing twice (a proc lands with it), or someone else's hit;
		-- with no trustworthy speed yet, only collapse near-simultaneous events
		if gap < (sure and s * 0.7 or 0.9) then return end
		-- in a group most early hits are someone else's: with a known speed, only a gap
		-- close to it (or a long one, after a missed reading) counts as your swing
		if sure and IsInGroup() and gap < s * 0.9 then return end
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

-- Your own successful casts: Auto Shot / Shoot restart the ranged timer;
-- anything that cost mana starts the five-second rule.
local function autoName(spellID)
	local ok, n = pcall(function() return AUTO_SPELL[spellID] end)
	if ok and n then return n end
	local okN, name = pcall(function()
		local s = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
		return (s == "Auto Shot" or s == "Shoot") and s or nil
	end)
	return okN and name or nil
end

local function costsMana(spellID)
	if not (C_Spell and C_Spell.GetSpellPowerCost) then return false end
	local ok, costs = pcall(C_Spell.GetSpellPowerCost, spellID)
	if not ok or type(costs) ~= "table" then return false end
	local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
	for _, c in ipairs(costs) do
		local okC, yes = pcall(function() return c.type == mana and (c.cost or 0) > 0 end)
		if okC and yes then return true end
	end
	return false
end

local function onCast(spellID)
	-- a spell just went off: its cooldown may only be readable a moment after the
	-- cooldown event (that one often carries just the global cooldown), so look now and twice more
	updateCooldowns()
	C_Timer.After(0.1, updateCooldowns)
	C_Timer.After(0.5, updateCooldowns)
	mainFromCast(spellID)
	local auto = autoName(spellID)
	local now = GetTime()
	if auto then
		shotName = auto
		local s, sure = rangedSpeed()
		if lastShot then
			local gap = now - lastShot
			if gap < (sure and s * 0.7 or 0.9) then return end
			local base = tipSpeedR or learnedR
			if base and math.abs(gap - base) < base * 0.3 then
				learnedR = learnedR and (learnedR * 0.7 + gap * 0.3) or gap
			end
		end
		lastShot = now
	elseif costsMana(spellID) then
		fsr = now
		timerIdle = false
	end
end

local TIMER_LABEL = { shot = nil, swing = "Swing", fsr = "Spirit regen in" }

-- Is auto-attack (spell 6603, "Attack") really still on? The leave-combat event
-- doesn't always come (a killing blow ends the attack without it). nil: can't tell.
local ATTACK = 6603
local function attackOn()
	local fn = (C_Spell and C_Spell.IsCurrentSpell) or IsCurrentSpell
	if not fn then return nil end
	local ok, on = pcall(fn, ATTACK)
	if ok and on ~= nil and not (issecretvalue and issecretvalue(on)) then return on and true or false end
end

local function shootOn()
	if not IsAutoRepeatSpell then return nil end
	local ok, on = pcall(IsAutoRepeatSpell, shotName or "Auto Shot")
	if ok and on ~= nil and not (issecretvalue and issecretvalue(on)) then return on and true or false end
end

-- What the attack timer shows right now: kind, fill 0..1, seconds left
local function currentTimer()
	local now = GetTime()
	if attacking and attackOn() == false then attacking, lastSwing = false, nil end
	if shooting and shootOn() == false then shooting, lastShot = false, nil end
	if shooting then
		if lastShot then
			local s = rangedSpeed()
			local t = now - lastShot
			if t <= s * 2.2 then return "shot", math.min(1, t / s), math.max(0, s - t) end
			lastShot = nil
		end
		return "shot"
	end
	if attacking then
		if lastSwing then
			local s = speed or weaponSpeed()
			local t = now - lastSwing
			if t <= s * 2.2 then return "swing", math.min(1, t / s), math.max(0, s - t) end
			lastSwing = nil   -- lost track (out of range, stunned)
		end
		return "swing"
	end
	if fsr and now - fsr < 5 then
		local t = now - fsr
		return "fsr", t / 5, 5 - t
	end
end

local function timerColor(kind)
	local c = kind == "fsr" and A.C.mana or kind == "shot" and A.C.amber or A.C.steel
	return c[1], c[2], c[3]
end

local function timerIcon(kind)
	if kind == "shot" then return GetInventoryItemTexture("player", 18) or I .. "Ability_Whirlwind" end
	if kind == "swing" then return GetInventoryItemTexture("player", 16) or I .. "INV_Sword_04" end
	if kind == "fsr" then return MANA_ICON end
	if class == "HUNTER" then return GetInventoryItemTexture("player", 18) or I .. "Ability_Whirlwind" end
	if class == "MAGE" or class == "PRIEST" or class == "WARLOCK" then return MANA_ICON end
	return GetInventoryItemTexture("player", 16) or I .. "INV_Sword_04"
end

local lastKind = false   -- false: icon and label not set yet
local function tickTimer()
	local kind, frac, left = currentTimer()
	timerIdle = kind == nil
	if conf.bar then
		-- thin bar under the key timer
		if not kind then
			swing:SetValue(0); swingText:SetText(""); swing:SetAlpha(0.35)
		elseif not frac then
			swing:SetValue(0); swing:SetAlpha(0.7)
		else
			swing:SetAlpha(1)
			swing:SetStatusBarColor(timerColor(kind))
			swing:SetValue(frac)
			swingText:SetFormattedText("%.1f", left)
		end
		return
	end
	-- no key buff: the timer is the main bar, with its own icon and label
	if kind ~= lastKind then
		lastKind = kind
		mainIcon.icon:SetTexture(timerIcon(kind))
		mainIcon.icon:SetDesaturated(kind == nil)
		mainBar:SetStatusBarColor(timerColor(kind))
		mainName:SetText(kind == "shot" and (shotName or "Auto Shot") or TIMER_LABEL[kind] or "")
	end
	mainBar:Show()
	if not kind or not frac then
		mainBar:SetValue(0); mainTime:SetText("")
		mainBar:SetAlpha(kind and 0.8 or 0.45)
	else
		mainBar:SetAlpha(1)
		mainBar:SetValue(frac)
		mainTime:SetFormattedText("%.1f", left)
	end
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
	updateTop(); updateMain()
end

local function fade()
	if not panel then return end
	local fight = InCombatLockdown() or attacking or shooting
	panel:Show()
	panel:SetAlpha(fight and 1 or (A.db.cdFadeOOC == false and 1 or 0.55))
end

---------------------------------------------------------------------------
local P = "Cooldowns"
A.Tunable(P, "cd.w",     "Panel width", 350, 240, 600, 10, { fmt = A.PX })
A.Tunable(P, "cd.icon",  "Cooldown icon size", 30, 18, 48, 1, { fmt = A.PX })
A.Tunable(P, "cd.gap",   "Cooldown icon spacing", 4, 0, 16, 1, { fmt = A.PX })
A.Tunable(P, "cd.max",   "Cooldown icons shown", 10, 1, 10, 1)
A.Tunable(P, "cd.top",   "Stance and buff icon size", 24, 14, 40, 1, { fmt = A.PX })
A.Tunable(P, "cd.swing", "Attack timer height", 6, 3, 16, 1, { fmt = A.PX })

A.Module("cooldowns", function()
	W, ICON, GAP = A.Tune("cd.w"), A.Tune("cd.icon"), A.Tune("cd.gap")
	MAX_CDS, TOP_SZ, SWING_H = A.Tune("cd.max"), A.Tune("cd.top"), A.Tune("cd.swing")
	class = select(2, UnitClass("player"))
	conf = CLASS[class]
	if not conf then return end

	build()
	rebuild()
	place()
	-- the cast bar moves into the panel
	A.castSlot = castSlot
	if A.PlaceCastBar then A.PlaceCastBar() end

	local acc, imb, idle = 0, 0, 0
	panel:SetScript("OnUpdate", function(_, el)
		if timerIdle then
			idle = idle + el
			if idle > 0.25 then idle = 0; tickTimer() end
		else
			tickTimer()
		end
		acc = acc + el
		if acc > 0.1 then acc = 0; tickMain() end
		-- weapon imbues have no aura event; look every second
		if conf.bar and conf.bar.kind == "imbue" then
			imb = imb + el
			if imb > 1 then imb = 0; updateMain() end
		end
	end)

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB",
	                     "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UNIT_POWER_FREQUENT",
	                     "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	                     "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT",
	                     "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL", "PLAYER_TOTEM_UPDATE",
	                     "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_INVENTORY_CHANGED", "player")
	local tc = CreateFrame("Frame")
	pcall(tc.RegisterUnitEvent, tc, "UNIT_COMBAT", "target")
	tc:SetScript("OnEvent", function(_, _, _, action, _, _, damageType) onTargetCombat(action, damageType) end)
	local cs = CreateFrame("Frame")
	pcall(cs.RegisterUnitEvent, cs, "UNIT_SPELLCAST_SUCCEEDED", "player")
	cs:SetScript("OnEvent", function(_, _, _, _, spellID) onCast(spellID) end)
	local sp = CreateFrame("Frame")
	pcall(sp.RegisterUnitEvent, sp, "UNIT_ATTACK_SPEED", "player")
	sp:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	sp:RegisterEvent("PLAYER_ENTERING_WORLD")
	sp:SetScript("OnEvent", function(_, e, slot)
		if e ~= "UNIT_ATTACK_SPEED" and (e == "PLAYER_ENTERING_WORLD" or slot == 16 or slot == 18) then
			if e == "PLAYER_ENTERING_WORLD" or slot == 16 then learned = nil end
			if e == "PLAYER_ENTERING_WORLD" or slot == 18 then learnedR = nil end
			C_Timer.After(0.5, readTooltipSpeeds)
		end
		speed = weaponSpeed()
		lastKind = false   -- weapon icons may have changed
	end)

	ev:SetScript("OnEvent", function(_, e, unit)
		if e == "UNIT_POWER_FREQUENT" and unit ~= "player" then return end
		if e == "SPELLS_CHANGED" or e == "LEARNED_SPELL_IN_TAB" or e == "PLAYER_ENTERING_WORLD" then
			rebuild()
			place()
		end
		if e == "PLAYER_ENTER_COMBAT" then attacking, lastSwing, timerIdle = true, nil, false end   -- first hit starts the clock
		if e == "PLAYER_LEAVE_COMBAT" then attacking, lastSwing = false, nil end
		-- out of combat, or the target died / is gone: no swing to wait for
		if e == "PLAYER_REGEN_ENABLED" then attacking, lastSwing, shooting, lastShot = false, nil, false, nil end
		if e == "PLAYER_TARGET_CHANGED" or e == "UNIT_HEALTH" then
			local ok, gone = pcall(function() return (not UnitExists("target") or UnitIsDead("target")) and true or false end)
			if ok and gone then attacking, lastSwing, shooting, lastShot = false, nil, false, nil end
		end
		if e == "START_AUTOREPEAT_SPELL" then shooting, lastShot, timerIdle = true, nil, false end
		if e == "STOP_AUTOREPEAT_SPELL" then shooting, lastShot = false, nil end
		if e == "UNIT_AURA" or e == "UNIT_INVENTORY_CHANGED" or e == "PLAYER_ENTERING_WORLD"
			or e == "PLAYER_REGEN_DISABLED" or e == "PLAYER_REGEN_ENABLED" then
			updateMain()
		end
		if e:find("SHAPESHIFT") or e == "PLAYER_ENTERING_WORLD" or e == "SPELLS_CHANGED"
			or e == "UNIT_AURA" or e == "PLAYER_TOTEM_UPDATE" then
			updateTop()
		end
		updateCooldowns()
		fade()
	end)

	A.RegisterMover({
		key = "cooldowns", label = "Class panel", target = panel, place = place,
		onUnlock = function() panel:SetAlpha(1) end, onLock = fade,
	})
end)
