-- OxUI Combo Points: a row of gems (or orbs, drops, bars...) for rogues and cats, in the
-- class panel over its main bar (Cooldowns.lua makes room for it there), or anywhere you
-- like. They light only while you have a living target: in this world the points sit on
-- the target, and a killing blow would otherwise leave one lit on the corpse.
-- The nameplates draw their small ones with the same shape and color (A.ComboShape).

local _, A = ...

local GEM, STEP = 16, 26   -- size (a diamond's side: turned, it shows ~23px wide), spacing
local holder
local demo                 -- Preview: how many are lit

local function readable(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
local function S() return A.db.combo end

---------------------------------------------------------------------------
-- Looks
---------------------------------------------------------------------------
-- k: how much larger than a diamond's side it is drawn, to look as big
local SHAPES = {
	diamond = { k = 1, turn = 45 },
	orb     = { k = 1.35, file = "orb" },
	drop    = { k = 1.6, file = "drop" },
	square  = { k = 1.2 },
	bar     = { bar = true },
}
A.COMBO_SHAPES = { { "diamond", "Diamonds" }, { "orb", "Orbs" }, { "drop", "Blood drops" }, { "square", "Squares" }, { "bar", "Bars" } }

-- Shape a texture: `size` as the setting has it, `inset` smaller, points `step` apart.
function A.ComboShape(t, key, size, inset, step)
	local s = SHAPES[key] or SHAPES.diamond
	t:SetTexture(s.file and A.MEDIA .. s.file or A.WHITE)
	t:SetRotation(math.rad(s.turn or 0))
	if s.bar then
		t:SetSize(math.max(1, step - 4 - inset), math.max(1, (size - inset) * 0.75))
	else
		t:SetSize(math.max(1, size * s.k - inset), math.max(1, size * s.k - inset))
	end
end

local RED = { 0.86, 0.13, 0.09 }
local function heat(t) return 1 - 0.1 * t, 0.82 - 0.70 * t, 0.24 - 0.16 * t end   -- yellow to red
-- the color of a lit point, the i-th of max
function A.ComboColor(key, i, max)
	if key == "red" then return RED[1], RED[2], RED[3] end
	if key == "heat" then return heat((i - 1) / math.max(1, max - 1)) end
	if key == "class" then
		local r, g, b = A.ClassColor(select(2, UnitClass("player")))
		if r then return r, g, b end
	end
	return A.C.amber[1], A.C.amber[2], A.C.amber[3]
end
-- for the settings: { key, name, swatches }
function A.ComboColors()
	local list = { { "style", "The style's" }, { "heat", "Yellow to red" }, { "red", "Red" }, { "class", "Class color" } }
	for _, c in ipairs(list) do
		c[3] = {}
		for i = 1, c[1] == "heat" and 3 or 1 do c[3][i] = { A.ComboColor(c[1], i, 3) } end
	end
	return list
end

---------------------------------------------------------------------------
-- The row
---------------------------------------------------------------------------
-- each layer remembers how much smaller than the whole it is
local function layer(g, name, sub, inset, r, gg, b, a)
	local t = g:CreateTexture(nil, name, nil, sub)
	t:SetPoint("CENTER")
	t.inset = inset
	t.color = { r, gg, b, a or 1 }
	g.layers[#g.layers + 1] = t
	return t
end

local function dress(g)
	g:SetSize(STEP, STEP)
	for _, t in ipairs(g.layers) do
		A.ComboShape(t, S().shape, GEM, t.inset, STEP)
		t:SetVertexColor(t.color[1], t.color[2], t.color[3], t.color[4])
	end
end

local function gem(i)
	local g = holder.gems[i]
	if g then return g end
	-- the setting's metal; flat themes: their own border and trough colors
	local rim, bevel, socket = { 1.00, 0.84, 0.46 }, { 0.62, 0.42, 0.14 }, { 0.16, 0.09, 0.04 }
	if A.DarkStrips() then rim, bevel, socket = A.C.edge2, A.C.umber, A.C.slot end
	g = CreateFrame("Frame", nil, holder)
	g.layers = {}
	layer(g, "BACKGROUND", 0, -3, 0, 0, 0, 0.55)                  -- shadow
	layer(g, "BORDER", 0, 0, rim[1], rim[2], rim[3])              -- setting
	layer(g, "BORDER", 1, 3, bevel[1], bevel[2], bevel[3])        -- its lower bevel
	layer(g, "ARTWORK", 0, 5, socket[1], socket[2], socket[3])    -- socket
	g.fill = layer(g, "ARTWORK", 1, 7, 1, 1, 1)
	g.core = layer(g, "ARTWORK", 2, 11, 1, 1, 1)                  -- a slightly lighter middle (not in flat themes)

	local pop = g:CreateAnimationGroup()
	local sc = pop:CreateAnimation("Scale")
	sc:SetScaleFrom(1.45, 1.45)
	sc:SetScaleTo(1, 1)
	sc:SetDuration(0.18)
	sc:SetSmoothing("OUT")
	sc:SetOrigin("CENTER", 0, 0)
	g.pop = pop
	holder.gems[i] = g
	dress(g)
	return g
end

-- In the class panel, which places them itself; on their own; or, with that panel off,
-- over the player frame.
local function place()
	if not holder then return end
	local free = S().place == "free"
	if A.PlaceCombo then A.PlaceCombo() end   -- takes them in, or closes the gap they leave
	if not free and _G.OxUICooldowns then return end
	local pf = _G.OxUI_player
	holder:ClearAllPoints()
	if pf and not free then
		holder:SetParent(pf)
		holder:SetPoint("BOTTOM", pf, "TOP", 0, 4)
		return
	end
	holder:SetParent(UIParent)
	local p = A.db.pos.combo
	if p then holder:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
	else holder:SetPoint("CENTER", UIParent, "CENTER", 0, -150) end
end

local CP = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
local class, told
local lastLit = 0

local function update()
	local max = UnitPowerMax("player", CP)
	local uses = class == "ROGUE" or (class == "DRUID" and select(2, UnitPowerType("player")) == "ENERGY")
	if demo then
		if not uses or not readable(max) or max <= 0 then max = 5 end
		uses = true
	end
	uses = uses and readable(max) and max > 0
	holder:SetShown(uses and true or false)
	if uses then holder:SetSize(max * STEP, math.max(26, math.ceil(GEM * 1.42) + 3)) end
	-- the class panel makes room for them: tell it when they come, go or change size
	local now = uses and holder:GetWidth() .. "x" .. holder:GetHeight() or "hidden"
	if now ~= told then told = now; place() end
	if not uses then return end

	local lit = demo or A.ComboOnTarget()
	for i = 1, math.max(max, #holder.gems) do
		local g = gem(i)
		local on = i <= lit
		g:SetShown(i <= max and (on or S().empty ~= false))
		if i <= max then
			g:ClearAllPoints()
			g:SetPoint("LEFT", holder, "LEFT", (i - 1) * STEP, 0)
			if on then
				local r, gg, b = A.ComboColor(S().color, i, max)
				g.fill:SetVertexColor(r, gg, b, 1)
				g.core:SetVertexColor(r + (1 - r) * 0.18, gg + (1 - gg) * 0.18, b + (1 - b) * 0.18, 1)
			else
				g.fill:SetVertexColor(A.C.trough[1], A.C.trough[2], A.C.trough[3], 1)
			end
			g.core:SetShown(on and not A.Flat())
			if on and i > lastLit then g.pop:Play() end
		end
	end
	lastLit = lit
end

-- a setting changed
function A.ComboRefresh()
	GEM, STEP = A.Tune("uf.gem"), A.Tune("uf.gemStep")
	if holder then
		for _, g in ipairs(holder.gems) do dress(g) end
		told = nil
		update()
	end
	if A.NameplatesRefresh then A.NameplatesRefresh() end
end

-- Preview: they light one by one, where they are. Returns the frame when it starts;
-- onDone runs when it ends.
local ticker, done
local function stopDemo()
	if ticker then ticker:Cancel(); ticker = nil end
	demo, lastLit = nil, 0
	holder:SetIgnoreParentAlpha(false)
	update()
	local fn = done
	done = nil
	if fn then fn() end
end
function A.PreviewCombo(onDone)
	if not holder then A.Print("the combo points are off") return end
	if ticker then stopDemo() return end
	demo, lastLit, done = 0, 0, onDone
	holder:SetIgnoreParentAlpha(true)   -- also while the class panel is faded
	update()
	local n = 0
	ticker = C_Timer.NewTicker(0.6, function()
		n = n + 1
		if n > 10 then return stopDemo() end
		demo = math.min(n, 5)
		update()
	end)
	return holder
end

local P = "Combo points"
A.Tunable(P, "uf.gem",     "Size", 16, 8, 40, 1, { fmt = A.PX, live = A.ComboRefresh })
A.Tunable(P, "uf.gemStep", "Spacing", 26, 12, 64, 1, { fmt = A.PX, live = A.ComboRefresh })

A.Module("combo", function()
	class = select(2, UnitClass("player"))
	GEM, STEP = A.Tune("uf.gem"), A.Tune("uf.gemStep")
	holder = CreateFrame("Frame", "OxUICombo", UIParent)
	holder:SetFrameStrata("LOW")
	holder:SetSize(10, 26)
	holder.gems = {}
	A.comboGems = holder

	local ev = CreateFrame("Frame")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_MAXPOWER", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_DISPLAYPOWER", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_FLAGS", "target")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
	ev:RegisterEvent("PLAYER_TARGET_CHANGED")
	ev:SetScript("OnEvent", function(_, e)
		if e == "PLAYER_ENTERING_WORLD" then told = nil end   -- every part is built by now
		update()
	end)
	A.OnCombo(update)
	update()

	A.RegisterMover({
		key = "combo", label = "Combo points", target = holder, place = place,
		enabled = function() return S().place == "free" and holder:IsShown() end,
	})
end)
