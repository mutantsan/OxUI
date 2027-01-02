-- OxUI bar textures: what every bar is filled with. Each look has a set (SETS), and each
-- kind of bar can have a texture of your own instead (Bar textures page, A.db.barArt),
-- which stays when the look changes. The liquids among them move.

local _, A = ...

local SMOOTH = "TRILINEAR"   -- the smaller versions in a .blp (Core.lua)
local function liquidArt(name) return A.MEDIA .. "warcamp-" .. name end
A.BAR = liquidArt("bar")     -- small things that aren't on the page

---------------------------------------------------------------------------
-- Textures, in the order of the lists. flow: how it moves (FLOWS). painted: has colors of
-- its own, so only for bars whose color tells nothing.
---------------------------------------------------------------------------
local ART, ORDER = {}, {}
for _, a in ipairs({
	{ key = "liquid",   name = "Liquid",       file = liquidArt("bar"),   flow = "bar" },
	{ key = "blood",    name = "Blood",        file = liquidArt("blood"), flow = "blood" },
	{ key = "runes",    name = "Runes",        file = liquidArt("cast") },
	{ key = "smooth",   name = "Smooth",       file = A.MEDIA .. "bar" },
	{ key = "streaks",  name = "Streaks",      file = A.MEDIA .. "blood" },
	{ key = "warband",  name = "Warband",      file = A.MEDIA .. "warband-bar" },
	{ key = "wire",     name = "Dead Channel", file = A.MEDIA .. "wire-bar" },
	{ key = "void",     name = "Void",         file = A.MEDIA .. "void-bar" },
	{ key = "shinobi",  name = "Shinobi",      file = A.MEDIA .. "shinobi-bar" },
	{ key = "thirdwar", name = "Third War",    file = A.MEDIA .. "thirdwar-bar" },
	{ key = "flat",     name = "Flat",         file = A.WHITE },
	{ key = "mana",     name = "Mana",         file = liquidArt("mana"),   flow = "mana",   painted = true },
	{ key = "molten",   name = "Molten",       file = liquidArt("rage"),   flow = "rage",   painted = true },
	{ key = "poison",   name = "Poison",       file = liquidArt("poison"), flow = "poison", painted = true },
	{ key = "shadow",   name = "Shadow",       file = liquidArt("shadow"), flow = "shadow", painted = true },
	{ key = "holy",     name = "Holy light",   file = liquidArt("holy"),   flow = "holy",   painted = true },
	{ key = "arcane",   name = "Arcane",       file = liquidArt("arcane"), flow = "arcane", painted = true },
	{ key = "frost",    name = "Frost",        file = liquidArt("frost"),  painted = true },
	{ key = "iron",     name = "Rusty iron",   file = liquidArt("iron"),   painted = true },
}) do
	ART[a.key] = a
	ORDER[#ORDER + 1] = a
end
-- target debuffs only: a texture for each kind of debuff
local KINDS = { key = "kinds", name = "By kind" }
local KIND_ART = { bleed = "blood", fire = "molten" }   -- the other kinds: the texture of that name

---------------------------------------------------------------------------
-- The bars. painted: may have a painted texture. still: never moves (the client colors an
-- uninterruptible cast by the fill itself, which moving layers would cover).
---------------------------------------------------------------------------
A.BAR_ROLES = {
	{ key = "health",  name = "Health",              color = "blood" },
	{ key = "mana",    name = "Mana",                color = "mana",   painted = true },
	{ key = "rage",    name = "Rage",                color = "rage",   painted = true },
	{ key = "energy",  name = "Energy",              color = "energy", painted = true },
	{ key = "focus",   name = "Focus",               color = "focus",  painted = true },
	{ key = "cast",    name = "Cast bars",           color = "amber",  still = true },
	{ key = "main",    name = "Class panel",         color = "amber" },
	{ key = "debuffs", name = "Target debuffs",      color = "amber",  painted = true },
	{ key = "xp",      name = "XP and reputation",   color = "steel" },
	{ key = "timer",   name = "Timers and loot rolls", color = "steel" },
	{ key = "breath",  name = "Breath",              color = "mana",   painted = true },
}
local ROLE = {}
for _, r in ipairs(A.BAR_ROLES) do ROLE[r.key] = r end

-- What each look fills its bars with. A look names only what differs from COMMON.
local COMMON = { health = "blood", mana = "mana", rage = "molten", energy = "liquid", focus = "liquid",
	cast = "runes", main = "liquid", debuffs = "kinds", xp = "liquid", timer = "liquid",
	breath = "mana" }   -- water
local SETS = {
	bw = { mana = "liquid", rage = "liquid", debuffs = "liquid", breath = "liquid" },   -- Black'n'White: nothing painted
}

local function themeArt(role)
	local set = SETS[A.Style()]
	local key = set and set[role] or COMMON[role]
	return key == "kinds" and KINDS or ART[key]
end
-- the texture you chose for a bar, or nil (also for one that bar can't have)
local function ownChoice(role)
	local key = A.db.barArt[role]
	if key == nil then return end
	if key == "kinds" then return role == "debuffs" and KINDS or nil end
	local art = ART[key]
	return art and (not art.painted or ROLE[role].painted) and art or nil
end
local function artFor(role) return ownChoice(role) or themeArt(role) end

---------------------------------------------------------------------------
-- Movement
---------------------------------------------------------------------------
-- The liquids in the bars move: the fill's art again, drifting over the fill, and light drifting
-- over that at another speed. Both are as wide as the bar and cut to its filled part by a mask.
-- art, its speed, light, its speed (bar widths per second, below 0: to the left), the light's
-- strength and color (none: the bar's own color, for both).
local FLOWS = {
	blood  = { "blood", 0.030, "sheen", -0.021, 0.80 },
	bar    = { "bar", 0.050, "ripple", -0.035, 0.30 },
	mana   = { "mana", 0.045, "ripple", -0.034, 1, { 0.30, 0.50, 0.70 } },
	rage   = { "rage", 0.035, "ripple", -0.050, 1, { 0.75, 0.30, 0.06 } },
	poison = { "poison", 0.025, "ripple", -0.020, 1, { 0.22, 0.40, 0.08 } },
	shadow = { "shadow", 0.030, "ripple", -0.045, 1, { 0.30, 0.14, 0.45 } },
	holy   = { "holy", 0.020, "ripple", 0.050, 1, { 0.45, 0.38, 0.18 } },
	arcane = { "arcane", 0.050, "ripple", -0.060, 1, { 0.45, 0.20, 0.50 } },
}
local flows = {}   -- bar -> its moving layers
-- The game can put a bar off limits after it was set up: any call on it then throws, and
-- IsForbidden still says no. So every touch after that goes through pcall.
local flowClock = CreateFrame("Frame")
flowClock:Hide()

-- the color may be hidden (secret): only handed on
local function flowTint(bar, f)
	local r, g, b = bar:GetStatusBarColor()
	f.base:SetVertexColor(r, g, b)
	f.light:SetVertexColor(r, g, b, f.spec[5])
end

local function flowMove(bar, f, now)
	local s = f.spec
	local u = (f.phase - now * s[2]) % 1
	f.base:SetTexCoord(u, u + 1, 0, 1)
	u = (f.phase - now * s[4]) % 1
	local v = 0.08 + 0.08 * math.sin(now * 0.7 + f.phase * 6.28)
	f.light:SetTexCoord(u, u + 0.9, v, v + 0.84)
	if not s[6] then pcall(flowTint, bar, f) end
end

local function flowStep(bar, f, now)
	local seen = bar:IsVisible()   -- can be secret too: then it moves, seen or not
	if (issecretvalue and issecretvalue(seen)) or seen then flowMove(bar, f, now) end
end

local flowWait = 0
flowClock:SetScript("OnUpdate", function(_, dt)
	flowWait = flowWait + dt
	if flowWait < 0.03 then return end
	flowWait = 0
	local now = GetTime()
	for bar, f in pairs(flows) do
		if f.spec and not f.still and now >= (f.retry or 0) and not pcall(flowStep, bar, f, now) then
			f.retry = now + 1   -- off limits: asked again in a second
		end
	end
end)

-- kind: a key of FLOWS; anything else stops the bar's movement.
local function applyFlow(bar, kind)
	local spec = kind and FLOWS[kind] or nil
	local f = flows[bar]
	if not f then
		if not spec then return end
		f = { phase = math.random() }
		f.base, f.light, f.mask = bar:CreateTexture(), bar:CreateTexture(), bar:CreateMaskTexture()
		f.mask:SetTexture(A.WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "NEAREST")
		for _, t in ipairs({ f.base, f.light }) do
			t:SetAllPoints(bar)
			t:AddMaskTexture(f.mask)
		end
		f.light:SetBlendMode("ADD")
		flows[bar] = f
	end
	local fill = bar:GetStatusBarTexture()
	if fill and f.fill ~= fill then
		f.fill = fill
		f.mask:ClearAllPoints()
		f.mask:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 0)   -- never without a size, also on an empty bar
		f.mask:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
		local layer, sub = fill:GetDrawLayer()
		sub = math.min(sub or 0, 5)
		f.base:SetDrawLayer(layer or "ARTWORK", sub + 1)
		f.light:SetDrawLayer(layer or "ARTWORK", sub + 2)
	end
	if f.spec ~= spec then
		f.spec = spec
		if spec then
			f.base:SetTexture(liquidArt(spec[1]), "REPEAT", "CLAMP", SMOOTH)
			f.light:SetTexture(liquidArt(spec[3]), "REPEAT", "CLAMP", SMOOTH)
			local c = spec[6]
			if c then
				f.base:SetVertexColor(1, 1, 1)
				f.light:SetVertexColor(c[1], c[2], c[3], spec[5])
			end
			flowMove(bar, f, GetTime())
		end
	end
	local on = spec ~= nil and not f.still and A.db.barFlow ~= false
	f.base:SetShown(on)
	f.light:SetShown(on)
	if on then flowClock:Show() end
end
local function setFlow(bar, kind) pcall(applyFlow, bar, kind) end

local function flowShow(f, on)
	f.base:SetShown(on)
	f.light:SetShown(on)
end

-- After the setting changed.
function A.RefreshFlow()
	local on = A.db.barFlow ~= false
	for _, f in pairs(flows) do pcall(flowShow, f, on and f.spec ~= nil and not f.still) end
	flowClock:SetShown(on and next(flows) ~= nil)
end

-- One bar without its moving layers (still = true), or with them again: the plain fill
-- under them has the same art and color.
function A.StillFlow(bar, still)
	local f = flows[bar]
	if not f or (f.still or false) == still then return end
	f.still = still
	local on = not still and f.spec ~= nil and A.db.barFlow ~= false
	if on then pcall(flowMove, bar, f, GetTime()) end   -- its color may have changed meanwhile
	pcall(flowShow, f, on)
end

---------------------------------------------------------------------------
-- Filling a bar
---------------------------------------------------------------------------
local used = {}   -- bar -> { role, art, still, kind }

-- Bars take a file only, so how it shrinks is set on the texture after.
local function fill(bar, role, art, still)
	local u = used[bar]
	if not u then u = {}; used[bar] = u end
	u.role, u.art, u.still = role, art, still
	bar:SetStatusBarTexture(art.file)
	local t = bar:GetStatusBarTexture()
	if t then t:SetTexture(art.file, nil, nil, SMOOTH) end
	setFlow(bar, not still and not ROLE[role].still and art.flow or nil)
end

-- role: a key of A.BAR_ROLES. The color stays the caller's. still: this one never moves.
function A.BarFill(bar, role, still) fill(bar, role, artFor(role), still) end

-- A power bar, by the power's token (or the breath bar: BREATH); c: its color, for a texture
-- without its own.
local POWER_ROLE = { MANA = "mana", RAGE = "rage", ENERGY = "energy", FOCUS = "focus", BREATH = "breath" }
function A.PowerFill(bar, token, c)
	local role = POWER_ROLE[token] or "energy"
	local art, u = artFor(role), used[bar]
	if not u or u.role ~= role or u.art ~= art then
		fill(bar, role, art)
		u = used[bar]
	end
	u.color = c
	if art.painted then bar:SetStatusBarColor(1, 1, 1) else bar:SetStatusBarColor(c[1], c[2], c[3]) end
end

-- A target debuff's bar, by kind (Debuffs.lua).
function A.KindFill(bar, kind)
	local art, c = artFor("debuffs"), A.C.amber
	if art == KINDS then
		art = ART[KIND_ART[kind] or kind] or ART.liquid
		if kind == "bleed" then c = A.C.blood end
	end
	fill(bar, "debuffs", art)
	used[bar].kind = kind
	if art.painted then bar:SetStatusBarColor(1, 1, 1) else bar:SetStatusBarColor(c[1], c[2], c[3]) end
end

local function again(bar, u)
	if u.kind then A.KindFill(bar, u.kind)
	elseif u.color then
		A.PowerFill(bar, u.role:upper(), u.color)
	else
		local r, g, b, a = bar:GetStatusBarColor()   -- may be hidden (secret): only handed on
		A.BarFill(bar, u.role, u.still)
		bar:SetStatusBarColor(r, g, b, a)
	end
end
-- After a texture was chosen.
function A.RefreshBarArt()
	for bar, u in pairs(used) do pcall(again, bar, u) end   -- (a bar can be off limits)
	if A.NameplatesRefresh then A.NameplatesRefresh() end   -- which plates move
end

---------------------------------------------------------------------------
-- For the settings: the textures a bar can have, as { key, label, nil, { file, color } }
---------------------------------------------------------------------------
function A.BarChoice(role) return ownChoice(role) and A.db.barArt[role] or "theme" end
function A.SetBarArt(role, key)
	A.db.barArt[role] = key ~= "theme" and key or nil
	A.RefreshBarArt()
end
function A.BarChoices(role)
	local r, o = ROLE[role], {}
	local function add(key, label, art)
		o[#o + 1] = { key, label, nil, art.file and { art.file, art.painted and { 1, 1, 1 } or A.C[r.color] } or nil }
	end
	local t = themeArt(role)
	add("theme", "Look's: " .. t.name, t)
	if role == "debuffs" then add("kinds", KINDS.name, KINDS) end
	for _, art in ipairs(ORDER) do
		if not art.painted or r.painted then add(art.key, art.name, art) end
	end
	return o
end
