-- OxUI class data for the Cooldowns panel (Cooldowns.lua): what each class's
-- top row, main timer and cooldown row show. Only data: no frames, no events.

local _, A = ...

local I = "Interface\\Icons\\"

-- Per class:
--   stance      show the active stance / aura / form first in the top row
--   stanceSpell name pattern of its spells: any of them stands for the whole reminder
--   stanceNeed  glow when no form is up (paladin aura, warrior stance)
--   blessings   paladin: blessings on you (special: up to 3, remembered)
--   poisons     rogue: poisons in the bags show on the consumables bar
--   groups      self-buffs: match = name patterns, cast = spells to remind with
--               (first known; the last one you had wins)
--   totems      shaman: the four totem slots
--   bar         main timer: kind "buff" (match/strip/icon/pulse) or "imbue"; sample: Preview's name
--   cds         main row: short cooldowns by spell name, in priority order
--   long        second row, larger: defensives, burst and other long cooldowns
--               (both only the start: the spell picker keeps each character's own rows)
-- A.REACTIVE: spells only usable for a moment (after a dodge, on a dying target);
-- they get an amber edge while they can be used.
A.REACTIVE = {
	["Overpower"] = true, ["Revenge"] = true, ["Riposte"] = true, ["Counterattack"] = true,
	["Mongoose Bite"] = true, ["Hammer of Wrath"] = true,
}

-- Added to every class's long row; each shows only when you have it.
A.RACIALS = { "Stoneform", "Escape Artist", "Perception", "Shadowmeld", "Blood Fury", "Berserking",
	"War Stomp", "Will of the Forsaken", "Cannibalize" }
A.LONG_ITEMS = { "slot:13", "slot:14", "auto:stone", "auto:heal", "auto:mana" }
-- auto: the first of these in your bags, best first
A.AUTO_ITEMS = {
	stone = { 19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509, 19007, 19006, 5511, 19005, 19004, 5512 },
	heal = { 13446, 223913, 3928, 1710, 223914, 287977, 18839, 929, 268883, 858, 287967, 268882, 118, 287966, 268881 },
	mana = { 13444, 13443, 6149, 18841, 3827, 3385, 287969, 2455, 287968 },
}

-- What goes on a weapon: poison families, ranks from best to worst, then oils and stones.
A.WEAPON_FAMILIES = {
	{ 8928, 8927, 8926, 6950, 6949, 6947 },  -- Instant
	{ 20844, 8985, 8984, 2893, 2892 },       -- Deadly
	{ 10922, 10921, 10920, 10918 },          -- Wound
	{ 3776, 3775 },                          -- Crippling
	{ 9186, 6951, 5237 },                    -- Mind-numbing
	{ 234444, 226374 },                      -- Occult
	{ 217345 }, { 217346 }, { 217347 },      -- Sebacious, Numbing, Atrophic
	{ 20749, 20750, 20746, 20744 },          -- Wizard Oil: Brilliant, plain, Lesser, Minor
	{ 20748, 20747, 20745 },                 -- Mana Oil: Brilliant, Lesser, Minor
	{ 23123 },                               -- Blessed Wizard Oil (undead)
	{ 3824 },                                -- Shadow Oil
	{ 3829 },                                -- Frost Oil
	{ 18262 },                               -- Elemental Sharpening Stone
	{ 12404, 7964, 2871, 2863, 2862 },       -- Sharpening Stone: Dense .. Rough
	{ 23122 },                               -- Consecrated Sharpening Stone (undead)
	{ 12643, 7965, 3241, 3240, 3239 },       -- Weightstone: Dense .. Rough
}
-- The poison families as "auto:poison1"...: the best rank of each you carry
A.POISON_FAMILIES = 9
for i = 1, A.POISON_FAMILIES do A.AUTO_ITEMS["poison" .. i] = A.WEAPON_FAMILIES[i] end

-- Consumables that leave a buff, known from the start; others are recognized or learned.
A.ELIXIRS = {
	13510, 13511, 13512, 13513,                    -- Flasks: Titans, Distilled Wisdom, Supreme Power, Chromatic Resistance
	13452, 9187, 13453, 9206,                      -- Mongoose, Greater Agility, Brute Force, Giants
	13454, 9155, 9264, 21546, 17708,               -- Greater Arcane, Arcane, Shadow Power, Greater Firepower, Frost Power
	13447, 9179, 20007, 20004,                     -- Sages, Greater Intellect, Mageblood, Major Troll's Blood
	13445, 8951, 3825, 9088,                       -- Superior Defense, Greater Defense, Fortitude, Gift of Arthas
}
A.FOOD = {
	20452, 13928, 13931, 18254, 21023, 12218,      -- Desert Dumplings, Grilled Squid, Nightfin Soup, Runn Tum, Chimaerok Chops, Monster Omelet
	18045, 13810, 13813, 21217, 21072, 13927,      -- Tender Wolf Steak, Blessed Sunfruit (+ Juice), Sagefish Delight, Smoked Sagefish, Glossy Mightfish
}

-- Buffs whose spell ID isn't the one you cast; others are learned (Cooldowns.lua).
A.BUFF_IDS = { ["Berserking"] = 26635 }

A.CLASS = {
	PALADIN = {
		stance = true, stanceSpell = " Aura$", stanceNeed = true,
		blessings = { "Might", "Kings", "Wisdom", "Salvation", "Light", "Sanctuary" },
		bar = { match = { "^Seal of " }, strip = "^Seal of ", sample = "Righteousness", icon = I .. "Spell_Holy_RighteousnessAura", pulse = true },
		cds = {
			"Holy Strike", "Judgement", "Hammer of Justice", "Consecration", "Exorcism",
			"Holy Shock", "Hammer of Wrath", "Holy Wrath",
		},
		long = {
			"Divine Shield", "Divine Protection", "Blessing of Protection", "Lay on Hands",
			"Divine Favor", "Repentance",
		},
	},
	WARRIOR = {
		stance = true, stanceSpell = " Stance$", stanceNeed = true,
		bar = { match = { "^Battle Shout$" }, sample = "Battle Shout", icon = I .. "Ability_Warrior_BattleShout", pulse = true },
		cds = {
			"Overpower", "Revenge", "Shield Slam", "Mortal Strike", "Bloodthirst", "Whirlwind",
			"Charge", "Intercept", "Pummel", "Shield Bash", "Taunt",
		},
		long = {
			"Bloodrage", "Berserker Rage", "Sweeping Strikes", "Death Wish", "Recklessness",
			"Last Stand", "Shield Wall", "Retaliation", "Intimidating Shout", "Disarm",
		},
	},
	ROGUE = {
		poisons = true,
		bar = { match = { "^Slice and Dice$" }, sample = "Slice and Dice", icon = I .. "Ability_Rogue_SliceDice" },
		cds = {
			"Kick", "Gouge", "Kidney Shot", "Riposte", "Ghostly Strike", "Feint", "Distract",
		},
		long = {
			"Evasion", "Sprint", "Vanish", "Blind", "Blade Flurry", "Adrenaline Rush", "Cold Blood",
			"Premeditation", "Preparation",
		},
	},
	HUNTER = {
		groups = {
			{ key = "aspect", match = { "^Aspect of " }, cast = { "Aspect of the Hawk", "Aspect of the Monkey" } },
			{ key = "trueshot", match = { "^Trueshot Aura$" }, cast = { "Trueshot Aura" } },
		},
		cds = {
			"Aimed Shot", "Multi-Shot", "Arcane Shot", "Concussive Shot", "Scatter Shot",
			"Counterattack", "Mongoose Bite", "Raptor Strike", "Disengage",
		},
		long = {
			"Rapid Fire", "Bestial Wrath", "Intimidation", "Wyvern Sting", "Feign Death",
			"Freezing Trap",
		},
	},
	MAGE = {
		groups = {
			{ key = "armor", match = { "^Frost Armor$", "^Ice Armor$", "^Mage Armor$" },
			  cast = { "Mage Armor", "Ice Armor", "Frost Armor" } },
			{ key = "int", match = { "^Arcane Intellect$", "^Arcane Brilliance$" }, cast = { "Arcane Intellect" } },
		},
		cds = {
			"Fire Blast", "Frost Nova", "Cone of Cold", "Counterspell", "Blink", "Blast Wave",
			"Ice Barrier", "Fire Ward", "Frost Ward",
		},
		long = {
			"Presence of Mind", "Arcane Power", "Combustion", "Cold Snap", "Ice Block", "Evocation",
		},
	},
	PRIEST = {
		groups = {
			{ key = "fort", match = { "Fortitude$" }, cast = { "Power Word: Fortitude" } },
			{ key = "inner", match = { "^Inner Fire$" }, cast = { "Inner Fire" } },
		},
		cds = {
			"Mind Blast", "Power Word: Shield", "Psychic Scream", "Silence", "Fade", "Holy Nova",
		},
		long = {
			"Inner Focus", "Power Infusion", "Desperate Prayer", "Fear Ward",
		},
	},
	WARLOCK = {
		groups = {
			{ key = "armor", match = { "^Demon Armor$", "^Demon Skin$" }, cast = { "Demon Armor", "Demon Skin" } },
		},
		cds = {
			"Shadowburn", "Conflagrate", "Howl of Terror", "Shadow Ward", "Soul Fire",
		},
		long = {
			"Death Coil", "Amplify Curse", "Fel Domination", "Curse of Doom", "Inferno",
		},
	},
	DRUID = {
		stance = true, stanceSpell = " Form$", stanceNeed = false,   -- caster form is a normal state
		groups = {
			{ key = "motw", match = { "of the Wild$" }, cast = { "Mark of the Wild" } },
		},
		cds = {
			"Bash", "Feral Charge", "Tiger's Fury", "Faerie Fire (Feral)", "Enrage", "Swiftmend",
			"Barkskin",
		},
		long = {
			"Frenzied Regeneration", "Dash", "Innervate", "Nature's Swiftness", "Rebirth",
			"Hurricane", "Tranquility", "Challenging Roar",
		},
	},
	SHAMAN = {
		totems = true,
		groups = {
			{ key = "shield", match = { "^Lightning Shield$" }, cast = { "Lightning Shield" } },
		},
		bar = { kind = "imbue", sample = "Flametongue", icon = I .. "Spell_Nature_RockBiter", pulse = true,
		        cast = { "Windfury Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Rockbiter Weapon" } },
		cds = {
			"Earth Shock", "Stormstrike", "Chain Lightning", "Grounding Totem", "Fire Nova Totem",
			"Earthbind Totem",
		},
		long = {
			"Elemental Mastery", "Nature's Swiftness", "Mana Tide Totem", "Reincarnation",
		},
	},
}
