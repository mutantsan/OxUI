-- OxUI Poisons: the Envenom addon, built in and dressed in OxUI's look.
-- (Envenom:) a movable poison button. Click it to open or close a list of the poisons in your bags; left-click one to put it
-- on the main hand (left on the character sheet), right-click for the off hand.
-- Everything clicked is secure, so it works in combat; what the list holds can only change out of combat.

-- What the list can hold, in list order: poison families, ranks from best to worst, then sharpening stones.
local FAMILIES = {
    { 8928, 8927, 8926, 6950, 6949, 6947 },  -- Instant
    { 20844, 8985, 8984, 2893, 2892 },       -- Deadly
    { 10922, 10921, 10920, 10918 },          -- Wound
    { 3776, 3775 },                          -- Crippling
    { 9186, 6951, 5237 },                    -- Mind-numbing
    { 234444, 226374 },                      -- Occult
    { 217345 }, { 217346 }, { 217347 },      -- Sebacious, Numbing, Atrophic
    { 12404, stone = true },                 -- Dense Sharpening Stone
}
local _, A = ...

local ICON = "Interface\\Icons\\Ability_Poisons"
local MAIN, OFF = 16, 17
-- Sizes: icon, gap between icons, list padding, icons per row.
local SIZE, GAP, PAD, COLUMNS = 36, 6, 10, 4

local db   -- OxUIDB.poisons: pos, swap
local char -- OxUICharDB.poisons: recipes = { [poison item ID] = recipe ID }, as last seen in the Poisons window
local dirty = false -- the list must be redone once combat ends

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffffb84dOxUI|r poisons: " .. msg) end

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

local list = CreateFrame("Frame", "OxUIPoisonList", main, "SecureHandlerBaseTemplate")
list:SetFrameStrata("DIALOG")
Box(list)
list:Hide()
list.empty = list:CreateFontString(nil, "OVERLAY")
list.empty:SetFont(A.FONT_BODY, 11, "")
list.empty:SetTextColor(0.85, 0.85, 0.75)
list.empty:SetPoint("CENTER")
list.empty:SetText("No poisons")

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
    b.count:SetFont(A.FONT_BODY, 12, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -3, 3)
    b.rank = text:CreateFontString(nil, "OVERLAY")
    b.rank:SetFont(A.FONT_BODY, 10, "OUTLINE")
    b.rank:SetPoint("TOPLEFT", 4, -3)
    b.rank:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
    b:SetScript("OnEnter", PoisonTip)
    b:SetScript("OnLeave", GameTooltip_Hide)
    buttons[i] = b
    return b
end

local function UpdateCounts()
    for _, b in ipairs(buttons) do
        local n = b.id and Count(b.id)
        if n then
            b.count:SetText(n)
            b.icon:SetDesaturated(n == 0)
        end
    end
end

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
    if IsShiftKeyDown() and char.recipes then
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

    local left, right = Hands()
    for i, poison in ipairs(found) do
        local b = PoisonButton(i)
        b.id = poison.id
        b.icon:SetTexture(C_Item.GetItemIconByID(poison.id) or ICON)
        b.rank:SetText(poison.showRank and poison.rank or "")
        -- Use the poison, then the weapon slot it goes on.
        b:SetAttribute("*macrotext1", "/use item:" .. poison.id .. "\n/use " .. left)
        b:SetAttribute("*macrotext2", "/use item:" .. poison.id .. "\n/use " .. right)
        b:ClearAllPoints()
        local col, row = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
        b:SetPoint("TOPLEFT", PAD + col * (SIZE + GAP), -PAD - row * (SIZE + GAP))
        b:Show()
    end
    for i = #found + 1, #buttons do
        buttons[i].id = nil
        buttons[i]:Hide()
    end
    UpdateCounts()

    list.empty:SetShown(#found == 0)
    local cols, rows = math.min(#found, COLUMNS), math.ceil(#found / COLUMNS)
    if #found == 0 then
        list:SetSize(96, 32)
    else
        list:SetSize(PAD * 2 + cols * (SIZE + GAP) - GAP, PAD * 2 + rows * (SIZE + GAP) - GAP)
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
local function UpdateGlow()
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
    GameTooltip:SetText("Poisons", A.C.amber[1], A.C.amber[2], A.C.amber[3])
    GameTooltip:AddLine("|cffffd100Click|r show or hide your poisons", 0.65, 0.85, 1)
    GameTooltip:AddLine("|cffffd100Drag|r move", 0.65, 0.85, 1)
    GameTooltip:AddLine("|cffffd100Hold Shift|r also list poisons you can make but don't have", 0.65, 0.85, 1)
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
    bar:Show()
    -- the shared move mode too (dragging the button itself still works)
    A.RegisterMover({
        key = "poisons", label = "Poisons", target = bar,
        place = function()
            bar:ClearAllPoints()
            if db.pos then bar:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
            else bar:SetPoint("CENTER", 0, -120) end
            Refresh()
        end,
        save = function(p) db.pos = { p[1], p[3], p[4], p[5] } end,
        reset = function() db.pos = nil end,
    })
    C_Timer.NewTicker(1, UpdateGlow) -- poisons also just run out, so look every second
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_DISABLED",
                         "PLAYER_REGEN_ENABLED", "MODIFIER_STATE_CHANGED", "TRADE_SKILL_SHOW",
                         "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE" }) do
        events:RegisterEvent(e)
    end
    Refresh()
end
events:SetScript("OnEvent", function(self, event, arg)
    if false then
    elseif event == "PLAYER_REGEN_DISABLED" then
        StopMove() -- last moment before the button locks in place
    elseif event == "TRADE_SKILL_CLOSE" then
        windowOpen = false
    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
        if event == "TRADE_SKILL_SHOW" then windowOpen = true end
        ReadWindow() -- remember what you can make
    elseif event == "MODIFIER_STATE_CHANGED" then
        if (arg == "LSHIFT" or arg == "RSHIFT") and not InCombatLockdown() then
            Refresh()
        end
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

A.Module("poisons", function()
    local _, class = UnitClass("player")
    if class ~= "ROGUE" then return end -- only rogues can use poisons
    if InCombatLockdown() then
        local w = CreateFrame("Frame")
        w:RegisterEvent("PLAYER_REGEN_ENABLED")
        w:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); build() end)
    else
        build()
    end
end)
