-- OxUI Poisons: the Envenom addon, built in and dressed in OxUI's look, for every class.
-- A movable weapon button. Click it to open or close a list of what you carry for your weapons (poisons, oils,
-- sharpening stones, weightstones); left-click one to put it on the main hand (left on the character sheet),
-- right-click for the off hand. Rogues always see it and it glows on a bare weapon; other classes see it only while
-- they carry something for it, and the glow is an option.
-- Everything clicked is secure, so it works in combat; what the list holds can only change out of combat.

-- What the list can hold, in list order: poison families, ranks from best to worst, then oils and stones
-- (stone = true: anyone can use them, and Shift-click doesn't craft them).
local FAMILIES = {
	{ 8928, 8927, 8926, 6950, 6949, 6947 },  -- Instant
	{ 20844, 8985, 8984, 2893, 2892 },       -- Deadly
	{ 10922, 10921, 10920, 10918 },          -- Wound
	{ 3776, 3775 },                          -- Crippling
	{ 9186, 6951, 5237 },                    -- Mind-numbing
	{ 234444, 226374 },                      -- Occult
	{ 217345 }, { 217346 }, { 217347 },      -- Sebacious, Numbing, Atrophic
	{ 20749, 20750, 20746, 20744, stone = true },          -- Wizard Oil: Brilliant, plain, Lesser, Minor
	{ 20748, 20747, 20745, stone = true },                 -- Mana Oil: Brilliant, Lesser, Minor
	{ 23123, stone = true },                               -- Blessed Wizard Oil (undead)
	{ 3824, stone = true },                                -- Shadow Oil
	{ 3829, stone = true },                                -- Frost Oil
	{ 18262, stone = true },                               -- Elemental Sharpening Stone
	{ 12404, 7964, 2871, 2863, 2862, stone = true },       -- Sharpening Stone: Dense .. Rough
	{ 23122, stone = true },                               -- Consecrated Sharpening Stone (undead)
	{ 12643, 7965, 3241, 3240, 3239, stone = true },       -- Weightstone: Dense .. Rough
}
-- Consumables, clicked to use (no hand): known raid buffs first, best first. Anything else in the bags that
-- the game files as an elixir or flask, or whose tooltip promises "well fed", is found by a bag scan.
local ELIXIRS = {
	13510, 13511, 13512, 13513,                    -- Flasks: Titans, Distilled Wisdom, Supreme Power, Chromatic Resistance
	13452, 9187, 13453, 9206,                      -- Mongoose, Greater Agility, Brute Force, Giants
	13454, 9155, 9264, 21546, 17708,               -- Greater Arcane, Arcane, Shadow Power, Greater Firepower, Frost Power
	13447, 9179, 20007, 20004,                     -- Sages, Greater Intellect, Mageblood, Major Troll's Blood
	13445, 8951, 3825, 9088,                       -- Superior Defense, Greater Defense, Fortitude, Gift of Arthas
}
local FOOD = {
	20452, 13928, 13931, 18254, 21023, 12218,      -- Desert Dumplings, Grilled Squid, Nightfin Soup, Runn Tum, Chimaerok Chops, Monster Omelet
	18045, 13810, 13813, 21217, 21072, 13927,      -- Tender Wolf Steak, Blessed Sunfruit (+ Juice), Sagefish Delight, Smoked Sagefish, Glossy Mightfish
}
local _, A = ...

local MAIN, OFF = 16, 17
-- Sizes: icon, gap between icons, list padding, icons per row.
local SIZE, GAP, PAD, COLUMNS = 36, 6, 10, 4

local isRogue = select(2, UnitClass("player")) == "ROGUE"
-- the button's own icon, always the same: a flask, or poisons for rogues
local ICON = "Interface\\Icons\\" .. (isRogue and "Ability_Poisons" or "Trade_Alchemy")
local TITLE = isRogue and "Poisons and consumables" or "Weapon oils and consumables"

local db   -- OxUIDB.poisons: pos, swap
local char -- OxUICharDB.poisons: recipes = { [poison item ID] = recipe ID }, as last seen in the Poisons window
local scaleLater = false -- a new size waits for the end of combat
local dirty = false -- the list must be redone once combat ends

local function Print(msg) A.Print("weapon button: " .. msg) end

local function build()

-- How many of an item are in the bags; nil when the game won't say.
local function Count(id)
	local n = C_Item.GetItemCount(id)
	if issecretvalue and issecretvalue(n) then return nil end
	return n or 0
end

-- OxUI button: square icon on a green slot in a thin gold frame (emerald
-- studs on the big button), amber washes for hover and press.
local function Dress(b, icon, gems)
	b:SetSize(SIZE, SIZE)
	local slot = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	slot:SetPoint("TOPLEFT", 2, -2)
	slot:SetPoint("BOTTOMRIGHT", -2, 2)
	slot:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 0.9)
	b.icon = b:CreateTexture(nil, "BACKGROUND")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.icon:SetTexture(icon)
	local edge = A.Frame(b, gems and 14 or 8, not gems)
	edge:SetAllPoints()
	edge:SetFrameLevel(b:GetFrameLevel() + 2)
	local a = A.C.amber
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b.icon)
	hl:SetColorTexture(1, 0.95, 0.8, 0.22)
	local push = b:CreateTexture(nil, "ARTWORK")
	push:SetAllPoints(b.icon)
	push:SetColorTexture(a[1], a[2], a[3], 0.35)
	b:SetPushedTexture(push)
end

-- Making poisons ------------------------------------------------------------------------------------------------
-- The game crafts only while the profession's window is open, and only a secure cast opens it. So the first
-- shift-click opens the Poisons window, and shift-clicks while it is open make the poison.
local POISONS_SPELL = 2842
local isPoison = {}
for _, family in ipairs(FAMILIES) do
	for _, id in ipairs(family) do isPoison[id] = not family.stone end
end

local windowOpen = false
local outputs = {} -- recipe ID -> item it makes, or false
-- The poisons you can make, read from the open profession window; nil if that isn't the Poisons window.
local function ReadWindow()
	local TS = C_TradeSkillUI
	if not windowOpen or (TS.IsTradeSkillReady and not TS.IsTradeSkillReady()) then return nil end
	local recipes
	for _, recipeID in ipairs(TS.GetAllRecipeIDs() or {}) do
		if outputs[recipeID] == nil then
			local ok, schematic = pcall(TS.GetRecipeSchematic, recipeID, false)
			if ok and schematic then outputs[recipeID] = schematic.outputItemID or false end
		end
		local item = outputs[recipeID]
		if item and isPoison[item] then
			recipes = recipes or {}
			local info = TS.GetRecipeInfo(recipeID)
			if info and info.learned then recipes[item] = recipeID end
		end
	end
	if recipes then char.recipes = recipes end
	return recipes
end

local function CraftClick()
	return IsShiftKeyDown() and not IsControlKeyDown() and not IsAltKeyDown()
end

-- Before the secure click: craft if the window is open, else have the click open it. Runs on press and release,
-- and the secure part acts on one of them (a game setting), so a click that opens never crafts as well.
local function BeforeClick(self, _, down)
	if not CraftClick() then return end
	if not isPoison[self.id] then
		if not down then Print("Shift-click only makes poisons.") end
		return
	end
	if InCombatLockdown() then
		if not down then Print("Can't make poisons in combat.") end
		return
	end
	local recipes = ReadWindow()
	if down then self.opening = not recipes end
	if not recipes or self.opening then
		local name = C_Spell.GetSpellName(POISONS_SPELL)
		if name then
			self:SetAttribute("shift-macrotext1", "/cast " .. name)
			self:SetAttribute("shift-macrotext2", "/cast " .. name)
		end
		if not down then Print("Opening your Poisons window. Shift-click again to make one.") end
	elseif not down then
		if recipes[self.id] then
			C_TradeSkillUI.CraftRecipe(recipes[self.id], 1)
		else
			Print("You don't know how to make that poison.")
		end
	end
end

local function AfterClick(self, _, down)
	if down or InCombatLockdown() then return end
	self.opening = nil
	self:SetAttribute("shift-macrotext1", "")
	self:SetAttribute("shift-macrotext2", "")
end

-- The button and its list ---------------------------------------------------------------------------------------
local function Box(f)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	local bg = A.Panel(f, 0.96)
	bg:SetAllPoints()
	A.Wrap(f, f, 14)
end

-- The bar: holds the button, and is what moves. No border, like the trinket menu with its bar border off.
local bar = CreateFrame("Frame", "OxUIPoisonBar", UIParent)
bar:SetFrameStrata("MEDIUM")
bar:SetSize(SIZE, SIZE)
bar:SetPoint("CENTER", 0, -120)
bar:SetMovable(true)
bar:RegisterForDrag("LeftButton")
bar:SetClampedToScreen(true)
bar:Hide()

local main = CreateFrame("Button", "OxUIPoisonButton", bar, "SecureHandlerClickTemplate")
Dress(main, ICON, true)
main:SetPoint("CENTER")
main:RegisterForDrag("LeftButton")
main:RegisterForClicks("AnyUp")

local list = CreateFrame("Frame", "OxUIPoisonList", main, "SecureHandlerStateTemplate")
list:SetFrameStrata("DIALOG")
Box(list)
list:Hide()
list.empty = list:CreateFontString(nil, "OVERLAY")
list.empty:SetFont(A.FONT_BODY, A.FS(11), "")
list.empty:SetTextColor(0.85, 0.85, 0.75)
list.empty:SetPoint("CENTER")
list.empty:SetText(isRogue and "No poisons" or "Nothing to use")

-- Food can't be eaten in combat: the food row hides and the list shrinks to fit.
-- Done by the list itself (a secure snippet), since nothing else may change it in
-- combat. Refresh hands it the food buttons and both heights.
list:SetAttribute("_onstate-combat", [[
	local fight = newstate == "1"
	for i = 1, self:GetAttribute("nfood") or 0 do
		local b = self:GetFrameRef("food" .. i)
		if b then if fight then b:Hide() else b:Show() end end
	end
	local h = self:GetAttribute(fight and "hfight" or "hpeace")
	if h then self:SetHeight(h) end
]])
RegisterStateDriver(list, "combat", "[combat] 1; 0")

main:SetFrameRef("list", list)
main:SetAttribute("_onclick", [[
	local list = self:GetFrameRef("list")
	if list:IsShown() then list:Hide() else list:Show() end
]])

local function Hands()
	if db.swap then return OFF, MAIN end
	return MAIN, OFF
end

local function HandName(slot) return slot == MAIN and "main hand" or "off hand" end

local function PoisonTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(self.id)
	if self.use then
		if self.active then GameTooltip:AddLine("Already active", 0.6, 0.6, 0.6) end
		GameTooltip:AddLine("|cffffd100Click|r use", 0.65, 0.85, 1)
		GameTooltip:Show()
		return
	end
	local left, right = Hands()
	GameTooltip:AddLine("|cffffd100Left-click|r " .. HandName(left), 0.65, 0.85, 1)
	GameTooltip:AddLine("|cffffd100Right-click|r " .. HandName(right), 0.65, 0.85, 1)
	if isPoison[self.id] then GameTooltip:AddLine("|cffffd100Shift-click|r make one", 0.65, 0.85, 1) end
	GameTooltip:Show()
end

local buttons = {}
local function PoisonButton(i)
	if buttons[i] then return buttons[i] end
	local b = CreateFrame("Button", "OxUIPoison" .. i, list, "SecureActionButtonTemplate")
	Dress(b)
	-- Both, so it works whichever way ActionButtonUseKeyDown is set; the template acts on only one of them.
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("*type1", "macro")
	b:SetAttribute("*type2", "macro")
	-- Shift-click: empty, so it doesn't apply the poison; BeforeClick fills it in to open the Poisons window.
	for i = 1, 2 do
		b:SetAttribute("shift-type" .. i, "macro")
		b:SetAttribute("shift-macrotext" .. i, "")
	end
	b:SetScript("PreClick", BeforeClick)
	b:SetScript("PostClick", AfterClick)
	local text = CreateFrame("Frame", nil, b)
	text:SetAllPoints()
	text:SetFrameLevel(b:GetFrameLevel() + 4)
	b.count = text:CreateFontString(nil, "OVERLAY")
	b.count:SetFont(A.FONT_BODY, A.FS(12), "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", -3, 3)
	b.rank = text:CreateFontString(nil, "OVERLAY")
	b.rank:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
	b.rank:SetPoint("TOPLEFT", 4, -3)
	b.rank:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	b:SetScript("OnEnter", PoisonTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	buttons[i] = b
	return b
end

-- An elixir whose buff is already on you: its use spell is the buff. nil: can't tell.
local function BuffUp(id)
	if not (C_Item.GetItemSpell and C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return nil end
	local _, spellID = C_Item.GetItemSpell(id)
	if not spellID or (issecretvalue and issecretvalue(spellID)) then return nil end
	local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellID)
	if not ok then return nil end
	return aura ~= nil
end

local function UpdateCounts()
	for _, b in ipairs(buttons) do
		local n = b.id and Count(b.id)
		if n then
			b.count:SetText(n)
			-- greyed: none left, or (elixirs) already active; when unsure, keep what shows
			local up = b.kind == "elixir" and BuffUp(b.id)
			if up ~= nil then b.active = up or nil end
			b.icon:SetDesaturated(n == 0 or b.active == true)
			b.icon:SetAlpha(b.active and 0.55 or 1)
		end
	end
end

-- What kind of consumable an item is: "elixir", "food" or nil; remembered per item.
local kindOf = {}
local itemsLoading = false   -- set when the scan met an item whose data is still on its way
local KNOWN = {}
for _, id in ipairs(ELIXIRS) do KNOWN[id] = "elixir" end
for _, id in ipairs(FOOD) do KNOWN[id] = "food" end
local ITEM_CONSUMABLE, SUB_ELIXIR, SUB_FLASK = 0, 2, 3
local function ConsumableKind(id, bag, slot)
	if KNOWN[id] then return KNOWN[id] end
	if kindOf[id] ~= nil then return kindOf[id] or nil end
	local kind = false
	local class, sub = select(6, C_Item.GetItemInfoInstant(id))
	if class == ITEM_CONSUMABLE and (sub == SUB_ELIXIR or sub == SUB_FLASK) then
		kind = "elixir"
	elseif class == ITEM_CONSUMABLE and C_TooltipInfo and C_TooltipInfo.GetBagItem then
		-- the tooltip of an item still loading has missing lines: don't remember a "no" yet
		if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(id) then
			if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
			itemsLoading = true
			return nil
		end
		local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
		if ok and data and data.lines then
			for _, line in ipairs(data.lines) do
				local t = line.leftText
				if type(t) == "string" and not (issecretvalue and issecretvalue(t)) and t:lower():find("well fed") then
					kind = "food"
					break
				end
			end
		else
			return nil   -- tooltip not ready: ask again next time
		end
	end
	kindOf[id] = kind
	return kind or nil
end

-- Items in the bags of a kind, listed ones in list order, the rest after.
local function BagConsumables(kind, listed)
	local out, seen = {}, {}
	for _, id in ipairs(listed) do
		if (Count(id) or 0) > 0 then out[#out + 1] = id; seen[id] = true end
	end
	if not (C_Container and C_Container.GetContainerNumSlots) then return out end
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local id = C_Container.GetContainerItemID(bag, slot)
			if id and not (issecretvalue and issecretvalue(id)) and not seen[id] then
				seen[id] = true
				if ConsumableKind(id, bag, slot) == kind then out[#out + 1] = id end
			end
		end
	end
	return out
end

-- Shift held by someone who can make poisons: the list also shows those.
local function WantCraft() return IsShiftKeyDown() and char.recipes ~= nil end
local craftShown = false   -- the list was last built with them

-- Redo the list from what is in the bags. In combat only the numbers change; the rest waits.
local function Refresh()
	if not db then return end
	if InCombatLockdown() then
		dirty = true
		return UpdateCounts()
	end
	dirty = false

	local found = {}
	for _, family in ipairs(FAMILIES) do
		local first = #found + 1
		for i, id in ipairs(family) do
			if (Count(id) or 0) > 0 then found[#found + 1] = { id = id, rank = #family - i + 1 } end
		end
		-- Ranks share an icon: number them when you carry more than one.
		for i = first, #found do found[i].showRank = #found > first end
	end

	-- While Shift is held: also the best rank you can make of each poison, if you have none of it. At the end, so
	-- the icons under the mouse stay put.
	craftShown = WantCraft()
	if craftShown then
		for _, family in ipairs(FAMILIES) do
			for i, id in ipairs(family) do
				if char.recipes[id] then
					if (Count(id) or 0) == 0 then
						found[#found + 1] = { id = id, rank = #family - i + 1, showRank = #family > 1 }
					end
					break
				end
			end
		end
	end

	-- consumables: each kind starts its own row
	for g, kind in ipairs({ "elixir", "food" }) do
		for _, id in ipairs(BagConsumables(kind, kind == "elixir" and ELIXIRS or FOOD)) do
			found[#found + 1] = { id = id, use = true, group = g + 1 }
		end
	end

	local left, right = Hands()
	local col, row, group = -1, 0, nil
	for i, poison in ipairs(found) do
		local b = PoisonButton(i)
		b.id = poison.id
		b.icon:SetTexture(C_Item.GetItemIconByID(poison.id) or ICON)
		b.rank:SetText(poison.showRank and poison.rank or "")
		b.use = poison.use
		b.kind = poison.use and (poison.group == 2 and "elixir" or "food") or nil
		b.active = nil
		if poison.use then
			b:SetAttribute("*macrotext1", "/use item:" .. poison.id)
			b:SetAttribute("*macrotext2", "/use item:" .. poison.id)
		else
			-- Use the poison, then the weapon slot it goes on.
			b:SetAttribute("*macrotext1", "/use item:" .. poison.id .. "\n/use " .. left)
			b:SetAttribute("*macrotext2", "/use item:" .. poison.id .. "\n/use " .. right)
		end
		b:ClearAllPoints()
		-- next cell; a new kind (weapon things, elixirs, food) starts a new row
		local g = poison.group or 1
		col = col + 1
		if col >= COLUMNS or (group and g ~= group and col > 0) then col, row = 0, row + 1 end
		group = g
		b:SetPoint("TOPLEFT", PAD + col * (SIZE + GAP), -PAD - row * (SIZE + GAP))
		b:Show()
	end
	for i = #found + 1, #buttons do
		buttons[i].id = nil
		buttons[i].kind = nil
		buttons[i]:Hide()
	end
	UpdateCounts()

	-- not a rogue: the button only while you carry something for it (or while moving frames)
	if not isRogue then
		bar:SetShown(#found > 0 or A.moving)
	end

	list.empty:SetShown(#found == 0)
	local cols, rows = math.min(#found, COLUMNS), row + 1
	-- food rows (always last) and the height without them, for the combat snippet
	local nfood, foodRows = 0, 0
	for i, poison in ipairs(found) do
		if poison.group == 3 then
			nfood = nfood + 1
			list:SetFrameRef("food" .. nfood, buttons[i])
		end
	end
	if nfood > 0 then foodRows = math.ceil(nfood / COLUMNS) end
	list:SetAttribute("nfood", nfood)
	local function height(r) return r > 0 and (PAD * 2 + r * (SIZE + GAP) - GAP) or 32 end
	if #found == 0 then
		list:SetSize(96, 32)
		list:SetAttribute("hpeace", 32); list:SetAttribute("hfight", 32)
	else
		list:SetSize(PAD * 2 + cols * (SIZE + GAP) - GAP, height(rows))
		list:SetAttribute("hpeace", height(rows))
		list:SetAttribute("hfight", height(rows - foodRows))
	end

	-- Open to the right, first icon level with the button; to the left when there is no room on the right.
	list:ClearAllPoints()
	list.onLeft = (bar:GetRight() or 0) + list:GetWidth() > UIParent:GetWidth()
	if list.onLeft then
		list:SetPoint("TOPRIGHT", main, "TOPLEFT", 2, PAD)
	else
		list:SetPoint("TOPLEFT", main, "TOPRIGHT", -2, PAD)
	end
end

-- Shift only matters while the list is open: redo it if Shift changed since it was built.
local function CheckCraft()
	if db and list:IsShown() and not InCombatLockdown() and WantCraft() ~= craftShown then Refresh() end
end
list:HookScript("OnShow", CheckCraft)

-- Glow ------------------------------------------------------------------------------------------------------------
-- Until every weapon you hold has a poison (or stone, or anything else temporary) on it, the button shouts: a hard
-- green border blinking fast, a green flash over the icon, the icon throbbing, and rings rippling out from it.
-- Only textures and their animations, so it all works in combat.
local GLOW = { 0.3, 1, 0.2 }
local alarm = {} -- every texture of the alarm, shown and hidden together
local anims = {} -- every animation group, played and stopped together

local function Layer(texture, layer, size, sublevel)
	local t = main:CreateTexture(nil, layer, nil, sublevel)
	t:SetTexture(texture)
	t:SetBlendMode("ADD")
	t:SetVertexColor(GLOW[1], GLOW[2], GLOW[3])
	t:SetPoint("CENTER")
	t:SetSize(size, size)
	t:Hide()
	alarm[#alarm + 1] = t
	return t
end

local function Group(region, looping)
	local g = region:CreateAnimationGroup()
	g:SetLooping(looping)
	anims[#anims + 1] = g
	return g
end

-- The border: two stacked for a solid edge, blinking.
local BORDER = "Interface\\Buttons\\UI-ActionButton-Border"
for i = 1, 2 do
	local edge = Layer(BORDER, "OVERLAY", SIZE * 2, i)
	local blink = Group(edge, "BOUNCE")
	local fade = blink:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.1)
	fade:SetDuration(0.35)
end

-- A flash over the icon.
local flash = Layer("Interface\\Buttons\\WHITE8X8", "ARTWORK", SIZE)
flash:SetAllPoints(main)
local flashing = Group(flash, "BOUNCE")
local flashFade = flashing:CreateAnimation("Alpha")
flashFade:SetFromAlpha(0)
flashFade:SetToAlpha(0.55)
flashFade:SetDuration(0.35)

-- The icon throbs.
local throb = Group(main.icon, "BOUNCE")
local grow = throb:CreateAnimation("Scale")
grow:SetScaleFrom(1, 1)
grow:SetScaleTo(1.2, 1.2)
grow:SetDuration(0.35)
grow:SetOrigin("CENTER", 0, 0)

-- Rings rippling outward, two of them half a beat apart.
for i = 1, 2 do
	local ring = Layer(BORDER, "OVERLAY", SIZE * 2, 3)
	ring:SetAlpha(0) -- only the animation shows it, so the late ring doesn't sit there before it starts
	local ripple = Group(ring, "REPEAT")
	local size = ripple:CreateAnimation("Scale")
	size:SetScaleFrom(1, 1)
	size:SetScaleTo(3.5, 3.5)
	size:SetDuration(1.2)
	size:SetOrigin("CENTER", 0, 0)
	local fade = ripple:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0)
	fade:SetDuration(1.2)
	ripple.delay = (i - 1) * 0.6
end

local glowing = false
local function SetAlarm(on)
	glowing = on
	for _, t in ipairs(alarm) do t:SetShown(on) end
	for _, g in ipairs(anims) do
		if not on then
			g:Stop()
		elseif g.delay then
			C_Timer.After(g.delay, function() if glowing then g:Play() end end)
		else
			g:Play()
		end
	end
end

local function Secret(v) return issecretvalue and issecretvalue(v) or false end

-- Is there something temporary on the weapon in this slot? nil when the game won't say.
local function Coated(slot)
	if GetWeaponEnchantInfo then
		local mainHas, _, _, _, offHas = GetWeaponEnchantInfo()
		local has
		if slot == MAIN then has = mainHas else has = offHas end
		if Secret(has) then return nil end
		return has and true or false
	end
	local slots = Enum and Enum.WeaponSlot
	if not (slots and C_Item.GetWeaponEnchantInfo) then return nil end
	local ok, enchants = pcall(C_Item.GetWeaponEnchantInfo, slot == MAIN and slots.MainHand or slots.OffHand)
	if not ok or Secret(enchants) then return nil end
	for _, enchant in pairs(enchants or {}) do
		if Secret(enchant.hasEnchant) then return nil end
		if enchant.hasEnchant then return true end
	end
	return false
end

local WEAPON, FISHING_POLE = 2, 20 -- item class, weapon subclass
local function GlowWanted()
	if char.glow == nil then return isRogue end
	return char.glow
end

local UpdateGlow
-- poisons just run out (no event), so look every second, but only while the glow is wanted
local glowTicker
local function SyncGlowTicker()
	if GlowWanted() then
		if not glowTicker then glowTicker = C_Timer.NewTicker(1, function() UpdateGlow() end) end
	elseif glowTicker then
		glowTicker:Cancel(); glowTicker = nil
	end
end
function UpdateGlow()
	if not GlowWanted() then
		if glowing then SetAlarm(false) end
		return
	end
	local want = false
	for _, slot in ipairs({ MAIN, OFF }) do
		local item = GetInventoryItemID("player", slot)
		if Secret(item) then return end
		if item then
			local class, subclass = select(6, C_Item.GetItemInfoInstant(item))
			if subclass == FISHING_POLE and class == WEAPON then
				want = false
				break
			elseif class == WEAPON then -- not a shield or something held
				local coated = Coated(slot)
				if coated == nil then return end -- can't tell: leave the glow as it is
				if not coated then want = true end
			end
		end
	end
	if want == glowing then return end
	SetAlarm(want)
end

-- Moving ----------------------------------------------------------------------------------------------------------
local moving = false
local function StopMove()
	if not moving then return end
	moving = false
	bar:StopMovingOrSizing()
	bar:SetUserPlaced(false) -- the position is kept in OxUIDB
	local point, _, relPoint, x, y = bar:GetPoint()
	db.pos = { point, relPoint, x, y }
	Refresh()
end

local function StartMove()
	if InCombatLockdown() then return end
	GameTooltip:Hide()
	moving = true
	bar:StartMoving()
end
for _, f in ipairs({ bar, main }) do
	f:SetScript("OnDragStart", StartMove)
	f:SetScript("OnDragStop", StopMove)
end

main:SetScript("OnEnter", function(self)
	if moving then return end
	GameTooltip:SetOwner(self, list.onLeft and "ANCHOR_RIGHT" or "ANCHOR_LEFT") -- clear of the list
	GameTooltip:SetText(TITLE, A.C.amber[1], A.C.amber[2], A.C.amber[3])
	GameTooltip:AddLine("|cffffd100Click|r show or hide the list", 0.65, 0.85, 1)
	GameTooltip:AddLine("|cffffd100Drag|r move", 0.65, 0.85, 1)
	if isRogue then
		GameTooltip:AddLine("|cffffd100Hold Shift|r also list poisons you can make but don't have", 0.65, 0.85, 1)
	end
	GameTooltip:Show()
end)
main:SetScript("OnLeave", GameTooltip_Hide)

-- Events ----------------------------------------------------------------------------------------------------------
local events = CreateFrame("Frame")
do
	A.db.poisons = A.db.poisons or {}
	A.char.poisons = A.char.poisons or {}
	db, char = A.db.poisons, A.char.poisons
	-- The standalone Envenom, if still enabled, loads after OxUI: once every addon is in,
	-- take over its settings and hide its button.
	local login = CreateFrame("Frame")
	login:RegisterEvent("PLAYER_LOGIN")
	login:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		if not EnvenomBar then return end
		if not db.migrated then
			if EnvenomDB then db.pos, db.swap = EnvenomDB.pos, EnvenomDB.swap end
			if EnvenomCharDB and EnvenomCharDB.recipes then char.recipes = EnvenomCharDB.recipes end
			db.migrated = true
			if db.pos and not InCombatLockdown() then
				bar:ClearAllPoints()
				bar:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
			end
			Refresh()
		end
		if not InCombatLockdown() then A.Retire(EnvenomBar) end
		Print("built into OxUI now; you can disable the Envenom addon.")
	end)
	if db.pos then
		bar:ClearAllPoints()
		bar:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
	end
	bar:SetShown(isRogue)
	-- settings window: glow switch, size
	function A.PoisonGlow(v)
		if v == nil then return GlowWanted() end
		char.glow = v
		SyncGlowTicker()
		UpdateGlow()
	end
	function A.PoisonScale(v)
		scaleLater = InCombatLockdown()   -- the button is locked: once combat ends
		if scaleLater then return end
		bar:SetScale((v or A.Tune("poi.scale")) / 100)
	end
	A.PoisonScale()
	-- the shared move mode too (dragging the button itself still works)
	A.RegisterMover({
		key = "poisons", label = TITLE, target = bar,
		onUnlock = function() if not InCombatLockdown() then bar:Show() end end,
		onLock = function() Refresh() end,
		place = function()
			bar:ClearAllPoints()
			if db.pos then bar:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
			else bar:SetPoint("CENTER", 0, -120) end
			Refresh()
		end,
		save = function(p) db.pos = { p[1], p[3], p[4], p[5] } end,
		reset = function() db.pos = nil end,
	})
	SyncGlowTicker()
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_DISABLED",
						 "PLAYER_REGEN_ENABLED", "MODIFIER_STATE_CHANGED", "TRADE_SKILL_SHOW",
						 "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "ITEM_DATA_LOAD_RESULT" }) do
		events:RegisterEvent(e)
	end
	events:RegisterUnitEvent("UNIT_AURA", "player")   -- elixirs greyed while active
	Refresh()
end
events:SetScript("OnEvent", function(self, event, arg)
	if event == "PLAYER_REGEN_ENABLED" and scaleLater then A.PoisonScale() end
	if event == "PLAYER_REGEN_DISABLED" then
		StopMove() -- last moment before the button locks in place
	elseif event == "TRADE_SKILL_CLOSE" then
		windowOpen = false
	elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
		if event == "TRADE_SKILL_SHOW" then windowOpen = true end
		ReadWindow() -- remember what you can make
	elseif event == "ITEM_DATA_LOAD_RESULT" then
		-- items asked for by the scan have arrived: look once more, half a second later
		if itemsLoading and not self.pendingScan then
			self.pendingScan = true
			C_Timer.After(0.5, function()
				self.pendingScan = nil
				itemsLoading = false
				Refresh()
			end)
		end
	elseif event == "UNIT_AURA" then
		UpdateCounts()
	elseif event == "MODIFIER_STATE_CHANGED" then
		if arg == "LSHIFT" or arg == "RSHIFT" then CheckCraft() end
	elseif event ~= "PLAYER_REGEN_ENABLED" or dirty then
		Refresh()
	end
end)

function A.PoisonCommand(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "swap" then
		db.swap = not db.swap
		Refresh()
		local left, right = Hands()
		Print(("Left-click: %s. Right-click: %s.%s"):format(HandName(left), HandName(right),
			InCombatLockdown() and " Takes effect after combat." or ""))
	elseif msg == "reset" then
		if InCombatLockdown() then return Print("Can't move the button in combat.") end
		db.pos = nil
		bar:ClearAllPoints()
		bar:SetPoint("CENTER", 0, -120)
		Refresh()
	else
		Print("/ox poisons swap: switch which click goes to which hand. /ox poisons reset: put the button back in the middle.")
	end
end
if not SlashCmdList.ENVENOM then
	SLASH_ENVENOM1 = "/envenom"
	SlashCmdList.ENVENOM = A.PoisonCommand
end
end

-- the whole button and its list, scaled
A.Tunable("Weapons & consumables", "poi.scale", "Button size", 100, 60, 180, 5, { fmt = A.PCT,
	live = function(v) if A.PoisonScale then A.PoisonScale(v) end end })

A.Module("poisons", function()
	if InCombatLockdown() then
		local w = CreateFrame("Frame")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); build() end)
	else
		build()
	end
end)
