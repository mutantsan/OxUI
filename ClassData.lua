-- OxUI class data for the Cooldowns panel (Cooldowns.lua): what each class's
-- top row, main timer and cooldown row show. Only data: no frames, no events.

local _, A = ...

local I = "Interface\\Icons\\"

-- Per class:
--   stance      show the active stance / aura / form first in the top row
--   stanceNeed  glow when no form is up (paladin aura, warrior stance)
--   blessings   paladin: blessings on you (special: up to 3, remembered)
--   groups      self-buffs: match = name patterns, cast = spells to remind with
--               (first known; the last one you had wins)
--   totems      shaman: the four totem slots
--   bar         main timer: kind "buff" (match/strip/icon/pulse) or "imbue"
--   cds         cooldowns by spell name, in priority order (the first `max` known)
A.CLASS = {
	PALADIN = {
		stance = true, stanceNeed = true,
		blessings = { "Might", "Kings", "Wisdom", "Salvation", "Light", "Sanctuary" },
		bar = { match = { "^Seal of " }, strip = "^Seal of ", icon = I .. "Spell_Holy_RighteousnessAura", pulse = true },
		cds = {
			"Holy Strike", "Judgement", "Hammer of Justice", "Consecration", "Exorcism", "Holy Shock",
			"Hammer of Wrath", "Holy Wrath", "Divine Favor", "Repentance",
			"Blessing of Protection", "Divine Protection", "Divine Shield", "Lay on Hands",
		},
	},
	WARRIOR = {
		stance = true, stanceNeed = true,
		bar = { match = { "^Battle Shout$" }, icon = I .. "Ability_Warrior_BattleShout", pulse = true },
		cds = {
			"Overpower", "Revenge", "Shield Slam", "Mortal Strike", "Bloodthirst", "Whirlwind",
			"Charge", "Intercept", "Pummel", "Shield Bash", "Bloodrage", "Berserker Rage",
			"Death Wish", "Sweeping Strikes", "Recklessness", "Shield Wall", "Retaliation",
			"Last Stand", "Intimidating Shout", "Disarm", "Taunt",
		},
	},
	ROGUE = {
		bar = { match = { "^Slice and Dice$" }, icon = I .. "Ability_Rogue_SliceDice" },
		cds = {
			"Kick", "Gouge", "Kidney Shot", "Blind", "Sprint", "Evasion", "Vanish",
			"Adrenaline Rush", "Blade Flurry", "Cold Blood", "Preparation", "Premeditation",
			"Riposte", "Ghostly Strike", "Feint", "Distract",
		},
	},
	HUNTER = {
		groups = {
			{ key = "aspect", match = { "^Aspect of " }, cast = { "Aspect of the Hawk", "Aspect of the Monkey" } },
			{ key = "trueshot", match = { "^Trueshot Aura$" }, cast = { "Trueshot Aura" } },
		},
		cds = {
			"Aimed Shot", "Multi-Shot", "Arcane Shot", "Concussive Shot", "Rapid Fire",
			"Bestial Wrath", "Intimidation", "Scatter Shot", "Wyvern Sting", "Counterattack",
			"Mongoose Bite", "Raptor Strike", "Disengage", "Feign Death", "Freezing Trap",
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
			"Ice Barrier", "Presence of Mind", "Arcane Power", "Combustion", "Cold Snap",
			"Ice Block", "Evocation", "Fire Ward", "Frost Ward",
		},
	},
	PRIEST = {
		groups = {
			{ key = "fort", match = { "Fortitude$" }, cast = { "Power Word: Fortitude" } },
			{ key = "inner", match = { "^Inner Fire$" }, cast = { "Inner Fire" } },
		},
		cds = {
			"Mind Blast", "Power Word: Shield", "Psychic Scream", "Silence", "Fade",
			"Inner Focus", "Power Infusion", "Desperate Prayer", "Fear Ward", "Holy Nova",
		},
	},
	WARLOCK = {
		groups = {
			{ key = "armor", match = { "^Demon Armor$", "^Demon Skin$" }, cast = { "Demon Armor", "Demon Skin" } },
		},
		cds = {
			"Shadowburn", "Conflagrate", "Death Coil", "Howl of Terror", "Amplify Curse",
			"Shadow Ward", "Fel Domination", "Curse of Doom", "Inferno", "Soul Fire",
		},
	},
	DRUID = {
		stance = true, stanceNeed = false,   -- caster form is a normal state
		groups = {
			{ key = "motw", match = { "of the Wild$" }, cast = { "Mark of the Wild" } },
		},
		cds = {
			"Bash", "Feral Charge", "Tiger's Fury", "Enrage", "Frenzied Regeneration",
			"Faerie Fire (Feral)", "Dash", "Barkskin", "Innervate", "Nature's Swiftness",
			"Swiftmend", "Rebirth", "Hurricane", "Tranquility", "Challenging Roar",
		},
	},
	SHAMAN = {
		totems = true,
		groups = {
			{ key = "shield", match = { "^Lightning Shield$" }, cast = { "Lightning Shield" } },
		},
		bar = { kind = "imbue", icon = I .. "Spell_Nature_RockBiter", pulse = true,
		        cast = { "Windfury Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Rockbiter Weapon" } },
		cds = {
			"Earth Shock", "Stormstrike", "Elemental Mastery", "Nature's Swiftness",
			"Grounding Totem", "Fire Nova Totem", "Earthbind Totem", "Mana Tide Totem",
			"Chain Lightning", "Reincarnation",
		},
	},
}
