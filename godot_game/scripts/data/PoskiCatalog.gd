class_name PoskiCatalog
extends RefCounted

## Single source of truth for Poski's standalone pure-Godot Tactical Dice-Allocation RPG.
## Covers all 25 characters (with unique Companion Dice Powers & Musical Entrance Motifs),
## 6 classes, 10 valid skills, 16 relics/consumables, 12 build-defining perks, 5 districts
## with distinct mechanical rules, all 48 1080p backgrounds, 4 factions, 4 nightly twists,
## 7 music tracks, and 14 loading screens.

const EXPRESSIONS := [
	"calm", "talking", "laughter", "disgust",
	"embarrassment", "doubt", "awkwardness", "discomfort",
	"sadness", "aggression", "thoughtfulness", "smile",
]

const ABILITIES := ["STR", "DEX", "CON", "INT", "WIS", "CHA"]
const STANDARD_ARRAY := [15, 14, 13, 12, 10, 8]

const SKILLS := {
	"persuasion":      {"name": "Persuasion",      "ability": "CHA", "physical": false, "icon": "ui/icons_extra/skills/skill_persuasion.png"},
	"deception":       {"name": "Deception",       "ability": "CHA", "physical": false, "icon": "ui/icons_extra/skills/skill_deception.png"},
	"intimidation":    {"name": "Intimidation",    "ability": "STR", "physical": true,  "icon": "ui/icons_extra/skills/skill_intimidation.png"},
	"insight":         {"name": "Insight",         "ability": "WIS", "physical": false, "icon": "ui/icons_extra/skills/skill_insight.png"},
	"arcana":          {"name": "Arcana",          "ability": "INT", "physical": false, "icon": "ui/icons_extra/skills/skill_arcana.png"},
	"investigation":   {"name": "Investigation",   "ability": "INT", "physical": false, "icon": "ui/icons_extra/skills/skill_investigation.png"},
	"stealth":         {"name": "Stealth",         "ability": "DEX", "physical": true,  "icon": "ui/icons_extra/skills/skill_stealth.png"},
	"sleight_of_hand": {"name": "Sleight of Hand", "ability": "DEX", "physical": true,  "icon": "ui/icons_extra/skills/skill_sleight_of_hand.png"},
	"perception":      {"name": "Perception",      "ability": "WIS", "physical": false, "icon": "ui/icons_extra/skills/skill_perception.png"},
	"survival":        {"name": "Survival",        "ability": "WIS", "physical": true,  "icon": "ui/icons_extra/skills/skill_survival.png"},
}

const CLASSES := {
	"oathspeaker": {
		"id": "oathspeaker",
		"name": "Oathspeaker",
		"summary": "Silver-tongued paladin of broken vows. Turns steady dice into breakthroughs.",
		"bonuses": {"CHA": 2, "WIS": 1},
		"proficiencies": ["persuasion", "insight"],
		"starting_item": "item_signet_ring",
		"hp_max": 24,
		"resolve_max": 30,
		"icon": "ui/rpg_systems/classes_stats/class_oathspeaker.png",
		"power": {
			"id": "silver_vow",
			"name": "Silver Vow",
			"op": "set_six_if_three_plus",
			"skills": ["persuasion", "insight", "deception"],
			"desc": "Elevate any 3+ die into a Radiant 6 once per night (shines on social & truth slots).",
		},
		"passive_desc": "+1 Resolve whenever you score a Breakthrough on a Story Clock.",
	},
	"arcanist": {
		"id": "arcanist",
		"name": "Arcanist",
		"summary": "Scholar of forbidden seals who duplicates high dice and unravels boss wards.",
		"bonuses": {"INT": 2, "WIS": 1},
		"proficiencies": ["arcana", "investigation"],
		"starting_item": "item_spellbook",
		"hp_max": 22,
		"resolve_max": 30,
		"icon": "ui/rpg_systems/classes_stats/class_arcanist.png",
		"power": {
			"id": "leyline_surge",
			"name": "Leyline Surge",
			"op": "clone_die_minus_one",
			"skills": ["arcana", "investigation"],
			"desc": "Clone selected die as an Ember die at value -1 (min 2) once per night.",
		},
		"passive_desc": "+1 bonus Boss Break or Truth progress on Arcana Breakthroughs.",
	},
	"shadowblade": {
		"id": "shadowblade",
		"name": "Shadowblade",
		"summary": "Rooftop infiltrator who flips bad rolls and sidesteps lethal traps.",
		"bonuses": {"DEX": 2, "CHA": 1},
		"proficiencies": ["stealth", "deception", "sleight_of_hand"],
		"starting_item": "item_lockpick",
		"hp_max": 26,
		"resolve_max": 24,
		"icon": "ui/rpg_systems/classes_stats/class_shadowblade.png",
		"power": {
			"id": "smoke_step",
			"name": "Smoke Step",
			"op": "invert_and_ward",
			"skills": ["stealth", "sleight_of_hand", "deception"],
			"desc": "Flip selected die (1<->6, 2<->5, 3<->4) and gain Ward against next HP hit (1/night).",
		},
		"passive_desc": "Low-Die slots (<=3) always yield +10 bonus Gold.",
	},
	"alchemist": {
		"id": "alchemist",
		"name": "Alchemist",
		"summary": "Field brewer who transmutes cursed 1s into tonics and cleanses Hollowing.",
		"bonuses": {"INT": 2, "CON": 1},
		"proficiencies": ["investigation", "survival", "arcana"],
		"starting_item": "item_voss_syringe",
		"hp_max": 26,
		"resolve_max": 26,
		"icon": "ui/rpg_systems/classes_stats/class_alchemist.png",
		"power": {
			"id": "field_brew",
			"name": "Field Brew",
			"op": "transmute_to_vial",
			"skills": [],
			"desc": "Burn any 1 or 2 die to brew a Crimson Vitality Vial & purge Hollowed (1/night).",
		},
		"passive_desc": "Vitality Vials & Serums also grant a bonus Ember 4 die immediately when used.",
	},
	"vanguard": {
		"id": "vanguard",
		"name": "Vanguard",
		"summary": "Ironclad sentinel who turns dice into armor and shatters boss stances.",
		"bonuses": {"STR": 2, "CON": 1},
		"proficiencies": ["intimidation", "survival"],
		"starting_item": "item_dagger",
		"hp_max": 32,
		"resolve_max": 24,
		"icon": "ui/rpg_systems/classes_stats/class_vanguard.png",
		"power": {
			"id": "iron_bulwark",
			"name": "Iron Bulwark",
			"op": "boost_and_armor",
			"skills": ["intimidation", "survival"],
			"desc": "Boost selected die +2 (max 6) and gain +6 Armor against HP damage tonight (1/night).",
		},
		"passive_desc": "Wounded die-loss threshold drops to 20% HP instead of 35%.",
	},
	"crow_touched": {
		"id": "crow_touched",
		"name": "Crow-Touched",
		"summary": "Occult seer attuned to the Lake who turns back Morgana's forgetting.",
		"bonuses": {"WIS": 2, "CHA": 1},
		"proficiencies": ["insight", "perception", "arcana"],
		"starting_item": "item_crow_feather",
		"hp_max": 24,
		"resolve_max": 28,
		"icon": "ui/rpg_systems/classes_stats/class_crow_touched.png",
		"power": {
			"id": "ravens_omen",
			"name": "Raven's Omen",
			"op": "reroll_lows_and_soothe",
			"skills": ["insight", "perception"],
			"desc": "Reroll all unspent 1s & 2s, gain +3 Resolve, and wind back Morgana's clock -1 (1/night).",
		},
		"passive_desc": "Start every Boss Showdown with +1 bonus Umbral die.",
	},
}

## All 25 named characters: portrait dir, particle color, faction, musical theme + entrance stinger,
## and unique Companion Dice Manipulation Power (for every recruitable character).
const CHARACTERS := {
	"mc_default": {
		"id": "mc_default", "name": "Kaelia", "title": "Ember-Kin Wanderer",
		"role": "protagonist", "faction": "resistance", "particle": "amber",
		"theme": "04_gothic_exploration",
		"motif": {"instrument": "musicbox", "notes": [440.0, 523.25, 659.25], "step": 0.16, "blip_hz": 280.0},
	},
	"feathered_armor": {
		"id": "feathered_armor", "name": "Morgana", "title": "Raven-Mantled Guide",
		"role": "companion", "faction": "resistance", "particle": "ash",
		"theme": "07_tragedy_betrayal",
		"motif": {"instrument": "musicbox", "notes": [587.33, 698.46, 659.25, 440.0], "step": 0.22, "blip_hz": 220.0},
		"power": {"id": "preserve_die", "name": "Raven Keepsake", "op": "boost_one", "desc": "Passive: Carry 1 unspent die into next Night (lost if Forgetting hits 6/6). Active: +1 to selected die (1/night)."},
	},
	"alchemist_boss": {
		"id": "alchemist_boss", "name": "Doctor Voss", "title": "The Lightning Surgeon",
		"role": "boss_companion", "faction": "academy", "particle": "cyan",
		"theme": "05_mystery_tension",
		"motif": {"instrument": "pluck", "notes": [329.63, 493.88, 659.25, 622.25], "step": 0.10, "blip_hz": 310.0},
		"power": {"id": "voltaic_nudge", "name": "Voltaic Nudge", "op": "shock_plus_two", "desc": "Shock selected die +2 (max 6) at cost of -2 HP (1/night)."},
	},
	"jinn": {
		"id": "jinn", "name": "Jinn, the Oathbreaker", "title": "Hollow-Winged Betrayer",
		"role": "boss_companion", "faction": "crimson_court", "particle": "ash",
		"theme": "07_tragedy_betrayal",
		"motif": {"instrument": "abyss", "notes": [110.0, 164.81, 130.81], "step": 0.20, "blip_hz": 145.0},
		"power": {"id": "crow_mirror", "name": "Crow Mirror", "op": "copy_highest", "desc": "Duplicate your highest unspent die as an Umbral die (-3 Resolve, 1/night)."},
	},
	"fiddlestik": {
		"id": "fiddlestik", "name": "Fiddlestik, the Red-Eyed", "title": "The Left Behind",
		"role": "companion", "faction": "resistance", "particle": "crimson",
		"theme": "07_tragedy_betrayal",
		"motif": {"instrument": "musicbox", "notes": [293.66, 349.23, 329.63], "step": 0.26, "blip_hz": 175.0},
		"power": {"id": "straw_ward", "name": "Straw Ward", "op": "consume_low_for_ward", "desc": "Spend any 1 or 2 die to gain Full Ward (negate next HP/Resolve hit, 1/night)."},
	},
	"empress": {
		"id": "empress", "name": "Empress Camille", "title": "Monarch of the Crimson Court",
		"role": "boss", "faction": "crimson_court", "particle": "crimson",
		"theme": "06_boss_showdown",
		"motif": {"instrument": "chord", "notes": [146.83, 220.0, 277.18, 349.23], "step": 0.0, "blip_hz": 195.0},
		"power": {"id": "crimson_decree", "name": "Crimson Decree", "op": "boost_two_for_resolve", "desc": "Boost any die +2 (-2 Resolve)."},
	},
	"emerald_sorceress": {
		"id": "emerald_sorceress", "name": "Empress Python", "title": "Usurper of the Emerald Sanctum",
		"role": "boss_companion", "faction": "emerald_empire", "particle": "emerald",
		"theme": "05_mystery_tension",
		"motif": {"instrument": "chord", "notes": [164.81, 246.94, 311.13, 392.0], "step": 0.0, "blip_hz": 245.0},
		"power": {"id": "emerald_burn", "name": "Emerald Burn", "op": "burn_for_boss_dmg", "desc": "Burn selected die to deal 2 direct Boss Break damage or +2 Story Clock ticks (1/night)."},
	},
	"gnome_tinkerer": {
		"id": "gnome_tinkerer", "name": "Doctor Fletch", "title": "Clockwork Prodigy",
		"role": "boss_companion", "faction": "academy", "particle": "cyan",
		"theme": "04_gothic_exploration",
		"motif": {"instrument": "pluck", "notes": [440.0, 554.37, 659.25, 880.0], "step": 0.11, "blip_hz": 395.0},
		"power": {"id": "clockwork_invert", "name": "Clockwork Invert", "op": "invert_die", "desc": "Flip selected die upside-down (1<->6, 2<->5, 3<->4) cleanly (1/night)."},
	},
	"elder_arcanist": {
		"id": "elder_arcanist", "name": "Master Tori", "title": "Elder Arcanist",
		"role": "companion", "faction": "academy", "particle": "amber",
		"theme": "05_mystery_tension",
		"motif": {"instrument": "bell", "notes": [261.63, 392.0], "step": 0.30, "blip_hz": 180.0},
		"power": {"id": "sigil_lock", "name": "Sigil Lock", "op": "lock_to_five", "desc": "Set any 2, 3, or 4 die cleanly to an exact 5 (1/night)."},
	},
	"lumi": {
		"id": "lumi", "name": "Lumi", "title": "Fey Light Mage",
		"role": "companion", "faction": "resistance", "particle": "amber",
		"theme": "03_tavern_camp",
		"motif": {"instrument": "musicbox", "notes": [523.25, 659.25, 783.99, 1046.5], "step": 0.12, "blip_hz": 370.0},
		"power": {"id": "fey_radiance", "name": "Fey Radiance", "op": "convert_to_resolve", "desc": "Convert selected die into +5 Resolve and purge Hollowed (1/night)."},
	},
	"baski": {
		"id": "baski", "name": "Baski", "title": "Shadow Duelist",
		"role": "companion", "faction": "resistance", "particle": "cyan",
		"theme": "04_gothic_exploration",
		"motif": {"instrument": "pluck", "notes": [246.94, 293.66, 369.99], "step": 0.13, "blip_hz": 235.0},
		"power": {"id": "shadow_edge", "name": "Shadow Edge", "op": "boost_low_dice", "desc": "Boost ALL unspent 1-3 dice by +1 value tonight (1/night)."},
	},
	"rouge": {
		"id": "rouge", "name": "Rouge", "title": "Tiefling Witch",
		"role": "companion", "faction": "resistance", "particle": "crimson",
		"theme": "05_mystery_tension",
		"motif": {"instrument": "chord", "notes": [220.0, 261.63, 311.13], "step": 0.0, "blip_hz": 295.0},
		"power": {"id": "hex_bargain", "name": "Hex Bargain", "op": "cursed_six", "desc": "Turn any die into a Cursed 6 (-2 Resolve, 1/night)."},
	},
	"stephan": {
		"id": "stephan", "name": "Stephan", "title": "Vanguard Knight",
		"role": "companion", "faction": "resistance", "particle": "amber",
		"theme": "03_tavern_camp",
		"motif": {"instrument": "bell", "notes": [220.0, 329.63], "step": 0.24, "blip_hz": 190.0},
		"power": {"id": "vanguard_shield", "name": "Vanguard Shield", "op": "convert_to_armor", "desc": "Convert selected die into +7 Armor and +3 HP (1/night)."},
	},
	"sova": {
		"id": "sova", "name": "Sova", "title": "Night Ranger",
		"role": "companion", "faction": "emerald_empire", "particle": "ash",
		"theme": "04_gothic_exploration",
		"motif": {"instrument": "pluck", "notes": [196.0, 293.66, 233.08], "step": 0.18, "blip_hz": 170.0},
		"power": {"id": "night_track", "name": "Night Track", "op": "spawn_scout_die", "desc": "Scout an extra 4 Ember die for tonight's pool (1/night)."},
	},
	"celeste": {
		"id": "celeste", "name": "Celeste", "title": "Amethyst Cleric",
		"role": "companion", "faction": "academy", "particle": "ash",
		"theme": "03_tavern_camp",
		"motif": {"instrument": "musicbox", "notes": [392.0, 493.88, 587.33], "step": 0.20, "blip_hz": 270.0},
		"power": {"id": "amethyst_grace", "name": "Amethyst Grace", "op": "soothe_morgana", "desc": "Spend selected 3+ die to wind back Morgana's Forgetting -1 and heal +4 HP (1/night)."},
	},
	"vex": {
		"id": "vex", "name": "Vex", "title": "Owlin Scout",
		"role": "companion", "faction": "resistance", "particle": "amber",
		"theme": "03_tavern_camp",
		"motif": {"instrument": "pluck", "notes": [587.33, 739.99, 880.0], "step": 0.09, "blip_hz": 410.0},
		"power": {"id": "owls_foresight", "name": "Owl's Foresight", "op": "reroll_selected_high", "desc": "Reroll selected die with Advantage (roll twice, keep higher, 1/night)."},
	},
	"brynn": {
		"id": "brynn", "name": "Brynn", "title": "Half-Orc Bruiser",
		"role": "companion", "faction": "emerald_empire", "particle": "amber",
		"theme": "04_gothic_exploration",
		"motif": {"instrument": "abyss", "notes": [98.0, 146.83], "step": 0.16, "blip_hz": 135.0},
		"power": {"id": "iron_smash", "name": "Iron Smash", "op": "forge_six_from_two", "desc": "Combine your two lowest unspent dice into a single guaranteed 6 (1/night)."},
	},
	"kora": {
		"id": "kora", "name": "Kora", "title": "Shadow Thief",
		"role": "companion", "faction": "resistance", "particle": "cyan",
		"theme": "03_tavern_camp",
		"motif": {"instrument": "pluck", "notes": [392.0, 466.16, 587.33], "step": 0.10, "blip_hz": 350.0},
		"power": {"id": "sleight_split", "name": "Sleight Split", "op": "split_high_die", "desc": "Split any 5 or 6 die into two fresh dice (3+2 or 3+3) for extra actions (1/night)."},
	},
	"brigette": {
		"id": "brigette", "name": "Brigette", "title": "Iron Vanguard",
		"role": "companion", "faction": "academy", "particle": "amber",
		"theme": "03_tavern_camp",
		"motif": {"instrument": "bell", "notes": [246.94, 369.99], "step": 0.22, "blip_hz": 255.0},
		"power": {"id": "quartermaster_cut", "name": "Quartermaster's Cut", "op": "convert_to_gold", "desc": "Convert selected die into +25 Gold & +2 Armor (1/night)."},
	},
	"eclipse_light": {
		"id": "eclipse_light", "name": "Solenne", "title": "The Pale Radiance",
		"role": "patron", "faction": "academy", "particle": "amber",
		"theme": "05_mystery_tension",
		"motif": {"instrument": "bell", "notes": [523.25, 659.25, 783.99], "step": 0.25, "blip_hz": 330.0},
	},
	"eclipse_shadow": {
		"id": "eclipse_shadow", "name": "Nyxara", "title": "The Umbral Sovereign",
		"role": "patron", "faction": "crimson_court", "particle": "cyan",
		"theme": "07_tragedy_betrayal",
		"motif": {"instrument": "chord", "notes": [130.81, 196.0, 233.08, 311.13], "step": 0.0, "blip_hz": 205.0},
	},
	"pale_inquisitor": {
		"id": "pale_inquisitor", "name": "Sister Isolde", "title": "The Pale Confessor",
		"role": "hunter_boss", "faction": "academy", "particle": "ash",
		"theme": "06_boss_showdown",
		"motif": {"instrument": "bell", "notes": [293.66, 220.0], "step": 0.45, "blip_hz": 215.0},
	},
	"eye_tyrant": {
		"id": "eye_tyrant", "name": "Vorgath", "title": "The Abyssal Gaze",
		"role": "boss", "faction": "crimson_court", "particle": "cyan",
		"theme": "06_boss_showdown",
		"motif": {"instrument": "abyss", "notes": [73.42, 110.0, 103.83], "step": 0.28, "blip_hz": 110.0},
	},
	"spore_empress": {
		"id": "spore_empress", "name": "Empress Vaelora", "title": "The Spore-Mother",
		"role": "boss", "faction": "emerald_empire", "particle": "emerald",
		"theme": "07_tragedy_betrayal",
		"motif": {"instrument": "chord", "notes": [138.59, 207.65, 261.63, 329.63], "step": 0.0, "blip_hz": 210.0},
	},
	"shadow_duelist": {
		"id": "shadow_duelist", "name": "Cassian", "title": "The Twin-Ash Blade",
		"role": "companion", "faction": "resistance", "particle": "crimson",
		"theme": "04_gothic_exploration",
		"motif": {"instrument": "pluck", "notes": [220.0, 329.63, 277.18], "step": 0.12, "blip_hz": 200.0},
		"power": {"id": "twin_ash_riposte", "name": "Twin-Ash Riposte", "op": "boost_two_for_hp", "desc": "Sharpen selected die +1 and deal +1 bonus Boss Break on your next allocation (1/night)."},
	},
}

## All 16 items — every single item has an active or passive dice-engine effect (zero dead items).
const ITEMS := {
	"item_health_vial":    {"id": "item_health_vial",    "name": "Crimson Vitality Vial", "rarity": "common",    "category": "consumable", "usable": true,  "icon": "ui/rpg_systems/inventory_items/item_health_vial.png",    "desc": "Restores +8 HP immediately.", "effect": {"hp": 8}},
	"item_voss_syringe":   {"id": "item_voss_syringe",   "name": "Doctor Voss's Serum",   "rarity": "rare",      "category": "consumable", "usable": true,  "icon": "ui/rpg_systems/inventory_items/item_voss_syringe.png",   "desc": "Restores +8 Resolve, cures Hollowed, and winds Morgana's clock -1.", "effect": {"resolve": 8, "cure_hollowed": true, "clock_morgana": -1}},
	"item_gold_pouch":     {"id": "item_gold_pouch",     "name": "Heavy Gold Pouch",      "rarity": "common",    "category": "consumable", "usable": true,  "icon": "ui/rpg_systems/inventory_items/item_gold_pouch.png",     "desc": "Open for +50 Gold immediately.", "effect": {"gold": 50}},
	"item_lantern":        {"id": "item_lantern",        "name": "Ember-Kin Lantern",     "rarity": "legendary", "category": "relic",      "usable": false, "icon": "ui/rpg_systems/inventory_items/item_lantern.png",        "desc": "+1 on Perception slots and shields Ember Ward from the first Complication each night.", "effect": {"skill_bonus": {"perception": 1}, "shield_ember_ward": true}},
	"item_arcane_scroll":  {"id": "item_arcane_scroll",  "name": "Academy Seal Scroll",   "rarity": "uncommon",  "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_arcane_scroll.png",  "desc": "+1 on Arcana slots & unlocks Doctor Voss's Redemption Truth bonus.", "effect": {"skill_bonus": {"arcana": 1}, "boss_key": "alchemist_boss"}},
	"item_skeleton_key":   {"id": "item_skeleton_key",   "name": "Wrought Skeleton Key",  "rarity": "uncommon",  "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_skeleton_key.png",   "desc": "+1 on Sleight of Hand & Stealth slots.", "effect": {"skill_bonus": {"sleight_of_hand": 1, "stealth": 1}}},
	"item_crow_feather":   {"id": "item_crow_feather",   "name": "Black Crow Feather",    "rarity": "cursed",    "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_crow_feather.png",   "desc": "+1 on Insight slots & unlocks Empress Camille's Parley Truth track.", "effect": {"skill_bonus": {"insight": 1}, "boss_key": "empress"}},
	"item_straw_charm":    {"id": "item_straw_charm",    "name": "Fiddlestik's Charm",    "rarity": "rare",      "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_straw_charm.png",    "desc": "+1 on Persuasion & doubles Redemption progress against Jinn.", "effect": {"skill_bonus": {"persuasion": 1}, "boss_key": "jinn"}},
	"item_dagger":         {"id": "item_dagger",         "name": "Gothic Iron Dagger",    "rarity": "common",    "category": "relic",      "usable": false, "icon": "ui/rpg_systems/inventory_items/item_dagger.png",         "desc": "+1 on Intimidation slots.", "effect": {"skill_bonus": {"intimidation": 1}}},
	"item_spellbook":      {"id": "item_spellbook",      "name": "Master Tori's Tome",    "rarity": "rare",      "category": "relic",      "usable": false, "icon": "ui/rpg_systems/inventory_items/item_spellbook.png",      "desc": "+1 on Arcana & Investigation slots.", "effect": {"skill_bonus": {"arcana": 1, "investigation": 1}}},
	"item_signet_ring":    {"id": "item_signet_ring",    "name": "Oathspeaker Signet",    "rarity": "uncommon",  "category": "relic",      "usable": false, "icon": "ui/rpg_systems/inventory_items/item_signet_ring.png",    "desc": "+1 on Persuasion & Deception slots.", "effect": {"skill_bonus": {"persuasion": 1, "deception": 1}}},
	"item_clockwork_gear": {"id": "item_clockwork_gear", "name": "Fletch's Aether Gear",  "rarity": "rare",      "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_clockwork_gear.png", "desc": "+1 on Investigation & raises any rolled 1 to 2 once per night.", "effect": {"skill_bonus": {"investigation": 1}, "floor_one_to_two": true}},
	"item_ancient_map":    {"id": "item_ancient_map",    "name": "Valley Leyline Map",    "rarity": "uncommon",  "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_ancient_map.png",    "desc": "+1 on Survival & Perception slots; free district travel without losing a die.", "effect": {"skill_bonus": {"survival": 1, "perception": 1}, "free_travel": true}},
	"item_emerald_shard":  {"id": "item_emerald_shard",  "name": "Emerald Fire Shard",    "rarity": "cursed",    "category": "clue",       "usable": false, "icon": "ui/rpg_systems/inventory_items/item_emerald_shard.png",  "desc": "+1 on Intimidation & Arcana; +1 Boss Break on Breakthroughs.", "effect": {"skill_bonus": {"intimidation": 1, "arcana": 1}, "boss_break_bonus": 1}},
	"item_lockpick":       {"id": "item_lockpick",       "name": "Thief's Lockpicks",     "rarity": "common",    "category": "relic",      "usable": false, "icon": "ui/rpg_systems/inventory_items/item_lockpick.png",       "desc": "+1 on Stealth & Sleight of Hand slots.", "effect": {"skill_bonus": {"stealth": 1, "sleight_of_hand": 1}}},
	"item_crimson_crown":  {"id": "item_crimson_crown",  "name": "Shard of Crimson Crown","rarity": "legendary", "category": "relic",      "usable": false, "icon": "ui/rpg_systems/inventory_items/item_crimson_crown.png",  "desc": "+1 permanent Radiant Die (rolls 4-6) in every nightly Fate Pool.", "effect": {"bonus_radiant_die": 1}},
}

## 12 Build-Defining Perks (shuffled 3-card draft on every Level Up)
const PERKS := {
	"perk_loaded_ember":     {"id": "perk_loaded_ember",     "name": "Loaded Ember",        "desc": "Automatically reroll the first 1 rolled each Night."},
	"perk_blood_conduit":    {"id": "perk_blood_conduit",    "name": "Blood Conduit",       "desc": "Push Resolve costs 3 Resolve instead of 4 and grants +2 to the die."},
	"perk_shadow_split":     {"id": "perk_shadow_split",     "name": "Shadow Momentum",     "desc": "First Breakthrough (6+) each Night refunds a fresh 3 Ember die."},
	"perk_oathbound":        {"id": "perk_oathbound",        "name": "Oathbound Vanguard",  "desc": "+1 bonus Radiant Die during every Boss Showdown round."},
	"perk_voss_anatomy":     {"id": "perk_voss_anatomy",     "name": "Voss's Catalyst",     "desc": "Vitality Vials & Serums restore +50% more HP/Resolve and grant +3 Armor."},
	"perk_gilded_hands":     {"id": "perk_gilded_hands",     "name": "Gilded Ledger",       "desc": "+35% Gold from all slots and -15% Quartermaster prices."},
	"perk_iron_lungs":       {"id": "perk_iron_lungs",       "name": "Iron Lungs",          "desc": "+8 Max HP immediately, heal +8 HP, and +2 Armor each Night."},
	"perk_unbroken_oath":    {"id": "perk_unbroken_oath",    "name": "Unbroken Oath",       "desc": "+8 Max Resolve immediately, restore +8 Resolve, +1 Persuasion."},
	"perk_crows_mercy":      {"id": "perk_crows_mercy",      "name": "Crow's Mercy",        "desc": "Reduce all Complication HP & Resolve damage by 2."},
	"perk_clockwork_edge":   {"id": "perk_clockwork_edge",   "name": "Clockwork Precision", "desc": "All Partial (4-5) outcomes on Story Clocks cost zero HP/Resolve."},
	"perk_lantern_reach":    {"id": "perk_lantern_reach",    "name": "Lantern's Reach",     "desc": "+1 effective value on Low-Die (<=3) and Threat Counter slots."},
	"perk_twin_ash_tempo":   {"id": "perk_twin_ash_tempo",   "name": "Twin-Ash Tempo",      "desc": "Countering any Boss Intent deals 1 direct damage to the Boss Break Track."},
}

## 5 Districts — each has a unique mechanical rule + owns a dedicated subset of all 48 backgrounds
const DISTRICTS := {
	"hearth_tavern": {
		"id": "hearth_tavern", "name": "The Hearth Tavern", "act": 0, "faction": "resistance",
		"bg": "backgrounds/1080p/02_hearth_tavern.png", "music": "03_tavern_camp",
		"pin": "ui/rpg_systems/map_factions/pin_tavern_safe.png",
		"rule_title": "Sanctuary Hearth",
		"rule_desc": "Swap active companions freely, access Quartermaster, and gain +2 Resolve on Safe Utility slots.",
		"desc": "Warm safe camp across the stone bridge. Companions, Quartermaster shop, rumors, and hearth rest.",
		"backgrounds": [
			"02_hearth_tavern.png", "04_dusk_market.png", "21_war_room_table.png", "24_apothecary_shop.png",
			"34_thieves_den.png", "35_blacksmith_forge.png", "36_seers_tent.png", "41_forest_campfire.png",
		],
	},
	"cathedral_quarter": {
		"id": "cathedral_quarter", "name": "Cathedral Quarter", "act": 1, "faction": "academy",
		"bg": "backgrounds/1080p/01_cathedral_street.png", "music": "04_gothic_exploration",
		"pin": "ui/rpg_systems/map_factions/pin_quest_active.png",
		"rule_title": "Voltaic Air",
		"rule_desc": "Every Breakthrough sparks +10 bonus Gold; Threat Clocks patrol aggressively.",
		"desc": "Moonlit gothic streets overshadowed by Doctor Voss's lightning spire and Sister Isolde's belltower.",
		"backgrounds": [
			"01_cathedral_street.png", "03_rainy_alley.png", "06_lightning_lab.png", "12_stone_bridge.png",
			"15_dungeon_cell.png", "16_burning_ambush.png", "18_flooded_sewers.png", "22_clocktower_gears.png",
			"46_gallows_square.png",
		],
	},
	"arcane_academy": {
		"id": "arcane_academy", "name": "Arcane Academy", "act": 2, "faction": "academy",
		"bg": "backgrounds/1080p/05_arcane_academy.png", "music": "05_mystery_tension",
		"pin": "ui/rpg_systems/map_factions/pin_location.png",
		"rule_title": "Leyline Resonance",
		"rule_desc": "All Arcana & Investigation slots gain +1 effective die value.",
		"desc": "Master Tori's vaulted halls, torn between Doctor Fletch's clockwork wards and Empress Python's green fire.",
		"backgrounds": [
			"05_arcane_academy.png", "07_sunken_vault.png", "08_mentors_study.png", "19_alchemy_cellar.png",
			"20_sunken_library.png", "37_star_observatory.png", "38_emerald_sanctum.png", "39_tinkerers_loft.png",
			"40_astral_rift.png",
		],
	},
	"dead_cornfield": {
		"id": "dead_cornfield", "name": "The Dead Cornfield", "act": 3, "faction": "emerald_empire",
		"bg": "backgrounds/1080p/09_dead_cornfield.png", "music": "07_tragedy_betrayal",
		"pin": "ui/rpg_systems/map_factions/pin_location.png",
		"rule_title": "Frost & Straw",
		"rule_desc": "Low-Die slots (<=3) grant +3 Armor and +1 XP bonus on every allocation.",
		"desc": "Desolate frost-bitten stalks where Fiddlestik was betrayed by Jinn, above Vaelora's glowing sinkholes.",
		"backgrounds": [
			"09_dead_cornfield.png", "10_misty_pine_road.png", "25_moonlit_graveyard.png", "26_cursed_orchard.png",
			"28_haunted_crossroads.png", "29_crow_rookery.png", "30_snowy_mountain_pass.png", "32_dawn_clearing.png",
			"42_will_o_wisp_swamp.png", "44_old_windmill.png",
		],
	},
	"lake_of_sorrows": {
		"id": "lake_of_sorrows", "name": "Lake of Sorrows", "act": 4, "faction": "crimson_court",
		"bg": "backgrounds/1080p/11_lake_of_sorrows.png", "music": "06_boss_showdown",
		"pin": "ui/rpg_systems/map_factions/pin_boss_danger.png",
		"rule_title": "Hollowing Undertow",
		"rule_desc": "Unspent 1s at Midnight tick Morgana's Forgetting +1, but Breakthroughs (6+) grant +1 extra Clock/Boss progress.",
		"desc": "Black-mirror lake beneath Empress Camille's cathedral sanctum and Vorgath's sunken abyss.",
		"backgrounds": [
			"11_lake_of_sorrows.png", "13_crimson_throne.png", "14_blood_moon_rampart.png", "17_ancient_crypt.png",
			"23_cathedral_altar.png", "27_misty_harbor.png", "31_obsidian_corridor.png", "33_grand_ballroom.png",
			"43_sea_cliff_watchtower.png", "45_treasury_vault.png", "47_ruined_courtyard.png", "48_eclipse_citadel.png",
		],
	},
}

const FACTIONS := {
	"academy":        {"id": "academy",        "name": "Arcane Academy",  "icon": "ui/icons_extra/factions_twists/faction_academy.png"},
	"emerald_empire": {"id": "emerald_empire", "name": "Emerald Empire",  "icon": "ui/icons_extra/factions_twists/faction_emerald_empire.png"},
	"crimson_court":  {"id": "crimson_court",  "name": "Crimson Court",   "icon": "ui/icons_extra/factions_twists/faction_crimson_court.png"},
	"resistance":     {"id": "resistance",     "name": "City Resistance", "icon": "ui/icons_extra/factions_twists/faction_resistance.png"},
}

const NIGHTLY_TWISTS := [
	{"id": "blood_moon",     "name": "Blood Moon",     "icon": "ui/icons_extra/factions_twists/twist_blood_moon.png",     "desc": "Complications deal +2 damage, but Breakthroughs award +20 bonus XP."},
	{"id": "alchemical_fog", "name": "Alchemical Fog", "icon": "ui/icons_extra/factions_twists/twist_alchemical_fog.png", "desc": "Stealth & Arcana slots gain +1 effective die value tonight."},
	{"id": "impostor_spy",   "name": "Impostor Spy",   "icon": "ui/icons_extra/factions_twists/twist_impostor_spy.png",   "desc": "Insight & Investigation Breakthroughs reveal +25 bonus Gold."},
	{"id": "ticking_clock",  "name": "Ticking Clock",  "icon": "ui/icons_extra/factions_twists/twist_ticking_clock.png",  "desc": "Every Story Clock Breakthrough ticks +1 extra segment, but ignored threats double."},
]

const SHOP_STOCK := [
	{"item_id": "item_health_vial",   "base_price": 20},
	{"item_id": "item_voss_syringe",  "base_price": 28},
	{"item_id": "item_dagger",        "base_price": 40},
	{"item_id": "item_skeleton_key",  "base_price": 45},
	{"item_id": "item_arcane_scroll", "base_price": 55},
	{"item_id": "item_signet_ring",   "base_price": 60},
	{"item_id": "item_ancient_map",   "base_price": 65},
	{"item_id": "item_spellbook",     "base_price": 75},
]

const ALL_BACKGROUNDS := [
	"01_cathedral_street.png", "02_hearth_tavern.png", "03_rainy_alley.png", "04_dusk_market.png",
	"05_arcane_academy.png", "06_lightning_lab.png", "07_sunken_vault.png", "08_mentors_study.png",
	"09_dead_cornfield.png", "10_misty_pine_road.png", "11_lake_of_sorrows.png", "12_stone_bridge.png",
	"13_crimson_throne.png", "14_blood_moon_rampart.png", "15_dungeon_cell.png", "16_burning_ambush.png",
	"17_ancient_crypt.png", "18_flooded_sewers.png", "19_alchemy_cellar.png", "20_sunken_library.png",
	"21_war_room_table.png", "22_clocktower_gears.png", "23_cathedral_altar.png", "24_apothecary_shop.png",
	"25_moonlit_graveyard.png", "26_cursed_orchard.png", "27_misty_harbor.png", "28_haunted_crossroads.png",
	"29_crow_rookery.png", "30_snowy_mountain_pass.png", "31_obsidian_corridor.png", "32_dawn_clearing.png",
	"33_grand_ballroom.png", "34_thieves_den.png", "35_blacksmith_forge.png", "36_seers_tent.png",
	"37_star_observatory.png", "38_emerald_sanctum.png", "39_tinkerers_loft.png", "40_astral_rift.png",
	"41_forest_campfire.png", "42_will_o_wisp_swamp.png", "43_sea_cliff_watchtower.png", "44_old_windmill.png",
	"45_treasury_vault.png", "46_gallows_square.png", "47_ruined_courtyard.png", "48_eclipse_citadel.png",
]


static func to_dict() -> Dictionary:
	var df := {}
	for did in DISTRICTS.keys():
		df[did] = DISTRICTS[did]["faction"]
	return {
		"characters": CHARACTERS,
		"classes": CLASSES,
		"skills": SKILLS,
		"items": ITEMS,
		"perks": PERKS,
		"districts": DISTRICTS,
		"factions": FACTIONS,
		"twists": NIGHTLY_TWISTS,
		"shop_stock": SHOP_STOCK,
		"district_factions": df,
		"expressions": EXPRESSIONS,
		"standard_array": STANDARD_ARRAY,
	}


static func get_character_name(char_id: String) -> String:
	if CHARACTERS.has(char_id):
		return str(CHARACTERS[char_id]["name"])
	return char_id.replace("_", " ").capitalize()


static func get_skill_ability(skill: String) -> String:
	var sk := skill.to_lower()
	if SKILLS.has(sk):
		return str(SKILLS[sk]["ability"])
	return "CHA"


static func is_physical_skill(skill: String) -> bool:
	var sk := skill.to_lower()
	if SKILLS.has(sk):
		return bool(SKILLS[sk]["physical"])
	return false


static func ability_modifier(score: int) -> int:
	return int(floor(float(score - 10) / 2.0))


static func district_faction_id(district_id: String) -> String:
	if DISTRICTS.has(district_id):
		return str(DISTRICTS[district_id]["faction"])
	return "resistance"
