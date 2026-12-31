-- OxUI Skins: other addons' windows, and some of Blizzard's (popups, Esc menu,
-- quests, gossip, vendor, mail, trainer), in the OxUI look. Each skin waits for its
-- addon to load, then restyles the window once it exists: Blizzard template art
-- (frame, insets, buttons, input boxes, checkboxes, scroll bars) faded out and
-- OxUI's panel, frames, title strip and fonts put in its place. Nothing in the
-- other addon changes; with this part off it looks as it always did.

local _, A = ...

local skins, notes, labels, owners = {}, {}, {}, {}
-- A.RegisterSkin("AddonName", function() ... end, "note"): runs once the addon
-- is loaded, unless switched off on the Integrations page (A.db.skinsOff).
-- label: what a window of Blizzard's is called there, in place of the addon's name.
-- owner: the addon to wait for, when one addon has several windows with a switch each.
function A.RegisterSkin(name, fn, note, label, owner)
	skins[name], notes[name], labels[name], owners[name] = fn, note, label, owner or name
end

-- for the Integrations page: { name, note, label } sorted by name
function A.SkinList()
	local t = {}
	for name in pairs(skins) do t[#t + 1] = { name = name, note = notes[name], label = labels[name] } end
	table.sort(t, function(a, b) return (a.label or a.name):lower() < (b.label or b.name):lower() end)
	return t
end

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------
local function fade(r) if r and r.SetAlpha then r:SetAlpha(0) end end

-- Fonts for template buttons: Blizzard swaps font objects on enable/disable, so
-- the colors live in font objects rather than on the text.
local btnFont, btnFontOff, btnFontHi
local function buttonFonts()
	if btnFont then return end
	btnFont = CreateFont("OxUISkinButtonFont")
	btnFont:SetFont(A.FONT_BODY, A.FS(11), "")
	local ink = A.DarkStrips() and A.C.text or A.C.ink
	btnFont:SetTextColor(ink[1], ink[2], ink[3])
	btnFontHi = CreateFont("OxUISkinButtonFontHi")
	btnFontHi:SetFont(A.FONT_BODY, A.FS(11), "")
	btnFontHi:SetTextColor(ink[1], ink[2], ink[3])
	btnFontOff = CreateFont("OxUISkinButtonFontOff")
	btnFontOff:SetFont(A.FONT_BODY, A.FS(11), "")
	btnFontOff:SetTextColor(ink[1], ink[2], ink[3], 0.4)
end

-- UIPanelButtonTemplate (and the close button): aged-paper face, thin edge.
-- gap: kept free above and below, for buttons that touch.
local function skinButton(b, text, gap)
	if b.oxSkin then return end
	b.oxSkin = true
	for _, k in ipairs({ "Left", "Middle", "Center", "Right" }) do fade(b[k]) end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		if b[get] then fade(b[get](b)) end
	end
	-- Blizzard sets the art again on some state changes; keep it gone
	for _, set in ipairs({ "SetNormalTexture", "SetPushedTexture", "SetDisabledTexture", "SetNormalAtlas", "SetPushedAtlas" }) do
		if b[set] then hooksecurefunc(b, set, function(self)
			fade(self:GetNormalTexture()); fade(self:GetPushedTexture()); fade(self:GetDisabledTexture())
		end) end
	end
	local bg = b:CreateTexture(nil, "BACKGROUND", nil, -7)
	gap = gap or 0
	bg:SetPoint("TOPLEFT", 2, -2 - gap)
	bg:SetPoint("BOTTOMRIGHT", -2, 2 + gap)
	bg:SetTexture(A.PARCHMENT, nil, nil, "TRILINEAR")
	local edge = A.Frame(b, 8, true)
	edge:SetPoint("TOPLEFT", 0, -gap)
	edge:SetPoint("BOTTOMRIGHT", 0, gap)
	edge:SetFrameLevel(b:GetFrameLevel() + 1)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", 3, -3 - gap)
	hl:SetPoint("BOTTOMRIGHT", -3, 3 + gap)
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
	buttonFonts()
	if b.SetNormalFontObject then
		b:SetNormalFontObject(btnFont)
		b:SetHighlightFontObject(btnFontHi)
		b:SetDisabledFontObject(btnFontOff)
	end
	if text then
		local fs = b:CreateFontString(nil, "OVERLAY")
		fs:SetFontObject(btnFont)
		fs:SetPoint("CENTER", 0, 0)
		fs:SetText(text)
	end
	-- dim the face when disabled (the text dims through its font object)
	local function state() bg:SetAlpha(b:IsEnabled() and 1 or 0.5) end
	hooksecurefunc(b, "SetEnabled", state)
	hooksecurefunc(b, "Enable", state)
	hooksecurefunc(b, "Disable", state)
	state()
end

-- InputBoxTemplate / SearchBoxTemplate: dark field, thin edge, body font.
-- keepFont: Blizzard's font stays. Never read GetFontObject and set it back after
-- SetFont: the font can end up its own parent, and the game hangs while loading.
-- gap: kept free above and below, for boxes that touch.
local function skinEdit(e, keepFont, gap)
	if e.oxSkin then return end
	gap = gap or 0
	e.oxSkin = true
	for _, k in ipairs({ "Left", "Middle", "Right" }) do fade(e[k]) end
	local bg = e:CreateTexture(nil, "BACKGROUND", nil, -7)
	bg:SetPoint("TOPLEFT", -5, -gap)
	bg:SetPoint("BOTTOMRIGHT", 0, gap)
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local edge = A.Frame(e, 8, true)
	edge:SetPoint("TOPLEFT", bg, "TOPLEFT")
	edge:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT")
	edge:SetFrameLevel(math.max(0, e:GetFrameLevel() - 1))
	e.oxEdge = edge
	if not keepFont then
		local _, size = e:GetFont()
		e:SetFont(A.FONT_BODY, A.FS(size or 12), "")
	end
	e:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	-- focused: accent edge
	e:HookScript("OnEditFocusGained", function() edge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1) end)
	e:HookScript("OnEditFocusLost", function() edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1) end)   -- gold: "the style's own color"
end

-- UICheckButtonTemplate: a small dark box with an accent square when ticked.
local function skinCheck(c)
	if c.oxSkin then return end
	c.oxSkin = true
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		if c[get] then fade(c[get](c)) end
	end
	local box = c:CreateTexture(nil, "BACKGROUND", nil, -7)
	box:SetPoint("CENTER")
	box:SetSize(16, 16)
	box:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local edge = A.Frame(c, 8, true)
	edge:SetPoint("TOPLEFT", box, "TOPLEFT", -2, 2)
	edge:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 2, -2)
	c:SetCheckedTexture(A.WHITE)
	local t = c:GetCheckedTexture()
	t:ClearAllPoints()
	t:SetPoint("CENTER", box)
	t:SetSize(10, 10)
	t:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
	if c.SetDisabledCheckedTexture then
		c:SetDisabledCheckedTexture(A.WHITE)
		local d = c:GetDisabledCheckedTexture()
		d:ClearAllPoints(); d:SetPoint("CENTER", box); d:SetSize(10, 10)
		d:SetVertexColor(0.5, 0.5, 0.5, 0.6)
	end
end

-- Modern minimal scroll bar: arrows and track art gone, a 1px rail, flat thumb.
local function skinScrollBar(sb)
	if not sb or sb.oxSkin then return end
	sb.oxSkin = true
	for _, k in ipairs({ "Back", "Forward", "ScrollUpButton", "ScrollDownButton" }) do
		local b = sb[k] or (sb.GetName and sb:GetName() and _G[sb:GetName() .. k])
		if b then b:SetAlpha(0); b:EnableMouse(false) end
	end
	local track = sb.Track or sb
	for _, r in ipairs({ track:GetRegions() }) do
		if r:IsObjectType("Texture") then r:SetAlpha(0) end
	end
	local rail = track:CreateTexture(nil, "BACKGROUND", nil, 1)
	rail:SetWidth(1)
	rail:SetPoint("TOP", track, "TOP", 0, 0)
	rail:SetPoint("BOTTOM", track, "BOTTOM", 0, 0)
	rail:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.6)
	local thumb = (sb.GetThumb and sb:GetThumb()) or (track and track.Thumb) or sb.ThumbTexture
	if thumb and thumb.GetRegions then
		for _, r in ipairs({ thumb:GetRegions() }) do
			if r:IsObjectType("Texture") then r:SetAlpha(0) end
		end
		local flat = thumb:CreateTexture(nil, "ARTWORK", nil, 7)
		flat:SetPoint("TOP", 0, -1)
		flat:SetPoint("BOTTOM", 0, 1)
		flat:SetWidth(5)
		flat:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 1)
		if thumb.HookScript and thumb:IsObjectType("Button") then
			thumb:HookScript("OnEnter", function() flat:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1) end)
			thumb:HookScript("OnLeave", function() flat:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 1) end)
		end
	end
end

-- InsetFrameTemplate, tooltip-style boxes: darker inset with a thin edge.
local function skinInset(f, solid)
	if f.oxSkin then return end
	f.oxSkin = true
	fade(f.NineSlice); fade(f.Bg)
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
	bg:SetAllPoints()
	if solid then
		bg:SetTexture(A.FELT, nil, nil, "TRILINEAR")
	else
		bg:SetColorTexture(0, 0, 0, 0.28)
	end
	local edge = A.Frame(f, 10, true)
	edge:SetAllPoints()
	edge:SetFrameLevel(f:GetFrameLevel() + 1)
end

-- Every font string under a frame: the theme's body font, same size.
local function fonts(f)
	for _, r in ipairs({ f:GetRegions() }) do
		if r:IsObjectType("FontString") and not r.oxFont then
			r.oxFont = true
			local _, size, flags = r:GetFont()
			if size then r:SetFont(A.FONT_BODY, A.FS(size), flags or "") end
		end
	end
end

-- Walk a window: skin what is recognizable, fonts everywhere.
local function walk(f, depth)
	depth = depth or 0
	if depth > 8 then return end
	fonts(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if c:IsObjectType("EditBox") then
			if c.Left and c.Middle and c.Right then skinEdit(c) end
			fonts(c)
		elseif c:IsObjectType("CheckButton") then
			skinCheck(c)
			fonts(c)
		elseif c:IsObjectType("Button") and c.Left and c.Middle and c.Right then
			skinButton(c)
		elseif c.ScrollBar or c:GetObjectType() == "EventFrame" and c.Track then
			skinScrollBar(c.ScrollBar or c)
		elseif c.NineSlice and not c.oxSkin then
			-- insets keep their dark see-through look; tooltip-like boxes get a solid panel
			skinInset(c, not c.Bg)
		end
		walk(c, depth + 1)
	end
end

-- A whole window: panel + main frame, aged-paper title strip, close button.
local function skinWindow(f, titleHeight)
	if f.oxSkin then return end
	f.oxSkin = true
	for _, r in ipairs({ f:GetRegions() }) do
		if r:IsObjectType("Texture") then r:SetAlpha(0) end
	end
	for _, k in ipairs({ "NineSlice", "Bg", "TopTileStreaks", "PortraitContainer", "Inset" }) do fade(f[k]) end
	local bg = A.Panel(f, 1)
	bg:SetAllPoints()
	local edge = A.Wrap(f, f, 18)
	A.Crest(edge)
	edge:SetFrameLevel(f:GetFrameLevel() + 20)

	local strip = CreateFrame("Frame", nil, f)
	strip:SetPoint("TOPLEFT")
	strip:SetPoint("TOPRIGHT")
	strip:SetHeight(titleHeight or 24)
	strip:SetFrameLevel(f:GetFrameLevel() + 1)
	A.Parchment(strip, "BOTTOM")
	local tc = f.TitleContainer
	if tc then tc:SetFrameLevel(strip:GetFrameLevel() + 2) end
	local title = (tc and tc.TitleText) or f.TitleText
	if title then
		title:SetFont(A.FONT_TITLE, A.FS(16), "")
		A.Ink(title)
		title.oxFont = true
	end
	local close = f.CloseButton
	if close then
		close:ClearAllPoints()
		close:SetPoint("RIGHT", strip, "RIGHT", -4, 0)
		close:SetSize(20, 18)
		close:SetFrameLevel(strip:GetFrameLevel() + 3)
		skinButton(close, "X")
	end
end

---------------------------------------------------------------------------
-- Pointy: the list window (PointyFrame), built the first time it opens
---------------------------------------------------------------------------
A.RegisterSkin("Pointy", function()
	local function skin()
		local f = PointyFrame
		if not f then return end
		if not f.oxSkin then
			skinWindow(f, 24)
			walk(f)
			-- rows and suggestions are made as the lists fill: skin them as they come
			local pending
			local function again()
				if pending then return end
				pending = true
				C_Timer.After(0, function() pending = false; walk(f) end)
			end
			f:HookScript("OnShow", again)
			for _, c in ipairs({ f:GetChildren() }) do
				for _, s in ipairs({ c:GetChildren() }) do
					if s:IsObjectType("ScrollFrame") and s:GetScrollChild() then
						hooksecurefunc(s:GetScrollChild(), "SetHeight", again)
					end
				end
				if c:IsObjectType("EditBox") then c:HookScript("OnTextChanged", again) end
			end
		end
	end
	if Pointy_Toggle then hooksecurefunc("Pointy_Toggle", skin) end
	skin()   -- already open (e.g. after a reload with it shown)
end, "The mob list window.")

---------------------------------------------------------------------------
-- Baganator: through its skin API. Every piece it makes (windows, buttons,
-- item slots, tabs, search, scroll bars...) comes to our listener, on top of
-- Baganator's own "Blizzard" skin. Its other skins (Dark, ElvUI...) are left alone.
---------------------------------------------------------------------------
-- Tabs: flat, parchment + accent edge when selected.
local function paintTab(t)
	if not t.oxBg then return end
	if t.oxSelected then
		t.oxBg:SetTexture(A.PARCHMENT, nil, nil, "TRILINEAR")
		t.oxEdge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
	else
		t.oxBg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
		t.oxEdge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	end
	local fs = t.GetFontString and t:GetFontString() or t.Text
	if fs then
		local c = t.oxSelected and (A.DarkStrips() and A.C.text or A.C.ink) or A.C.text
		fs:SetTextColor(c[1], c[2], c[3])
	end
end

local function hideTabArt(t)
	for _, r in ipairs({ t:GetRegions() }) do
		if r:IsObjectType("Texture") and r ~= t.oxBg and r ~= t.oxHl then r:SetAlpha(0) end
	end
end

local function skinTab(t)
	if t.oxSkin then return end
	t.oxSkin = true
	hideTabArt(t)
	t.oxBg = t:CreateTexture(nil, "BACKGROUND", nil, -7)
	t.oxBg:SetPoint("TOPLEFT", 3, -3)
	t.oxBg:SetPoint("BOTTOMRIGHT", -3, 3)
	t.oxEdge = A.Frame(t, 8, true)
	t.oxEdge:SetPoint("TOPLEFT", t.oxBg, "TOPLEFT", -1, 1)
	t.oxEdge:SetPoint("BOTTOMRIGHT", t.oxBg, "BOTTOMRIGHT", 1, -1)
	t.oxHl = t:CreateTexture(nil, "HIGHLIGHT")
	t.oxHl:SetAllPoints(t.oxBg)
	t.oxHl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.15)
	local fs = t.GetFontString and t:GetFontString() or t.Text
	if fs then
		local _, size = fs:GetFont()
		fs:SetFont(A.FONT_BODY, A.FS(size or 11), "")
	end
	t.oxSelected = t.isSelected or (t.IsEnabled and not t:IsEnabled()) or false
	t:HookScript("OnShow", function() hideTabArt(t); paintTab(t) end)
	paintTab(t)
end

local tabHooks
local function hookTabs()
	if tabHooks then return end
	tabHooks = true
	local function mark(tab, on) if tab and tab.oxSkin then tab.oxSelected = on; hideTabArt(tab); paintTab(tab) end end
	if PanelTemplates_SelectTab then hooksecurefunc("PanelTemplates_SelectTab", function(t) mark(t, true) end) end
	if PanelTemplates_DeselectTab then hooksecurefunc("PanelTemplates_DeselectTab", function(t) mark(t, false) end) end
	if PanelTemplates_SetTab then
		hooksecurefunc("PanelTemplates_SetTab", function(frame, index)
			for i, t in ipairs(frame and frame.Tabs or {}) do mark(t, i == index) end
		end)
	end
end

-- Side tabs (bank tabs): the icon in a square with a thin edge.
local function skinSideTab(t)
	if t.oxSkin then return end
	t.oxSkin = true
	fade(t.Background)
	if t.GetNormalTexture then fade(t:GetNormalTexture()) end
	local icon = t.Icon
	if icon then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
	local bg = t:CreateTexture(nil, "BACKGROUND", nil, -7)
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local edge = A.Frame(t, 8, true)
	edge:SetPoint("TOPLEFT", -2, 2)
	edge:SetPoint("BOTTOMRIGHT", 2, -2)
end

-- Thin edge around an icon, in the item's quality color (green and better; poor and
-- common items, and empty slots, get the plain edge).
local function qualityEdge(b, icon)
	local edge = A.Frame(b, 8, true)
	-- slots can touch: the flat 1px lines stay inside, or they'd color the neighbours' edges
	local out = A.Flat() and 0 or 1
	edge:SetPoint("TOPLEFT", icon, "TOPLEFT", -out, out)
	edge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", out, -out)
	edge:SetFrameLevel(b:GetFrameLevel() + 2)
	local ib = b.IconBorder
	if ib then
		ib:SetAlpha(0)
		local function tint()
			local r, g, bb = ib:GetVertexColor()
			-- white and grey (common, poor) say nothing: plain edge
			if ib:IsShown() and math.max(r, g, bb) - math.min(r, g, bb) > 0.05 then
				edge:SetBackdropBorderColor(r, g, bb, 1)
			else
				edge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
			end
		end
		-- SetShown doesn't go through Show / Hide: without it an emptied slot keeps its last color
		for _, m in ipairs({ "SetVertexColor", "Show", "Hide", "SetShown" }) do hooksecurefunc(ib, m, tint) end
		if b.SetItemButtonQuality then hooksecurefunc(b, "SetItemButtonQuality", tint) end
		tint()
	end
end

-- Item slots: square icon on a dark slot, quality edge.
-- tags.keepNormal: Blizzard's code recolors the normal texture, so it must stay (unseen).
local function skinItem(b, tags)
	if b.oxSkin then return end
	b.oxSkin = true
	local icon = b.icon or b.Icon
	if icon then
		local m = icon.GetMaskTexture and icon:GetMaskTexture(1)
		if m then icon:RemoveMaskTexture(m) end
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	if tags and tags.keepNormal then
		local n = b.GetNormalTexture and b:GetNormalTexture()
		if n then
			n:SetAlpha(0)
			hooksecurefunc(n, "SetVertexColor", fade)
		end
	elseif b.ClearNormalTexture then b:ClearNormalTexture() elseif b.GetNormalTexture then fade(b:GetNormalTexture()) end
	if b.SlotBackground and not (tags and tags.containerBag) then
		b.SlotBackground:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
		b.SlotBackground:ClearAllPoints()
		b.SlotBackground:SetAllPoints(icon or b)
	end
	qualityEdge(b, icon or b)
end

-- A Baganator window (bags, bank, guild bank, settings): panel, frame, title strip.
local function skinBagWindow(f)
	if f.oxSkin then return end
	f.oxSkin = true
	for _, k in ipairs({ "NineSlice", "Bg", "TitleBg", "TopTileStreaks", "PortraitContainer" }) do fade(f[k]) end
	if f.NineSlice then
		for _, r in ipairs({ f.NineSlice:GetRegions() }) do r:SetAlpha(0) end
	end
	local bg = A.Panel(f, 0.96)
	bg:SetAllPoints()
	local edge = A.Wrap(f, f, 18)
	A.Crest(edge)
	edge:SetFrameLevel(f:GetFrameLevel() + 20)
	local strip = CreateFrame("Frame", nil, f)
	strip:SetPoint("TOPLEFT")
	strip:SetPoint("TOPRIGHT")
	strip:SetHeight(22)
	strip:SetFrameLevel(f:GetFrameLevel() + 1)
	A.Parchment(strip, "BOTTOM")
	local tc = f.TitleContainer
	if tc then tc:SetFrameLevel(strip:GetFrameLevel() + 2) end
	local title = (tc and tc.TitleText) or f.TitleText
	if title then
		title:SetFont(A.FONT_TITLE, A.FS(15), "")
		A.Ink(title)
	end
	if f.CloseButton then
		f.CloseButton:SetFrameLevel(strip:GetFrameLevel() + 3)
		f.CloseButton:SetSize(20, 18)
		skinButton(f.CloseButton, "X")
	end
	if f.Inset then skinInset(f.Inset) end
end

local function skinDialog(f)
	if f.oxSkin then return end
	f.oxSkin = true
	fade(f.NineSlice); fade(f.Bg)
	if f.SetBackdrop then pcall(f.SetBackdrop, f, nil) end
	local bg = A.Panel(f, 0.98)
	bg:SetAllPoints()
	local edge = A.Wrap(f, f, 16)
	edge:SetFrameLevel(f:GetFrameLevel() + 10)
	fonts(f)
end

local function labelFont(r, amber)
	local fs = (r.IsObjectType and r:IsObjectType("FontString") and r) or (r.GetFontString and r:GetFontString()) or r.Text or r.Label
	if not fs or not fs.GetFont then return end
	local _, size, flags = fs:GetFont()
	fs:SetFont(A.FONT_BODY, A.FS(size or 12), flags or "")
	if amber then fs:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3]) end
end

local BAG = {
	ButtonFrame = skinBagWindow,
	Dialog = skinDialog,
	Button = function(b) skinButton(b) end,
	IconButton = function(b) skinButton(b) end,
	ItemButton = skinItem,
	SearchBox = function(e) skinEdit(e) end,
	EditBox = function(e) if e.Left then skinEdit(e) end end,
	TabButton = function(t) hookTabs(); skinTab(t) end,
	TopTabButton = function(t) hookTabs(); skinTab(t) end,
	SideTabButton = skinSideTab,
	TrimScrollBar = skinScrollBar,
	CheckBox = skinCheck,
	InsetFrame = function(f) skinInset(f) end,
	CategoryLabel = function(r) labelFont(r, true) end,
	CategorySectionHeader = function(r) labelFont(r, true) end,
}

A.RegisterSkin("Baganator", function()
	local api = Baganator and Baganator.API and Baganator.API.Skins
	if not (api and api.RegisterListener and api.GetCurrentSkin) then return end
	local warned
	local function on()
		local ok, key = pcall(api.GetCurrentSkin)
		if ok and key == "blizzard" then return true end
		if not warned then
			warned = true
			A.Print("Baganator uses its \"" .. tostring(key) .. "\" skin; pick \"Blizzard\" in Baganator's settings for the OxUI look")
		end
	end
	local function apply(details)
		local fn = BAG[details.regionType]
		if not fn or not details.region or not on() then return end
		local tags = {}
		for _, t in ipairs(details.tags or {}) do tags[t] = true end
		local ok, err = pcall(fn, details.region, tags)
		if not ok then A.LogError("skin Baganator " .. details.regionType, err) end
	end
	api.RegisterListener(apply)
	-- pieces Baganator made before we got here
	for _, details in ipairs(api.GetAllFrames and api.GetAllFrames() or {}) do apply(details) end
end, "Its bags and bank, on Baganator's \"Blizzard\" skin (pick that one in Baganator's settings).")

---------------------------------------------------------------------------
-- RestedXP guides: given an "OxUI" theme through its own theme system, built
-- from the current OxUI palette (any style), so its guide window, arrow and
-- step list follow the look. Picked for you once, while you're on its default
-- theme; choose another in RestedXP's settings and OxUI leaves it alone.
---------------------------------------------------------------------------
A.RegisterSkin("RXPGuides", function()
	local tries = 0
	local function setup()
		-- the real addon object (the RXPGuides global is only a small public table)
		local ace = LibStub and LibStub("AceAddon-3.0", true)
		local okA, rxp = false, nil
		if ace then okA, rxp = pcall(ace.GetAddon, ace, "RXPGuides", true) end
		if not okA then rxp = nil end
		local ready = rxp and rxp.RegisterTheme and rxp.settings and rxp.settings.profile and rxp.RXPFrame
		if not ready then
			tries = tries + 1
			if tries < 40 then
				C_Timer.After(0.5, setup)
			else
				A.LogError("skin RXPGuides", "RestedXP never became ready (addon " .. tostring(rxp ~= nil) .. ")")
			end
			return
		end
		local C = A.C
		local function rgba(c, a) return { c[1], c[2], c[3], a or 1 } end
		local function hexOf(c) return ("|cFF%02X%02X%02X"):format(c[1] * 255, c[2] * 255, c[3] * 255) end
		local accent = A.Flat() and C.active or C.amber
		local tex = "Interface/AddOns/RXPGuides/Textures/DarkMode/"   -- neutral greys: tint well
		local theme = {
			name = "OxUI",
			displayName = "OxUI",
			author = "OxUI",
			version = 2,
			background = rgba(C.umber),
			bottomFrameBG = rgba(C.slot or C.trough),
			bottomFrameHighlight = rgba(accent),
			mapPins = rgba(accent),
			tooltip = hexOf(accent),
			texturePath = tex,
			headerTexture = "rxp-banner",
			font = A.FONT_BODY,
			textColor = { C.text[1], C.text[2], C.text[3] },
			applicable = true,
			bgTextures = { edge = A.WHITE, bottom = A.WHITE },
			edges = { edge = tex .. "rxp-borders", guideName = tex .. "rxp-borders" },
		}
		rxp:RegisterTheme(theme)
		local prof = rxp.settings.profile
		if not A.db.rxpThemeSet and (prof.activeTheme == nil or rxp:UsesDefaultTheme()) then
			prof.activeTheme = "OxUI"
		end
		A.db.rxpThemeSet = true
		if prof.activeTheme ~= "OxUI" then return end
		-- show it now (RestedXP's own reload only runs with its live-reload setting on)
		pcall(rxp.LoadActiveTheme, rxp)
		if rxp.RenderFrame then pcall(rxp.RenderFrame, "themeReload") end
		if rxp.SetupArrow then pcall(rxp.SetupArrow) end
		local v2 = rxp.v2
		if v2 and v2.IsGuideWindowEnabled and select(2, pcall(v2.IsGuideWindowEnabled, v2)) then
			pcall(v2.UpdateGuideWindow, v2)
			local okW, win = pcall(v2.GetGuideWindow, v2)
			if okW and win and win.UpdateTheme then pcall(win.UpdateTheme, win, {}) end
			if v2.UpdateActiveStepTheme then pcall(v2.UpdateActiveStepTheme, v2) end
		end
	end
	setup()
end, "Its guide window, step list and arrow, through an \"OxUI\" theme in RestedXP's own theme list.")

---------------------------------------------------------------------------
-- Blizzard's popups and Esc menu. Only painted: no script, no size and no field
-- Blizzard reads is touched, as their buttons do protected things (log out, release).
-- Both windows measure their own direct children, so the art hangs on a child of
-- theirs (BG, Border) and never on the window itself.
---------------------------------------------------------------------------
local function dress(holder, around)
	for _, r in ipairs({ holder:GetRegions() }) do fade(r) end
	local bg = A.Panel(holder, 0.98, -8)
	bg:SetAllPoints(around)
	return A.Wrap(holder, around, 16)
end

local function sameSize(fs, font)
	if not fs then return end
	local _, size, flags = fs:GetFont()
	if size then fs:SetFont(font, size, flags or "") end
end

A.RegisterSkin("Blizzard_StaticPopup_Game", function()
	for i = 1, 4 do
		local d = _G["StaticPopup" .. i]
		if d and d.BG then
			fade(d.NineSlice); fade(d.Border); fade(d.Bg)
			dress(d.BG, d)
			sameSize(d.Text, A.FONT_BODY)
			sameSize(d.ConfirmText, A.FONT_BODY)
			for _, b in ipairs(d.ButtonContainer and d.ButtonContainer.Buttons or {}) do skinButton(b) end
			if d.ExtraButton then skinButton(d.ExtraButton) end
			if d.CloseButton then skinButton(d.CloseButton, "X") end
			local e = d.EditBox
			if e then
				fade(e.NineSlice)
				local slot = e:CreateTexture(nil, "BACKGROUND", nil, -7)
				slot:SetAllPoints()
				slot:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
				A.Frame(e, 8, true):SetAllPoints()
			end
		end
	end
end, "Confirmations, invites, Release Spirit and the like.", "Popups")

A.RegisterSkin("Blizzard_GameMenu", function()
	local m = GameMenuFrame
	if not (m and m.Border and m.Layout) then return end
	A.Crest(dress(m.Border, m), 110)
	local strip = CreateFrame("Frame", nil, m.Border)
	strip:SetPoint("TOPLEFT", m)
	strip:SetPoint("TOPRIGHT", m)
	strip:SetHeight(28)
	A.Parchment(strip, "BOTTOM")
	local h = m.Header
	if h then
		for _, r in ipairs({ h:GetRegions() }) do
			if r:IsObjectType("Texture") then fade(r) end
		end
		h:SetFrameLevel(strip:GetFrameLevel() + 2)
		if h.Text then
			h.Text:SetFont(A.FONT_TITLE, A.FS(16), "")
			A.Ink(h.Text)
			h.Text:ClearAllPoints()
			h.Text:SetPoint("CENTER", strip)
		end
	end
	-- the buttons come from a pool, taken as the menu opens
	local function buttons()
		if m.buttonPool then
			for b in m.buttonPool:EnumerateActive() do skinButton(b, nil, 3) end
		end
		if A.menuButton then skinButton(A.menuButton, nil, 3) end
	end
	hooksecurefunc(m, "Layout", buttons)
	buttons()
end, "The game menu on Escape.", "Esc menu")

---------------------------------------------------------------------------
-- Blizzard's quest and NPC windows: quest + gossip, vendor, mail, trainer.
-- Painted only, like the popups. Blizzard's own typefaces stay for what people
-- read there (quest text, letters); only the color changes, dark ink to light,
-- as the parchment behind it goes.
---------------------------------------------------------------------------
-- Art Blizzard keeps recoloring: transparent, and again after each recolor.
local function gone(r)
	if not r or r.oxGone then return end
	r.oxGone = true
	r:SetAlpha(0)
	if r.SetVertexColor then hooksecurefunc(r, "SetVertexColor", fade) end
end

-- every texture of a frame's own, but for the ones listed
local function fadeArt(f, ...)
	if not f then return end
	local keep = {}
	for i = 1, select("#", ...) do
		local r = select(i, ...)
		if r then keep[r] = true end
	end
	for _, r in ipairs({ f:GetRegions() }) do
		if r:IsObjectType("Texture") and not keep[r] then r:SetAlpha(0) end
	end
end

-- The drawings: size of the whole image, the part shown (left, right, top, bottom),
-- opacity, distance from the corner.
local ART = {
	quest   = { 352, 0.03, 0.95, 0.05, 0.97, 0.24, 1, 1 },
	vendor  = { 360, 0.04, 0.94, 0.1, 0.89, 0.24, 1, 1 },
	mail    = { 345, 0.06, 0.87, 0.1, 0.9, 0.24, 24, 36 },
	trainer = { 360, 0.03, 0.93, 0.08, 0.9, 0.24, 1, 1 },
}

-- A dark area for the content, over `around`, drawn on f itself so it stays
-- below everything in the window.
-- art: a line drawing (Media/art-<name>.tga, white, tinted here) set large and faint
-- in the bottom right corner.
local function well(f, around, art)
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
	bg:SetAllPoints(around)
	bg:SetColorTexture(0, 0, 0, 0.28)
	A.Frame(f, 10, true):SetAllPoints(around)
	if art and A.db.modules.windowart ~= false then
		local t = f:CreateTexture(nil, "BACKGROUND", nil, -5)
		t:SetTexture(A.MEDIA .. "art-" .. art)
		local size, l, r, top, bottom, alpha, x, y = unpack(ART[art])
		t:SetTexCoord(l, r, top, bottom)
		t:SetSize(size * (r - l), size * (bottom - top))
		t:SetPoint("BOTTOMRIGHT", around, "BOTTOMRIGHT", -x, y)
		t:SetVertexColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		t:SetAlpha(alpha)
	end
end

-- area: where the content is, for windows whose Inset doesn't cover all of it
local function npcWindow(f, art, area)
	skinWindow(f, 24)
	-- the title made room for the portrait, which is gone
	if f.TitleContainer then f.TitleContainer:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -1) end
	area = area or f.Inset
	if area then well(f, area, art) end
end

local function buttons(...)
	for i = 1, select("#", ...) do
		local b = select(i, ...)
		if b then skinButton(b) end
	end
end

local function pageButton(b, text)
	if not b then return end
	for _, r in ipairs({ b:GetRegions() }) do r:SetAlpha(0) end   -- the "Prev" / "Next" beside it too: the arrow says it
	skinButton(b, text, 5)
end

-- Bottom tabs. Blizzard overlaps them, which only works with its slanted art.
local function bottomTabs(t1, t2)
	hookTabs()
	for _, t in ipairs({ t1, t2 }) do skinTab(t) end
	if t1 and t2 then
		t2:ClearAllPoints()
		t2:SetPoint("LEFT", t1, "RIGHT", 2, 0)
	end
end

local function skinDropdown(d)
	if not d or d.oxSkin then return end
	d.oxSkin = true
	gone(d.Background)
	local bg = d:CreateTexture(nil, "BACKGROUND", nil, -7)
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	A.Frame(d, 8, true):SetAllPoints()
end

local function slotBehind(f, icon)
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	bg:SetAllPoints(icon)
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
end

local KEEP = { keepNormal = true }

-- An icon with a name beside it (rewards, required items): the name on a dark
-- plate, so it reads on parchment too (the quest log's own popup shares these).
local function skinReward(b)
	if not b or b.oxSkin or not b.Icon then return end
	gone(b.NameFrame)
	skinItem(b, KEEP)
	local plate = b:CreateTexture(nil, "BACKGROUND", nil, -7)
	plate:SetPoint("TOPLEFT", b.Icon, "TOPRIGHT", 2, 0)
	plate:SetPoint("BOTTOMLEFT", b.Icon, "BOTTOMRIGHT", 2, 0)
	plate:SetWidth(104)
	plate:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 0.85)
end

local function tint(fs, c) if fs then fs:SetTextColor(c[1], c[2], c[3]) end end

-- Quest titles in lists carry a black color code in the text: a fixed color wins over it.
local function tintRow(fs)
	if not fs then return end
	if fs.SetFixedColor then fs:SetFixedColor(true) end
	tint(fs, A.C.text)
end

-- the dark texts under a frame, light; colored and white ones stay
local function inkToLight(f)
	if not f then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if r:IsObjectType("FontString") then
			local cr, cg, cb = r:GetTextColor()
			if cr and math.max(cr, cg, cb) < 0.35 then tint(r, A.C.text) end
		end
	end
	for _, c in ipairs({ f:GetChildren() }) do inkToLight(c) end
end

local function skinGossip()
	local f = GossipFrame
	if not f then return end
	npcWindow(f, "quest")
	local p = f.GreetingPanel
	fadeArt(p)
	buttons(p.GoodbyeButton)
	skinScrollBar(p.ScrollBar)
	-- rows announce their text as they are filled; the theme colors them after
	local rows = {}
	local function row(fs) if fs then rows[fs] = true; tintRow(fs) end end
	if f.RegisterFontString then hooksecurefunc(f, "RegisterFontString", function(_, fs) row(fs) end) end
	if f.UpdateTheme then
		hooksecurefunc(f, "UpdateTheme", function()
			fade(f.Background)
			for fs in pairs(rows) do tintRow(fs) end
		end)
	end
end

local function skinQuest()
	local f = QuestFrame
	if not f then return end
	npcWindow(f, "quest")
	for _, p in ipairs({ QuestFrameRewardPanel, QuestFrameProgressPanel, QuestFrameDetailPanel, QuestFrameGreetingPanel }) do
		fadeArt(p)
	end
	buttons(QuestFrameCompleteQuestButton, QuestFrameGoodbyeButton, QuestFrameCompleteButton,
		QuestFrameDeclineButton, QuestFrameAcceptButton, QuestFrameGreetingGoodbyeButton)
	for _, s in ipairs({ QuestRewardScrollFrame, QuestProgressScrollFrame, QuestDetailScrollFrame, QuestGreetingScrollFrame }) do
		skinScrollBar(s.ScrollBar)
	end
	for i = 1, 6 do skinReward(_G["QuestProgressItem" .. i]) end

	-- the picked reward: an accent frame in place of the glow
	local hl = QuestInfoItemHighlight
	if hl then
		fadeArt(hl)
		local edge = A.Frame(hl, 8, true)
		edge:SetPoint("TOPLEFT", 6, -5)
		edge:SetSize(151, 43)
		edge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
	end

	-- The quest log shows quests with these same texts, on parchment: light only
	-- inside this window, and back to Blizzard's colors for the others.
	local ours = { [QuestDetailScrollChildFrame] = true, [QuestRewardScrollChildFrame] = true }
	local light
	local R = QuestInfoRewardsFrame
	local function paintRewards(text, title)
		tint(R.Header, title)
		for _, k in ipairs({ "ItemChooseText", "ItemReceiveText", "PlayerTitleText", "QuestSessionBonusReward" }) do tint(R[k], text) end
		tint(R.XPFrame and R.XPFrame.ReceiveText, text)
		if R.spellHeaderPool then
			for h in R.spellHeaderPool:EnumerateActive() do h:SetVertexColor(text[1], text[2], text[3]) end
		end
	end
	local function paint(text, title)
		for _, fs in ipairs({ QuestInfoTitleHeader, QuestInfoDescriptionHeader, QuestInfoObjectivesHeader }) do tint(fs, title) end
		for _, fs in ipairs({ QuestInfoDescriptionText, QuestInfoObjectivesText, QuestInfoGroupSize, QuestInfoRewardText,
			QuestInfoTimerText, QuestInfoSpellObjectiveLearnLabel }) do tint(fs, text) end
		paintRewards(text, title)
	end
	local function skinRewards()
		for _, b in ipairs(R.RewardButtons or {}) do skinReward(b) end
		skinReward(R.HonorFrame)
		skinReward(R.SkillPointFrame)
		if R.reputationRewardPool then
			for b in R.reputationRewardPool:EnumerateActive() do skinReward(b) end
		end
		if R.spellRewardPool then
			for b in R.spellRewardPool:EnumerateActive() do
				if not b.oxSkin then fadeArt(b, b.Icon); skinReward(b) end
			end
		end
	end
	hooksecurefunc("QuestInfo_Display", function(_, parent, _, material, mapView)
		if not mapView then skinRewards() end
		if ours[parent] then
			light = true
			paint(A.C.text, A.C.amber)
			tint(QuestInfoQuestType, A.C.text)
			tint(QuestInfoRequiredMoneyText, A.C.text)
			for _, fs in ipairs(QuestInfoObjectivesFrame.Objectives or {}) do tint(fs, A.C.text) end
		elseif light then
			light = false
			local dark = QuestTextContrast and QuestTextContrast.UseLightText()
			paint(GetMaterialTextColors(dark and "Stone" or material))
		end
	end)
	-- items that load late refresh the rewards alone
	hooksecurefunc("QuestInfo_ShowRewards", function()
		if QuestInfoFrame.rewardsFrame ~= R then return end
		skinRewards()
		if ours[R:GetParent()] then paintRewards(A.C.text, A.C.amber) end
	end)

	local function progress()
		tint(QuestProgressTitleText, A.C.amber)
		tint(QuestProgressRequiredItemsText, A.C.amber)
		tint(QuestProgressText, A.C.text)
		tint(QuestProgressRequiredMoneyText, A.C.text)
	end
	QuestFrameProgressPanel:HookScript("OnShow", progress)
	hooksecurefunc("QuestFrameProgressItems_Update", progress)

	local function greeting()
		tint(GreetingText, A.C.text)
		tint(CurrentQuestsText, A.C.amber)
		tint(AvailableQuestsText, A.C.amber)
		local pool = QuestFrameGreetingPanel.titleButtonPool
		if pool then
			for b in pool:EnumerateActive() do tintRow(b:GetFontString()) end
		end
	end
	QuestFrameGreetingPanel:HookScript("OnShow", greeting)
	hooksecurefunc("QuestFrameGreetingPanel_OnShow", greeting)   -- also called as the quest log changes
end

A.RegisterSkin("Quest", function()
	skinQuest()
	skinGossip()
end, "Accepting and handing in quests, and talking to NPCs.", "Quest and gossip", "Blizzard_UIPanels_Game")

A.RegisterSkin("Merchant", function()
	local f = MerchantFrame
	if not f then return end
	npcWindow(f, "vendor")
	for _, x in ipairs({ MerchantMoneyInset, MerchantMoneyBg, MerchantExtraCurrencyInset, MerchantExtraCurrencyBg }) do fade(x) end
	local function item(m)
		local b = m and m.ItemButton
		if not b then return end
		gone(m.SlotTexture)
		gone(_G[m:GetName() .. "NameFrame"])
		slotBehind(b, b)   -- on the button: empty places hide it, and the slot with it
		skinItem(b, KEEP)
	end
	for i = 1, 12 do item(_G["MerchantItem" .. i]) end
	item(MerchantBuyBackItem)
	for _, b in ipairs({ MerchantSellAllJunkButton, MerchantRepairAllButton, MerchantRepairItemButton, MerchantGuildBankRepairButton }) do
		fadeArt(b, b.Icon, b:GetPushedTexture(), b:GetHighlightTexture())
		A.Frame(b, 8, true):SetAllPoints()
	end
	pageButton(MerchantPrevPageButton, "<")
	pageButton(MerchantNextPageButton, ">")
	bottomTabs(MerchantFrameTab1, MerchantFrameTab2)
	skinDropdown(f.FilterDropdown)
end, "Buying, buyback and repairs.", "Vendor", "Blizzard_UIPanels_Game")

A.RegisterSkin("Blizzard_MailFrame", function()
	local f = MailFrame
	if not f then return end
	npcWindow(f, "mail")
	bottomTabs(MailFrameTab1, MailFrameTab2)

	-- inbox
	fadeArt(InboxFrame)
	for i = 1, 7 do
		local m, b = _G["MailItem" .. i], _G["MailItem" .. i .. "Button"]
		if m and b then
			fadeArt(m)
			local line = b:CreateTexture(nil, "BACKGROUND", nil, 1)   -- the button's: empty rows have none
			line:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", 2, -1)
			line:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -2, -1)
			line:SetHeight(1)
			line:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.4)
			gone(_G["MailItem" .. i .. "ButtonSlot"])
			slotBehind(b, b)
			skinItem(b, KEEP)
		end
	end
	pageButton(InboxFrame.PrevPageButton, "<")
	pageButton(InboxFrame.NextPageButton, ">")
	buttons(OpenAllMail)

	-- writing
	fadeArt(SendMailFrame, SendMailErrorCoin)
	fade(SendStationeryBackgroundLeft); fade(SendStationeryBackgroundRight)
	fade(SendMailMoneyInset); fade(SendMailMoneyBg)
	local under = SendMailFrame:CreateTexture(nil, "BACKGROUND", nil, 1)   -- between message and attachments
	under:SetPoint("TOPLEFT", SendMailScrollFrame, "BOTTOMLEFT", 0, -4)
	under:SetPoint("TOPRIGHT", SendMailScrollFrame, "BOTTOMRIGHT", 0, -4)
	under:SetHeight(1)
	under:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.6)
	for _, k in ipairs({ "Gold", "Silver", "Copper" }) do
		local e = _G["SendMailMoney" .. k]
		if e then
			fadeArt(e, e.texture)   -- the coin stays
			skinEdit(e, true)
			e.oxEdge:SetFrameLevel(e:GetFrameLevel() + 1)
		end
	end
	skinScrollBar(SendMailScrollFrame.ScrollBar)
	tint(SendMailBodyEditBox, A.C.text)
	for _, e in ipairs({ SendMailNameEditBox, SendMailSubjectEditBox }) do
		for _, k in ipairs({ "Left", "Middle", "Right" }) do fade(_G[e:GetName() .. k]) end
		-- names and items come in any alphabet: Blizzard's font stays
		skinEdit(e, true, e == SendMailNameEditBox and 3 or 1)
		e.oxEdge:SetFrameLevel(e:GetFrameLevel() + 1)
	end
	for _, b in ipairs(SendMailFrame.SendMailAttachments or {}) do
		-- the button's normal texture is the attached item itself: only the slot goes
		for _, r in ipairs({ b:GetRegions() }) do
			if r:IsObjectType("Texture") and r:GetDrawLayer() == "BACKGROUND" and r ~= b:GetNormalTexture() then fade(r) end
		end
		slotBehind(b, b)
		qualityEdge(b, b)
	end
	buttons(SendMailCancelButton, SendMailMailButton)

	-- reading
	local o = OpenMailFrame
	if o then
		npcWindow(o, "mail")
		fade(OpenStationeryBackgroundLeft); fade(OpenStationeryBackgroundRight)
		skinScrollBar(OpenMailScrollFrame.ScrollBar)
		-- letters and invoices: dark ink on paper no longer there
		inkToLight(OpenMailInvoiceFrame)
		inkToLight(ConsortiumMailFrame)
		for _, tag in ipairs({ "P", "H1", "H2", "H3" }) do
			pcall(OpenMailBodyText.SetTextColor, OpenMailBodyText, tag, A.C.text[1], A.C.text[2], A.C.text[3])
		end
		skinItem(OpenMailLetterButton, KEEP)
		skinItem(OpenMailMoneyButton, KEEP)
		for i = 1, 16 do
			local b = _G["OpenMailAttachmentButton" .. i]
			if b then skinItem(b, KEEP) end
		end
		buttons(OpenMailReportSpamButton, OpenMailCancelButton, OpenMailDeleteButton, OpenMailReplyButton)
	end
end, "Inbox, writing and reading.", "Mail")

A.RegisterSkin("Blizzard_TrainerUI", function()
	local f = ClassTrainerFrame
	if not f then return end
	-- with a profession's next rank on top, Blizzard shrinks the Inset to that one row
	local area = CreateFrame("Frame", nil, f)
	area:SetPoint("TOPLEFT", 4, -60)
	area:SetPoint("BOTTOMRIGHT", -6, 26)
	npcWindow(f, "trainer", area)
	fade(f.bottomInset)
	skinScrollBar(f.ScrollBar)
	skinDropdown(f.FilterDropdown)
	buttons(ClassTrainerTrainButton)
	local bar = ClassTrainerStatusBar
	if bar then
		for _, k in ipairs({ "Left", "Middle", "Right" }) do fade(_G["ClassTrainerStatusBar" .. k]) end
		bar:SetStatusBarColor(A.C.steel[1], A.C.steel[2], A.C.steel[3], 1)
		if ClassTrainerStatusBarBackground then
			ClassTrainerStatusBarBackground:SetVertexColor(1, 1, 1, 1)
			ClassTrainerStatusBarBackground:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
		end
		A.Frame(bar, 8, true):SetAllPoints()
	end
	local function flat(t, alpha)
		if not t then return end
		t:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], alpha)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", 1, -1)
		t:SetPoint("BOTTOMRIGHT", -1, 1)
	end
	-- rows are made as the list fills
	local function row(b)
		if not b or b.oxSkin then return end
		b.oxSkin = true
		fade(b:GetNormalTexture())
		flat(b:GetHighlightTexture(), 0.12)
		flat(b.selectedTex, 0.25)
		local bg = b:CreateTexture(nil, "BACKGROUND", nil, -7)
		bg:SetPoint("TOPLEFT", 1, -1)
		bg:SetPoint("BOTTOMRIGHT", -1, 1)
		bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 0.45)   -- the drawing shows through
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		A.Frame(b, 8, true):SetAllPoints(b.icon)
	end
	hooksecurefunc("ClassTrainerFrame_InitServiceButton", row)
	hooksecurefunc("ClassTrainerFrame_InitCategoryButton", function(b)
		if b.oxSkin then return end
		b.oxSkin = true
		fade(b.LeftPiece); fade(b.CenterPiece); fade(b.RightPiece)
		local bg = b:CreateTexture(nil, "BACKGROUND", nil, -7)
		bg:SetPoint("TOPLEFT", 1, 0)
		bg:SetPoint("BOTTOMRIGHT", -1, 4)
		bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	end)
end, "Class, profession and pet trainers.", "Trainer")

-- the drawings have a switch of their own on the Modules page; well() draws them
A.Module("windowart", function() end)

---------------------------------------------------------------------------
A.Module("skins", function()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	local done = {}
	local function try(name)
		if done[name] or not skins[name] then return end
		if A.db.skinsOff and A.db.skinsOff[name] then return end
		if not loaded(owners[name]) then return end
		done[name] = true
		local ok, err = pcall(skins[name])
		if not ok then
			A.LogError("skin " .. name, err)
			A.Print("skin for " .. name .. " failed: " .. tostring(err) .. " (/ox, Bug grabber)")
		end
	end
	for name in pairs(skins) do try(name) end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("ADDON_LOADED")
	ev:SetScript("OnEvent", function(_, _, addon)
		for name, owner in pairs(owners) do
			if owner == addon then try(name) end
		end
	end)
end)
