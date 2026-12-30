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
--               (first known; the last one you had wins). kind "imbue": on the weapon.
--               dur: lasts this long (seconds) until the real
--               time was read; for buffs only you get from it, then your own cast counts in combat
--   wasBar      the group that was the main bar's buff before 0.21.0 (saved settings move there)
--   totems      shaman: the four totem slots
--   bar         main bar: a buff's timer (match/strip/icon/pulse; sample: Preview's name),
--               or kind "power": your rage. None: the attack timer.
--               pulse: its name in the settings' reminders, for those that pulse in combat
--               while missing; cast1: the spell for it (known: it is in that list)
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
-- The game's number for each one once it is on a weapon
A.COAT_ITEM = {
	[323] = 6947, [324] = 6949, [325] = 6950, [623] = 8926, [624] = 8927, [625] = 8928,   -- Instant
	[7] = 2892, [8] = 2893, [626] = 8984, [627] = 8985, [2630] = 20844,                   -- Deadly
	[703] = 10918, [704] = 10920, [705] = 10921, [706] = 10922,                           -- Wound
	[22] = 3775, [603] = 3776, [35] = 5237, [23] = 6951, [643] = 9186,                    -- Crippling, Mind-numbing
	[7542] = 226374, [7254] = 217345, [7255] = 217346, [7256] = 217347,                   -- Occult, Sebacious, Numbing, Atrophic
	[2623] = 20744, [2626] = 20746, [2627] = 20750, [2628] = 20749,                       -- Wizard Oil
	[2624] = 20745, [2625] = 20747, [2629] = 20748, [2685] = 23123,                       -- Mana Oil, Blessed Wizard Oil
	[25] = 3824, [26] = 3829,                                                             -- Shadow, Frost Oil
	[40] = 2862, [13] = 2863, [14] = 2871, [483] = 7964, [1643] = 12404,                  -- Sharpening Stone
	[2506] = 18262, [2684] = 23122,                                                       -- Elemental, Consecrated
	[19] = 3239, [20] = 3240, [21] = 3241, [484] = 7965, [1703] = 12643,                  -- Weightstone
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

-- Absorbs, every rank (client data, 1.60.1): the time left sits above the icon, and a
-- bar on it tells what the shield can still take; casters have them on the main bar
-- too (Cooldowns.lua).
A.SHIELDS = {
	{ 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 },   -- Power Word: Shield
	{ 11426, 13031, 13032, 13033 },                                   -- Ice Barrier
	{ 1463, 8494, 8495, 10191, 10192, 10193 },                        -- Mana Shield
	{ 543, 8457, 8458, 10223, 10225 },                                -- Fire Ward
	{ 6143, 8461, 8462, 10177, 28609 },                               -- Frost Ward
	{ 6229, 11739, 11740, 28610 },                                    -- Shadow Ward
	{ 128, 17729, 17730 },                                            -- Spellstones
	{ 1311015 },                                                      -- Templar's Bulwark
	{ 7812, 19438, 19440, 19441, 19442, 19443 },                      -- Sacrifice (Voidwalker): main bar only
}
A.SHIELD_RANKS = {}   -- spell ID -> all ranks of it
for _, ranks in ipairs(A.SHIELDS) do
	for _, id in ipairs(ranks) do A.SHIELD_RANKS[id] = ranks end
end

A.CLASS = {
	PALADIN = {
		stance = true, stanceSpell = " Aura$", stanceNeed = true,
		blessings = { "Might", "Kings", "Wisdom", "Salvation", "Light", "Sanctuary" },
		bar = { match = { "^Seal of " }, strip = "^Seal of ", sample = "Righteousness", icon = I .. "Spell_Holy_RighteousnessAura",
		        pulse = "Seal", cast1 = "Seal of Righteousness" },
		cds = {
			"Holy Strike", "Judgement", "Hammer of Justice", "Consecration", "Exorcism",
			"Holy Shock", "Hammer of Wrath", "Holy Wrath",
		},
		long = {
			"Divine Shield", "Divine Protection", "Blessing of Protection", "Lay on Hands",
			"Divine Favor", "Repentance", "Templar's Bulwark",
		},
	},
	WARRIOR = {
		stance = true, stanceSpell = " Stance$", stanceNeed = true,
		groups = {
			{ key = "shout", match = { "^Battle Shout$" }, cast = { "Battle Shout" }, dur = 120 },
		},
		wasBar = "own:shout",
		bar = { kind = "power", power = Enum.PowerType.Rage, color = "rage" },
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
		bar = { match = { "^Slice and Dice$" }, sample = "Slice and Dice", icon = I .. "Ability_Rogue_SliceDice",
		        combo = true },   -- lasts longer with more combo points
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
		shieldBar = 11426,   -- shields on you take the main bar; the ID is for the preview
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
		shieldBar = 17,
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
		shieldBar = 6229,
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
			{ key = "imbue", kind = "imbue", dur = 300,
			  match = { "^Windfury Weapon$", "^Flametongue Weapon$", "^Frostbrand Weapon$", "^Rockbiter Weapon$" },
			  cast = { "Windfury Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Rockbiter Weapon" } },
		},
		wasBar = "own:imbue",
		cds = {
			"Earth Shock", "Stormstrike", "Chain Lightning", "Grounding Totem", "Fire Nova Totem",
			"Earthbind Totem",
		},
		long = {
			"Elemental Mastery", "Nature's Swiftness", "Mana Tide Totem", "Reincarnation",
		},
	},
}
