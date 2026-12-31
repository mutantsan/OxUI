-- OxUI Action Bars: restyles Blizzard's bars in place, so Edit Mode layouts,
-- paging and keybinds keep working.
--
--   * each bar sits on a soft umber backing (no frame: stacked bars touch)
--   * buttons become square icons with a thin gold edge; round masks,
--     slot art and dividers go
--   * hover / pressed / checked are soft amber washes
--   * short hotkeys (s1, c2, M4, WU); macro names hidden unless turned on
--   * empty slots fade back to 30%
--   * the gryphons and dividers go too
--   * a character on a Blizzard preset gets an Edit Mode layout of OxUI's own, once

local _, A = ...

local PREFIXES = {
	"ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
	"MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
	"MultiBar6Button", "MultiBar7Button", "StanceButton", "PetActionButton",
}

local SHORT = {
	{ "^s%-", "s" }, { "^c%-", "c" }, { "^a%-", "a" }, { "^m%-", "m" },
	{ "SHIFT%-", "s" }, { "CTRL%-", "c" }, { "ALT%-", "a" }, { "META%-", "m" },
	{ "Mouse Button ", "M" }, { "BUTTON", "M" }, { "Middle Mouse", "M3" },
	{ "Mouse Wheel Up", "WU" }, { "Mouse Wheel Down", "WD" },
	{ "MOUSEWHEELUP", "WU" }, { "MOUSEWHEELDOWN", "WD" },
	{ "Num Pad ", "N" }, { "NUMPAD", "N" }, { "Page Up", "PU" }, { "Page Down", "PD" },
	{ "Spacebar", "Sp" }, { "SPACE", "Sp" }, { "Insert", "Ins" }, { "Delete", "Del" },
	{ "Home", "Hm" }, { "End", "En" }, { "Backspace", "BS" }, { "Capslock", "Cp" },
}

local shortened = {}   -- keybind text -> its short form
local function shorten(text)
	if not text or text == "" or text == RANGE_INDICATOR then return text end
	local s = shortened[text]
	if not s then
		s = text
		for _, p in ipairs(SHORT) do s = s:gsub(p[1], p[2]) end
		shortened[text] = s
	end
	return s
end

local function fade(region)
	if region and region.SetAlpha then region:SetAlpha(0) end
end

local function wash(tex, r, g, b, a, icon)
	if not tex then return end
	tex:SetColorTexture(r, g, b, a)
	tex:ClearAllPoints()
	tex:SetAllPoints(icon)
end

local function shortHotkey(btn)
	local hk = btn.HotKey or _G[btn:GetName() .. "HotKey"]
	if not hk then return end
	local t = hk:GetText()
	local s = shorten(t)
	if s ~= t then hk:SetText(s) end
end

-- Empty slots fade back to 30% so the buttons that do something stand out,
-- or vanish entirely with "show empty slots" off. Hotkeys follow "show keybinds",
-- macro names "show macro names".
local framed = {}
local function paintEmpty(btn)
	if not btn.oxBg then return end
	local has = true
	if btn.action then
		local ok, h = pcall(HasAction, btn.action)
		has = not ok or h and true or false
	end
	local a = has and 1 or (A.db.showEmpty ~= false and 0.3 or 0)
	btn.oxBg:SetAlpha(a)
	btn.oxEdge:SetAlpha(a)
	local hk = btn.HotKey or _G[btn:GetName() .. "HotKey"]
	if hk then hk:SetAlpha((A.db.showKeybinds ~= false and a > 0) and 1 or 0) end
	if btn.oxName then btn.oxName:SetAlpha(A.db.showMacroNames and 1 or 0) end
end

---------------------------------------------------------------------------
-- Ready flash: when a real cooldown (longer than the global one) runs out,
-- the icon flashes once. Its numbers can be secret on this client, so they are never read.
---------------------------------------------------------------------------
local function buildFlash(btn, icon)
	local f = CreateFrame("Frame", nil, btn)
	f:SetAllPoints(icon)
	f:SetFrameLevel(btn:GetFrameLevel() + 4)
	f:SetAlpha(0)
	local wash = f:CreateTexture(nil, "OVERLAY")
	wash:SetAllPoints()
	wash:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.55)
	wash:SetBlendMode("ADD")
	local star = f:CreateTexture(nil, "OVERLAY", nil, 1)
	star:SetPoint("CENTER")
	star:SetSize(icon:GetWidth() * 2.2, icon:GetHeight() * 2.2)
	star:SetTexture("Interface\\Cooldown\\star4")
	star:SetBlendMode("ADD")
	star:SetVertexColor(1, 0.85, 0.5)
	local ag = f:CreateAnimationGroup()
	local up = ag:CreateAnimation("Alpha")
	up:SetFromAlpha(0); up:SetToAlpha(1); up:SetDuration(0.12); up:SetOrder(1)
	local down = ag:CreateAnimation("Alpha")
	down:SetFromAlpha(1); down:SetToAlpha(0); down:SetDuration(0.45); down:SetOrder(2)
	local spin = ag:CreateAnimation("Rotation")
	spin:SetTarget(star)
	spin:SetDegrees(-90); spin:SetDuration(0.57); spin:SetOrder(1)
	ag:SetScript("OnFinished", function() f:SetAlpha(0) end)
	return ag
end
A.ReadyFlash = buildFlash   -- the class panel's icons flash the same way

-- What is left of a button's own cooldown, without the global one: a duration object,
-- handed to a cooldown frame unread. Nil for an empty slot.
local function ownCooldown(btn)
	if btn.action then
		if not HasAction(btn.action) then return end
		return C_ActionBar.GetActionCooldownDuration(btn.action, true)
	end
	local spell = btn.spellID   -- stance buttons carry theirs
	if not spell and (btn:GetName() or ""):find("^PetActionButton") then
		spell = select(7, GetPetActionInfo(btn:GetID()))
	end
	if spell then return C_Spell.GetSpellCooldownDuration(spell, true) end
end

-- The button's own sweep also runs for the global cooldown, and casts in a row restart it
-- before it ends, so it can't tell the two apart. An unseen timer without the global
-- cooldown runs beside it and says when to flash.
local function hookFlash(btn, icon, cd)
	if not cd then return end
	local anim, since
	local timer = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
	if not timer.SetCooldownFromDurationObject then timer:Hide() return end
	timer.noCooldownCount = true   -- no numbers from cooldown count addons
	timer:SetAllPoints(icon)
	timer:SetDrawSwipe(false)
	timer:SetDrawEdge(false)
	timer:SetDrawBling(false)
	timer:SetHideCountdownNumbers(true)
	timer:EnableMouse(false)
	timer:Hide()
	timer:HookScript("OnShow", function() since = GetTime() end)
	timer:HookScript("OnCooldownDone", function()
		local from = since
		since = nil
		timer:Hide()
		if not from or GetTime() - from < 2.2 then return end   -- too short to be worth a flash
		if A.db.readyFlash == false or not btn:IsVisible() then return end
		anim = anim or buildFlash(btn, icon)
		anim:Stop()
		anim:Play()
	end)
	local function sync()
		local ok, left = pcall(ownCooldown, btn)
		if not (ok and left and pcall(timer.SetCooldownFromDurationObject, timer, left, true)) then
			timer:Clear()
			timer:Hide()
		end
	end
	for _, m in ipairs({ "SetCooldown", "SetCooldownDuration", "SetCooldownFromDurationObject",
	                     "SetCooldownUNIX", "Clear" }) do
		if cd[m] then hooksecurefunc(cd, m, sync) end
	end
	sync()
end

local skinned = {}
local function skinButton(btn)
	if not btn or skinned[btn] then return end
	skinned[btn] = true
	local name = btn:GetName()
	local icon = btn.icon or btn.Icon or _G[name .. "Icon"]
	if not icon then return end

	-- square icon, inset so the gold edge has room
	if btn.IconMask then icon:RemoveMaskTexture(btn.IconMask); fade(btn.IconMask) end
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", 2, -2)
	icon:SetPoint("BOTTOMRIGHT", -2, 2)

	-- Blizzard art out
	fade(btn.NormalTexture or (btn.GetNormalTexture and btn:GetNormalTexture()))
	fade(_G[name .. "NormalTexture"])
	fade(btn.SlotArt)
	fade(btn.SlotBackground)
	fade(btn.RightDivider)
	fade(btn.BottomDivider)
	fade(btn.FloatingBG or _G[name .. "FloatingBG"])

	-- our slot
	local bg = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
	btn.oxBg = bg
	bg:SetAllPoints(icon)
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 0.85)

	local edge = A.Frame(btn, 8, true)
	btn.oxEdge = edge
	edge:SetAllPoints()
	edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	edge:SetFrameLevel(btn:GetFrameLevel() + 1)
	edge:EnableMouse(false)

	-- states as amber washes over the icon
	local a = A.C.amber
	wash(btn:GetHighlightTexture(), 1, 0.95, 0.8, 0.22, icon)
	-- Pressed: Blizzard re-sizes its pushed texture (smaller than the icon), so it is
	-- faded out and our own wash over the whole icon follows the button state instead.
	local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
	if pushed then pushed:SetAlpha(0) end
	if btn.SetPushedAtlas then hooksecurefunc(btn, "SetPushedAtlas", function(b) local t = b:GetPushedTexture(); if t then t:SetAlpha(0) end end) end
	if btn.SetPushedTexture then hooksecurefunc(btn, "SetPushedTexture", function(b) local t = b:GetPushedTexture(); if t then t:SetAlpha(0) end end) end
	local press = btn:CreateTexture(nil, "OVERLAY", nil, 6)
	press:SetAllPoints(icon)
	press:SetColorTexture(a[1], a[2], a[3], 0.35)
	press:Hide()
	btn.oxPress = press
	hooksecurefunc(btn, "SetButtonState", function(b, st) press:SetShown(st == "PUSHED") end)
	btn:HookScript("OnMouseDown", function() press:Show() end)
	btn:HookScript("OnMouseUp", function() press:Hide() end)
	-- a drag swallows the mouse up: without these the slot a spell left stays lit
	btn:HookScript("OnDragStart", function() press:Hide() end)
	btn:HookScript("OnReceiveDrag", function() press:Hide() end)
	btn:HookScript("OnHide", function() press:Hide() end)
	wash(btn.GetCheckedTexture and btn:GetCheckedTexture(), a[1], a[2], a[3], 0.30, icon)

	local cd = btn.cooldown or _G[name .. "Cooldown"]
	if cd then cd:ClearAllPoints(); cd:SetAllPoints(icon) end
	hookFlash(btn, icon, cd)

	-- text
	local hk = btn.HotKey or _G[name .. "HotKey"]
	if hk then
		btn.oxHotKey = hk
		hk:SetFont(A.FONT_BODY, A.FS(A.Tune("ab.hotkey")), "OUTLINE")
		hk:ClearAllPoints()
		-- the full icon width, so longer binds ("sM4") aren't cut to "..."
		hk:SetPoint("TOPLEFT", icon, "TOPLEFT", 1, -2)
		hk:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -1, -2)
		hk:SetWordWrap(false)
		hk:SetJustifyH("RIGHT")
	end
	local count = btn.Count or _G[name .. "Count"]
	if count then
		btn.oxCount = count
		count:SetFont(A.FONT_BODY, A.FS(A.Tune("ab.count")), "OUTLINE")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 2)
	end

	local label = btn.Name or _G[name .. "Name"]   -- macro name; shown or not by paintEmpty
	if label then
		btn.oxName = label
		label:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
		label:ClearAllPoints()
		label:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 1, 2)
		label:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 2)
		label:SetWordWrap(false)
		label:SetJustifyH("CENTER")
	end

	if btn.UpdateHotkeys then hooksecurefunc(btn, "UpdateHotkeys", shortHotkey) end
	shortHotkey(btn)
	if btn.Update then hooksecurefunc(btn, "Update", paintEmpty) end
	paintEmpty(btn)
end

local function frameBar(bar)
	if not bar or framed[bar] then return end

	-- Soft umber backing only: stacked bars sit too close for a frame each.
	local bg = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetPoint("TOPLEFT", -1, 1)
	bg:SetPoint("BOTTOMRIGHT", 1, -1)
	bg:SetColorTexture(A.C.umber[1], A.C.umber[2], A.C.umber[3], 0.5)
	framed[bar] = bg

	fade(bar.BorderArt)
	fade(bar.Background)
	fade(bar.EndCaps)   -- gryphons / wyverns
	-- the dividers between the main bar's buttons come from a pool, taken again on each update
	if bar.UpdateDividers then
		local function noDividers()
			for _, pool in ipairs({ bar.HorizontalDividersPool or false, bar.VerticalDividersPool or false }) do
				if pool then for d in pool:EnumerateActive() do fade(d) end end
			end
		end
		hooksecurefunc(bar, "UpdateDividers", noDividers)
		noDividers()
	end
	if bar.ActionBarPageNumber and bar.ActionBarPageNumber.Text then
		bar.ActionBarPageNumber.Text:SetFont(A.FONT_TITLE, A.FS(13), "OUTLINE")
	end
end

-- Live: re-apply empty-slot, keybind and macro name settings to every button.
function A.RefreshActionButtons()
	for btn in pairs(skinned) do paintEmpty(btn) end
	for _, bg in pairs(framed) do bg:SetShown(A.db.showEmpty ~= false) end
end

local function skinAll()
	for _, prefix in ipairs(PREFIXES) do
		for i = 1, 12 do skinButton(_G[prefix .. i]) end
	end
	for _, bar in ipairs({ MainActionBar or MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight,
	                       MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7,
	                       StanceBar, PetActionBar }) do
		frameBar(bar)
	end
	A.RefreshActionButtons()
end

---------------------------------------------------------------------------
-- Size: set through Edit Mode's own "Icon Size" setting on every action bar,
-- so Blizzard keeps it like any Edit Mode choice. (Scaling the bars ourselves
-- fought Blizzard's layout passes, which reset them.) Edit Mode can't save
-- into its preset layouts, so a custom layout has to be active.
---------------------------------------------------------------------------
-- The bar holding the stance (paladin auras, forms) / pet buttons, whatever it is named.
local function stanceBar() return StanceBar or (StanceButton1 and StanceButton1:GetParent()) end
local function petBar() return PetActionBar or (PetActionButton1 and PetActionButton1:GetParent()) end

local function allBars()
	local t = {}
	for _, b in ipairs({ MainActionBar or MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight,
	                     MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7,
	                     StanceBar, PetActionBar }) do
		if b then t[#t + 1] = b end
	end
	return t
end

-- Bars are only ever touched through the plain frame methods Edit Mode keeps as
-- "...Base": its own versions write Lua fields, and written by an addon those taint
-- Blizzard's bar code (blocked bars in combat, cooldown errors) until a reload.
local function rawHide(f) (f.HideBase or f.Hide)(f) end
local function rawScale(f, v) (f.SetScaleBase or f.SetScale)(f, v) end
local function rawPlace(f, x, y)
	(f.ClearAllPointsBase or f.ClearAllPoints)(f);
	(f.SetPointBase or f.SetPoint)(f, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
end

-- The pet bar (10 slots) and possess bar (2 slots) belong on screen only with
-- a pet / while possessing. Re-applying an Edit Mode layout can leave them shown
-- empty, so put them away when they have no business being there.
local function tidyBars()
	if InCombatLockdown() then return end
	local pet = PetActionBar
	if pet and pet:IsShown() and not (UnitExists("pet") and PetHasActionBar and PetHasActionBar()) then rawHide(pet) end
	local pos = PossessActionBar or PossessBar
	if pos and pos:IsShown() and not (IsPossessBarVisible and IsPossessBarVisible()) then rawHide(pos) end
end
A.TidyBars = tidyBars

-- Bars Edit Mode doesn't manage (stance/pet on some clients): put where Line up said.
local placingTop = false
local function placeTopBars()
	if InCombatLockdown() or not A.db.topBars then return end
	placingTop = true
	for name, p in pairs(A.db.topBars) do
		local bar = _G[name]
		if bar then
			local k = UIParent:GetEffectiveScale() / bar:GetEffectiveScale()
			rawPlace(bar, p[1] * k, p[2] * k)
			if not bar.oxTopHooked then
				bar.oxTopHooked = true
				hooksecurefunc(bar, "SetPoint", function()
					if not placingTop then C_Timer.After(0, placeTopBars) end
				end)
			end
		end
	end
	placingTop = false
end
A.PlaceTopBars = placeTopBars

local function relayout()
	tidyBars()
	placeTopBars()
	if A.PlaceXPBar then A.PlaceXPBar() end
	if A.PlaceCooldowns then A.PlaceCooldowns() end
	if A.PlaceCastBar then A.PlaceCastBar() end
end

local function numPresets()
	local ok, n = pcall(function() return #EditModePresetLayoutManager:GetCopyOfPresetLayouts() end)
	return ok and n or 2
end

-- Returns true if the active Edit Mode layout took the size.
-- Writes Icon Size into the layout data itself (C_EditMode.GetLayouts/SaveLayouts);
-- applyLive shows it now, and Edit Mode applies it itself from the next load on.
local SYS_ACTIONBAR = Enum.EditModeSystem and Enum.EditModeSystem.ActionBar or 0
local SET_ICONSIZE  = Enum.EditModeActionBarSetting and Enum.EditModeActionBarSetting.IconSize or 3

local function toPct(v) return (v or 0) >= 50 and v or (50 + (v or 5) * 10) end
local function fromPct(old, pct) return (old or 0) >= 50 and pct or math.floor((pct - 50) / 10 + 0.5) end

-- Screen position (UIParent units) of a named point of a rect.
local function pointOf(pt, l, b, w, h)
	local x = pt:find("LEFT") and l or pt:find("RIGHT") and l + w or l + w / 2
	local y = pt:find("BOTTOM") and b or pt:find("TOP") and b + h or b + h / 2
	return x, y
end

local function rectOf(bar)
	local l, b, w, h = bar:GetRect()
	if not l or w <= 0 then return end
	local k = bar:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return l * k, b * k, w * k, h * k
end

-- Layout data helpers -------------------------------------------------------

-- Backups are shared by the account; a character's own layout is filed under that
-- character, since another one can have a layout with the same name.
local function backupKey(layout)
	local name = layout.layoutName or "?"
	local types = Enum and Enum.EditModeLayoutType
	if layout.layoutType == (types and types.Character or 2) then
		return (UnitGUID("player") or "?") .. " " .. name
	end
	return name
end

-- A copy of each layout as it was before OxUI's first write to it.
local function backupLayout(layout)
	local key = backupKey(layout)
	A.db.layoutBackup = A.db.layoutBackup or {}
	if not A.db.layoutBackup[key] then A.db.layoutBackup[key] = CopyTable(layout) end
end

-- The active custom layout, or nil plus a reason. Backed up first, as the callers
-- are about to change it; asIs: only looking.
local function activeLayout(asIs)
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts) then
		return nil, nil, "this client has no Edit Mode API; set Icon Size in Edit Mode by hand"
	end
	local info = C_EditMode.GetLayouts()
	local idx = info and info.activeLayout
	if not idx then return nil, nil, "couldn't read your Edit Mode layout" end
	local layout = info.layouts and info.layouts[idx - numPresets()]
	if idx <= numPresets() or not layout then
		return nil, nil, "your Edit Mode layout is a Blizzard preset, which can't be changed. In Edit Mode, copy it to a new layout, then try again."
	end
	if not asIs then backupLayout(layout) end
	return info, layout
end

-- The saved layout has something only a reload can show (a restored layout, a new bar
-- shape): the bars on screen don't match it, so nothing is lined up from them.
local reloadPending = false

-- Put the layout back the way it was before OxUI first wrote to it.
function A.RestoreEditLayout()
	if InCombatLockdown() then A.Print("can't change Edit Mode in combat.") return end
	local info, layout, why = activeLayout(true)
	if not info then A.Print(why) return end
	local saved = A.db.layoutBackup and A.db.layoutBackup[backupKey(layout)]
	if not saved then A.Print("no saved copy of this Edit Mode layout.") return end
	local idx = info.activeLayout - numPresets()
	info.layouts[idx] = CopyTable(saved)
	local ok, err = pcall(C_EditMode.SaveLayouts, info)
	if not ok then A.Print("Edit Mode refused: " .. tostring(err)) return end
	reloadPending = true
	A.db.layoutBackup[backupKey(layout)] = nil
	-- what Line up and move mode remembered belongs to the arrangement that's gone.
	-- (barsAligned stays: without it the bars would be lined up again at once)
	A.db.topBars, A.db.barsOffsetX, A.db.barBlock, A.db.barsHome = nil, nil, nil, nil
	if A.MarkReload then A.MarkReload() end
	A.Print("Edit Mode layout \"" .. tostring(layout.layoutName) .. "\" restored. Reload the UI to see it.")
end

-- Shows the layout's icon sizes and places on the bars now. Never through
-- EditModeManagerFrame:UpdateLayoutInfo: called from an addon, it taints every bar.
local function applyLive(layout)
	local bars = {}
	for _, bar in ipairs(allBars()) do
		if bar.system ~= nil and bar.systemIndex then bars[bar.system .. ":" .. bar.systemIndex] = bar end
	end
	for _, sys in ipairs(layout.systems or {}) do
		local bar = sys.system == SYS_ACTIONBAR and bars[sys.system .. ":" .. tostring(sys.systemIndex)]
		if bar then
			local scale
			for _, st in ipairs(sys.settings or {}) do
				if st.setting == SET_ICONSIZE then scale = toPct(st.value) / 100 end
			end
			-- the icon size is the scale of the button containers; the bar is as large as they are
			local first = bar.actionButtons and bar.actionButtons[1]
			local old = first and first.container and first.container:GetScale()
			if scale and old and old > 0 and math.abs(old - scale) > 0.001 then
				local w, h = bar:GetSize()
				for _, b in pairs(bar.actionButtons) do b.container:SetScale(scale) end
				bar:SetSize(w * scale / old, h * scale / old)
			end
			local at = sys.anchorInfo
			if at and not sys.isInDefaultPosition and not sys.anchorInfo2
				and at.point == "BOTTOMLEFT" and at.relativePoint == "BOTTOMLEFT" and at.relativeTo == "UIParent" then
				rawScale(bar, 1)
				rawPlace(bar, at.offsetX, at.offsetY)
			end
		end
	end
end

local function saveAndApply(info)
	local ok, err = pcall(C_EditMode.SaveLayouts, info)
	if not ok then return false, "Edit Mode refused the change: " .. tostring(err) end
	applyLive(info.layouts[info.activeLayout - numPresets()])
	-- Edit Mode itself still holds the old layout, and saving there would bring it back
	if A.MarkReload then A.MarkReload() end
	if not A.barsReloadSaid then
		A.barsReloadSaid = true
		A.Print("action bars changed. Reload the UI before you open Edit Mode.")
	end
	tidyBars()
	C_Timer.After(0.3, relayout)
	return true
end

-- Raid frames: their width and height are Edit Mode's, kept there as what is over the
-- smallest. Written to the layout only; Blizzard lays the frames out at the next load
-- (sized from here, its raid code would no longer be trusted in combat).
local RAID_MIN = { w = 72, h = 36 }
local function raidSystem(layout)
	local S, I = Enum.EditModeSystem or {}, Enum.EditModeUnitFrameSystemIndices or {}
	for _, sys in ipairs(layout and layout.systems or {}) do
		if sys.system == (S.UnitFrame or 3) and sys.systemIndex == (I.Raid or 5) then return sys end
	end
end
local function raidSetting(sys, which)
	local E = Enum.EditModeUnitFrameSetting or {}
	local id = which == "w" and (E.FrameWidth or 10) or which == "h" and (E.FrameHeight or 11)
	for _, st in ipairs(sys and sys.settings or {}) do if st.setting == id then return st end end
end

-- width, height; the smallest on a Blizzard preset, which can't be read here
function A.RaidSize()
	local _, layout = activeLayout(true)
	local sys = raidSystem(layout)
	local w, h = raidSetting(sys, "w"), raidSetting(sys, "h")
	return RAID_MIN.w + (w and w.value or 0), RAID_MIN.h + (h and h.value or 0)
end

-- which: "w" or "h". True if Edit Mode took it.
function A.SetRaidSize(which, v)
	if InCombatLockdown() then A.Print("can't change Edit Mode in combat.") return false end
	local info, layout, why = activeLayout()
	if not info then A.Print(why) return false end
	local st = raidSetting(raidSystem(layout), which)
	if not st then A.Print("no raid frames in your Edit Mode layout.") return false end
	st.value = v - RAID_MIN[which]
	local ok, err = pcall(C_EditMode.SaveLayouts, info)
	if not ok then A.Print("Edit Mode refused the change: " .. tostring(err)) return false end
	return true
end

---------------------------------------------------------------------------
-- Line up: a fixed arrangement built from the bars' current sizes and order,
-- never from earlier positions, so pressing it again can't drift.
--   * wide bars (rows) stack bottom-up in their current vertical order,
--     centered, a small even gap apart
--   * compact blocks (e.g. 3x4 side bars) sit left/right of the stack, by
--     which side they are on now, bottom-aligned with it, outward in order
--   * the stance bar (paladin auras, forms, stances) sits on top of the stack
--     at its left edge, the pet bar on top at its right edge
-- Only the bars along the bottom of the screen take part. In OxUI's own layout, so do
-- the others while they are where Blizzard starts them (JOIN).
---------------------------------------------------------------------------
local ROW_GAP, SIDE_GAP = 3, 6
local OWN = "OxUI"   -- the name of that layout

-- Action Bars 6, 7 and 8 become more rows, 5 and 4 the blocks left and right of them.
local JOIN = { MultiBar5 = "row", MultiBar6 = "row", MultiBar7 = "row", MultiBarLeft = "left", MultiBarRight = "right" }
local function joins(bar, sys, layout)
	return layout.layoutName == OWN and sys.isInDefaultPosition and JOIN[bar:GetName() or ""] or nil
end

function A.LineUpBars(quiet)
	local function fail(msg) if not quiet then A.Print(msg) end return false end
	if InCombatLockdown() then return fail("can't do that in combat") end
	if reloadPending then return fail("reload the UI first") end
	local info, layout, why = activeLayout()
	if not info then return fail(why) end

	local byIndex = {}
	for _, bar in ipairs(allBars()) do
		if bar.systemIndex and bar:GetName() then byIndex[bar.systemIndex] = bar end
	end

	local rows, blocks, sysOf, tops = {}, {}, {}, {}
	local TOP = {}
	if stanceBar() then TOP[stanceBar()] = "left" end
	if petBar() then TOP[petBar()] = "right" end
	local minB, sumX, n = nil, 0, 0
	for _, sys in ipairs(layout.systems or {}) do
		local bar = sys.system == SYS_ACTIONBAR and byIndex[sys.systemIndex]
		if bar and bar:IsShown() then
			local l, b, w, h = rectOf(bar)
			local inBlock = A.db.barBlock and bar:GetName() and A.db.barBlock[bar:GetName()]
			local join = joins(bar, sys, layout)
			if l and (b < UIParent:GetHeight() * 0.35 or inBlock or join) then
				local e = { bar = bar, l = l, b = b, w = w, h = h, cx = l + w / 2, index = sys.systemIndex, new = sys.isInDefaultPosition }
				if join and not TOP[bar] then
					sysOf[bar] = sys
					if join == "row" then
						rows[#rows + 1] = e
					else
						e.cx = join == "left" and -1e5 or 1e5
						blocks[#blocks + 1] = e
					end
				elseif not TOP[bar] and h > w * 2 and sys.isInDefaultPosition then
					-- a column still at the screen's edge: not part of this
				elseif TOP[bar] then
					sysOf[bar] = sys
				else
					sysOf[bar] = sys
					if w >= h * 2 then rows[#rows + 1] = e else blocks[#blocks + 1] = e end
					minB = math.min(minB or b, b)
					if w >= h * 2 then sumX, n = sumX + e.cx, n + 1 end
				end
			end
		end
	end
	if #rows == 0 or not minB or n == 0 then return fail("no action bars along the bottom to line up") end

	-- rows: main bar first, then by current height on screen
	local main = MainActionBar or MainMenuBar
	table.sort(rows, function(x, y)
		if x.bar == main then return true elseif y.bar == main then return false end
		return x.b < y.b
	end)
	-- in OxUI's layout a bar not placed yet goes above the lower-numbered ones
	if layout.layoutName == OWN then
		local old, new = {}, {}
		for _, r in ipairs(rows) do table.insert((r.new and r.bar ~= main) and new or old, r) end
		table.sort(new, function(x, y) return x.index < y.index end)
		for _, r in ipairs(new) do
			local at = 1
			for i, o in ipairs(old) do if o.index < r.index then at = i + 1 end end
			table.insert(old, at, r)
		end
		rows = old
	end
	local cx = sumX / n
	-- clear of the experience bar below
	minB = math.max(minB, A.XPBarTop and A.XPBarTop() or 0)
	local y, stackW = minB, 0
	local placed = {}
	for _, r in ipairs(rows) do
		placed[r.bar] = { cx - r.w / 2, y }
		y = y + r.h + ROW_GAP
		stackW = math.max(stackW, r.w)
	end

	-- stance bar / pet bar: on top of the stack, at its left / right edge. Found by
	-- their buttons; if Edit Mode doesn't manage one, it is placed directly.
	local oldTop = A.db.topBars
	A.db.topBars = {}
	for bar, side in pairs(TOP) do
		local l, b, w, h = rectOf(bar)
		if l and bar:IsShown() then
			local x = side == "left" and (cx - stackW / 2) or (cx + stackW / 2 - w)
			local sys
			for _, s2 in ipairs(layout.systems or {}) do
				if bar.system ~= nil and s2.system == bar.system and s2.systemIndex == bar.systemIndex then sys = s2 end
			end
			if sys then
				sysOf[bar] = sys
				placed[bar] = { x, y }
			elseif bar:GetName() then
				A.db.topBars[bar:GetName()] = { math.floor(x + 0.5), math.floor(y + 0.5) }
			end
		end
	end

	-- blocks: left or right of the stack, nearest first
	table.sort(blocks, function(x, y2) return math.abs(x.cx - cx) < math.abs(y2.cx - cx) end)
	local leftEdge, rightEdge = cx - stackW / 2, cx + stackW / 2
	for _, bl in ipairs(blocks) do
		if bl.cx < cx then
			leftEdge = leftEdge - SIDE_GAP - bl.w
			placed[bl.bar] = { leftEdge, minB }
		else
			placed[bl.bar] = { rightEdge + SIDE_GAP, minB }
			rightEdge = rightEdge + SIDE_GAP + bl.w
		end
	end

	-- center the whole arrangement (side blocks included) on the screen; the
	-- rows' old center only decided which side each block goes to
	local shift = UIParent:GetWidth() / 2 + (A.db.barsOffsetX or 0) - (leftEdge + rightEdge) / 2   -- moved sideways in move mode
	for _, p in pairs(placed) do p[1] = p[1] + shift end
	for _, p in pairs(A.db.topBars) do p[1] = math.floor(p[1] + shift + 0.5) end

	for bar, p in pairs(placed) do
		local sys = sysOf[bar]
		sys.anchorInfo = { point = "BOTTOMLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT",
		                   offsetX = math.floor(p[1] + 0.5), offsetY = math.floor(p[2] + 0.5) }
		sys.anchorInfo2 = nil
		sys.isInDefaultPosition = false
	end
	local ok, err = saveAndApply(info)
	if not ok then A.db.topBars = oldTop return fail(err) end
	return true
end

---------------------------------------------------------------------------
-- Move mode: the bars along the bottom move as one block. The new spot is
-- written into the Edit Mode layout (like Line up), so Blizzard keeps it; the
-- sideways offset is remembered so Line up keeps it too.
---------------------------------------------------------------------------
-- The block: bars in the bottom part of the screen, plus the ones that were
-- there when moving started (so a block moved up stays one block).
local function blockBars()
	local t, seen = {}, {}
	local names = A.db.barBlock or {}
	for _, bar in ipairs(allBars()) do
		local l, b = rectOf(bar)
		local inBlock = bar:GetName() and names[bar:GetName()]
		if l and bar:IsShown() and (b < UIParent:GetHeight() * 0.35 or inBlock) and not seen[bar] then
			seen[bar] = true
			t[#t + 1] = bar
		end
	end
	return t
end

local function blockRect()
	local minL, minB, maxR, maxT
	for _, bar in ipairs(blockBars()) do
		local l, b, w, h = rectOf(bar)
		minL, minB = math.min(minL or l, l), math.min(minB or b, b)
		maxR, maxT = math.max(maxR or l + w, l + w), math.max(maxT or b + h, b + h)
	end
	if not minL then return end
	return minL, minB, maxR - minL, maxT - minB
end

-- Move every bar of the block by dx, dy (UIParent units).
function A.ShiftBars(dx, dy)
	if InCombatLockdown() then return false end
	if reloadPending then A.Print("reload the UI first") return false end
	local info, layout, why = activeLayout()
	if not info then A.Print(why) return false end
	local byIndex = {}
	for _, bar in ipairs(allBars()) do
		if bar.systemIndex then byIndex[bar.systemIndex] = bar end
	end
	local set = {}
	for _, bar in ipairs(blockBars()) do set[bar] = true end
	for _, sys in ipairs(layout.systems or {}) do
		local bar = sys.system == SYS_ACTIONBAR and byIndex[sys.systemIndex]
		if bar and set[bar] then
			local l, b = rectOf(bar)
			if l then
				sys.anchorInfo = { point = "BOTTOMLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT",
				                   offsetX = math.floor(l + dx + 0.5), offsetY = math.floor(b + dy + 0.5) }
				sys.anchorInfo2 = nil
				sys.isInDefaultPosition = false
			end
		end
	end
	-- saving places the top bars too, so the new spots go in first, and back out
	-- if Edit Mode refuses
	local oldTop, oldX = A.db.topBars, A.db.barsOffsetX
	if oldTop then
		A.db.topBars = {}
		for name, p in pairs(oldTop) do
			A.db.topBars[name] = { math.floor(p[1] + dx + 0.5), math.floor(p[2] + dy + 0.5) }
		end
	end
	A.db.barsOffsetX = (oldX or 0) + dx
	local ok, err = saveAndApply(info)
	if not ok then
		A.db.topBars, A.db.barsOffsetX = oldTop, oldX
		A.Print(err)
	end
	return ok
end

local proxy, shifting
local function placeProxy()
	if not proxy or shifting then return end
	local l, b, w, h = blockRect()
	if not l then proxy:Hide() return end
	proxy:ClearAllPoints()
	proxy:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
	proxy:SetSize(w, h)
	proxy.l, proxy.top, proxy.w, proxy.h = l, b + h, w, h
end

local function after(fn)
	shifting = true
	C_Timer.After(0.5, function() shifting = false; placeProxy(); if fn then fn() end end)
end

local function registerBarsMover()
	proxy = CreateFrame("Frame", "OxUIBarsMover", UIParent)
	proxy:SetSize(10, 10)
	A.RegisterMover({
		key = "actionbars", label = "Action bars", target = proxy,
		enabled = function() return not (EditModeManagerFrame and EditModeManagerFrame:IsShown()) end,
		onUnlock = function()
			-- remember which bars make up the block, so it stays one even when moved up
			A.db.barBlock = {}
			for _, bar in ipairs(blockBars()) do if bar:GetName() then A.db.barBlock[bar:GetName()] = true end end
			if not A.db.barsHome then
				local _, b = blockRect()
				A.db.barsHome = b   -- where the bottom started, for reset
			end
			placeProxy()
		end,
		place = placeProxy,
		save = function(p)
			-- p: the proxy's new top-left from the screen center (already snapped)
			local W, H = UIParent:GetWidth(), UIParent:GetHeight()
			local newL, newTop = p[4] + W / 2, p[5] + H / 2
			-- the block's middle snaps onto the screen's middle line when close
			local mid = newL + proxy.w / 2 - W / 2
			if math.abs(mid) < 24 then newL = W / 2 - proxy.w / 2 end
			local dx, dy = newL - proxy.l, newTop - proxy.top
			if math.abs(dx) < 0.5 and math.abs(dy) < 0.5 then return end
			if A.ShiftBars(dx, dy) then after() end
		end,
		reset = function()
			local l, b, w = blockRect()
			if not l then return end
			local dx = UIParent:GetWidth() / 2 - (l + w / 2)
			local dy = A.db.barsHome and (A.db.barsHome - b) or 0
			if A.ShiftBars(dx, dy) then A.db.barsOffsetX = 0; after() end
		end,
	})
end

-- Size: Edit Mode's Icon Size on every action bar, then line the bars up at
-- the new size. Returns true if Edit Mode took it.
function A.SetBarSize(pct, quiet)
	local function fail(msg) if not quiet then A.Print(msg) end return false end
	pct = math.max(50, math.min(200, math.floor(pct / 10) * 10))   -- Edit Mode steps of 10
	if InCombatLockdown() then return fail("can't do that in combat") end
	if reloadPending then return fail("reload the UI first") end
	local info, layout, why = activeLayout()
	if not info then return fail(why) end
	local n = 0
	for _, sys in ipairs(layout.systems or {}) do
		if sys.system == SYS_ACTIONBAR then
			for _, st in ipairs(sys.settings or {}) do
				if st.setting == SET_ICONSIZE then st.value = fromPct(st.value, pct); n = n + 1 end
			end
		end
	end
	if n == 0 then return fail("no action bar Icon Size found in your Edit Mode layout") end
	local ok, err = saveAndApply(info)
	if not ok then return fail(err) end
	-- the bars have their new size on the next frame: line them up then
	C_Timer.After(0.15, function() A.LineUpBars(true) end)
	return true
end

---------------------------------------------------------------------------
-- OxUI's own layout. Blizzard's presets can't be changed, and a new character
-- starts on one: it gets a copy of the preset, without the bar art and with a
-- larger chat in the corner. Once per character; picking another layout in Edit Mode later stays.
---------------------------------------------------------------------------
local function setSetting(sys, setting, value)
	for _, st in ipairs(sys.settings or {}) do
		if st.setting == setting then st.value = value end
	end
end

-- Bars 4 and 5 as blocks of three columns, as tall as four rows. True if that changed them.
local SIDE_ROWS = 3
local function shapeSide(sys)
	local E = Enum.EditModeActionBarSetting
	if not E then return false end
	for _, st in ipairs(sys.settings or {}) do
		if st.setting == E.NumRows and st.value ~= SIDE_ROWS then
			setSetting(sys, E.Orientation, 1)
			setSetting(sys, E.NumRows, SIDE_ROWS)
			setSetting(sys, E.IconPadding, 4)
			return true
		end
	end
	return false
end

local function dressLayout(layout)
	local S, E = Enum.EditModeSystem or {}, Enum
	local pct = math.floor((A.db.barScale or 0.7) * 10 + 0.5) * 10
	for _, sys in ipairs(layout.systems or {}) do
		if sys.system == SYS_ACTIONBAR then
			for _, st in ipairs(sys.settings or {}) do
				if st.setting == SET_ICONSIZE then st.value = fromPct(st.value, pct) end
			end
			if E.EditModeActionBarSetting then setSetting(sys, E.EditModeActionBarSetting.HideBarArt, 1) end
			for _, bar in ipairs({ MultiBarLeft or false, MultiBarRight or false }) do
				if bar and bar.systemIndex == sys.systemIndex then shapeSide(sys) end
			end
		elseif S.MainActionBarEndCap and sys.system == S.MainActionBarEndCap then
			if E.EditModeMainActionBarEndCapSetting then setSetting(sys, E.EditModeMainActionBarEndCapSetting.Hidden, 1) end
		elseif S.ChatFrame and sys.system == S.ChatFrame and A.db.modules.chat ~= false then
			local c = E.EditModeChatFrameSetting
			if c then
				setSetting(sys, c.WidthHundreds, 5); setSetting(sys, c.WidthTensAndOnes, 20)
				setSetting(sys, c.HeightHundreds, 3); setSetting(sys, c.HeightTensAndOnes, 15)
			end
			-- the bottom left corner, with room for the side buttons and the input box
			sys.anchorInfo = { point = "BOTTOMLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT", offsetX = 40, offsetY = 35 }
			sys.anchorInfo2 = nil
			sys.isInDefaultPosition = false
		end
	end
end

-- Puts this character on OxUI's layout, made first if the account has none. Returns
-- true, and whether it was made now.
local function useOwnLayout(info)
	local types = Enum.EditModeLayoutType or { Account = 1, Character = 2 }
	local presets, account, char = numPresets(), 0, 0
	for i, l in ipairs(info.layouts) do
		if l.layoutName == OWN then C_EditMode.SetActiveLayout(presets + i) return true, false end
		if l.layoutType == types.Account then account = account + 1 else char = char + 1 end
	end
	local max = Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
	local kind, at
	if account < max then kind, at = types.Account, account + 1
	elseif char < max then kind, at = types.Character, #info.layouts + 1
	else return false end
	local layout = EditModePresetLayoutManager:GetCopyOfPresetLayouts()[info.activeLayout]
	if not layout then return false end
	layout.layoutIndex = nil
	layout.layoutName, layout.layoutType = OWN, kind
	dressLayout(layout)
	table.insert(info.layouts, at, layout)   -- the account's layouts come before the character's
	C_EditMode.SaveLayouts(info)
	C_EditMode.OnLayoutAdded(presets + at, true, false)
	if C_EditMode.GetLayouts().activeLayout ~= presets + at then C_EditMode.SetActiveLayout(presets + at) end
	return true, true
end

local function firstSetup()
	if A.char.barsSetup or InCombatLockdown() then return end
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and C_EditMode.OnLayoutAdded) then return end
	local info = C_EditMode.GetLayouts()
	if not (info and info.activeLayout and info.layouts) then return end
	if info.activeLayout > numPresets() then
		-- a layout of the player's own: the size and one line up, once per account
		if not A.db.barsAligned then
			if not A.SetBarSize(math.floor((A.db.barScale or 0.7) * 100 + 0.5), true) then return end
			A.db.barsAligned = true
		end
		A.char.barsSetup = true
		return
	end
	A.char.barsSetup = true   -- tried once, whatever comes of it
	local ok, used, made = pcall(useOwnLayout, info)
	if not ok then A.LogError("Edit Mode layout", used) end
	if not ok or not used then
		A.Print("couldn't make an Edit Mode layout. Make one in Edit Mode, then press Line up bars in /ox.")
		return
	end
	A.db.barsAligned = true
	C_Timer.After(0.3, function()
		if made then A.LineUpBars(true) end
		relayout()
	end)
	A.Print("this character now uses the \"" .. OWN .. "\" Edit Mode layout. You can pick another in Edit Mode.")
end

-- A bar that shows up later (forms, a pet, one more bar switched on) joins the others
-- in OxUI's layout, if it is still where Blizzard put it.
local lineUps = 0
local lookedAt = {}   -- bars found in place since the layouts last changed: reading them is over 1 MB
local function lineUpNew()
	local unseen = false
	for _, bar in ipairs(allBars()) do unseen = unseen or bar:IsShown() and not lookedAt[bar] end
	if not unseen then return end
	if reloadPending or lineUps >= 20 or InCombatLockdown() or (EditModeManagerFrame and EditModeManagerFrame:IsShown()) then return end
	local info, layout = activeLayout(true)
	local function seen()
		for _, bar in ipairs(allBars()) do
			if bar:IsShown() and select(2, rectOf(bar)) then lookedAt[bar] = true end
		end
	end
	if not info or layout.layoutName ~= OWN then seen() return end
	local new, shaped = false, false
	for _, bar in ipairs(allBars()) do
		if bar:IsShown() and bar.systemIndex then
			local _, b, w, h = rectOf(bar)
			for _, sys in ipairs(layout.systems or {}) do
				if b and sys.system == SYS_ACTIONBAR and sys.systemIndex == bar.systemIndex and sys.isInDefaultPosition
					and (joins(bar, sys, layout)
						or (w >= h * 2 or bar == stanceBar() or bar == petBar()) and b < UIParent:GetHeight() * 0.35) then
					new = true
					local side = joins(bar, sys, layout)
					if (side == "left" or side == "right") and shapeSide(sys) then shaped = true end
				end
			end
		end
	end
	if not new then seen() return end
	lineUps = lineUps + 1   -- a stop, should Edit Mode keep putting a bar back
	if not shaped then A.LineUpBars(true) return end
	-- their new shape first; it shows after a reload, and then they get their places
	if pcall(C_EditMode.SaveLayouts, info) then
		reloadPending = true
		if A.MarkReload then A.MarkReload() end
		A.Print("reload the UI to put the new side bar in place.")
	end
end
local newBarSoon
local function barShown()
	if newBarSoon then return end
	newBarSoon = true
	C_Timer.After(0.5, function() newBarSoon = nil; lineUpNew() end)
end

-- Top edge and center of the bars along the bottom (UIParent units), for the cast bar.
function A.ActionBarsTop()
	local ui = UIParent:GetEffectiveScale()
	local top, minL, maxR
	for _, bar in ipairs(allBars()) do
		if bar:IsShown() then
			local l, b, w, h = bar:GetRect()
			if l and w > 0 then
				local k = bar:GetEffectiveScale() / ui
				local inBlock = A.db.barBlock and bar:GetName() and A.db.barBlock[bar:GetName()]
				if b * k < UIParent:GetHeight() * 0.35 or inBlock then
					top = math.max(top or 0, (b + h) * k)
					minL = math.min(minL or l * k, l * k)
					maxR = math.max(maxR or (l + w) * k, (l + w) * k)
				end
			end
		end
	end
	return top, minL and (minL + maxR) / 2
end

-- text sizes on every skinned button (font strings: allowed in combat too)
local function liveText()
	local hk, ct = A.FS(A.Tune("ab.hotkey")), A.FS(A.Tune("ab.count"))
	for btn in pairs(skinned) do
		if btn.oxHotKey then btn.oxHotKey:SetFont(A.FONT_BODY, hk, "OUTLINE") end
		if btn.oxCount then btn.oxCount:SetFont(A.FONT_BODY, ct, "OUTLINE") end
	end
end
-- the gaps are Line up's: lined up before, line up again with them (out of
-- combat; otherwise they apply at the next Line up)
local function liveGaps()
	ROW_GAP, SIDE_GAP = A.Tune("ab.rowGap"), A.Tune("ab.sideGap")
	if next(skinned) and A.db.barsAligned and not InCombatLockdown() then A.LineUpBars(true) end
end
A.Tunable("Action bars", "ab.hotkey", "Keybind text size", 14, 8, 22, 1, { live = liveText })
A.Tunable("Action bars", "ab.count", "Charge / count text size", 12, 8, 20, 1, { live = liveText })
A.Tunable("Action bars", "ab.rowGap", "Gap between bar rows", 3, 0, 20, 1, { fmt = A.PX, live = liveGaps })
A.Tunable("Action bars", "ab.sideGap", "Gap to the side bars", 6, 0, 40, 1, { fmt = A.PX, live = liveGaps })

A.Module("actionbars", function()
	ROW_GAP, SIDE_GAP = A.Tune("ab.rowGap"), A.Tune("ab.sideGap")
	local function go()
		skinAll()
		-- undo the scale earlier versions forced on the bars
		for _, bar in ipairs(allBars()) do
			if math.abs(bar:GetScale() - 1) > 0.001 then rawScale(bar, 1) end
		end
		local sizer = CreateFrame("Frame")
		sizer:RegisterEvent("PLAYER_ENTERING_WORLD")
		sizer:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
		sizer:RegisterEvent("PLAYER_REGEN_ENABLED")
		for _, bar in ipairs(allBars()) do bar:HookScript("OnShow", barShown) end
		sizer:SetScript("OnEvent", function(_, e)
			if e == "PLAYER_REGEN_ENABLED" then firstSetup(); barShown() return end
			wipe(lookedAt)
			if not A.char.barsSetup then C_Timer.After(1, firstSetup) else barShown() end
			relayout()
			C_Timer.After(0.5, relayout)
		end)
		if EditModeManagerFrame then EditModeManagerFrame:HookScript("OnHide", function() wipe(lookedAt); C_Timer.After(0.2, relayout); barShown() end) end
		registerBarsMover()
		local ev = CreateFrame("Frame")
		ev:RegisterEvent("UPDATE_BINDINGS")
		ev:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
		ev:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
		ev:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
		ev:RegisterEvent("PLAYER_ENTERING_WORLD")
		ev:SetScript("OnEvent", function(_, e, slot)
			-- one slot changed: only its buttons (0 means all of them)
			local one = e == "ACTIONBAR_SLOT_CHANGED" and slot and slot ~= 0 and slot
			for btn in pairs(skinned) do
				if not one or btn.action == one then shortHotkey(btn); paintEmpty(btn) end
			end
		end)
	end
	if InCombatLockdown() then
		local w = CreateFrame("Frame")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); go() end)
	else
		go()
	end
end)
