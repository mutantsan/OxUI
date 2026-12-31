-- OxUI: procs, impossible to miss. They burn above the class panel, big, while it is
-- their moment. Two kinds, both in the Procs box of the panel's settings:
--
--   skills, dropped in from the spell book. When depends on the skill (A.ProcWhen):
--     usable only after something happened (Overpower, Riposte, Execute...): while the
--       client says it can be used. What it waits for is watched too, for the seconds
--       left, and to say so when only the stance or the rage is missing
--     with a cooldown: when it is ready
--     any: while the client itself highlights it
--   buffs a talent gives you (Clearcasting, Shadow Trance...). They are in no spell book,
--     so each class's are built in: switched on and off, never removed. Buffs are hidden
--     from addons in combat, so the client shows those icons by itself (A.AuraContainer).

local ADDON, A = ...

local SIZE, GAP, FADE, HURRY = 64, 34, 0.35, 1.5
local WINDOW = 5                   -- seconds to use a strike after what it waits for

-- mine: what you did to an attack. theirs: what your target did to yours, by the combat
-- log (CombatLog.lua); it can only be used on that one. any: it is up to you alone, so it
-- can be used on anyone, and shows with no target too. form: the stance it needs, if it's worth changing for.
local WAITS = {
	["Overpower"] = { theirs = { DODGE = true }, form = 1, stance = 2457, need = "Battle Stance",
		when = "after your target dodges" },
	["Revenge"] = { any = true, mine = { DODGE = true, PARRY = true, BLOCK = true }, when = "after you dodge, parry or block" },
	["Riposte"] = { any = true, mine = { PARRY = true }, when = "after you parry" },
	["Counterattack"] = { any = true, mine = { PARRY = true }, when = "after you parry" },
	["Mongoose Bite"] = { any = true, mine = { DODGE = true }, when = "after you dodge" },
	["Execute"] = { when = "on a target low on health" },
	["Hammer of Wrath"] = { when = "on a target low on health" },
	["Victory Rush"] = { any = true, when = "after a kill" },
	["Raging Blow"] = { any = true, when = "while you are enraged" },
	["Enraged Regeneration"] = { any = true, when = "while you are enraged" },
}
-- The buffs talents give, from the game's own data (build 1.60.1: SpellEffect, Talent and
-- TraitDefinition). on: from the start, for those that change what you press next; the
-- rest only make you stronger for a while.
local BUFFS = {
	WARRIOR = {
		{ id = 12880, name = "Enrage" }, { id = 12966, name = "Flurry" }, { id = 16488, name = "Blood Craze" },
	},
	PALADIN = {
		{ id = 20050, name = "Vengeance" }, { id = 20128, name = "Redoubt" },
		{ id = 415058, name = "Guarded by the Light" },
	},
	HUNTER = {
		{ id = 415407, name = "Rapid Killing", on = true }, { id = 6150, name = "Quick Shots" },
		{ id = 1299448, name = "Quick Strikes" }, { id = 1242688, name = "Resourcefulness" },
	},
	ROGUE = {
		{ id = 14143, name = "Remorseless", on = true }, { id = 1329285, name = "Boot Knife", on = true },
	},
	PRIEST = {
		{ id = 1284536, name = "Holy Purpose", on = true }, { id = 15271, name = "Spirit Tap" },
		{ id = 27828, name = "Focused Casting" },
	},
	SHAMAN = {
		{ id = 16246, name = "Clearcasting", on = true }, { id = 408505, name = "Maelstrom Weapon", on = true },
		{ id = 16257, name = "Flurry" }, { id = 30165, name = "Elemental Devastation" },
		{ id = 1238931, name = "Improved Stormstrike" },
	},
	MAGE = {
		{ id = 12536, name = "Clearcasting", on = true }, { id = 400589, name = "Missile Barrage", on = true },
		{ id = 400625, name = "Heating Up", on = true }, { id = 400669, name = "Fingers of Frost", on = true },
	},
	WARLOCK = {
		{ id = 17941, name = "Shadow Trance", on = true }, { id = 440873, name = "Decimation", on = true },
		{ id = 1293816, name = "Shadow" }, { id = 426311, name = "Flame" },
	},
	DRUID = {
		{ id = 16870, name = "Clearcasting", on = true }, { id = 408255, name = "Eclipse", on = true },
		{ id = 16886, name = "Nature's Grace" },
	},
}
-- in the box until you change it
local START = {
	WARRIOR = { "Overpower", "Revenge", "Execute", "Victory Rush", "Raging Blow" },
	ROGUE = { "Riposte" },
	HUNTER = { "Mongoose Bite", "Counterattack" },
	PALADIN = { "Hammer of Wrath" },
}

local holder, demo
local row, rowKey, rowLater       -- the buffs' icons: the client's; what it shows; refused in combat
local icons = {}                   -- skill name -> its icon and what is known about it
local targetAt, fightAt, soundAt = -10, -10, -10

local function plain(v)
	if v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end
end

---------------------------------------------------------------------------
-- The list, for the spell picker (Options.lua). Per character.
---------------------------------------------------------------------------
local function list() return A.char.procs or START[select(2, UnitClass("player"))] or {} end
local function buffs() return BUFFS[select(2, UnitClass("player"))] or {} end
local function buffOn(b)
	local own = A.char.procBuffs and A.char.procBuffs[b.id]
	if own == nil then return b.on == true end
	return own
end

function A.ProcFits(name) return not name:find("^%l+:") and A.KnownSpell(name) ~= nil end
-- the built-in ones first (fixed: can't be removed; off: switched off)
function A.ProcSpells(skillsOnly)
	local out = {}
	for _, b in ipairs(skillsOnly and {} or buffs()) do
		local ok, icon = pcall(C_Spell.GetSpellTexture, b.id)
		out[#out + 1] = { name = "buff:" .. b.id, kind = "spell", id = b.id, icon = ok and icon or nil,
			fixed = true, off = not buffOn(b), label = b.name }
	end
	for _, name in ipairs(list()) do
		local id, icon = A.KnownSpell(name)
		if id then out[#out + 1] = { name = name, kind = "spell", id = id, icon = icon } end
	end
	return out
end
local function without(name)
	local new = {}
	for _, n in ipairs(list()) do if n ~= name then new[#new + 1] = n end end
	return new
end
-- Taken out; a built-in one is switched on or off instead.
function A.RemoveProc(name)
	local id = tonumber(name:match("^buff:(%d+)$"))
	if id then
		for _, b in ipairs(buffs()) do
			if b.id == id then
				local on = buffOn(b)
				A.char.procBuffs = A.char.procBuffs or {}
				A.char.procBuffs[id] = not on
			end
		end
	else
		A.char.procs = without(name)
	end
	A.ProcRefresh()
end
-- before: the one it goes in front of (nil: last). False when it isn't a spell you know.
function A.AddProc(name, before)
	if not A.ProcFits(name) then return false end
	if name == before then return true end
	local new = without(name)
	local at = #new + 1
	for i, n in ipairs(new) do if n == before then at = i break end end
	table.insert(new, at, name)
	A.char.procs = new
	A.ProcRefresh()
	return true
end
function A.ResetProcs()
	A.char.procs, A.char.procBuffs = nil, nil
	A.ProcRefresh()
end

local function baseCooldown(id)
	local ok, ms = pcall(GetSpellBaseCooldown, id)
	ms = ok and plain(ms)
	return type(ms) == "number" and ms / 1000 or 0
end

-- When it burns, in words.
function A.ProcWhen(name)
	if name:find("^buff:") then return "Burns while it is on you." end
	if WAITS[name] then return "Burns while you can use it: " .. WAITS[name].when .. "." end
	if baseCooldown((A.KnownSpell(name))) > 1.5 then return "Burns in combat when it is ready." end
	return "Burns when the game highlights it."
end

---------------------------------------------------------------------------
-- An icon and its fire
---------------------------------------------------------------------------
-- The burning border: 4 x 8 frames in Media, the icon being the middle 64 of 108.
local FRAMES, FPS = 32, 24
local function fire(parent, level)
	local f = CreateFrame("Frame", nil, parent)
	f:SetAllPoints()
	f:SetFrameLevel(level)
	local t = f:CreateTexture(nil, "ARTWORK")
	t:SetTexture(A.MEDIA .. "flame-border")
	t:SetBlendMode("ADD")
	t:SetPoint("CENTER")
	t:SetSize(SIZE * 108 / 64, SIZE * 108 / 64)
	t:SetTexCoord(0, 1 / 4, 0, 1 / 8)
	return t, f
end

local arrange
local function draw(ic)
	local now = GetTime()
	local t = now - (ic.shownAt or now)
	local out = ic.goneAt and (now - ic.goneAt) / FADE or 0
	if out >= 1 then
		ic.goneAt = nil
		ic:Hide()
		arrange()
		return
	end
	ic.body:SetAlpha(1 - out)
	local left = ic.ends and ic.ends - now
	-- slams in from oversized, then pulses; faster when time is short
	local scale = 1
	if t < 0.18 then scale = 1.9 - 0.9 * (t / 0.18)
	elseif ic.ready then
		local hurry = left and left < HURRY
		scale = 1 + (hurry and 0.09 or 0.04) * math.abs(math.sin(t * (hurry and 9 or 4)))
	end
	ic.body:SetScale(scale)
	ic.flash:SetAlpha(math.max(0, 1 - t / 0.35) * 0.8)
	if left and left > 0 then ic.secs:SetFormattedText("%d", math.ceil(left)) else ic.secs:SetText("") end
	local frame = math.floor(t * FPS) % FRAMES
	local c, l = frame % 4, math.floor(frame / 4)
	ic.fire:SetTexCoord(c / 4, (c + 1) / 4, l / 8, (l + 1) / 8)
	ic.fire:SetAlpha(ic.ready and 1 or 0.4)
	if ic.stance:IsShown() then ic.stance:SetAlpha(0.65 + 0.35 * math.sin(t * 8)) end
end

local function newIcon(name)
	local ic = CreateFrame("Frame", nil, holder)
	ic:SetSize(SIZE, SIZE)
	ic.name, ic.usedAt, ic.lastSound = name, -1000, -10
	local body = CreateFrame("Frame", nil, ic)   -- what pops and pulses; the icon keeps its place
	ic.body = body
	body:SetSize(SIZE, SIZE)
	body:SetPoint("CENTER")
	local base = holder:GetFrameLevel() + 2
	body:SetFrameLevel(base)
	ic.icon = body:CreateTexture(nil, "ARTWORK")
	ic.icon:SetAllPoints()
	ic.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local edge = A.Frame(body, 10, true)
	edge:SetAllPoints()
	edge:SetFrameLevel(base + 1)
	ic.fire = fire(body, base + 2)

	local top = CreateFrame("Frame", nil, body)
	top:SetAllPoints()
	top:SetFrameLevel(base + 3)
	ic.flash = top:CreateTexture(nil, "ARTWORK")
	ic.flash:SetAllPoints()
	ic.flash:SetColorTexture(1, 0.95, 0.8, 1)
	ic.flash:SetBlendMode("ADD")
	ic.secs = top:CreateFontString(nil, "OVERLAY")
	ic.secs:SetFont(A.FONT_TITLE, A.FS(28), "OUTLINE")
	ic.secs:SetPoint("CENTER")
	ic.secs:SetTextColor(1, 0.95, 0.8)
	ic.need = top:CreateFontString(nil, "OVERLAY")
	ic.need:SetFont(A.FONT_TITLE, A.FS(13), "OUTLINE")
	ic.need:SetPoint("TOP", body, "BOTTOM", 0, -12)
	ic.need:SetTextColor(1, 0.35, 0.28)
	ic.stance = top:CreateTexture(nil, "OVERLAY")   -- in the corner: another proc may be beside it
	ic.stance:SetSize(SIZE * 0.45, SIZE * 0.45)
	ic.stance:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 4, -4)
	ic.stance:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local w = WAITS[name]
	if w and w.stance then
		local ok, tex = pcall(C_Spell.GetSpellTexture, w.stance)
		ic.stance:SetTexture(ok and tex or "Interface\\Icons\\Ability_Warrior_OffensiveStance")
	end
	ic.stance:Hide()
	ic:Hide()
	ic:SetScript("OnUpdate", draw)
	return ic
end

-- the ones that burn, side by side in the list's order, centered
function arrange()
	local up = {}
	for _, name in ipairs(list()) do
		local ic = icons[name]
		if ic and ic:IsShown() then up[#up + 1] = ic end
	end
	for i, ic in ipairs(up) do
		ic:ClearAllPoints()
		ic:SetPoint("CENTER", holder, "CENTER", (i - (#up + 1) / 2) * (SIZE + GAP), 0)
	end
end

-- OxUI's own (made by art/sounds.c), then the game's: spells that hit at once, loud and short.
-- A.db.cdProcSound: one of these keys, nil for the first, false for none.
local ALARM = 12889   -- a sound kit
local SOUNDS = {
	{ "alarm", "Alarm" },
	{ "slash", "Slash", A.MEDIA .. "sound-slash.mp3" },
	{ "heart", "Heartbeat", A.MEDIA .. "sound-lubdub.mp3" },
	{ "drum", "War drum", A.MEDIA .. "sound-drum.mp3" },
	{ "anvil", "Anvil", A.MEDIA .. "sound-anvil.mp3" },
	{ "hammer", "Hammer of Justice", 1250596 },
	{ "clear", "Clearcasting", 569649 },
}
function A.ProcSounds()
	local out = { { false, "None" } }
	for _, s in ipairs(SOUNDS) do out[#out + 1] = { s[1], s[2] } end
	return out
end
function A.ProcSound()
	local key = A.db.cdProcSound
	if key == false then return false end
	for _, s in ipairs(SOUNDS) do if s[1] == key then return key end end
	return SOUNDS[1][1]
end
function A.PlayProcSound()
	local key = A.ProcSound()
	for _, s in ipairs(SOUNDS) do
		if s[1] == key then
			local ok, plays = pcall(s[3] and PlaySoundFile or error, s[3], "Master")
			if not (ok and plays) then pcall(PlaySound, ALARM, "Master") end
		end
	end
end
local function sound()
	local now = GetTime()
	if now - soundAt < 0.3 then return end
	soundAt = now
	A.PlayProcSound()
end

local function hide(ic)
	if ic:IsShown() and not ic.goneAt then ic.goneAt = GetTime() end
end

-- ends: when it runs out (nil: not known). why: what is missing (nil: press it).
local function show(ic, ends, why, silent)
	local now = GetTime()
	ic.ends, ic.ready = ends, why == nil
	local new = not ic:IsShown()
	if new or ic.goneAt then
		ic.shownAt, ic.goneAt = now, nil
		-- one that comes and goes with every bit of rage doesn't sound each time
		if not silent and now - ic.lastSound > 4 then
			ic.lastSound = now
			sound()
		end
	end
	local c = why and 0.6 or 1
	ic.icon:SetDesaturated(why ~= nil)
	ic.icon:SetVertexColor(c, c, c)
	ic.stance:SetShown(why ~= nil and why == (WAITS[ic.name] or {}).need)
	ic.need:SetText(why or "")
	ic:Show()
	if new then arrange() end
	draw(ic)
end

---------------------------------------------------------------------------
-- Is it their moment?
---------------------------------------------------------------------------
local function inForm(w)
	if not w.form then return true end
	local ok, form = pcall(GetShapeshiftForm)
	form = ok and plain(form)
	return form == nil or form == w.form   -- (no telling: don't ask for a stance)
end

-- "5 more rage"
local POWER = { [0] = "mana", [1] = "rage", [3] = "energy" }
local function shortBy(id)
	local ok, text = pcall(function()
		for _, c in ipairs(C_Spell.GetSpellPowerCost(id) or {}) do
			local word, have = POWER[c.type], plain(UnitPower("player", c.type))
			if word then
				local n = have and math.ceil(c.cost - have)
				return n and n > 0 and n .. " more " .. word or "Not enough " .. word
			end
		end
	end)
	return ok and text or "Not enough power"
end

-- Off its cooldown? The global one doesn't count.
local function isReady(ic)
	local ok, info = pcall(C_Spell.GetSpellCooldown, ic.id)
	if not ok or not info or info.isActive == false then return true end
	local dur = plain(info.duration)
	if dur then return dur <= 1.5 end
	-- hidden: from your last use of it. Running without one: the global cooldown.
	return GetTime() - ic.usedAt >= ic.cooldown
end

local function glows(ic)
	local fn = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed
	local ok, on = pcall(fn or error, ic.id)
	return ok and plain(on) == true
end

local function targetGUID()
	local ok, guid = pcall(UnitGUID, "target")
	return ok and plain(guid) or nil
end

local function check(ic)
	local now = GetTime()
	local w = WAITS[ic.name]
	if glows(ic) then return show(ic) end
	if not w and ic.cooldown <= 1.5 then return hide(ic) end
	-- the rest is for a fight, and strikes need someone to hit
	if not UnitAffectingCombat("player") then
		ic.since, ic.was, ic.moment, ic.owner = nil, nil, nil, nil
		return hide(ic)
	end
	if ic.harmful and not (w and w.any) and (not UnitExists("target") or plain(UnitIsDead("target"))) then
		return hide(ic)
	end
	if ic.moment and now - ic.moment > WINDOW then ic.moment = nil end
	local ok, u, short = pcall(C_Spell.IsSpellUsable, ic.id)
	u, short = ok and plain(u) and true or false, ok and plain(short) and true or false
	local form = not w or inForm(w)
	-- It just came up. When, is only known if nothing else had been missing.
	if u and ic.was and not ic.was.usable then
		ic.since = ic.was.form and not ic.was.short and now - targetAt > 0.3 and now or nil
		if w and w.theirs and not ic.moment then ic.owner = targetGUID() end
	elseif not u then
		ic.since = nil
		if not ic.moment then ic.owner = nil end
	end
	local was = ic.wasTable or {}   -- one per icon: ten times a second is a lot of tables
	ic.wasTable, ic.was = was, was
	was.usable, was.short, was.form = u, short, form
	if not isReady(ic) then return hide(ic) end
	-- another target than the one that dodged
	if ic.owner and ic.owner ~= (targetGUID() or ic.owner) then return hide(ic) end
	if not w then
		-- a cooldown: no sound for all that is ready as the fight starts
		if u then return show(ic, nil, nil, now - fightAt < 0.5 or now - targetAt < 0.5) end
		return hide(ic)
	end
	if u then
		-- (what happens to you is always reported: coming up without it is another talent's doing)
		local from = ic.moment or w.theirs and ic.since
		return show(ic, from and from + WINDOW > now and from + WINDOW or nil)
	end
	if ic.moment then
		if not form then return show(ic, ic.moment + WINDOW, w.need) end
		if short then return show(ic, ic.moment + WINDOW, shortBy(ic.id)) end
	end
	hide(ic)
end

local function each(fn)
	for _, name in ipairs(list()) do
		local ic = icons[name]
		if ic and ic.id then fn(ic) end
	end
end
local function checkAll()
	if not demo and not A.moving then each(check) end
end

-- side: "mine" or "theirs"; what: DODGE, PARRY, BLOCK; at: when it happened
local function happened(side, what, at)
	each(function(ic)
		local w = WAITS[ic.name]
		if not (w and w[side] and w[side][what]) or at <= ic.usedAt then return end
		if side == "theirs" then
			if at <= targetAt then return end   -- the target you had before
			ic.owner = targetGUID()
		end
		ic.moment = at
	end)
	checkAll()
end
-- a swing or strike of yours that your target avoided (from CombatText.lua)
function A.OnMyAvoided(what, at) if holder then happened("theirs", what, at) end end

---------------------------------------------------------------------------
-- The buffs. The client makes, shows and times these icons; nothing on them can be
-- touched once made, so the fire runs as an animation of its own.
---------------------------------------------------------------------------
local function dress(b, cd, edge)
	pcall(cd.SetCountdownFont, cd, "GameFontHighlightHugeOutline")
	pcall(cd.SetDrawSwipe, cd, false)
	local t, f = fire(b, edge:GetFrameLevel() + 1)
	local ok, group = pcall(function()
		local g = t:CreateAnimationGroup()
		g:SetLooping("REPEAT")
		local a = g:CreateAnimation("FlipBook")
		a:SetFlipBookColumns(4)
		a:SetFlipBookRows(8)
		a:SetFlipBookFrames(FRAMES)
		a:SetDuration(FRAMES / FPS)
		t:SetTexCoord(0, 1, 0, 1)   -- the animation picks the frame from the whole sheet
		g:Play()
		return g
	end)
	if not ok then
		t:SetTexCoord(0, 1 / 4, 0, 1 / 8)
		A.LogError("proc fire", group)
	end
	pcall(f.SetScript, f, "OnShow", function()
		if ok then pcall(group.Play, group) end
		sound()
	end)
end

local function buffRow()
	local ids, key = {}, ""
	for _, b in ipairs(buffs()) do
		if buffOn(b) then ids[b.id] = true; key = key .. b.id .. "," end
	end
	rowLater = false
	if key == "" or demo then
		if row then row.oxSetUnit(nil) end
		return
	end
	local only = { includeSpellIDs = ids }
	if not row then
		row = A.AuraContainer(holder, { filter = "HELPFUL", w = SIZE, h = SIZE, max = 3, gap = GAP, countSize = 18,
			anchor = "BOTTOMLEFT", only = only, onButton = dress, level = holder:GetFrameLevel() + 2 })
		if not row then return end
	elseif key ~= rowKey and not row.oxSetOnly(only) then
		rowLater = true
		return
	end
	rowKey = key
	-- over the skills, or in their place when there are none
	row:ClearAllPoints()
	row:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, #A.ProcSpells(true) > 0 and SIZE + GAP or 0)
	row.oxSetUnit("player")
end

---------------------------------------------------------------------------
-- Preview, settings
---------------------------------------------------------------------------
-- the list or the spells you know changed
function A.ProcRefresh()
	if not holder then return end
	local want = {}
	for _, s in ipairs(A.ProcSpells(true)) do
		want[s.name] = true
		local ic = icons[s.name] or newIcon(s.name)
		icons[s.name] = ic
		ic.id, ic.cooldown = s.id, baseCooldown(s.id)
		local ok, bad = pcall(C_Spell.IsSpellHarmful, s.id)
		ic.harmful = ok and plain(bad) and true or false
		ic.icon:SetTexture(s.icon)
	end
	for name, ic in pairs(icons) do
		if not want[name] then ic.id, ic.goneAt = nil, nil; ic:Hide() end
	end
	buffRow()
	arrange()
	checkAll()
end

-- Up to three made-up ones: skills first, then buffs.
local pretend = {}
local function sample(on, silent)
	for _, ic in pairs(pretend) do ic:Hide(); ic.goneAt = nil end
	each(function(ic) ic:Hide(); ic.goneAt = nil; ic.lastSound = -10 end)
	if not on then return end
	local shown = {}
	for _, s in ipairs(A.ProcSpells(true)) do shown[#shown + 1] = icons[s.name] end
	for _, s in ipairs(A.ProcSpells()) do
		if s.fixed and not s.off then
			local ic = pretend[s.name] or newIcon(s.name)
			pretend[s.name] = ic
			ic.icon:SetTexture(s.icon)
			ic.lastSound = -10
			shown[#shown + 1] = ic
		end
	end
	local n = math.min(3, #shown)
	for i = 1, n do
		show(shown[i], not silent and GetTime() + WINDOW or nil, nil, silent)
	end
	for i = 1, n do   -- (arrange only knows the skills)
		shown[i]:ClearAllPoints()
		shown[i]:SetPoint("CENTER", holder, "CENTER", (i - (n + 1) / 2) * (SIZE + GAP), 0)
	end
end
local function endSample()
	each(hide)
	for _, ic in pairs(pretend) do hide(ic) end
end

function A.PreviewProcs(on)
	if not holder then return end
	if on then
		demo = true
		if row then row.oxSetUnit(nil) end
		sample(true)
		C_Timer.After(WINDOW, function() if demo then endSample() end end)
	elseif demo then
		demo = nil
		endSample()
		buffRow()
		checkAll()
	end
end

local function place()
	holder:ClearAllPoints()
	local p = A.db.pos.procs
	if p then holder:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	elseif _G.OxUICooldowns then holder:SetPoint("BOTTOM", _G.OxUICooldowns, "TOP", 0, 34)
	else holder:SetPoint("BOTTOM", UIParent, "CENTER", 0, -120) end
end

A.Module("cooldowns", function()
	holder = CreateFrame("Frame", "OxUIProcs", UIParent)
	holder:SetSize(SIZE, SIZE)
	holder:SetFrameStrata("MEDIUM")
	place()
	A.ProcRefresh()

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "SPELL_UPDATE_USABLE", "SPELL_UPDATE_COOLDOWN", "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED",
	                     "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
	                     "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player")
	local acc = 0
	ev:SetScript("OnEvent", function(_, e, _, action, id)
		-- these come in bursts: once, on the next frame
		if e == "SPELL_UPDATE_USABLE" or e == "SPELL_UPDATE_COOLDOWN" then acc = 1 return end
		if e == "UNIT_COMBAT" then
			action = plain(action)
			if action == "WOUND" and plain(id) == "BLOCK" then action = "BLOCK" end   -- partly blocked
			if action == "DODGE" or action == "PARRY" or action == "BLOCK" then happened("mine", action, GetTime()) end
			return
		elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
			local ok, name = pcall(C_Spell.GetSpellName, id)
			local ic = ok and plain(name) and icons[name]
			if not ic then return end
			ic.usedAt, ic.moment, ic.since, ic.owner = GetTime(), nil, nil, nil
		elseif e == "PLAYER_TARGET_CHANGED" then
			targetAt = GetTime()
			each(function(ic)
				local w = WAITS[ic.name]
				-- (kept for when you turn back to it, if it can be told apart)
				if w and w.theirs and not ic.owner then ic.moment = nil end
				ic.since, ic.was = nil, nil
			end)
		elseif e == "PLAYER_REGEN_DISABLED" then fightAt = GetTime()
		elseif e == "PLAYER_REGEN_ENABLED" and rowLater then buffRow()
		elseif e == "SPELLS_CHANGED" or e == "PLAYER_ENTERING_WORLD" then return A.ProcRefresh()
		end
		checkAll()
	end)
	-- time runs out, rage comes in and cooldowns end without an event of their own
	ev:SetScript("OnUpdate", function(_, el)
		acc = acc + el
		if acc > 0.1 then
			acc = 0
			checkAll()
		end
	end)

	A.RegisterMover({
		key = "procs", label = "Procs", target = holder, place = place,
		enabled = function()
			for _, s in ipairs(A.ProcSpells()) do if not s.off then return true end end
			return false
		end,
		onUnlock = function() sample(true, true) end,
		onLock = endSample,
	})
end)
