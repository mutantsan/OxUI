-- OxUI Tooltips: warm umber fill inside the OxUI gem frame. Blizzard restyles a tooltip each
-- time it is set up, so the colors are put back after every restyle.
--   * units: name in class or reaction color, level in its difficulty color,
--     elite / rare / boss mark, dimmer guild, who they target, health in numbers
--   * items: frame in the quality color, icon beside the name, how many you
--     have and the vendor price (unless another addon already adds those)
--   * place: Blizzard's corner or your own spot (Move frames), or at the mouse
-- Unit values can be hidden ("secret") on this client: those are only passed on
-- to the text, never compared, and left out where that isn't possible.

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

-- the frame back in the style's own color, for whatever the tooltip shows next
local function plainEdge(tt)
	if not tt.oxTinted then return end
	tt.oxTinted = nil
	tt.oxFrame:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
end

local hooked = {}
local function hook(tt)
	if not tt or hooked[tt] then return end
	hooked[tt] = true
	tt:HookScript("OnShow", paint)
	-- the friends list's is a plain frame: it has no such script, and hooking it is an error
	if tt:HasScript("OnTooltipCleared") then tt:HookScript("OnTooltipCleared", plainEdge) end
	tt:HookScript("OnHide", plainEdge)
	paint(tt)
end

-- health bar under unit tooltips: amber, or crimson liquid with blood health bars
local function barLook()
	if A.db.bloodHealth ~= false then return A.BLOOD, A.C.blood end
	return A.BAR, A.C.amber
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local DIM, GUILD = { 0.70, 0.70, 0.70 }, { 0.66, 0.60, 0.50 }

local function secret(v) return issecretvalue and issecretvalue(v) end
local function readable(v) return v ~= nil and not secret(v) end
local function flag(fn, ...)
	if not fn then return end
	local ok, v = pcall(fn, ...)
	if ok and readable(v) then return v end
end

local function hex(r, g, b) return format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end

-- the bar colors are deep, to carry white text: as text they need to be bright
local function bright(c)
	local k = 1 / math.max(c[1], c[2], c[3], 0.01)
	local function f(v) v = v * k; return v + (1 - v) * 0.15 end
	return f(c[1]), f(c[2]), f(c[3])
end

local function leftLine(tt, i)
	local name = tt:GetName()
	return name and _G[name .. "TextLeft" .. i]
end

---------------------------------------------------------------------------
-- Units
---------------------------------------------------------------------------
local function classColor(unit)
	if not flag(UnitIsPlayer, unit) then return end
	local ok, _, class = pcall(UnitClass, unit)
	if ok and readable(class) then return A.ClassColor(class) end
end

local function nameColor(unit)
	if flag(UnitIsDeadOrGhost, unit) then return 0.55, 0.55, 0.55 end
	local r, g, b = classColor(unit)
	if r then return r, g, b end
	if flag(UnitIsTapDenied, unit) then return bright(A.C.tapped) end
	local re = flag(UnitReaction, unit, "player")
	if not re then return end
	return bright(re <= 3 and A.C.hostile or re == 4 and A.C.neutral or A.C.friendly)
end

local MARK = {   -- classification -> word, color
	elite     = { "Elite", { 1.00, 0.78, 0.30 } },
	rare      = { "Rare", { 0.72, 0.82, 0.96 } },
	rareelite = { "Rare Elite", { 0.72, 0.82, 0.96 } },
	worldboss = { "Boss", { 1.00, 0.32, 0.24 } },
}
local MARK_WORDS = { "Rare Elite", "Elite", "Rare", "Boss" }

-- "Level 12 Elite Beast" -> the number in its difficulty color, the mark at the end
local function levelText(txt, lvl, cls)
	if lvl and lvl > 0 then
		local c = GetCreatureDifficultyColor and GetCreatureDifficultyColor(lvl)
		if c then txt = txt:gsub("%f[%d]" .. lvl .. "%f[%D]", hex(c.r, c.g, c.b) .. "%0|r", 1) end
	else
		txt = txt:gsub("%?%?", hex(1, 0.2, 0.2) .. "??|r", 1)
	end
	local mark = MARK[cls]
	if mark then
		if txt:find("%f[%a]Boss%f[%A]") then mark = MARK.worldboss end
		for _, w in ipairs(MARK_WORDS) do txt = txt:gsub("%s*%(?%f[%a]" .. w .. "%f[%A]%)?", "") end
		txt = txt .. "  " .. hex(unpack(mark[2])) .. mark[1] .. "|r"
	end
	return txt
end

local TARGETING = "Targeting: "
local YOU = TARGETING .. hex(1, 0.25, 0.18) .. "You|r"

-- "Targeting: X", or nil. May be a secret string: only for SetText.
local function targetText(unit)
	local t = unit .. "target"
	if flag(UnitIsUnit, unit, "player") or not flag(UnitExists, t) then return end
	if flag(UnitIsUnit, t, "player") then return YOU end
	local ok, s = pcall(function()
		local first, last = UnitName(t)
		if flag(UnitIsPlayer, t) and readable(last) and last ~= "" then first = first .. " " .. last end
		local r, g, b = nameColor(t)
		return TARGETING .. (r and hex(r, g, b) or "|cffffffff") .. first .. "|r"
	end)
	if ok then return s end
end

local barText
local function healthText(unit)
	if not barText then return end
	if flag(UnitIsDeadOrGhost, unit) then barText:SetText("Dead") return end
	local cur, max = UnitHealth(unit), UnitHealthMax(unit)
	local short = AbbreviateNumbers or tostring
	if readable(cur) and readable(max) then
		if max <= 0 then barText:SetText("") return end
		barText:SetFormattedText("%s · %d%%", short(cur), math.floor(cur / max * 100 + 0.5))
		return
	end
	-- hidden values: the client may still format them for us
	local curve = CurveConstants and CurveConstants.ScaleTo100
	local okP, p = pcall(UnitHealthPercent or error, unit, true, curve)
	local okV, v = pcall(short, cur)
	if okP and okV and pcall(barText.SetFormattedText, barText, "%s · %.0f%%", v, p) then return end
	if okP and pcall(barText.SetFormattedText, barText, "%.0f%%", p) then return end
	barText:SetText("")
end

-- what GameTooltip shows now: the unit, and our "Targeting" line in it
local shown = {}
local function forget()
	shown.unit, shown.line, shown.text = nil, nil, nil
	if barText then barText:SetText("") end
end

local function showTarget(tt)
	local s = targetText(shown.unit)
	if s == nil then
		if not shown.line then return end
		s = TARGETING .. "nobody"
	end
	if not secret(s) and s == shown.text then return end
	shown.text = not secret(s) and s or nil
	if not shown.line then
		tt:AddLine(" ", DIM[1], DIM[2], DIM[3])
		shown.line = tt:NumLines()
	end
	local fs = leftLine(tt, shown.line)
	if fs then pcall(fs.SetText, fs, s) end
	return true
end

local function unitOf(tt)
	local ok, _, unit = pcall(tt.GetUnit, tt)
	if ok and readable(unit) then return unit end
	-- hidden: the unit frame under the mouse knows, else it is the mouse's own unit
	local owner = tt:GetOwner()
	unit = owner and not (owner.IsForbidden and owner:IsForbidden()) and owner.unit
	if type(unit) == "string" and not secret(unit) then return unit end
	return "mouseover"
end

local function onUnit(tt)
	if tt ~= GameTooltip then return end
	forget()
	local unit = unitOf(tt)
	if not flag(UnitExists, unit) then return end
	shown.unit = unit

	local r, g, b = nameColor(unit)
	local fs = leftLine(tt, 1)
	if r and fs then fs:SetTextColor(r, g, b) end

	local guild = flag(UnitIsPlayer, unit) and flag(GetGuildInfo, unit)
	local word = (LEVEL or "Level"):lower()
	for i = 2, math.min(tt:NumLines(), 5) do
		fs = leftLine(tt, i)
		local txt = fs and fs:GetText()
		if readable(txt) then
			if guild and txt:find(guild, 1, true) then
				fs:SetTextColor(GUILD[1], GUILD[2], GUILD[3])
				guild = nil
			elseif txt:lower():find(word, 1, true) and txt:find("[%d%?]") then
				local lvl = flag(UnitLevel, unit)
				if lvl then fs:SetText(levelText(txt, lvl, flag(UnitClassification, unit))) end
				break
			end
		end
	end
	showTarget(tt)
	healthText(unit)
end

-- Hidden in combat (a setting): asked by the unit frames too, before they show one.
function A.UnitTipsHidden()
	return A.db.modules.tooltip ~= false and A.db.tip.hideCombat and InCombatLockdown()
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
local function loaded(addon)
	return ((C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded)(addon)
end

-- a TradeSkillMaster tooltip setting, nil while it shows nothing
local function tsm(key)
	if not (loaded("TradeSkillMaster") and TradeSkillMasterDB) then return end
	local function get(k) return TradeSkillMasterDB["g@ @tooltipOptions@" .. k] end
	local mod = get("tooltipShowModifier")
	if get("enabled") == false or mod == "alt" and not IsAltKeyDown() or mod == "ctrl" and not IsControlKeyDown() then return end
	return get(key)
end

local function countShownElsewhere()
	if loaded("Syndicator") then
		local c = SYNDICATOR_CONFIG
		if not c or c.show_inventory_tooltips ~= false and (not c.show_tooltips_on_shift or IsShiftKeyDown()) then return true end
	end
	local t = tsm("inventoryTooltipFormat")
	return t ~= nil and t ~= "none"
end

local function priceShownElsewhere(tt, data)
	if tt.hasMoney then return true end
	local sell = Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
	for _, l in ipairs(sell and data.lines or {}) do
		if readable(l.type) and l.type == sell then return true end   -- the game's own
	end
	if loaded("Auctionator") then
		local c = Auctionator and Auctionator.Config
		local ok, on = pcall(function() return c.Get(c.Options.VENDOR_TOOLTIPS) end)
		if not ok or on then return true end
	end
	return tsm("vendorSellTooltip") and true or false
end

local function withIcon(icon, txt) return format("|T%s:18:18:0:0:64:64:5:59:5:59|t %s", icon, txt) end

local function tint(tt, quality)
	if not (tt.oxFrame and quality and quality >= 2) then return end   -- grey and white: the style's own
	local r, g, b = C_Item.GetItemQualityColor(quality)
	if not r then return end
	tt.oxFrame:SetBackdropBorderColor(r, g, b, 1)
	tt.oxTinted = true
end

-- how many of it the hovered bag slot holds
local function stackOf(data)
	if not readable(data.guid) then return 1 end
	local ok, n = pcall(function() return C_Item.GetStackCount(C_Item.GetItemLocation(data.guid)) end)
	return ok and readable(n) and n > 0 and n or 1
end

local function onItem(tt, data)
	if (tt.IsForbidden and tt:IsForbidden()) or not hooked[tt] then return end
	local id = data and data.id
	if not readable(id) then return end
	local link = readable(data.hyperlink) and data.hyperlink or id
	tint(tt, flag(C_Item.GetItemQualityByID, link))

	if tt ~= EmbeddedItemTooltip then   -- that one draws its own icon
		local icon = flag(C_Item.GetItemIconByID, id)
		local fs = leftLine(tt, 1)
		local txt = fs and fs:GetText()
		if readable(txt) and txt == CURRENTLY_EQUIPPED then
			fs = leftLine(tt, 2)
			txt = fs and fs:GetText()
		end
		if icon and readable(txt) and txt ~= "" and not txt:find("^|T") then fs:SetText(withIcon(icon, txt)) end
	end

	if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
	if not countShownElsewhere() then
		local bags, all = flag(C_Item.GetItemCount, id) or 0, flag(C_Item.GetItemCount, id, true) or 0
		if all > 0 then
			local s = all > bags and format("%d  (+%d in bank)", bags, all - bags) or tostring(bags)
			tt:AddDoubleLine("You have", s, DIM[1], DIM[2], DIM[3], 1, 1, 1)
		end
	end
	if not priceShownElsewhere(tt, data) then
		local sell = select(11, C_Item.GetItemInfo(link))
		local coins = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString
		if readable(sell) and sell > 0 and coins then
			local n = stackOf(data)
			tt:AddDoubleLine(n > 1 and "Vendor x" .. n or "Vendor", coins(sell * n), DIM[1], DIM[2], DIM[3], 1, 1, 1)
		end
	end
end

---------------------------------------------------------------------------
-- Place: Blizzard's corner until moved, your own spot after, or at the mouse.
-- The spot is a box; the tooltip grows from its corner nearest the screen's.
---------------------------------------------------------------------------
local spot
local function placeSpot()
	spot:ClearAllPoints()
	local p = A.db.pos.tooltip
	if p then
		spot:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	elseif GameTooltipDefaultContainer then
		spot:SetPoint("BOTTOMRIGHT", GameTooltipDefaultContainer, "BOTTOMRIGHT")
	else
		spot:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -80, 90)
	end
end

local function anchor(tt, parent)
	if not (tt and parent) or (tt.IsForbidden and tt:IsForbidden()) or (parent.IsForbidden and parent:IsForbidden()) then return end
	if A.db.tip.anchor == "mouse" then
		tt:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", 18, 6)
	elseif A.db.pos.tooltip then
		local x, y = spot:GetCenter()
		if not x then return end
		local corner = (y < UIParent:GetHeight() / 2 and "BOTTOM" or "TOP") .. (x < UIParent:GetWidth() / 2 and "LEFT" or "RIGHT")
		tt:ClearAllPoints()
		tt:SetPoint(corner, spot, corner)
	end
end

---------------------------------------------------------------------------
-- Preview: made-up tooltips beside the settings window. Own tooltip frames,
-- so the real one stays free for the mouse.
---------------------------------------------------------------------------
local WHITE, GREEN, GOLD = { 1, 1, 1 }, { 0.12, 1, 0 }, { 1, 0.82, 0 }
local SAMPLES = {
	{ quality = 3, icon = "Interface\\Icons\\INV_Belt_03",
	  { "Oxhide Girdle", { 0, 0.44, 0.87 } }, { "Binds when picked up", WHITE }, { "Waist", WHITE, "Leather" },
	  { "74 Armor", WHITE }, { "+9 Agility", WHITE }, { "+4 Stamina", WHITE }, { "Requires Level 18", WHITE },
	  { "Equip: +12 Attack Power.", GREEN }, { "\"Smells faintly of ox.\"", GOLD },
	  { "You have", DIM, "1" } },
	{ { "Grizzled Ironhoof" }, { "Level 62 Elite Beast", WHITE }, { YOU, DIM },
	  react = "hostile", level = 62, cls = "elite", health = 0.7, hp = "8,412 · 70%" },
	{ { "Oxana Mudhoof" }, { "The Herd", GUILD }, { "Level 58 Tauren Druid", WHITE },
	  { TARGETING .. "Grizzled Ironhoof", DIM }, class = "DRUID", level = 58, health = 1, hp = "3,870 · 100%" },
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
			bar.text = bar:CreateFontString(nil, "OVERLAY")
			bar.text:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
			bar.text:SetPoint("CENTER")
			bar.text:SetText(d.hp)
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
		if i <= 2 then tt:SetPoint(i == 1 and "BOTTOMLEFT" or "TOPLEFT", board, "LEFT", 0, i == 1 and 10 or -10)
		else tt:SetPoint("TOPLEFT", board.tips[i - 1], "BOTTOMLEFT", 0, -20 - A.Tune("tt.hpH")) end
		for n, l in ipairs(d) do
			local s, c = l[1], l[2]
			if n == 1 then
				if d.icon then s = withIcon(d.icon, s) end
				c = c or { (d.class and A.ClassColor or bright)(d.class or A.C[d.react]) }
			elseif d.level and s:find("^Level") then
				s = levelText(s, d.level, d.cls)
			end
			if l[3] then tt:AddDoubleLine(s, l[3], c[1], c[2], c[3], 1, 1, 1)
			else tt:AddLine(s, c[1], c[2], c[3]) end
		end
		tint(tt, d.quality)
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

-- the health bar hangs under the tooltip: keep it on the screen too
local function barHeight(v)
	if not GameTooltipStatusBar then return end
	GameTooltipStatusBar:SetHeight(v)
	GameTooltip:SetClampRectInsets(0, 0, 0, -(v + 4))
end

A.Tunable("Tooltips", "tt.scale", "Size", 100, 70, 150, 5, { fmt = A.PCT, live = applyScale })
A.Tunable("Tooltips", "tt.hpH", "Health bar height", 12, 2, 16, 1, { fmt = A.PX,
	live = function(v) barHeight(v); preview.refresh() end })

A.Module("tooltip", function()
	for _, name in ipairs(TOOLTIPS) do hook(resolve(name)) end
	applyScale()
	barHeight(A.Tune("tt.hpH"))

	local process = TooltipDataProcessor
	if process then process.AddTooltipPostCall(Enum.TooltipDataType.Item, onItem) end

	-- Leatrix Plus's "Enhance tooltip" does units and the place as well: its turn when on
	if not (loaded("Leatrix_Plus") and LeaPlusDB and LeaPlusDB.TipModEnable == "On") then
		if GameTooltipStatusBar then
			barText = GameTooltipStatusBar:CreateFontString(nil, "OVERLAY")
			barText:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
			barText:SetPoint("CENTER")
		end
		GameTooltip:HookScript("OnTooltipCleared", forget)
		GameTooltip:HookScript("OnHide", forget)
		if process then
			process.AddTooltipPreCall(Enum.TooltipDataType.Unit, function(tt)
				if tt ~= GameTooltip or not A.UnitTipsHidden() then return end
				tt:Hide()
				return true   -- nothing is filled in, so nothing shows it again
			end)
			process.AddTooltipPostCall(Enum.TooltipDataType.Unit, onUnit)
		end
		-- health and target change under the mouse
		local tick, since = CreateFrame("Frame", nil, GameTooltip), 0
		tick:SetScript("OnUpdate", function(_, el)
			since = since + el
			if since < 0.2 then return end
			since = 0
			-- gone: the tooltip is fading, leave it be (Show would bring it back)
			if not (shown.unit and flag(UnitExists, shown.unit)) then return end
			healthText(shown.unit)
			if showTarget(GameTooltip) then GameTooltip:Show() end
		end)
		local combat = CreateFrame("Frame")
		combat:RegisterEvent("PLAYER_REGEN_DISABLED")
		combat:SetScript("OnEvent", function()
			if A.db.tip.hideCombat and shown.unit then GameTooltip:Hide() end
		end)

		spot = CreateFrame("Frame", "OxUITooltipSpot", UIParent)
		spot:SetSize(200, 96)
		placeSpot()
		if GameTooltip_SetDefaultAnchor then hooksecurefunc("GameTooltip_SetDefaultAnchor", anchor) end
		A.RegisterMover({ key = "tooltip", label = "Tooltip", target = spot, place = placeSpot,
			enabled = function() return A.db.tip.anchor ~= "mouse" end })
	end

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
