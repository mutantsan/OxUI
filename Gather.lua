-- OxUI Gather: a highlight on the herb, ore node, chest or quest object in
-- front of you (quest objects only while an unfinished objective needs them). Blizzard's
-- soft interact picks the gatherable object you face and gives it a nameplate
-- ("softinteract"); on those OxUI hangs a framed icon: the
-- profession's, or one of your choice for quests. Addons can't draw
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

-- treasure: Battered Chest, Waterlogged Footlocker, Buccaneer's Strongbox...
local CHESTS = { "Chest", "Footlocker", "Strongbox", "Lockbox", "Coffer" }
local function isChestName(name)
	if type(name) ~= "string" or secret(name) then return false end
	for _, word in ipairs(CHESTS) do
		if name == word or name:find(" " .. word .. "$") then return true end
	end
	return false
end

local KIND = {
	herb = { icon = "Interface\\Icons\\Trade_Herbalism" },
	ore  = { icon = "Interface\\Icons\\Trade_Mining" },
	chest = { icon = "Interface\\Icons\\INV_Box_02" },
}

-- what marks a quest object, to choose from in the settings
A.GATHER_QUEST_ICONS = {
	{ "INV_Misc_Bag_08", "Satchel" },
	{ "INV_Misc_Bag_10", "Pouch" },
	{ "INV_Box_01", "Box" },
	{ "INV_Crate_01", "Crate" },
	{ "INV_Misc_Note_01", "Note" },
	{ "INV_Misc_Spyglass_02", "Spyglass" },
}
function A.GatherQuestIcon() return A.db.gatherQuestIcon or A.GATHER_QUEST_ICONS[1][1] end

---------------------------------------------------------------------------
-- Is this object wanted by a quest in your log? Asked four ways, since not
-- every one knows every object: the client itself, the object's tooltip, the
-- text of your unfinished objectives, and Questie.
---------------------------------------------------------------------------
local function byClient(unit)
	return C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest and flag(C_QuestLog.UnitIsRelatedToActiveQuest, unit) == true
end

local function byTooltip(unit)
	local types = Enum and Enum.TooltipDataLineType
	if not (types and C_TooltipInfo and C_TooltipInfo.GetUnit) then return false end
	local data = flag(C_TooltipInfo.GetUnit, unit)
	for _, line in ipairs(data and readable(data.lines) and data.lines or {}) do
		local t = line.type
		if readable(t) and (t == types.QuestObjective or t == types.QuestTitle) then return true end
	end
	return false
end

-- "Speargrass: 2/8" while the 8 aren't there yet
local function byObjective(_, name)
	if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo and C_QuestLog.GetQuestObjectives) then return false end
	name = name:lower()
	if #name < 4 then return false end
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local q = C_QuestLog.GetInfo(i)
		if q and not q.isHeader and readable(q.questID) then
			for _, o in ipairs(C_QuestLog.GetQuestObjectives(q.questID) or {}) do
				if readable(o.text) and readable(o.finished) and not o.finished and o.text:lower():find(name, 1, true) then return true end
			end
		end
	end
	return false
end

local function byQuestie(_, _, guid)
	local id = guid and guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	if not (id and QuestieLoader and Questie and Questie.started) then return false end
	local tips = QuestieLoader:ImportModule("QuestieTooltips")
	for _, t in pairs(tips and tips.lookupByKey and tips.lookupByKey["o_" .. id] or {}) do
		local o = t.objective   -- none: the object only starts a quest
		if o and not (o.Needed and o.Collected and o.Collected >= o.Needed) then return true end
	end
	return false
end

local ASK = { { "client", byClient }, { "tooltip", byTooltip }, { "objective text", byObjective }, { "Questie", byQuestie } }

local function isObject(unit, guid)
	if guid then return guid:find("^GameObject") ~= nil end
	return UnitIsGameObject ~= nil and flag(UnitIsGameObject, unit) == true
end

local function questKind(unit, name)
	if A.db.gatherQuest == false or not readable(name) then return end
	local guid = flag(UnitGUID, unit)
	if not isObject(unit, guid) then return end   -- quest creatures are the nameplates' business
	for _, a in ipairs(ASK) do
		local ok, yes = pcall(a[2], unit, name, guid)
		if ok and yes then return "quest" end
	end
end

local function chestKind(unit, name)
	if A.db.gatherChest == false or not isChestName(name) then return end
	if isObject(unit, flag(UnitGUID, unit)) then return "chest" end   -- not a mimic
end

-- /ox gather: what is known about the object in front of you
function A.GatherDebug()
	local unit = "softinteract"
	local name, guid = flag(UnitName, unit), flag(UnitGUID, unit)
	if not name then A.Print("nothing in front of you to interact with") return end
	A.Print(name .. "  " .. tostring(guid) .. "  object: " .. tostring(isObject(unit, guid)) .. "  node: " .. (nodeKind(name) or "no")
		.. "  chest: " .. (isChestName(name) and "yes" or "no"))
	for _, a in ipairs(ASK) do
		local ok, yes = pcall(a[2], unit, name, guid)
		print("  quest by " .. a[1] .. ": " .. (ok and (yes and "yes" or "no") or ("error, " .. tostring(yes))))
	end
	print("  nameplate: " .. (C_NamePlate.GetNamePlateForUnit(unit) and "yes" or "no"))
end

local function glowFor(plate)
	if plate.oxGlow then return plate.oxGlow end
	local g = CreateFrame("Frame", nil, plate)
	g:SetSize(30, 30)
	g:SetScale((A.db.gatherSize or 100) / 100)
	g:SetPoint("BOTTOM", plate, "CENTER", 0, 4)
	g:SetFrameLevel(plate:GetFrameLevel() + 30)

	local bg = g:CreateTexture(nil, "BACKGROUND")
	bg:SetSize(22, 22)
	bg:SetPoint("CENTER")
	bg:SetColorTexture(A.C.umber[1], A.C.umber[2], A.C.umber[3], 0.9)
	g.icon = g:CreateTexture(nil, "ARTWORK")
	g.icon:SetSize(22, 22)
	g.icon:SetPoint("CENTER")
	g.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	-- the same frame as every OxUI window, in your style's color
	A.Wrap(g, g.icon, 12)

	g:Hide()
	plate.oxGlow = g
	return g
end

-- Blizzard's own soft-target icon (the bare pickaxe / herb above the node):
-- ours replaces it on what we mark; other objects keep theirs. It lives on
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

local function paint(plate, kind)
	local g = glowFor(plate)
	g:SetScale((A.db.gatherSize or 100) / 100)
	g.icon:SetTexture(kind == "quest" and "Interface\\Icons\\" .. A.GatherQuestIcon() or KIND[kind].icon)
	g:Show()
end

local function markNode(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
	local ok, name = pcall(UnitName, unit)
	local kind = ok and (nodeKind(name) or questKind(unit, name) or chestKind(unit, name))
	if not kind then
		if plate.oxGlow then plate.oxGlow:Hide() end
		blizzIcon(plate, true)
		return
	end
	blizzIcon(plate, false)
	A.plateScale = plate:GetEffectiveScale()   -- for the previews
	paint(plate, kind)
end

-- One mark of each kind beside the settings window, at the size they have in the world.
local SAMPLES = { { "herb", "Peacebloom" }, { "ore", "Copper Vein" }, { "chest", "Battered Chest" }, { "quest", "Quest object" } }
local preview = A.SidePreview(function(f)
	f.plates = {}
	for i, sample in ipairs(SAMPLES) do
		local p = CreateFrame("Frame", nil, f)
		p:SetSize(130, 10)
		local name = p:CreateFontString(nil, "OVERLAY")
		name:SetFont(A.FONT_BODY, A.FS(12), "OUTLINE")
		name:SetPoint("TOP", p, "CENTER", 0, -4)
		name:SetText(sample[2])
		name:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		f.plates[i] = p
	end
end, function(f)
	local step = 40 + 45 * (A.db.gatherSize or 100) / 100   -- room for the frame
	for i, sample in ipairs(SAMPLES) do
		local p = f.plates[i]
		p:SetScale(A.PlateScaleIn(f))
		p:ClearAllPoints()
		p:SetPoint("LEFT", f, "LEFT", 0, ((#SAMPLES + 1) / 2 - i) * step)
		paint(p, sample[1])
	end
end)
A.PreviewGather = preview.toggle

-- the size slider moved
function A.GatherResize()
	preview.refresh()
	if A.GatherRefresh then A.GatherRefresh() end
end

local function unmark(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if plate and plate.oxGlow then
		plate.oxGlow:Hide()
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
	ev:RegisterEvent("QUEST_LOG_UPDATE")
	-- the object in front of you may have become wanted, or no longer be
	local pending
	function A.GatherRefresh()
		if pending then return end
		pending = true
		C_Timer.After(0.1, function()
			pending = false
			if flag(UnitExists, "softinteract") then pcall(markNode, "softinteract") end
		end)
	end
	ev:SetScript("OnEvent", function(_, e, unit)
		if e == "QUEST_LOG_UPDATE" then A.GatherRefresh() return end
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
