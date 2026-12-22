-- OxUI Tooltips: warm umber fill inside the OxUI gem frame. Blizzard restyles a tooltip each
-- time it is set up, so the colors are put back after every restyle.

local _, A = ...

local TOOLTIPS = {
	"GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
	"ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "EmbeddedItemTooltip",
	"WorldMapTooltip", "QuestScrollFrame.StoryTooltip", "FriendsTooltip",
}

local function paint(tt)
	local ns = tt and tt.NineSlice
	if not ns then return end
	local u = A.C.umber
	if ns.SetCenterColor then ns:SetCenterColor(u[1] * 0.8, u[2] * 0.8, u[3] * 0.8, 0.96) end
	-- Blizzard's thin edge gives way to the OxUI gem frame
	if ns.SetBorderColor then ns:SetBorderColor(0, 0, 0, 0) end
	if not tt.oxFrame then
		local fr = A.Frame(tt, 14)
		fr:SetPoint("TOPLEFT", -2, 2)
		fr:SetPoint("BOTTOMRIGHT", 2, -2)
		tt.oxFrame = fr
	end
end

local function resolve(path)
	local obj = _G
	for key in path:gmatch("[^%.]+") do
		obj = obj and obj[key]
	end
	return obj
end

local hooked = {}
local function hook(tt)
	if not tt or hooked[tt] then return end
	hooked[tt] = true
	tt:HookScript("OnShow", paint)
	paint(tt)
end

-- health bar under unit tooltips: amber, or crimson liquid with blood health bars
local function barLook()
	if A.db.bloodHealth ~= false then return A.BLOOD, { 0.62, 0.08, 0.06 } end
	return A.BAR, A.C.amber
end

---------------------------------------------------------------------------
-- Preview: a made-up item and unit tooltip beside the settings window. Own
-- tooltip frames, so the real one stays free for the mouse.
---------------------------------------------------------------------------
local WHITE, GREEN, GOLD = { 1, 1, 1 }, { 0.12, 1, 0 }, { 1, 0.82, 0 }
local SAMPLES = {
	{ { "Oxhide Girdle", { 0, 0.44, 0.87 } }, { "Binds when picked up", WHITE }, { "Waist", WHITE, "Leather" },
	  { "74 Armor", WHITE }, { "+9 Agility", WHITE }, { "+4 Stamina", WHITE }, { "Requires Level 18", WHITE },
	  { "Equip: +12 Attack Power.", GREEN }, { "\"Smells faintly of ox.\"", GOLD } },
	{ { "Garen Largo", GREEN }, { "Paladin Trainer", WHITE }, { "Level 30 Undead", WHITE }, health = 0.7 },
}
local preview = A.SidePreview(function(board)
	board.tips = {}
	for i, d in ipairs(SAMPLES) do
		local tt = CreateFrame("GameTooltip", "OxUIPreviewTooltip" .. i, board, "GameTooltipTemplate")
		hook(tt)
		-- some clients' template brings its own bar
		local own = _G["OxUIPreviewTooltip" .. i .. "StatusBar"]
		if own then own:SetAlpha(0) end
		if d.health then
			local bar = CreateFrame("StatusBar", nil, tt)
			bar:SetPoint("TOPLEFT", tt, "BOTTOMLEFT", 2, -1)
			bar:SetPoint("TOPRIGHT", tt, "BOTTOMRIGHT", -2, -1)
			bar:SetMinMaxValues(0, 1)
			bar:SetValue(d.health)
			tt.oxBar = bar
		end
		board.tips[i] = tt
	end
end, function(board)
	local k = A.Tune("tt.scale") / 100 * UIParent:GetEffectiveScale() / board:GetEffectiveScale()
	for i, d in ipairs(SAMPLES) do
		local tt = board.tips[i]
		tt:SetOwner(board, "ANCHOR_NONE")
		tt:SetScale(k)
		tt:ClearAllPoints()
		tt:SetPoint(i == 1 and "BOTTOMLEFT" or "TOPLEFT", board, "LEFT", 0, i == 1 and 10 or -10)
		for _, l in ipairs(d) do
			local c = l[2]
			if l[3] then tt:AddDoubleLine(l[1], l[3], c[1], c[2], c[3], c[1], c[2], c[3])
			else tt:AddLine(l[1], c[1], c[2], c[3]) end
		end
		if tt.oxBar then
			local file, c = barLook()
			tt.oxBar:SetStatusBarTexture(file)
			tt.oxBar:SetStatusBarColor(c[1], c[2], c[3])
			tt.oxBar:SetHeight(A.Tune("tt.hpH"))
		end
		tt:Show()
	end
end)
A.PreviewTooltips = preview.toggle

-- tooltip size, applied right away
local function applyScale(v)
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "EmbeddedItemTooltip" }) do
		local tt = _G[name]
		if tt and tt.SetScale then pcall(tt.SetScale, tt, (v or A.Tune("tt.scale")) / 100) end
	end
	preview.refresh()
end

A.Tunable("Tooltips", "tt.scale", "Size", 100, 70, 150, 5, { fmt = A.PCT, live = applyScale })
A.Tunable("Tooltips", "tt.hpH", "Health bar height", 8, 2, 16, 1, { fmt = A.PX,
	live = function(v) if GameTooltipStatusBar then GameTooltipStatusBar:SetHeight(v) end; preview.refresh() end })

A.Module("tooltip", function()
	for _, name in ipairs(TOOLTIPS) do hook(resolve(name)) end
	applyScale()
	if GameTooltipStatusBar and A.Tune("tt.hpH") ~= 8 then GameTooltipStatusBar:SetHeight(A.Tune("tt.hpH")) end

	if SharedTooltip_SetBackdropStyle then
		hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tt) paint(tt) end)
	end
	if GameTooltip_SetBackdropStyle then
		hooksecurefunc("GameTooltip_SetBackdropStyle", function(tt) paint(tt) end)
	end

	if GameTooltipStatusBar then
		local file, col = barLook()
		GameTooltipStatusBar:SetStatusBarTexture(file)
		hooksecurefunc(GameTooltipStatusBar, "SetStatusBarColor", function(bar, r, g, b)
			if r == col[1] and g == col[2] and b == col[3] then return end
			bar:SetStatusBarColor(col[1], col[2], col[3])
		end)
		GameTooltipStatusBar:SetStatusBarColor(col[1], col[2], col[3])
	end
end)
