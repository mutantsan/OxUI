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
	A.SetNameFont(fs, A.FONT_BODY, A.FS(size or s or 10), flags or "OUTLINE")
end

-- Health bar style (db.raidBar): "auto" follows the unit frames' blood setting,
-- "blood", "bar" (smooth) and "flat" are the same in every OxUI style.
local function blood()
	local s = A.db.raidBar or "auto"
	if s == "auto" then return A.db.bloodHealth ~= false end
	return s == "blood"
end
local function healthTexture()
	local s = A.db.raidBar or "auto"
	if s == "blood" then return A.MEDIA .. "blood" end
	if s == "bar" then return A.MEDIA .. "bar" end
	if s == "flat" then return A.WHITE end
	return blood() and A.BLOOD or A.BAR
end
local function plainColor() return blood() and A.C.blood or A.C.health end

-- Textures, colors behind the bars and fonts. Again after every setup by
-- Blizzard (it puts its own back) and when a setting changes.
local function dress(frame)
	local bg = frame.background
	if bg then
		bg:SetTexture(A.WHITE)
		bg:SetVertexColor(A.C.trough[1], A.C.trough[2], A.C.trough[3], 1)
	end
	local hp, pw = frame.healthBar, frame.powerBar
	if hp then
		hp:SetStatusBarTexture(healthTexture())
		if hp.background then hp.background:SetTexture(A.WHITE); hp.background:SetVertexColor(A.C.trough[1], A.C.trough[2], A.C.trough[3], 1) end
	end
	if pw then
		pw:SetStatusBarTexture(A.BAR)
		if pw.background then pw.background:SetTexture(A.WHITE); pw.background:SetVertexColor(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1) end
	end
	font(frame.name, A.db.raidName or 10, "OUTLINE")
	font(frame.statusText, 9, "OUTLINE")
end

-- thin frame on top of the bars (Blizzard's selection / aggro glow stay outside it)
local function addEdge(frame)
	local edge = A.Frame(frame, 8, true)
	edge:SetAllPoints()
	edge:SetFrameLevel((frame.healthBar or frame):GetFrameLevel() + 3)
	frame.oxEdge = edge
end

local skinned = {}
local function skin(frame)
	if not isRaidFrame(frame) or frame.oxSkin then return end
	frame.oxSkin = true
	skinned[#skinned + 1] = frame
	-- Blizzard's grey borders and dividers off
	for _, k in ipairs({ "horizTopBorder", "horizBottomBorder", "vertLeftBorder", "vertRightBorder", "horizDivider" }) do
		fade(frame[k])
	end
	dress(frame)
	addEdge(frame)
end

-- Blizzard has just set the frame up (again)
local function setup(frame)
	if isRaidFrame(frame) and frame.oxSkin then dress(frame) else skin(frame) end
end

-- Health: class colors stay; Blizzard's plain green becomes the style's color
-- (crimson with blood bars).
local function healthColor(frame)
	if not frame.oxSkin or not frame.healthBar then return end
	local ok, r, g, b = pcall(frame.healthBar.GetStatusBarColor, frame.healthBar)
	if not ok then return end
	local okG, plainGreen = pcall(function() return r < 0.05 and g > 0.95 and b < 0.05 end)
	if okG and plainGreen then
		local c = plainColor()
		frame.healthBar:SetStatusBarColor(c[1], c[2], c[3])
		frame.oxPlain = c   -- to find it again when the bar style changes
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

---------------------------------------------------------------------------
-- Preview: five made-up raid members beside the settings window
---------------------------------------------------------------------------
local SAMPLES = {
	{ "Borin Stonehelm", "WARRIOR", 0.45, "RAGE" },
	{ "Elunara Moonwhisper", "PRIEST", 0.92, "MANA" },
	{ "Zulmara Vex", "MAGE", 1, "MANA" },
	{ "Wren Holloway", "ROGUE", 0.7, "ENERGY" },
	{ "Tamsin Reed", "PALADIN", 0.25, "MANA" },
}
local W, H, POW = 100, 44, 6
local preview = A.SidePreview(function(board)
	board.members = {}
	for i = 1, #SAMPLES do
		local f = CreateFrame("Frame", nil, board)
		f:SetSize(W, H)
		f:SetPoint("LEFT", board, "LEFT", 0, ((#SAMPLES + 1) / 2 - i) * (H + 6))
		f.background = f:CreateTexture(nil, "BACKGROUND")
		f.background:SetAllPoints()
		f.healthBar = CreateFrame("StatusBar", nil, f)
		f.healthBar:SetPoint("TOPLEFT", 1, -1)
		f.healthBar:SetPoint("BOTTOMRIGHT", -1, POW + 1)
		f.powerBar = CreateFrame("StatusBar", nil, f)
		f.powerBar:SetPoint("TOPLEFT", f.healthBar, "BOTTOMLEFT")
		f.powerBar:SetPoint("BOTTOMRIGHT", -1, 1)
		f.name = f.healthBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		f.name:SetPoint("TOPLEFT", 3, -3)
		f.name:SetPoint("TOPRIGHT", -3, -3)
		f.name:SetJustifyH("LEFT")
		f.name:SetWordWrap(false)
		addEdge(f)
		board.members[i] = f
	end
end, function(board)
	local ok, class = pcall(function() return C_CVar.GetCVarBool("raidFramesDisplayClassColor") end)
	for i, d in ipairs(SAMPLES) do
		local f = board.members[i]
		dress(f)
		f.name:SetText(d[1])
		f.healthBar:SetMinMaxValues(0, 1)
		f.healthBar:SetValue(d[3])
		local r, g, b
		if ok and class then r, g, b = A.ClassColor(d[2]) end
		local c = r and { r, g, b } or plainColor()
		f.healthBar:SetStatusBarColor(c[1], c[2], c[3])
		c = POWER[d[4]]
		f.powerBar:SetMinMaxValues(0, 1)
		f.powerBar:SetValue(0.7)
		f.powerBar:SetStatusBarColor(c[1], c[2], c[3])
	end
end)
A.PreviewRaid = preview.toggle

-- a setting changed
function A.RaidRefresh()
	preview.refresh()
	for _, f in ipairs(skinned) do
		dress(f)
		local old = f.oxPlain
		if old then
			-- only bars still in our color; the client may hide the value
			local ok, same = pcall(function()
				local r, g, b = f.healthBar:GetStatusBarColor()
				return math.abs(r - old[1]) + math.abs(g - old[2]) + math.abs(b - old[3]) < 0.02
			end)
			if ok and same then
				local c = plainColor()
				f.healthBar:SetStatusBarColor(c[1], c[2], c[3])
				f.oxPlain = c
			end
		end
	end
end

A.Module("raidframes", function()
	if DefaultCompactUnitFrameSetup then hooksecurefunc("DefaultCompactUnitFrameSetup", setup) end
	if CompactUnitFrame_SetUpFrame then hooksecurefunc("CompactUnitFrame_SetUpFrame", function(f) setup(f) end) end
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
