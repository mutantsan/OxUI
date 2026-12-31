-- OxUI Cooldowns: a class panel above the action bars, under the unit frames.
-- Top to bottom:
--   * top row (small icons): stance / aura / form, paladin blessings, the
--     class's self-buffs and the ones you added in the settings (glowing reminder
--     when one is missing), shaman totems
--   * main row: an icon and a bar for the class's key timer (seal, Slice and
--     Dice) or a warrior's rage, with the attack timer tucked under it.
--     Classes without one get the attack timer as the main bar; a caster's shield
--     takes it over while it is up, and the timer goes under it.
--   * cooldowns you know, in two rows: short ones, then the long ones larger.
--     Grey + sweep: on cooldown. Blue: no mana. Red: out of range. Dark: can't be
--     used now. Amber edge: a reactive spell (Overpower...) is up. Flash: just ready
--   * the cast bar, built in
-- Consumables you picked have a movable bar of their own, under the player frame at
-- first: click to use, one glows while its buff (or a poison, or a stone or oil, on both weapons) is missing.
-- The cooldown rows can hold items too: trinkets, healthstone, potions, any item.
-- Which spells, in which row and order: per character, picked in the settings.
-- Faded out of combat. Moves with Move frames (the cast bar moves with it).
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

-- Per-class lists (stance, buffs, main timer, cooldowns): ClassData.lua
local CLASS = A.CLASS

local MANA_ICON = I .. "Spell_Nature_ManaRegenTotem"
local AUTO_SPELL = { [75] = "Auto Shot", [5019] = "Shoot" }   -- by ID; names as fallback below

local ICON, GAP, W = 25, 4, 350
local SWING_H = 6
local TOP_SZ = 24   -- top row icons
local LONG_SZ = 32  -- long cooldowns row
local CONS_SZ = 28  -- consumables row
local CONS_ROW = 8  -- its icons per line

local panel, lower, auraIcon, mainIcon, mainBar, mainName, mainTime, mainEdge, swing, swingText, castSlot
local blessIcons, groupIcons, totemIcons = {}, {}, {}
local remindIcons, reminders = {}, {}   -- buffs you added yourself: icons, and what they stand for
local topOrder, inTop = {}, {}          -- the top row's names, in order, and as a set
local buttons, longButtons, allButtons = {}, {}, {}   -- short row, long row, both
local conf, class
local demo, demoIcons   -- Preview: when it started; draws its icons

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

-- the spell's ID and icon, when you know it (target debuffs)
function A.KnownSpell(name)
	local id, icon = spellInfo(name)
	if known(id) then return id, icon end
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
		local d, blocked = A.AuraByIndex("player", i, "HELPFUL")
		if blocked then unsure = true break end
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
local function iconButton(parent, kind, template)
	local b = CreateFrame(kind or "Frame", nil, parent, template)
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

-- tooltips, but clicks go to the world
local function hoverOnly(b)
	b:EnableMouse(true)
	if b.SetMouseClickEnabled then pcall(b.SetMouseClickEnabled, b, false) end
end

-- a pulsing amber "missing" glow, and countdown numbers near the end only
local function addGlow(b)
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
		if on and not b.glow:IsShown() then b.glow:Show(); b.glow.pulse:Play()
		elseif not on then b.glow:Hide(); b.glow.pulse:Stop() end
	end
	-- time left only in the last 10 minutes; the sweep alone before that
	function b.showTime()
		local ok, near = pcall(function() return b.expires and b.expires - GetTime() < 600 end)
		pcall(b.cd.SetHideCountdownNumbers, b.cd, not (ok and near))
	end
end

-- Small top-row icon with a glow and a tooltip.
local function topIcon(onEnter)
	local b = iconButton(panel)
	b:SetSize(TOP_SZ, TOP_SZ)
	b:Hide()
	addGlow(b)
	hoverOnly(b)
	b:SetScript("OnEnter", function(self)
		if panel:GetAlpha() == 0 then return end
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

-- name: the reminder it is, as in the rows ("own:blessing", or the spell's name)
local function showMissing(b, want, icon, name)
	b.missing, b.auraIndex, b.expires = want, nil, nil
	b.icon:SetTexture(icon)
	b.icon:SetDesaturated(true)
	b.cd:Clear()
	b.setGlow(A.Glows(name))
	b:Show()
end

local function buffTooltip(self)
	if self.missing then
		GameTooltip:AddLine("Missing", 1, 0.7, 0.3)
		GameTooltip:AddLine("Cast " .. self.missing, 1, 1, 1)
	elseif self.weapon then
		pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", 16)
	elseif self.auraIndex then
		pcall(GameTooltip.SetUnitBuff, GameTooltip, "player", self.auraIndex)
	end
end

-- how many you carry, in the corner of an item's icon
local function addCount(b)
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints()
	over:SetFrameLevel(b.edge:GetFrameLevel() + 2)
	b.count = over:CreateFontString(nil, "OVERLAY")
	b.count:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", -2, 2)
end

local function entryTip(e)
	if e.kind == "slot" then pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", e.slot)
	elseif e.kind == "item" then pcall(GameTooltip.SetItemByID, GameTooltip, e.id)
	elseif e.kind == "own" then GameTooltip:AddLine(e.label, 1, 1, 1)
	else pcall(GameTooltip.SetSpellByID, GameTooltip, e.id) end
end
A.CooldownTip = entryTip

-- A cooldown icon: spell or item tooltip, and an amber edge for reactive spells.
local function cdButton(size)
	local b = iconButton(panel)
	b:SetSize(size, size)
	b:Hide()
	local p = CreateFrame("Frame", nil, b)
	p:SetAllPoints()
	p:SetFrameLevel(b.edge:GetFrameLevel() + 1)
	p:Hide()
	local function line(p1, p2, side)
		local t = p:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
		t:SetPoint(p1); t:SetPoint(p2)
		t[side](t, 2)
	end
	line("TOPLEFT", "TOPRIGHT", "SetHeight")
	line("BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight")
	line("TOPLEFT", "BOTTOMLEFT", "SetWidth")
	line("TOPRIGHT", "BOTTOMRIGHT", "SetWidth")
	b.proc = p
	addCount(b)
	hoverOnly(b)
	b:SetScript("OnEnter", function(self)
		if not self.entry or panel:GetAlpha() == 0 then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		entryTip(self.entry)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	allButtons[#allButtons + 1] = b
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

-- The cast bar's slot is as tall as the bar, plus what the iron casing reaches past
-- a taller one (the gap above has room for it at 16). Smaller: 16. Off: no slot.
local SLOT_H = 16
local function slotHeight()
	if A.db.modules.castbar == false then return 0 end
	local h = A.Tune("cb.h")
	if h <= SLOT_H then return SLOT_H end
	return h + (A.Iron() and (h - SLOT_H) * 5 / 3 or 0)
end
local topH = 0   -- the top row's height with its gap, 0 when it's empty
local bodyH = ICON   -- main row and cooldown rows (set by rebuild)
-- between the icons and the cast bar; the iron casing reaches 13 above the bar
local function castGap() return A.Iron() and 18 or 12 end
local function sizePanel()
	local slot = slotHeight()
	panel:SetHeight(topH + bodyH + (slot > 0 and castGap() + slot or 0))
end

-- centered under the cooldown row (the cast bar's width is its own setting)
function A.PlaceCastSlot()
	if not castSlot then return end
	castSlot:SetHeight(math.max(1, slotHeight()))
	sizePanel()   -- its bottom stays put: a taller cast bar pushes the rest up
	castSlot:ClearAllPoints()
	castSlot:SetPoint("TOPLEFT", lower, "TOPLEFT", (W - A.Tune("cb.w")) / 2 + 20, -(bodyH + castGap()))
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
				pcall(GameTooltip.SetUnitBuff, GameTooltip, "player", self.auraIndex)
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
		for _, list in ipairs({ blessIcons, groupIcons, remindIcons }) do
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
	txt:SetFrameLevel(mainBar.edge:GetFrameLevel() + 2)   -- the flames of a full power bar go between
	mainName = txt:CreateFontString(nil, "OVERLAY")
	mainName:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
	mainName:SetPoint("LEFT", 6, 0)
	mainName:SetTextColor(1, 0.95, 0.85)
	mainTime = txt:CreateFontString(nil, "OVERLAY")
	mainTime:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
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
	-- same width as the main bar, both edges aligned (layoutMain); the fill alone
	-- shows the timing
	swing:SetStatusBarColor(A.C.steel[1], A.C.steel[2], A.C.steel[3])
	swing:SetValue(0)
	-- seconds left, in line with the main bar's
	local st = CreateFrame("Frame", nil, swing)
	st:SetAllPoints()
	st:SetFrameLevel(swing.edge:GetFrameLevel() + 1)
	swingText = st:CreateFontString(nil, "OVERLAY")
	swingText:SetFont(A.FONT_BODY, A.FS(9), "OUTLINE")
	swingText:SetPoint("RIGHT", -6, 0)
	swingText:SetTextColor(1, 0.95, 0.85)
	swing:SetAlpha(0.35)
	-- no key buff for this class: the attack timer is the main bar
	swing:SetShown(conf.bar ~= nil)
	if conf.bar and conf.bar.kind == "power" then mainIcon:Hide() end   -- the bar takes its room (layoutMain)

	-- cast bar slot (no idle casing: it appears only while casting)
	castSlot = CreateFrame("Frame", nil, panel)
	castSlot:SetSize(260, SLOT_H)
	A.PlaceCastSlot()
end

---------------------------------------------------------------------------
-- Cooldowns
---------------------------------------------------------------------------
-- gone: the panel's own entries you removed; kept so they aren't added again
local ROWS = { "short", "long", "consume", "remind", "hidden", "gone" }

-- The rows hold names. A spell goes by its own; the rest:
--   "item:ID"           an item you dropped in, shown even at none left
--   "slot:13" / "14"    the trinket worn there, if it can be used
--   "auto:heal" ...     the best one in your bags (A.AUTO_ITEMS); a rogue's poisons are
--                       "auto:poison1"... , one per family
--   "own:stance", "own:blessing", "own:<group key>"   the class's own reminders
--   "own:bar"           the main bar's buff: no icon in the top row, it pulses on the bar

-- the class's own list, and what every class gets after it
local function defaults()
	local _, cls = UnitClass("player")
	local c = CLASS[cls] or {}
	local long = {}
	for _, l in ipairs({ c.long or {}, A.RACIALS, A.LONG_ITEMS }) do
		for _, n in ipairs(l) do
			if not (n == "auto:mana" and (cls == "WARRIOR" or cls == "ROGUE")) then long[#long + 1] = n end
		end
	end
	local own = {}
	if c.stance then own[#own + 1] = "own:stance" end
	if c.blessings then own[#own + 1] = "own:blessing" end
	for _, g in ipairs(c.groups or {}) do own[#own + 1] = "own:" .. g.key end
	if c.bar and c.bar.pulse then own[#own + 1] = "own:bar" end
	local cons = {}
	for i = 1, c.poisons and A.POISON_FAMILIES or 0 do cons[i] = "auto:poison" .. i end
	return c.cds or {}, long, own, cons
end

-- the icon of a stance / aura / form: the spell's own (the bar's is a generic glow while active)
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

-- One of the class's own reminders, for the settings; nil while you know no spell for it.
local STANCE_LABEL = { PALADIN = "Aura", DRUID = "Form" }
local function ownReminder(name, key)
	local _, cls = UnitClass("player")
	local c = CLASS[cls] or {}
	local label, icon
	if key == "stance" then
		local n = c.stance and GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
		if n == 0 then return end
		label, icon = STANCE_LABEL[cls] or "Stance", formIcon(1)
		for i = 1, n do
			local _, active = GetShapeshiftFormInfo(i)
			if active then icon = formIcon(i) end
		end
	elseif key == "blessing" then
		local list = {}
		for i, b in ipairs(c.blessings or {}) do list[i] = "Blessing of " .. b end
		local want
		want, icon = firstKnown(list, A.char.lastBlessing)
		label = want and "Blessing"
	elseif key == "bar" then
		local bar = c.bar
		if not (bar and bar.pulse) then return end
		local want
		want, icon = firstKnown({ bar.cast1 })
		label = want and bar.pulse
	else
		for _, g in ipairs(c.groups or {}) do
			if g.key == key then
				label, icon = firstKnown(g.cast, A.char.lastBuff and A.char.lastBuff[key])
			end
		end
	end
	return label and { name = name, kind = "own", id = name, icon = icon, label = label } or nil
end

-- The class's own reminder a spell belongs to: any aura is "own:stance", any of the
-- listed blessings "own:blessing"... nil: none, the spell is reminded of by itself.
local function ownFor(name)
	local _, cls = UnitClass("player")
	local c = CLASS[cls] or {}
	if c.stanceSpell and name:find(c.stanceSpell) then return "own:stance" end
	local which = name:match("Blessing of (%a+)$")
	for _, b in ipairs(c.blessings or {}) do if b == which then return "own:blessing" end end
	for _, g in ipairs(c.groups or {}) do if matches(name, g.match) then return "own:" .. g.key end end
end

-- This character's spell names by row: as picked in the settings, then the class's
-- own ones not placed yet. Spells you don't know (yet) keep their place too.
local function spellRows()
	local short, long, own, cons = defaults()
	local saved = A.char.cdSpells or {}
	local rows, seen = {}, {}
	local function add(row, names)
		for _, n in ipairs(names or {}) do
			if row == "remind" then n = ownFor(n) or n end
			-- the class's own reminders are never gone, only hidden: nothing else brings them back
			local to = row == "gone" and n:find("^own:") and "hidden" or row
			-- (a rogue's poison reminder is gone: the consumables do it)
			if not seen[n] and n ~= "own:poison" then seen[n] = true; table.insert(rows[to], n) end
		end
	end
	for _, r in ipairs(ROWS) do rows[r] = {} end
	for _, r in ipairs(ROWS) do add(r, saved[r]) end
	add("short", short)
	add("long", long)
	add("consume", cons)
	-- the class's own reminders come before the ones you added
	local at = 0
	for _, n in ipairs(own) do
		if not seen[n] then seen[n] = true; at = at + 1; table.insert(rows.remind, at, n) end
	end
	return rows
end

-- How many you carry; nil when the game won't say.
local function itemCount(id)
	local ok, n = pcall(C_Item.GetItemCount, id)
	if not ok or (issecretvalue and issecretvalue(n)) then return nil end
	return n or 0
end

local itemAsked = {}         -- item IDs whose data was requested (once each)
local itemsLoading = false   -- an item's data is still on its way: look again when it comes
-- the spell an item casts; nil: none (or not loaded yet)
local function itemSpell(id)
	local ok, _, spellID = pcall(C_Item.GetItemSpell, id)
	if ok and spellID and not (issecretvalue and issecretvalue(spellID)) then return spellID end
	if not itemAsked[id] and C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(id) then
		itemsLoading, itemAsked[id] = true, true
		if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
	end
end

-- What a name stands for right now: { name, kind, id, icon }, or nil when you don't have it.
local function resolve(name)
	local how, what = name:match("^(%l+):(%w+)$")
	if how == "item" then
		local id = tonumber(what)
		return id and { name = name, kind = "item", id = id, icon = C_Item.GetItemIconByID(id) }
	elseif how == "slot" then
		local slot = tonumber(what)
		local id = slot and GetInventoryItemID("player", slot)
		if id and not (issecretvalue and issecretvalue(id)) and itemSpell(id) then
			return { name = name, kind = "slot", slot = slot, id = id, icon = GetInventoryItemTexture("player", slot) }
		end
	elseif how == "own" then
		return ownReminder(name, what)
	elseif how == "auto" then
		for _, id in ipairs(A.AUTO_ITEMS[what] or {}) do
			if (itemCount(id) or 0) > 0 then
				return { name = name, kind = "item", id = id, icon = C_Item.GetItemIconByID(id) }
			end
		end
	else
		local id, icon = spellInfo(name)
		if known(id) then return { name = name, kind = "spell", id = id, icon = icon } end
	end
end

local function knownOf(names)
	local list = {}
	for _, name in ipairs(names) do list[#list + 1] = resolve(name) end
	return list
end

-- The buff a cooldown gives (Blade Flurry, Evasion, a trinket): while it is on you, its
-- own icon with the time left lies over the button, amber; the cooldown shows again
-- under it when it ends. The client fills it in, so it works in combat too. A buff that
-- lasts longer than the cooldown is left out: it would hide the cooldown. Shields
-- (A.SHIELDS) always leave the cooldown in sight instead: time above the icon, a bar on it.
local buffLater = false   -- refused in combat: again after it
-- (one table: the file is at Lua's limit of 200 locals)
-- full; at: last change; due: a cast of yours whose shield is still to come
-- bars: the fills, on frames of our own. Nothing on an aura's button can be touched once
-- it's made (forbidden while auras are secret), so what hangs there is only a backdrop.
local shield = { bars = {} }
function shield.amber(_, cd, edge)
	if not shield.font then
		local buffFont = CreateFont("OxUICooldownBuffFont")
		shield.font = buffFont
		buffFont:CopyFontObject("GameFontHighlightOutline")
		buffFont:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	end
	pcall(cd.SetCountdownFont, cd, "OxUICooldownBuffFont")
	edge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
end

-- What your shield can still take. The amount may be hidden: it is only handed on to the
-- bars. Full is what it was right after your cast, so that one is kept as it came.
function shield.draw()
	local ok, left = pcall(UnitGetTotalAbsorbs, "player")
	if not ok or left == nil then return end
	local readable = not (issecretvalue and issecretvalue(left))
	if readable and left <= 0 then
		shield.full = nil
	elseif shield.fresh or shield.full == nil then
		shield.full, shield.fresh = left, nil
	elseif readable and not (issecretvalue and issecretvalue(shield.full)) and left > shield.full then
		shield.full = left
	end
	for _, bar in ipairs(shield.bars) do
		-- none left: no fill, so nothing shows, even when we aren't told it's none
		pcall(bar.SetMinMaxValues, bar, 0, shield.full == nil and 1 or shield.full)
		pcall(bar.SetValue, bar, shield.full == nil and 0 or left)
	end
end
function shield.changed()
	local now = GetTime()
	shield.at = now
	if shield.due and now < shield.due then shield.fresh = true end
	shield.due = nil
	shield.draw()
end
-- the amount can change just before the cast is told, or just after
function shield.cast(spellID)
	if spellID == nil or (issecretvalue and issecretvalue(spellID)) or not A.SHIELD_RANKS[spellID] then return end
	shield.last = A.SHIELD_RANKS[spellID]
	shield.pick()
	local now = GetTime()
	if shield.at and now - shield.at < 0.2 then
		shield.fresh = true
		shield.draw()
	else
		shield.due = now + 0.5
	end
end

function shield.skin(aura, cd, edge)
	shield.amber(aura, cd, edge)
	aura.Icon:SetAlpha(0)   -- the button's own, with its cooldown, stays in sight
	pcall(cd.SetDrawSwipe, cd, false)
	local ok, time = pcall(cd.GetCountdownFontString, cd)
	if ok and time then
		time:ClearAllPoints()
		time:SetPoint("CENTER", aura, "TOP", 0, 0)
	end
	-- the bar's casing; the fill lies over it (shield.fill)
	local bg = aura:CreateTexture(nil, "OVERLAY")
	bg:SetPoint("BOTTOMLEFT", 2, 2)
	bg:SetPoint("BOTTOMRIGHT", -2, 2)
	bg:SetHeight(7)
	bg:SetColorTexture(0, 0, 0, 0.9)
end

-- The fill on a shield's own icon. White: the icon's edge has the accent color, a full bar
-- would pass for it.
function shield.fill(b, ranks)
	local bar = b.absorb
	if ranks and not bar then
		bar = CreateFrame("StatusBar", nil, b)
		bar:SetPoint("BOTTOMLEFT", 3, 3)
		bar:SetPoint("BOTTOMRIGHT", -3, 3)
		bar:SetHeight(5)
		bar:SetFrameLevel(b.edge:GetFrameLevel() + 12)
		bar:SetStatusBarTexture(A.BAR)
		bar:SetStatusBarColor(1, 1, 1)
		b.absorb = bar
		shield.bars[#shield.bars + 1] = bar
		shield.draw()
	end
	b.shieldRanks = ranks
	shield.pick()
end

-- The amount is one total, whichever shield it is: it goes on the icon of the one you cast last
function shield.pick()
	for _, b in ipairs(allButtons) do
		if b.absorb then b.absorb:SetShown(b.shieldRanks ~= nil and b.shieldRanks == shield.last) end
	end
end

-- The shield on the main bar, in layers: the attack timer at the bottom, then what hangs on
-- the aura's button (icon, backdrop, name, time), which the client shows and hides, in combat
-- too, without telling us. Our own fill goes between the backdrop and the texts; with no
-- shield it is empty. The timer is as tall as the row, so its lower edge stays in sight.
function shield.on() return conf.shieldBar and A.db.cdShieldBar ~= false and A.HAS_AURA_CONTAINER and true or false end

function shield.dress(f)
	local bar = plainBar(f, shield.h)
	local base = mainBar.edge:GetFrameLevel()
	bar:SetValue(0)
	bar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	-- wide apart, with our fill at 20: the client may move an aura's frames up a few levels
	bar:SetFrameLevel(f:GetFrameLevel() + 1)
	bar.edge:SetFrameLevel(base + 40)
	local over = CreateFrame("Frame", nil, bar)
	over:SetAllPoints()
	over:SetFrameLevel(base + 41)
	local function text(point, x)
		local fs = over:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
		fs:SetPoint(point, x, 0)
		fs:SetTextColor(1, 0.95, 0.85)
		return fs
	end
	bar.name, bar.time = text("LEFT", 6), text("RIGHT", -6)
	f.oxMain = bar
	shield.fit(bar, f)
	return bar
end

function shield.fit(bar, icon)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", icon, "TOPRIGHT", 7, -2)
	bar:SetSize(panel:GetWidth() - ICON - 9, shield.h)   -- to the panel's edge, like the main bar
end

function shield.mainSkin(aura, cd, edge)
	shield.amber(aura, cd, edge)
	pcall(cd.SetHideCountdownNumbers, cd, true)
	pcall(cd.SetDrawSwipe, cd, false)
	local bar = shield.dress(aura)
	pcall(aura.SetSpellName, aura, bar.name)
	pcall(aura.SetDurationText, aura, bar.time)
end

-- The timer's bar: the whole row. While a shield is known to be up (out of combat, where the
-- panel is see-through) only the strip under it, without texts.
function shield.base()
	local strip = shield.seen
	mainBar:ClearAllPoints()
	mainBar:SetPoint("TOPLEFT", mainIcon, "TOPRIGHT", 7, strip and -shield.y or -2)
	mainBar:SetSize(panel:GetWidth() - ICON - 9, strip and SWING_H or shield.y + SWING_H - 2)
	mainName:SetAlpha(strip and 0 or 1)
	mainTime:SetAlpha(strip and 0 or 1)
	mainIcon:SetAlpha(strip and 0 or 1)
end

-- h: the main bar's height; y: where the strip starts
function shield.layout(h, y)
	local key = h .. ":" .. y .. ":" .. ICON .. ":" .. panel:GetWidth()
	local c = shield.row
	if c and shield.key ~= key then
		-- another size: the made ones can't be changed, so new ones
		c.oxSetUnit(nil)
		c = nil
	end
	shield.h, shield.y, shield.key = h, y, key
	local bar = shield.main
	if not bar then
		bar = CreateFrame("StatusBar", nil, panel)
		bar:SetStatusBarTexture(A.BAR)
		bar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		bar:SetFrameLevel(mainBar.edge:GetFrameLevel() + 20)
		shield.main = bar
		shield.bars[#shield.bars + 1] = bar
	end
	shield.fit(bar, mainIcon)
	bar:SetShown(not demo)
	if not c then
		local ids = {}
		for id in pairs(A.SHIELD_RANKS) do ids[id] = true end
		c = A.AuraContainer(panel, { filter = "HELPFUL", w = ICON, h = ICON, max = 1, anchor = "TOPLEFT", down = true,
			level = mainBar.edge:GetFrameLevel() + 3, only = { includeSpellIDs = ids }, onButton = shield.mainSkin })
		shield.row = c
		if c then
			c:SetPoint("TOPLEFT", mainIcon, "TOPLEFT", 0, 0)
		else
			shield.key = nil
		end
	end
	if c then c.oxSetUnit("player") end
	shield.base()
	shield.draw()
end

-- switched off: the main bar as it was
function shield.stop()
	shield.row.oxSetUnit(nil)
	shield.main:Hide()
	shield.seen = false
	mainName:SetAlpha(1); mainTime:SetAlpha(1); mainIcon:SetAlpha(1)
	mainBar:ClearAllPoints()
	mainBar:SetHeight(17)
	mainBar:SetPoint("TOPLEFT", mainIcon, "TOPRIGHT", 7, -2)
	mainBar:SetPoint("RIGHT", panel, "RIGHT", -2, 0)
end

-- made up, for the preview
function shield.preview(on)
	local f = shield.sample
	if not on then
		if f then f:Hide() end
		if shield.main then shield.main:SetShown(shield.on()) end
		return
	end
	if not f then
		f = iconButton(panel)
		f:SetFrameLevel(mainBar.edge:GetFrameLevel() + 4)
		f:SetPoint("TOPLEFT", mainIcon, "TOPLEFT", 0, 0)
		shield.sample = f
		shield.dress(f)
	end
	f:SetSize(ICON, ICON)
	shield.fit(f.oxMain, f)
	shield.main:Hide()
	local id = conf.shieldBar
	f.icon:SetTexture(C_Spell.GetSpellTexture(id))
	f.oxMain.name:SetText(C_Spell.GetSpellName(id) or "")
	f.oxMain.time:SetText("21")
	f.oxMain:SetValue(0.65)
	f:Show()
end

local function showBuffTime(b, s, size)
	local spell = s and (s.kind == "spell" and s.id or s.kind ~= "spell" and itemSpell(s.id)) or nil
	local key
	local ids, cap = {}, 60
	if spell then
		ids[spell] = true
		local other = A.char.cdBuffIDs and A.char.cdBuffIDs[s.name] or A.BUFF_IDS[s.name]
		if other then ids[other] = true end
		local ok, ms = pcall(GetSpellBaseCooldown, spell)
		if ok and ms and not (issecretvalue and issecretvalue(ms)) and ms > 0 then cap = math.max(10, ms / 1000) end   -- 10: Tiger's Fury
		local ranks = A.SHIELD_RANKS[spell]
		if ranks then
			cap = nil
			for _, id in ipairs(ranks) do ids[id] = true end   -- a lower rank, or someone else's on you
		end
		key = spell .. ":" .. (other or "") .. ":" .. (cap or "shield")
	end
	if b.buffKey == key then return end
	-- two looks, two containers: a button can get another spell
	local which, unused = "buff", "shieldBuff"
	if key and not cap then which, unused = unused, which end
	if b[unused] then b[unused].oxSetUnit(nil) end
	shield.fill(b, key and not cap and A.SHIELD_RANKS[spell] or nil)
	local c, only = b[which], { includeSpellIDs = ids, maxDuration = cap }
	if not key then
		if c then c.oxSetUnit(nil) end
	elseif not c then
		c = A.AuraContainer(b, { filter = "HELPFUL", w = size, h = size, max = 1, anchor = "TOPLEFT", down = true,
			only = only, onButton = cap and shield.amber or shield.skin })
		if not c then b.buffKey = key return end
		c:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		c:SetFrameLevel(b.edge:GetFrameLevel() + 4)
		b[which] = c
		c.oxSetUnit("player")
	elseif c.oxSetOnly(only) then
		c.oxSetUnit("player")
	else
		c.oxSetUnit(nil)
		buffLater = true
		b.buffKey = nil
		return
	end
	b.buffKey = key
end

-- Out of combat the buff itself can be read: when its ID isn't the spell's own (another
-- rank, or a different one altogether), remember it.
local function learnBuff(spellID)
	if InCombatLockdown() then return end
	local ok, name = pcall(C_Spell.GetSpellName, spellID)
	if not ok or not name or (issecretvalue and issecretvalue(name)) then return end
	for _, b in ipairs(allButtons) do
		local s = b.entry
		if s and s.kind == "spell" and s.name == name and b:IsShown() then
			local d = findBuff({ "^" .. name:gsub("%p", "%%%0") .. "$" })
			local id = d and d.spellId
			if id and not (issecretvalue and issecretvalue(id)) and id ~= s.id then
				A.char.cdBuffIDs = A.char.cdBuffIDs or {}
				if A.char.cdBuffIDs[name] ~= id then
					A.char.cdBuffIDs[name] = id
					A.CooldownsRelayout()
				end
			end
			return
		end
	end
end

-- One group of icons from `y` down: the spells you know, as many per line as the
-- panel is wide, every line centered. Returns where the next group starts.
local function fillRow(pool, names, size, y)
	local list = knownOf(names)
	local n = #list
	for i = #pool + 1, n do pool[i] = cdButton(size) end
	local per = math.max(1, math.floor((W + GAP) / (size + GAP)))
	for i, b in ipairs(pool) do
		local s = i <= n and list[i] or nil
		b:SetShown(s ~= nil)
		if s then
			if not b.entry or b.entry.id ~= s.id or b.entry.kind ~= s.kind then
				-- another one in this place: nothing of the old one's sweep stays
				b.far, b.since = false, nil
				b.cd:Clear()
			end
			b.entry = s
			b.count:SetText("")
			b.reactive = A.REACTIVE[s.name]
			b.icon:SetTexture(s.icon)
			showBuffTime(b, s, size)
			local line, col = math.floor((i - 1) / per), (i - 1) % per
			local count = math.min(per, n - line * per)
			local x0 = (W - (count * size + (count - 1) * GAP)) / 2
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", lower, "TOPLEFT", x0 + col * (size + GAP), -(y + line * (size + GAP)))
		end
	end
	if n == 0 then return y end
	return y + math.ceil(n / per) * (size + GAP) - GAP + 6
end

-- The main bar and the attack timer share the icon's height, with one border's width
-- between them. A timer too tall for that makes the row taller. Returns the row's height.
local function layoutMain()
	local shielded = mainBar and shield.on()
	if shield.row and not shielded then shield.stop() end
	if not mainBar or not (conf.bar or shielded) then return ICON end
	local edge = A.Outset(8)
	local h = math.max(14, math.min(17, ICON - 3 - edge - SWING_H))
	local y = math.max(ICON - 1 - SWING_H, 2 + h + edge)
	if shielded then
		shield.layout(h, y)
		return math.max(ICON, y + SWING_H + 1)
	end
	mainBar:SetHeight(h)
	swing:SetHeight(SWING_H)
	swing:ClearAllPoints()
	if conf.bar.kind == "power" then
		-- no icon: from edge to edge
		mainBar:ClearAllPoints()
		mainBar:SetPoint("TOPLEFT", lower, "TOPLEFT", 2, -2)
		mainBar:SetPoint("RIGHT", panel, "RIGHT", -2, 0)
		swing:SetPoint("TOPLEFT", lower, "TOPLEFT", 2, -y)
	else
		swing:SetPoint("TOPLEFT", mainIcon, "TOPRIGHT", 7, -y)
	end
	swing:SetPoint("RIGHT", mainBar, "RIGHT", 0, 0)
	return math.max(ICON, y + SWING_H + 1)
end

local layoutCons   -- the consumables row, below
local function rebuild()
	local rowH = layoutMain()
	local start = rowH + 10
	local rows = spellRows()
	local y = fillRow(buttons, rows.short, ICON, start)
	y = fillRow(longButtons, rows.long, LONG_SZ, y)
	bodyH = y > start and y - 6 or rowH
	layoutCons(rows.consume)
	-- drawn by updateTop
	local mine = {}
	topOrder = rows.remind
	wipe(inTop)
	for _, n in ipairs(topOrder) do
		inTop[n] = true
		if not n:find("^own:") then mine[#mine + 1] = n end
	end
	reminders = knownOf(mine)
	A.PlaceCastSlot()   -- under the last row; sizes the panel too
	if demo then demoIcons() end
	if A.RefreshSpellPicker then A.RefreshSpellPicker() end
end

local function plainVal(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end

local WHITE, DARK = CreateColor(1, 1, 1), CreateColor(0.42, 0.42, 0.42)

-- How an icon looks: driven by the cooldown frame itself, which knows whether a
-- sweep runs even when the numbers are hidden from us (in combat on this client).
local function paint(b)
	local on = b.cd:IsShown()
	local tex = b.icon
	tex:SetDesaturated(on)
	if on then tex:SetVertexColor(0.7, 0.7, 0.7)
	elseif b.noMana then tex:SetVertexColor(0.45, 0.55, 1)
	elseif b.far then tex:SetVertexColor(1, 0.35, 0.3)
	elseif b.canUse == false then tex:SetVertexColor(DARK:GetRGB())
	else
		tex:SetVertexColor(1, 1, 1)
		-- hidden answer: the client picks the color
		if b.hiddenUse and tex.SetVertexColorFromBoolean then
			pcall(tex.SetVertexColorFromBoolean, tex, b.useValue, WHITE, DARK)
		end
	end
	-- reactive spell up: amber edge
	local p = b.proc
	if not b.reactive or on then p:Hide()
	elseif b.hiddenUse then
		p:SetShown(p.SetAlphaFromBoolean ~= nil and pcall(p.SetAlphaFromBoolean, p, b.useValue, 1, 0))
	else
		p:SetAlpha(1)
		p:SetShown(b.canUse == true)
	end
end

local function watchSweep(b)
	if b.oxWatch then return end
	b.oxWatch = true
	b.cd:HookScript("OnShow", function() b.since = GetTime(); paint(b) end)
	b.cd:HookScript("OnHide", function() paint(b) end)
	b.cd:HookScript("OnCooldownDone", function()
		local since = b.since
		b.since = nil
		b.cd:Hide()
		paint(b)
		-- just ready: one flash (not after the global cooldown)
		if not since or GetTime() - since < 2.2 then return end
		if not b:IsVisible() then return end
		b.flash = b.flash or A.ReadyFlash(b, b.icon)
		b.flash:Stop()
		b.flash:Play()
	end)
end

-- One button's cooldown. Readable numbers: as before (the global cooldown is
-- ignored). Hidden numbers (combat): the client's duration object goes straight
-- into the sweep, which runs it without us reading anything.
local function applyItemCooldown(b)
	local e, ok, start, dur = b.entry, nil, nil, nil
	if e.kind == "slot" then ok, start, dur = pcall(GetInventoryItemCooldown, "player", e.slot)
	else
		local fn = C_Item.GetItemCooldown or (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
		if not fn then return end
		ok, start, dur = pcall(fn, e.id)
	end
	if not ok then return end
	if plainVal(dur) and plainVal(start) then
		if dur > 1.5 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
	elseif start ~= nil and dur ~= nil then
		pcall(b.cd.SetCooldown, b.cd, start, dur)
	end
end

local function applyCooldown(b)
	if b.entry.kind ~= "spell" then return applyItemCooldown(b) end
	local spell = b.entry.id
	local info = C_Spell and C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(spell)
	local start, dur
	if info then start, dur = info.startTime, info.duration else start, dur = cooldownOf(spell) end
	if plainVal(dur) and plainVal(start) then
		if dur > 1.5 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
		return
	end
	-- hidden: the global cooldown flag is usually still readable
	if info and plainVal(info.isOnGCD) and info.isOnGCD then return end   -- keep what is shown
	local getDur = C_Spell and C_Spell.GetSpellCooldownDuration
	if getDur and b.cd.SetCooldownFromDurationObject then
		local ok, d = pcall(getDur, spell, true)   -- true: without the global cooldown
		if ok and d and pcall(b.cd.SetCooldownFromDurationObject, b.cd, d, true) then return end
	end
	-- last try: hand the hidden numbers over as they are
	if start and dur then pcall(b.cd.SetCooldown, b.cd, start, dur) end
end

local cdDirty = false   -- something changed: updateCooldowns runs on the next frame
local function cooldownsSoon() cdDirty = true end
local function updateCooldowns()
	cdDirty = false
	if demo then return end
	for _, b in ipairs(allButtons) do
		if b:IsShown() and b.entry and b.entry.kind ~= "spell" then
			watchSweep(b)
			applyCooldown(b)
			b.canUse, b.hiddenUse, b.useValue, b.noMana = true, false, nil, false
			local n = b.entry.kind == "item" and itemCount(b.entry.id)
			if n then
				b.canUse = n > 0
				b.count:SetText(n)
			end
			paint(b)
		elseif b:IsShown() and b.entry then
			watchSweep(b)
			applyCooldown(b)
			-- canUse: true / false, nil when unknown; a hidden answer is kept in
			-- useValue, only ever handed back to the client (see paint)
			local okU, u, noMana = pcall(usable, b.entry.id)
			b.canUse, b.hiddenUse, b.useValue = nil, false, nil
			if okU and plainVal(u) then b.canUse = u and true or false
			elseif okU and issecretvalue and issecretvalue(u) then b.hiddenUse, b.useValue = true, u end
			b.noMana = okU and plainVal(noMana) and noMana or false
			paint(b)
		end
	end
end

-- Out of range of your target. No event tells when you walk: looked at 5 times a
-- second. Spells without a range, or that don't fit the target, answer nil.
local function updateRange()
	if demo then return end
	local fn = C_Spell and C_Spell.IsSpellInRange
	if not fn then return end
	local okT, alive = pcall(function() return UnitExists("target") and not UnitIsDead("target") and true or false end)
	local check = okT and alive
	for _, b in ipairs(allButtons) do
		if b:IsShown() and b.entry and b.entry.kind == "spell" then
			local far = false
			if check then
				local ok, r = pcall(fn, b.entry.id, "target")
				far = ok and plainVal(r) and (r == false or r == 0) or false
			end
			if far ~= (b.far or false) then b.far = far; paint(b) end
		end
	end
end

---------------------------------------------------------------------------
-- Consumables: clicking uses the item, so these are secure buttons on a bar of their
-- own. That bar can't be moved or resized in combat, and hangs on the screen only
-- (whatever a secure frame hangs on is locked too).
---------------------------------------------------------------------------
local consBar
local consBtns, consCount = {}, 0
local consSoon = false    -- look at the buffs again next frame
local consLater = false   -- to be laid out once combat ends
local fighting = InCombatLockdown() and true or false
local MAIN, OFF = 16, 17

local weaponItem, listedBuff   -- by item ID, made on first use
local FOOD_BUFFS = { "^Well Fed$", "^Increased %a+$", "^Mana Regeneration$", "^Blessed Sunfruit" }

-- "weapon": goes on a weapon; "food"; "buff": an elixir and such; nil: anything else,
-- which is only there to click
local kindOf = {}
-- Eaten: the use spell is only the eating; the buff to look for is Well Fed.
local function isEaten(id)
	local ok, hit = pcall(function()
		local name = C_Item.GetItemSpell(id)
		return name == "Food" or name == "Food & Drink" or name == "Refreshment"
	end)
	return ok and hit
end
-- The use text in a tooltip comes with the spell's data, later than the item's.
-- True while it's on its way (asked for once; the row is laid out again when it comes).
local spellAsked = {}
local function textLoading(id)
	local spell = itemSpell(id)
	if not (spell and C_Spell and C_Spell.IsSpellDataCached and C_Spell.RequestLoadSpellData) then return false end
	local ok, cached = pcall(C_Spell.IsSpellDataCached, spell)
	if not ok or cached then return false end
	if not spellAsked[spell] then
		itemsLoading, spellAsked[spell] = true, true
		pcall(C_Spell.RequestLoadSpellData, spell)
	end
	return true
end
local function consKind(id)
	if not weaponItem then
		weaponItem, listedBuff = {}, {}
		for _, fam in ipairs(A.WEAPON_FAMILIES or {}) do for _, i in ipairs(fam) do weaponItem[i] = true end end
		for _, i in ipairs(A.ELIXIRS or {}) do listedBuff[i] = "buff" end
		for _, i in ipairs(A.FOOD or {}) do listedBuff[i] = "food" end
	end
	if weaponItem[id] then return "weapon" end
	if listedBuff[id] then return listedBuff[id] end
	-- food you asked to be reminded of, whatever its tooltip says
	if A.char.cdRemind and A.char.cdRemind[id] and isEaten(id) then return "food" end
	if A.char.cdBuffItems and A.char.cdBuffItems[id] then return "buff" end   -- seen giving a long buff
	if kindOf[id] ~= nil then return kindOf[id] or nil end
	if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(id) then itemSpell(id) return nil end
	local kind = false
	local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
	if class == 0 and (subclass == 2 or subclass == 3) then kind = "buff"   -- elixir, flask
	elseif class == 0 and C_TooltipInfo and C_TooltipInfo.GetItemByID then
		local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
		for _, line in ipairs(ok and data and data.lines or {}) do
			local okT, hit = pcall(function() return line.leftText:lower():find("well fed", 1, true) end)
			if okT and hit then kind = "food" break end
		end
		if not kind and textLoading(id) then return nil end   -- not a "no" yet
	end
	kindOf[id] = kind
	return kind or nil
end

-- Glow while it's missing? Your own choice (right-click in the settings), else any
-- item of a known kind does. The ones there by themselves (a rogue's poisons, the best
-- potion you carry) only when chosen.
local function reminds(id, name)
	if name and name:find("^auto:") then return A.char.cdRemind ~= nil and A.char.cdRemind[name] == true end
	local own = A.char.cdRemind and A.char.cdRemind[id]
	if own ~= nil then return own end
	return consKind(id) ~= nil
end

-- Everything put on the weapon in a slot: { { ench, ends, type }, ... }. A weapon can hold
-- a poison and a stone at once here, which the old global call doesn't tell. nil: can't tell.
local ENCH = Enum and Enum.ItemEnchantType or { Permanent = 1, Temporary = 2, Imbue = 3 }
local function hidden(v) return issecretvalue and issecretvalue(v) end
local function enchantsOn(slot)
	local list = {}
	local get = C_Item and C_Item.GetWeaponEnchantInfo
	local hand = Enum and Enum.WeaponSlot and Enum.WeaponSlot[slot == MAIN and "MainHand" or "OffHand"]
	if get and hand then
		local ok, all = pcall(get, hand)
		if ok and hidden(all) then return nil end
		if ok and type(all) == "table" then
			for _, e in pairs(all) do
				if hidden(e) or hidden(e.hasEnchant) or hidden(e.timeLeft) or hidden(e.enchantID) or hidden(e.enchantType) then return nil end
				if e.hasEnchant and e.timeLeft and e.enchantType ~= ENCH.Permanent then
					list[#list + 1] = { ench = e.enchantID, ends = GetTime() + e.timeLeft / 1000, type = e.enchantType }
				end
			end
			return list
		end
	end
	local r = { pcall(GetWeaponEnchantInfo) }
	if not r[1] then return nil end
	local at = slot == MAIN and 2 or 6
	local has, ms, ench = r[at], r[at + 1], r[at + 3]
	if hidden(has) or hidden(ms) or hidden(ench) then return nil end
	if has and ms then list[1] = { ench = ench, ends = GetTime() + ms / 1000 } end
	return list
end

-- What is on each weapon: { [16] = { ends = time, id = item, all = { every one } }, ... },
-- a poison first. The item is known from the game's number (A.COAT_ITEM), from having been
-- put on with this bar once (A.char.coatItem), or from the poison's name on the weapon.
local coatWas, coatName, coatClick = {}, {}, nil
local function nameOn(slot, taken)
	local ok, data = pcall(function() return C_TooltipInfo.GetInventoryItem("player", slot) end)
	local best, len = nil, 0   -- the longest: "Instant Poison V" is also in "Instant Poison VI"
	for _, line in ipairs(ok and data and data.lines or {}) do
		for _, fam in ipairs(A.WEAPON_FAMILIES) do
			for _, id in ipairs(fam) do
				pcall(function()
					local name = C_Item.GetItemNameByID(id)
					if name and #name > len and not taken[id] and line.leftText:find(name, 1, true) then best, len = id, #name end
				end)
			end
		end
	end
	return best
end
local poisonItem
local function isPoison(id)
	if not poisonItem then
		poisonItem = {}
		for i = 1, A.POISON_FAMILIES do for _, p in ipairs(A.WEAPON_FAMILIES[i]) do poisonItem[p] = true end end
	end
	return poisonItem[id] or false
end
local function coatings()
	local on = {}
	for _, slot in ipairs({ MAIN, OFF }) do
		local list, item = enchantsOn(slot), GetInventoryItemID("player", slot)
		if list and not hidden(item) then
			local was, now, taken = coatWas[slot] or {}, {}, {}
			for _, c in ipairs(list) do
				local ench = c.ench or 0
				now[ench] = c.ends
				c.id = A.COAT_ITEM[ench]
				if not c.id and ench > 0 and coatClick and GetTime() - coatClick.at < 12
					and (not was[ench] or c.ends - was[ench] > 5) then
					A.char.coatItem = A.char.coatItem or {}
					A.char.coatItem[ench] = coatClick.id
					coatClick = nil
				end
				c.id = c.id or A.char.coatItem and A.char.coatItem[ench] or nil
				if c.id then taken[c.id] = true end
			end
			coatWas[slot] = now
			for _, c in ipairs(list) do
				if not c.id then
					local key = slot .. ":" .. (c.ench or 0)
					local n = coatName[key]
					if not n or n.item ~= item then n = { item = item, tries = 0 }; coatName[key] = n end
					-- names may still be loading: a few tries
					if not n.id and n.tries < 5 then n.tries = n.tries + 1; n.id = nameOn(slot, taken) end
					c.id = n.id
				end
				-- poison: true, false, or nil when it could be either
				if c.id then c.poison = isPoison(c.id)
				elseif c.type == ENCH.Imbue then c.poison = class == "ROGUE"
				elseif c.type then c.poison = false end
			end
			if #list > 0 then
				local first = list[1]
				for _, c in ipairs(list) do if c.poison then first = c break end end
				on[slot] = { ends = first.ends, id = first.id, all = list }
			end
		end
	end
	return on
end

-- The weapons you hold without a poison, or without anything else (stones, oils): the two
-- count apart. { [16] = true, ... }; nil: can't tell.
local function bareWeapons(poison, on)
	local bare = {}
	for _, slot in ipairs({ MAIN, OFF }) do
		local item = GetInventoryItemID("player", slot)
		if hidden(item) then return nil end
		if item then
			local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(item)
			if class == 2 and subclass == 20 then return {} end   -- fishing
			if class == 2 then
				if not enchantsOn(slot) then return nil end
				local found = false
				for _, c in ipairs(on[slot] and on[slot].all or {}) do
					if c.poison == nil or c.poison == poison then found = true end
				end
				if not found then bare[slot] = true end
			end
		end
	end
	return bare
end
A.WeaponCoatings = coatings   -- combat text: which poison did that
-- two ranks of one thing
local function sameFamily(a, b)
	if a == b then return true end
	for _, fam in ipairs(A.WEAPON_FAMILIES) do
		local hasA, hasB
		for _, id in ipairs(fam) do hasA, hasB = hasA or id == a, hasB or id == b end
		if hasA or hasB then return hasA and hasB or false end
	end
	return false
end
local function shortTime(s)
	if s >= 5940 then return math.floor(s / 3600 + 0.5) .. "h" end
	if s >= 60 then return math.ceil(s / 60) .. "m" end
	return math.max(0, math.ceil(s)) .. "s"
end

-- When each buff runs out ("food", or the item's ID): read out of combat, where auras
-- can be read, and gone by in combat.
local buffEnds, buffLasts = {}, {}
local function readBuff(b)
	local key = b.kind == "food" and "food" or b.id
	if fighting or InCombatLockdown() then return end
	local d, unsure
	if b.kind == "food" then d, unsure = findBuff(FOOD_BUFFS)
	else
		local spell = itemSpell(b.id)
		local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
		if not spell or not get then buffEnds[key] = nil return end
		local ok, aura = pcall(get, spell)
		d, unsure = ok and aura or nil, not ok
	end
	if d then
		local ends, lasts = d.expirationTime, d.duration
		if plainVal(ends) and plainVal(lasts) then
			buffEnds[key] = lasts > 0 and ends or math.huge
			buffLasts[key] = lasts > 0 and lasts or nil
			-- a long buff from an item of no known kind: worth reminding from now on
			if not b.kind and lasts > 120 then
				A.char.cdBuffItems = A.char.cdBuffItems or {}
				A.char.cdBuffItems[b.id] = true
				b.kind = "buff"
			end
		end
	elseif unsure ~= true then
		buffEnds[key] = 0
	end
end

-- up: true, false, or nil when unknown or not a buff
local function consUp(b, on)
	if b.kind == "weapon" then
		local bare = bareWeapons(isPoison(b.id), on)
		if not bare then return nil end
		return next(bare) == nil
	end
	readBuff(b)
	local ends = buffEnds[b.kind == "food" and "food" or b.id]
	if not b.kind then return (ends or 0) > GetTime() end   -- most leave no buff: never up
	if not ends then return nil end
	return ends > GetTime(), ends
end

local function updateCons()
	local dim = panel:GetAlpha()
	local on = coatings()
	local dead = (function() local ok, d = pcall(function() return UnitIsDeadOrGhost("player") and true or false end) return ok and d end)()
	for _, b in ipairs(consBtns) do
		if b.id then
			local n = itemCount(b.id)
			if n then b.count:SetText(n); b.has = n > 0 end
			b.count:SetTextColor(1, b.has and 1 or 0.35, b.has and 1 or 0.3)
			local up, ends = consUp(b, on)
			b.icon:SetDesaturated(not b.has)
			-- time left; of two weapons, the one that runs out first
			local till = b.kind ~= "weapon" and up and ends or nil
			for _, w in pairs(b.kind == "weapon" and on or {}) do
				for _, c in ipairs(w.all) do
					if c.id and sameFamily(c.id, b.id) and (not till or c.ends < till) then till = c.ends end
				end
			end
			local left = till and till < math.huge and till - GetTime()
			b.time:SetText(A.db.consTime ~= false and left and left > 0 and shortTime(left) or "")
			-- and a sweep for a buff
			local lasts = up and b.kind ~= "weapon" and buffLasts[b.kind == "food" and "food" or b.id]
			b.expires = lasts and ends or nil
			if b.expires ~= b.swept then
				b.swept = b.expires
				if b.expires then b.cd:SetCooldown(ends - lasts, lasts) else b.cd:Clear() end
			end
			if b.kind then pcall(b.cd.SetHideCountdownNumbers, b.cd, true)
			else
				-- a potion and such: its own cooldown instead
				pcall(b.cd.SetHideCountdownNumbers, b.cd, false)
				applyItemCooldown(b)
			end
			-- out of them, dead, or food in a fight: nothing you could do about it;
			-- a potion and such: only while it's ready
			local missing = up == false and reminds(b.id, b.entry.name) and b.has and not dead
				and not (b.kind == "food" and fighting) and (b.kind ~= nil or not b.cd:IsShown()) or false
			b.setGlow(missing)
			-- a missing one is never faded with the panel
			b:SetAlpha(missing and 1 or dim)
			-- invisible: clicks go through (settled before a fight locks it)
			if not InCombatLockdown() then b:EnableMouse(fighting or b:GetAlpha() > 0) end
		end
	end
end

local function consButton(i)
	local b = iconButton(consBar, "Button", "SecureActionButtonTemplate")
	addGlow(b)
	addCount(b)
	b.time = b.count:GetParent():CreateFontString(nil, "OVERLAY")
	b.time:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	b.time:SetPoint("TOPLEFT", 2, -2)
	b.time:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	b:SetScript("PostClick", function(self)
		if self.kind == "weapon" then coatClick = { id = self.id, at = GetTime() } end
	end)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b.icon)
	hl:SetColorTexture(1, 0.95, 0.8, 0.22)
	-- both: the game's "act on key down" setting picks one
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("*type1", "macro")
	b:SetAttribute("*type2", "macro")
	b:SetScript("OnEnter", function(self)
		if not self.id then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		pcall(GameTooltip.SetItemByID, GameTooltip, self.id)
		if self.kind == "weapon" then
			local on, poison = coatings(), isPoison(self.id)
			local bare = bareWeapons(poison, on) or {}
			local function hand(slot)
				local c   -- the one of this kind
				for _, x in ipairs(on[slot] and on[slot].all or {}) do
					if x.poison == nil or x.poison == poison then c = x end
				end
				local what = c and c.id and C_Item.GetItemNameByID(c.id)
				return (slot == MAIN and "main hand" or "off hand") .. (bare[slot] and (poison and "  |cffff9933no poison|r" or "  |cffff9933no stone or oil|r")
					or c and "  |cffffffff" .. (what and what .. ", " or "") .. shortTime(c.ends - GetTime()) .. "|r" or "")
			end
			GameTooltip:AddLine("|cffffd100Left-click|r " .. hand(MAIN), 0.65, 0.85, 1)
			GameTooltip:AddLine("|cffffd100Right-click|r " .. hand(OFF), 0.65, 0.85, 1)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	consBtns[i] = b
	return b
end

function layoutCons(names)
	if InCombatLockdown() then consLater = true return end
	consLater = false
	local list, byHand = knownOf(names), {}
	for _, s in ipairs(list) do if s.name:find("^item:") then byHand[s.id] = true end end
	for i = #list, 1, -1 do   -- a poison you dropped in yourself isn't shown twice
		if list[i].name:find("^auto:") and byHand[list[i].id] then table.remove(list, i) end
	end
	local n = #list
	local per = CONS_ROW
	for i = 1, math.max(n, #consBtns) do
		local s = list[i]
		local b = consBtns[i] or consButton(i)
		if s then
			b.entry, b.id, b.kind, b.swept = s, s.id, consKind(s.id), nil
			b.cd:Clear()
			b.icon:SetTexture(s.icon)
			b:SetSize(CONS_SZ, CONS_SZ)
			local use = "/use item:" .. s.id
			local weapon = b.kind == "weapon"
			b:SetAttribute("*macrotext1", weapon and use .. "\n/use " .. MAIN or use)
			b:SetAttribute("*macrotext2", weapon and use .. "\n/use " .. OFF or use)
			local line, col = math.floor((i - 1) / per), (i - 1) % per
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", col * (CONS_SZ + GAP), -line * (CONS_SZ + GAP))
			b:Show()
		else
			b.id, b.kind = nil, nil
			b.setGlow(false)
			b:Hide()
		end
	end
	consCount = n
	consBar:SetSize(math.max(1, math.min(n, per) * (CONS_SZ + GAP) - GAP),
		math.max(1, math.ceil(n / per) * (CONS_SZ + GAP) - GAP))
	consBar:SetShown(n > 0 or A.moving)
end

-- Where you dragged it, else on top of the player frame, growing upward.
local function placeCons()
	if InCombatLockdown() then return end
	consBar:ClearAllPoints()
	local p = A.db.pos.consumables
	if p then
		consBar:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
		return
	end
	local pf = _G.OxUI_player
	local l, t = pf and pf:GetLeft(), pf and pf:GetTop()
	if l and t then
		local k = pf:GetEffectiveScale() / UIParent:GetEffectiveScale()
		consBar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * k, t * k + 8)
	else
		consBar:SetPoint("BOTTOMLEFT", UIParent, "CENTER", -374, -140)
	end
end

local function buildCons()
	consBar = CreateFrame("Frame", "OxUIConsumables", UIParent)
	consBar:SetFrameStrata("LOW")
	consBar:SetSize(1, 1)
	A.RegisterMover({
		key = "consumables", label = "Consumables", target = consBar, place = placeCons, point = "BOTTOMLEFT",
		onUnlock = function() consBar:Show() end,
		onLock = function()
			if InCombatLockdown() then return end
			consBar:SetShown(consCount > 0)
			placeCons()   -- the player frame may have moved
		end,
	})
	placeCons()
end

-- Used one in a fight: its buff can't be read there, so it counts from the click.
local function consFromCast(spellID)
	for _, b in ipairs(consBtns) do
		if b.id and b.kind == "buff" then
			local ok, same = pcall(function() return itemSpell(b.id) == spellID end)
			if ok and same then buffEnds[b.id] = GetTime() + (buffLasts[b.id] or 1800) end
		end
	end
end

---------------------------------------------------------------------------
-- Top row
---------------------------------------------------------------------------
-- Left to right: stance, blessings, self-buffs as ordered in the settings, then totems; the rest of the panel
-- sits under it, or at the top when the row is empty. The panel's bottom stays
-- put, so nothing moves toward the action bars.
-- Combo points (ComboPoints.lua) are always centered over the main bar: on
-- the same line, or under it when the icons reach that far.
local function layoutRow()
	local prev
	local count = 0
	local function put(f)
		f:ClearAllPoints()
		if prev then f:SetPoint("TOPLEFT", prev, "TOPRIGHT", 4, 0) else f:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0) end
		prev, count = f, count + 1
	end
	local function putAll(l, what)
		for _, b in ipairs(l) do if b:IsShown() and (not what or b.what == what) then put(b) end end
	end
	for _, n in ipairs(topOrder) do
		if n == "own:stance" then putAll({ auraIcon })
		elseif n == "own:blessing" then putAll(blessIcons)
		elseif n:find("^own:") then
			for i, g in ipairs(conf.groups or {}) do
				if n == "own:" .. g.key then putAll({ groupIcons[i] }) end
			end
		else putAll(remindIcons, n) end
	end
	putAll(totemIcons)
	topH = prev and (TOP_SZ + 6) or 0
	local gems = A.comboGems
	if gems and A.db.combo.place ~= "free" then
		if gems:GetParent() ~= panel then gems:SetParent(panel) end
		if gems:IsShown() then
			local w, h = gems:GetWidth(), gems:GetHeight()
			local x, y = (W - w) / 2, 0
			local icons = count * (TOP_SZ + 4)
			if count > 0 then
				y = icons + 4 > x and topH or (TOP_SZ - h) / 2
			end
			gems:ClearAllPoints()
			gems:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
			topH = math.max(topH, y + h + 6)
		end
	end
	lower:ClearAllPoints()
	lower:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -topH)
	sizePanel()
end

-- Blessings on you, by the names in conf.blessings (Greater ones count).
local function updateBlessings()
	if not conf.blessings then return end
	if not inTop["own:blessing"] then
		for _, b in ipairs(blessIcons) do b.setGlow(false); b:Hide() end
		return
	end
	local found, unsure = {}, false
	for i = 1, 40 do
		if #found >= 3 then break end
		local d, blocked = A.AuraByIndex("player", i, "HELPFUL")
		if blocked then unsure = true break end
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
			if icon then showMissing(b, want, icon, "own:blessing") else b:Hide() end   -- no blessing learned yet
		else
			b:Hide()
		end
	end
end

-- The imbue on your main hand, as a buff. Its name is in the weapon's tooltip
-- ("Flametongue 3 (5 min)"). nil: none; nil, true: can't tell.
local function imbueBuff()
	local ok, has, ms = pcall(GetWeaponEnchantInfo)
	if not ok or hidden(has) or hidden(ms) then return nil, true end
	if not has or not ms or ms <= 0 then return nil end
	local name
	local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and C_TooltipInfo.GetInventoryItem("player", 16)
	for _, line in ipairs(data and data.lines or {}) do
		pcall(function()
			local t = line.leftText and line.leftText:match("^(.-) %(%d+ %a+%)$")
			if t and t ~= "" and not name then name = t:gsub(" %d+$", "") .. " Weapon" end
		end)
	end
	local icon
	if name then _, icon = spellInfo(name) end
	-- duration is not given: imbues last 5 minutes (30 for longer ones)
	local left = ms / 1000
	return { name = icon and name or nil, icon = icon or GetInventoryItemTexture("player", 16),
		duration = left > 300 and 1800 or 300, expirationTime = GetTime() + left }
end

-- Self-buffs: shown while up; a glowing reminder when missing and you know a spell for it.
local function updateGroups()
	if not conf.groups then return end
	A.char.lastBuff = A.char.lastBuff or {}
	for i, g in ipairs(conf.groups) do
		local b = groupIcons[i]
		local on = inTop["own:" .. g.key]
		local d, index
		if on then
			if g.kind == "imbue" then d, index = imbueBuff() else d, index = findBuff(g.match) end
		end
		b.weapon = g.kind == "imbue" and d ~= nil
		if not on then
			b.setGlow(false)
			b:Hide()
		elseif d then
			-- times hidden: the countdown from your own cast goes on
			if not (g.dur and not plainVal(d.expirationTime) and b.expires and b.expires > GetTime()) then
				showBuff(b, d, index)
			end
			pcall(function() A.char.lastBuff[g.key] = d.name .. "" end)
			if g.dur and g.kind ~= "imbue" and plainVal(d.duration) and d.duration > 0 then
				A.char.buffDur = A.char.buffDur or {}
				A.char.buffDur[g.key] = d.duration
			end
		elseif index ~= true or (g.dur and b.expires and b.expires <= GetTime()) then
			-- index is "uncertain" here; keep the icon as it is, unless its time is up
			local want, icon = firstKnown(g.cast, A.char.lastBuff[g.key])
			if want then showMissing(b, want, icon, "own:" .. g.key) else b:Hide() end
		end
	end
end

-- The buffs you added: the same, one icon per spell.
local function updateReminders()
	for i = 1, math.max(#reminders, #remindIcons) do
		local s, b = reminders[i], remindIcons[i]
		if s and not b then b = topIcon(buffTooltip); remindIcons[i] = b end
		if s then
			local d, index = findBuff({ "^" .. s.name:gsub("%p", "%%%0") .. "$" })
			if d then showBuff(b, d, index)
			elseif index ~= true then showMissing(b, s.name, s.icon, s.name)
			elseif b.what ~= s.name then
				-- can't be read right now, and the icon was another buff's: no claim either way
				b.missing, b.auraIndex, b.expires = nil, nil, nil
				b.icon:SetTexture(s.icon)
				b.icon:SetDesaturated(false)
				b.cd:Clear()
				b.setGlow(false)
				b:Show()
			end
			b.what = s.name
		else
			b.what = nil
			b.setGlow(false)
			b:Hide()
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

-- Stance / aura / form: the active one on Blizzard's stance bar.
local function updateAura()
	if not conf.stance then return end
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	if n == 0 or not inTop["own:stance"] then auraIcon:Hide() return end
	local active
	for i = 1, n do
		local _, isActive = GetShapeshiftFormInfo(i)
		if isActive then active = i; auraIcon.icon:SetTexture(formIcon(i)) end
	end
	auraIcon.form = active
	-- druid in caster form: nothing, unless you want to be reminded
	if not active and not conf.stanceNeed and not A.Glows("own:stance") then auraIcon:Hide() return end
	auraIcon:Show()
	if not active then auraIcon.icon:SetTexture(formIcon(1)) end
	auraIcon.icon:SetDesaturated(not active)
	auraIcon.setGlow(not active and A.Glows("own:stance"))
end

local function updateTop()
	updateAura(); updateBlessings(); updateGroups(); updateReminders(); updateTotems()
	layoutRow()
end

---------------------------------------------------------------------------
-- Main bar: the class's key timer
---------------------------------------------------------------------------
local main = {}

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
		mainIcon.icon:SetTexture(bar.icon)
		mainIcon.icon:SetDesaturated(true)
		-- missing: no bar; the greyed icon (pulsing in combat) is the reminder
		mainBar:Hide()
		local fight = bar.pulse and InCombatLockdown() and inTop["own:bar"] and A.Glows("own:bar")
		mainEdge:SetShown(fight or false)
		if fight then mainEdge.pulse:Play() else mainEdge.pulse:Stop() end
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
			-- how much longer than the spell says (talents), for the next casts
			if main.castAt and main.base then
				local rate = d.duration / main.base
				if rate > 0.5 and rate < 3 then A.char.finisherRate = rate end
			end
			main.base = nil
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
		local okG, aura = true, nil
		if main.auraID and get then okG, aura = pcall(get, "player", main.auraID) end
		local gone = okG and main.auraID and get and not main.castAt and aura == nil
		if gone and main.castAt == nil then running = false end
		if ok and running then return end
	end
	main.name, main.exp, main.dur, main.icon, main.castAt = nil, nil, nil, nil, nil
end

-- (one table: this file is near Lua's limit of 200 locals)
local finisher = {}

-- Flames on the power bar when it is nearly full. They come and go softly, also when the
-- amount is hidden and nobody can tell that it dropped: several thin copies on top of each
-- other, each a little further behind the present, so they go out one after another. The
-- last to go are the lowest.
local FLAMES_AT = 0.9
finisher.COPIES, finisher.BEHIND = 6, 0.1
function finisher.flames()
	local f = finisher.fire
	if f then return f end
	f = CreateFrame("Frame", nil, mainBar)
	f:SetAllPoints()
	f:SetFrameLevel(mainBar.edge:GetFrameLevel() + 1)
	f.past = {}   -- { at, opacity }, oldest first; the opacity may be hidden
	local copies = {}
	for i = 1, finisher.COPIES do
		local copy = CreateFrame("Frame", nil, f)
		copy:SetAllPoints()
		copy:SetFrameLevel(f:GetFrameLevel())
		copy:SetAlpha(0)
		copies[i] = copy
		for _, scale in ipairs({ 1, 0.55 }) do   -- a lower, paler core in the flame
			for side = 0, 1 do   -- the sheet tiles sideways
				local t = copy:CreateTexture(nil, "ARTWORK")
				t:SetTexture(A.MEDIA .. "flames")
				t:SetBlendMode("ADD")
				t:SetPoint("BOTTOMLEFT", f, side == 0 and "BOTTOMLEFT" or "BOTTOM", 0, 0)
				t:SetPoint("BOTTOMRIGHT", f, side == 0 and "BOTTOM" or "BOTTOMRIGHT", 0, 0)
				local thin = 1 / finisher.COPIES
				if scale == 1 then t:SetVertexColor(1, 0.45, 0.1, thin) else t:SetVertexColor(1, 0.8, 0.4, thin) end
				t.scale = scale * (1 - (i - 1) * 0.08)
				copy[#copy + 1] = t
			end
		end
	end
	local function draw()
		local now = GetTime()
		local past = f.past
		for i, copy in ipairs(copies) do
			local seen
			for j = #past, 1, -1 do
				if past[j][1] <= now - (i - 1) * finisher.BEHIND then seen = past[j] break end
			end
			if copy.seen ~= seen then
				copy.seen = seen
				copy:SetAlpha(seen and seen[2] or 0)
			end
		end
		local longest = finisher.COPIES * finisher.BEHIND
		while past[2] and past[2][1] < now - longest do table.remove(past, 1) end
		if f.out and now - f.out > longest then f:Hide() return end
		local t = now - f.since
		local size = math.min(1, t / 0.25) * (1 + 0.35 * math.max(0, 1 - t / 0.8))   -- flares up, then settles
		local frame = math.floor(t * 24) % 32   -- 4 x 8 frames
		local c, l = frame % 4, math.floor(frame / 4)
		local h = mainBar:GetHeight() * 2.2 * size
		for _, copy in ipairs(copies) do
			for _, x in ipairs(copy) do
				x:SetTexCoord(c / 4, (c + 1) / 4, l / 8, (l + 1) / 8)
				x:SetHeight(math.max(1, h * x.scale))
			end
		end
	end
	f:Hide()
	f:SetScript("OnShow", function() f.since = GetTime(); draw() end)
	f:SetScript("OnHide", function() wipe(f.past) end)
	f:SetScript("OnUpdate", draw)
	finisher.fire = f
	return f
end
function finisher.burn(cur, max, power)
	if A.db.cdFlames == false then
		if finisher.fire then finisher.fire:Hide() end
		return
	end
	local f = finisher.flames()
	local a
	if plainNum(cur) and plainNum(max) then
		a = max > 0 and cur >= max * FLAMES_AT and 1 or 0
	else
		-- the amount is hidden: a curve turns the hidden percent into the flames' opacity
		if finisher.curve == nil then
			local ok, curve = pcall(function()
				local c = C_CurveUtil.CreateCurve()
				c:SetType(Enum.LuaCurveType.Step)
				c:AddPoint(0, 0); c:AddPoint(FLAMES_AT, 1); c:AddPoint(1, 1)
				return c
			end)
			finisher.curve = ok and curve or false
		end
		local ok, v
		if finisher.curve then ok, v = pcall(UnitPowerPercent, "player", power, false, finisher.curve) end
		-- a readable number other than the curve's 0 or 1: the curve wasn't applied
		a = ok and v ~= nil and (not plainNum(v) or v == 0 or v == 1) and v or 0
	end
	local last = f.past[#f.past]
	local known = plainNum(a)
	if known and a == 0 then
		if not f:IsShown() then return end
		f.out = f.out or GetTime()   -- hidden once the last copy is out
	else
		f.out = nil
	end
	if not (known and last and plainNum(last[2]) and last[2] == a) then
		f.past[#f.past + 1] = { GetTime(), a }
	end
	f:Show()
end

local function updateMain()
	local bar = conf.bar
	if not bar or demo then return end
	if bar.kind == "power" then
		-- the amount may be hidden: only handed on
		A.PowerFill(mainBar, bar.color:upper(), A.C[bar.color])
		local ok, cur, max = pcall(function() return UnitPower("player", bar.power), UnitPowerMax("player", bar.power) end)
		if not ok then return end
		pcall(mainBar.SetMinMaxValues, mainBar, 0, max)
		pcall(mainBar.SetValue, mainBar, cur)
		pcall(mainTime.SetFormattedText, mainTime, "%d", cur)
		finisher.burn(cur, max, bar.power)
		return
	end
	updateBuff()
	renderMain()
end

local function spellName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	if GetSpellInfo then return (GetSpellInfo(id)) end
end

-- Slice and Dice: the seconds it lasts for the combo points it was cast with.
-- finisher.points: yours as it was cast, before it spent them
function finisher.sent(spellID)
	local bar = conf and conf.bar
	if not (bar and bar.combo) then return end
	local ok, ours = pcall(function() return matches(spellName(spellID), bar.match) end)
	if not (ok and ours) then return end
	local okP, n = pcall(UnitPower, "player", Enum.PowerType.ComboPoints)
	finisher.points = okP and plainNum(n) and n > 0 and n or nil
end
function finisher.lasts(spellID)
	local n = finisher.points or 1   -- not known: the shortest, so it never promises too much
	finisher.points = nil
	-- the spell's own text has a line for each: "3 points: 15 seconds"
	local ok, secs = pcall(function()
		for line in C_Spell.GetSpellDescription(spellID):gmatch("[^\r\n]+") do
			local p, s = line:match("^%D*(%d)%D+(%d+[%.,]?%d*)%D*$")
			if tonumber(p) == n then return tonumber((s:gsub(",", "."))) end
		end
	end)
	return ok and secs or 6 + 3 * n
end

-- Your own cast of a self-buff in the top row (Battle Shout, an imbue): in combat it may
-- not be readable, so its icon starts from the cast.
function finisher.groupCast(spellID)
	for i, g in ipairs(conf.groups or {}) do
		local ok, ours = pcall(function() return matches(spellName(spellID), g.match) end)
		if g.dur and ok and ours and inTop["own:" .. g.key] then
			local dur = A.char.buffDur and A.char.buffDur[g.key] or g.dur
			showBuff(groupIcons[i], { icon = C_Spell.GetSpellTexture(spellID), duration = dur, expirationTime = GetTime() + dur })
			groupIcons[i].weapon = g.kind == "imbue"
			layoutRow()
			C_Timer.After(0.3, updateTop)   -- with the exact times, when they can be read
		end
	end
end

-- Your own cast of the key buff (Seal of X, Slice and Dice):
-- restart the bar now with the duration last read from that buff.
local function mainFromCast(spellID)
	local bar = conf.bar
	if not bar or demo or bar.kind == "power" then return end
	local ok, name = pcall(function()
		local n = spellName(spellID)
		return n and matches(n, bar.match) and (n .. "") or nil
	end)
	if not (ok and name) then return end
	local now = GetTime()
	if bar.combo then
		main.base = finisher.lasts(spellID)
		main.dur = main.base * (A.char.finisherRate or 1)
	else
		main.dur = durs[name] or (main.name == name and main.dur) or bar.dur or 30
	end
	main.name, main.castAt, main.auraID = name, now, nil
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

local function onTargetCombat(action, damageType)
	local now = GetTime()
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
	cooldownsSoon()
	C_Timer.After(0.1, cooldownsSoon)
	C_Timer.After(0.5, cooldownsSoon)
	mainFromCast(spellID)
	finisher.groupCast(spellID)
	consFromCast(spellID)
	shield.cast(spellID)
	C_Timer.After(0.3, function() learnBuff(spellID) end)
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
	if demo then
		local kind = class == "HUNTER" and "shot"
			or (class == "MAGE" or class == "PRIEST" or class == "WARLOCK") and "fsr" or "swing"
		local len = kind == "fsr" and 5 or 2.5
		local t = (now - demo) % len
		return kind, t / len, len - t
	end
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
			swing:SetValue(0); swingText:SetText(""); swing:SetAlpha(0.7)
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

-- Out of combat the panel is see-through, and what is under the shield would show: hidden
-- then. In combat auras can't be read, but the shield covers it.
function shield.look()
	local seen = false
	if shield.on() and not demo and not fighting then
		for i = 1, 40 do
			local d = A.AuraByIndex("player", i, "HELPFUL")
			if not d then break end
			local id = d.spellId
			if id and not (issecretvalue and issecretvalue(id)) and A.SHIELD_RANKS[id] then
				seen, shield.last = true, A.SHIELD_RANKS[id]
				shield.pick()
				break
			end
		end
	end
	if seen == (shield.seen or false) then return end
	shield.seen = seen
	if shield.on() then shield.base() end
end

---------------------------------------------------------------------------
-- Placement and move mode
---------------------------------------------------------------------------
local function place()
	if not panel then return end
	panel:ClearAllPoints()
	local p = A.db.pos.cooldowns
	if p then
		-- saved by its top before: the same spot by its bottom, which stays put when
		-- the top row comes and goes (the row counted in, as it usually shows)
		if p[1] == "TOPLEFT" then
			p[1], p[5] = "BOTTOMLEFT", p[5] - (TOP_SZ + 6 + ICON + 10 + ICON + 22 + 16)
		end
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

local function fade()
	if not panel then return end
	local fight = fighting or InCombatLockdown() or attacking or shooting or A.moving or demo
	panel:Show()
	local a = fight and 1 or (A.db.cdOOC or 55) / 100
	if math.abs(panel:GetAlpha() - a) > 0.001 then panel:SetAlpha(a); consSoon = true end
end

-- a hand swap, items in the bags or trinkets changed: lay the rows out again, next frame
local rowsDirty = false
function A.CooldownsRelayout() rowsDirty = true end

---------------------------------------------------------------------------
-- Preview: ten seconds of a made-up fight, where the panel sits
---------------------------------------------------------------------------
local DEMO_TIME = 10
function demoIcons()
	-- by turns: ready, on cooldown, no mana, on cooldown, out of range, can't be used
	for i, b in ipairs(allButtons) do
		if b:IsShown() and b.entry then
			watchSweep(b)
			local k = (i - 1) % 6
			b.hiddenUse, b.useValue = false, nil
			b.canUse = b.reactive or k ~= 5
			b.noMana, b.far = not b.reactive and k == 2, not b.reactive and k == 4
			b.cd:Clear()
			if not b.reactive and (k == 1 or k == 3) then b.cd:SetCooldown(GetTime(), k == 1 and 4 or 7) end
			paint(b)
		end
	end
end

local demoTimer, demoDone
local function stopDemo()
	if not demo then return end
	demo = nil
	if demoTimer then demoTimer:Cancel(); demoTimer = nil end
	for _, b in ipairs(allButtons) do b.far, b.since = false, nil; b.cd:Clear() end
	wipe(main)
	shield.preview(false)
	shield.look()
	updateCooldowns(); updateRange(); updateMain(); fade()
	if A.PreviewDebuffs then A.PreviewDebuffs(false) end
	if A.PreviewProcs then A.PreviewProcs(false) end
	local done = demoDone
	demoDone = nil
	if done then done() end
end

-- onDone runs when it ends: by itself, by a second call, or because a fight starts.
-- Returns true when it started.
function A.PreviewCooldowns(onDone)
	if demo then stopDemo() return end
	if not panel then A.Print("the class panel is off") return end
	if InCombatLockdown() then A.Print("can't do that in combat") return end
	demo, demoDone, timerIdle = GetTime(), onDone, false
	if conf.bar and conf.bar.kind == "power" then
		mainBar:SetMinMaxValues(0, 100)
		mainBar:SetValue(95)
		mainTime:SetText("95")
		finisher.burn(95, 100)
	elseif conf.bar then
		wipe(main)
		main.name, main.icon = conf.bar.sample, conf.bar.icon
		main.exp, main.dur = demo + DEMO_TIME, 15
		renderMain()
	end
	shield.look()
	if shield.on() then shield.preview(true) end
	demoIcons()
	fade()
	if A.PreviewDebuffs then A.PreviewDebuffs(true) end
	if A.PreviewProcs then A.PreviewProcs(true) end
	if A.db.modules.castbar ~= false and A.PreviewCastBar then A.PreviewCastBar() end
	demoTimer = C_Timer.NewTimer(DEMO_TIME, stopDemo)
	return true
end

---------------------------------------------------------------------------
-- The spell picker in the settings (its window side is in Options.lua)
---------------------------------------------------------------------------
-- { short = { { name, kind, id, icon }, ... }, long, consume, hidden, gone }: only what you have
function A.CooldownSpells()
	local rows = spellRows()
	for _, r in ipairs(ROWS) do rows[r] = knownOf(rows[r]) end
	return rows
end

local function spellsChanged()
	if not panel then return end   -- the part is off: kept for when it's on
	rebuild()
	updateTop()
	updateMain()
	updateCooldowns()
	updateCons()
	if A.PlaceCastBar then A.PlaceCastBar() end
end

-- The consumables row is for items only: its buttons are clicked to use them.
-- Reminders are for spells that aren't attacks: those would glow forever.
function A.CooldownFits(name, row)
	if name:find("^own:") then return row == "remind" or row == "hidden" end
	if row == "remind" then
		if name:find("^%l+:") then return false end
		local id = spellInfo(name)
		local ok, bad = pcall(function() return C_Spell.IsSpellHarmful(id) and true or false end)
		return not (ok and bad)
	end
	return row ~= "consume" or name:find("^item:") ~= nil or name:find("^auto:") ~= nil
end

local function without(name)
	local rows = spellRows()
	for _, r in ipairs(ROWS) do
		for i = #rows[r], 1, -1 do if rows[r][i] == name then table.remove(rows[r], i) end end
	end
	return rows
end

-- Put a spell or item in a row, before another one (or last).
function A.MoveCooldownSpell(name, row, before)
	if name == before or not A.CooldownFits(name, row) then return end
	local own = row == "remind" and ownFor(name)
	if own == before then before = nil end
	local rows = without(own or name)
	if own then
		for i = #rows.hidden, 1, -1 do if rows.hidden[i] == name then table.remove(rows.hidden, i) end end
		name = own
	end
	local at = #rows[row] + 1
	for i, n in ipairs(rows[row]) do if n == before then at = i break end end
	table.insert(rows[row], at, name)
	A.char.cdSpells = rows
	spellsChanged()
end

-- the row it belongs in by itself; nil: it was added by hand
local function homeRow(name)
	if name:find("^own:") then return "remind" end
	local short, long, _, cons = defaults()
	for _, n in ipairs(short) do if n == name then return "short" end end
	for _, n in ipairs(long) do if n == name then return "long" end end
	for _, n in ipairs(cons) do if n == name then return "consume" end end
end

-- Shown -> hidden; hidden -> its own row, else by what it is.
function A.ToggleCooldownSpell(name, row)
	A.char.cdWas = A.char.cdWas or {}   -- hidden reminders: they go back there
	if row ~= "hidden" then
		A.char.cdWas[name] = row == "remind" and row or nil
		return A.MoveCooldownSpell(name, "hidden")
	end
	if A.char.cdWas[name] then return A.MoveCooldownSpell(name, A.char.cdWas[name]) end
	local id = tonumber(name:match("^item:(%d+)$"))
	A.MoveCooldownSpell(name, homeRow(name) or (id and (consKind(id) and "consume" or "long")) or "short")
end

-- Dragged out of the window: removed. Back by dropping it in again, or Reset spells.
-- The class's own reminders are only hidden.
function A.RemoveCooldownSpell(name)
	if name:find("^own:") then return A.MoveCooldownSpell(name, "hidden") end
	if homeRow(name) then return A.MoveCooldownSpell(name, "gone") end
	A.char.cdSpells = without(name)
	spellsChanged()
end

-- A spell dropped from the spell book. False when it isn't one you know.
function A.AddCooldownSpell(id, row, before)
	local ok, name = pcall(spellName, id)
	if not (ok and name) or not known((spellInfo(name))) or not A.CooldownFits(name, row) then return false end
	A.MoveCooldownSpell(name, row, before)
	return true
end

-- An item dropped from the bags.
function A.AddCooldownItem(id, row, before)
	A.MoveCooldownSpell("item:" .. id, row, before)
	return true
end

-- A consumable or a reminder: does it glow (right-click in the settings)? Every one has the choice.
function A.Glows(name)
	if name:find("^auto:") then return reminds(nil, name) end
	local id = tonumber(name:match("^item:(%d+)$"))
	if id then return reminds(id) end
	local own = A.char.cdRemind and A.char.cdRemind[name]
	if own ~= nil then return own end
	local c = CLASS[select(2, UnitClass("player"))] or {}   -- (also asked with the part off)
	return name ~= "own:stance" or c.stanceNeed == true      -- a druid's caster form is a normal state
end

-- Has it a buff or coating to miss? Else (a potion) it glows while it's ready.
function A.GlowsWhenReady(e) return e.kind == "item" and consKind(e.id) == nil end

function A.ToggleGlow(name)
	local on = A.Glows(name)
	A.char.cdRemind = A.char.cdRemind or {}
	A.char.cdRemind[tonumber(name:match("^item:(%d+)$")) or name] = not on
	spellsChanged()
end

function A.ResetCooldownSpells()
	A.char.cdSpells, A.char.cdRemind, A.char.cdWas = nil, nil, nil
	A.ResetDebuffs()
	A.ResetProcs()
	spellsChanged()
end

-- the combo points came, went or changed size (ComboPoints.lua)
function A.PlaceCombo() if panel then layoutRow() end end

-- settings window: the opacity changed
function A.CooldownsRefresh()
	if not panel then return end
	updateTop(); updateMain(); fade()
end

---------------------------------------------------------------------------
local P = "Class panel"
local function readTune()
	W, ICON, GAP = A.Tune("cd.w"), A.Tune("cd.icon"), A.Tune("cd.gap")
	CONS_SZ, CONS_ROW = A.Tune("cd.cons"), A.Tune("cd.consRow")
	LONG_SZ, TOP_SZ, SWING_H = A.Tune("cd.long"), A.Tune("cd.top"), A.Tune("cd.swing")
end
-- new sizes on the built panel (plain frames: fine in combat too)
local function liveTune()
	readTune()
	if not panel then return end
	panel:SetWidth(W)
	lower:SetWidth(W)
	mainIcon:SetSize(ICON, ICON)
	for _, b in ipairs(buttons) do b:SetSize(ICON, ICON) end
	for _, b in ipairs(longButtons) do b:SetSize(LONG_SZ, LONG_SZ) end
	for _, b in ipairs(allButtons) do
		b.flash = nil   -- made again at the new size
		if b.buff then b.buff.oxResize(b:GetWidth(), b:GetHeight()) end
		if b.shieldBuff then b.shieldBuff.oxResize(b:GetWidth(), b:GetHeight()) end
	end
	auraIcon:SetSize(TOP_SZ, TOP_SZ)
	for _, l in ipairs({ blessIcons, groupIcons, remindIcons, totemIcons }) do
		for _, b in ipairs(l) do b:SetSize(TOP_SZ, TOP_SZ) end
	end
	rebuild()
	layoutRow()
	updateCooldowns()
	updateCons()
	if A.PlaceCastBar then A.PlaceCastBar() end
end
A.Tunable(P, "cd.w",     "Panel width", 350, 240, 600, 10, { fmt = A.PX, live = liveTune })
A.Tunable(P, "cd.icon",  "Cooldown icon size", 25, 18, 48, 1, { fmt = A.PX, live = liveTune })
A.Tunable(P, "cd.long",  "Long cooldown icon size", 32, 14, 48, 1, { fmt = A.PX, live = liveTune })
A.Tunable(P, "cd.cons",  "Consumable icon size", 28, 18, 48, 1, { fmt = A.PX, live = liveTune })
A.Tunable(P, "cd.consRow", "Consumables per line", 8, 1, 12, 1, { live = liveTune })
A.Tunable(P, "cd.gap",   "Cooldown icon spacing", 4, 0, 16, 1, { fmt = A.PX, live = liveTune })
A.Tunable(P, "cd.top",   "Stance and buff icon size", 24, 14, 40, 1, { fmt = A.PX, live = liveTune })
A.Tunable(P, "cd.swing", "Attack timer height", 6, 3, 16, 1, { fmt = A.PX, live = liveTune })

A.Module("cooldowns", function()
	readTune()
	class = select(2, UnitClass("player"))
	conf = CLASS[class]
	if not conf then return end

	-- "Pulse on missing buffs" was one switch for all of them: off, it becomes each one's own choice
	if A.db.cdPulse == false and not A.char.cdPulseMoved then
		local rows, own = spellRows(), A.char.cdRemind or {}
		for _, r in ipairs({ "remind", "consume" }) do
			for _, n in ipairs(rows[r]) do own[tonumber(n:match("^item:(%d+)$")) or n] = false end
		end
		A.char.cdRemind = own
	end
	A.char.cdPulseMoved = true

	-- a buff that was on the main bar is in the top row now: its place, glow and hiding go along
	if conf.wasBar then
		for _, row in pairs(A.char.cdSpells or {}) do
			for i, n in ipairs(row) do if n == "own:bar" then row[i] = conf.wasBar end end
		end
		for _, t in ipairs({ A.char.cdRemind or {}, A.char.cdWas or {} }) do
			if t["own:bar"] ~= nil then t[conf.wasBar], t["own:bar"] = t["own:bar"], nil end
		end
	end

	build()
	buildCons()
	rebuild()
	place()
	-- the cast bar moves into the panel
	A.castSlot = castSlot
	if A.PlaceCastBar then A.PlaceCastBar() end

	local acc, imb, idle, rng, con = 0, 0, 0, 0, 0
	panel:SetScript("OnUpdate", function(_, el)
		if rowsDirty then
			rowsDirty = false
			rebuild()
			updateTop()
			updateMain()
			shield.look()
			cooldownsSoon()
			updateCons()
		end
		con = con + el
		if con > 1 or consSoon then   -- weapon coatings run out without an event
			con, consSoon = 0, false
			updateCons()
		end
		if cdDirty then updateCooldowns() end   -- once a frame, however many events came
		if timerIdle then
			idle = idle + el
			if idle > 0.25 then idle = 0; tickTimer() end
		else
			tickTimer()
		end
		rng = rng + el
		if rng > 0.2 then rng = 0; updateRange() end
		acc = acc + el
		if acc > 0.1 then acc = 0; tickMain() end
		-- weapon imbues have no aura event, and a buff that ran out in combat may not be
		-- readable; look every second
		if conf.wasBar then
			imb = imb + el
			if imb > 1 then imb = 0; updateGroups() end
		end
	end)

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB",
	                     "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "BAG_UPDATE_COOLDOWN",
	                     "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "ITEM_DATA_LOAD_RESULT", "SPELL_DATA_LOAD_RESULT",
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
	local sent = CreateFrame("Frame")
	pcall(sent.RegisterUnitEvent, sent, "UNIT_SPELLCAST_SENT", "player")
	sent:SetScript("OnEvent", function(_, _, _, _, _, spellID) finisher.sent(spellID) end)
	local pc = CreateFrame("Frame")   -- a Voidwalker's Sacrifice
	pcall(pc.RegisterUnitEvent, pc, "UNIT_SPELLCAST_SUCCEEDED", "pet")
	pc:SetScript("OnEvent", function(_, _, _, _, spellID) shield.cast(spellID) end)
	local ab = CreateFrame("Frame")
	pcall(ab.RegisterUnitEvent, ab, "UNIT_ABSORB_AMOUNT_CHANGED", "player")
	ab:SetScript("OnEvent", shield.changed)
	if conf.bar and conf.bar.kind == "power" then
		local pw = CreateFrame("Frame")
		for _, e in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER" }) do pcall(pw.RegisterUnitEvent, pw, e, "player") end
		pw:SetScript("OnEvent", updateMain)
	end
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

	-- (out of mana is SPELL_UPDATE_USABLE's to tell, so power ticks aren't listened to)
	ev:SetScript("OnEvent", function(_, e)
		if e == "PLAYER_REGEN_DISABLED" then
			fighting = true
			stopDemo(); fade()
			updateCons()   -- the last moment to make its buttons clickable
		end
		if (e == "UNIT_AURA" and not fighting) or e == "BAG_UPDATE_COOLDOWN" then consSoon = true end
		if e == "PLAYER_REGEN_ENABLED" then
			fighting = false
			if consLater or buffLater then buffLater = false; A.CooldownsRelayout() end
		end
		if e == "BAG_UPDATE_DELAYED" or e == "PLAYER_EQUIPMENT_CHANGED" then return A.CooldownsRelayout() end
		if e == "ITEM_DATA_LOAD_RESULT" or e == "SPELL_DATA_LOAD_RESULT" then
			if itemsLoading then itemsLoading = false; A.CooldownsRelayout() end
			return
		end
		if e == "SPELLS_CHANGED" or e == "LEARNED_SPELL_IN_TAB" or e == "PLAYER_ENTERING_WORLD" then
			rebuild()
			place()
			if e == "PLAYER_ENTERING_WORLD" then placeCons() end
		end
		if e == "PLAYER_ENTER_COMBAT" then attacking, lastSwing, timerIdle = true, nil, false end   -- first hit starts the clock
		if e == "PLAYER_LEAVE_COMBAT" then attacking, lastSwing = false, nil end
		-- out of combat, or the target died / is gone: no swing to wait for
		if e == "PLAYER_REGEN_ENABLED" then attacking, lastSwing, shooting, lastShot = false, nil, false, nil end
		if e == "PLAYER_TARGET_CHANGED" or e == "UNIT_HEALTH" then
			local ok, gone = pcall(function() return (not UnitExists("target") or UnitIsDead("target")) and true or false end)
			if ok and gone then attacking, lastSwing, shooting, lastShot = false, nil, false, nil
			elseif e == "UNIT_HEALTH" then return end   -- only its death matters here
		end
		if e == "START_AUTOREPEAT_SPELL" then shooting, lastShot, timerIdle = true, nil, false end
		if e == "STOP_AUTOREPEAT_SPELL" then shooting, lastShot = false, nil end
		A.KeepAuras(true)
		if e == "UNIT_AURA" or e == "UNIT_INVENTORY_CHANGED" or e == "PLAYER_ENTERING_WORLD"
			or e == "PLAYER_REGEN_DISABLED" or e == "PLAYER_REGEN_ENABLED" then
			updateMain()
			shield.look()
		end
		if e:find("SHAPESHIFT") or e == "PLAYER_ENTERING_WORLD" or e == "SPELLS_CHANGED"
			or e == "UNIT_AURA" or e == "PLAYER_TOTEM_UPDATE"
			or e == "UNIT_INVENTORY_CHANGED" or e == "PLAYER_REGEN_DISABLED"
			or e == "PLAYER_REGEN_ENABLED" then   -- buffs can be read again
			updateTop()
		end
		A.KeepAuras(false)
		cooldownsSoon()
		fade()
	end)

	A.RegisterMover({
		key = "cooldowns", label = "Class panel", target = panel, place = place, point = "BOTTOMLEFT",
		onUnlock = function() panel:SetAlpha(1) end, onLock = fade,
	})
end)
