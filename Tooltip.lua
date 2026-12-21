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

-- tooltip size, applied right away
local function applyScale(v)
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "EmbeddedItemTooltip" }) do
		local tt = _G[name]
		if tt and tt.SetScale then pcall(tt.SetScale, tt, (v or A.Tune("tt.scale")) / 100) end
	end
end

A.Tunable("Tooltips", "tt.scale", "Size", 100, 70, 150, 5, { fmt = A.PCT, live = applyScale })
A.Tunable("Tooltips", "tt.hpH", "Health bar height", 8, 2, 16, 1, { fmt = A.PX,
	live = function(v) if GameTooltipStatusBar then GameTooltipStatusBar:SetHeight(v) end end })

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

	-- Health bar under unit tooltips: amber instead of green (crimson liquid with blood health bars).
	if GameTooltipStatusBar then
		GameTooltipStatusBar:SetStatusBarTexture(A.db.bloodHealth ~= false and A.BLOOD or A.BAR)
		local col = A.db.bloodHealth ~= false and { 0.62, 0.08, 0.06 } or A.C.amber
		hooksecurefunc(GameTooltipStatusBar, "SetStatusBarColor", function(bar, r, g, b)
			if r == col[1] and g == col[2] and b == col[3] then return end
			bar:SetStatusBarColor(col[1], col[2], col[3])
		end)
		GameTooltipStatusBar:SetStatusBarColor(col[1], col[2], col[3])
	end
end)
