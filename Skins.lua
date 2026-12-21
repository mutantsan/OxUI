-- OxUI Skins: other addons' windows in the OxUI look. Each skin waits for its
-- addon to load, then restyles the window once it exists: Blizzard template art
-- (frame, insets, buttons, input boxes, checkboxes, scroll bars) faded out and
-- OxUI's panel, frames, title strip and fonts put in its place. Nothing in the
-- other addon changes; with this part off it looks as it always did.

local _, A = ...

local skins = {}
-- A.RegisterSkin("AddonName", function() ... end): runs once the addon is loaded.
function A.RegisterSkin(addon, fn) skins[addon] = fn end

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
	btnFont:SetFont(A.FONT_BODY, 11, "")
	local ink = A.Flat() and A.C.text or A.C.ink
	btnFont:SetTextColor(ink[1], ink[2], ink[3])
	btnFontHi = CreateFont("OxUISkinButtonFontHi")
	btnFontHi:SetFont(A.FONT_BODY, 11, "")
	btnFontHi:SetTextColor(ink[1], ink[2], ink[3])
	btnFontOff = CreateFont("OxUISkinButtonFontOff")
	btnFontOff:SetFont(A.FONT_BODY, 11, "")
	btnFontOff:SetTextColor(ink[1], ink[2], ink[3], 0.4)
end

-- UIPanelButtonTemplate (and the close button): aged-paper face, thin edge.
local function skinButton(b, text)
	if b.oxSkin then return end
	b.oxSkin = true
	for _, k in ipairs({ "Left", "Middle", "Right" }) do fade(b[k]) end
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
	bg:SetPoint("TOPLEFT", 2, -2)
	bg:SetPoint("BOTTOMRIGHT", -2, 2)
	bg:SetTexture(A.PARCHMENT)
	local edge = A.Frame(b, 8, true)
	edge:SetAllPoints()
	edge:SetFrameLevel(b:GetFrameLevel() + 1)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", 3, -3)
	hl:SetPoint("BOTTOMRIGHT", -3, 3)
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
local function skinEdit(e)
	if e.oxSkin then return end
	e.oxSkin = true
	for _, k in ipairs({ "Left", "Middle", "Right" }) do fade(e[k]) end
	local bg = e:CreateTexture(nil, "BACKGROUND", nil, -7)
	bg:SetPoint("TOPLEFT", -5, 0)
	bg:SetPoint("BOTTOMRIGHT", 0, 0)
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	local edge = A.Frame(e, 8, true)
	edge:SetPoint("TOPLEFT", bg, "TOPLEFT")
	edge:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT")
	edge:SetFrameLevel(math.max(0, e:GetFrameLevel() - 1))
	e.oxEdge = edge
	local _, size = e:GetFont()
	e:SetFont(A.FONT_BODY, size or 12, "")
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
		bg:SetTexture(A.FELT)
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
			if size then r:SetFont(A.FONT_BODY, size, flags or "") end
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
		title:SetFont(A.FONT_TITLE, 16, "")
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
end)

---------------------------------------------------------------------------
A.Module("skins", function()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	local done = {}
	local function try(name)
		if done[name] or not skins[name] then return end
		if not loaded(name) then return end
		done[name] = true
		local ok, err = pcall(skins[name])
		if not ok then A.Print("skin for " .. name .. " failed: " .. tostring(err)) end
	end
	for name in pairs(skins) do try(name) end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("ADDON_LOADED")
	ev:SetScript("OnEvent", function(_, _, name) try(name) end)
end)
