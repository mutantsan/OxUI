-- OxUI Gather: a highlight on the herb or ore node in front of you. Blizzard's
-- soft interact picks the gatherable object you face and gives it a nameplate
-- ("softinteract"); on a herb or ore node OxUI hangs a pulsing glow with the
-- profession's icon on it, green for herbs, copper for ores. Addons can't draw
-- on world objects otherwise, so only that one node lights up, within the
-- soft-interact reach (the client caps it at 15 yards).

local _, A = ...

local function secret(v) return issecretvalue and issecretvalue(v) end
local function readable(v) return v ~= nil and not secret(v) end
local function flag(fn, ...)
	local ok, v = pcall(fn, ...)
	if ok and readable(v) then return v end
end

local HERBS = {}
for _, n in ipairs({ "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal", "Briarthorn", "Stranglekelp",
	"Bruiseweed", "Wild Steelbloom", "Grave Moss", "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn",
	"Khadgar's Whisker", "Wintersbite", "Firebloom", "Purple Lotus", "Arthas' Tears", "Sungrass",
	"Blindweed", "Ghost Mushroom", "Gromsblood", "Golden Sansam", "Dreamfoil", "Mountain Silversage",
	"Plaguebloom", "Icecap", "Black Lotus", "Bloodthistle", "Swiftthistle" }) do HERBS[n] = true end

local function nodeKind(name)
	if type(name) ~= "string" or secret(name) then return end
	if HERBS[name] then return "herb" end
	-- every ore node ends like this: Copper Vein, Mithril Deposit, Ooze Covered Silver Vein...
	if name:find(" Vein$") or name:find(" Deposit$") then return "ore" end
end

local KIND = {
	herb = { icon = "Interface\\Icons\\Trade_Herbalism", r = 0.45, g = 0.95, b = 0.35 },
	ore  = { icon = "Interface\\Icons\\Trade_Mining",    r = 1.00, g = 0.62, b = 0.25 },
}

local function glowFor(plate)
	if plate.oxGlow then return plate.oxGlow end
	local g = CreateFrame("Frame", nil, plate)
	g:SetSize(30, 30)
	g:SetScale((A.db.gatherSize or 100) / 100)
	g:SetPoint("BOTTOM", plate, "CENTER", 0, 4)
	g:SetFrameLevel(plate:GetFrameLevel() + 30)

	g.icon = g:CreateTexture(nil, "ARTWORK")
	g.icon:SetSize(22, 22)
	g.icon:SetPoint("CENTER")
	g.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local edge = A.Frame(g, 8, true)
	edge:SetPoint("TOPLEFT", g.icon, -1, 1)
	edge:SetPoint("BOTTOMRIGHT", g.icon, 1, -1)
	g.edge = edge

	-- the glow: Blizzard's action-button glow border, pulsing
	g.glow = g:CreateTexture(nil, "OVERLAY")
	g.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	g.glow:SetBlendMode("ADD")
	g.glow:SetSize(58, 58)
	g.glow:SetPoint("CENTER")
	local pulse = g.glow:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local a = pulse:CreateAnimation("Alpha")
	a:SetFromAlpha(0.35); a:SetToAlpha(1); a:SetDuration(0.7); a:SetSmoothing("IN_OUT")
	local sc = pulse:CreateAnimation("Scale")
	sc:SetScaleFrom(0.85, 0.85); sc:SetScaleTo(1.15, 1.15); sc:SetDuration(0.7); sc:SetSmoothing("IN_OUT")
	g.pulse = pulse

	-- a gentle bob so it catches the eye
	local bob = g:CreateAnimationGroup()
	bob:SetLooping("BOUNCE")
	local t = bob:CreateAnimation("Translation")
	t:SetOffset(0, 4); t:SetDuration(0.9); t:SetSmoothing("IN_OUT")
	g.bob = bob

	g:Hide()
	plate.oxGlow = g
	return g
end

-- Blizzard's own soft-target icon (the bare pickaxe / herb above the node):
-- ours replaces it on herbs and ores; other objects keep theirs. It lives on
-- the plate's unit frame; if this client draws it elsewhere, the icon CVar
-- for game objects is switched off instead.
-- Every game setting changed here is saved first (A.db.gatherSaved) and put
-- back at login once the part is switched off.
local function setCVar(name, value)
	if not (C_CVar and C_CVar.SetCVar and C_CVar.GetCVar) then return end
	A.db.gatherSaved = A.db.gatherSaved or {}
	if A.db.gatherSaved[name] == nil then
		local ok, cur = pcall(C_CVar.GetCVar, name)
		-- already at our value (set by an older OxUI that kept no copy): keep Blizzard's default
		if ok and cur == value and C_CVar.GetCVarDefault then
			local okD, def = pcall(C_CVar.GetCVarDefault, name)
			if okD and def ~= nil then cur = def end
		end
		if ok and cur ~= nil then A.db.gatherSaved[name] = cur end
	end
	pcall(C_CVar.SetCVar, name, value)
end

local restore = CreateFrame("Frame")
restore:RegisterEvent("PLAYER_LOGIN")
restore:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	local saved = A.db and A.db.gatherSaved
	if not saved or A.db.modules.gather then return end
	for name, v in pairs(saved) do pcall(C_CVar.SetCVar, name, v) end
	A.db.gatherSaved = nil
end)

local iconCVarOff = false
local function blizzIcon(plate, show)
	local uf = plate.UnitFrame
	local st = uf and (uf.SoftTargetFrame or uf.softTargetFrame)
	if st then
		pcall(st.SetAlpha, st, show and 1 or 0)
	elseif not show and not iconCVarOff and C_CVar and C_CVar.SetCVar then
		iconCVarOff = true
		setCVar("SoftTargetIconGameObject", "0")
	end
end

local function markNode(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
	local ok, name = pcall(UnitName, unit)
	local kind = ok and nodeKind(name)
	if not kind then
		if plate.oxGlow then plate.oxGlow:Hide() end
		blizzIcon(plate, true)
		return
	end
	blizzIcon(plate, false)
	local g, k = glowFor(plate), KIND[kind]
	g:SetScale((A.db.gatherSize or 100) / 100)
	g.icon:SetTexture(k.icon)
	g.glow:SetVertexColor(k.r, k.g, k.b)
	g.edge:SetBackdropBorderColor(k.r, k.g, k.b, 1)
	g:Show()
	g.pulse:Play(); g.bob:Play()
end

local function unmark(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if plate and plate.oxGlow then
		plate.oxGlow.pulse:Stop(); plate.oxGlow.bob:Stop(); plate.oxGlow:Hide()
		blizzIcon(plate, true)   -- plates are reused for other units
	end
end

-- how far soft interact reaches for objects (the client caps it at 15 yards)
function A.SetGatherRange(yards)
	setCVar("SoftTargetInteractRange", tostring(yards or 15))
end

A.Module("gather", function()
	if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
	-- soft interact on, with a nameplate for the object (Blizzard's own settings)
	setCVar("SoftTargetInteract", "3")
	setCVar("SoftTargetNameplateInteract", "1")
	A.SetGatherRange(A.db.gatherRange)
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("NAME_PLATE_UNIT_ADDED")
	ev:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	pcall(ev.RegisterEvent, ev, "PLAYER_SOFT_INTERACT_CHANGED")
	ev:SetScript("OnEvent", function(_, e, unit)
		if e == "NAME_PLATE_UNIT_REMOVED" then unmark(unit) return end
		if e == "PLAYER_SOFT_INTERACT_CHANGED" then
			C_Timer.After(0, function() pcall(markNode, "softinteract") end)
			return
		end
		-- objects only: a creature named like a herb is not one
		if flag(UnitExists, unit) and flag(UnitIsPlayer, unit) then return end
		pcall(markNode, unit)
	end)
end)
