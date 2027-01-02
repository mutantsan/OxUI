-- OxUI Options: an "OxUI" button in the Esc menu opens this window
-- (so does /ox). Groups down the left (General, Action bars, Cast bar, ...);
-- each group's page has its on/off switch first, then its own settings and tools.

local _, A = ...


local win, reloadBtn
local pending = false

local function showPending()
	if not reloadBtn then return end
	reloadBtn.glow:SetShown(pending)
	reloadBtn.note:SetShown(pending)
end
local function markReload()
	pending = true
	showPending()
end
A.MarkReload = markReload

---------------------------------------------------------------------------
-- Widgets in the OxUI style
---------------------------------------------------------------------------
-- Controls that only work while something else is on: greyed out until fn() says so.
local gates = {}
local function applyGate(w)
	local on = w.gate() and true or false
	w:SetAlpha(on and 1 or 0.4)
	local c = w.control or w   -- the part of it that takes the mouse
	c:SetEnabled(on)
	c:EnableMouse(on)
end
local function gate(w, fn)
	w.gate = fn
	gates[#gates + 1] = w
end

-- A thin bar beside a scroll frame, there only when the content is longer than the room.
-- The scroll frame's own mouse wheel goes through it too.
local function scrollBar(scroll, child, x, step)
	local bar = CreateFrame("Slider", nil, scroll:GetParent())
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(6)
	bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", x, -2)
	bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", x, 2)
	bar:SetFrameLevel(scroll:GetFrameLevel() + 10)
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local thumb = bar:CreateTexture(nil, "OVERLAY")
	thumb:SetSize(6, 30)
	thumb:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.7)
	bar:SetThumbTexture(thumb)
	bar:SetScript("OnValueChanged", function(_, v) scroll:SetVerticalScroll(v) end)
	local function fit()
		local room, all = scroll:GetHeight(), child:GetHeight()
		local range = math.max(0, all - room)
		bar:SetShown(range > 1)
		if range > 0 then thumb:SetHeight(math.max(20, room * room / all)) end
		bar:SetMinMaxValues(0, range)
		bar:SetValue(math.max(0, math.min(range, scroll:GetVerticalScroll())))
	end
	scroll:HookScript("OnSizeChanged", fit)
	scroll:HookScript("OnShow", fit)
	child:HookScript("OnSizeChanged", fit)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, d) bar:SetValue(bar:GetValue() - d * step) end)
	-- to a spot, as far as the content allows
	function bar.to(v)
		fit()
		local _, range = bar:GetMinMaxValues()
		v = math.max(0, math.min(range, v))
		bar:SetValue(v)
		scroll:SetVerticalScroll(v)
	end
	return bar
end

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
	bg:SetTexture(A.PARCHMENT, nil, nil, "TRILINEAR")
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

-- A box of text over the settings window: export (selected, ready to copy)
-- or import (paste, then Import).
local textBox
local refreshAll   -- every widget and sidebar mark, after any change (defined with the window)

-- "Text size" scales this window as a whole, so its rows and buttons keep fitting their text.
local function applyScale()
	local sc = (A.db.textScale or 100) / 100
	if win then win:SetScale(sc) end
	if textBox then textBox:SetScale(sc) end
end
local function showTextBox(title, text, onAccept)
	if not textBox then
		local f = CreateFrame("Frame", nil, UIParent)
		f:SetSize(460, 260)
		f:SetPoint("CENTER", 0, 40)
		f:SetFrameStrata("FULLSCREEN_DIALOG")
		f:EnableMouse(true)
		A.Panel(f, 1):SetAllPoints()
		A.Wrap(f, f, 14)
		f.title = f:CreateFontString(nil, "OVERLAY")
		f.title:SetFont(A.FONT_TITLE, 14, "")
		f.title:SetPoint("TOPLEFT", 16, -14)
		f.title:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		local sf = CreateFrame("ScrollFrame", nil, f)
		sf:SetPoint("TOPLEFT", 16, -40)
		sf:SetPoint("BOTTOMRIGHT", -16, 48)
		local well = f:CreateTexture(nil, "BACKGROUND", nil, 1)
		well:SetPoint("TOPLEFT", sf, -4, 4); well:SetPoint("BOTTOMRIGHT", sf, 4, -4)
		well:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
		local eb = CreateFrame("EditBox", nil, sf)
		eb:SetMultiLine(true)
		eb:SetAutoFocus(false)
		eb:SetFont(A.FONT_BODY, 11, "")
		eb:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		eb:SetWidth(420)
		eb:SetScript("OnEscapePressed", function() f:Hide() end)
		sf:SetScrollChild(eb)
		sf:EnableMouseWheel(true)
		sf:SetScript("OnMouseWheel", function(self, d)
			local max = math.max(0, eb:GetHeight() - self:GetHeight())
			self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - d * 30)))
		end)
		sf:SetScript("OnMouseDown", function() eb:SetFocus() end)
		f.eb = eb
		f.ok = button(f, "", 130, function()
			if not f.accept then return end
			f.accept(eb:GetText())
			if refreshAll then refreshAll() end   -- a new profile, say
		end)
		f.ok:SetPoint("BOTTOMRIGHT", -150, 12)
		local close = button(f, "Close", 120, function() f:Hide() end)
		close:SetPoint("BOTTOMRIGHT", -16, 12)
		f.msg = f:CreateFontString(nil, "OVERLAY")
		f.msg:SetFont(A.FONT_BODY, 11, "")
		f.msg:SetPoint("BOTTOMLEFT", 16, 18)
		f.msg:SetPoint("RIGHT", f.ok, "LEFT", -8, 0)
		f.msg:SetJustifyH("LEFT")
		textBox = f
		applyScale()
	end
	local f = textBox
	f.title:SetText(title)
	f.msg:SetText("")
	f.eb:SetText(text or "")
	f.accept = onAccept
	f.ok:SetShown(onAccept ~= nil)
	if f.ok.label then f.ok.label:SetText(onAccept and "Import" or "") end
	f:Show()
	f.eb:SetFocus()
	if text and text ~= "" then f.eb:HighlightText() end
	return f
end

-- A yes/no question over the settings window. With `reload`, yes also reloads the UI:
-- ReloadUI is the click handler itself, as this client can block it when called from
-- addon code, and onYes runs just before it.
local confirmBox
local function confirm(text, yes, onYes, reload)
	local f = confirmBox
	if not f then
		f = CreateFrame("Frame", nil, win)
		confirmBox = f
		f:SetSize(320, 110)
		f:EnableMouse(true)
		A.Panel(f, 1):SetAllPoints()
		A.Wrap(f, f, 14)
		f.text = f:CreateFontString(nil, "OVERLAY")
		f.text:SetFont(A.FONT_BODY, 12, "")
		f.text:SetPoint("TOPLEFT", 18, -18)
		f.text:SetPoint("BOTTOMRIGHT", -18, 46)
		f.text:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		f.yes = button(f, "", 120)
		f.yes:SetPoint("BOTTOMLEFT", 18, 14)
		button(f, "Cancel", 120, function() f:Hide() end):SetPoint("BOTTOMRIGHT", -18, 14)
		f:SetScript("OnHide", f.Hide)   -- closed with the window: stays closed
	end
	-- A child of the window that asks (import: the text box), so it is always over it. A
	-- strata or level of its own, as a child of the settings window, ended up behind the text box.
	local asker = textBox and textBox:IsShown() and textBox or win
	f:SetParent(asker)
	f:SetFrameStrata(asker:GetFrameStrata())
	f:SetFrameLevel(asker:GetFrameLevel() + 100)
	f:ClearAllPoints()
	f:SetPoint("CENTER", asker, "CENTER")
	f.text:SetText(text)
	f.yes.label:SetText(yes)
	f.yes:SetScript("PreClick", reload and onYes or nil)
	f.yes:SetScript("OnClick", reload and ReloadUI or function()
		f:Hide()
		onYes()
		refreshAll()
	end)
	f:Show()
end

local checks = {}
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
-- default: when given, a changed value shows amber with a dot, an unchanged one
-- muted, and right-click puts the default back
local function slider(parent, text, lo, hi, step, get, set, fmt, onRelease, default, tip)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(300, 40)
	local label = holder:CreateFontString(nil, "OVERLAY")
	label:SetFont(A.FONT_BODY, 12, "")
	label:SetPoint("TOPLEFT")
	label:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	label:SetText(text)
	local value = holder:CreateFontString(nil, "OVERLAY")
	value:SetFont(A.FONT_BODY, 12, "")
	value:SetPoint("TOPRIGHT", -2, 0)
	-- the label ends where the value starts, cut short if it must be
	label:SetPoint("TOPRIGHT", value, "TOPLEFT", -8, 0)
	label:SetJustifyH("LEFT")
	label:SetWordWrap(false)
	value:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])

	local sl = CreateFrame("Slider", nil, holder)
	holder.control = sl
	sl:SetOrientation("HORIZONTAL")
	sl:SetPoint("TOPLEFT", 4, -20)
	sl:SetPoint("TOPRIGHT", -4, -20)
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
	thumb:SetColorTexture(0, 0, 0, 0)
	sl:SetThumbTexture(thumb)
	-- the diamond follows the thumb, on a frame of its own: the trough's edge lines
	-- are on a child frame and would cross a texture of the slider
	local top = CreateFrame("Frame", nil, sl)
	top:SetAllPoints()
	top:EnableMouse(false)
	top:SetFrameLevel(fr:GetFrameLevel() + 1)
	local gem = top:CreateTexture(nil, "OVERLAY")
	gem:SetSize(12, 12)
	gem:SetPoint("CENTER", thumb, "CENTER")
	gem:SetColorTexture(1, 0.86, 0.5, 1)
	gem:SetRotation(math.rad(45))

	local function show(v)
		local t = fmt and fmt(v) or tostring(v)
		if default ~= nil and v == default then
			value:SetText(t)
			value:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3], 0.55)
		elseif default ~= nil then
			value:SetText("|cffffb84d\226\128\162|r " .. t)   -- a dot: changed from the default
			value:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		else
			value:SetText(t)
		end
		local w = sl:GetWidth()
		fill:SetWidth(math.max(1, w * (v - lo) / (hi - lo)))
	end
	local quiet, last = false, nil
	sl:SetScript("OnValueChanged", function(_, v)
		-- the game drags with the right button too: that one only resets
		if not quiet and IsMouseButtonDown("RightButton") then holder.refresh() return end
		v = math.floor(v / step + 0.5) * step
		show(v)
		last = v
		if not quiet and not onRelease then set(v) end
	end)
	if onRelease then
		sl:SetScript("OnMouseUp", function(_, btn)
			if btn == "RightButton" then return end
			if last and last ~= get() then set(last) end
		end)
	end
	if default ~= nil then
		-- right-click: back to the default
		sl:HookScript("OnMouseUp", function(_, btn)
			if btn ~= "RightButton" then return end
			if get() ~= default then set(default) end
			holder.refresh()
		end)
		sl:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 34, -20)   -- beside the window, off the label
			GameTooltip:SetText(text, 1, 1, 1)
			if tip then GameTooltip:AddLine(tip, A.C.text[1], A.C.text[2], A.C.text[3], true) end
			GameTooltip:AddLine("Default: " .. (fmt and fmt(default) or tostring(default)) .. ". Right-click to reset.",
				A.C.text[1], A.C.text[2], A.C.text[3], true)
			GameTooltip:Show()
		end)
		sl:HookScript("OnLeave", GameTooltip_Hide)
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

A.UI = { button = button, check = check, slider = slider }   -- for the quick menu

---------------------------------------------------------------------------
-- Groups. Each entry: a part key (its on/off switch, nil for General),
-- then a list of items: check / slider / button / choice / heading / spells.
-- Named fields on an item: sub (indented under the one above), needs (greyed
-- out until this function returns true). A "Preview" also needs its part running.
---------------------------------------------------------------------------
local moving = false
local COPY_HINT = (IsMacClient and IsMacClient() and "Cmd" or "Ctrl") .. "+C to copy."
---------------------------------------------------------------------------
-- Dropdown: a button showing the current choice; click opens the list below.
-- getOptions() returns { { key, label }, ... }; asked again on every refresh, so
-- a list that grows (profiles) stays right.
---------------------------------------------------------------------------
local choices = {}
local function drawArt(t, art)   -- { file, color }
	t:SetTexture(art[1], nil, nil, "TRILINEAR")
	t:SetTexCoord(0, 0.5, 0, 1)
	t:SetVertexColor(art[2][1], art[2][2], art[2][3])
end
local function choice(parent, text, getOptions, get, set)
	local options = getOptions()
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
		list:SetShown(#options > 0 and not list:IsShown())
	end)
	holder.control = box
	box:SetPoint("TOPLEFT", 0, -20)
	box.label:ClearAllPoints()
	box.label:SetPoint("LEFT", 10, 0)
	local arrow = box:CreateFontString(nil, "OVERLAY")
	arrow:SetFont(A.FONT_BODY, 11, "")
	arrow:SetPoint("RIGHT", -10, 0)
	A.Ink(arrow)
	arrow:SetText("v")
	local shown = box:CreateTexture(nil, "ARTWORK", nil, 5)   -- the chosen bar texture
	shown:SetSize(66, 12)
	shown:SetPoint("RIGHT", -26, 0)
	shown:Hide()

	list = CreateFrame("Frame", nil, box)
	list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -2)
	list:SetFrameStrata("FULLSCREEN_DIALOG")
	local bg = A.Panel(list, 0.98)
	bg:SetAllPoints()
	A.Wrap(list, list, 10, true)
	list:SetClampedToScreen(true)   -- a long one
	list:Hide()
	list:EnableMouse(true)
	-- a click anywhere else closes it
	list:SetScript("OnShow", function() list:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
	list:SetScript("OnHide", function() list:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
	list:SetScript("OnEvent", function()
		if not list:IsMouseOver() and not box:IsMouseOver() then list:Hide() end
	end)
	local rows, drawn = {}, nil
	local function addRow(i, o)
		local row = CreateFrame("Button", nil, list)
		rows[i] = row
		row:SetSize(212, 22)
		row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
		local fs = row:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_BODY, 11, "")
		fs:SetPoint("LEFT", 8, 0)
		fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		fs:SetText(o[2])
		-- o[3]: color swatches drawn at the right of the row
		for k, c in ipairs(o[3] or {}) do
			local sw = row:CreateTexture(nil, "ARTWORK")
			sw:SetSize(12, 12)
			sw:SetPoint("RIGHT", -8 - (#o[3] - k) * 14, 0)
			sw:SetColorTexture(c[1], c[2], c[3], 1)
			local edge = row:CreateTexture(nil, "BORDER")
			edge:SetPoint("TOPLEFT", sw, -1, 1); edge:SetPoint("BOTTOMRIGHT", sw, 1, -1)
			edge:SetColorTexture(0, 0, 0, 1)
		end
		-- o[4]: a bar texture and its color, shown at the right
		if o[4] then
			local art = row:CreateTexture(nil, "ARTWORK")
			art:SetSize(84, 14)
			art:SetPoint("RIGHT", -6, 0)
			drawArt(art, o[4])
		end
		local hl = row:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
		row:SetScript("OnClick", function()
			list:Hide()
			if o[1] ~= get() then set(o[1]) end
			if refreshAll then refreshAll() else holder.refresh() end
		end)
	end

	-- the rows are made anew only when the options changed
	local function fill()
		local sig = {}
		for i, o in ipairs(options) do sig[i] = tostring(o[1]) .. "=" .. tostring(o[2]) end
		sig = table.concat(sig, "\n")
		if sig == drawn then return end
		drawn = sig
		for _, row in ipairs(rows) do row:Hide() end
		wipe(rows)
		for i, o in ipairs(options) do addRow(i, o) end
		list:SetSize(220, #options * 22 + 8)
	end
	fill()

	holder.refresh = function()
		options = getOptions()
		fill()
		local now = get()
		box.label:SetText(labelOf(now))
		shown:Hide()
		for _, o in ipairs(options) do
			if o[1] == now and o[4] then drawArt(shown, o[4]); shown:Show() end
		end
	end
	holder:SetScript("OnHide", function() list:Hide() end)
	choices[#choices + 1] = holder
	return holder
end

---------------------------------------------------------------------------
-- Spell picker for the class panel: seven boxes (short row, long row, consumables,
-- reminders, procs, target debuffs, hidden). Procs and debuffs are lists of their own
-- (Proc.lua, Debuffs.lua): a spell can be there and in a row, and a click takes it out.
-- Click hides or shows a spell, right-click sets whether a consumable or reminder glows
-- when missing (amber corner: on), dragging moves it, dragging it out of the window
-- removes it; spells from the spell book and items from the bags can be dropped in.
-- Per character.
---------------------------------------------------------------------------
local OWN_LISTS = {
	debuff = { fits = function(n) return A.DebuffFits(n) end, spells = function() return A.DebuffSpells() end,
		add = function(n, before) return A.AddDebuff(n, before) end, remove = function(n) A.RemoveDebuff(n) end },
	proc = { fits = function(n) return A.ProcFits(n) end, spells = function() return A.ProcSpells() end,
		add = function(n, before) return A.AddProc(n, before) end, remove = function(n) A.RemoveProc(n) end },
}
local function spellPicker(parent)
	local WIDTH, HEIGHT, PAD, SPACE = 352, 70, 5, 4
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(WIDTH, 7 * (HEIGHT + 26))
	local zones = {}
	local function fits(name, row)
		if OWN_LISTS[row] then return OWN_LISTS[row].fits(name) end
		return A.CooldownFits(name, row)
	end
	local dragged   -- { name, row } while an icon is on the cursor

	local ghost = CreateFrame("Frame", nil, holder)
	ghost:SetSize(28, 28)
	ghost:SetFrameStrata("TOOLTIP")
	ghost:Hide()
	local gtex = ghost:CreateTexture(nil, "ARTWORK")
	gtex:SetAllPoints()
	gtex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local marker = CreateFrame("Frame", nil, holder)
	marker:SetWidth(2)
	marker:SetFrameLevel(holder:GetFrameLevel() + 20)
	local mt = marker:CreateTexture(nil, "OVERLAY")
	mt:SetAllPoints()
	mt:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
	marker:Hide()

	local function cursorIn(f)
		local x, y = GetCursorPosition()
		local sc = f:GetEffectiveScale()
		return x / sc - f:GetLeft(), f:GetTop() - y / sc
	end
	-- the box under the cursor; boxes scrolled out of the page don't count
	local function zoneUnder()
		if not parent:GetParent():IsMouseOver() then return end
		for _, z in ipairs(zones) do if z:IsMouseOver() then return z end end
	end
	-- the gap nearest the cursor: the spell after it (nil: last), and where it is
	local function gapIn(z)
		local x, y = cursorIn(z)
		local step, n = z.size + SPACE, #z.items
		local col = math.max(0, math.min(z.per, math.floor((x - PAD) / step + 0.5)))
		local line = math.max(0, math.floor((y - PAD) / step))
		local i = line * z.per + col
		if i > n then
			i = n
			line = n > 0 and math.floor((n - 1) / z.per) or 0
			col = n - line * z.per
		end
		local after = z.items[i + 1]
		return after and after.name, PAD + col * step - SPACE / 2 - 1, PAD + line * step
	end
	local function showMarker(z)
		marker:SetShown(z ~= nil)
		if not z then return end
		local _, x, y = gapIn(z)
		marker:SetHeight(z.size)
		marker:ClearAllPoints()
		marker:SetPoint("TOPLEFT", z, "TOPLEFT", x, -y)
	end

	local function stopDrag()
		dragged = nil
		ghost:Hide()
		marker:Hide()
	end
	ghost:SetScript("OnUpdate", function()
		local x, y = cursorIn(holder)
		ghost:ClearAllPoints()
		ghost:SetPoint("CENTER", holder, "TOPLEFT", x, -y)
		local z = zoneUnder()
		showMarker(z and dragged and (not OWN_LISTS[dragged.row] or z.row == dragged.row) and fits(dragged.name, z.row) and z or nil)
		-- outside the window: letting go removes it
		local out = not win:IsMouseOver()
		gtex:SetDesaturated(out)
		if out then gtex:SetVertexColor(1, 0.35, 0.3) else gtex:SetVertexColor(1, 1, 1) end
	end)

	-- a spell or item carried over from the spell book or the bags
	local function takeCursor(z)
		local kind, item, _, id = GetCursorInfo()
		local before = gapIn(z)
		local own = OWN_LISTS[z.row]
		if own and (kind == "item" and item or kind == "spell" and id) then
			local name = kind == "item" and "item:" .. item or C_Spell.GetSpellName(id)
			if name and own.add(name, before) then ClearCursor() end
		elseif kind == "item" and item then
			if A.AddCooldownItem(item, z.row, before) then ClearCursor() end
		elseif kind == "spell" and id then
			if A.AddCooldownSpell(id, z.row, before) then ClearCursor() end
		else return false end
		holder.refresh()
		return true
	end

	local function newIcon(z)
		local b = CreateFrame("Button", nil, z)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		A.Frame(b, 7, true):SetAllPoints()
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints(b.icon)
		hl:SetColorTexture(1, 0.95, 0.8, 0.22)
		-- amber corner: glows on the panel while missing
		local over = CreateFrame("Frame", nil, b)
		over:SetAllPoints()
		over:SetFrameLevel(b:GetFrameLevel() + 5)
		b.mark = over:CreateTexture(nil, "OVERLAY")
		b.mark:SetSize(8, 8)
		b.mark:SetPoint("TOPRIGHT", -1, -1)
		b.mark:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
		b:RegisterForDrag("LeftButton")
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(self, btn)
			if btn == "RightButton" then
				if z.row ~= "consume" and z.row ~= "remind" then return end
				A.ToggleGlow(self.spell.name)
				holder.refresh()
				self:GetScript("OnEnter")(self)   -- the tooltip says which it is now
				return
			end
			if takeCursor(z) then return end
			if self.spell.fixed then
				OWN_LISTS[z.row].remove(self.spell.name)
				holder.refresh()
				self:GetScript("OnEnter")(self)
				return
			end
			GameTooltip:Hide()
			if OWN_LISTS[z.row] then OWN_LISTS[z.row].remove(self.spell.name)
			else A.ToggleCooldownSpell(self.spell.name, z.row) end
			holder.refresh()
		end)
		b:SetScript("OnReceiveDrag", function() takeCursor(z) end)
		b:SetScript("OnDragStart", function(self)
			if self.spell.fixed then return end   -- built in: only on or off
			dragged = { name = self.spell.name, row = z.row }
			GameTooltip:Hide()
			gtex:SetTexture(self.spell.icon)
			self:SetAlpha(0.3)
			ghost:Show()
		end)
		b:SetScript("OnDragStop", function()
			if not dragged then return end
			local name, from, to = dragged.name, dragged.row, zoneUnder()
			local before
			if to then before = gapIn(to) end
			local out = not win:IsMouseOver()
			stopDrag()
			if OWN_LISTS[from] then
				if out then OWN_LISTS[from].remove(name) elseif to and to.row == from then OWN_LISTS[from].add(name, before) end
			elseif to and OWN_LISTS[to.row] then OWN_LISTS[to.row].add(name, before)   -- also stays in its row
			elseif to then A.MoveCooldownSpell(name, to.row, before)
			elseif out then A.RemoveCooldownSpell(name) end
			holder.refresh()
		end)
		b:SetScript("OnEnter", function(self)
			if dragged then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			A.CooldownTip(self.spell)
			if z.row == "proc" then GameTooltip:AddLine(A.ProcWhen(self.spell.name), A.C.amber[1], A.C.amber[2], A.C.amber[3], true) end
			if self.spell.fixed then
				GameTooltip:AddLine(self.spell.off and "Off. Click to turn it on." or "On. Click to turn it off.", A.C.amber[1], A.C.amber[2], A.C.amber[3])
				GameTooltip:Show()
				return
			end
			GameTooltip:AddLine((z.row == "hidden" and "Click to show it" or OWN_LISTS[z.row] and "Click to remove it" or "Click to hide it") .. ", drag to move it.",
				A.C.amber[1], A.C.amber[2], A.C.amber[3])
			local on
			if z.row == "consume" or z.row == "remind" then on = A.Glows(self.spell.name) end
			if on ~= nil and self.spell.name == "own:bar" then
				GameTooltip:AddLine(on and "The main bar's icon pulses red in combat when missing. Right-click: no pulse."
					or "No pulse. Right-click: the main bar's icon pulses red in combat when missing.", A.C.amber[1], A.C.amber[2], A.C.amber[3])
			elseif on ~= nil then
				local when = A.GlowsWhenReady(self.spell) and "ready" or "missing"
				GameTooltip:AddLine(on and "Glows when " .. when .. ". Right-click: no glow."
					or "No glow. Right-click: glow when " .. when .. ".", A.C.amber[1], A.C.amber[2], A.C.amber[3])
			end
			local own = self.spell.kind == "own"
			if not OWN_LISTS[z.row] and not (own and z.row == "hidden") then
				GameTooltip:AddLine("Drag it out of the window to " .. (own and "hide" or "remove") .. " it.", A.C.amber[1], A.C.amber[2], A.C.amber[3])
			end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		return b
	end

	local DROP = "Spells from your spell book and items from your bags can be dropped here."
	for i, def in ipairs({ { "short", "Short cooldowns", DROP }, { "long", "Long cooldowns", DROP },
		{ "consume", "Consumables", "Drop elixirs, food, potions, poisons, oils and stones here. Click them on their own bar to use them. They can glow while missing on you or your weapon, potions and healthstones while ready. Right-click one here to turn its glow on or off." },
		{ "remind", "Reminders", "Drop your own buffs from the spell book here. They show in the panel's top row and glow while missing. Right-click one here to turn its glow on or off." },
		{ "proc", "Procs", "Drop skills from your spell book here. Each burns above the panel, big, when it is its moment: a strike like Overpower or Riposte while you can use it, a skill with a cooldown when it is ready, others while the game highlights them. Your class's buff procs are already here: click one to turn it on or off." },
		{ "debuff", "Debuffs on your target", "Drop spells from your spell book here, or a poison from your bags. While yours is on the target it shows above the target frame as a bar, the first one applied on top." },
		{ "hidden", "Hidden", DROP } }) do
		local z = CreateFrame("Frame", nil, holder)
		z:SetSize(WIDTH, HEIGHT)
		z:SetPoint("TOPLEFT", 0, -(i - 1) * (HEIGHT + 26) - 18)
		local bg = z:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
		A.Frame(z, 8, true):SetAllPoints()
		local fs = z:CreateFontString(nil, "OVERLAY")
		fs:SetFont(A.FONT_BODY, 12, "")
		fs:SetPoint("BOTTOMLEFT", z, "TOPLEFT", 0, 4)
		fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		fs:SetText(def[2])
		z.row, z.items, z.icons, z.size, z.per = def[1], {}, {}, 28, 10
		z:EnableMouse(true)
		z:SetScript("OnReceiveDrag", function(self) takeCursor(self) end)
		z:SetScript("OnMouseUp", function(self) takeCursor(self) end)
		z:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(def[3], 1, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		z:SetScript("OnLeave", GameTooltip_Hide)
		zones[i] = z
	end

	holder.refresh = function()
		if dragged then return end
		local rows = A.CooldownSpells and A.CooldownSpells() or {}
		for _, z in ipairs(zones) do
			z.items = OWN_LISTS[z.row] and OWN_LISTS[z.row].spells() or rows[z.row] or {}
			-- smaller icons when they would not fit the box
			local n = #z.items
			z.size = 30
			repeat
				z.size = z.size - 2
				z.per = math.floor((WIDTH - 2 * PAD + SPACE) / (z.size + SPACE))
			until math.ceil(n / z.per) * (z.size + SPACE) - SPACE <= HEIGHT - 2 * PAD or z.size <= 10
			for i = 1, math.max(n, #z.icons) do
				local s = z.items[i]
				local b = z.icons[i]
				if s and not b then b = newIcon(z); z.icons[i] = b end
				b:SetShown(s ~= nil)
				if s then
					b.spell = s
					b:SetSize(z.size, z.size)
					b:SetAlpha(1)
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", PAD + (i - 1) % z.per * (z.size + SPACE),
						-(PAD + math.floor((i - 1) / z.per) * (z.size + SPACE)))
					b.icon:SetTexture(s.icon)
					b.icon:SetDesaturated(z.row == "hidden" or s.off == true)
					b.icon:SetAlpha(s.off and 0.45 or 1)
					b.mark:SetShown((z.row == "consume" or z.row == "remind") and A.Glows(s.name) == true)
				end
			end
		end
	end
	holder:SetScript("OnHide", function() if dragged then stopDrag() end end)
	holder:SetScript("OnShow", function() holder.refresh() end)
	-- learned a spell with the window open
	A.RefreshSpellPicker = function() if holder:IsVisible() then holder.refresh() end end
	sliders[#sliders + 1] = holder   -- refreshed with the other controls
	return holder
end

-- A sample drawn where it sits. The window goes see-through while it covers it.
local function seeThrough(p)
	local function rect(f)
		local l, b, w, h = f:GetRect()
		if not l then return 0, 0, 0, 0 end
		local k = f:GetEffectiveScale()
		return l * k, b * k, (l + w) * k, (b + h) * k
	end
	local l1, b1, r1, t1 = rect(win)
	local l2, b2, r2, t2 = rect(p)
	if l1 < r2 and l2 < r1 and b1 < t2 and b2 < t1 then win:SetAlpha(0.15) end
end
local function previewCooldowns()
	if not A.PreviewCooldowns then return end
	local started = A.PreviewCooldowns(function() win:SetAlpha(1) end)
	if started and _G.OxUICooldowns then seeThrough(_G.OxUICooldowns) end
end
local function previewCombo()
	local f = A.PreviewCombo(function() win:SetAlpha(1) end)
	if f then seeThrough(f) end
end

local moveBtn
local function toggleMove() A.MoveMode(A.moving and "lock" or "unlock") end
-- The window makes room while frames are moved and comes back once they are locked
-- (by its own button or the toolbar's; not when a fight locks them).
local reopen = false
function A.OnMoveMode(on, combat)
	if on and not moving then
		reopen = win ~= nil and win:IsShown()
		if reopen then win:Hide() end
	elseif not on then
		if reopen and not combat then A.FadeIn(win) end
		reopen = false
	end
	moving = on
	if moveBtn then moveBtn.label:SetText(on and "Lock frames" or "Move frames") end
end

-- is this part running, and not switched off since?
local function partOn(key) return A.enabled[key] and A.db.modules[key] ~= false end

local function lootRefresh() if A.db.modules.loot ~= false then A.LootRefresh() end end
local function lootOn(key) return function() return A.db.loot[key] end end
local function ctOn(key) return function() return A.db.ct and A.db.ct[key] end end

local function characterRefresh() if A.CharacterRefresh then A.CharacterRefresh() end end
local function npRefresh() if A.NameplatesRefresh then A.NameplatesRefresh() end end
local function raidSize(which)
	return function(v) if A.SetRaidSize(which, v) then markReload(); A.RaidRefresh() end if refreshAll then refreshAll() end end
end
local function raidAuras(which) return function() return A.RaidAuras(which) end end
local function setRaidAuras(which) return function(v) if A.SetRaidAuras(which, v) then markReload() end end end
local function friendNames() return (A.db.np.friendlyMode or "name") == "name" end

local function refreshBars() if A.RefreshActionButtons then A.RefreshActionButtons() end end
local function upcomingRefresh() if A.RefreshUpcoming then A.RefreshUpcoming() end end

-- One entry of A.HIDEABLE as a checkbox: on the Hide anything page, or its part's own.
local function hideItem(e)
	return { "check", e.label, e.get or function() return A.Hidden(e.key) end, function(v)
		if e.set then e.set(v) else A.db.hide[e.key] = v and true or false end
		if v and e.frames then
			A.ApplyHides()   -- gone right away
		elseif e.frames then
			if not A.UnhideEntry(e.key) then markReload() end   -- back right away if it can be
			if e.page == "Chat" then
				-- it may have been put away while the whole chat was hidden
				for _, fr in pairs(e.frames()) do fr:Show() end
				if A.char.chatHidden and A.SetChatHidden then A.SetChatHidden(true) end
			end
		elseif not A.RefreshFlag(e.key) then
			markReload()     -- its part only reads it at load
		end
	end, e.tip }
end

local GROUPS
GROUPS = {
	{ name = "Modules", columns = 2, items = function()
		-- every part of OxUI; the same switches as on each part's own page
		local names = {}
		for _, g in ipairs(GROUPS) do
			if g.part then names[g.part] = g.name end
		end
		names.meter, names.maptab, names.windowart = "Damage meter tab", "Map tab", "Window drawings"
		local tips = { meter = "Blizzard's damage meter, in a chat tab.",
			maptab = "The zone map, in a chat tab. The key of Blizzard's zone map (Shift-M) opens it.",
			windowart = "Faint drawings in the quest, vendor, mail and trainer windows, where Integrations restyles them." }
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
				function(v) A.db.modules[key] = v; markReload() end, tips[key] }
		end
		return items
	end },
	{ name = "General", items = {
		{ "slider", "Text size", 80, 140, 5, function() return A.db.textScale or 100 end,
			function(v)
				A.db.textScale = (v ~= 100) and v or nil
				markReload()
				C_Timer.After(0, applyScale)   -- once the slider has let go of the mouse
			end, A.PCT, true, 100 },
		{ "choice", "Look", function()
			local o = {}
			for _, st in ipairs(A.STYLES) do o[#o + 1] = { st.key, st.name, A.StyleSwatch(st.key) } end
			return o
		end, function() return A.Style() end, function(v) A.db.style = v; markReload() end },
		{ "heading", "Profile" },
		{ "choice", "This character uses", function()
			local o = {}
			for _, n in ipairs(A.ProfileList()) do o[#o + 1] = { n, n } end
			return o
		end, function() return A.CurrentProfile() end, function(v)
			confirm("Switch to \"" .. v .. "\"? This reloads the UI.", "Switch", function()
				A.UseProfile(v)
				markReload()   -- should the reload not come, its button glows
			end, true)
		end },
		{ "button", "New profile", function()
			showTextBox("New profile", "", function(text)
				local name = (text or ""):gsub("[\r\n]", "")
				local ok, why = A.NewProfile(name)
				if ok then
					textBox:Hide()
				else
					textBox.msg:SetText("|cffd04030" .. tostring(why) .. "|r")
				end
			end).msg:SetText("Type a name, then Create.")
			if textBox.ok.label then textBox.ok.label:SetText("Create") end
		end, "Starts as a copy of the current one, for this character." },
		{ "choice", "Delete profile", function()
			local o = {}
			for _, n in ipairs(A.ProfileList()) do
				if n ~= "Default" and n ~= A.CurrentProfile() and n ~= A.db.activeProfile then o[#o + 1] = { n, n } end
			end
			return o
		end, function() return "Choose one " end,   -- profile names never end in a space: no clash
			function(name)
				confirm("Delete \"" .. name .. "\"? Characters still using it go back to Default.", "Delete", function()
					local ok, why = A.DeleteProfile(name)
					if not ok then A.Print(why) end
				end)
			end },
		{ "heading", "Export and import" },
		{ "button", "Export settings", function()
			local f = showTextBox("Export settings", A.ExportSettings())
			f.msg:SetText(COPY_HINT)
		end, "All your OxUI settings as text, for a backup or another account." },
		{ "button", "Import settings", function()
			showTextBox("Import settings", "", function(text)
				confirm("Replace all your OxUI settings with these?", "Import", function()
					local ok, why = A.ImportSettings(text)
					if ok then
						textBox.msg:SetText("Imported. Reload to apply.")
						markReload()
					else
						textBox.msg:SetText("|cffd04030" .. tostring(why) .. "|r")
					end
				end)
			end).msg:SetText("Paste a string, then Import.")
		end, "Replaces your settings with exported ones." },
	} },
	{ name = "Hide anything", items = function()   -- built when the window opens (needs saved settings)
		local items = {}
		for _, e in ipairs(A.HIDEABLE or {}) do
			if e.page then   -- on that part's own page
			elseif e.section then
				items[#items + 1] = { "heading", e.section }
			else
				items[#items + 1] = hideItem(e)
			end
		end
		return items
	end },
	{ name = "Action bars", part = "actionbars", items = {
		{ "slider", "Button size", 50, 200, 10, function() return math.floor((A.db.barScale or 0.7) * 10 + 0.5) * 10 end,
			function(v)
				if A.SetBarSize and A.SetBarSize(v) then A.db.barScale = v / 100 end
			end, A.PCT, true, A.defaults.barScale * 100, "Edit Mode's icon size, on every bar." },
		{ "check", "Show empty slots", function() return A.db.showEmpty ~= false end,
			function(v) A.db.showEmpty = v; refreshBars() end,
			"Off: invisible, but you can still drop spells on them." },
		{ "check", "Show keybinds", function() return A.db.showKeybinds ~= false end,
			function(v) A.db.showKeybinds = v; refreshBars() end },
		{ "check", "Show macro names", function() return A.db.showMacroNames end,
			function(v) A.db.showMacroNames = v; refreshBars() end },
		{ "check", "Flash when ready", function() return A.db.readyFlash ~= false end,
			function(v) A.db.readyFlash = v end,
			"One flash when a cooldown ends, not after the global cooldown." },
		{ "button", "Line up bars", function()
			if A.SetBarSize then A.SetBarSize(math.floor((A.db.barScale or 0.7) * 100 + 0.5)) end
		end, "Stacks the bars again after you moved them in Edit Mode. In the OxUI layout, new bars join the stack by themselves." },
		{ "button", "Undo OxUI's bar layout", function()
			if A.RestoreEditLayout then A.RestoreEditLayout() end
		end, "Puts your Edit Mode layout back as it was before OxUI changed it." },
	} },
	{ name = "Bar textures", items = function()
		local items = {
			{ "check", "Moving liquid in bars", function() return A.db.barFlow ~= false end,
				function(v) A.db.barFlow = v; A.RefreshFlow() end, "Textures that are liquids: Liquid, Blood, Mana and the like. Cast bars stay still." },
			{ "choice", "On nameplates", function()
				return { { "target", "Your target only" }, { "all", "All" }, { "none", "None" } }
			end, function() return A.db.np.flow or "target" end, function(v) A.db.np.flow = v; npRefresh() end,
				sub = true, needs = function() return A.db.barFlow ~= false and A.db.modules.nameplates ~= false end },
			{ "heading", "Textures" },
		}
		for _, r in ipairs(A.BAR_ROLES) do
			items[#items + 1] = { "choice", r.name, function() return A.BarChoices(r.key) end,
				function() return A.BarChoice(r.key) end, function(v) A.SetBarArt(r.key, v) end }
		end
		items[#items + 1] = { "button", "Reset textures", function()
			wipe(A.db.barArt)
			A.RefreshBarArt()
			if refreshAll then refreshAll() end
		end, "Every bar back to the look's own texture." }
		return items
	end },
	{ name = "Cast bar", part = "castbar", items = {
		{ "button", "Preview", function() A.PreviewCastBar() end },
	} },
	{ name = "Timers", part = "timers", items = {
		{ "heading", "Breath, fatigue and Feign Death" },
		{ "button", "Preview", function() A.PreviewTimers("bars") end, needs = function() return A.db.timers.bars end },
		{ "check", "Show breath, fatigue and Feign Death", function() return A.db.timers.bars end,
			function(v) A.db.timers.bars = v; markReload() end, "Width, height and text size are the cast bar's." },
		{ "heading", "Timed quests" },
		{ "button", "Preview", function() A.PreviewTimers("quests") end, needs = function() return A.db.timers.quests end },
		{ "check", "Show timed quests", function() return A.db.timers.quests end,
			function(v) A.db.timers.quests = v; markReload() end, "Under the minimap, as wide as it." },
	} },
	{ name = "Class panel", part = "cooldowns", items = {
		{ "button", "Preview", previewCooldowns },
		{ "slider", "Opacity out of combat", 0, 100, 5, function() return A.db.cdOOC or 55 end,
			function(v) A.db.cdOOC = v; if A.CooldownsRefresh then A.CooldownsRefresh() end end,
			function(v) return v == 0 and "hidden" or v .. "%" end, false, 55 },
		{ "check", "Shield on the main bar", function() return A.db.cdShieldBar ~= false end,
			function(v) A.db.cdShieldBar = v; if A.CooldownsRelayout then A.CooldownsRelayout() end end,
			"Priest, mage and warlock. While a shield is on you, the main bar shows what it can still take and its time left; the spirit regen timer is a strip under it.",
			needs = function() return (A.CLASS[select(2, UnitClass("player"))] or {}).shieldBar ~= nil end },
		{ "check", "Flames at 90% rage", function() return A.db.cdFlames ~= false end,
			function(v) A.db.cdFlames = v; if A.CooldownsRelayout then A.CooldownsRelayout() end end,
			needs = function() return ((A.CLASS[select(2, UnitClass("player"))] or {}).bar or {}).kind == "power" end },
		{ "choice", "Sound for procs", function() return A.ProcSounds() end, function() return A.ProcSound() end,
			function(v) A.db.cdProcSound = v; A.PlayProcSound() end },
		{ "heading", "Spells and items" },
		{ "spells", "Short cooldowns, long cooldowns, consumables, trinkets, potions, reminders, missing buffs, procs, target debuffs, hidden spells" },
		{ "button", "Reset spells", function()
			confirm("Put this character's spells and items back to the default rows?", "Reset", A.ResetCooldownSpells)
		end },
		{ "check", "Time left on consumables", function() return A.db.consTime ~= false end,
			function(v) A.db.consTime = v; if A.CooldownsRelayout then A.CooldownsRelayout() end end,
			"Oils and stones show it once you apply them from this bar." },
	} },
	{ name = "Combo points", part = "combo", items = {
		{ "button", "Preview", previewCombo },
		{ "choice", "Shape", function() return A.COMBO_SHAPES end, function() return A.db.combo.shape end,
			function(v) A.db.combo.shape = v; A.ComboRefresh() end },
		{ "choice", "Color", function() return A.ComboColors() end, function() return A.db.combo.color end,
			function(v) A.db.combo.color = v; A.ComboRefresh() end },
		{ "choice", "Position", function()
			return { { "panel", "In the class panel" }, { "free", "On their own" } }
		end, function() return A.db.combo.place end,
			function(v) A.db.combo.place = v; A.ComboRefresh() end },
		{ "check", "Show empty points", function() return A.db.combo.empty ~= false end,
			function(v) A.db.combo.empty = v; A.ComboRefresh() end },
		{ "check", "Same look on nameplates", function() return A.db.combo.plates ~= false end,
			function(v) A.db.combo.plates = v; A.ComboRefresh() end,
			"Off: plain diamonds." },
	} },
	{ name = "Unit frames", part = "unitframes", items = {
		{ "button", "Preview", function() A.PreviewUnitFrames() end },
		{ "check", "Players' full names (first and last)", function() return A.db.ufFullNames ~= false end,
			function(v) A.db.ufFullNames = v; if A.RefreshUnitNames then A.RefreshUnitNames() end end },
		{ "check", "Your name on your own frame", function() return A.db.ufOwnName ~= false end,
			function(v) A.db.ufOwnName = v; if A.RefreshUnitNames then A.RefreshUnitNames() end end },
		{ "check", "Focus frame", function() return A.db.focusFrame ~= false end,
			function(v) A.db.focusFrame = v; markReload() end,
			"The unit you set with /focus, with its cast bar and auras. Off: Blizzard's." },
		{ "check", "Other players' debuffs on enemies", function() return A.db.ufOthersDebuffs ~= false end,
			function(v) A.db.ufOthersDebuffs = v; if A.RefreshTargetAuras then A.RefreshTargetAuras() end end,
			"On the target and focus frames, after yours and smaller." },
		{ "check", "Buffs on enemies", function() return A.db.ufEnemyBuffs ~= false end,
			function(v) A.db.ufEnemyBuffs = v; if A.RefreshTargetAuras then A.RefreshTargetAuras() end end,
			"On the target and focus frames. Magic ones, which can be purged, have a blue edge." },
		{ "check", "Debuffs on friends", function() return A.db.ufFriendDebuffs ~= false end,
			function(v) A.db.ufFriendDebuffs = v; if A.RefreshTargetAuras then A.RefreshTargetAuras() end end,
			"On the target and focus frames, before their buffs, in the color of their type: magic, curse, poison or disease." },
		{ "check", "Party frames", function() return A.db.partyFrames ~= false end,
			function(v) A.db.partyFrames = v; markReload() end,
			"With debuffs and a fade out of range. Hidden in raids. Off: Blizzard's." },
	} },
	{ name = "Raid frames", part = "raidframes", label = "Raid frames in the OxUI look", items = {
		{ "button", "Preview", function() A.PreviewRaid() end },
		{ "slider", "Name size", 7, 18, 1, function() return A.db.raidName or 10 end,
			function(v) A.db.raidName = v; A.RaidRefresh() end, nil, nil, A.defaults.raidName },
		{ "check", "Players' full names (first and last)", function() return A.db.raidFullNames ~= false end,
			function(v) A.db.raidFullNames = v; A.RaidRefresh() end },
		{ "slider", "Width", 72, 144, 2, function() return (A.RaidSize()) end, raidSize("w"), A.PX, true, 72,
			"Saved in your Edit Mode layout. Reload before you open Edit Mode, or it may put the old size back." },
		{ "slider", "Height", 36, 72, 2, function() return (select(2, A.RaidSize())) end, raidSize("h"), A.PX, true, 36,
			"Saved in your Edit Mode layout. Reload before you open Edit Mode, or it may put the old size back." },
		{ "check", "Buffs", raidAuras("buffs"), setRaidAuras("buffs"),
			"The game's own setting. Raid-style party frames follow it too." },
		{ "check", "Debuffs", raidAuras("debuffs"), setRaidAuras("debuffs"),
			"The game's own setting. Raid-style party frames follow it too. Off: no highlight for debuffs you can dispel either." },
	} },
	{ name = "Nameplates", part = "nameplates", label = "Nameplates in the OxUI look", items = {
		{ "button", "Preview", function() A.PreviewNameplates() end, needs = function() return not A.nameplatesOff end },
		{ "choice", "Friendly units", function()
			return { { "name", "Name only" }, { "full", "Full plate" }, { "blizzard", "Blizzard's" } }
		end, function() return A.db.np.friendlyMode or "name" end,
			function(v)
				A.db.np.friendlyMode = v
				if A.NameplatesReadd then A.NameplatesReadd() end
				if A.NameplatesNPCs then A.NameplatesNPCs() end
			end },
		{ "check", "All friendly NPCs", function() return A.db.np.friendNPCs ~= false end,
			function(v) A.db.np.friendNPCs = v; if A.NameplatesNPCs then A.NameplatesNPCs() end end,
			"Off: only the NPC you face gets an OxUI name.", sub = true, needs = friendNames },
		{ "slider", "Friendly name size", 8, 28, 1, function() return A.db.np.friendNameSize or 12 end,
			function(v) A.db.np.friendNameSize = v; npRefresh() end, nil, nil, A.defaults.np.friendNameSize, sub = true, needs = friendNames },
		{ "slider", "Width", 80, 200, 4, function() return A.db.np.width end,
			function(v) A.db.np.width = v; npRefresh() end, nil, nil, A.defaults.np.width },
		{ "slider", "Health bar height", 6, 20, 1, function() return A.db.np.height end,
			function(v) A.db.np.height = v; npRefresh() end, nil, nil, A.defaults.np.height },
		{ "slider", "Name size", 7, 24, 1, function() return A.db.np.nameSize end,
			function(v) A.db.np.nameSize = v; npRefresh() end, nil, nil, A.defaults.np.nameSize },
		{ "choice", "Text on the health bar", function()
			return { { "percent", "Percent" }, { "value", "Health" }, { "both", "Both" }, { "none", "None" } }
		end, function() return A.db.np.healthText end, function(v) A.db.np.healthText = v; npRefresh() end },
		{ "choice", "Threat glow", function()
			return { { "auto", "By group role" }, { "dps", "Damage or healer" }, { "tank", "Tank" }, { "off", "Off" } }
		end, function() return A.db.np.threat or "auto" end, function(v) A.db.np.threat = v; npRefresh() end },
		{ "check", "Threat percent", function() return A.db.np.threatPct ~= false end,
			function(v) A.db.np.threatPct = v; npRefresh() end,
			"Beside the health bar; at 100% the mob comes for you. Not shown for tanks or once it is on you.",
			needs = function() return A.db.np.threat ~= "off" end },
		{ "slider", "Your debuffs shown", 0, 8, 1, function() return A.db.np.auras end,
			function(v) A.db.np.auras = v; npRefresh() end, function(v) return v == 0 and "none" or tostring(v) end, nil, A.defaults.np.auras },
		{ "slider", "Fade other plates", 20, 100, 5, function() return A.db.np.fade end,
			function(v) A.db.np.fade = v; npRefresh() end, function(v) return v == 100 and "no fading" or (v .. "% opacity") end, nil, A.defaults.np.fade,
			"While you have a target." },
		{ "slider", "Target plate size", 100, 150, 5, function() return A.db.np.targetScale end,
			function(v) A.db.np.targetScale = v; npRefresh() end, A.PCT, nil, A.defaults.np.targetScale },
		{ "check", "Players' full names (first and last)", function() return A.db.np.fullNames ~= false end,
			function(v) A.db.np.fullNames = v; npRefresh() end },
		{ "check", "Level and elite / rare mark", function() return A.db.np.level end,
			function(v) A.db.np.level = v; npRefresh() end },
		{ "check", "Class colors for players", function() return A.db.np.classColors end,
			function(v) A.db.np.classColors = v; npRefresh() end },
		{ "check", "Cast bar", function() return A.db.np.cast end,
			function(v) A.db.np.cast = v; npRefresh() end },
		{ "check", "Combo points on your target", function() return A.db.np.combo ~= false end,
			function(v) A.db.np.combo = v; npRefresh() end },
	} },
	{ name = "Combat text", part = "combattext", label = "Scrolling combat text", items = {
		{ "button", "Preview", function() A.PreviewCombatText() end },
		{ "slider", "Text size", 12, 36, 1, function() return A.db.ct and A.db.ct.size or 20 end,
			function(v) A.db.ct.size = v end, nil, nil, A.CT_DEFAULTS.size },
		{ "check", "Incoming (left of you)", ctOn("incoming"),
			function(v) A.db.ct.incoming = v; markReload() end,
			"What hits you, in the color of its school, and what you dodge, parry or resist." },
		{ "check", "Heals", ctOn("heals"), function(v) A.db.ct.heals = v end, sub = true, needs = ctOn("incoming") },
		{ "slider", "Hide heals under", 0, 500, 5, function() return A.db.ct and A.db.ct.minHeal or 0 end,
			function(v) A.db.ct.minHeal = v end, function(v) return v == 0 and "off" or tostring(v) end, nil, 0,
			"Hides smaller heals on you and your pet, each tick by itself.", sub = true,
			needs = function() return A.db.ct ~= nil and A.db.ct.incoming and A.db.ct.heals end },
		{ "check", "Power gains", ctOn("power"), function(v) A.db.ct.power = v end,
			"From spells and potions, not regeneration.", sub = true, needs = ctOn("incoming") },
		{ "check", "Experience", ctOn("xp"), function(v) A.db.ct.xp = v end,
			"From kills, quests and new places.", sub = true, needs = ctOn("incoming") },
		{ "check", "Your pet", ctOn("pet"), function(v) A.db.ct.pet = v end,
			"What your pet takes, smaller and dimmer.", sub = true, needs = ctOn("incoming") },
		{ "check", "Icons", ctOn("iconsIn"), function(v) A.db.ct.iconsIn = v end,
			"The damage's school, or your heal or potion.", sub = true, needs = ctOn("incoming") },
		{ "slider", "Hide damage under", 0, 500, 5, function() return A.db.ct and A.db.ct.minIn or 0 end,
			function(v) A.db.ct.minIn = v end, function(v) return v == 0 and "off" or tostring(v) end, nil, 0,
			"Hides smaller hits. Misses and full absorbs always show.", sub = true, needs = ctOn("incoming") },
		{ "check", "Outgoing", ctOn("outgoing"),
			function(v) A.db.ct.outgoing = v; markReload() end,
			"Your hits, and your pet's. Over nameplates, enemies without one keep theirs right of you." },
		{ "choice", "Where your hits show", function()
			return { { "side", "Right of you" }, { "plate", "Over the enemy's nameplate" }, { "both", "Both" } }
		end, function() return A.db.ct and A.db.ct.outWhere or "side" end, function(v) A.db.ct.outWhere = v end,
			sub = true, needs = ctOn("outgoing") },
		{ "check", "Icons", ctOn("iconsOut"), function(v) A.db.ct.iconsOut = v end,
			"The spell that hit, or a melee icon. Now and then it guesses wrong.", sub = true, needs = ctOn("outgoing") },
		{ "check", "Use OxUI's combat log filter", function() return A.db.ct and A.db.ct.logFilter ~= false end,
			function(v) A.db.ct.logFilter = v end,
			"Tells your hits from other people's. Replaces your selected combat log filter; off brings yours back.",
			sub = true, needs = ctOn("outgoing") },
		{ "slider", "Hide damage under", 0, 500, 5, function() return A.db.ct and A.db.ct.minOut or 0 end,
			function(v) A.db.ct.minOut = v end, function(v) return v == 0 and "off" or tostring(v) end, nil, 0,
			"Hides smaller hits. Misses and full absorbs always show.", sub = true, needs = ctOn("outgoing") },
		{ "check", "Notices (above you)", ctOn("notices"),
			function(v) A.db.ct.notices = v; markReload() end,
			"Entering and leaving combat, low health and mana." },
		{ "check", "Reactive strikes", ctOn("reactive"), function(v) A.db.ct.reactive = v end,
			"Riposte, Overpower, Revenge, Execute and the like, when you can use them.", sub = true, needs = ctOn("notices") },
		{ "check", "Hide Blizzard's combat text", ctOn("hideBlizzard"),
			function(v) if A.CTHideBlizzard then A.CTHideBlizzard(v) end end,
			"The text over your character and the numbers over enemies." },
	} },
	{ name = "Highlighter", part = "gather", label = "Highlight herbs, ores, chests and quest objects", items = {
		{ "button", "Preview", function() A.PreviewGather() end },
		{ "check", "Chests", function() return A.db.gatherChest ~= false end,
			function(v) A.db.gatherChest = v; if A.GatherRefresh then A.GatherRefresh() end end,
			"Footlockers, strongboxes, lockboxes and coffers too." },
		{ "check", "Quest objects", function() return A.db.gatherQuest ~= false end,
			function(v) A.db.gatherQuest = v; if A.GatherRefresh then A.GatherRefresh() end end,
			"Things an unfinished quest needs." },
		{ "choice", "Quest object icon", function()
			local o = {}
			for _, i in ipairs(A.GATHER_QUEST_ICONS) do
				o[#o + 1] = { i[1], "|TInterface\\Icons\\" .. i[1] .. ":16:16:0:0:64:64:5:59:5:59|t  " .. i[2] }
			end
			return o
		end, function() return A.GatherQuestIcon() end,
			function(v) A.db.gatherQuestIcon = v; if A.GatherResize then A.GatherResize() end end,
			needs = function() return A.db.gatherQuest ~= false end },
		{ "slider", "Reach", 5, 15, 1, function() return A.db.gatherRange or 15 end,
			function(v) A.db.gatherRange = v; if A.SetGatherRange then A.SetGatherRange(v) end end,
			function(v) return v .. " yd" end, nil, A.defaults.gatherRange },
		{ "slider", "Icon size", 100, 250, 10, function() return A.db.gatherSize or 100 end,
			function(v) A.db.gatherSize = v; if A.GatherResize then A.GatherResize() end end, A.PCT, nil,
			A.defaults.gatherSize },
	} },
	{ name = "Waypoint", part = "waypoint", label = "Show the way to the quest you follow", items = {
		{ "button", "Preview", function() A.PreviewWaypoint() end },
		{ "check", "Pillar of light", function() return A.db.wpPillar ~= false end,
			function(v) A.db.wpPillar = v; if A.WaypointRefresh then A.WaypointRefresh() end end },
		{ "slider", "Pillar disappears within", 0, 150, 5, function() return A.db.wpPillarNear or 40 end,
			function(v) A.db.wpPillarNear = v end, function(v) return v == 0 and "never" or v .. " yd" end, nil, 40,
			"It fades over the 40 yards before that.", needs = function() return A.db.wpPillar ~= false end },
		{ "slider", "Hide marker within", 0, 100, 5, function() return A.db.wpNear or 10 end,
			function(v) A.db.wpNear = v end, function(v) return v == 0 and "never" or v .. " yd" end, nil, 10,
			"The gem and its text, and the pillar with them. They fade over the 10 yards before that." },
		{ "check", "Quest name", function() return A.db.wpName ~= false end,
			function(v) A.db.wpName = v; if A.WaypointRefresh then A.WaypointRefresh() end end },
	} },
	{ name = "Bug grabber", part = "luaerrors", label = "Catch Lua errors", items = {
		{ "button", "Show errors", function()
			local text = A.ErrorText()
			showTextBox("Errors", text or "No errors.").msg:SetText(text and COPY_HINT or "")
		end },
		{ "button", "Clear error log", function() A.ClearErrors() end },
	} },
	{ name = "Integrations", part = "skins", noSwitch = true, items = function()
		local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
		local items, addons = { { "heading", "Blizzard" } }, { { "heading", "Addons" } }
		for _, sk in ipairs(A.SkinList and A.SkinList() or {}) do
			local name = sk.name
			local label = sk.label or (loaded(name) and name or (name .. "  |cff888888(not loaded)|r"))
			local into = sk.label and items or addons
			into[#into + 1] = { "check", label,
				function() return not (A.db.skinsOff and A.db.skinsOff[name]) end,
				function(v)
					A.db.skinsOff = A.db.skinsOff or {}
					A.db.skinsOff[name] = (not v) or nil
					markReload()
				end,
				sk.note }
		end
		for _, it in ipairs(addons) do items[#items + 1] = it end
		return items
	end },
	{ name = "Minimap", part = "minimap", items = function()
		local items = {
		{ "button", "Preview", function() A.PreviewMinimap() end },
		{ "check", "24-hour clock", function() return A.db.clock24 end,
			function(v) A.db.clock24 = v; if A.RefreshMinimap then A.RefreshMinimap() end end },
		{ "check", "Coordinates", function() return A.db.coords end,
			function(v) A.db.coords = v; if A.RefreshMinimap then A.RefreshMinimap() end end },
		{ "check", "OxUI menu icon next to the zone name", function() return A.db.minimapMenu end,
			function(v) A.db.minimapMenu = v; if A.RefreshMinimap then A.RefreshMinimap() end end },
		{ "heading", "Hide" },
		}
		for _, e in ipairs(A.HIDEABLE) do
			if e.page == "Minimap" then items[#items + 1] = hideItem(e) end
		end
		return items
	end },
	{ name = "XP bar", part = "xpbar", items = {
		{ "button", "Preview", function() A.PreviewXPBar() end },
	} },
	{ name = "Level-up banner", part = "levelup", items = {
		{ "button", "Preview", function() A.PreviewLevelUp() end },
	} },
	{ name = "Loot", part = "loot", label = "Loot window, feed and rolls", items = {
		{ "heading", "Loot window" },
		{ "button", "Preview", function() A.LootTest("window") end, needs = lootOn("window") },
		{ "check", "Loot window in the OxUI look", function() return A.db.loot.window end,
			function(v) A.db.loot.window = v; lootRefresh() end },
		{ "check", "Open at the cursor", function() return A.db.loot.cursor end,
			function(v) A.db.loot.cursor = v end, "Off: a fixed spot, set with Move frames.", needs = lootOn("window") },
		{ "check", "Keep it closed while auto-looting", function() return A.db.loot.quietAuto end,
			function(v) A.db.loot.quietAuto = v end, "It still opens when something is left, with full bags for example.", needs = lootOn("window") },
		{ "heading", "Loot feed" },
		{ "button", "Preview", function() A.LootTest("feed") end, needs = lootOn("feed") },
		{ "check", "Show what you loot", function() return A.db.loot.feed end,
			function(v) A.db.loot.feed = v; lootRefresh() end },
		{ "slider", "Fades away after", 2, 60, 1, function() return A.db.loot.feedTime end,
			function(v) A.db.loot.feedTime = v end, function(v) return v .. " s" end, nil, A.defaults.loot.feedTime, needs = lootOn("feed") },
		{ "check", "Money", function() return A.db.loot.feedMoney end,
			function(v) A.db.loot.feedMoney = v end, needs = lootOn("feed") },
		{ "check", "Flames on good loot", function() return A.db.loot.feedFire end,
			function(v) A.db.loot.feedFire = v end,
			"Rare: a short flare. Epic: taller, with embers. Legendary: burns as long as it shows. Quest items: fire on the icon.", needs = lootOn("feed") },
		{ "choice", "Items shown", function()
			return { { 0, "Everything" }, { 1, "Common and better" }, { 2, "Uncommon and better" }, { 3, "Rare and better" } }
		end, function() return A.db.loot.feedQuality end, function(v) A.db.loot.feedQuality = v end, needs = lootOn("feed") },
		{ "choice", "Price", function()
			return { { "auction", "Auction, else vendor" }, { "vendor", "Vendor" }, { "none", "None" } }
		end, function() return A.db.loot.feedPrice end, function(v) A.db.loot.feedPrice = v; lootRefresh() end, needs = lootOn("feed") },
		{ "heading", "Group rolls" },
		{ "button", "Preview", function() A.LootTest("rolls") end, "Two sample rolls. Their buttons work.", needs = lootOn("rolls") },
		{ "check", "Roll cards", function() return A.db.loot.rolls end,
			function(v) A.db.loot.rolls = v; lootRefresh() end,
			"In place of Blizzard's roll windows, with everyone's choice and number." },
		{ "choice", "Hide after", function()
			return { { "never", "Never" }, { "pass", "Pass" }, { "greed", "Greed or pass" }, { "any", "Need, greed or pass" } }
		end, function() return A.db.loot.rollHideAfter or "never" end,
			function(v) A.db.loot.rollHideAfter = v; lootRefresh() end, needs = lootOn("rolls") },
		{ "choice", "Table of rolls", function()
			return { { "hover", "Tooltip, on hover" }, { "always", "Inside the card" } }
		end, function() return A.db.loot.rollList or "hover" end,
			function(v) A.db.loot.rollList = v; lootRefresh() end, needs = lootOn("rolls") },
		{ "slider", "Result stays for", 3, 60, 1, function() return A.db.loot.rollTime end,
			function(v) A.db.loot.rollTime = v end, function(v) return v .. " s" end, nil, A.defaults.loot.rollTime, needs = lootOn("rolls") },
	} },
	{ name = "Chat", part = "chat", items = function()
		local items = {
		{ "button", "Rebuild chat tabs", function() if A.SetupChatTabs then A.SetupChatTabs() end end },
		{ "heading", "Map tab" },
		{ "choice", "Look", function()
			return { { "drawn", "Drawn map" }, { "terrain", "Terrain" } }
		end, function() return A.db.mapTerrain and "terrain" or "drawn" end, function(v)
			A.db.mapTerrain = v == "terrain" or nil
			if A.RefreshMapTab then A.RefreshMapTab() end
		end },
		{ "slider", "Default zoom", 50, 500, 25, function() return A.db.mapZoom or 100 end, function(v)
			A.db.mapZoom = v ~= 100 and v or nil
			if A.ResetMapTab then A.ResetMapTab() end
		end, A.PCT, true, 100, "The zoom it opens with. 100%: the map just fills the tab. Dungeon maps open whole." },
		{ "check", "Dungeon maps", function() return A.db.mapDungeons ~= false end, function(v)
			A.db.mapDungeons = v
			if A.ResetMapTab then A.ResetMapTab() end
		end, "In a dungeon, its floors." },
		{ "check", "Bosses", function() return A.db.mapBosses ~= false end, function(v)
			A.db.mapBosses = v
			if A.RefreshMapTab then A.RefreshMapTab() end
		end, "A skull where each boss is. Point at one for its name.",
			sub = true, needs = function() return A.db.mapDungeons ~= false end },
		{ "check", "Things to look for", function() return A.db.mapMarks ~= false end, function(v)
			A.db.mapMarks = v
			if A.RefreshMapTab then A.RefreshMapTab() end
		end, "Where the Crest of Lordaeron can be, in the Ruins of Lordaeron.",
			sub = true, needs = function() return A.db.mapDungeons ~= false end },
		{ "check", "Follow you", function() return A.db.mapFollow ~= false end, function(v)
			A.db.mapFollow = v
			if A.ResetMapTab then A.ResetMapTab() end
		end, "Off: it opens on you and then stays where it is." },
		{ "check", "Questie's icons", function() return A.db.mapQuestie ~= false end, function(v)
			A.db.mapQuestie = v
			if A.RefreshMapTab then A.RefreshMapTab() end
		end, "Quests, and what is ticked in Questie's menu on the world map: trainers, bankers, mailboxes..." },
		{ "choice", "Unexplored areas", function()
			return { { "blank", "Blank" }, { "tint", "Shown, tinted blue" }, { "full", "Shown in full" } }
		end, function() return A.db.mapUnexplored or "blank" end, function(v)
			A.db.mapUnexplored = v ~= "blank" and v or nil
			if A.RefreshMapTab then A.RefreshMapTab() end
		end },
		{ "heading", "Side buttons" },
		}
		for _, e in ipairs(A.HIDEABLE) do
			if e.page == "Chat" then items[#items + 1] = hideItem(e) end
		end
		return items
	end },
	{ name = "Buffs", part = "buffs", items = {
		{ "button", "Preview", function() A.PreviewBuffs() end },
	} },
	{ name = "Tooltips", part = "tooltip", items = {
		{ "button", "Preview", function() A.PreviewTooltips() end },
		{ "choice", "Position", function()
			return { { "fixed", "Fixed spot" }, { "mouse", "At the mouse" } }
		end, function() return A.db.tip.anchor end, function(v) A.db.tip.anchor = v end },
		{ "check", "Hide unit tooltips in combat", function() return A.db.tip.hideCombat end,
			function(v) A.db.tip.hideCombat = v end },
	} },
	{ name = "Quick menu", part = "quickmenu", items = function()
		local items = { { "heading", "In the menu" } }
		for _, e in ipairs(A.QUICK) do
			items[#items + 1] = { "check", e.label, function() return A.db.quick[e.key] ~= false end,
				function(v) A.db.quick[e.key] = v; A.QuickRefresh() end }
		end
		return items
	end },
	{ name = "Quest tracker", part = "tracker", items = {
		{ "button", "Preview", function() A.PreviewTracker() end },
	} },
	{ name = "Character", part = "character", label = "Item details on the character sheet", items = {
		{ "check", "Enchants", function() return A.db.ch.enchants end,
			function(v) A.db.ch.enchants = v; characterRefresh() end },
		{ "choice", "Mark missing enchants", function()
			return { { "max", "At max level" }, { "always", "At any level" }, { "never", "Never" } }
		end, function() return A.db.ch.missing end, function(v) A.db.ch.missing = v; characterRefresh() end },
		{ "check", "Item level", function() return A.db.ch.ilvl end,
			function(v) A.db.ch.ilvl = v; characterRefresh() end },
		{ "check", "Durability", function() return A.db.ch.durability end,
			function(v) A.db.ch.durability = v; characterRefresh() end, "Shown on items below 100%." },
	} },
	{ name = "Upcoming", part = "upcoming", label = "Upcoming spells in the spell book", items = {
		{ "choice", "Show", function()
			return { { "all", "New spells and higher ranks" }, { "new", "New spells only" }, { "ranks", "Higher ranks only" } }
		end, function() return A.db.upcoming.show end, function(v) A.db.upcoming.show = v; upcomingRefresh() end },
		{ "slider", "Levels ahead", 0, 20, 2, function() return A.db.upcoming.ahead end,
			function(v) A.db.upcoming.ahead = v; upcomingRefresh() end, function(v) return v == 0 and "all" or tostring(v) end, nil, A.defaults.upcoming.ahead },
		{ "check", "Prices", function() return A.db.upcoming.price end,
			function(v) A.db.upcoming.price = v; upcomingRefresh() end },
		{ "check", "Spells on the level-up banner", function() return A.db.upcoming.banner end,
			function(v) A.db.upcoming.banner = v end, "The spells you can train at the new level, and what they cost." },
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
local scrollToMatch   -- set by the search box
local function selectGroup(i)
	current = i
	for j, p in ipairs(pages) do
		p:SetShown(i == j)
		tabs[j].sel:SetShown(i == j)
		tabs[j].bar:SetShown(i == j)
		tabs[j].text:SetTextColor(unpack(i == j and { 1, 0.86, 0.5 } or { 0.85, 0.82, 0.74 }))
	end
	A.char.optionsGroup = GROUPS[i] and GROUPS[i].name
	if scrollToMatch then scrollToMatch(i) end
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
	local bar = scrollBar(scroll, page, 12, 40)
	-- search: bring an option into view (its offset from the top of the page)
	function holder.scrollTo(top) bar.to(top - 30) end
	local h = heading(page, g.name)
	h:SetPoint("TOPLEFT")
	local y = -30
	-- what the search box looks through: { widget, lowercased text }
	holder.found = {}
	local base, inTune = 0, false   -- set while the adjustment section is laid out
	local function put(w, height, text, wide, x)   -- wide: as wide as the page
		if text then holder.found[#holder.found + 1] = { w = w, text = text:lower(), y = -y, tune = inTune } end
		w:SetPoint("TOPLEFT", x or 0, y - base)
		if wide then w:SetPoint("TOPRIGHT", 0, y - base) end
		y = y - height
		page:SetHeight(-y + 10)
	end
	if g.part and not g.noSwitch then   -- noSwitch: only on the Modules page
		local key = g.part
		put(check(page, g.label or "Enabled",
			function() return A.db.modules[key] ~= false end,
			function(v) A.db.modules[key] = v; markReload() end), 34, g.label or "Enabled")
	end
	local items = type(g.items) == "function" and g.items() or g.items
	-- g.columns: a page of nothing but checks, in columns read top to bottom
	local rows = g.columns and math.ceil(#items / g.columns)
	local top, colW = y, 356 / (g.columns or 1)
	for i, it in ipairs(items) do
		local kind = it[1]
		-- label plus tooltip, color codes stripped
		local text = (it[2] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if kind == "check" and type(it[5]) == "string" then text = text .. " " .. it[5] end
		if rows then
			local row = (i - 1) % rows
			y = top - row * 26
			local c = check(page, it[2], it[3], it[4], it[5])
			c:SetWidth(colW - 8)
			put(c, 26, text)
			c:SetPoint("TOPLEFT", math.floor((i - 1) / rows) * colW, top - row * 26)
			y = top - rows * 26
			page:SetHeight(-y + 10)
		else
			local x = it.sub and 22 or 0
			local w
			if kind == "check" then
				w = check(page, it[2], it[3], it[4], it[5])
				w:SetWidth(300 - x)
				put(w, 26, text, nil, x)
			elseif kind == "slider" then
				w = slider(page, it[2], it[3], it[4], it[5], it[6], it[7], it[8], it[9], it[10], it[11])
				put(w, 48, text, true, x)
			elseif kind == "button" then
				w = button(page, it[2], 170, it[3])
				if it[4] then
					w:HookScript("OnEnter", function(self)
						GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
						GameTooltip:SetText(it[4], 1, 1, 1, 1, true)
						GameTooltip:Show()
					end)
					w:HookScript("OnLeave", GameTooltip_Hide)
				end
				put(w, 32, text)
			elseif kind == "choice" then
				w = choice(page, it[2], it[3], it[4], it[5])
				put(w, 60, text, nil, x)
			elseif kind == "spells" then
				w = spellPicker(page)
				put(w, w:GetHeight() + 4, text)
			elseif kind == "heading" then
				y = y - 8
				put(heading(page, it[2]), 28)
			end
			if kind == "button" and it[2] == "Preview" and g.part then
				gate(w, function() return partOn(g.part) and (not it.needs or it.needs()) end)
			elseif it.needs then
				gate(w, it.needs)
			end
		end
	end
	-- Adjustments: the part's small numbers (A.Tunable), applied on release. Their heading
	-- opens and closes them; they start closed under a page of other settings.
	local tun = A.TUNABLES and A.TUNABLES[g.name]
	if tun and #tun > 0 then
		y = y - 8
		local head = CreateFrame("Button", nil, page)
		head:SetSize(170, 24)
		local title = heading(head, "Adjustments")
		title:SetPoint("TOPLEFT")
		local sign = head:CreateFontString(nil, "OVERLAY")
		sign:SetFont(A.FONT_TITLE, 15, "")
		sign:SetPoint("TOPRIGHT", -20, 0)
		sign:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		local hl = head:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.08)
		put(head, 30)
		local closed = page:GetHeight()

		local body = CreateFrame("Frame", nil, page)
		body:SetPoint("TOPLEFT", 0, y)
		body:SetPoint("TOPRIGHT", 0, y)
		base, inTune = y, true
		-- by group, in the order the groups first appear
		local groups, seen = {}, {}
		for _, t in ipairs(tun) do
			local name = t.group or ""
			if not seen[name] then
				seen[name] = {}
				groups[#groups + 1] = name
			end
			table.insert(seen[name], t)
		end
		for _, name in ipairs(groups) do
			if name ~= "" then put(heading(body, name), 28) end
			for _, t in ipairs(seen[name]) do
				local key = t.key
				put(slider(body, t.label, t.min, t.max, t.step,
					function() return A.Tune(key) end,
					function(v)
						A.SetTune(key, v)
						if not A.ApplyTune(t, v) then markReload() end
					end, t.fmt, true, t.default), 48, name .. " " .. t.label, true)
			end
		end
		put(button(body, "Reset adjustments", 170, function()
			confirm("Put the " .. g.name .. " adjustments back to the defaults?", "Reset", function()
				for _, t in ipairs(tun) do
					A.SetTune(t.key, t.default)
					if not A.ApplyTune(t, t.default) then markReload() end
				end
			end)
		end), 32, "reset adjustments")
		local opened = page:GetHeight()
		body:SetHeight(base - y)

		holder.tuneOpen = #items <= 3
		function holder.setTune(open)
			body:SetShown(open)
			sign:SetText(open and "-" or "+")
			page:SetHeight(open and opened or closed)
		end
		holder.setTune(holder.tuneOpen)
		head:SetScript("OnClick", function()
			holder.tuneOpen = not body:IsShown()
			holder.setTune(holder.tuneOpen)
		end)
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
	A.Crest(edge, 130)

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
	local listBar = scrollBar(scroll, list, -4, 50)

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
	-- the open page scrolls to its first matching option
	function scrollToMatch(i)
		local p = pages[i]
		if not p or not p.scrollTo then return end
		if query == "" or GROUPS[i].name:lower():find(query, 1, true) then p.scrollTo(0) return end
		for _, f in ipairs(p.found) do
			if f.text:find(query, 1, true) then p.scrollTo(f.y) return end
		end
	end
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
				tab:SetPoint("TOPRIGHT", -14, y)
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
			local tuneHit = false   -- a match in the adjustments opens them
			for _, f in ipairs(pages[i].found) do
				local on = hit and f.text:find(query, 1, true) ~= nil
				tuneHit = tuneHit or on and f.tune
				if on and not f.wash then
					f.wash = f.w:CreateTexture(nil, "BACKGROUND")
					f.wash:SetPoint("TOPLEFT", -4, 2)
					f.wash:SetPoint("BOTTOMRIGHT", 4, -2)
					f.wash:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
				end
				if f.wash then f.wash:SetShown(on) end
			end
			if pages[i].setTune then pages[i].setTune(tuneHit or pages[i].tuneOpen) end
		end
		if rule then rule:SetShown(query == "") end
		list:SetHeight(-y + 8)
		listBar.to(0)
		if first and not matches(current) then selectGroup(first) end
		for j, p in ipairs(pages) do p:SetShown(j == current and tabs[j]:IsShown()) end
		scrollToMatch(current)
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
	moveBtn = button(win, A.moving and "Lock frames" or "Move frames", 130, toggleMove)
	moveBtn:SetPoint("BOTTOMLEFT", 14, 18)
	reloadBtn = button(win, "Reload UI", 130, ReloadUI)
	reloadBtn:SetPoint("BOTTOMRIGHT", -20, 18)
	local n = win:CreateFontString(nil, "OVERLAY")
	n:SetFont(A.FONT_BODY, 10, "")
	n:SetPoint("RIGHT", reloadBtn, "LEFT", -10, 0)
	n:SetPoint("LEFT", moveBtn, "RIGHT", 10, 0)
	n:SetJustifyH("RIGHT")
	n:SetTextColor(0.75, 0.80, 0.72)
	n:SetText("Reload to apply")
	reloadBtn.note = n

	refreshAll = function()
		applyScale()
		for _, c in ipairs(checks) do c.refresh() end
		for _, sl in ipairs(sliders) do sl.refresh() end
		for _, ch in ipairs(choices) do ch.refresh() end
		for _, tab in ipairs(tabs) do
			tab.off:SetShown(tab.part ~= nil and A.db.modules[tab.part] == false)
		end
		for _, w in ipairs(gates) do applyGate(w) end
		showPending()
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
	if GameMenuFrame.InitButtons and GameMenuFrame.Layout then
		-- current menu: a button of our own under the last one. Not through its AddButton:
		-- called from an addon, that taints the menu, and with it Log Out and Edit Mode.
		local b = CreateFrame("Button", "OxUIMenuButton", GameMenuFrame.Border or GameMenuFrame, "GameMenuFrameButtonTemplate")
		b:SetText("|cffffb84dOx|rUI")
		b:SetScript("OnClick", openFromMenu)
		b:Hide()
		A.menuButton = b
		hooksecurefunc(GameMenuFrame, "Layout", function(self)
			local last = self.closeButton
			b:SetShown(last ~= nil)
			if not last then return end
			b:SetFrameLevel(last:GetFrameLevel())
			b:ClearAllPoints()
			b:SetPoint("TOP", last, "BOTTOM")
			-- each layout sets the height anew, so this never adds up
			self:SetHeight(self:GetHeight() + b:GetHeight())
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
