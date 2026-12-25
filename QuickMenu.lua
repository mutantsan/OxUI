-- OxUI Quick menu: a small button that opens a menu while the mouse is over it, for
-- the game settings worth changing on the fly: sound, nameplates, auto loot, camera.
-- A click on the button mutes the game or brings the sound back; while muted it is
-- a red button with a crossed-out speaker. Each row can be left out on the settings page.
-- The values are the game's own (its CVars): nothing is stored here.

local _, A = ...

local WIDTH, PAD = 220, 12
local SIZE = 30
local btn, menu
local rows = {}   -- { entry, widget }

local function cvar(name) return C_CVar.GetCVar(name) end
local function setCvar(name, v) pcall(C_CVar.SetCVar, name, tostring(v)) end
local function isOn(name) return cvar(name) == "1" end
local function muted() return cvar("Sound_EnableAllSound") == "0" end
local function audible() return not muted() end
-- the game refuses nameplate changes from addons in combat
local function calm() return not InCombatLockdown() end

local function toggle(name) return function() return isOn(name) end, function(v) setCvar(name, v and 1 or 0) end end
local function volume(key, label, name)
	return { key = key, kind = "slider", label = label, lo = 0, hi = 100, step = 5, needs = audible, fmt = A.PCT,
		get = function() return math.floor((tonumber(cvar(name)) or 0) * 100 + 0.5) end,
		set = function(v) setCvar(name, v / 100) end }
end
local function switch(key, label, name, note, needs)
	local get, set = toggle(name)
	return { key = key, kind = "check", label = label, get = get, set = set, note = note, needs = needs }
end

-- In menu order; `line`: a rule above it. Shown unless A.db.quick[key] is false.
A.QUICK = {
	{ key = "mute", kind = "check", label = "Mute all sound", note = "Clicking the button does this too.",
	  get = muted, set = function(v) setCvar("Sound_EnableAllSound", v and 0 or 1) end },
	volume("master", "Master volume", "Sound_MasterVolume"),
	volume("music", "Music", "Sound_MusicVolume"),
	volume("effects", "Effects", "Sound_SFXVolume"),
	volume("ambience", "Ambience", "Sound_AmbienceVolume"),
	volume("dialog", "Dialog", "Sound_DialogVolume"),
	switch("background", "Sound in the background", "Sound_EnableSoundWhenGameIsInBG", "While another window is in front.", audible),
	switch("errorspeech", "Error speech", "Sound_EnableErrorSpeech", "\"Not enough energy\" and the like, spoken.", audible),
	switch("autoloot", "Auto loot", "autoLootDefault"),
	switch("enemyplates", "Enemy nameplates", "nameplateShowEnemies", "Can't be changed in combat.", calm),
	switch("friendplates", "Friendly nameplates", "nameplateShowFriendlyPlayers", "Can't be changed in combat.", calm),
	{ key = "camera", kind = "slider", label = "Max camera distance", lo = 100, hi = 260, step = 10,
	  fmt = function(v) return ("%.1fx"):format(v / 100) end,
	  get = function() return math.max(100, math.min(260, math.floor((tonumber(cvar("cameraDistanceMaxZoomFactor")) or 1) * 100 + 0.5))) end,
	  set = function(v) setCvar("cameraDistanceMaxZoomFactor", v / 100) end },
	{ key = "settings", kind = "button", label = "OxUI settings", click = function() menu:Hide(); A.ToggleOptions() end },
	{ key = "move", kind = "button", label = "Move frames", click = function() menu:Hide(); A.MoveMode("unlock") end },
	-- ReloadUI must be the click handler itself: this client blocks it from addon code
	{ key = "reload", kind = "button", label = "Reload UI", click = ReloadUI },
}
A.QUICK[9].line, A.QUICK[13].line = true, true

local function shown(e) return A.db.quick[e.key] ~= false end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local function paintButton()
	local m = muted()
	btn.icon:SetShown(not m)
	btn.red:SetShown(m)
	btn.mute:SetShown(m)
	if m then btn.edge:SetBackdropBorderColor(1, 0.25, 0.18, 1)
	else btn.edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1) end
	if rows.muteGlow then rows.muteGlow:SetShown(m) end
end

local function refresh()
	if not btn then return end
	paintButton()
	if not (menu and menu:IsShown()) then return end
	for _, r in ipairs(rows) do
		local e, w = r[1], r[2]
		if w.refresh then w.refresh() end
		if e.needs then
			local on = e.needs()
			w:SetAlpha(on and 1 or 0.4)
			local c = w.control or w
			c:SetEnabled(on)
			c:EnableMouse(on)
		end
	end
end

---------------------------------------------------------------------------
-- Menu: built on first use, laid out on every opening
---------------------------------------------------------------------------
local function buildMenu()
	menu = CreateFrame("Frame", nil, UIParent)
	menu:Hide()
	menu:SetFrameStrata("DIALOG")
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	A.Panel(menu, 0.97):SetAllPoints()
	A.Wrap(menu, menu, 14)
	for i, e in ipairs(A.QUICK) do
		local w
		if e.kind == "check" then
			w = A.UI.check(menu, e.label, e.get, function(v) e.set(v); refresh() end, e.note)
			w:SetWidth(WIDTH)
		elseif e.kind == "slider" then
			w = A.UI.slider(menu, e.label, e.lo, e.hi, e.step, e.get, e.set, e.fmt)
			w:SetWidth(WIDTH)
		else
			w = A.UI.button(menu, e.label, WIDTH, e.click)
		end
		if e.key == "mute" then   -- the row lights up red while muted
			local g = w:CreateTexture(nil, "BACKGROUND")
			g:SetPoint("TOPLEFT", -6, 0)
			g:SetPoint("BOTTOMRIGHT", 6, 0)
			g:SetColorTexture(0.75, 0.12, 0.08, 0.55)
			rows.muteGlow = g
		end
		if e.line then
			w.rule = menu:CreateTexture(nil, "ARTWORK")
			w.rule:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.8)
			w.rule:SetSize(WIDTH, 1)
		end
		rows[i] = { e, w }
	end
	-- closes shortly after the mouse has left both; not while a slider is dragged
	local away = 0
	menu:SetScript("OnShow", function() away = 0 end)
	menu:SetScript("OnUpdate", function(self, el)
		if btn:IsMouseOver() or self:IsMouseOver(8, -8, -8, 8) or IsMouseButtonDown("LeftButton") then away = 0 return end
		away = away + el
		if away > 0.3 then self:Hide() end
	end)
end

local HEIGHT = { check = 24, slider = 40, button = 28 }
local function layout()
	local y, rule = PAD, false
	for _, r in ipairs(rows) do
		local e, w = r[1], r[2]
		if e.line then w.rule:Hide(); rule = w.rule end
		w:SetShown(shown(e))
		if shown(e) then
			-- the rule goes above the first row left of its section, never on top of the menu
			if rule and y > PAD then
				rule:ClearAllPoints()
				rule:SetPoint("TOPLEFT", PAD, -(y + 3))
				rule:Show()
				y = y + 10
			end
			rule = false
			w:ClearAllPoints()
			w:SetPoint("TOPLEFT", PAD, -y)
			y = y + HEIGHT[e.kind]
		end
	end
	menu:SetSize(WIDTH + 2 * PAD, y + PAD - 4)
	return y > PAD
end

local function open()
	if A.moving or not A.UI then return end
	if not menu then buildMenu() end
	if menu:IsShown() then return end
	menu:SetScale((A.db.textScale or 100) / 100)
	if not layout() then return end   -- every row left out: just the mute button
	-- away from the nearest screen edges
	local x, y = btn:GetCenter()
	local s = btn:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local v, h = y * s > UIParent:GetHeight() / 2, x * s > UIParent:GetWidth() / 2 and "RIGHT" or "LEFT"
	menu:ClearAllPoints()
	menu:SetPoint((v and "TOP" or "BOTTOM") .. h, btn, (v and "BOTTOM" or "TOP") .. h, 0, v and -6 or 6)
	menu:Show()
	refresh()
end

-- settings page: rows switched on or off
function A.QuickRefresh()
	if menu and menu:IsShown() then layout(); refresh() end
end

local function resize()
	btn:SetSize(SIZE, SIZE)
end

A.Tunable("Quick menu", "qm.size", "Button size", 30, 18, 60, 1, { fmt = A.PX, live = function(v)
	SIZE = v
	if btn then resize() end
end })

A.Module("quickmenu", function()
	SIZE = A.Tune("qm.size")
	btn = CreateFrame("Button", "OxUI_quickmenu", UIParent)
	btn:SetFrameStrata("MEDIUM")
	A.Panel(btn, 0.95):SetAllPoints()
	btn.icon = btn:CreateTexture(nil, "ARTWORK")
	btn.icon:SetPoint("TOPLEFT", 2, -2)
	btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	btn.icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
	btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	btn.red = btn:CreateTexture(nil, "ARTWORK")
	btn.red:SetAllPoints(btn.icon)
	btn.red:SetColorTexture(0.48, 0.05, 0.04, 1)
	btn.mute = btn:CreateTexture(nil, "OVERLAY")
	btn.mute:SetPoint("TOPLEFT", 3, -3)
	btn.mute:SetPoint("BOTTOMRIGHT", -3, 3)
	btn.mute:SetTexture(A.MEDIA .. "mute")
	local hl = btn:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(btn.icon)
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
	btn.edge = A.Wrap(btn, btn, 8, true)
	resize()

	btn:SetScript("OnEnter", open)
	btn:SetScript("OnClick", function()
		setCvar("Sound_EnableAllSound", muted() and 1 or 0)
		refresh()
	end)

	local function place()
		local p = A.db.pos.quickmenu or { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -16, 16 }
		btn:ClearAllPoints()
		btn:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
	end
	place()
	-- a handle big enough for its label
	local cover = CreateFrame("Frame", nil, btn)
	cover:SetSize(90, 32)
	cover:SetPoint("BOTTOMRIGHT")
	A.RegisterMover({ key = "quickmenu", label = "Quick menu", target = btn, cover = cover, place = place })

	-- changed elsewhere (Ctrl+S, the game's own settings), or combat locks some rows
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "CVAR_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do
		ev:RegisterEvent(e)
	end
	local queued
	ev:SetScript("OnEvent", function()
		if queued then return end   -- once, however many settings change together
		queued = true
		C_Timer.After(0, function() queued = false; if not IsMouseButtonDown("LeftButton") then refresh() else paintButton() end end)
	end)
	paintButton()
end)
