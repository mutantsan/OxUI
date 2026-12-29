-- Biomes: the kinds of area some gear has a bonus in ("in Snowy areas"). The game has no
-- call for them; to its own data a biome is a group of areas, listed here.
-- From the client's tables (build 1.60.1.71619: AreaGroupMember, AreaTable), area groups
-- 9161 to 9165, 9097, 9202, 9324 and 9326. Volcanic, named on items, has no areas yet.

local _, A = ...

-- in the order they are shown
local BIOMES = {
	{ key = "forest",    name = "Forest and Grassland",     icon = "Achievement_Zone_ElwynnForest" },
	{ key = "swamp",     name = "Marsh and Swamp",          icon = "Achievement_Zone_SwampSorrows_01" },
	{ key = "wasteland", name = "Wasteland",                icon = "Achievement_Zone_BlastedLands_01" },
	{ key = "desert",    name = "Desert",                   icon = "Achievement_Zone_Tanaris_01" },
	{ key = "snowy",     name = "Snowy",                    icon = "Achievement_Zone_DunMorogh" },
	{ key = "mountain",  name = "Mountainous",              icon = "Achievement_Zone_ThousandNeedles_01" },
	{ key = "haunted",   name = "Haunted",                  icon = "Achievement_Zone_TirisfalGlades_01" },
	{ key = "cave",      name = "Cavernous or Underground", icon = "Trade_Mining" },
	{ key = "city",      name = "Strongholds and Cities",   icon = "Achievement_Zone_Ironforge" },
}

-- zones, dungeons and battlegrounds, by area ID
local AREAS = {
	[1] = "forest snowy mountain", -- Dun Morogh
	[3] = "wasteland desert mountain", -- Badlands
	[4] = "wasteland desert", -- Blasted Lands
	[8] = "forest swamp haunted", -- Swamp of Sorrows
	[10] = "forest haunted", -- Duskwood
	[11] = "forest swamp", -- Wetlands
	[12] = "forest", -- Elwynn Forest
	[14] = "wasteland desert", -- Durotar
	[15] = "forest swamp", -- Dustwallow Marsh
	[16] = "forest mountain", -- Azshara
	[17] = "wasteland desert mountain", -- The Barrens
	[25] = "mountain city", -- Blackrock Mountain
	[28] = "forest wasteland haunted", -- Western Plaguelands
	[33] = "forest mountain", -- Stranglethorn Vale
	[36] = "snowy mountain", -- Alterac Mountains
	[38] = "forest mountain", -- Loch Modan
	[40] = "forest wasteland", -- Westfall
	[41] = "wasteland mountain haunted", -- Deadwind Pass
	[44] = "forest mountain", -- Redridge Mountains
	[45] = "forest mountain", -- Arathi Highlands
	[46] = "wasteland mountain", -- Burning Steppes
	[47] = "forest mountain", -- The Hinterlands
	[51] = "wasteland mountain", -- Searing Gorge
	[85] = "forest wasteland haunted", -- Tirisfal Glades
	[130] = "forest wasteland haunted", -- Silverpine Forest
	[139] = "forest wasteland haunted", -- Eastern Plaguelands
	[141] = "forest", -- Teldrassil
	[148] = "forest swamp", -- Darkshore
	[209] = "forest haunted city", -- Shadowfang Keep
	[215] = "forest mountain", -- Mulgore
	[267] = "forest mountain", -- Hillsbrad Foothills
	[331] = "forest", -- Ashenvale
	[357] = "forest swamp", -- Feralas
	[361] = "forest wasteland haunted", -- Felwood
	[400] = "desert mountain", -- Thousand Needles
	[405] = "wasteland desert", -- Desolace
	[406] = "forest mountain", -- Stonetalon Mountains
	[440] = "wasteland desert", -- Tanaris
	[490] = "forest swamp", -- Un'Goro Crater
	[491] = "wasteland city", -- Razorfen Kraul
	[493] = "forest", -- Moonglade
	[616] = "forest mountain", -- Mount Hyjal
	[618] = "forest snowy mountain", -- Winterspring
	[717] = "cave city", -- The Stockade
	[718] = "swamp cave", -- Wailing Caverns
	[719] = "city", -- Blackfathom Deeps
	[721] = "cave city", -- Gnomeregan
	[722] = "wasteland haunted city", -- Razorfen Downs
	[796] = "haunted city", -- Scarlet Monastery
	[1176] = "wasteland desert haunted city", -- Zul'Farrak
	[1337] = "desert cave city", -- Uldaman
	[1377] = "wasteland desert", -- Silithus
	[1477] = "swamp haunted city", -- The Temple of Atal'Hakkar
	[1497] = "wasteland haunted cave city", -- Undercity
	[1519] = "forest city", -- Stormwind City
	[1537] = "cave city", -- Ironforge
	[1581] = "cave city", -- The Deadmines
	[1583] = "cave city", -- Blackrock Spire
	[1584] = "cave city", -- Blackrock Depths
	[1637] = "wasteland desert city", -- Orgrimmar
	[1638] = "mountain city", -- Thunder Bluff
	[1657] = "forest city", -- Darnassus
	[1977] = "forest haunted city", -- Zul'Gurub
	[2017] = "wasteland haunted city", -- Stratholme
	[2057] = "haunted city", -- Scholomance
	[2100] = "swamp haunted cave", -- Maraudon
	[2159] = "cave", -- Onyxia's Lair
	[2437] = "cave", -- Ragefire Chasm
	[2557] = "forest haunted city", -- Dire Maul
	[2597] = "forest snowy mountain", -- Alterac Valley
	[2677] = "cave city", -- Blackwing Lair
	[2717] = "cave", -- Molten Core
	[3277] = "forest city", -- Warsong Gulch
	[3358] = "forest mountain", -- Arathi Basin
	[3428] = "desert city", -- Ahn'Qiraj
	[3429] = "desert city", -- Ruins of Ahn'Qiraj
	[3456] = "haunted city", -- Naxxramas
	[3478] = "desert city", -- Gates of Ahn'Qiraj
	[16076] = "desert city", -- Temple of Ahn'Qiraj
	[16394] = "haunted city", -- Naxxramas
	[16544] = "city", -- City of Dalaran
	[16550] = "swamp haunted city", -- The Drowned City
	[16554] = "forest mountain cave city", -- Blackmaw Hold
	[16560] = "city", -- City of Dalaran
	[16591] = "forest swamp", -- Riverglades
	[16593] = "forest mountain", -- Zephras Isle
	[16597] = "forest mountain", -- Hyjal Summit
	[16603] = "forest city", -- Warsong Gulch
	[16606] = "forest", -- Darkspear Islands
	[16611] = "wasteland haunted city", -- Ruins of Lordaeron
	[16620] = "cave city", -- Alcaz Prison
	[16651] = "forest wasteland haunted", -- Shen'dralas
	[16667] = "forest swamp", -- The Shaper's Terrace
	[16732] = "forest swamp", -- Excavation Site: Wetlands
	[16756] = "forest haunted city", -- Ruins of Gilneas
	[16842] = "forest mountain city", -- Krol'dok Stronghold
	[16870] = "forest mountain", -- Archimonde's Fall
	[16871] = "cave", -- The Barrow Deeps
	[16919] = "haunted cave city", -- The Hall of Thanes
	[17065] = "forest haunted city", -- Gilneas
	[17191] = "haunted city", -- Manor Mistmantle
}

-- places inside one of those that add biomes of their own: area ID = { the zone, biomes }
local PLACES = {
	[35] = { 33, "forest city" }, -- Booty Bay, Stranglethorn Vale
	[489] = { 357, "forest" }, -- Thalanaar, Feralas
	[976] = { 440, "city" }, -- Gadgetzan, Tanaris
	[2255] = { 618, "city" }, -- Everlook, Winterspring
	[16558] = { 16544, "city" }, -- Dalaran, City of Dalaran
	[16587] = { 16597, "snowy" }, -- Southern Peaks, Hyjal Summit
	[16590] = { 16597, "haunted" }, -- Verdant Labyrinth, Hyjal Summit
	[16638] = { 16593, "forest city" }, -- Valanaar, Zephras Isle
	[16805] = { 16597, "swamp haunted cave" }, -- The Undergrove, Hyjal Summit
	[17179] = { 16871, "snowy cave" }, -- Shimmering Cavern, The Barrow Deeps
	[17180] = { 16871, "haunted cave" }, -- The Barrow Deeps, The Barrow Deeps
	[17181] = { 16871, "wasteland cave city" }, -- Vor'danar Prison, The Barrow Deeps
	[17182] = { 16871, "wasteland cave city" }, -- Vault of Chains, The Barrow Deeps
	[17183] = { 16871, "forest swamp" }, -- Blackmaw Den, The Barrow Deeps
	[17184] = { 16871, "snowy cave city" }, -- Seat of the Raven, The Barrow Deeps
	[17185] = { 16871, "forest swamp" }, -- Fungi Forest, The Barrow Deeps
	[17186] = { 16871, "snowy cave" }, -- Lucent Grotto, The Barrow Deeps
	[17187] = { 16871, "swamp" }, -- Silken Hollow, The Barrow Deeps
	[17188] = { 16871, "forest swamp" }, -- Lair of the Seer, The Barrow Deeps
}

-- instances by map ID: their zone text is not always the area's name
local MAPS = {
	[30] = 2597, -- Alterac Valley
	[33] = 209, -- Shadowfang Keep
	[34] = 717, -- The Stockade
	[36] = 1581, -- The Deadmines
	[43] = 718, -- Wailing Caverns
	[47] = 491, -- Razorfen Kraul
	[48] = 719, -- Blackfathom Deeps
	[70] = 1337, -- Uldaman
	[90] = 721, -- Gnomeregan
	[109] = 1477, -- The Temple of Atal'Hakkar
	[129] = 722, -- Razorfen Downs
	[189] = 796, -- Scarlet Monastery
	[209] = 1176, -- Zul'Farrak
	[229] = 1583, -- Blackrock Spire
	[230] = 1584, -- Blackrock Depths
	[249] = 2159, -- Onyxia's Lair
	[289] = 2057, -- Scholomance
	[309] = 1977, -- Zul'Gurub
	[329] = 2017, -- Stratholme
	[349] = 2100, -- Maraudon
	[389] = 2437, -- Ragefire Chasm
	[409] = 2717, -- Molten Core
	[429] = 2557, -- Dire Maul
	[469] = 2677, -- Blackwing Lair
	[489] = 3277, -- Warsong Gulch
	[509] = 3429, -- Ruins of Ahn'Qiraj
	[529] = 3358, -- Arathi Basin
	[531] = 3428, -- Ahn'Qiraj
	[533] = 3456, -- Naxxramas
	[2921] = 16394, -- Naxxramas
	[2959] = 16544, -- City of Dalaran
	[2970] = 16550, -- The Drowned City
	[2974] = 16554, -- Blackmaw Hold
	[2981] = 16597, -- Hyjal Summit
	[2991] = 16593, -- Zephras Isle
	[2994] = 16620, -- Alcaz Prison
	[2996] = 16603, -- Warsong Gulch
	[2997] = 16606, -- Darkspear Islands
	[2998] = 16732, -- Excavation Site: Wetlands
	[2999] = 16611, -- Ruins of Lordaeron
	[3001] = 16667, -- The Shaper's Terrace
	[3005] = 17065, -- Gilneas
	[3039] = 16842, -- Krol'dok Stronghold
	[3049] = 16870, -- Archimonde's Fall
	[3052] = 16871, -- The Barrow Deeps
	[3065] = 16919, -- The Hall of Thanes
	[3109] = 17191, -- Manor Mistmantle
}

local function readable(s)
	return type(s) == "string" and s ~= "" and not (issecretvalue and issecretvalue(s))
end

-- names in the client's language
local zones, places
local function index()
	zones, places = {}, {}
	for id in pairs(AREAS) do
		local name = C_Map.GetAreaInfo(id)
		if name then zones[name] = id end
	end
	for id in pairs(PLACES) do
		local name = C_Map.GetAreaInfo(id)
		if name then places[name] = places[name] or {}; table.insert(places[name], id) end
	end
end

-- The biomes where you stand, a list of BIOMES entries (often several, sometimes none).
-- A place counts as its zone's biomes too, like the bonuses do.
function A.CurrentBiomes()
	if not zones then index() end
	local zone, sub = GetRealZoneText(), GetSubZoneText()
	local map = select(8, GetInstanceInfo())
	if issecretvalue and issecretvalue(map) then map = nil end
	local area = map and MAPS[map] or readable(zone) and zones[zone] or nil
	local keys = area and AREAS[area] or ""
	for _, id in ipairs(readable(sub) and places[sub] or {}) do
		local p = PLACES[id]
		if p[1] == area or (readable(zone) and C_Map.GetAreaInfo(p[1]) == zone) then keys = keys .. " " .. p[2] end
	end
	local list = {}
	keys = " " .. keys .. " "
	for _, b in ipairs(BIOMES) do
		if keys:find(" " .. b.key .. " ", 1, true) then list[#list + 1] = b end
	end
	return list
end
