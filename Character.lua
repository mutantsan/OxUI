-- OxUI Character: what each equipped item is worth, on its slot in the character
-- window (each can be switched off):
--   * the permanent enchant in short form ("Agi +9", "Stats +3", "Crusader"), next
--     to the slot: right of the left column, left of the right column, under the
--     weapons; "No enchant" where one could go
--   * item level at the bottom of the icon, in the quality color
--   * durability at the top of the icon, once it is below 100%

local _, A = ...

local LEFT   = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist" }
local RIGHT  = { "Hands", "Waist", "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1" }
local BOTTOM = { "MainHand", "SecondaryHand", "Ranged" }

local STATS = {
	["Agility"] = "Agi", ["Strength"] = "Str", ["Stamina"] = "Sta", ["Intellect"] = "Int",
	["Spirit"] = "Spi", ["All Stats"] = "Stats", ["Armor"] = "Armor", ["Defense"] = "Def",
	["Defense Rating"] = "Def", ["Health"] = "HP", ["Mana"] = "Mana", ["Damage"] = "Dmg",
	["Weapon Damage"] = "Dmg", ["Attack Power"] = "AP", ["Ranged Attack Power"] = "RAP",
	["Spell Power"] = "SP", ["Healing Spells"] = "Heal", ["Healing"] = "Heal",
	["Spell Damage"] = "SpDmg", ["Fire Resistance"] = "Fire Res", ["Frost Resistance"] = "Frost Res",
	["Nature Resistance"] = "Nat Res", ["Shadow Resistance"] = "Shad Res",
	["Arcane Resistance"] = "Arc Res", ["All Resistances"] = "All Res", ["Dodge"] = "Dodge",
	["Block"] = "Block", ["Haste"] = "Haste", ["Beastslaying"] = "Beast", ["Mining"] = "Mining",
	["Herbalism"] = "Herb", ["Skinning"] = "Skin", ["Fishing"] = "Fish", ["Riding Skill"] = "Riding",
	["Damage to Beasts"] = "Beast",
}

local function shorten(t)
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%.$", "")
	local n, stat = t:match("^%+(%d+)%%? (.+)$")
	if n then return (STATS[stat] or stat) .. " +" .. n end
	local mp5 = t:match("(%d+) [Mm]ana [Pp]er 5") or t:match("[Mm]ana [Rr]egen (%d+)")
	if mp5 then return "Mp5 +" .. mp5 end
	if t:lower():find("speed") and not t:lower():find("attack") then return "Speed" end
	return #t > 16 and (t:sub(1, 15) .. "…") or t
end

local PREFIX = ENCHANTED_TOOLTIP_LINE and ("^" .. ENCHANTED_TOOLTIP_LINE:gsub("%%s", "(.+)") .. "$")
local SKIP = { "^Equip:", "^Use:", "^Chance on hit:", "^%(%d+%) Set", "^Set:", "^Durability", "^Requires" }

local function enchantText(slot)
	local link = GetInventoryItemLink("player", slot)
	if not link then return end
	local ench = tonumber(link:match("item:%d+:(%d*)") or "") or 0
	if ench == 0 or not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return end
	local data = C_TooltipInfo.GetInventoryItem("player", slot)
	if not data or not data.lines then return end

	local permanent = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent
	for _, line in ipairs(data.lines) do
		local text = line.leftText
		if text and (issecretvalue == nil or not issecretvalue(text)) then
			if permanent and line.type == permanent then
				return (PREFIX and text:match(PREFIX)) or text
			end
			if PREFIX and text:match(PREFIX) then return text:match(PREFIX) end
		end
	end
	-- Older tooltip style: the enchant is a green line with no prefix.
	for i = 2, #data.lines do
		local line = data.lines[i]
		local text, c = line.leftText, line.leftColor
		if text and c and c.r < 0.2 and c.g > 0.9 and c.b < 0.2 then
			local skip = false
			for _, p in ipairs(SKIP) do if text:find(p) then skip = true break end end
			if not skip then return text end
		end
	end
end

-- What takes an enchant: the slots enchanters cover on Forever (necklaces too), and
-- scopes on bows, guns and crossbows. Head, shoulder and legs only have rare quest
-- and reputation ones, and rings, trinkets, belts and held off-hands none: no mark.
local ENCHANTABLE = {
	INVTYPE_NECK = true, INVTYPE_CLOAK = true, INVTYPE_CHEST = true, INVTYPE_ROBE = true,
	INVTYPE_WRIST = true, INVTYPE_HAND = true, INVTYPE_FEET = true, INVTYPE_SHIELD = true,
	INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true,
}
local WEAPON, FISHING_POLE = 2, 20
local SCOPED = { [2] = true, [3] = true, [18] = true }   -- bow, gun, crossbow

local function lacksEnchant(slot)
	local when = A.db.ch.missing
	if when == "never" then return false end
	if when ~= "always" and UnitLevel("player") < (GetMaxPlayerLevel and GetMaxPlayerLevel() or 60) then return false end
	local link = GetInventoryItemLink("player", slot)
	if not link then return false end
	if (tonumber(link:match("item:%d+:(%d*)") or "") or 0) ~= 0 then return false end
	local _, _, _, loc, _, class, sub = C_Item.GetItemInfoInstant(link)
	if class == WEAPON then
		if sub == FISHING_POLE then return false end
		if SCOPED[sub] then return true end
	end
	return ENCHANTABLE[loc] == true
end

local labels = {}

local function label(slotName, side)
	local btn = _G["Character" .. slotName .. "Slot"]
	if not btn then return end
	local fs = btn:CreateFontString(nil, "OVERLAY")
	fs:SetFont(A.FONT_BODY, A.FS(A.Tune("ch.font")), "OUTLINE")
	fs:SetTextColor(0.45, 0.95, 0.40)
	if side == "LEFT" then
		fs:SetPoint("LEFT", btn, "RIGHT", 6, 0)
		fs:SetJustifyH("LEFT")
	elseif side == "RIGHT" then
		fs:SetPoint("RIGHT", btn, "LEFT", -6, 0)
		fs:SetJustifyH("RIGHT")
	else
		-- weapons sit side by side: under the icon, no wider than the slot
		-- (+ a little), wrapping to a second line rather than into the next slot
		fs:SetPoint("TOP", btn, "BOTTOM", 0, -3)
		fs:SetWidth(btn:GetWidth() + 10)
		fs:SetJustifyH("CENTER")
		fs:SetJustifyV("TOP")
		fs:SetWordWrap(true)
		if fs.SetMaxLines then fs:SetMaxLines(2) end
	end
	-- on the icon, above the cooldown sweep
	local top = CreateFrame("Frame", nil, btn)
	top:SetAllPoints()
	top:SetFrameLevel(btn:GetFrameLevel() + 5)
	top:EnableMouse(false)
	local ilvl = top:CreateFontString(nil, "OVERLAY")
	ilvl:SetFont(A.FONT_BODY, A.FS(A.Tune("ch.num")), "OUTLINE")
	ilvl:SetPoint("BOTTOM", 0, 2)
	local dur = top:CreateFontString(nil, "OVERLAY")
	dur:SetFont(A.FONT_BODY, A.FS(A.Tune("ch.num")), "OUTLINE")
	dur:SetPoint("TOP", 0, -2)
	labels[#labels + 1] = { fs = fs, ilvl = ilvl, dur = dur, slot = btn:GetID(),
		plain = slotName == "Shirt" or slotName == "Tabard" }
end

local function showLevel(l)
	l.ilvl:SetText("")
	local link = A.db.ch.ilvl and not l.plain and GetInventoryItemLink("player", l.slot)
	local level = link and C_Item.GetDetailedItemLevelInfo(link)
	if not level then return end
	l.ilvl:SetText(level)
	local q = GetInventoryItemQuality("player", l.slot)
	local r, g, b = 1, 1, 1
	if q then r, g, b = C_Item.GetItemQualityColor(q) end
	l.ilvl:SetTextColor(r, g, b)
end

local function showDurability(l)
	l.dur:SetText("")
	if not A.db.ch.durability then return end
	local cur, max = GetInventoryItemDurability(l.slot)
	if not (cur and max) or max <= 0 or cur >= max then return end
	local pct = math.floor(cur / max * 100)
	l.dur:SetText(pct .. "%")
	if pct <= 20 then l.dur:SetTextColor(1, 0.25, 0.2)
	elseif pct <= 50 then l.dur:SetTextColor(1, 0.82, 0.2)
	else l.dur:SetTextColor(0.85, 0.85, 0.85) end
end

local function update()
	if not (CharacterFrame and CharacterFrame:IsShown()) then return end
	for _, l in ipairs(labels) do
		local t = A.db.ch.enchants and enchantText(l.slot)
		if t then
			l.fs:SetText(shorten(t))
			l.fs:SetTextColor(0.45, 0.95, 0.40)
		elseif lacksEnchant(l.slot) then
			l.fs:SetText("No enchant")
			l.fs:SetTextColor(0.95, 0.40, 0.32)
		else
			l.fs:SetText("")
		end
		showLevel(l)
		showDurability(l)
	end
end
A.CharacterRefresh = update

A.Tunable("Character", "ch.font", "Enchant label text size", 10, 7, 16, 1, { live = function(v)
	for _, l in ipairs(labels) do l.fs:SetFont(A.FONT_BODY, A.FS(v), "OUTLINE") end
end })

A.Tunable("Character", "ch.num", "Item level and durability text size", 11, 7, 16, 1, { live = function(v)
	for _, l in ipairs(labels) do
		l.ilvl:SetFont(A.FONT_BODY, A.FS(v), "OUTLINE")
		l.dur:SetFont(A.FONT_BODY, A.FS(v), "OUTLINE")
	end
end })

A.Module("character", function()
	local function build()
		if #labels > 0 or not CharacterHeadSlot then return end
		for _, s in ipairs(LEFT) do label(s, "LEFT") end
		for _, s in ipairs(RIGHT) do label(s, "RIGHT") end
		for _, s in ipairs(BOTTOM) do label(s, "BOTTOM") end
		CharacterFrame:HookScript("OnShow", function() C_Timer.After(0, update) end)
	end
	build()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("PLAYER_LEVEL_UP")
	ev:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_INVENTORY_CHANGED", "player")
	ev:SetScript("OnEvent", function()
		build()
		C_Timer.After(0.2, update)
	end)
end)
