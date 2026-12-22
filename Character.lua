-- OxUI Character: the permanent enchant of each equipped item, in short
-- form ("Agi +9", "Stats +3", "Crusader"), next to its slot in the character
-- window: right of the left column, left of the right column, under the weapons.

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
	labels[#labels + 1] = { fs = fs, slot = btn:GetID() }
end

local function update()
	if not (CharacterFrame and CharacterFrame:IsShown()) then return end
	for _, l in ipairs(labels) do
		local t = enchantText(l.slot)
		l.fs:SetText(t and shorten(t) or "")
	end
end

A.Tunable("Character", "ch.font", "Enchant label text size", 10, 7, 16, 1, { live = function(v)
	for _, l in ipairs(labels) do l.fs:SetFont(A.FONT_BODY, A.FS(v), "OUTLINE") end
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
	pcall(ev.RegisterUnitEvent, ev, "UNIT_INVENTORY_CHANGED", "player")
	ev:SetScript("OnEvent", function()
		build()
		C_Timer.After(0.2, update)
	end)
end)
