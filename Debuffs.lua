-- OxUI Target debuffs: part of the class panel, above the target frame. Your debuffs
-- that are on the target now, out of those in their box of the spell picker (Class panel
-- page): bars like Slice and Dice's, as wide as the target frame, in the order they went
-- on, the first on top. In Warcamp each kind has its own fill, and kinds stay together.
-- Enemy auras can't be read in combat on this client, so nothing is read: one AuraContainer
-- (Core.lua) has the client pick, sort and fill the icons, the bars and their times.

local _, A = ...

-- What the box holds until you change it
local START = {
	ROGUE = { "Rupture", "Garrote", "Death Mark" },
	WARRIOR = { "Rend", "Sunder Armor", "Thunder Clap", "Demoralizing Shout" },
	HUNTER = { "Hunter's Mark", "Serpent Sting" },
	MAGE = { "Fireball", "Pyroblast", "Frostbolt" },
	PRIEST = { "Shadow Word: Pain", "Devouring Plague", "Vampiric Embrace", "Holy Fire" },
	WARLOCK = { "Corruption", "Bane of Agony", "Immolate", "Siphon Life", "Wrack" },
	DRUID = { "Moonfire", "Insect Swarm", "Faerie Fire", "Faerie Fire (Feral)", "Rake", "Rip" },
	SHAMAN = { "Flame Shock", "Stormstrike" },
	PALADIN = { "Judgement" },
}
-- debuffs with IDs besides the spell you cast
local IDS = {
	["Death Mark"] = { 1316709, 1325756, 1325757, 1325758 },
	["Judgement"] = { 21183, 20188, 20300, 20301, 20302, 20303,   -- Crusader
		20185, 20344, 20345, 20346, 20186, 20354, 20355, 20184 },   -- Light, Wisdom, Justice
}
-- poisons, by their place in A.WEAPON_FAMILIES; in the list as "poison:2"
local POISONS = {
	[2] = { 2818, 2819, 11353, 11354, 25349 },   -- Deadly
	[3] = { 13218, 13222, 13223, 13224 },        -- Wound
	[4] = { 3409, 11201 },                       -- Crippling
	[5] = { 5760, 8692, 11398 },                 -- Mind-numbing
	[7] = { 439462, 439471, 439500 },            -- Sebacious
	[8] = { 439464, 439472, 439505 },            -- Numbing
	[9] = { 439465, 439473, 439503 },            -- Atrophic
}

-- What a debuff is, for looks with a fill for each kind (Warcamp). Which bar shows which debuff
-- can't be known in combat, so each kind is a group of its own in the container, in the
-- order of the box. Not listed: iron, a blow or a shout.
local KINDS = { "bleed", "iron", "poison", "fire", "frost", "shadow", "holy", "arcane" }
local KIND = {}
for kind, names in pairs({
	bleed = { "Rend", "Rupture", "Garrote", "Hemorrhage", "Rake", "Rip", "Lacerate", "Pounce", "Pounce Bleed", "Mortal Strike" },
	poison = { "Serpent Sting", "Viper Sting", "Scorpid Sting", "Insect Swarm", "Faerie Fire", "Faerie Fire (Feral)",
		"Entangling Roots", "Hibernate", "Soothe Animal", "Stormstrike", "Blind" },
	fire = { "Fireball", "Pyroblast", "Blast Wave", "Living Bomb", "Living Flame", "Immolate", "Shadowflame", "Flame Shock",
		"Immolation Trap", "Sunfire" },
	frost = { "Frostbolt", "Cone of Cold", "Frost Nova", "Frozen Orb", "Frostfire Bolt", "Spellfrost Bolt", "Frost Shock" },
	shadow = { "Shadow Word: Pain", "Devouring Plague", "Void Plague", "Vampiric Embrace", "Vampiric Touch", "Mind Flay",
		"Mind Sear", "Mind Spike", "Mind Control", "Mind Soothe", "Mind Vision", "Psychic Scream", "Silence", "Hex of Weakness",
		"Touch of Weakness", "Corruption", "Bane of Agony", "Bane of Doom", "Bane of Havoc", "Banish", "Curse of Idiocy",
		"Curse of Recklessness", "Curse of Tongues", "Curse of Weakness", "Death Coil", "Drain Life", "Drain Mana",
		"Drain Soul", "Fear", "Howl of Terror", "Shadowburn", "Siphon Life", "Subjugate Demon", "Wrack", "Death Mark" },
	holy = { "Judgement", "Holy Fire", "Chastise", "Shackle Undead", "Hammer of Justice", "Repentance", "Turn Undead" },
	arcane = { "Moonfire", "Starshards", "Arcane Missiles", "Polymorph", "Hunter's Mark", "Concussive Shot", "Enchanted Flare" },
}) do
	for _, name in ipairs(names) do KIND[name] = kind end
end
local function kindOf(name)
	if A.Style() ~= "warcamp" then return "ox" end   -- one group, in the order they went on
	return KIND[name] or name:find("^poison:") and "poison" or "iron"
end

local GAP = 4              -- between bars
local MAX = 8              -- at once
local BAR_SZ = 24          -- a bar's row, and the icon beside it
local barW = 200           -- the bar's own width, from the target frame's
local holder
local row                  -- the client's icons
local rowKey               -- what it watches now, as text
local samples = {}         -- made-up ones, for Preview and Move frames
local count = 0            -- debuffs in the box that you know
local demo = false
local later = false        -- the client refused a change in combat: again after it

local function plain(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

---------------------------------------------------------------------------
-- The list: per character, spell names and "poison:N", in order
---------------------------------------------------------------------------
local function list() return A.char.debuffs or START[select(2, UnitClass("player"))] or {} end

local function poisonItem(name)
	local fam = tonumber(name:match("^poison:(%d+)$"))
	return fam, fam and POISONS[fam] and A.WEAPON_FAMILIES[fam][1]
end

-- the name it goes by in the list; nil: not a debuff to track
local function entryFor(name)
	local fam = tonumber(name:match("^auto:poison(%d+)$"))
	local item = tonumber(name:match("^item:(%d+)$"))
	for i = 1, item and A.POISON_FAMILIES or 0 do
		if tContains(A.WEAPON_FAMILIES[i], item) then fam = i end
	end
	if fam then return POISONS[fam] and "poison:" .. fam or nil end
	if name:find("^poison:%d+$") then return name end
	if name:find("^%l+:") then return end
	local id = A.KnownSpell(name)
	if not id then return end
	local ok, helps = pcall(C_Spell.IsSpellHelpful or error, id)
	return not (ok and plain(helps)) and name or nil
end

-- for the spell picker (Options.lua)
function A.DebuffFits(name) return entryFor(name) ~= nil end
function A.DebuffSpells()
	local out = {}
	for _, name in ipairs(list()) do
		local _, item = poisonItem(name)
		local id, icon = A.KnownSpell(name)
		if item then out[#out + 1] = { name = name, kind = "item", id = item, icon = C_Item.GetItemIconByID(item) }
		elseif id then out[#out + 1] = { name = name, kind = "spell", id = id, icon = icon } end
	end
	return out
end

local function without(name)
	local new = {}
	for _, n in ipairs(list()) do if n ~= name then new[#new + 1] = n end end
	return new
end
function A.RemoveDebuff(name)
	A.char.debuffs = without(name)
	A.DebuffsRefresh()
end
-- before: the one it goes in front of (nil: last). False when it isn't one to track.
function A.AddDebuff(name, before)
	name = entryFor(name)
	if not name then return false end
	if name == before then return true end
	local new = without(name)
	local at = #new + 1
	for i, n in ipairs(new) do if n == before then at = i break end end
	table.insert(new, at, name)
	A.char.debuffs = new
	A.DebuffsRefresh()
	return true
end
function A.ResetDebuffs()
	A.char.debuffs = nil
	A.DebuffsRefresh()
end

---------------------------------------------------------------------------
-- The icons
---------------------------------------------------------------------------
-- the debuff's spell IDs and its icon; nil: you don't have it
local function watchFor(name)
	local ids = {}
	local fam, item = poisonItem(name)
	if item then
		for _, id in ipairs(POISONS[fam]) do ids[id] = true end
		return ids, C_Item.GetItemIconByID(item)
	end
	local id, icon = A.KnownSpell(name)
	if not id then return end
	ids[id] = true
	for _, more in ipairs({ IDS[name] or {}, A.char.debuffIDs and A.char.debuffIDs[name] or {} }) do
		for _, other in ipairs(more) do ids[other] = true end
	end
	return ids, icon
end

local function idKey(ids)
	local t = {}
	for id in pairs(ids) do t[#t + 1] = id end
	table.sort(t)
	return table.concat(t, ",")
end

-- the bar beside an icon, with a name and a time (the class panel's main bar, smaller)
local function addBar(parent, kind)
	local bar = CreateFrame("StatusBar", nil, parent)
	if not A.KindFill(bar, kind) then
		bar:SetStatusBarTexture(A.BAR)
		bar:SetStatusBarColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	end
	bar:SetMinMaxValues(0, 1)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local edge = A.Wrap(bar, bar, 8, true)
	edge:SetFrameLevel(bar:GetFrameLevel() + 2)
	local over = CreateFrame("Frame", nil, bar)
	over:SetAllPoints()
	over:SetFrameLevel(edge:GetFrameLevel() + 1)
	local function text(point, x)
		local fs = over:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
		fs:SetPoint(point, x, 0)
		fs:SetTextColor(1, 0.95, 0.85)
		return fs
	end
	bar.name, bar.time = text("LEFT", 6), text("RIGHT", -6)
	return bar
end
local function sizeBar(bar, icon)
	bar:SetSize(barW, math.max(10, math.min(17, BAR_SZ - 6)))
	bar:ClearAllPoints()
	bar:SetPoint("LEFT", icon, "RIGHT", 7, 0)
end

-- the time is on the bar, not on its icon (unless the client gave us no bar)
local function dress(b)
	local on = b.oxBar ~= nil
	pcall(b.Cooldown.SetHideCountdownNumbers, b.Cooldown, on)
	pcall(b.Cooldown.SetDrawSwipe, b.Cooldown, not on)
	if on then sizeBar(b.oxBar, b) end
end

local function lit(b, cd, edge, kind)
	pcall(cd.SetCountdownFont, cd, "GameFontHighlightOutline")
	edge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
	-- the client runs the bar and its texts too, so they are right in combat
	if b.SetDurationBar then
		local bar = addBar(b, kind)
		local left = Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
		local ok, err = pcall(b.SetDurationBar, b, bar, { direction = left })
		if ok then
			pcall(b.SetSpellName, b, bar.name)
			pcall(b.SetDurationText, b, bar.time)
			b.oxBar = bar
		else
			bar:Hide()
			A.LogError("debuff bar", err)
		end
	end
	dress(b)
end

-- Bars go up from the frame, the newest at the bottom, so the first one is on top.
-- (The IDs of auras count up as they are applied.)
local arranged   -- how it is laid out now
local groups = {}   -- kind -> its group in the container
local function arrange(kinds)
	local size = BAR_SZ
	local key = size .. ":" .. barW
	for _, k in ipairs(kinds) do key = key .. ":" .. k .. kinds[k] end
	if key == arranged then return end
	local FD, by, dir = AnchorUtil.FlowDirection, AuraContainerSortMethod, AuraContainerSortDirection
	local ok, err = pcall(function()
		row:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
		row:SetFlowLayoutGrowthDirection(FD.Right, FD.Up)
		row:SetFlowLayoutMaximumLineSize(size)   -- one to a line
		for k in pairs(groups) do row:SetAuraGroupSortMethod(k, by.AuraInstanceIDOnly, dir.Reverse) end
	end)
	if not ok then
		if InCombatLockdown() then later = true return end   -- again after the fight
		A.LogError("debuff order", err)
	end
	arranged = key
	for i, k in ipairs(kinds) do groups[k].layout.layoutIndex = #kinds + 1 - i end   -- the first on top
	for k, g in pairs(groups) do row.oxSizeGroup(g, size, size, math.min(MAX, kinds[k] or 0)) end
	for _, b in ipairs(row.oxButtons) do dress(b) end
end

-- ids: kind -> the spell IDs of that kind; kinds: how many debuffs of each
local function watch(ids, kinds)
	local key = ""
	for _, k in ipairs(kinds) do key = key .. k .. "=" .. idKey(ids[k]) .. ";" end
	if not row then
		local made = {}
		for i, k in ipairs(kinds[1] == "ox" and kinds or KINDS) do
			made[i] = { key = k, only = { includeSpellIDs = ids[k] or {} }, max = math.min(MAX, kinds[k] or 0),
				onButton = function(b, cd, edge) lit(b, cd, edge, k) end }
		end
		row = A.AuraContainer(holder, { filter = "HARMFUL|PLAYER", w = BAR_SZ, h = BAR_SZ, gap = GAP, lineGap = GAP,
			countSize = 10, groups = made })
		if not row then later = InCombatLockdown() return end
		for _, g in ipairs(made) do groups[g.key] = g end
		row:SetPoint("BOTTOMLEFT")
	elseif key ~= rowKey then
		for k in pairs(groups) do
			if not row.oxSetOnly({ includeSpellIDs = ids[k] or {} }, k) then
				later = true   -- refused in combat
				return
			end
		end
	end
	rowKey = key
end

-- made-up ones, laid out the same way
local function sample(i, icon, label, kind)
	local b = samples[i]
	if not b then
		b = CreateFrame("Frame", nil, holder)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local edge = A.Frame(b, 8, true)
		edge:SetPoint("TOPLEFT", -1, 1)
		edge:SetPoint("BOTTOMRIGHT", 1, -1)
		edge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
		b.bar = addBar(b, kind)
		samples[i] = b
	end
	A.KindFill(b.bar, kind)
	local size = BAR_SZ
	b:SetSize(size, size)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", 0, -(i - 1) * (size + GAP))
	b.icon:SetTexture(icon)
	sizeBar(b.bar, b)
	b.bar:SetValue(1 - i * 0.2)
	b.bar.name:SetText(label)
	b.bar.time:SetText(tostring(18 - i * 4))
	b:Show()
end

---------------------------------------------------------------------------
-- On screen
---------------------------------------------------------------------------
local function hostile()
	if not UnitExists("target") then return false end
	local ok, can = pcall(UnitCanAttack, "player", "target")
	if ok and plain(can) == false then return false end
	local okD, dead = pcall(UnitIsDead, "target")
	return not (okD and plain(dead))
end

local function show()
	if not holder then return end
	local on = count > 0
	local fake = on and (demo or A.moving)
	local enemy = on and not fake and hostile()
	holder:SetShown(fake or enemy or false)
	for i, b in ipairs(samples) do b:SetShown(fake and i <= math.min(3, count) or false) end
	if row then row.oxSetUnit(enemy and "target" or nil) end
end

-- By default right of the character, above the target and focus frames.
local function place()
	holder:ClearAllPoints()
	local p = A.db.pos.targetdebuffs   -- ("debuffs" are the ones on you, Buffs.lua)
	if p then holder:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
	else holder:SetPoint("BOTTOMLEFT", UIParent, "CENTER", 217, 67) end
end

local function layout()
	if not holder then return end
	local size = BAR_SZ
	local tf = _G.OxUI_target
	local wide = tf and tf:GetWidth() * tf:GetEffectiveScale() / UIParent:GetEffectiveScale() or 270
	barW = math.max(60, wide - BAR_SZ - 9)
	later = false
	local all, kinds, n = {}, {}, 0
	for _, name in ipairs(list()) do
		local ids, icon = watchFor(name)
		if ids then
			n = n + 1
			local k = kindOf(name)
			if not kinds[k] then kinds[#kinds + 1] = k; kinds[k], all[k] = 0, {} end
			kinds[k] = kinds[k] + 1
			for id in pairs(ids) do all[k][id] = true end
			if n <= 3 then
				local _, item = poisonItem(name)
				sample(n, icon, item and C_Item.GetItemNameByID(item) or name, k)
			end
		end
	end
	count = n
	if n > 0 then
		watch(all, kinds)
		if row and not later then arrange(kinds) end
	end
	-- as large as three of them (Move frames, Preview)
	local long = math.max(1, math.min(3, n) * (size + GAP) - GAP)
	holder:SetSize(wide, long)
	place()
	show()
end
A.DebuffsRefresh = layout

-- the class panel's Preview
function A.PreviewDebuffs(on)
	if demo == on or not holder then return end
	demo = on
	layout()
end

-- A lower rank of a spell has an ID of its own: remembered once you cast it.
local function onCast(id)
	id = plain(id)
	local ok, name = pcall(C_Spell.GetSpellName, id)
	name = id and ok and plain(name)
	if not name or not tContains(list(), name) or A.KnownSpell(name) == id then return end
	A.char.debuffIDs = A.char.debuffIDs or {}
	local known = A.char.debuffIDs[name] or {}
	A.char.debuffIDs[name] = known
	if not tContains(known, id) then known[#known + 1] = id; layout() end
end

A.Tunable("Class panel", "cd.debuffBar", "Target debuff bar height", 24, 16, 40, 1, { fmt = A.PX, live = function(v)
	BAR_SZ = v
	layout()
end })

A.Module("cooldowns", function()
	if not A.HAS_AURA_CONTAINER then return end
	BAR_SZ = A.Tune("cd.debuffBar")
	holder = CreateFrame("Frame", "OxUITargetDebuffs", UIParent)
	holder:SetFrameStrata("LOW")
	holder:SetSize(1, BAR_SZ)
	layout()
	local tf = _G.OxUI_target
	if tf then tf:HookScript("OnSizeChanged", layout) end

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		ev:RegisterEvent(e)
	end
	pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target")    -- its death
	pcall(ev.RegisterUnitEvent, ev, "UNIT_FACTION", "target")   -- a duel starts or ends
	local wasOn
	ev:SetScript("OnEvent", function(_, e)
		if e == "UNIT_HEALTH" then
			local now = hostile()
			if now ~= wasOn then wasOn = now; show() end
		elseif e == "PLAYER_TARGET_CHANGED" or e == "UNIT_FACTION" then
			wasOn = hostile()
			show()
		elseif e ~= "PLAYER_REGEN_ENABLED" or later then
			layout()
		end
	end)
	local cast = CreateFrame("Frame")
	pcall(cast.RegisterUnitEvent, cast, "UNIT_SPELLCAST_SUCCEEDED", "player")
	cast:SetScript("OnEvent", function(_, _, _, _, id) onCast(id) end)

	A.RegisterMover({
		key = "targetdebuffs", label = "Target debuffs", target = holder, place = place, point = "BOTTOMLEFT",
		enabled = function() return count > 0 end,
		onUnlock = show,
		onLock = function() place(); show() end,
	})
end)
