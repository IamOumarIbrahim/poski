"""Single source of truth for Poski's 19 characters, unique voices, 6 classes,
10 D&D skills, 16 items, 5 districts, 48 backgrounds, 7 soundtracks, and 4 factions.
"""
from __future__ import annotations

EXPRESSIONS = [
    "calm", "talking", "laughter", "disgust",
    "embarrassment", "doubt", "awkwardness", "discomfort",
    "sadness", "aggression", "thoughtfulness", "smile",
]

ABILITIES = ["STR", "DEX", "CON", "INT", "WIS", "CHA"]

STANDARD_ARRAY = [15, 14, 13, 12, 10, 8]

SKILLS: dict[str, dict] = {
    "persuasion":      {"name": "Persuasion",      "ability": "CHA", "icon": "ui/icons_extra/skills/skill_persuasion.png"},
    "deception":       {"name": "Deception",       "ability": "CHA", "icon": "ui/icons_extra/skills/skill_deception.png"},
    "intimidation":    {"name": "Intimidation",    "ability": "STR", "icon": "ui/icons_extra/skills/skill_intimidation.png"},
    "insight":         {"name": "Insight",         "ability": "WIS", "icon": "ui/icons_extra/skills/skill_insight.png"},
    "arcana":          {"name": "Arcana",          "ability": "INT", "icon": "ui/icons_extra/skills/skill_arcana.png"},
    "investigation":   {"name": "Investigation",   "ability": "INT", "icon": "ui/icons_extra/skills/skill_investigation.png"},
    "stealth":         {"name": "Stealth",         "ability": "DEX", "icon": "ui/icons_extra/skills/skill_stealth.png"},
    "sleight_of_hand": {"name": "Sleight of Hand", "ability": "DEX", "icon": "ui/icons_extra/skills/skill_sleight_of_hand.png"},
    "perception":      {"name": "Perception",      "ability": "WIS", "icon": "ui/icons_extra/skills/skill_perception.png"},
    "survival":        {"name": "Survival",        "ability": "WIS", "icon": "ui/icons_extra/skills/skill_survival.png"},
}

CLASSES: dict[str, dict] = {
    "vanguard": {
        "id": "vanguard",
        "name": "Vanguard",
        "summary": "Iron-willed protector who commands rooms through sheer resolve.",
        "bonuses": {"STR": 2, "CON": 1},
        "proficiencies": ["intimidation", "survival"],
        "starting_item": "item_dagger",
        "hp_max": 32,
        "resolve_max": 24,
        "icon": "ui/rpg_systems/classes_stats/class_vanguard.png",
    },
    "shadowblade": {
        "id": "shadowblade",
        "name": "Shadowblade",
        "summary": "Silver-tongued infiltrator who slips past locks and lies alike.",
        "bonuses": {"DEX": 2, "CHA": 1},
        "proficiencies": ["stealth", "deception", "sleight_of_hand"],
        "starting_item": "item_lockpick",
        "hp_max": 26,
        "resolve_max": 24,
        "icon": "ui/rpg_systems/classes_stats/class_shadowblade.png",
    },
    "arcanist": {
        "id": "arcanist",
        "name": "Arcanist",
        "summary": "Scholar of forbidden seals who decodes academy secrets.",
        "bonuses": {"INT": 2, "WIS": 1},
        "proficiencies": ["arcana", "investigation"],
        "starting_item": "item_spellbook",
        "hp_max": 22,
        "resolve_max": 30,
        "icon": "ui/rpg_systems/classes_stats/class_arcanist.png",
    },
    "alchemist": {
        "id": "alchemist",
        "name": "Alchemist",
        "summary": "Field brewer able to stabilize Hollowed minds and talk shop with Doctor Voss.",
        "bonuses": {"INT": 2, "CON": 1},
        "proficiencies": ["investigation", "survival", "arcana"],
        "starting_item": "item_health_vial",
        "hp_max": 26,
        "resolve_max": 26,
        "icon": "ui/rpg_systems/classes_stats/class_alchemist.png",
    },
    "oathspeaker": {
        "id": "oathspeaker",
        "name": "Oathspeaker",
        "summary": "Diplomat and lie-catcher capable of turning bitter bosses into allies.",
        "bonuses": {"CHA": 2, "WIS": 1},
        "proficiencies": ["persuasion", "insight"],
        "starting_item": "item_signet_ring",
        "hp_max": 24,
        "resolve_max": 30,
        "icon": "ui/rpg_systems/classes_stats/class_oathspeaker.png",
    },
    "crow_touched": {
        "id": "crow_touched",
        "name": "Crow-Touched",
        "summary": "Occult seer attuned to the Lake of Sorrows and its dark bargains.",
        "bonuses": {"WIS": 2, "CHA": 1},
        "proficiencies": ["insight", "perception", "arcana"],
        "starting_item": "item_crow_feather",
        "hp_max": 24,
        "resolve_max": 28,
        "icon": "ui/rpg_systems/classes_stats/class_crow_touched.png",
    },
}

# All 19 named characters — each with a UNIQUE voice profile (Kokoro voice + speed + pitch + acoustic filter)
CHARACTERS: dict[str, dict] = {
    "mc_default": {
        "id": "mc_default", "name": "Kaelia", "title": "Ember-Kin Wanderer",
        "portrait_dir": "portraits/mc_default", "particle": "amber", "faction": "resistance", "core": True,
        "voice": {"kokoro": "af_heart", "speed": 1.00, "pitch": 1.00, "fx": "warm", "exaggeration": 0.50},
    },
    "feathered_armor": {
        "id": "feathered_armor", "name": "Morgana", "title": "Raven-Mantled Guide",
        "portrait_dir": "portraits/feathered_armor", "particle": "ash", "faction": "resistance", "core": True,
        "voice": {"kokoro": "bf_isabella", "speed": 0.94, "pitch": 0.95, "fx": "gothic_reverb", "exaggeration": 0.45},
    },
    "alchemist_boss": {
        "id": "alchemist_boss", "name": "Doctor Voss", "title": "The Lightning Surgeon",
        "portrait_dir": "portraits/alchemist_boss", "particle": "cyan", "faction": "academy", "core": True,
        "voice": {"kokoro": "bf_emma", "speed": 1.06, "pitch": 0.98, "fx": "crisp_lab", "exaggeration": 0.65},
    },
    "jinn": {
        "id": "jinn", "name": "Jinn, the Oathbreaker", "title": "Hollow-Winged Betrayer",
        "portrait_dir": "portraits/jinn", "particle": "ash", "faction": "crimson_court", "core": True,
        "voice": {"kokoro": "am_onyx", "speed": 0.86, "pitch": 0.82, "fx": "monstrous_crow", "exaggeration": 0.78},
    },
    "fiddlestik": {
        "id": "fiddlestik", "name": "Fiddlestik, the Red-Eyed", "title": "The Left Behind",
        "portrait_dir": "portraits/fiddlestik", "particle": "crimson", "faction": "resistance", "core": True,
        "voice": {"kokoro": "am_puck", "speed": 0.90, "pitch": 0.88, "fx": "raspy_straw", "exaggeration": 0.75},
    },
    "empress": {
        "id": "empress", "name": "Empress Camille", "title": "Monarch of the Crimson Court",
        "portrait_dir": "portraits/empress", "particle": "crimson", "faction": "crimson_court", "core": True,
        "voice": {"kokoro": "bf_lily", "speed": 0.88, "pitch": 0.92, "fx": "cathedral_echo", "exaggeration": 0.60},
    },
    "emerald_sorceress": {
        "id": "emerald_sorceress", "name": "Empress Python", "title": "Usurper of the Emerald Sanctum",
        "portrait_dir": "portraits/emerald_sorceress", "particle": "emerald", "faction": "emerald_empire", "core": True,
        "voice": {"kokoro": "af_aoede", "speed": 0.97, "pitch": 0.96, "fx": "arcane_shimmer", "exaggeration": 0.70},
    },
    "gnome_tinkerer": {
        "id": "gnome_tinkerer", "name": "Doctor Fletch", "title": "Clockwork Prodigy",
        "portrait_dir": "portraits/gnome_tinkerer", "particle": "cyan", "faction": "academy", "core": True,
        "voice": {"kokoro": "bm_fable", "speed": 1.12, "pitch": 1.12, "fx": "workshop", "exaggeration": 0.70},
    },
    "elder_arcanist": {
        "id": "elder_arcanist", "name": "Master Tori", "title": "Elder Arcanist",
        "portrait_dir": "portraits/elder_arcanist", "particle": "amber", "faction": "academy", "core": True,
        "voice": {"kokoro": "bm_george", "speed": 0.89, "pitch": 0.90, "fx": "library_warm", "exaggeration": 0.40},
    },
    "lumi": {
        "id": "lumi", "name": "Lumi", "title": "Fey Light Mage",
        "portrait_dir": "portraits/lumi", "particle": "amber", "faction": "resistance", "core": False,
        "voice": {"kokoro": "af_sky", "speed": 1.04, "pitch": 1.08, "fx": "arcane_shimmer", "exaggeration": 0.55},
    },
    "baski": {
        "id": "baski", "name": "Baski", "title": "Shadow Duelist",
        "portrait_dir": "portraits/baski", "particle": "cyan", "faction": "resistance", "core": False,
        "voice": {"kokoro": "am_echo", "speed": 1.02, "pitch": 0.96, "fx": "gothic_reverb", "exaggeration": 0.50},
    },
    "rouge": {
        "id": "rouge", "name": "Rouge", "title": "Tiefling Witch",
        "portrait_dir": "portraits/rouge", "particle": "crimson", "faction": "resistance", "core": False,
        "voice": {"kokoro": "af_bella", "speed": 1.03, "pitch": 1.03, "fx": "warm", "exaggeration": 0.65},
    },
    "stephan": {
        "id": "stephan", "name": "Stephan", "title": "Vanguard Knight",
        "portrait_dir": "portraits/stephan", "particle": "amber", "faction": "resistance", "core": False,
        "voice": {"kokoro": "am_liam", "speed": 0.99, "pitch": 1.00, "fx": "warm", "exaggeration": 0.55},
    },
    "sova": {
        "id": "sova", "name": "Sova", "title": "Night Ranger",
        "portrait_dir": "portraits/sova", "particle": "ash", "faction": "emerald_empire", "core": False,
        "voice": {"kokoro": "am_fenrir", "speed": 0.93, "pitch": 0.91, "fx": "gothic_reverb", "exaggeration": 0.45},
    },
    "celeste": {
        "id": "celeste", "name": "Celeste", "title": "Amethyst Cleric",
        "portrait_dir": "portraits/celeste", "particle": "ash", "faction": "academy", "core": False,
        "voice": {"kokoro": "bf_alice", "speed": 0.95, "pitch": 1.01, "fx": "cathedral_echo", "exaggeration": 0.45},
    },
    "vex": {
        "id": "vex", "name": "Vex", "title": "Owlin Scout",
        "portrait_dir": "portraits/vex", "particle": "amber", "faction": "resistance", "core": False,
        "voice": {"kokoro": "bm_daniel", "speed": 1.05, "pitch": 1.07, "fx": "crisp_lab", "exaggeration": 0.60},
    },
    "brynn": {
        "id": "brynn", "name": "Brynn", "title": "Half-Orc Bruiser",
        "portrait_dir": "portraits/brynn", "particle": "amber", "faction": "emerald_empire", "core": False,
        "voice": {"kokoro": "am_adam", "speed": 0.91, "pitch": 0.85, "fx": "warm", "exaggeration": 0.65},
    },
    "kora": {
        "id": "kora", "name": "Kora", "title": "Shadow Thief",
        "portrait_dir": "portraits/kora", "particle": "cyan", "faction": "resistance", "core": False,
        "voice": {"kokoro": "af_nova", "speed": 1.08, "pitch": 1.04, "fx": "crisp_lab", "exaggeration": 0.60},
    },
    "brigette": {
        "id": "brigette", "name": "Brigette", "title": "Iron Vanguard",
        "portrait_dir": "portraits/brigette", "particle": "amber", "faction": "academy", "core": False,
        "voice": {"kokoro": "af_jessica", "speed": 0.96, "pitch": 0.95, "fx": "warm", "exaggeration": 0.55},
    },
    # --- Expansion Cast: The Ashen Eclipse & Abyssal Patrons (6 Characters) ---
    "eclipse_light": {
        "id": "eclipse_light", "name": "Solenne", "title": "The Pale Radiance",
        "portrait_dir": "portraits/eclipse_light", "particle": "amber", "faction": "academy", "core": True,
        "voice": {"kokoro": "af_sarah", "speed": 0.90, "pitch": 1.04, "fx": "celestial_chorus", "exaggeration": 0.55},
    },
    "eclipse_shadow": {
        "id": "eclipse_shadow", "name": "Nyxara", "title": "The Umbral Sovereign",
        "portrait_dir": "portraits/eclipse_shadow", "particle": "cyan", "faction": "crimson_court", "core": True,
        "voice": {"kokoro": "af_kore", "speed": 0.88, "pitch": 0.92, "fx": "void_whisper", "exaggeration": 0.60},
    },
    "pale_inquisitor": {
        "id": "pale_inquisitor", "name": "Sister Isolde", "title": "The Pale Confessor",
        "portrait_dir": "portraits/pale_inquisitor", "particle": "ash", "faction": "academy", "core": True,
        "voice": {"kokoro": "af_river", "speed": 0.94, "pitch": 0.96, "fx": "cathedral_stone", "exaggeration": 0.50},
    },
    "eye_tyrant": {
        "id": "eye_tyrant", "name": "Vorgath", "title": "The Abyssal Gaze",
        "portrait_dir": "portraits/eye_tyrant", "particle": "cyan", "faction": "crimson_court", "core": True,
        "voice": {"kokoro": "am_michael", "speed": 0.84, "pitch": 0.78, "fx": "abyssal_monolith", "exaggeration": 0.85},
    },
    "spore_empress": {
        "id": "spore_empress", "name": "Empress Vaelora", "title": "The Spore-Mother",
        "portrait_dir": "portraits/spore_empress", "particle": "emerald", "faction": "emerald_empire", "core": True,
        "voice": {"kokoro": "af_alloy", "speed": 0.87, "pitch": 0.95, "fx": "mycelial_haze", "exaggeration": 0.65},
    },
    "shadow_duelist": {
        "id": "shadow_duelist", "name": "Cassian", "title": "The Twin-Ash Blade",
        "portrait_dir": "portraits/shadow_duelist", "particle": "crimson", "faction": "resistance", "core": True,
        "voice": {"kokoro": "bm_lewis", "speed": 0.96, "pitch": 0.93, "fx": "smoke_and_steel", "exaggeration": 0.55},
    },
}

ITEMS: dict[str, dict] = {
    "item_health_vial":    {"id": "item_health_vial",    "name": "Crimson Vitality Vial", "rarity": "common",    "category": "consumable", "icon": "ui/rpg_systems/inventory_items/item_health_vial.png",    "desc": "Restores +8 HP when imbibed.", "effect": {"hp": 8}},
    "item_voss_syringe":   {"id": "item_voss_syringe",   "name": "Doctor Voss's Serum",      "rarity": "rare",      "category": "consumable", "icon": "ui/rpg_systems/inventory_items/item_voss_syringe.png",   "desc": "Stabilizes Hollowed minds (+8 Resolve, cures Hollowed).", "effect": {"resolve": 8}},
    "item_arcane_scroll":  {"id": "item_arcane_scroll",  "name": "Academy Seal Scroll",   "rarity": "uncommon",  "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_arcane_scroll.png",  "desc": "Grants Advantage on Arcana checks at the Academy.", "effect": {"advantage_skill": "arcana"}},
    "item_skeleton_key":   {"id": "item_skeleton_key",   "name": "Wrought Skeleton Key",  "rarity": "uncommon",  "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_skeleton_key.png",   "desc": "Unlocks sealed vaults and shortcuts.", "effect": {}},
    "item_gold_pouch":     {"id": "item_gold_pouch",     "name": "Heavy Gold Pouch",      "rarity": "common",    "category": "relic",      "icon": "ui/rpg_systems/inventory_items/item_gold_pouch.png",     "desc": "Bribes guards and funds tavern contracts.", "effect": {"gold": 50}},
    "item_lantern":        {"id": "item_lantern",        "name": "Ember-Kin Lantern",     "rarity": "legendary", "category": "relic",      "icon": "ui/rpg_systems/inventory_items/item_lantern.png",        "desc": "Kaelia's warm lantern. Shields against the Hollowing.", "effect": {"passive_bonus": "perception"}},
    "item_crow_feather":   {"id": "item_crow_feather",   "name": "Black Crow Feather",    "rarity": "cursed",    "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_crow_feather.png",   "desc": "Touched by Empress Camille's court. Unlocks occult dialogue.", "effect": {"advantage_skill": "insight"}},
    "item_straw_charm":    {"id": "item_straw_charm",    "name": "Fiddlestik's Charm",    "rarity": "rare",      "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_straw_charm.png",    "desc": "Proof of Jinn's old friendship. Crucial to redeeming Jinn.", "effect": {"advantage_skill": "persuasion"}},
    "item_dagger":         {"id": "item_dagger",         "name": "Gothic Iron Dagger",    "rarity": "common",    "category": "relic",      "icon": "ui/rpg_systems/inventory_items/item_dagger.png",         "desc": "Grants +1 to Intimidation rolls.", "effect": {"skill_bonus": {"intimidation": 1}}},
    "item_spellbook":      {"id": "item_spellbook",      "name": "Master Tori's Tome",    "rarity": "rare",      "category": "relic",      "icon": "ui/rpg_systems/inventory_items/item_spellbook.png",      "desc": "Grants +1 to Arcana & Investigation rolls.", "effect": {"skill_bonus": {"arcana": 1, "investigation": 1}}},
    "item_signet_ring":    {"id": "item_signet_ring",    "name": "Oathspeaker Signet",    "rarity": "uncommon",  "category": "relic",      "icon": "ui/rpg_systems/inventory_items/item_signet_ring.png",    "desc": "Grants +1 to Persuasion rolls.", "effect": {"skill_bonus": {"persuasion": 1}}},
    "item_clockwork_gear": {"id": "item_clockwork_gear", "name": "Fletch's Aether Gear",  "rarity": "rare",      "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_clockwork_gear.png", "desc": "Hums with clean blue energy. Counters Empress Python's wards.", "effect": {}},
    "item_ancient_map":    {"id": "item_ancient_map",    "name": "Valley Leyline Map",    "rarity": "uncommon",  "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_ancient_map.png",    "desc": "Reveals hidden shortcuts across all 5 districts.", "effect": {}},
    "item_emerald_shard":  {"id": "item_emerald_shard",  "name": "Emerald Fire Shard",    "rarity": "cursed",    "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_emerald_shard.png",  "desc": "Pulsing shard of Empress Python's forbidden flame.", "effect": {}},
    "item_lockpick":       {"id": "item_lockpick",       "name": "Thief's Lockpicks",     "rarity": "common",    "category": "relic",      "icon": "ui/rpg_systems/inventory_items/item_lockpick.png",       "desc": "Grants +1 to Stealth & Sleight of Hand.", "effect": {"skill_bonus": {"stealth": 1, "sleight_of_hand": 1}}},
    "item_crimson_crown":  {"id": "item_crimson_crown",  "name": "Shard of Crimson Crown","rarity": "legendary", "category": "clue",       "icon": "ui/rpg_systems/inventory_items/item_crimson_crown.png",  "desc": "Symbol of Empress Camille's dominion over the Lake.", "effect": {}},
}

DISTRICTS: dict[str, dict] = {
    "hearth_tavern": {
        "id": "hearth_tavern", "name": "The Hearth Tavern", "act": 0,
        "bg": "backgrounds/1080p/02_hearth_tavern.png", "music": "03_tavern_camp",
        "pin": "ui/rpg_systems/map_factions/pin_tavern_safe.png", "x_pct": 24, "y_pct": 64,
        "desc": "Warm safe camp for party banter, tavern rumors, and contract boards.",
    },
    "cathedral_quarter": {
        "id": "cathedral_quarter", "name": "Cathedral Quarter", "act": 1,
        "bg": "backgrounds/1080p/01_cathedral_street.png", "music": "04_gothic_exploration",
        "pin": "ui/rpg_systems/map_factions/pin_boss_danger.png", "x_pct": 46, "y_pct": 42,
        "desc": "Moonlit gothic streets overshadowed by Doctor Voss's lightning spire.",
    },
    "arcane_academy": {
        "id": "arcane_academy", "name": "Arcane Academy", "act": 2,
        "bg": "backgrounds/1080p/05_arcane_academy.png", "music": "05_mystery_tension",
        "pin": "ui/rpg_systems/map_factions/pin_quest_active.png", "x_pct": 74, "y_pct": 30,
        "desc": "Master Tori's vaulted halls, torn between Doctor Fletch and Empress Python.",
    },
    "dead_cornfield": {
        "id": "dead_cornfield", "name": "The Dead Cornfield", "act": 3,
        "bg": "backgrounds/1080p/09_dead_cornfield.png", "music": "07_tragedy_betrayal",
        "pin": "ui/rpg_systems/map_factions/pin_location.png", "x_pct": 28, "y_pct": 28,
        "desc": "Desolate stalks where Fiddlestik was betrayed by Jinn, the Oathbreaker.",
    },
    "lake_of_sorrows": {
        "id": "lake_of_sorrows", "name": "Lake of Sorrows", "act": 4,
        "bg": "backgrounds/1080p/11_lake_of_sorrows.png", "music": "06_boss_showdown",
        "pin": "ui/rpg_systems/map_factions/pin_boss_danger.png", "x_pct": 68, "y_pct": 70,
        "desc": "Cursed waters leading to Empress Camille's ruined cathedral sanctum.",
    },
}

FACTIONS: dict[str, dict] = {
    "academy":        {"id": "academy",        "name": "Arcane Academy",  "icon": "ui/icons_extra/factions_twists/faction_academy.png"},
    "emerald_empire": {"id": "emerald_empire", "name": "Emerald Empire",  "icon": "ui/icons_extra/factions_twists/faction_emerald_empire.png"},
    "crimson_court":  {"id": "crimson_court",  "name": "Crimson Court",   "icon": "ui/icons_extra/factions_twists/faction_crimson_court.png"},
    "resistance":     {"id": "resistance",     "name": "City Resistance", "icon": "ui/icons_extra/factions_twists/faction_resistance.png"},
}

NIGHTLY_TWISTS: list[dict] = [
    {"id": "blood_moon",     "name": "Blood Moon",     "dc_delta": 1,  "icon": "ui/icons_extra/factions_twists/twist_blood_moon.png",     "desc": "Crimson moonlight heightens tension (+1 DC, bonus XP on success)."},
    {"id": "alchemical_fog", "name": "Alchemical Fog", "dc_delta": 0,  "icon": "ui/icons_extra/factions_twists/twist_alchemical_fog.png", "desc": "Eerie green mist blankets the alleys (Advantage on Stealth & Arcana)."},
    {"id": "impostor_spy",   "name": "Impostor Spy",   "dc_delta": 0,  "icon": "ui/icons_extra/factions_twists/twist_impostor_spy.png",   "desc": "Someone in the district is lying (Insight reveals secret rewards)."},
    {"id": "ticking_clock",  "name": "Ticking Clock",  "dc_delta": 1,  "icon": "ui/icons_extra/factions_twists/twist_ticking_clock.png",  "desc": "Every choice echoes twice as loudly (+25 gold & double affinity swings)."},
]

MUSIC_TRACKS: dict[str, str] = {
    "01_starting_screen":    "audio/music/01_starting_screen.mp3",
    "02_loading_screen":     "audio/music/02_loading_screen.ogg",
    "03_tavern_camp":        "audio/music/03_tavern_camp.mp3",
    "04_gothic_exploration": "audio/music/04_gothic_exploration.mp3",
    "05_mystery_tension":    "audio/music/05_mystery_tension.ogg",
    "06_boss_showdown":      "audio/music/06_boss_showdown.mp3",
    "07_tragedy_betrayal":   "audio/music/07_tragedy_betrayal.mp3",
}

LOADING_SCREENS: list[dict] = [
    {"id": "ls1", "file": "poski_loading_screen.png",   "tip": "Doctor Voss's lightning coils stabilize Hollowed minds - listen before striking."},
    {"id": "ls2", "file": "poski_loading_screen_2.png", "tip": "Jinn still wears a torn scrap of his old green scarecrow tunic."},
    {"id": "ls3", "file": "poski_loading_screen_3.png", "tip": "Empress Python and Doctor Fletch were once Master Tori's top rival students."},
    {"id": "ls4", "file": "poski_loading_screen_4.png", "tip": "Recruited allies grant Advantage during Empress Camille's final showdown."},
]

ALL_BACKGROUNDS: list[str] = [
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
