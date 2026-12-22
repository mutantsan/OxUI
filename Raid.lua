-- OxUI Raid: Blizzard's raid frames, restyled in place. Blizzard keeps doing
-- everything (secure clicks, sorting, groups, heal prediction, aggro, dispel
-- highlights, range); OxUI swaps the looks: bar textures, a thin frame instead
-- of the grey borders, the trough color behind the bars, fonts, and the style's
-- colors where Blizzard uses its defaults (class colors stay class colors).
-- Party frames are OxUI's own and are not touched here.

local _, A = ...

local function fade(r) if r and r.SetAlpha then r:SetAlpha(0) end end

local function isRaidFrame(frame)
	-- nameplates come through here too, and some of those are off limits
	if not frame or (frame.IsForbidden and frame:IsForbidden()) then return false end
	local name = frame.GetName and frame:GetName()
	return name and name:find("^CompactRaid") ~= nil
end

local function font(fs, size, flags)
	if not fs or not fs.GetFont then return end
	local _, s = fs:GetFont()
	fs:SetFont(A.FONT_BODY, A.FS(size or s or 10), flags or "OUTLINE")
end

local function skin(frame)
	if not isRaidFrame(frame) or frame.oxSkin then return end
	if frame.IsForbidden and frame:IsForbidden() then return end
	frame.oxSkin = true

	-- Blizzard's grey borders and dividers off
	for _, k in ipairs({ "horizTopBorder", "horizBottomBorder", "vertLeftBorder", "vertRightBorder", "horizDivider" }) do
		fade(frame[k])
	end
	-- trough behind the bars
	local bg = frame.background
	if bg then
		bg:SetTexture(A.WHITE)
		bg:SetVertexColor(A.C.trough[1], A.C.trough[2], A.C.trough[3], 1)
	end

	local hp, pw = frame.healthBar, frame.powerBar
	if hp then
		hp:SetStatusBarTexture(A.db.bloodHealth ~= false and A.BLOOD or A.BAR)
		-- a hair of space so the frame line doesn't sit on the fill
		if hp.background then hp.background:SetTexture(A.WHITE); hp.background:SetVertexColor(A.C.trough[1], A.C.trough[2], A.C.trough[3], 1) end
	end
	if pw then
		pw:SetStatusBarTexture(A.BAR)
		if pw.background then pw.background:SetTexture(A.WHITE); pw.background:SetVertexColor(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1) end
	end

	font(frame.name, 10, "OUTLINE")
	font(frame.statusText, 9, "OUTLINE")

	-- thin frame on top of the bars (Blizzard's selection / aggro glow stay outside it)
	local edge = A.Frame(frame, 8, true)
	edge:SetAllPoints()
	edge:SetFrameLevel(((hp and hp:GetFrameLevel()) or frame:GetFrameLevel()) + 3)
	frame.oxEdge = edge
end

-- Health: class colors stay; Blizzard's plain green becomes the style's color
-- (crimson with blood bars).
local function healthColor(frame)
	if not frame.oxSkin or not frame.healthBar then return end
	local ok, r, g, b = pcall(frame.healthBar.GetStatusBarColor, frame.healthBar)
	if not ok then return end
	local okG, plainGreen = pcall(function() return r < 0.05 and g > 0.95 and b < 0.05 end)
	if okG and plainGreen then
		local c = A.db.bloodHealth ~= false and A.C.blood or A.C.health
		frame.healthBar:SetStatusBarColor(c[1], c[2], c[3])
	elseif okG and A.Style() == "bw" then
		-- Black'n'White: class (and any other) colors become their brightness in grey
		local okL, l = pcall(function() return 0.3 * r + 0.59 * g + 0.11 * b end)
		if okL then frame.healthBar:SetStatusBarColor(l, l, l) end
	end
end

-- Power: the style's mana / rage / energy / focus.
local POWER = { MANA = A.C.mana, RAGE = A.C.rage, ENERGY = A.C.energy, FOCUS = A.C.focus }
local function powerColor(frame)
	if not frame.oxSkin or not frame.powerBar or not frame.unit then return end
	local ok, _, token = pcall(UnitPowerType, frame.unit)
	local okP, c = pcall(function() return ok and POWER[token] end)
	if okP and c then frame.powerBar:SetStatusBarColor(c[1], c[2], c[3]) end
end

-- Group titles ("Group 1") in the body font.
local function groupTitles()
	for i = 1, 8 do
		local t = _G["CompactRaidGroup" .. i .. "Title"]
		if t and not t.oxSkin then
			t.oxSkin = true
			font(t.GetFontString and t:GetFontString() or t, 10, "")
		end
	end
end

A.Module("raidframes", function()
	if DefaultCompactUnitFrameSetup then hooksecurefunc("DefaultCompactUnitFrameSetup", skin) end
	if CompactUnitFrame_SetUpFrame then hooksecurefunc("CompactUnitFrame_SetUpFrame", function(f) skin(f) end) end
	if CompactUnitFrame_UpdateAll then
		hooksecurefunc("CompactUnitFrame_UpdateAll", function(f)
			skin(f)
			healthColor(f)
			powerColor(f)
		end)
	end
	if CompactUnitFrame_UpdateHealthColor then hooksecurefunc("CompactUnitFrame_UpdateHealthColor", healthColor) end
	if CompactUnitFrame_UpdatePowerColor then hooksecurefunc("CompactUnitFrame_UpdatePowerColor", powerColor) end
	if CompactRaidGroup_InitializeForGroup then hooksecurefunc("CompactRaidGroup_InitializeForGroup", groupTitles) end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("GROUP_ROSTER_UPDATE")
	ev:SetScript("OnEvent", function() C_Timer.After(0.5, groupTitles) end)
end)
