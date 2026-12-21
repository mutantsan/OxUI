-- OxUI Options: an "OxUI" button in the Esc menu opens this window
-- (so does /ox). Groups down the left (General, Action bars, Cast bar, ...);
-- each group's page has its on/off switch first, then its own settings and tools.

local _, A = ...


local win, reloadBtn
local pending = false

local function markReload()
	pending = true
	if reloadBtn then reloadBtn.glow:Show() end
end

---------------------------------------------------------------------------
-- Widgets in the OxUI style
---------------------------------------------------------------------------
local function heading(parent, text)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_TITLE, 15, "")
	fs:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	fs:SetText(text)
	local rule = parent:CreateTexture(nil, "ARTWORK")
	rule:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.8)
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
	rule:SetWidth(150)
	return fs
end

local function button(parent, text, width, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, 24)
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetPoint("TOPLEFT", 2, -2)
	bg:SetPoint("BOTTOMRIGHT", -2, 2)
	bg:SetTexture(A.PARCHMENT)
	local fr = A.Frame(b, 8, true)
	fr:SetAllPoints()
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", 3, -3)
	hl:SetPoint("BOTTOMRIGHT", -3, 3)
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
	b.glow = b:CreateTexture(nil, "ARTWORK")
	b.glow:SetPoint("TOPLEFT", 3, -3)
	b.glow:SetPoint("BOTTOMRIGHT", -3, 3)
	b.glow:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.3)
	b.glow:Hide()
	local fs = b:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, 11, "")
	fs:SetPoint("CENTER", 0, 0)
	A.Ink(fs)
	fs:SetText(text)
	b.label = fs
	b:SetScript("OnClick", onClick)
	b:SetScript("OnMouseDown", function() fs:SetPoint("CENTER", 1, -1) end)
	b:SetScript("OnMouseUp", function() fs:SetPoint("CENTER", 0, 0) end)
	return b
end

local checks = {}
local refreshAll   -- every widget and sidebar mark, after any change (defined with the window)
local function check(parent, text, get, set, note)
	local c = CreateFrame("Button", nil, parent)
	c:SetSize(300, 20)
	local box = CreateFrame("Frame", nil, c)
	box:SetSize(18, 18)
	box:SetPoint("LEFT")
	local bg = box:CreateTexture(nil, "BACKGROUND")
	bg:SetPoint("TOPLEFT", 2, -2)
	bg:SetPoint("BOTTOMRIGHT", -2, 2)
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local fr = A.Frame(box, 7, true)
	fr:SetAllPoints()
	local tick = box:CreateTexture(nil, "OVERLAY")
	tick:SetPoint("CENTER", 1, 0)
	tick:SetSize(20, 20)
	tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
	tick:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	local fs = c:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, 12, "")
	fs:SetPoint("LEFT", box, "RIGHT", 7, 0)
	fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	fs:SetText(text)
	local hl = c:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.08)
	c.refresh = function() tick:SetShown(get() and true or false) end
	c:SetScript("OnClick", function()
		set(not get())
		if refreshAll then refreshAll() else c.refresh() end
	end)
	if note then
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(text, A.C.amber[1], A.C.amber[2], A.C.amber[3])
			GameTooltip:AddLine(note, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", GameTooltip_Hide)
	end
	checks[#checks + 1] = c
	return c
end

---------------------------------------------------------------------------
-- Slider in the OxUI style: dark trough, amber fill, diamond thumb.
---------------------------------------------------------------------------
local sliders = {}
-- With `onRelease`, set() runs once when the mouse lets go, not on every step.
local function slider(parent, text, lo, hi, step, get, set, fmt, onRelease)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(300, 40)
	local label = holder:CreateFontString(nil, "OVERLAY")
	label:SetFont(A.FONT_BODY, 12, "")
	label:SetPoint("TOPLEFT")
	label:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	label:SetText(text)
	local value = holder:CreateFontString(nil, "OVERLAY")
	value:SetFont(A.FONT_BODY, 12, "")
	value:SetPoint("TOPRIGHT", -40, 0)
	value:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])

	local sl = CreateFrame("Slider", nil, holder)
	sl:SetOrientation("HORIZONTAL")
	sl:SetPoint("TOPLEFT", 4, -20)
	sl:SetPoint("TOPRIGHT", -44, -20)
	sl:SetHeight(14)
	sl:SetMinMaxValues(lo, hi)
	sl:SetValueStep(step)
	sl:SetObeyStepOnDrag(true)
	local trough = sl:CreateTexture(nil, "BACKGROUND")
	trough:SetPoint("LEFT"); trough:SetPoint("RIGHT")
	trough:SetHeight(6)
	trough:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local fr = A.Frame(sl, 6, true)
	fr:SetPoint("TOPLEFT", trough, "TOPLEFT", -2, 2)
	fr:SetPoint("BOTTOMRIGHT", trough, "BOTTOMRIGHT", 2, -2)
	local fill = sl:CreateTexture(nil, "ARTWORK")
	fill:SetPoint("LEFT", trough, "LEFT")
	fill:SetHeight(6)
	fill:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.8)
	local thumb = sl:CreateTexture(nil, "OVERLAY")
	thumb:SetSize(12, 12)
	thumb:SetColorTexture(1, 0.86, 0.5, 1)
	thumb:SetRotation(math.rad(45))
	sl:SetThumbTexture(thumb)

	local function show(v)
		value:SetText(fmt and fmt(v) or tostring(v))
		local w = sl:GetWidth()
		fill:SetWidth(math.max(1, w * (v - lo) / (hi - lo)))
	end
	local quiet, last = false, nil
	sl:SetScript("OnValueChanged", function(_, v)
		v = math.floor(v / step + 0.5) * step
		show(v)
		last = v
		if not quiet and not onRelease then set(v) end
	end)
	if onRelease then
		sl:SetScript("OnMouseUp", function()
			if last and last ~= get() then set(last) end
		end)
	end
	holder.refresh = function()
		quiet = true
		sl:SetValue(get())
		quiet = false
		show(get())
	end
	sl:SetScript("OnSizeChanged", function() show(get()) end)
	sliders[#sliders + 1] = holder
	return holder
end

local function note(parent, text)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, 10, "")
	fs:SetWidth(320)
	fs:SetJustifyH("LEFT")
	fs:SetTextColor(0.75, 0.80, 0.72)
	fs:SetText(text)
	return fs
end

---------------------------------------------------------------------------
-- Groups. Each entry: a part key (its on/off switch, nil for General),
-- then a list of items: check / slider / button / note.
---------------------------------------------------------------------------
local moving = false
---------------------------------------------------------------------------
-- Dropdown: a button showing the current choice; click opens the list below.
-- options = { { key, label }, ... }
---------------------------------------------------------------------------
local choices = {}
local function choice(parent, text, options, get, set)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(300, 52)
	local label = holder:CreateFontString(nil, "OVERLAY")
	label:SetFont(A.FONT_BODY, 12, "")
	label:SetPoint("TOPLEFT")
	label:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	label:SetText(text)

	local function labelOf(key)
		for _, o in ipairs(options) do if o[1] == key then return o[2] end end
		return tostring(key)
	end

	local list
	local box = button(holder, "", 220, function()
		if list:IsShown() then list:Hide() else list:Show() end
	end)
	box:SetPoint("TOPLEFT", 0, -20)
	box.label:ClearAllPoints()
	box.label:SetPoint("LEFT", 10, 0)
	local arrow = box:CreateFontString(nil, "OVERLAY")
	arrow:SetFont(A.FONT_BODY, 11, "")
	arrow:SetPoint("RIGHT", -10, 0)
	A.Ink(arrow)
	arrow:SetText("v")

	list = CreateFrame("Frame", nil, box)
	list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -2)
	list:SetSize(220, #options * 22 + 8)
	list:SetFrameStrata("FULLSCREEN_DIALOG")
	local bg = A.Panel(list, 0.98)
	bg:SetAllPoints()
	A.Wrap(list, list, 10, true)
	list:Hide()
	list:EnableMouse(true)
	for i, o in ipairs(options) do
		local row = CreateFrame("Button", nil, list)
		row:SetSize(212, 22)
		row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
		local fs = row:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_BODY, 11, "")
		fs:SetPoint("LEFT", 8, 0)
		fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		fs:SetText(o[2])
		local hl = row:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
		row:SetScript("OnClick", function()
			list:Hide()
			if o[1] ~= get() then set(o[1]) end
			holder.refresh()
		end)
	end

	holder.refresh = function() box.label:SetText(labelOf(get())) end
	holder:SetScript("OnHide", function() list:Hide() end)
	choices[#choices + 1] = holder
	return holder
end

local moveButtons = {}
local function toggleMove()
	if InCombatLockdown() then A.Print("not in combat") return end
	A.MoveMode(A.moving and "lock" or "unlock")
end
-- the move mode's own Lock button and combat lock it too: keep the labels in step
function A.OnMoveMode(on)
	moving = on
	for _, b in ipairs(moveButtons) do b.label:SetText(on and "Lock frames" or "Move frames") end
end
local function resetPositions()
	if InCombatLockdown() then return end
	if A.MoveMode then A.MoveMode("reset") end
end

local function npRefresh() if A.NameplatesRefresh then A.NameplatesRefresh() end end

local function refreshBars() if A.RefreshActionButtons then A.RefreshActionButtons() end end

local GROUPS
GROUPS = {
	{ name = "Modules", items = function()
		-- every part of OxUI; the same switches as on each part's own page
		local names = {}
		for _, g in ipairs(GROUPS) do
			if g.part then names[g.part] = g.name end
		end
		names.meter = names.meter or "Damage meter tab"
		names.raidframes = names.raidframes or "Raid frames"
		local list = {}
		for _, m in ipairs(A.modules) do
			list[#list + 1] = { key = m.name, label = names[m.name] or (m.name:gsub("^%l", string.upper)) }
		end
		table.sort(list, function(a, b) return a.label:lower() < b.label:lower() end)
		local items = {}
		for _, m in ipairs(list) do
			local key = m.key
			items[#items + 1] = { "check", m.label,
				function() return A.db.modules[key] ~= false end,
				function(v) A.db.modules[key] = v; markReload() end,
				"Takes effect after reloading the UI." }
		end
		return items
	end },
	{ name = "General", items = {
		{ "button", "Show hidden frames", function() wipe(A.db.hidden); markReload() end },
	} },
	{ name = "Hide anything", items = function()   -- built when the window opens (needs saved settings)
		local items = {
		}
		for _, e in ipairs(A.HIDEABLE or {}) do
			if e.section then
				items[#items + 1] = { "heading", e.section }
			else
				items[#items + 1] = { "check", e.label,
					e.get or function() return A.Hidden(e.key) end,
					function(v)
						if e.set then e.set(v) else A.db.hide[e.key] = v and true or false end
						if e.key == "daynight" and not v then wipe(A.db.dayNightPaths) end
						if v and e.frames then
							A.ApplyHides()   -- gone right away
						elseif e.key == "errors" then
							A.ApplyHides()   -- an event switch, no reload needed
						else
							markReload()     -- coming back, or read by its part at load
						end
					end, e.tip }
			end
		end
		-- whatever you hid by hovering it (/ox hide)
		items[#items + 1] = { "heading", "Hidden with /ox hide" }
		local any = false
		for path in pairs(A.db and A.db.hidden or {}) do
			any = true
			items[#items + 1] = { "check", path,
				function() return A.db.hidden[path] == true end,
				function(v) A.db.hidden[path] = v or nil; markReload() end,
				"Untick to bring it back (after a reload)." }
		end
		if not any then items[#items + 1] = { "note", "Nothing hidden with /ox hide yet." } end
		return items
	end },
	{ name = "Style", items = {
		{ "choice", "Look", function()
			local o = {}
			for _, st in ipairs(A.STYLES) do o[#o + 1] = { st.key, st.name } end
			return o
		end, function() return A.Style() end, function(v) A.db.style = v; markReload() end },
	} },
	{ name = "Action bars", part = "actionbars", items = {
		{ "slider", "Size (Edit Mode icon size)", 50, 200, 10, function() return math.floor((A.db.barScale or 0.7) * 10 + 0.5) * 10 end,
			function(v)
				if A.SetBarSize and A.SetBarSize(v) then A.db.barScale = v / 100 end
			end, function(v) return v .. "%" end, true },
		{ "check", "Show empty slots", function() return A.db.showEmpty ~= false end,
			function(v) A.db.showEmpty = v; refreshBars() end,
			"Empty slots are drawn faded; off, they are invisible (you can still drag spells onto them)." },
		{ "check", "Show keybinds", function() return A.db.showKeybinds ~= false end,
			function(v) A.db.showKeybinds = v; refreshBars() end },
		{ "check", "Flash when ready", function() return A.db.readyFlash ~= false end,
			function(v) A.db.readyFlash = v end,
			"A button flashes once when its cooldown runs out (not after the global cooldown)." },
		{ "button", "Line up bars", function()
			if A.SetBarSize then A.SetBarSize(math.floor((A.db.barScale or 0.7) * 100 + 0.5)) end
		end },
		{ "button", "Restore Edit Mode", function()
			if A.RestoreEditLayout then A.RestoreEditLayout() end
		end, nil, "Puts your Edit Mode layout back the way it was before OxUI first changed it." },
	} },
	{ name = "Cast bar", part = "castbar", items = {
		{ "button", "Move frames", toggleMove, true },
		{ "button", "Reset positions", resetPositions },
	} },
	{ name = "Cooldowns", part = "cooldowns", label = "Class panel", items = {
		{ "check", "Faded out of combat", function() return A.db.cdFadeOOC ~= false end,
			function(v) A.db.cdFadeOOC = v end },
		{ "check", "Pulse on missing buffs", function() return A.db.cdPulse ~= false end,
			function(v) A.db.cdPulse = v; if A.CooldownsRefresh then A.CooldownsRefresh() end end,
			"Stance or aura, blessings and self-buffs (armor, Fortitude, aspects...) glow when they're missing; seal, Battle Shout and weapon imbue pulse red in combat." },
		{ "button", "Move frames", toggleMove, true },
		{ "button", "Reset positions", resetPositions },
	} },
	{ name = "Unit frames", part = "unitframes", items = {
		{ "check", "Blood health bars", function() return A.db.bloodHealth ~= false end,
			function(v) A.db.bloodHealth = v; markReload() end,
			"Crimson liquid health fills, with friend/foe shown as a thin colored line on top. Off: health colored by reaction. Takes effect after reloading the UI." },
		{ "check", "Raid frames in the OxUI look", function() return A.db.modules.raidframes ~= false end,
			function(v) A.db.modules.raidframes = v; markReload() end,
			"Blizzard's raid frames keep working as they do (and stay where Edit Mode puts them); they get OxUI's bars, thin frames, fonts and your style's colors. Class colors stay if you use them. Takes effect after reloading the UI." },
		{ "check", "Party frames", function() return A.db.partyFrames ~= false end,
			function(v) A.db.partyFrames = v; markReload() end,
			"Your group in the same look, stacked on the left, with their debuffs and a fade when out of range. Hidden in raids. Off: Blizzard's party frames. Takes effect after reloading the UI." },
		{ "button", "Move frames", toggleMove, true },
		{ "button", "Reset positions", resetPositions },
	} },
	{ name = "Nameplates", part = "nameplates", label = "Enemy nameplates in the OxUI look", items = {
		{ "slider", "Width", 80, 200, 4, function() return A.db.np.width end,
			function(v) A.db.np.width = v; npRefresh() end },
		{ "slider", "Health bar height", 6, 20, 1, function() return A.db.np.height end,
			function(v) A.db.np.height = v; npRefresh() end },
		{ "slider", "Name size", 7, 16, 1, function() return A.db.np.nameSize end,
			function(v) A.db.np.nameSize = v; npRefresh() end },
		{ "choice", "Text on the health bar", function()
			return { { "percent", "Percent" }, { "value", "Health" }, { "both", "Both" }, { "none", "None" } }
		end, function() return A.db.np.healthText end, function(v) A.db.np.healthText = v; npRefresh() end },
		{ "slider", "Your debuffs shown", 0, 8, 1, function() return A.db.np.auras end,
			function(v) A.db.np.auras = v; npRefresh() end, function(v) return v == 0 and "none" or tostring(v) end },
		{ "slider", "Other plates while you have a target", 20, 100, 5, function() return A.db.np.fade end,
			function(v) A.db.np.fade = v; npRefresh() end, function(v) return v == 100 and "no fading" or (v .. "% opacity") end },
		{ "slider", "Your target's plate", 100, 150, 5, function() return A.db.np.targetScale end,
			function(v) A.db.np.targetScale = v; npRefresh() end, function(v) return v .. "% size" end },
		{ "check", "Level and elite / rare mark", function() return A.db.np.level end,
			function(v) A.db.np.level = v; npRefresh() end },
		{ "check", "Class colors for enemy players", function() return A.db.np.classColors end,
			function(v) A.db.np.classColors = v; npRefresh() end },
		{ "check", "Cast bar", function() return A.db.np.cast end,
			function(v) A.db.np.cast = v; npRefresh() end },
	} },
	{ name = "Combat text", part = "combattext", label = "Scrolling combat text", items = {
		{ "check", "Incoming (left of you)", function() return A.db.ct and A.db.ct.incoming end,
			function(v) A.db.ct.incoming = v; markReload() end,
			"Damage you take, colored by school, heals and what you dodged, parried or resisted. Replaces Blizzard's text over your character. Takes effect after reloading the UI." },
		{ "check", "    Heals", function() return A.db.ct and A.db.ct.heals end,
			function(v) A.db.ct.heals = v end },
		{ "check", "    Power gains", function() return A.db.ct and A.db.ct.power end,
			function(v) A.db.ct.power = v end, "Mana, rage or energy given by spells and potions (not regeneration)." },
		{ "check", "    Your pet", function() return A.db.ct and A.db.ct.pet end,
			function(v) A.db.ct.pet = v end, "What your pet takes, smaller and dimmer." },
		{ "check", "Outgoing (right of you)", function() return A.db.ct and A.db.ct.outgoing end,
			function(v) A.db.ct.outgoing = v; markReload() end,
			"Hits on your target. This client has no combat log, so in a group it also shows other people's hits on the same target (Blizzard's numbers over enemies show only yours). Takes effect after reloading the UI." },
		{ "check", "Notices (above you)", function() return A.db.ct and A.db.ct.notices end,
			function(v) A.db.ct.notices = v; markReload() end,
			"Entering and leaving combat, low health and mana. Takes effect after reloading the UI." },
		{ "check", "    Reactive strikes", function() return A.db.ct and A.db.ct.reactive end,
			function(v) A.db.ct.reactive = v end,
			"Riposte, Overpower, Revenge, Execute, Counterattack, Mongoose Bite, Hammer of Wrath: announced when they light up." },
		{ "check", "Icons on incoming numbers", function() return A.db.ct and A.db.ct.iconsIn end,
			function(v) A.db.ct.iconsIn = v end,
			"Damage shows its school's icon (fire, frost, a blade for physical...); your own heals and potions show the spell's icon." },
		{ "check", "Others' hits on your target", function() return A.db.ct and A.db.ct.others end,
			function(v) A.db.ct.others = v end,
			"In a group, hits that don't look like yours show small and grey. Off: hidden." },
		{ "check", "Icons on outgoing numbers", function() return A.db.ct and A.db.ct.iconsOut end,
			function(v) A.db.ct.iconsOut = v end,
			"The spell you just cast, or a generic melee icon for a white hit. Worked out from timing (no combat log here), so now and then a hit can get the wrong icon." },
		{ "slider", "Text size", 12, 36, 1, function() return A.db.ct and A.db.ct.size or 20 end,
			function(v) A.db.ct.size = v end },
		{ "heading", "Blizzard's combat text" },
		{ "check", "Hide Blizzard's combat text", function() return A.db.ct and A.db.ct.hideBlizzard end,
			function(v) if A.CTHideBlizzard then A.CTHideBlizzard(v) end end,
			"Switches off Blizzard's scrolling text over your character and its damage and heal numbers over what you hit, so only OxUI's lanes show. Off: Blizzard's come back as they were." },
		{ "check", "OxUI's lettering for Blizzard's numbers", function() return A.db.ct and A.db.ct.worldFont end,
			function(v) A.db.ct.worldFont = v end,
			"When Blizzard's numbers are shown. The game reads this font when the world loads: log out and back in to see the change." },
		{ "button", "Preview", function() if A.PreviewCombatText then A.PreviewCombatText() end end },
		{ "button", "Move frames", toggleMove, true },
	} },
	{ name = "Highlighter", part = "gather", label = "Highlight herbs and ores", items = {
		{ "slider", "Reach", 5, 15, 1, function() return A.db.gatherRange or 15 end,
			function(v) A.db.gatherRange = v; if A.SetGatherRange then A.SetGatherRange(v) end end,
			function(v) return v .. " yd" end },
		{ "slider", "Icon size", 100, 250, 10, function() return A.db.gatherSize or 100 end,
			function(v) A.db.gatherSize = v end, function(v) return v .. "%" end },
	} },
	{ name = "Integrations", part = "skins", label = "Restyle other addons", items = function()
		local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
		local items = {
			{ "heading", "Addons" },
		}
		for _, sk in ipairs(A.SkinList and A.SkinList() or {}) do
			local name = sk.name
			local label = loaded(name) and name or (name .. "  |cff888888(not loaded)|r")
			items[#items + 1] = { "check", label,
				function() return not (A.db.skinsOff and A.db.skinsOff[name]) end,
				function(v)
					A.db.skinsOff = A.db.skinsOff or {}
					A.db.skinsOff[name] = (not v) or nil
					markReload()
				end,
				(sk.note and (sk.note .. " ") or "") .. "Takes effect after reloading the UI." }
		end
		return items
	end },
	{ name = "Minimap", part = "minimap", items = {
		{ "check", "24-hour clock", function() return A.db.clock24 end,
			function(v) A.db.clock24 = v; if A.RefreshMinimap then A.RefreshMinimap() end end },
		{ "check", "Coordinates", function() return A.db.coords end,
			function(v) A.db.coords = v; if A.RefreshMinimap then A.RefreshMinimap() end end },
		{ "check", "Addon button drawer pinned open", function() return A.db.drawerOpen end,
			function(v) if A.SetDrawer then A.SetDrawer(v) end end },
		{ "check", "Hide bag buttons", function() return A.db.hideBags end,
			function(v) A.db.hideBags = v; markReload() end, "Takes effect after reloading the UI." },
	} },
	{ name = "XP bar", part = "xpbar", items = {} },
	{ name = "Level-up banner", part = "levelup", items = {
		{ "button", "Preview", function() if A.PreviewLevelUp then A.PreviewLevelUp() end end },
	} },
	{ name = "Chat", part = "chat", items = {
		{ "check", "Hide chat", function() return A.char.chatHidden end,
			function(v) if A.SetChatHidden then A.SetChatHidden(v) end end },
		{ "check", "Damage meter in a chat tab", function() return A.db.modules.meter ~= false end,
			function(v) A.db.modules.meter = v; markReload() end, "Takes effect after reloading the UI." },
		{ "button", "Rebuild chat tabs", function() if A.SetupChatTabs then A.SetupChatTabs() end end },
	} },
	{ name = "Buffs", part = "buffs", items = {} },
	{ name = "Tooltips", part = "tooltip", items = {} },
	{ name = "Quest tracker", part = "tracker", items = {} },
	{ name = "Character", part = "character", label = "Enchant labels on the character sheet", items = {} },
	{ name = "Weapons & consumables", part = "poisons", label = "Weapon and consumables button", items = {
		{ "check", "Swap hands", function() return A.db.poisons and A.db.poisons.swap end,
			function() if A.PoisonCommand then A.PoisonCommand("swap") end end,
			"Left-click coats the off hand, right-click the main hand." },
		{ "check", "Glow when a weapon has nothing on it", function() return A.PoisonGlow and A.PoisonGlow() end,
			function(v) if A.PoisonGlow then A.PoisonGlow(v) end end,
			"Per character. On by default for rogues." },
	} },
}

-- the sidebar in alphabetical order, with General (the landing page) and
-- Modules pinned on top
local PINNED = { General = 1, Modules = 2 }
table.sort(GROUPS, function(a, b)
	local pa, pb = PINNED[a.name] or 99, PINNED[b.name] or 99
	if pa ~= pb then return pa < pb end
	return a.name:lower() < b.name:lower()
end)

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local pages, tabs = {}, {}

local current = 1
local function selectGroup(i)
	current = i
	for j, p in ipairs(pages) do
		p:SetShown(i == j)
		tabs[j].sel:SetShown(i == j)
		tabs[j].bar:SetShown(i == j)
		tabs[j].text:SetTextColor(unpack(i == j and { 1, 0.86, 0.5 } or { 0.85, 0.82, 0.74 }))
	end
	A.char.optionsGroup = GROUPS[i] and GROUPS[i].name
end

local function buildPage(parent, g)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetPoint("TOPLEFT", 196, -58)
	holder:SetPoint("BOTTOMRIGHT", -24, 56)
	-- long pages scroll with the mouse wheel
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	scroll:SetAllPoints()
	local page = CreateFrame("Frame", nil, scroll)
	page:SetSize(340, 10)
	scroll:SetScrollChild(page)
	scroll:SetScript("OnSizeChanged", function(_, w) page:SetWidth(w) end)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local max = math.max(0, page:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 40)))
	end)
	local h = heading(page, g.name)
	h:SetPoint("TOPLEFT")
	local y = -30
	-- what the search box looks through: { widget, lowercased text }
	holder.found = {}
	local function put(w, height, text)
		if text then holder.found[#holder.found + 1] = { w = w, text = text:lower() } end
		w:SetPoint("TOPLEFT", 0, y)
		y = y - height
		page:SetHeight(-y + 10)
	end
	if g.part then
		local key = g.part
		put(check(page, g.label or "Enabled",
			function() return A.db.modules[key] ~= false end,
			function(v) A.db.modules[key] = v; markReload() end,
			"Turns this part of OxUI on or off. Takes effect after reloading the UI."), 34, g.label or "Enabled")
	end
	local items = type(g.items) == "function" and g.items() or g.items
	for _, it in ipairs(items) do
		local kind = it[1]
		-- label plus tooltip, color codes stripped
		local text = (it[2] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if kind == "check" and type(it[5]) == "string" then text = text .. " " .. it[5] end
		if kind == "check" then
			put(check(page, it[2], it[3], it[4], it[5]), 26, text)
		elseif kind == "slider" then
			put(slider(page, it[2], it[3], it[4], it[5], it[6], it[7], it[8], it[9]), 48, text)
		elseif kind == "button" then
			local b = button(page, it[2], 170, it[3])
			if it[4] then moveButtons[#moveButtons + 1] = b end
			if it[5] then
				b:HookScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetText(it[5], 1, 1, 1, 1, true)
					GameTooltip:Show()
				end)
				b:HookScript("OnLeave", GameTooltip_Hide)
			end
			put(b, 32, text)
		elseif kind == "choice" then
			put(choice(page, it[2], it[3](), it[4], it[5]), 60, text)
		elseif kind == "note" then
			local n = note(page, it[2])
			put(n, n:GetStringHeight() + 10)
		elseif kind == "heading" then
			y = y - 8
			local hh = heading(page, it[2])
			put(hh, 28)
		end
	end
	-- Fine-tuning: the part's small numbers (A.Tunable), applied on release
	local tun = A.TUNABLES and A.TUNABLES[g.name]
	if tun and #tun > 0 then
		y = y - 8
		put(heading(page, "Fine-tuning"), 28)
		local tsliders = {}
		for _, t in ipairs(tun) do
			local key = t.key
			local w = slider(page, t.label, t.min, t.max, t.step,
				function() return A.Tune(key) end,
				function(v)
					A.SetTune(key, v)
					if t.live then pcall(t.live, v) else markReload() end
				end, t.fmt, true)
			tsliders[#tsliders + 1] = w
			put(w, 48, t.label)
		end
		put(button(page, "Reset fine-tuning", 170, function()
			local reload = false
			for _, t in ipairs(tun) do
				A.SetTune(t.key, t.default)
				if t.live then pcall(t.live, t.default) else reload = true end
			end
			if reload then markReload() end
			for _, w in ipairs(tsliders) do if w.refresh then w.refresh() end end
		end), 32, "reset fine-tuning")
	end
	if not g.part and #items == 0 and not tun then holder:Hide() end
	return holder
end

local function build()
	win = CreateFrame("Frame", "OxUIOptions", UIParent)
	win:SetSize(580, 500)
	win:SetPoint("CENTER", 0, 40)
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:SetClampedToScreen(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	tinsert(UISpecialFrames, "OxUIOptions")   -- Esc closes it

	local bg = A.Panel(win, 1)
	bg:SetAllPoints()
	local edge = A.Wrap(win, win, 18)
	edge:SetFrameLevel(win:GetFrameLevel() + 10)

	-- title strip
	local title = CreateFrame("Frame", nil, win)
	title:SetPoint("TOPLEFT")
	title:SetPoint("TOPRIGHT")
	title:SetHeight(40)
	A.Parchment(title, "BOTTOM")
	local t = title:CreateFontString(nil, "OVERLAY")
	t:SetFont(A.FONT_TITLE, 22, "")
	t:SetPoint("CENTER", 0, 1)
	A.Ink(t)
	t:SetText("OxUI")

	local close = button(title, "X", 26, function() win:Hide() end)
	close:SetPoint("RIGHT", -10, 0)

	-- sidebar: a darker inset column of group names
	local side = CreateFrame("Frame", nil, win)
	side:SetPoint("TOPLEFT", 14, -52)
	side:SetPoint("BOTTOMLEFT", 14, 52)
	side:SetWidth(160)
	local sbg = side:CreateTexture(nil, "BACKGROUND", nil, 1)
	sbg:SetAllPoints()
	sbg:SetColorTexture(0, 0, 0, 0.28)
	local sfr = A.Frame(side, 10, true)
	sfr:SetAllPoints()

	-- the group list scrolls (mouse wheel) when there are more groups than room
	local scroll = CreateFrame("ScrollFrame", nil, side)
	scroll:SetPoint("TOPLEFT", 0, -32)
	scroll:SetPoint("BOTTOMRIGHT", 0, 2)
	local list = CreateFrame("Frame", nil, scroll)
	-- a rule under the pinned pages (General, Modules)
	local GAP = 11
	local rule, ruleAfter
	list:SetSize(160, #GROUPS * 25 + 8 + GAP)
	scroll:SetScrollChild(list)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local max = math.max(0, list:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 50)))
	end)

	for i, g in ipairs(GROUPS) do
		local tab = CreateFrame("Button", nil, list)
		tab:SetHeight(24)
		if PINNED[g.name] and GROUPS[i + 1] and not PINNED[GROUPS[i + 1].name] then
			rule = list:CreateTexture(nil, "ARTWORK")
			rule:SetHeight(1)
			rule:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.7)
			ruleAfter = i
		end
		tab.sel = tab:CreateTexture(nil, "BACKGROUND", nil, 2)
		tab.sel:SetAllPoints()
		tab.sel:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.16)
		tab.bar = tab:CreateTexture(nil, "ARTWORK")
		tab.bar:SetPoint("TOPLEFT"); tab.bar:SetPoint("BOTTOMLEFT")
		tab.bar:SetWidth(3)
		tab.bar:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
		local hl = tab:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.08)
		tab.text = tab:CreateFontString(nil, "OVERLAY")
		tab.text:SetFont(A.FONT_BODY, 12, "")
		tab.text:SetPoint("LEFT", 12, 0)
		tab.text:SetText(g.name)
		-- a small dot for parts that are switched off
		tab.off = tab:CreateTexture(nil, "OVERLAY")
		tab.off:SetSize(6, 6)
		tab.off:SetPoint("RIGHT", -8, 0)
		tab.off:SetColorTexture(0.55, 0.50, 0.42, 1)
		tab.part = g.part
		tab:SetScript("OnClick", function() selectGroup(i) end)
		tabs[i] = tab
		pages[i] = buildPage(win, g)
	end

	-- Search: the sidebar keeps only pages with a match (page name, option
	-- names, tooltips) and matching options on the page get an amber wash.
	local query = ""
	local function matches(i)
		if query == "" then return true end
		local g = GROUPS[i]
		if g.name:lower():find(query, 1, true) then return true end
		for _, f in ipairs(pages[i].found) do
			if f.text:find(query, 1, true) then return true end
		end
	end
	local function layoutTabs()
		local y, first = -4, nil
		for i, tab in ipairs(tabs) do
			local show = matches(i)
			tab:SetShown(show)
			if show then
				first = first or i
				tab:ClearAllPoints()
				tab:SetPoint("TOPLEFT", 4, y)
				tab:SetPoint("TOPRIGHT", -4, y)
				y = y - 25
				if rule and i == ruleAfter and query == "" then
					rule:ClearAllPoints()
					rule:SetPoint("TOPLEFT", 10, y - math.floor(GAP / 2) + 1)
					rule:SetPoint("TOPRIGHT", -10, y - math.floor(GAP / 2) + 1)
					y = y - GAP
				end
			end
			-- washes on matching options
			local hit = query ~= "" and GROUPS[i].name:lower():find(query, 1, true) == nil
			for _, f in ipairs(pages[i].found) do
				local on = hit and f.text:find(query, 1, true) ~= nil
				if on and not f.wash then
					f.wash = f.w:CreateTexture(nil, "BACKGROUND")
					f.wash:SetPoint("TOPLEFT", -4, 2)
					f.wash:SetPoint("BOTTOMRIGHT", 4, -2)
					f.wash:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
				end
				if f.wash then f.wash:SetShown(on) end
			end
		end
		if rule then rule:SetShown(query == "") end
		list:SetHeight(-y + 8)
		scroll:SetVerticalScroll(0)
		if first and not matches(current) then selectGroup(first) end
		for j, p in ipairs(pages) do p:SetShown(j == current and tabs[j]:IsShown()) end
	end

	local search = CreateFrame("EditBox", nil, side)
	search:SetPoint("TOPLEFT", 8, -7)
	search:SetPoint("TOPRIGHT", -8, -7)
	search:SetHeight(20)
	search:SetAutoFocus(false)
	search:SetFont(A.FONT_BODY, 12, "")
	search:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	search:SetTextInsets(6, 18, 0, 0)
	local sbox = search:CreateTexture(nil, "BACKGROUND")
	sbox:SetAllPoints()
	sbox:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local sedge = A.Frame(search, 7, true)
	sedge:SetAllPoints()
	local hint = search:CreateFontString(nil, "OVERLAY")
	hint:SetFont(A.FONT_BODY, 12, "")
	hint:SetPoint("LEFT", 6, 0)
	hint:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3], 0.4)
	hint:SetText("Search")
	local clear = CreateFrame("Button", nil, search)
	clear:SetSize(16, 16)
	clear:SetPoint("RIGHT", -2, 0)
	local cx = clear:CreateFontString(nil, "OVERLAY")
	cx:SetFont(A.FONT_BODY, 12, "")
	cx:SetPoint("CENTER")
	cx:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3], 0.6)
	cx:SetText("x")
	clear:SetScript("OnClick", function() search:SetText(""); search:ClearFocus() end)
	clear:Hide()
	search:SetScript("OnTextChanged", function(self)
		query = strtrim(self:GetText() or ""):lower()
		hint:SetShown(self:GetText() == "")
		clear:SetShown(self:GetText() ~= "")
		layoutTabs()
	end)
	search:SetScript("OnEscapePressed", function(self)
		if self:GetText() ~= "" then self:SetText("") else self:ClearFocus() end
	end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	layoutTabs()

	-- bottom bar: move mode on every page, reload on the right
	local moveBtn = button(win, A.moving and "Lock frames" or "Move frames", 130, toggleMove)
	moveBtn:SetPoint("BOTTOMLEFT", 14, 18)
	moveButtons[#moveButtons + 1] = moveBtn
	reloadBtn = button(win, "Reload UI", 130, ReloadUI)
	reloadBtn:SetPoint("BOTTOMRIGHT", -20, 18)
	local n = win:CreateFontString(nil, "OVERLAY")
	n:SetFont(A.FONT_BODY, 10, "")
	n:SetPoint("RIGHT", reloadBtn, "LEFT", -10, 0)
	n:SetPoint("LEFT", moveBtn, "RIGHT", 10, 0)
	n:SetJustifyH("RIGHT")
	n:SetTextColor(0.75, 0.80, 0.72)
	n:SetText("Parts on or off: reload")

	refreshAll = function()
		for _, c in ipairs(checks) do c.refresh() end
		for _, sl in ipairs(sliders) do sl.refresh() end
		for _, ch in ipairs(choices) do ch.refresh() end
		for _, tab in ipairs(tabs) do
			tab.off:SetShown(tab.part ~= nil and A.db.modules[tab.part] == false)
		end
		reloadBtn.glow:SetShown(pending)
	end
	win:SetScript("OnShow", refreshAll)
	-- the last page open, remembered by name (the order can change)
	local open = 1
	for i, g in ipairs(GROUPS) do
		if g.name == A.char.optionsGroup then open = i end
	end
	selectGroup(open)
	win:Hide()
end

-- the addon compartment (the toc's AddonCompartmentFunc) opens the settings
function OxUI_Toggle() if A.ToggleOptions then A.ToggleOptions() end end

function A.ToggleOptions()
	if not win then build() end
	if win:IsShown() then A.FadeOut(win) else A.FadeIn(win) end
end

---------------------------------------------------------------------------
-- Esc menu button
---------------------------------------------------------------------------
local function openFromMenu()
	if GameMenuFrame and GameMenuFrame:IsShown() then HideUIPanel(GameMenuFrame) end
	A.ToggleOptions()
end

local menu = CreateFrame("Frame")
menu:RegisterEvent("PLAYER_LOGIN")
menu:SetScript("OnEvent", function()
	if not GameMenuFrame then return end
	if GameMenuFrame.InitButtons and GameMenuFrame.AddButton then
		-- current menu: rebuilt each time it opens
		hooksecurefunc(GameMenuFrame, "InitButtons", function(self)
			self:AddButton("|cffffb84dOx|rUI", openFromMenu)
		end)
	elseif GameMenuButtonAddons then
		-- older menu: fixed buttons, add one under AddOns
		local b = CreateFrame("Button", "GameMenuButtonOxUI", GameMenuFrame, "GameMenuButtonTemplate")
		b:SetText("|cffffb84dOx|rUI")
		b:SetPoint("TOP", GameMenuButtonAddons, "BOTTOM", 0, -1)
		b:SetScript("OnClick", openFromMenu)
		GameMenuFrame:HookScript("OnShow", function(self)
			self:SetHeight(self:GetHeight() + b:GetHeight() + 2)
			local below = GameMenuButtonLogout
			if below then
				local p, rel, rp, x, y = below:GetPoint(1)
				if rel ~= b then below:SetPoint(p, b, rp, x, y) end
			end
		end)
	end
end)
