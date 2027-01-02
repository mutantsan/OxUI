-- The Map tab's dungeon maps. The pictures in Media/Dungeons are from the DungeonJournal addon by
-- Exehn; whose they are: Media/Dungeons/CREDITS.txt.
local _, A = ...

local DIR = A.MEDIA .. "Dungeons\\"

-- One floor: a picture in a 1024 x 1024 file, w x h of it used. map: the game's own map of the
-- floor, with the same coordinates, if it has one. tiles: cut up, in the game's files.
local function game(map, file, name)   -- as big as the game's maps
	return { map = map, file = DIR .. file, w = 1002, h = 668, name = name }
end
local function own(file, name) return { file = DIR .. file, w = 1024, h = 683, name = name } end
local function tiles(map, file) return { map = map, tiles = "Interface\\WorldMap\\" .. file, w = 1002, h = 668 } end

local HYJAL = { own("HyjalSummitMap", "Hyjal Summit"), own("HyjalSummitUndergroveMap", "The Undergrove"),
	own("HyjalSummitEmeraldAntechamberMap", "Emerald Antechamber"),
	own("HyjalSummitDreamboundPinnacleMap", "Dreambound Pinnacle") }
local BARROW = { own("BarrowDeepsMap", "Barrow Deeps"), own("BarrowDeepsVordanaarPrisonMap", "Vor'danaar Prison"),
	own("BarrowDeepsShadowExpanseMap", "The Shadow Expanse") }

-- Things to look for, marked on a floor: { x, y, where }, 0-1 on the picture.
-- The Crest of Lordaeron starts a quest and is at one of these each run.
local LORDAERON = own("RuinsOfLordaeronMap")
LORDAERON.marks = { name = "Crest of Lordaeron", icon = 4504543,
	{ 0.671, 0.495, "Top of the tower, outside on the wall" },
	{ 0.560, 0.594, "Crypt, on the wall. Opening the door brings a banshee" },
	{ 0.376, 0.493, "Top of the tower, outside on the wall" },
	{ 0.433, 0.278, "Inside, on the floor by the stairs" },
	{ 0.348, 0.205, "Outside, on the north wall" },
}

-- by the instance's ID, or its English name where the ID isn't known
A.DUNGEON_MAPS = {
	["Hyjal Summit"] = HYJAL,
	["Barrow Deeps"] = BARROW,
	[33]   = { game(310, "ShadowfangKeep1Fresh"), game(316, "ShadowfangKeep7"), game(313, "ShadowfangKeep313Fresh"),
		game(315, "ShadowfangKeep6Fresh") },
	[34]   = { game(225, "TheStockade1") },
	[36]   = { game(291, "TheDeadmines1"), game(292, "TheDeadmines2") },
	[43]   = { game(279, "WailingCavernsFull") },
	[47]   = { game(301, "RazorfenKraul1") },
	[48]   = { game(221, "BlackFathomDeeps1"), game(222, "BlackFathomDeeps2"), game(223, "BlackFathomDeeps3") },
	[70]   = { game(230, "Uldaman1"), game(231, "Uldaman2") },
	[90]   = { game(226, "Gnomeregan1"), game(227, "Gnomeregan2"), game(228, "Gnomeregan3"), game(229, "Gnomeregan4") },
	[109]  = { own("SunkenTempleMap") },
	[129]  = { game(300, "RazorfenDowns1") },
	[189]  = { game(302, "ScarletMonastery1", "Graveyard"), game(303, "ScarletMonastery2", "Library"),
		game(304, "ScarletMonastery3", "Armory"), game(305, "ScarletMonastery4", "Cathedral") },
	[209]  = { own("ZulFarrakMap") },
	[229]  = { game(nil, "LowerBlackrockSpireEntrance", "Lower Spire"), game(nil, "LowerBlackrockSpire3", "Lower Spire"),
		game(nil, "LowerBlackrockSpire4", "Lower Spire"), game(nil, "LowerBlackrockSpireUrok", "Lower Spire"),
		game(nil, "LowerBlackrockSpire5", "Lower Spire"), game(nil, "LowerBlackrockSpire6", "Lower Spire"),
		own("UpperBlackrockSpireMap", "Upper Spire") },
	[230]  = { game(242, "BlackrockDepths1"), game(243, "BlackrockDepths2") },
	[249]  = { own("OnyxiasLairMap") },
	[289]  = { tiles(306, "ScholomanceOLD\\ScholomanceOLD1_"), tiles(307, "ScholomanceOLD\\ScholomanceOLD2_"),
		tiles(308, "ScholomanceOLD\\ScholomanceOLD3_"), tiles(309, "ScholomanceOLD\\ScholomanceOLD4_") },
	[329]  = { game(317, "Stratholme1", "Living side"), game(318, "Stratholme2", "Undead side") },
	[349]  = { game(280, "Maraudon1"), game(281, "Maraudon2") },
	[389]  = { game(213, "Ragefire1") },
	[429]  = { game(235, "DireMaul1", "North"), game(236, "DireMaul2", "West"), game(237, "DireMaul3", "West"),
		game(238, "DireMaul4", "West"), game(239, "DireMaul5", "East"), game(240, "DireMaul6", "East") },
	[2959] = { own("DalaranUnderbellyMap", "The Underbelly"), own("DalaranCityMap", "The city") },
	[2970] = { own("DrownedCityMap", "The Drowned City"), own("DrownedCityAtalByzalMap", "Atal'Byzal") },
	[2974] = { own("BlackmawHoldGroveMap", "Blackmaw Grove"), own("BlackmawHoldFesteringGrottoMap", "Festering Grotto"),
		own("BlackmawHoldFallenGroveMap", "Depths of the Fallen Grove"), own("BlackmawHoldEldersMap", "Depths of the Elders"),
		own("BlackmawHoldBurrowMap", "Depths of the Burrow"),
		own("BlackmawHoldForbiddenMagicMap", "Depths of Forbidden Magic") },
	[2994] = { own("AlcazPrisonMap"), own("AlcazPrisonMap2") },
	[2998] = { own("ExcavationSiteMap") },
	[2999] = { LORDAERON },
	[3001] = { own("ShapersTerraceMap") },
	[3039] = { own("KroldokMap") },
	[3065] = { own("HallOfThanesMap") },
}
