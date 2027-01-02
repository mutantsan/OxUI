-- OxUI Combat Text: scrolling numbers in OxUI's lettering, in three lanes.
--   Incoming  left of your character: damage you take (school-colored), heals,
--             power gains, experience, and what you avoided (Dodge, Parry, Resist...);
--             your pet's in a smaller, dimmer hand.
--   Outgoing  right of your character: your hits. UNIT_COMBAT reports everyone's
--             hits on the target; the log (CombatLog.lua) tells which are yours,
--             and without it your casts and swing timer do. Others' never show.
--             Or over the nameplate of the enemy you hit, or both.
--   Notices   above: entering / leaving combat, low health and mana, and
--             reactive strikes coming up (Riposte, Overpower, Execute...).
-- Blizzard's own scrolling text over your character is switched off while the
-- incoming lane is on (and put back if the part is switched off). The damage
-- numbers over enemies stay Blizzard's (they are drawn by the game, not the
-- UI); OxUI can give them its font and switch them on or off.
-- Amounts can be secret on this client: they are shown, never compared.
-- The settings have a Preview button; the lanes move with Move frames.

local _, A = ...

local lanes = {}
local ct   -- A.db.ct

local function plain(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------
-- bright enough to read over the world, warm where the game allows it
local SCHOOL = {
	[1]  = { 1.00, 0.30, 0.24 },   -- physical
	[2]  = { 1.00, 0.90, 0.50 },   -- holy
	[4]  = { 1.00, 0.52, 0.12 },   -- fire
	[8]  = { 0.55, 0.92, 0.32 },   -- nature
	[16] = { 0.52, 0.80, 1.00 },   -- frost
	[32] = { 0.72, 0.50, 1.00 },   -- shadow
	[64] = { 1.00, 0.56, 1.00 },   -- arcane
}
local HEAL   = { 0.45, 1.00, 0.40 }
local XP     = { 0.80, 0.62, 1.00 }
local AVOID  = { 0.92, 0.88, 0.78 }
local OUT    = { 1.00, 0.96, 0.88 }
local CRIT   = { 1.00, 0.78, 0.30 }
local DIM    = { 0.82, 0.74, 0.60 }

local function schoolColor(mask, fallback)
	mask = plain(mask)
	if type(mask) ~= "number" then return fallback end
	for i = 0, 6 do
		local b = 2 ^ i
		if mask % (b * 2) >= b then return SCHOOL[b] or fallback end
	end
	return fallback
end

local function powerColor()
	local _, token = UnitPowerType("player")
	local c = token and A.C[token:lower()]
	if c then
		-- palette fills are deep (made for white text): lift them for floating text
		return { math.min(1, c[1] + 0.3), math.min(1, c[2] + 0.3), math.min(1, c[3] + 0.3) }
	end
	return { 0.55, 0.70, 1.00 }
end

---------------------------------------------------------------------------
-- Lanes: a column of texts that rise and fade; a newcomer pushes the ones
-- above it up so nothing overlaps.
---------------------------------------------------------------------------
local DUR, MAX = 1.7, 14
local CRIT_SCALE = 1.35
local MERGE = 0.5        -- seconds: like hits this close become one line ("-312 x3"); 0 = off

local LANES = {
	incoming = { label = "Incoming",  w = 200, h = 170, x = -170, y = -30, justify = "RIGHT" },
	outgoing = { label = "Outgoing",  w = 200, h = 170, x =  170, y = -30, justify = "LEFT" },
	plate    = { w = 200, h = 90, justify = "CENTER" },   -- one per nameplate, made when needed
	notices  = { label = "Notices",   w = 320, h = 90,  x =    0, y = 150, justify = "CENTER", dur = 2.4, scale = 1.15 },
}

local function laneUpdate(lane)
	local now = GetTime()
	local items = lane.items
	local i = 1
	while i <= #items do
		local it = items[i]
		local e = now - it.t0
		if e >= it.dur then
			it.fs:Hide()
			lane.pool[#lane.pool + 1] = it.fs
			table.remove(items, i)
		else
			local p = e / it.dur
			it.y = lane.speed * e * (it.slow or 1) + it.push
			it.fs:SetPoint(lane.point, lane.frame, lane.point, 0, it.y)
			-- quick fade in, long fade out
			local a = e < 0.08 and e / 0.08 or (p > 0.6 and 1 - (p - 0.6) / 0.4 or 1)
			it.fs:SetAlpha(a * (it.alpha or 1))
			if it.pop and it.fs.SetTextScale then
				it.fs:SetTextScale(1 + it.pop * math.max(0, 1 - e / 0.18))
			end
			i = i + 1
		end
	end
	if #items == 0 then lane.frame:SetScript("OnUpdate", nil) end
end

local function newLane(key)
	local spec = LANES[key]
	local f = CreateFrame("Frame", "OxUICombatText" .. key:gsub("^%l", string.upper), UIParent)
	f:SetSize(spec.w, spec.h)
	f:SetFrameStrata("MEDIUM")
	f:SetFrameLevel(2)
	local lane = {
		key = key, spec = spec, frame = f, items = {}, pool = {},
		point = spec.justify == "CENTER" and "BOTTOM" or ("BOTTOM" .. spec.justify),
		dur = spec.dur or DUR,
		speed = (spec.h - 20) / (spec.dur or DUR),
	}

	-- shown only while moving: a faint panel with the lane's name
	local prev = CreateFrame("Frame", nil, f)
	prev:SetAllPoints()
	prev:Hide()
	local bg = prev:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.umber[1], A.C.umber[2], A.C.umber[3], 0.35)
	local name = prev:CreateFontString(nil, "OVERLAY")
	name:SetFont(A.FONT_TITLE, A.FS(14), "OUTLINE")
	name:SetPoint("TOP", 0, -6)
	name:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	name:SetText(spec.label)
	lane.preview = prev

	function lane.place()
		f:ClearAllPoints()
		local p = A.db.pos["ct_" .. key]
		if p then
			f:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
		else
			f:SetPoint("CENTER", UIParent, "CENTER", spec.x, spec.y)
		end
	end
	lane.place()
	lanes[key] = lane
	return lane
end

-- Over a nameplate. The lane belongs to the plate's frame, not to the enemy: the client
-- hands the frame to someone else later, and whatever still floats is dropped then. Until
-- then it stays where the enemy was, so a killing blow can be read.
local plateLanes = {}   -- nameplate -> its lane
local PLATE_UP = 46     -- from the plate's middle: clear of the name and your debuffs

local function placePlateLane(plate, lane)
	lane.frame:ClearAllPoints()
	lane.frame:SetPoint("BOTTOM", plate, "CENTER", 0, PLATE_UP)
end

local function plateOf(unit)
	if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
	if not ok or not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
	return plate
end

local function plateLane(plate)
	local lane = plateLanes[plate]
	if lane then return lane end
	local spec = LANES.plate
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(spec.w, spec.h)
	f:SetFrameStrata("MEDIUM")
	f:SetFrameLevel(2)
	lane = { key = "plate", spec = spec, frame = f, items = {}, pool = {}, point = "BOTTOM",
		dur = DUR, speed = (spec.h - 20) / DUR }
	placePlateLane(plate, lane)
	plateLanes[plate] = lane
	return lane
end

local function clearPlateLane(plate)
	local lane = plate and plateLanes[plate]
	if not lane then return end
	for i = #lane.items, 1, -1 do
		local fs = table.remove(lane.items, i).fs
		fs:Hide()
		lane.pool[#lane.pool + 1] = fs
	end
	lane.frame:SetScript("OnUpdate", nil)
end

-- A line that may only show from a certain amount on, when the amount is hidden from us: the
-- client fills two see-through bars with it, wider than the lane, and the text is clipped
-- where they end. `some` moves the end left past the text for anything but a 0, `enough`
-- moves it back from `least` on. zero: a 0 shows too (a miss, or all of it soaked up).
local function gate(lane, fs, amount, least, zero)
	if not amount then
		if fs.oxGated then fs:SetParent(lane.frame); fs.oxGated = nil end
		return
	end
	local ok, err = pcall(function()
		local g = fs.oxGate
		if not g then
			g = CreateFrame("Frame", nil, lane.frame)
			g:SetPoint("TOPLEFT", lane.frame, "TOPLEFT", -600, 800)
			g:SetPoint("BOTTOMRIGHT", lane.frame, "BOTTOMRIGHT", 600, -200)
			local function bar()
				local b = CreateFrame("StatusBar", nil, g)
				b:SetStatusBarTexture(A.BAR)
				b:SetStatusBarColor(0, 0, 0, 0)
				return b
			end
			g.some, g.enough = bar(), bar()
			g.some:SetAllPoints()
			g.some:SetReverseFill(true)
			g.some:SetMinMaxValues(0, 1)
			-- starts where the fill of `some` does: at the right end for a 0, else at the left
			local from = g.some:GetStatusBarTexture()
			g.enough:SetPoint("TOPLEFT", from, "TOPLEFT")
			g.enough:SetPoint("BOTTOMLEFT", from, "BOTTOMLEFT")
			g.enough:SetWidth(lane.spec.w + 1200)   -- as wide as `some`
			g.clip = CreateFrame("Frame", nil, g)
			g.clip:SetClipsChildren(true)
			-- starts left of both: never without a size, and never on the text
			g.clip:SetPoint("TOPLEFT", g, "TOPLEFT", -10, 0)
			g.clip:SetPoint("BOTTOMRIGHT", g.enough:GetStatusBarTexture(), "BOTTOMRIGHT")
			fs.oxGate = g
		end
		g.some:SetValue(zero and amount or 1)
		g.enough:SetMinMaxValues(least - 1, least)
		g.enough:SetValue(amount)
		fs:SetParent(g.clip)
		fs.oxGated = true
	end)
	if not ok then
		fs:SetParent(lane.frame)   -- shown, rather than lost
		A.LogError("combat text limit", err)
	end
end

-- opts: color, scale (of the lane's size), pop (crit burst), alpha, slow
-- opts.merge (key), opts.amount (a readable number) and opts.render(total, count):
-- a like line still young enough takes this hit into its sum instead
-- opts.gate (a hidden amount), opts.least, opts.zero: see gate()
local function add(lane, text, opts)
	if not lane or text == nil then return end
	opts = opts or {}
	if opts.merge and MERGE > 0 then
		local now = GetTime()
		for i = #lane.items, 1, -1 do
			local it = lane.items[i]
			if now - it.t0 > MERGE then break end   -- older ones only get older
			if it.merge == opts.merge then
				it.total, it.count = it.total + opts.amount, it.count + 1
				pcall(it.fs.SetText, it.fs, opts.render(it.total, it.count))
				return
			end
		end
	end
	local fs = table.remove(lane.pool)
	if not fs then
		fs = lane.frame:CreateFontString(nil, "OVERLAY")
		fs:SetShadowColor(0, 0, 0, 0.8)
		fs:SetShadowOffset(1, -1)
	end
	gate(lane, fs, opts.gate, opts.least, opts.zero)
	local size = math.floor((ct.size or 20) * (lane.spec.scale or 1) * (opts.scale or 1) + 0.5)
	fs:SetFont(A.FONT_TITLE, A.FS(size), "OUTLINE")
	fs:SetJustifyH(lane.spec.justify)
	if fs.SetTextScale then fs:SetTextScale(1) end
	-- secret strings can be shown, just not inspected
	if not pcall(fs.SetText, fs, text) then return end
	local c = opts.color or OUT
	if A.Style() == "bw" then
		-- Black'n'White: every color becomes its brightness, lifted so it reads on dark
		local l = 0.35 + 0.65 * (0.3 * c[1] + 0.59 * c[2] + 0.11 * c[3])
		fs:SetTextColor(l, l, l)
	else
		fs:SetTextColor(c[1], c[2], c[3])
	end
	fs:ClearAllPoints()
	fs:SetPoint(lane.point, lane.frame, lane.point, 0, 0)
	fs:SetAlpha(0)
	fs:Show()

	-- push the ones above so lines never overlap
	local below, belowH = 0, size
	for i = #lane.items, 1, -1 do
		local it = lane.items[i]
		local need = below + belowH * 0.95
		if it.y < need then
			it.push = it.push + (need - it.y)
			it.y = need
		end
		below, belowH = it.y, it.size
	end

	lane.items[#lane.items + 1] = {
		fs = fs, t0 = GetTime(), dur = lane.dur, y = 0, push = 0, size = size,
		pop = opts.pop, alpha = opts.alpha, slow = opts.slow,
		merge = opts.merge, total = opts.amount, count = 1,
	}
	-- too many at once: the oldest go first
	while #lane.items > MAX do
		local old = table.remove(lane.items, 1)
		old.fs:Hide()
		lane.pool[#lane.pool + 1] = old.fs
	end
	lane.tick = lane.tick or function() laneUpdate(lane) end   -- made once per lane
	lane.frame:SetScript("OnUpdate", lane.tick)
end

---------------------------------------------------------------------------
-- Formatting
---------------------------------------------------------------------------
local function number(n)
	local v = plain(n)
	if v then
		if v == 0 then return nil end
		return BreakUpLargeNumbers and BreakUpLargeNumbers(v) or tostring(v)
	end
	-- secret: let the client format it, or show it as it is
	if BreakUpLargeNumbers then
		local ok, s = pcall(BreakUpLargeNumbers, n)
		if ok then return s end
	end
	return n
end

local function withSign(sign, n)
	local s = number(n)
	if s == nil then return nil end
	local ok, out = pcall(function() return sign .. s end)
	return ok and out or s
end

local AVOIDED = {
	DODGE = "Dodge", PARRY = "Parry", MISS = "Miss", BLOCK = "Block", DEFLECT = "Deflect",
	EVADE = "Evade", IMMUNE = "Immune", RESIST = "Resist", ABSORB = "Absorb", REFLECT = "Reflect",
}
-- the same, as said of your target
local AVOIDED_T = {
	DODGE = "Dodged", PARRY = "Parried", MISS = "Missed", BLOCK = "Blocked", DEFLECT = "Deflected",
	EVADE = "Evaded", IMMUNE = "Immune", RESIST = "Resisted", ABSORB = "Absorbed", REFLECT = "Reflected",
}
-- partial mitigation riding on a hit
local PARTIAL = { ABSORB = "absorbed", BLOCK = "blocked", RESIST = "resisted" }

local function hitStyle(flag, opts)
	if flag == "CRITICAL" then
		opts.pop, opts.scale = 0.6, (opts.scale or 1) * CRIT_SCALE
	elseif flag == "CRUSHING" then
		opts.pop, opts.scale = 0.35, (opts.scale or 1) * 1.25
	elseif flag == "GLANCING" then
		opts.scale = (opts.scale or 1) * 0.85
	end
	return opts
end

local function partial(text, flag, amount, sign)
	local p = PARTIAL[flag]
	if not p or text == nil then return text end
	-- a hidden amount may be 0 (all of it soaked up): the client leaves the number out then
	if plain(amount) == nil and C_StringUtil and C_StringUtil.TruncateWhenZero and C_StringUtil.WrapString then
		local ok, out = pcall(function()
			return C_StringUtil.WrapString(C_StringUtil.TruncateWhenZero(amount), sign, " ") .. "|cffc8b48c(" .. p .. ")|r"
		end)
		if ok then return out end
	end
	local ok, out = pcall(function() return text .. " |cffc8b48c(" .. p .. ")|r" end)
	return ok and out or text
end

---------------------------------------------------------------------------
-- Icons: UNIT_COMBAT doesn't say what hit, so they're worked out.
--   Outgoing: the harmful spell you cast just before (strikes within 0.25s, or 1s
--   when the log says it was one,
--   spells with a flight within 2.5s, Auto Shot / Shoot 1.5s); a white hit
--   gets the generic melee icon.
--   Incoming: heals and power gains from your own cast just before; damage by
--   its school (fire, frost, physical...).
---------------------------------------------------------------------------
local SCHOOL_ICON = {
	[1]  = "Interface\\Icons\\Ability_MeleeDamage",
	[2]  = "Interface\\Icons\\Spell_Holy_HolyBolt",
	[4]  = "Interface\\Icons\\Spell_Fire_FlameBolt",
	[8]  = "Interface\\Icons\\Spell_Nature_Lightning",
	[16] = "Interface\\Icons\\Spell_Frost_FrostBolt02",
	[32] = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
	[64] = "Interface\\Icons\\Spell_Nature_StarFall",
}
local HEAL_ICON = "Interface\\Icons\\Spell_Holy_Heal"
local RANGED = { ["Auto Shot"] = true, ["Shoot"] = true }

local harmful, helpful = {}, {}   -- recent own casts: { icon, t, ranged }

-- harmful spells that never make a number of their own
local NO_DAMAGE = {}
for _, n in ipairs({
	"Hunter's Mark", "Sunder Armor", "Demoralizing Shout", "Demoralizing Roar", "Taunt", "Growl",
	"Challenging Shout", "Challenging Roar", "Intimidating Shout", "Disarm", "Faerie Fire",
	"Faerie Fire (Feral)", "Curse of Weakness", "Curse of Recklessness", "Curse of the Elements",
	"Curse of Shadow", "Curse of Tongues", "Curse of Exhaustion", "Curse of Agony", "Corruption",
	"Fear", "Howl of Terror", "Polymorph", "Sap", "Blind", "Expose Armor", "Distract",
	"Hammer of Justice", "Scorpid Sting", "Viper Sting", "Serpent Sting",
	"Shadow Word: Pain", "Psychic Scream", "Mind Soothe", "Hibernate", "Entangling Roots",
	"Insect Swarm", "Rend", "Deep Wounds", "Garrote", "Rupture", "Death Mark",
	"Scare Beast", "Freezing Trap", "Immolation Trap",
}) do NO_DAMAGE[n] = true end
-- (dots are here too: their ticks come later, so the cast itself is no hit)

-- Damage over time: ticks come on a fixed beat after the cast, so a hit that lands
-- on the beat of one of yours gets its icon. { seconds between ticks, how long,
-- physical (bleeds) }. Recasting restarts the beat.
local DOTS = {
	["Rend"] = { 3, 21, true }, ["Garrote"] = { 3, 18, true }, ["Rupture"] = { 2, 16, true },
	["Death Mark"] = { 6, 6, true },   -- one hit, as it ends
	["Rake"] = { 3, 9, true }, ["Rip"] = { 2, 12, true }, ["Pounce"] = { 3, 18, true },
	["Corruption"] = { 3, 18 }, ["Curse of Agony"] = { 2, 24 }, ["Immolate"] = { 3, 15 },
	["Siphon Life"] = { 3, 30 }, ["Shadow Word: Pain"] = { 3, 18 }, ["Devouring Plague"] = { 3, 24 },
	["Holy Fire"] = { 2, 10 }, ["Serpent Sting"] = { 3, 15 }, ["Moonfire"] = { 3, 12 },
	["Insect Swarm"] = { 2, 12 }, ["Flame Shock"] = { 3, 12 }, ["Fireball"] = { 2, 8 },
	["Pyroblast"] = { 3, 12 }, ["Immolation Trap"] = { 3, 15 }, ["Consecration"] = { 1, 8 },
}
-- channels that don't tick once a second
local CHANNEL_EVERY = { ["Hellfire"] = 1, ["Rain of Fire"] = 2 }
-- these hit whoever stands there, not just your target
local AREA = { ["Consecration"] = true, ["Immolation Trap"] = true, ["Blizzard"] = true, ["Hurricane"] = true,
	["Rain of Fire"] = true, ["Hellfire"] = true, ["Volley"] = true }
local dots = {}   -- list of { name, guid, t0, alt, last, icon, every, physical, school, channel, hit }
local DOT_SLACK = 0.35
local SCHOOL_WORD = { physical = 1, holy = 2, fire = 4, nature = 8, frost = 16, shadow = 32, arcane = 64 }

local function plainGUID(unit)
	local g = UnitGUID(unit)
	if g and issecretvalue and issecretvalue(g) then return nil end
	return g
end

-- What the spell's own text says: its school, and how long it goes on ("... over 18 sec").
-- That finds the DoTs missing from the list above, and talents that make one last longer.
local function spellFacts(spellID)
	local ok, text = pcall(C_Spell.GetSpellDescription, spellID)
	text = ok and plain(text)
	if type(text) ~= "string" then return end
	local school
	for word in text:gmatch("(%a+) damage") do
		school = SCHOOL_WORD[word:lower()]
		if school then break end
	end
	return school, tonumber(text:match("damage.- over (%d+%.?%d*) sec"))
end

-- One entry for each enemy it is on. Whether a recast restarts the beat or keeps it isn't
-- known, so both are tried (alt).
local function startDot(d)
	local now = GetTime()
	for i = #dots, 1, -1 do
		local o = dots[i]
		if o.name == d.name and o.guid == d.guid then
			if now <= o.last and not d.channel then d.alt, d.hit = o.t0, o.hit end
			table.remove(dots, i)
		elseif now > o.last + 13 then
			table.remove(dots, i)
		end
	end
	d.t0 = now
	dots[#dots + 1] = d
end

-- The icon of a DoT or channel of yours that a hit belongs to, if any; of several, the one
-- closest to its beat. at: when the hit came (it may be looked up later). guid: who was hit.
-- sure: the log says it is a tick of yours, so one off the beat, past its time, or cast
-- while you had another target counts too, just after the better fits.
local function dotTick(physical, at, school, guid, sure, channelOnly)
	at = at or GetTime()
	local best, gap, fits = nil, nil, 0
	for _, d in ipairs(dots) do
		local ok = (not channelOnly or d.channel) and at >= d.t0 - 0.1 and at <= d.last + (sure and not d.channel and 12 or 0)
		if school and d.school then ok = ok and d.school == school
		elseif school or not sure then ok = ok and d.physical == physical end
		local other = d.guid and guid and d.guid ~= guid
		if ok and (sure or not other) then
			local off
			for _, t0 in ipairs({ d.t0, d.alt }) do
				local since = at - t0
				local o = since % d.every
				o = math.min(o, d.every - o)
				if since < d.every - DOT_SLACK then o = o + 1.5 end   -- too early for a first tick
				if not off or o < off then off = o end
			end
			if other then off = off + 5 end
			if at > d.last then off = off + 3 end
			-- ticked just now, and not on several at once
			if d.hit and at - d.hit > 0.15 and at - d.hit < d.every * 0.5 then off = off + 2 end
			if sure or off < DOT_SLACK then
				fits = fits + 1
				if not gap or off < gap then best, gap = d, off end
			end
		end
	end
	if not best then return end
	best.hit = at
	if sure and fits == 1 and not best.channel then best.t0, best.alt = at, nil end   -- no doubt: that's its beat
	return best.icon
end

-- Next-swing strikes: on this client they report a hidden zero placeholder and
-- then the real hit, in the same frame (MSBT found the same). Seen here so the
-- placeholder can be dropped.
local QUEUED = { ["Heroic Strike"] = true, ["Cleave"] = true, ["Raptor Strike"] = true, ["Maul"] = true }
local queuedAt = 0

local function remember(spellID)
	spellID = plain(spellID)
	if not spellID or not C_Spell then return end
	local icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)
	if not plain(icon) then return end
	local name = C_Spell.GetSpellName and plain(C_Spell.GetSpellName(spellID))
	local isHarm
	if C_Spell.IsSpellHarmful then
		local ok, h = pcall(C_Spell.IsSpellHarmful, spellID)
		isHarm = ok and plain(h)
	end
	if name and QUEUED[name] then queuedAt = GetTime() end
	for _, d in ipairs(dots) do   -- a channel: its hits are found by startChannel's entry
		if d.channel and d.name == name and GetTime() - d.t0 < 0.5 then return end
	end
	local dot = name and DOTS[name]
	local school, lasts = spellFacts(spellID)
	if name and (dot or (isHarm and lasts)) then
		local physical
		if dot then physical = dot[3] == true else physical = school == nil or school == 1 end
		startDot({ name = name, last = GetTime() + math.max(dot and dot[2] or 0, lasts or 0) + DOT_SLACK, icon = icon,
			every = dot and dot[1] or 3, physical = physical, school = physical and 1 or school,
			guid = not AREA[name] and plainGUID("target") or nil })
		-- the ones with a hit of their own on cast (Immolate, Moonfire...) still queue for it
		if NO_DAMAGE[name] then return end
	end
	if isHarm and name and NO_DAMAGE[name] then return end   -- marks, curses, shouts: never the hit
	local helps
	if not isHarm and C_Spell.IsSpellHelpful then
		local ok, h = pcall(C_Spell.IsSpellHelpful, spellID)
		helps = ok and plain(h)
	end
	local q = (isHarm or (name and RANGED[name])) and harmful or helpful
	q[#q + 1] = { icon = icon, t = GetTime(), ranged = name and RANGED[name], helps = helps }
	while #q > 6 do table.remove(q, 1) end
end

-- Mind Flay, Arcane Missiles, Blizzard...: every hit while it lasts is looked up like a tick.
local function startChannel(spellID)
	spellID = plain(spellID)
	if not spellID or not C_Spell then return end
	local icon, name = plain(C_Spell.GetSpellTexture(spellID)), plain(C_Spell.GetSpellName(spellID))
	if not icon or not name then return end
	local ok, harm = pcall(C_Spell.IsSpellHarmful, spellID)
	if not (AREA[name] or (ok and plain(harm))) then return end
	local school = spellFacts(spellID)
	startDot({ name = name, last = GetTime() + 15, icon = icon, every = CHANNEL_EVERY[name] or 1,
		physical = school == 1, school = school, channel = true, guid = not AREA[name] and plainGUID("target") or nil })
	-- the cast itself may have come first: it is no hit of its own
	for _, q in ipairs({ harmful, helpful }) do
		for i = #q, 1, -1 do
			if q[i].icon == icon and GetTime() - q[i].t < 0.5 then table.remove(q, i) end
		end
	end
end
local function stopChannel()
	for _, d in ipairs(dots) do
		if d.channel then d.last = math.min(d.last, GetTime() + 1) end   -- the last missile is still flying
	end
end

-- The oldest fitting cast, used up. at: when the hit came (it may be looked up later).
local function take(q, physical, at)
	local now = GetTime()
	at = at or now
	for i = 1, #q do
		local c = q[i]
		local win = c.ranged and 1.5 or (physical and 0.25 or 2.5)
		if at - c.t <= win then
			table.remove(q, i)
			return c.icon
		end
	end
	-- forget stale ones
	for i = #q, 1, -1 do if now - q[i].t > 3 then table.remove(q, i) end end
end

-- The log says a strike of yours hit: the cast nearest to it, with time for lag. Not used
-- up, one strike can hit several. Casts the client calls neither harmful nor helpful count too.
local function strike(at)
	local best, gap
	for _, q in ipairs({ harmful, helpful }) do
		for _, c in ipairs(q) do
			local d = math.abs(at - c.t)
			if not c.ranged and not c.helps and d <= 1 and (not gap or d < gap) then best, gap = c.icon, d end
		end
		if best then return best end
	end
end

-- Their strikes are all physical: a fire or nature hit is a poison or a weapon's proc,
-- never the cast before it.
local ALL_PHYSICAL = ({ ROGUE = true, WARRIOR = true })[select(2, UnitClass("player"))]

-- A spell of yours hit, says the log: the cast before it, the channel, or, for what hits
-- several at once, the cast that just hit someone else.
local lastSpell, lastSpellAt
local function spellHit(at, school, guid)
	at = at or GetTime()
	local icon = take(harmful, false, at)
	if icon then lastSpell, lastSpellAt = icon, at return icon end
	icon = dotTick(false, at, school, guid, true, true)
	if icon then return icon end
	if lastSpell and math.abs(at - lastSpellAt) <= 0.6 then return lastSpell end
	return strike(at)
end

-- ticks that no cast of yours starts: Ignite, Deep Wounds
local PROC_TICK = ({ MAGE = { 4, 12846 }, WARRIOR = { 1, 12834 } })[select(2, UnitClass("player"))]
local function spellIcon(id)
	local ok, ic = pcall(C_Spell.GetSpellTexture, id)
	return ok and plain(ic) or nil
end

local function schoolIcon(mask)
	mask = plain(mask)
	if type(mask) ~= "number" then return nil end
	for i = 0, 6 do
		local b = 2 ^ i
		if mask % (b * 2) >= b then return SCHOOL_ICON[b] end
	end
end

local function withIcon(text, icon, after)
	if not icon or text == nil then return text end
	local tag = "|T" .. tostring(icon) .. ":0:0:0:0:64:64:5:59:5:59|t"
	local ok, out = pcall(function() return after and (text .. " " .. tag) or (tag .. " " .. text) end)
	return ok and out or text
end

-- Merging: only plain hits (no crit, resist, block...) whose amount can be read;
-- this client hides some numbers, and a hidden one can't be added up.
local function mergeable(flag, amount)
	if MERGE <= 0 or (flag ~= nil and flag ~= "") then return nil end
	local v = plain(amount)
	if type(v) == "number" and v > 0 then return v end
end

-- Damage under the smallest you want to see (settings; 0: all). Each hit by itself, before
-- merging. A miss (0) stays. An amount the client hides is left to gate().
local function tooSmall(action, amount, least, opts)
	least = least or 0
	if action ~= "WOUND" or amount == nil or least <= 0 then return false end
	local v = plain(amount)
	if v == nil then opts.gate, opts.least, opts.zero = amount, least, true end
	return type(v) == "number" and v > 0 and v < least
end

local function mergedText(sign, total, count)
	local n = BreakUpLargeNumbers and BreakUpLargeNumbers(total) or tostring(total)
	return (sign or "") .. n .. " |cffc8b48cx" .. count .. "|r"
end

---------------------------------------------------------------------------
-- UNIT_COMBAT
---------------------------------------------------------------------------
local function incoming(unit, action, flag, amount, school)
	local lane = lanes.incoming
	if not lane then return end
	local pet = unit == "pet"
	if pet and not ct.pet then return end
	action, flag = plain(action), plain(flag)
	local base = pet and { scale = 0.72, alpha = 0.8 } or {}
	local text, opts, icon

	if action == "WOUND" then
		text = withSign("-", amount)
		if text == nil then
			-- a hit fully soaked up: say how
			-- (no reason given: a miss, as in Blizzard's own text)
			text, opts = AVOIDED[flag or "MISS"] or AVOIDED.MISS, base
			opts.color = AVOID
		else
			opts = hitStyle(flag, base)
			-- crits keep their school color (just bigger); crushing blows go amber
			opts.color = flag == "CRUSHING" and CRIT or schoolColor(school, SCHOOL[1])
			text = partial(text, flag, amount, "-")
			icon = schoolIcon(school) or SCHOOL_ICON[1]
		end
	elseif action == "HEAL" then
		if not ct.heals then return end
		local least, v = ct.minHeal or 0, plain(amount)
		if v and v < least then return end
		text = withSign("+", amount)
		opts = hitStyle(flag, base)
		if v == nil and least > 0 then opts.gate, opts.least = amount, least end
		opts.color = HEAL
		icon = (not pet and take(helpful, false)) or HEAL_ICON
	elseif action == "ENERGIZE" then
		if pet or not ct.power then return end
		text = withSign("+", amount)
		opts = base
		opts.scale, opts.color = 0.8, powerColor()
		icon = take(helpful, false)
	elseif action and AVOIDED[action] then
		text, opts = AVOIDED[action], base
		opts.color = AVOID
	elseif action == nil then
		-- the kind of event is hidden: show the number plainly
		text = number(amount)
		opts = base
		opts.color = DIM
	end
	if text == nil or tooSmall(action, amount, ct.minIn, opts) then return end
	if ct.iconsIn then text = withIcon(text, icon, false) end
	if pet then
		local ok, out = pcall(function() return "|cffc8b48cPet|r " .. text end)
		if ok then text = out end
		opts.color = { opts.color[1] * 0.85, opts.color[2] * 0.85, opts.color[3] * 0.85 }
	end
	local v = (action == "WOUND" or action == "HEAL" or action == "ENERGIZE") and mergeable(flag, amount)
	if v then
		local sign = action == "WOUND" and "-" or "+"
		opts.merge = (pet and "pet:" or "") .. action .. ":" .. tostring(plain(school)) .. ":" .. tostring(icon)
		opts.amount = v
		opts.render = function(total, count)
			local t = mergedText(sign, total, count)
			if ct.iconsIn then t = withIcon(t, icon, false) end
			if pet then t = "|cffc8b48cPet|r " .. t end
			return t
		end
	end
	add(lane, text, opts)
end

-- Without the log every hit on your target arrives here, whoever made it. One is taken as
-- yours if it matched one of your casts, or is physical while you auto-attack (or your pet
-- is on your target) and a swing was due: ~80% of its time has passed since the last one.
local swung = {}   -- "main", "off", "pet" -> when that weapon's last hit was counted
local function due(hand, speed)
	speed = plain(speed)
	if type(speed) ~= "number" or speed <= 0 then return false end
	local now = GetTime()
	if now - (swung[hand] or 0) < speed * 0.8 then return false end
	swung[hand] = now
	return true
end
local function attacking()
	local ok, on = pcall(IsCurrentSpell, 6603)
	return ok and plain(on) and true or false
end
local function ownHit(physical, icon)
	if icon then return true end
	if not physical then return false end
	if attacking() then
		local ok, main, off = pcall(UnitAttackSpeed, "player")
		if due("main", ok and plain(main) or 2) or (ok and due("off", off)) then return true end
	end
	local okP, same = pcall(UnitIsUnit, "pettarget", "target")
	if okP and plain(same) and UnitAffectingCombat("pet") then
		local ok, speed = pcall(UnitAttackSpeed, "pet")
		return due("pet", ok and plain(speed) or 2)
	end
	return false
end

-- Damage shields, by school: they have no cast to take an icon from.
-- spell (for the client's own icon), and the icon file should it not know it
local SHIELDS = {
	[2] = { 7294, "Interface\\Icons\\Spell_Holy_AuraOfLight" },   -- Retribution Aura
	[4] = { 2947, "Interface\\Icons\\Spell_Fire_FireArmor" },     -- Fire Shield
	[8] = { 467, "Interface\\Icons\\Spell_Nature_Thorns" },       -- Thorns
}
local function shieldIcon(school)
	local s = school and SHIELDS[school]
	if not s then return end
	local ok, ic = pcall(function() return C_Spell.GetSpellTexture(s[1]) end)
	return ok and plain(ic) or s[2]
end

-- A nature hit of a rogue's: the poison on their weapons (Cooldowns.lua knows it). With two
-- kinds on, ticks are Deadly's and direct hits the other's. nil: no such poison is on.
local DEADLY, NO_HIT = 2, { [4] = true, [5] = true }   -- places in A.WEAPON_FAMILIES; Crippling, Mind-numbing
local function poisonIcon(tick)
	if not A.WeaponCoatings then return end
	local ok, on = pcall(A.WeaponCoatings)
	if not ok then return end
	local best, sure
	for _, slot in ipairs({ 16, 17 }) do
		local id = on[slot] and on[slot].id
		for i = 1, id and A.POISON_FAMILIES or 0 do
			for _, item in ipairs(A.WEAPON_FAMILIES[i]) do
				if item == id and not NO_HIT[i] then
					local fits = (i == DEADLY) == tick
					if not best or fits and not sure then best, sure = id, fits end
				end
			end
		end
	end
	if not best then return end
	local okI, icon = pcall(C_Item.GetItemIconByID, best)
	return okI and plain(icon) or nil
end

-- The icon a log line points to: its spell link when readable, else by kind.
local function lineIcon(line, physical, school, at, guid)
	if line.spell and C_Spell and C_Spell.GetSpellTexture then
		local ok, ic = pcall(C_Spell.GetSpellTexture, line.spell)
		if ok and plain(ic) then return ic end
	end
	local k = line.kind
	if k == "shield" then return shieldIcon(school) end
	if k == "melee" then return SCHOOL_ICON[1] end              -- a white hit, never a cast
	if ALL_PHYSICAL and not physical then
		return school == 8 and (k == "direct" or k == "tick") and poisonIcon(k == "tick") or nil
	end
	if k == "tick" then
		return dotTick(physical, at, school, guid, true)
			or (PROC_TICK and PROC_TICK[1] == school and spellIcon(PROC_TICK[2])) or nil
	end
	if k == "direct" and physical then return strike(at or GetTime()) end
	if k == "direct" then return spellHit(at, school, guid) end
	if k == "ranged" then return take(harmful, physical, at) or (not physical and spellIcon(5019)) or nil end   -- 5019: a wand's Shoot
end

-- line: the log line of yours that came with this hit (nil: none came).
-- plate: a hit on an enemy other than your target.
-- at: when the hit came.
-- over: the nameplate of the enemy hit, if it has one. guid: that enemy, if it can be read.
local function outgoing(action, flag, amount, school, line, plate, at, over, guid)
	if not lanes.outgoing then return end
	local logged = A.CombatLog and A.CombatLog.Active()
	-- with the log running, a hit without a line of yours is someone else's
	local own = logged and line ~= nil or nil
	if plate and not own then return end
	action, flag = plain(action), plain(flag)
	local text, opts
	-- what the target avoided
	local function avoided(why)
		local mine = own
		if not logged then
			local s = plain(school)
			local physical = s == nil or s == 1
			mine = ownHit(physical, take(harmful, physical, at))
		end
		if not mine then return end   -- someone else's
		text, opts = AVOIDED_T[why], { color = AVOID, scale = plate and 0.68 or 0.85 }
	end
	if own and line.class == "miss" and (action == nil or action == "WOUND") then
		-- the log says miss, whatever the (hidden) amount
		avoided(flag and AVOIDED_T[flag] and flag or "MISS")
	elseif action == "WOUND" then
		text = number(amount)
		if text == nil then
			-- nothing got through: how, if told; without a reason it's a miss
			avoided(flag and AVOIDED_T[flag] and flag or "MISS")
		else
			opts = hitStyle(flag, {})
			local s = plain(school)
			opts.color = (s == nil or s == 1) and (opts.pop and CRIT or OUT) or schoolColor(s, OUT)
			text = partial(text, flag, amount, "")
			local physical = s == nil or s == 1
			local icon
			if own then
				icon = lineIcon(line, physical, s, at, guid)
			elseif logged then
				return   -- someone else's
			else
				-- no log: a tick of one of your DoTs first, then the cast it most likely came from
				icon = dotTick(physical, at, s, guid) or not (ALL_PHYSICAL and not physical) and take(harmful, physical, at) or nil
				if not icon and ALL_PHYSICAL and s == 8 and attacking() then icon = poisonIcon(false) end
				if not ownHit(physical, icon) then return end   -- someone else's, most likely
			end
			if plate then opts.scale = (opts.scale or 1) * 0.8 end
			local shownIcon
			if ct.iconsOut and (own or not logged) then
				-- a spell, strike or tick that wasn't found gets none, rather than pass for a
				-- white hit or for the spell on its school's icon (Shadow Bolt for all shadow)
				local unknown = not physical or (own and (line.kind == "direct" or line.kind == "tick"))
				if not icon and physical and not unknown then
					icon = SCHOOL_ICON[1]   -- white hit: the generic melee swing
				end
				shownIcon = icon
				text = withIcon(text, shownIcon, true)
			end
			-- DoT ticks, multi-hits and cleaves on the same spell come in bursts
			local v = mergeable(flag, amount)
			if v then
				opts.merge = "out:" .. tostring(s) .. ":" .. tostring(shownIcon) .. ":"
					.. (plate and "plate" or "")
				opts.amount = v
				opts.render = function(total, count) return withIcon(mergedText(nil, total, count), shownIcon, true) end
			end
		end
	elseif action and AVOIDED_T[action] then
		avoided(action)
	elseif action == nil then
		if not own then return end   -- no telling whose
		text, opts = number(amount), { color = DIM }
	end
	-- a hidden kind of event with a line of yours that is no miss: damage
	if text and not tooSmall(action or "WOUND", amount, ct.minOut, opts) then
		-- no nameplate to go to: beside you, rather than nowhere
		local onPlate = over and ct.outWhere ~= "side"
		if onPlate then add(plateLane(over), text, opts) end
		if not onPlate or ct.outWhere == "both" then add(lanes.outgoing, text, opts) end
	end
end

---------------------------------------------------------------------------
-- Notices
---------------------------------------------------------------------------
local function notice(text, color, scale)
	if lanes.notices then add(lanes.notices, text, { color = color or CRIT, scale = scale, pop = 0.3, slow = 0.6 }) end
end

local function pct(cur, max)
	local ok, v = pcall(function() return cur / max end)
	if ok and plain(v) then return v end
end

-- Fraction 0..1, or nil when the client hides the number. UnitHealthPercent /
-- UnitPowerPercent are tried when the raw values are secret.
local function frac(cur, max, pctFn, ...)
	local p = pct(cur, max)
	if p then return p end
	if pctFn then
		local ok, v = pcall(pctFn, ...)
		v = ok and plain(v)
		if v then return v > 1 and v / 100 or v end
	end
end

-- Still hidden: a fixed warning whose opacity a curve works out from the hidden
-- percent, so the number is never read (where the client has curves).
local warnings = {}
local function curveWarning(key, text, color, below, pctFn, ...)
	if not (pctFn and C_CurveUtil and C_CurveUtil.CreateCurve and lanes.notices) then return end
	local w = warnings[key]
	if w == false then return end
	if not w then
		local ok, curve = pcall(function()
			local c = C_CurveUtil.CreateCurve()
			if Enum.LuaCurveType and c.SetType then c:SetType(Enum.LuaCurveType.Step) end
			c:AddPoint(0, 1); c:AddPoint(below, 0); c:AddPoint(1, 0)
			return c
		end)
		if not ok then warnings[key] = false return end
		local fs = lanes.notices.frame:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_TITLE, A.FS(ct.size or 20), "OUTLINE")
		fs:SetTextColor(color[1], color[2], color[3])
		fs:SetText(text)
		fs:SetPoint("BOTTOM", lanes.notices.frame, "BOTTOM", 0, key == "health" and 0 or -(ct.size or 20) - 4)
		fs:SetAlpha(0)
		w = { fs = fs, curve = curve }
		warnings[key] = w
	end
	-- UnitHealthPercent(unit, usePredicted, curve); UnitPowerPercent(unit, powerType, usePredicted, curve)
	local ok, a
	if key == "mana" then ok, a = pcall(pctFn, "player", 0, false, w.curve)
	else ok, a = pcall(pctFn, "player", false, w.curve) end
	if not ok or a == nil then w.fs:SetAlpha(0) return end
	-- a readable number that isn't the curve's 0 or 1 means the curve wasn't applied: don't trust it
	local plainA = plain(a)
	if plainA ~= nil and plainA ~= 0 and plainA ~= 1 then w.fs:SetAlpha(0) return end
	pcall(w.fs.SetAlpha, w.fs, a)
end
local function hideWarnings()
	for _, w in pairs(warnings) do if w then w.fs:SetAlpha(0) end end
end

local LOW_HP_COLOR, LOW_MANA_COLOR = { 1, 0.32, 0.26 }, { 0.52, 0.70, 1 }
local lowHealth, lowMana = false, false
local function checkHealth()
	if UnitIsDeadOrGhost("player") then hideWarnings() return end
	local p = frac(UnitHealth("player"), UnitHealthMax("player"), UnitHealthPercent, "player")
	if not p then
		if UnitAffectingCombat("player") then
			curveWarning("health", "Low Health", LOW_HP_COLOR, 0.35, UnitHealthPercent)
		end
		return
	end
	if not lowHealth and p < 0.35 then
		lowHealth = true
		notice("Low Health", LOW_HP_COLOR)
	elseif lowHealth and p > 0.5 then
		lowHealth = false
	end
end

local function checkMana()
	if UnitPowerType("player") ~= 0 then return end
	local p = frac(UnitPower("player", 0), UnitPowerMax("player", 0), UnitPowerPercent, "player", 0)
	if not p then
		if UnitAffectingCombat("player") then
			curveWarning("mana", "Low Mana", LOW_MANA_COLOR, 0.2, UnitPowerPercent)
		end
		return
	end
	if not lowMana and p < 0.2 then
		lowMana = true
		notice("Low Mana", LOW_MANA_COLOR)
	elseif lowMana and p > 0.4 then
		lowMana = false
	end
end

-- reactive strikes: usable only after something happens (a parry, a dodge,
-- the target below 20%); announced when they light up in combat
local REACTIVE = {
	"Riposte", "Overpower", "Revenge", "Execute", "Counterattack",
	"Mongoose Bite", "Hammer of Wrath",
}
local usable = {}

local function isUsable(name)
	local fn = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
	if not fn then return nil end
	local ok, u = pcall(fn, name)
	if not ok then return nil end
	return plain(u)
end

local function known(name)
	if C_Spell and C_Spell.GetSpellInfo then
		local ok, info = pcall(C_Spell.GetSpellInfo, name)
		return ok and info ~= nil
	end
	return GetSpellInfo and GetSpellInfo(name) ~= nil
end

local announced = {}
local ONCE_PER_TARGET = { Execute = true, ["Hammer of Wrath"] = true }
local function checkReactive()
	if not ct.reactive then return end
	for _, name in ipairs(REACTIVE) do
		if known(name) then
			local u = isUsable(name)
			if u ~= nil then
				if u and usable[name] == false and UnitAffectingCombat("player") then
					-- once per target and at most every 6 s: usable flips with every rage swing
					local now, guid = GetTime(), UnitGUID("target")
					if guid and issecretvalue and issecretvalue(guid) then guid = nil end
					local last, fire = announced[name], true
					if last then
						if ONCE_PER_TARGET[name] then
							-- target-health strikes: once per target (no GUID: every 20 s)
							fire = guid and last.guid ~= guid or (not guid and now - last.t > 20)
						else
							fire = now - last.t > 6
						end
					end
					if fire then
						announced[name] = { t = now, guid = guid }
						notice(name .. "!", CRIT, 0.9)
					end
				end
				usable[name] = u and true or false
			end
		end
	end
end

---------------------------------------------------------------------------
-- Blizzard's own text
---------------------------------------------------------------------------
local function cvarGet(name)
	local ok, v = pcall(GetCVar, name)
	return ok and v or nil
end

local function cvarSet(name, v)
	if InCombatLockdown() then return end
	pcall(SetCVar, name, v)
end

-- Everything Blizzard floats: the text over your character and the numbers
-- over what you hit. "Hide Blizzard's combat text" (default on) switches them
-- off; their old values are kept in A.db.ct.saved and put back when the
-- option, or the whole part, is switched off.
-- This client (like retail) keeps most of them under a "_v2" name; the old
-- name is tried when the new one doesn't exist.
local BLIZZ = {
	"enableFloatingCombatText",            -- over your character
	"floatingCombatTextCombatDamage",      -- your hits over enemies
	"floatingCombatTextCombatDamageAllAutos",
	"floatingCombatTextCombatHealing",     -- your heals over targets
	"floatingCombatTextCombatHealingAbsorbTarget",
	"floatingCombatTextPetMeleeDamage",
	"floatingCombatTextPetSpellDamage",
	"floatingCombatTextCombatLogPeriodicSpells",
}

local function realName(name)
	if cvarGet(name .. "_v2") ~= nil then return name .. "_v2" end
	if cvarGet(name) ~= nil then return name end
end

local pending   -- a change asked for in combat, applied when it ends

local function hideBlizzard(hide)
	local db = A.db.ct
	if InCombatLockdown() then pending = hide return end
	pending = nil
	-- a test version switched some on while in a group
	for name, v in pairs(db.forced or {}) do cvarSet(name, v) end
	db.forced, db.groupNumbers = nil, nil
	if hide then
		db.saved = db.saved or {}
		for _, base in ipairs(BLIZZ) do
			local name = realName(base)
			local cur = name and cvarGet(name)
			if cur and cur ~= "0" then
				db.saved[name] = cur
				cvarSet(name, "0")
				if cvarGet(name) ~= "0" then
					A.Print("couldn't switch off Blizzard's " .. name .. " (the game refused)")
				end
			end
		end
	elseif db.saved then
		for name, v in pairs(db.saved) do cvarSet(name, v) end
		db.saved = nil
	end
	-- the first version kept only this one
	if db.savedFCT then
		if hide then
			db.saved["enableFloatingCombatText"] = db.saved["enableFloatingCombatText"] or db.savedFCT
		else
			cvarSet("enableFloatingCombatText", db.savedFCT)
		end
		db.savedFCT = nil
	end
end

-- settings window
function A.CTHideBlizzard(v)
	A.db.ct.hideBlizzard = v
	hideBlizzard(v)
end

---------------------------------------------------------------------------
-- Experience: every kind (kills, quests, new places), read off what you have
---------------------------------------------------------------------------
local function gained(amount)
	add(lanes.incoming, withSign("+", amount) .. " XP", {
		color = XP, scale = 0.9, merge = "xp", amount = amount,
		render = function(total, count)
			return withSign("+", total) .. " XP |cffc8b48cx" .. count .. "|r"
		end,
	})
end

local xpWas, xpMax, xpWaiting
local function xpCheck(quiet)
	local cur, max = plain(UnitXP("player")), plain(UnitXPMax("player"))
	if not cur or not max or max <= 0 then return end
	local was, wasMax = xpWas, xpMax
	xpWas, xpMax = cur, max
	if quiet or not was or not ct.xp then return end
	-- a new level: the rest of the old one, and this one so far
	local gain = (cur < was or max ~= wasMax) and math.max(0, wasMax - was) + cur or cur - was
	if gain > 0 then gained(gain) end
end
-- a moment later: at a new level the numbers don't all change at once
local function xpChanged()
	if xpWaiting then return end
	xpWaiting = true
	C_Timer.After(0.1, function() xpWaiting = nil; xpCheck() end)
end

---------------------------------------------------------------------------
-- Preview (the settings' button)
---------------------------------------------------------------------------
function A.PreviewCombatText()
	if not next(lanes) then A.Print("combat text is off") return end
	-- as yours, also while the combat log is followed
	local swing, spell = { kind = "melee" }, { kind = "direct", spell = 116 }   -- Frostbolt
	local function mine(action, flag, amount, school, line)
		outgoing(action, flag, amount, school, line, nil, nil, plateOf("target"))
	end
	local steps = {
		{ 0.0, function() incoming("player", "WOUND", "", 312, 1) end },
		{ 0.15, function() mine("WOUND", "", 148, 1, swing) end },
		{ 0.3, function() incoming("player", "WOUND", "CRITICAL", 645, 4) end },
		{ 0.45, function() mine("WOUND", "CRITICAL", 402, 1, swing) end },
		{ 0.6, function() notice("Combat", CRIT) end },
		{ 0.7, function() incoming("player", "DODGE") end },
		{ 0.85, function() mine("WOUND", "", 96, 16, spell) end },
		{ 1.0, function() incoming("player", "HEAL", "", 420) end },
		{ 1.15, function() mine("PARRY", nil, nil, nil, swing) end },
		{ 1.4, function() incoming("player", "WOUND", "", 0, 1) end },
		{ 1.75, function() mine("WOUND", "", 0, 1, swing) end },
		{ 1.3, function() incoming("player", "WOUND", "RESIST", 88, 32) end },
		{ 1.45, function() incoming("pet", "WOUND", "", 57, 1) end },
		{ 1.6, function() incoming("player", "ENERGIZE", "", 25) end },
		{ 1.9, function() notice("Riposte!", CRIT, 0.9) end },
		{ 2.1, function() if ct.xp then gained(230) end end },
	}
	for _, s in ipairs(steps) do C_Timer.After(s[1], s[2]) end
end

---------------------------------------------------------------------------
-- Part
---------------------------------------------------------------------------
local defaults = {
	hideBlizzard = true,
	incoming = true, outgoing = true, notices = true,
	heals = true, power = true, xp = true, pet = true, reactive = true,
	size = 20,
	outWhere = "side",   -- your hits: "side" (right of you), "plate" (over the enemy's nameplate), "both"
	iconsIn = true, iconsOut = true,
	logFilter = true,   -- select OxUI's combat log filter at logout (CombatLog.lua)
}
A.CT_DEFAULTS = defaults   -- the import checks against these

local function setup()
	A.db.ct = A.db.ct or {}
	for k, v in pairs(defaults) do
		if A.db.ct[k] == nil then A.db.ct[k] = v end
	end
	ct = A.db.ct
end

local P = "Combat text"
-- the adjustment values, read again; lanes already made take them at once
local function applyTune()
	DUR, MAX = A.Tune("ct.dur") / 10, A.Tune("ct.max")
	CRIT_SCALE = A.Tune("ct.crit") / 100
	MERGE = A.Tune("ct.merge") / 10
	for _, key in ipairs({ "incoming", "outgoing" }) do
		LANES[key].h = A.Tune("ct.rise")
	end
	LANES.plate.h, PLATE_UP = A.Tune("ct.plateRise"), A.Tune("ct.plateUp")
	local function retime(lane)
		local spec = lane.spec
		lane.dur = spec.dur or DUR
		lane.speed = (spec.h - 20) / lane.dur
		lane.frame:SetSize(spec.w, spec.h)
	end
	for _, lane in pairs(lanes) do retime(lane) end
	for plate, lane in pairs(plateLanes) do retime(lane); placePlateLane(plate, lane) end
end
local function liveTune()
	applyTune()
	if next(lanes) then A.PreviewCombatText() end   -- see the change
end
local tenths = function(v) return format("%.1f s", v / 10) end
A.Tunable(P, "ct.dur",   "Time on screen", 17, 8, 40, 1, { fmt = tenths, live = liveTune })
A.Tunable(P, "ct.rise",  "Rise distance", 170, 60, 400, 10, { fmt = A.PX, live = liveTune })
A.Tunable(P, "ct.plateUp", "Height over nameplates", 46, 0, 120, 2, { fmt = A.PX, live = liveTune })
A.Tunable(P, "ct.plateRise", "Rise distance over nameplates", 90, 40, 300, 10, { fmt = A.PX, live = liveTune })
A.Tunable(P, "ct.max",   "Lines at once, per lane", 14, 4, 30, 1, { live = liveTune })
A.Tunable(P, "ct.crit",  "Crit size", 135, 100, 200, 5, { fmt = A.PCT, live = liveTune })
A.Tunable(P, "ct.merge", "Combine repeated hits within", 5, 0, 20, 1, { live = liveTune,
	fmt = function(v) return v == 0 and "off" or tenths(v) end })

A.Module("combattext", function()
	setup()
	applyTune()

	if ct.incoming then newLane("incoming") end
	if ct.outgoing then newLane("outgoing") end
	if ct.notices  then newLane("notices") end

	local ev = CreateFrame("Frame")
	if ct.incoming then
		pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player", "pet")
		ev:RegisterEvent("PLAYER_XP_UPDATE")
		ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	end
	local cev = CreateFrame("Frame")
	pcall(cev.RegisterUnitEvent, cev, "UNIT_SPELLCAST_SUCCEEDED", "player")
	pcall(cev.RegisterUnitEvent, cev, "UNIT_SPELLCAST_CHANNEL_START", "player")
	pcall(cev.RegisterUnitEvent, cev, "UNIT_SPELLCAST_CHANNEL_STOP", "player")
	cev:SetScript("OnEvent", function(_, event, _, _, spellID)
		if event == "UNIT_SPELLCAST_CHANNEL_START" then pcall(startChannel, spellID)
		elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then pcall(stopChannel)
		else pcall(remember, spellID) end   -- also spots next-swing strikes, icons or not
	end)
	local tev = CreateFrame("Frame")
	if ct.outgoing then
		A.CombatLog.Start()
		A.CombatLog.onKill = function()
			if ct.notices then notice("Killing Blow", CRIT, 0.9) end
		end
		-- a miss of yours in the log that no report came with
		A.CombatLog.onMiss = function(line)
			-- (a swing's report comes later than its line, and tells dodge from parry)
			C_Timer.After(line.kind == "meleeMiss" and 1.5 or 0.4, function()
				if line.claimed or not A.CombatLog.Active() then return end
				line.claimed = true
				outgoing("MISS", nil, nil, nil, line, false, nil, plateOf("target"))
			end)
		end
		tev:RegisterEvent("UNIT_COMBAT")
		-- A next-swing strike is reported twice: an empty placeholder, then the real hit
		-- (or the dodge).
		local function dropPlaceholder(list)
			for i, r in ipairs(list) do
				local s, n = plain(r[4]), plain(r[3])
				if not r.plate and plain(r[1]) == "WOUND" and (s == nil or s <= 1) and (n == nil or n == 0)
					and math.abs(r.at - queuedAt) < 0.5 then
					for j = i + 1, #list do
						local o = list[j]
						local os, a = plain(o[4]), plain(o[1])
						-- a hidden amount only passes for one with the real hit in its frame
						if not o.plate and o.at - r.at <= (n == 0 and 0.15 or 0)
							and (AVOIDED_T[a or ""] or (a == "WOUND" and (os == nil or os <= 1))) then
							table.remove(list, i)
							queuedAt = -10
							return
						end
					end
				end
			end
		end
		local function show(r, line)
			local what = plain(r[1])
			if line and not r.plate and line.hand ~= "pet" and AVOIDED_T[what or ""] and A.OnMyAvoided then A.OnMyAvoided(what, r.at) end
			outgoing(r[1], r[2], r[3], r[4], line, r.plate, r.at, r.over, r.guid)
		end
		A.CombatLog.sift = dropPlaceholder
		A.CombatLog.onHit = show
		-- without the log: a frame's reports together
		local batch = {}
		local function flush()
			local list = batch
			batch = {}
			dropPlaceholder(list)
			for _, r in ipairs(list) do show(r) end
		end
		pcall(tev.RegisterEvent, tev, "NAME_PLATE_UNIT_ADDED")
		local SOFT = { softinteract = true, softenemy = true }
		local lastPlate = -1
		tev:SetScript("OnEvent", function(_, event, unit, action, flag, amount, school)
			if event == "NAME_PLATE_UNIT_ADDED" then clearPlateLane(plateOf(unit)) return end
			if type(unit) ~= "string" then return end
			local logged = A.CombatLog.Active()
			local now, guid = GetTime(), plainGUID(unit)
			local isPlate = unit:find("^nameplate")
			if isPlate then lastPlate = now end
			local plate, key
			if unit == "target" then
				plate, key = false, A.CombatLog.TargetKey()
			elseif not logged then
				return
			elseif not UnitExists("target") and A.CombatLog.LostKey() and (isPlate or SOFT[unit]) then
				-- a killing swing lands when the target is dead and gone: its nameplate, or
				-- the corpse you could loot, has the report then
				if SOFT[unit] and lastPlate == now then return end   -- the same hit again
				local lost = A.CombatLog.LostKey()
				local okD, dead = pcall(UnitIsDead, unit)
				key = guid or (okD and plain(dead) and lost) or nil
				plate = key ~= lost
			elseif isPlate then
				-- the target's own report covers it (unknown: skip, no doubles)
				local ok, same = pcall(UnitIsUnit, unit, "target")
				if not ok or plain(same) ~= false then return end
				local okE, enemy = pcall(UnitCanAttack, "player", unit)
				if not okE or plain(enemy) ~= true then return end
				plate, key = true, guid
			else
				return
			end
			local hit = { action, flag, amount, school, at = now, plate = plate, guid = guid, key = key,
				over = ct.outWhere ~= "side" and plateOf(unit) or nil }   -- now: a kill takes the plate away
			if not logged then
				if #batch == 0 then C_Timer.After(0, flush) end
				batch[#batch + 1] = hit
				return
			end
			local a, n, s = plain(action), plain(amount), plain(school)
			if a == "WOUND" then hit.class = n == nil and "either" or n == 0 and "miss" or "damage"
			elseif a == nil then hit.class = "either"
			elseif AVOIDED_T[a] then hit.class = "miss"
			else return end
			if s ~= nil then hit.physical = s <= 1 end
			A.CombatLog.Hold(hit)
		end)
	end
	if ct.notices then
		ev:RegisterEvent("PLAYER_REGEN_DISABLED")
		ev:RegisterEvent("PLAYER_REGEN_ENABLED")
		ev:RegisterEvent("SPELL_UPDATE_USABLE")
		ev:RegisterEvent("PLAYER_TARGET_CHANGED")
		pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "player")
		pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_UPDATE", "player")
	end
	ev:RegisterEvent("PLAYER_LOGIN")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event, unit, ...)
		if event == "UNIT_COMBAT" then
			incoming(unit, ...)
		elseif event == "PLAYER_XP_UPDATE" then
			xpChanged()
		elseif event == "PLAYER_ENTERING_WORLD" then
			xpCheck(true)   -- where you start from
		elseif event == "PLAYER_REGEN_DISABLED" then
			notice("Combat", CRIT)
		elseif event == "PLAYER_REGEN_ENABLED" then
			if pending ~= nil then hideBlizzard(pending) end
			if ct.notices then notice("Out of Combat", DIM, 0.8) end
			hideWarnings()
		elseif event == "UNIT_HEALTH" then
			checkHealth()
		elseif event == "UNIT_POWER_UPDATE" then
			checkMana()
		elseif event == "SPELL_UPDATE_USABLE" or event == "PLAYER_TARGET_CHANGED" then
			checkReactive()
		elseif event == "PLAYER_LOGIN" then
			hideBlizzard(ct.hideBlizzard)
			checkReactive()
		end
	end)

	for key, lane in pairs(lanes) do
		A.RegisterMover({
			key = "ct_" .. key, label = "Combat text: " .. lane.spec.label,
			target = lane.frame, place = lane.place,
			onUnlock = function() lane.preview:Show() end,
			onLock = function() lane.preview:Hide() end,
		})
	end
end)

-- Part switched off: give Blizzard's text back.
local restore = CreateFrame("Frame")
restore:RegisterEvent("PLAYER_LOGIN")
restore:SetScript("OnEvent", function()
	local db = A.db and A.db.ct
	if not db or A.db.modules.combattext ~= false then return end
	if db.saved or db.savedFCT or db.forced then hideBlizzard(false) end
end)
