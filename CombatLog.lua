-- OxUI: the client's own combat log, as evidence for combat text.
--
-- This client hands addons no combat log payload, and the text of its log
-- lines is hidden. What still comes through is WHEN a line arrives and its
-- COLOUR. A combat log filter that only takes your (and your pet's) lines,
-- and paints each kind of event its own colour, turns that into:
--   a line of yours arrived  -> the hit that came with it was yours
--   its colour               -> what it was: melee, spell, tick, shot, miss...
--   a white line             -> your killing blow
-- Same protocol (filter and colours) as MikScrollingBattleText_Forever, so a
-- filter either addon made works for both.

local ADDON, A = ...
local L = {}
A.CombatLog = L

local NAMES = { ["OxUI combat"] = true, ["MSBT combat"] = true }
local FILTER_NAME = "OxUI combat"

local COLOURS, EVENTS, FILTER_EVENTS = {}, {}, {}
local function signature(group, r, g, b, events)
	COLOURS[group] = { r, g, b }
	for token in events:gmatch("%S+") do
		EVENTS[token] = group
		FILTER_EVENTS[token] = true
	end
end
signature("direct", 1, .8, .3, "SPELL_DAMAGE SPELL_BUILDING_DAMAGE SPELL_LEECH")
signature("directMiss", .6, .65, .8, "SPELL_MISSED")
signature("tick", .8, .6, 1, "SPELL_PERIODIC_DAMAGE SPELL_PERIODIC_LEECH")
signature("tickMiss", .65, .55, .8, "SPELL_PERIODIC_MISSED")
signature("melee", .9, .9, .9, "SWING_DAMAGE")
signature("meleeMiss", .6, .6, .6, "SWING_MISSED")
signature("ranged", .85, .7, .5, "RANGE_DAMAGE")
signature("rangedMiss", .65, .6, .5, "RANGE_MISSED")
signature("heal", .35, 1, .45, "SPELL_HEAL SPELL_BUILDING_HEAL")
signature("hot", .55, .88, .55, "SPELL_PERIODIC_HEAL")
signature("shield", 1, .6, .25, "DAMAGE_SHIELD")
signature("shieldMiss", .72, .58, .45, "DAMAGE_SHIELD_MISSED")
signature("interrupt", 1, .45, .1, "SPELL_INTERRUPT")
signature("purge", .3, .85, 1, "SPELL_DISPEL")
signature("cleanse", .4, .95, .8, "")
signature("steal", .6, .8, 1, "SPELL_STOLEN")
signature("dispelFailed", .55, .72, .82, "SPELL_DISPEL_FAILED")
signature("broke", 1, .35, .35, "SPELL_AURA_BROKEN SPELL_AURA_BROKEN_SPELL")
signature("extra", .15, .85, .85, "SPELL_EXTRA_ATTACKS")
signature("kill", 1, 1, 1, "PARTY_KILL")
for event in ("SPELL_MISSED SPELL_PERIODIC_MISSED SWING_MISSED RANGE_MISSED DAMAGE_SHIELD_MISSED"):gmatch("%S+") do
	for cause in ("ABSORB BLOCK DEFLECT DODGE EVADE IMMUNE MISS PARRY REFLECT RESIST"):gmatch("%S+") do
		EVENTS[event .. "_" .. cause] = EVENTS[event]
	end
end
for token, id in pairs({ SPELL_STOLEN = "steal", SPELL_AURA_BROKEN = "broke", SPELL_AURA_BROKEN_SPELL = "broke" }) do
	EVENTS[token .. "_BUFF"], EVENTS[token .. "_DEBUFF"] = id, id
end
EVENTS.SPELL_DISPEL_BUFF, EVENTS.SPELL_DISPEL_DEBUFF = "purge", "cleanse"

-- what a kind of line pairs with
local CLASS = {
	direct = "damage", tick = "damage", melee = "damage", ranged = "damage", shield = "damage",
	directMiss = "miss", tickMiss = "miss", meleeMiss = "miss", rangedMiss = "miss", shieldMiss = "miss",
	heal = "heal", hot = "heal", kill = "kill",
}

local function secret(v) return issecretvalue and issecretvalue(v) end
local function num(v) if type(v) == "number" and not secret(v) then return v end end

function L.Kind(r, g, b)
	r, g, b = num(r), num(g), num(b)
	if not (r and g and b) then return end
	local best, dist
	for group, rgb in pairs(COLOURS) do
		local dr, dg, db = math.abs(r - rgb[1]), math.abs(g - rgb[2]), math.abs(b - rgb[3])
		if dr < 0.015 and dg < 0.015 and db < 0.015 then
			local d = dr * dr + dg * dg + db * db
			if not dist or d < dist then best, dist = group, d elseif d == dist then best = nil end
		end
	end
	return best
end

---------------------------------------------------------------------------
-- The filter: is the selected one ours (or MSBT's), set up as needed?
---------------------------------------------------------------------------
local function saved()
	local s = _G.Blizzard_CombatLog_Filters
	if type(s) == "table" and not secret(s) then return s end
end

local function close(c, rgb)
	return type(c) == "table" and type(c.r) == "number"
		and math.abs(c.r - rgb[1]) < 0.001 and math.abs(c.g - rgb[2]) < 0.001 and math.abs(c.b - rgb[3]) < 0.001
end

local function state()
	local s = saved()
	if not s then return "no combat log settings yet" end
	local mine, pet = COMBATLOG_FILTER_MINE, COMBATLOG_FILTER_MY_PET
	if not mine or not pet then return "combat log not loaded" end
	local ok, res = pcall(function()
		local rec = s.filters and s.filters[s.currentFilter]
		if type(rec) ~= "table" or not NAMES[rec.name] then return "another filter selected" end
		local st = rec.settings
		if type(st) ~= "table" or not st.lineColoring or st.lineColorPriority ~= 3 or st.lineHighlighting then
			return "line colours changed"
		end
		local tints = rec.colors and rec.colors.eventColoring
		if type(tints) ~= "table" then return "colours missing" end
		for event, group in pairs(EVENTS) do
			if not close(tints[event], COLOURS[group]) then return "colour changed: " .. event end
		end
		local part = rec.filters and rec.filters[1]
		local src, list = part and part.sourceFlags, part and part.eventList
		if type(src) ~= "table" or type(list) ~= "table" then return "filter changed" end
		if src[mine] ~= true then return "your lines left out" end
		for flag, on in pairs(src) do
			if on and flag ~= mine and flag ~= pet then return "others' lines included" end
		end
		-- further parts must be idle, or lines about you would pass as yours
		for i, p in ipairs(rec.filters) do
			if i > 1 then
				for _, flags in ipairs({ p.sourceFlags or {}, p.destFlags or {} }) do
					for _, on in pairs(flags) do if on then return "others' lines included" end end
				end
			end
		end
		for event in pairs(FILTER_EVENTS) do
			if list[event] ~= true then return "event left out: " .. event end
		end
		return "ready"
	end)
	return ok and res or "unreadable"
end

local cached, cachedAt = nil, -1
function L.State()
	local now = GetTime()
	if now ~= cachedAt then cached, cachedAt = state(), now end
	return cached
end

-- Ours added (or repaired) and selected. Only out of combat: done at logout,
-- the game saves it and the next login starts with it.
local function copy(v, depth, seen)
	if type(v) ~= "table" then return v end
	if depth <= 0 or seen[v] then return nil end
	seen[v] = true
	local t = {}
	for k, x in pairs(v) do
		if type(k) == "string" or type(k) == "number" then t[k] = copy(x, depth - 1, seen) end
	end
	seen[v] = nil
	return t
end

function L.WriteFilter()
	if InCombatLockdown() then return false end
	local s = saved()
	local mine, pet = COMBATLOG_FILTER_MINE, COMBATLOG_FILTER_MY_PET
	if not s or type(s.filters) ~= "table" or not mine or not pet then return false end
	local slot, largest
	for i, rec in pairs(s.filters) do
		if type(i) == "number" then
			largest = math.max(largest or 0, i)
			if type(rec) == "table" and rec.name == FILTER_NAME and (not slot or i < slot) then slot = i end
		end
	end
	slot = slot or (largest or 0) + 1
	local f = copy(DEFAULT_COMBATLOG_FILTER_TEMPLATE, 8, {}) or {}
	f.name, f.quickButtonName, f.tooltip = FILTER_NAME, FILTER_NAME, FILTER_NAME
	f.hasQuickButton = true
	f.quickButtonDisplay = { solo = true, party = true, raid = true }
	f.settings = type(f.settings) == "table" and f.settings or {}
	f.colors = type(f.colors) == "table" and f.colors or {}
	f.settings.lineColoring, f.settings.lineColorPriority = true, 3
	f.settings.lineHighlighting, f.settings.hideDebuffs = false, false
	local tints, list = {}, {}
	for event, group in pairs(EVENTS) do
		local rgb = COLOURS[group]
		tints[event] = { r = rgb[1], g = rgb[2], b = rgb[3], a = 1 }
	end
	for event in pairs(FILTER_EVENTS) do list[event] = true end
	f.colors.eventColoring, f.colors.highlightedEvents = tints, {}
	-- two parts, like Blizzard's own "My actions": its settings window expects the
	-- second one (what was done to whom), here with nothing ticked
	f.filters = {
		{ sourceFlags = { [mine] = true, [pet] = true }, eventList = list },
		{ destFlags = { [mine] = false, [pet] = false }, eventList = copy(list, 2, {}) },
	}
	-- the one you had, to give back when this is switched off
	local cur = s.filters[s.currentFilter]
	if type(cur) == "table" and not NAMES[cur.name] then A.db.combatLogPrev = cur.name end
	s.filters[slot] = f
	s.currentFilter = slot
	return true
end

-- An option (Combat text page), and only while the outgoing numbers need it.
local function wanted()
	local ct = A.db.ct
	return A.db.modules.combattext ~= false and ct ~= nil and ct.outgoing ~= false and ct.logFilter ~= false
end

-- Written by an earlier version: one part, which Blizzard's settings window trips over.
local function repair()
	local s = saved()
	if InCombatLockdown() or not s or type(s.filters) ~= "table" then return end
	for _, rec in pairs(s.filters) do
		local part = type(rec) == "table" and rec.name == FILTER_NAME and type(rec.filters) == "table" and rec.filters[1]
		if part and not rec.filters[2] then
			local dest = {}
			for flag in pairs(part.sourceFlags or {}) do dest[flag] = false end
			rec.filters[2] = { destFlags = dest, eventList = copy(part.eventList, 2, {}) }
		end
	end
end

-- Switched off: your own filter is selected again, once. combatLogPrev is its
-- name, or false when it was replaced before OxUI kept the name.
local function giveBack()
	local s = saved()
	local prev = A.db.combatLogPrev
	if prev == nil or InCombatLockdown() or not s or type(s.filters) ~= "table" then return end
	A.db.combatLogPrev = nil
	local cur = s.filters[s.currentFilter]
	if type(cur) ~= "table" or cur.name ~= FILTER_NAME then return end   -- you picked another already
	local first
	for i, rec in ipairs(s.filters) do
		if type(rec) == "table" and rec.name ~= FILTER_NAME then
			if rec.name == prev then s.currentFilter = i return end
			first = first or i
		end
	end
	if first then s.currentFilter = first end
end

-- At logout only: the game saves it, and the next login starts with it.
local function atLogout()
	if not wanted() then giveBack() elseif L.State() ~= "ready" then L.WriteFilter() end
	repair()
end

-- Selected by a version that didn't keep your filter's name.
local function markPrev()
	local s = saved()
	local cur = s and type(s.filters) == "table" and s.filters[s.currentFilter]
	if type(cur) == "table" and cur.name == FILTER_NAME and A.db.combatLogPrev == nil and wanted() then
		A.db.combatLogPrev = false
	end
end

---------------------------------------------------------------------------
-- Lines as they come
---------------------------------------------------------------------------
local KEEP = 2.5
local lines = {}
local sawLine = false

-- Usable: the filter is right and lines of it have actually been coming.
function L.Active()
	return sawLine and L.State() == "ready"
end

local function prune(now)
	local i = 1
	while lines[i] and now - lines[i].at > KEEP do i = i + 1 end
	if i > 1 then
		for _ = 1, i - 1 do table.remove(lines, 1) end
	end
end

-- The spell a readable line links to (only one distinct spell link counts).
local function linkedSpell(text)
	if secret(text) or type(text) ~= "string" then return end
	local id
	for payload in text:gmatch("|Hspell:([^|]*)|h") do
		local v = tonumber(payload:match("^(%d+)"))
		if not v then return end
		if id and id ~= v then return end
		id = v
	end
	return id
end

-- The unclaimed line of this class nearest to `at`, within `window` seconds.
-- physical: true / false when the hit's school is known. A swing is physical and a
-- damage shield (Retribution Aura, Thorns) isn't, so with both at once each gets its own.
function L.Claim(at, class, physical, window)
	window = window or 0.1
	local best, gap
	for _, l in ipairs(lines) do
		if not l.claimed and l.class == class then
			local d = math.abs(l.at - at)
			if d <= window then
				if (physical == false and l.kind == "melee") or (physical and l.kind == "shield") then d = d + 1 end
				if not gap or d < gap then best, gap = l, d end
			end
		end
	end
	if best then best.claimed = true end
	return best
end

-- for /ox auratest-style checks
function L.Status()
	return ("state=%s lines=%s seen=%s log=%s"):format(L.State(), #lines, tostring(sawLine),
		tostring(C_CombatLog and C_CombatLog.AreFilteredEventsEnabled and select(2, pcall(C_CombatLog.AreFilteredEventsEnabled))))
end

local ev = CreateFrame("Frame")

local function keepLogOn()
	local api = C_CombatLog
	if not (api and api.AreFilteredEventsEnabled and api.SetFilteredEventsEnabled) then return end
	local ok, on = pcall(api.AreFilteredEventsEnabled)
	if ok and on == false then pcall(api.SetFilteredEventsEnabled, true) end
end

-- CombatText switches this on when it starts.
function L.Start()
	if L.started then return end
	L.started = true
	pcall(ev.RegisterEvent, ev, "COMBAT_LOG_MESSAGE")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	keepLogOn()
	C_Timer.NewTicker(2, function() if L.State() == "ready" then keepLogOn() end end)
end

ev:RegisterEvent("PLAYER_LOGOUT")   -- also with the part off: your filter comes back
ev:SetScript("OnEvent", function(_, event, text, r, g, b, order)
	if event == "COMBAT_LOG_MESSAGE" then
		local oldest = Enum.CombatLogMessageOrder and Enum.CombatLogMessageOrder.Oldest
		if oldest ~= nil and not secret(order) and order == oldest then return end   -- history, not new
		local kind = L.Kind(r, g, b)
		if not kind then return end
		local now = GetTime()
		prune(now)
		local line = { at = now, kind = kind, class = CLASS[kind] or kind, spell = linkedSpell(text) }
		lines[#lines + 1] = line
		sawLine = true
		if kind == "kill" and L.onKill then pcall(L.onKill, line) end
		if L.onMiss and (kind == "meleeMiss" or kind == "rangedMiss" or kind == "directMiss") then pcall(L.onMiss, line) end
	elseif event == "PLAYER_ENTERING_WORLD" then
		wipe(lines)
		pcall(markPrev)
	elseif event == "PLAYER_LOGOUT" then
		if A.db then pcall(atLogout) end
	end
end)
