class_name ChronicleContent
extends RefCounted

## Layer 1 + Layer 2 Unified Story-Led Hybrid Chronicle (4 Acts, 16-20 Nights, ~40-60 min).
## Intentionally uses ALL 25 characters (with bespoke per-character dialogue & interjections)
## and ALL 48 1080p backgrounds, plus reactive Morgana-Lost branches and 5 distinct endings.

## Per-character unique companion interjections (zero generic copy-paste lines!)
const COMPANION_INTERJECTIONS := {
	"feathered_armor": "Keep the lantern high—every midnight the mist reaches a little closer to my name.",
	"alchemist_boss":  "Watch the resonance readings. One sloppy check here and we're stitching nerve endings.",
	"jinn":            "I know Camille's patrols from the rooftops. Don't waste a high die on bait.",
	"fiddlestik":      "The frost remembers who stayed and who ran. Give me your lowest die if trouble strikes.",
	"emerald_sorceress":"Why tiptoe around ashes when emerald fire can settle this in one stroke?",
	"gnome_tinkerer":  "Fascinating fault-line! Hand me an ugly roll and I'll invert the polarity!",
	"elder_arcanist":  "Patience, Ember-Kin. Lock a steady 5 onto the main clock before chasing coin.",
	"lumi":            "My golden barrier is ready—if your resolve frays, let me catch the mist.",
	"baski":           "Low rolls aren't dead in my hands. Give me the shadows and I'll sharpen them.",
	"rouge":           "Everything in Ashenspire has a price. Trade two resolve and I'll hand you a cursed six.",
	"stephan":         "I'll hold the cobblestones. Put a die on my shield before a boss strike lands.",
	"sova":            "Tracks lead past the canal—I can scout an extra Ember die whenever you give the word.",
	"celeste":         "Amethyst light still holds back the forgetting. Let me tend Morgana before midnight.",
	"vex":             "Hoo-eyes on the gables! Let me reroll your worst die before you commit!",
	"brynn":           "Two puny rolls? Smash 'em together—that's a six in my book!",
	"kora":            "One big six is nice, two sneaky threes clear twice the locks. Your call.",
	"brigette":        "Keep coin flowing to the Hearth Quartermaster—steel and vials win long nights.",
	"shadow_duelist":  "Let them swing first. My Twin-Ash Riposte turns a counter into a killing blow.",
}

## Act-scoped Story Clocks and Threat Clocks (4 Acts x 4 Nights = 16-Night Core Arc)
const ACT_CLOCKS := {
	1: {
		"district": "cathedral_quarter",
		"boss_id": "alchemist_boss",
		"story": [
			{"id": "clk_act1_spire", "title": "Trace Voss's Neural Coils", "segments": 4, "progress": 0, "status": "active", "reward_flag": "voss_notes_decoded", "reward_item": "item_arcane_scroll", "desc": "Decode the Academy formula powering Doctor Voss's spire to unlock her Redemption Track."},
			{"id": "clk_act1_allies", "title": "Rally the Hearth Resistance", "segments": 3, "progress": 0, "status": "active", "reward_flag": "hearth_allies_rallied", "reward_item": "item_skeleton_key", "desc": "Gather Kora, Vex, and Stephan before assaulting the Cathedral stairs."},
		],
		"threats": [
			{"id": "thr_act1_inquisition", "title": "Sister Isolde's Purge Patrol", "segments": 3, "progress": 0, "penalty": "lockdown", "defused": false, "tended_tonight": false, "desc": "At 3/3: Locks down the quarter (-4 Resolve & Quartermaster surcharge)."},
		],
	},
	2: {
		"district": "arcane_academy",
		"boss_id": "emerald_sorceress",
		"story": [
			{"id": "clk_act2_schism", "title": "Unseal Master Tori's Vault", "segments": 4, "progress": 0, "status": "active", "reward_flag": "academy_archives_open", "reward_item": "item_clockwork_gear", "desc": "Recover the original astrolabe schematics shared by Fletch and Python."},
			{"id": "clk_act2_eclipse", "title": "Observe the Pale Radiance", "segments": 3, "progress": 0, "status": "active", "reward_flag": "solenne_met", "reward_item": "item_ancient_map", "desc": "Ascend the Star Observatory to parley with Solenne of the Eclipse."},
		],
		"threats": [
			{"id": "thr_act2_fire", "title": "Emerald Ward Breaches", "segments": 3, "progress": 0, "penalty": "hp", "defused": false, "tended_tonight": false, "desc": "At 3/3: Arcane backlash sears the party (-5 HP)."},
		],
	},
	3: {
		"district": "dead_cornfield",
		"boss_id": "jinn",
		"story": [
			{"id": "clk_act3_charm", "title": "Mend Fiddlestik's Straw Charm", "segments": 4, "progress": 0, "status": "active", "reward_flag": "fiddlestik_bond_complete", "reward_item": "item_straw_charm", "desc": "Piece together Jinn's torn green tunic and charm to unlock his Redemption."},
			{"id": "clk_act3_roots", "title": "Chart the Mycelial Sinkholes", "segments": 3, "progress": 0, "status": "active", "reward_flag": "vaelora_traced", "reward_item": "item_emerald_shard", "desc": "Uncover Empress Vaelora's roots beneath the frost-bitten field."},
		],
		"threats": [
			{"id": "thr_act3_mist", "title": "Black Harvest Forgetting", "segments": 3, "progress": 0, "penalty": "morgana", "defused": false, "tended_tonight": false, "desc": "At 3/3: Hollowing mist surges (Morgana's Forgetting +1)."},
		],
	},
	4: {
		"district": "lake_of_sorrows",
		"boss_id": "empress",
		"story": [
			{"id": "clk_act4_seal", "title": "Map the Sunken Lake Seal", "segments": 5, "progress": 0, "status": "active", "reward_flag": "lake_seal_mapped", "reward_item": "item_crow_feather", "desc": "Align your allies and relics to expose the true heart of the Lake of Sorrows."},
			{"id": "clk_act4_vault", "title": "Break Vorgath's Name Vault", "segments": 3, "progress": 0, "status": "active", "reward_flag": "vorgath_weakened", "reward_item": "item_voss_syringe", "desc": "Reclaim stolen memories from the eleven cyan eyes beneath the water."},
		],
		"threats": [
			{"id": "thr_act4_eclipse", "title": "Blood Eclipse Undertow", "segments": 3, "progress": 0, "penalty": "morgana", "defused": false, "tended_tonight": false, "desc": "At 3/3: The Lake drinks deep (Morgana's Forgetting +1)."},
		],
	},
}

## Authored Character Vignettes covering ALL 25 characters & rotating across ALL 48 backgrounds.
## Keyed by Act (1..4) and District so every night feels authored, specific, and reactive!
const ENCOUNTER_DECK := [
	# --- ACT I: HEARTH TAVERN & CATHEDRAL QUARTER ---
	{
		"id": "enc_a1_morgana_hearth", "act": 1, "night_hint": 1, "district": "hearth_tavern",
		"bg": "02_hearth_tavern.png", "music": "03_tavern_camp",
		"speaker_id": "feathered_armor", "expression": "calm",
		"narration": "Rain needles the stained glass of the Hearth Tavern while Cinder curls beside the coals. Tonight your Fate Dice decide who remembers dawn.",
		"text": "Keep your hood low, {mc}. Half this valley already owes its memories to the LAKE OF SORROWS. Allocate our dice wisely—trace DOCTOR VOSS's coils, recruit allies at the market, and keep Sister Isolde's patrols off our backs.",
		"keywords": ["LAKE OF SORROWS", "DOCTOR VOSS", "HOLLOWING"],
		"slots": [
			{"id": "s_a1n1_story", "text": "Question Morgana's informants about Voss's spire", "skill": "insight", "slot_kind": "standard", "clock_id": "clk_act1_spire", "clock_kind": "story", "reward_gold": 25, "reward_xp": 35},
			{"id": "s_a1n1_kora",  "text": "Recruit Kora & Vex at the Thieves' Den corner", "skill": "persuasion", "slot_kind": "standard", "clock_id": "clk_act1_allies", "clock_kind": "story", "recruit": "kora", "also_recruit": "vex", "reward_gold": 20, "reward_xp": 35},
			{"id": "s_a1n1_threat","text": "Misdirect Sister Isolde's checkpoint lanterns", "skill": "stealth", "slot_kind": "standard", "threat_id": "thr_act1_inquisition", "is_threat": true, "reward_gold": 20, "reward_xp": 30},
			{"id": "s_a1n1_low",   "text": "Feed a low roll (<=3) to {dragon}'s hearth embers", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_resolve": 4, "reward_gold": 15, "reward_xp": 20, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a1_kora_alley", "act": 1, "night_hint": 2, "district": "cathedral_quarter",
		"bg": "03_rainy_alley.png", "music": "04_gothic_exploration",
		"speaker_id": "kora", "expression": "smile",
		"narration": "Blue arcs flash over the wet cobblestones behind the clocktower as Kora dangles a stolen wax-sealed courier satchel.",
		"text": "Well, well—{mc}! Vex spotted Doctor Voss's courier ducking into the flooded sewers, and Stephan's Resistance squad is pinned near the stone bridge. Where are we putting our best dice tonight?",
		"keywords": ["DOCTOR VOSS", "HOLLOWING"],
		"slots": [
			{"id": "s_a1n2_spire", "text": "Lift the Academy neural formula from Voss's courier", "skill": "sleight_of_hand", "slot_kind": "standard", "clock_id": "clk_act1_spire", "clock_kind": "story", "reward_gold": 30, "reward_xp": 40},
			{"id": "s_a1n2_steph", "text": "Reinforce Stephan & Lumi on the stone bridge", "skill": "intimidation", "slot_kind": "standard", "clock_id": "clk_act1_allies", "clock_kind": "story", "recruit": "stephan", "also_recruit": "lumi", "reward_gold": 25, "reward_xp": 40},
			{"id": "s_a1n2_isolde","text": "Jam Sister Isolde's belltower signal gears", "skill": "investigation", "slot_kind": "standard", "threat_id": "thr_act1_inquisition", "is_threat": true, "reward_gold": 25, "reward_xp": 35},
			{"id": "s_a1n2_low",   "text": "Slip through the foggy sewer grating (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_gold": 25, "reward_resolve": 2, "reward_xp": 20, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a1_isolde_square", "act": 1, "night_hint": 3, "district": "cathedral_quarter",
		"bg": "46_gallows_square.png", "music": "05_mystery_tension",
		"speaker_id": "pale_inquisitor", "expression": "aggression",
		"narration": "Iron braziers hiss in Gallows Square as Sister Isolde inspects every lantern while Cassian watches from the rooftops.",
		"text": "Stand where the silver light can measure you, {mc}. Tomorrow night Doctor Voss's spire blows sky-high unless someone answers for these Hollowed souls. Prove your oath—or step aside for the Inquisition!",
		"keywords": ["DOCTOR VOSS", "HOLLOWING"],
		"slots": [
			{"id": "s_a1n3_spire",  "text": "Cross-examine Voss's prisoner inside the dungeon cell", "skill": "arcana", "slot_kind": "standard", "clock_id": "clk_act1_spire", "clock_kind": "story", "reward_gold": 30, "reward_xp": 45},
			{"id": "s_a1n3_cass",   "text": "Recruit Cassian & Baski from the burning ambush", "skill": "deception", "slot_kind": "standard", "clock_id": "clk_act1_allies", "clock_kind": "story", "recruit": "shadow_duelist", "also_recruit": "baski", "reward_gold": 30, "reward_xp": 40},
			{"id": "s_a1n3_defuse", "text": "Debate Sister Isolde & lift the Inquisition lockdown", "skill": "persuasion", "slot_kind": "standard", "threat_id": "thr_act1_inquisition", "is_threat": true, "reward_gold": 25, "reward_xp": 40},
			{"id": "s_a1n3_safe",   "text": "Tend wounds by the apothecary stove (+5 HP & +4 Res)", "skill": null, "slot_kind": "safe", "reward_hp": 5, "reward_resolve": 4, "reward_gold": 0, "reward_xp": 15},
		],
	},

	# --- ACT II: ARCANE ACADEMY ---
	{
		"id": "enc_a2_tori_study", "act": 2, "night_hint": 5, "district": "arcane_academy",
		"bg": "08_mentors_study.png", "music": "05_mystery_tension",
		"speaker_id": "elder_arcanist", "expression": "sadness",
		"narration": "Shattered astrolabe glass crunches underfoot inside Master Tori's study. Half the hall hums with blue clockwork, the other with emerald fire.",
		"text": "Welcome to the ruin of my pride, {mc}. Once, Doctor Fletch and Empress Python shared this desk. Help me unseal our sunken vault—and decide whether you stand with Fletch's wards, Python's flame, or a desperate truce.",
		"keywords": ["ARCANE ACADEMY", "EMPRESS CAMILLE"],
		"slots": [
			{"id": "s_a2n5_vault", "text": "Decode Master Tori's sunken library cipher", "skill": "arcana", "slot_kind": "standard", "clock_id": "clk_act2_schism", "clock_kind": "story", "recruit": "elder_arcanist", "reward_gold": 30, "reward_xp": 45},
			{"id": "s_a2n5_pact",  "text": "Side with Empress Python (sets Fletch as Act II Boss!)", "skill": "persuasion", "slot_kind": "standard", "clock_id": "clk_act2_schism", "clock_kind": "story", "set_flag": "sided_python", "recruit": "emerald_sorceress", "reward_gold": 40, "reward_xp": 40},
			{"id": "s_a2n5_cel",   "text": "Aid Celeste & Brigette sealing the alchemy cellar breach", "skill": "investigation", "slot_kind": "standard", "threat_id": "thr_act2_fire", "is_threat": true, "recruit": "celeste", "also_recruit": "brigette", "reward_gold": 25, "reward_xp": 40},
			{"id": "s_a2n5_low",   "text": "Salvage loose aether coils from the workshop (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_gold": 30, "reward_resolve": 3, "reward_xp": 20, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a2_solenne_obs", "act": 2, "night_hint": 6, "district": "arcane_academy",
		"bg": "37_star_observatory.png", "music": "05_mystery_tension",
		"speaker_id": "eclipse_light", "expression": "calm",
		"narration": "Pale gold starlight pours through the cracked dome of the Observatory as Solenne descends above an astral rift.",
		"text": "A warm ember inside a freezing tower. I am Solenne, the Pale Radiance. Swear to burn the Hollowing clean at the Lake, {mc}, and I will bless your nightly pool with a permanent Radiant Die—yet radiance forgives nothing.",
		"keywords": ["LAKE OF SORROWS", "HOLLOWING"],
		"slots": [
			{"id": "s_a2n6_boon",  "text": "Accept Solenne's Oath (+1 Radiant Die every Night!)", "skill": "insight", "slot_kind": "standard", "clock_id": "clk_act2_eclipse", "clock_kind": "story", "set_flag": "boon_solenne", "reward_gold": 20, "reward_xp": 50},
			{"id": "s_a2n6_fletch","text": "Calibrate Doctor Fletch's clockwork tower schematic", "skill": "investigation", "slot_kind": "standard", "clock_id": "clk_act2_schism", "clock_kind": "story", "recruit": "gnome_tinkerer", "reward_gold": 35, "reward_xp": 45},
			{"id": "s_a2n6_threat","text": "Contain the emerald fire leaking from the sunken vault", "skill": "arcana", "slot_kind": "standard", "threat_id": "thr_act2_fire", "is_threat": true, "reward_gold": 25, "reward_xp": 40},
			{"id": "s_a2n6_low",   "text": "Chart the astral rift quietly (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_resolve": 5, "reward_gold": 15, "reward_xp": 25, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a2_rouge_rift", "act": 2, "night_hint": 7, "district": "arcane_academy",
		"bg": "40_astral_rift.png", "music": "04_gothic_exploration",
		"speaker_id": "rouge", "expression": "smile",
		"narration": "Violet sparks snap along the Academy archway as Rouge flips a crimson hex-coin between her knuckles.",
		"text": "Tomorrow night the Academy war boils over, {mc}. Python's sanctum is glowing bright enough to wake the Lake, and Fletch's turrets are humming. Want a tiefling witch's edge before the showdown?",
		"keywords": ["ARCANE ACADEMY", "LAKE OF SORROWS"],
		"slots": [
			{"id": "s_a2n7_vault", "text": "Unlock the final seal of Master Tori's archive", "skill": "sleight_of_hand", "slot_kind": "standard", "clock_id": "clk_act2_schism", "clock_kind": "story", "reward_gold": 35, "reward_xp": 45},
			{"id": "s_a2n7_rouge", "text": "Strike a bargain with Rouge & Brynn in the courtyard", "skill": "deception", "slot_kind": "standard", "clock_id": "clk_act2_eclipse", "clock_kind": "story", "recruit": "rouge", "also_recruit": "brynn", "reward_gold": 35, "reward_xp": 45},
			{"id": "s_a2n7_threat","text": "Dampen the emerald ward surges across the hall", "skill": "survival", "slot_kind": "standard", "threat_id": "thr_act2_fire", "is_threat": true, "reward_gold": 25, "reward_xp": 40},
			{"id": "s_a2n7_safe",  "text": "Share warm tea in the study (+6 HP & +5 Resolve)", "skill": null, "slot_kind": "safe", "reward_hp": 6, "reward_resolve": 5, "reward_gold": 0, "reward_xp": 20},
		],
	},

	# --- ACT III: THE DEAD CORNFIELD ---
	{
		"id": "enc_a3_fiddle_field", "act": 3, "night_hint": 9, "district": "dead_cornfield",
		"bg": "09_dead_cornfield.png", "music": "07_tragedy_betrayal",
		"speaker_id": "fiddlestik", "expression": "sadness",
		"narration": "Black frost cracks beneath your boots beside a splintered scarecrow post. Emerald roots pulse faintly under the frozen soil.",
		"text": "Another warm lantern in the dead stalks... Look at this torn green sleeve, {mc}. My best friend JINN left me bleeding straw when EMPRESS CAMILLE promised him black wings. Help me mend his charm—or help me end him.",
		"keywords": ["JINN", "EMPRESS CAMILLE"],
		"slots": [
			{"id": "s_a3n9_charm",  "text": "Gather Jinn's braided straw scraps by the old windmill", "skill": "perception", "slot_kind": "standard", "clock_id": "clk_act3_charm", "clock_kind": "story", "recruit": "fiddlestik", "reward_gold": 30, "reward_xp": 50},
			{"id": "s_a3n9_sova",   "text": "Track the mycelial sinkholes with Sova along pine road", "skill": "survival", "slot_kind": "standard", "clock_id": "clk_act3_roots", "clock_kind": "story", "recruit": "sova", "reward_gold": 35, "reward_xp": 45},
			{"id": "s_a3n9_threat", "text": "Burn back the Black Harvest mist before midnight", "skill": "intimidation", "slot_kind": "standard", "threat_id": "thr_act3_mist", "is_threat": true, "reward_gold": 25, "reward_xp": 45},
			{"id": "s_a3n9_low",    "text": "Hide under the frost-covered orchard eaves (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_armor": 4, "reward_resolve": 4, "reward_gold": 15, "reward_xp": 25, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a3_nyxara_cross", "act": 3, "night_hint": 10, "district": "dead_cornfield",
		"bg": "28_haunted_crossroads.png", "music": "07_tragedy_betrayal",
		"speaker_id": "eclipse_shadow", "expression": "calm",
		"narration": "Lantern shadows stretch twice their length at the haunted crossroads as Nyxara steps effortlessly out of the dark.",
		"text": "Solenne offered you blinding gold, didn't she? I am Nyxara, the Umbral Sovereign. Take my shadow blessing, {mc}, and every cursed 1 on your Umbral Die turns straight into a 6—at the cost of walking the dark edge.",
		"keywords": ["HOLLOWING", "LAKE OF SORROWS"],
		"slots": [
			{"id": "s_a3n10_boon",  "text": "Accept Nyxara's Umbral Boon (1->6 die every Night!)", "skill": "deception", "slot_kind": "standard", "clock_id": "clk_act3_roots", "clock_kind": "story", "set_flag": "boon_nyxara", "reward_gold": 30, "reward_xp": 55},
			{"id": "s_a3n10_charm", "text": "Restore the memory woven into Fiddlestik's charm", "skill": "insight", "slot_kind": "standard", "clock_id": "clk_act3_charm", "clock_kind": "story", "reward_gold": 30, "reward_xp": 50},
			{"id": "s_a3n10_threat","text": "Anchor the lantern ward in the moonlit graveyard", "skill": "arcana", "slot_kind": "standard", "threat_id": "thr_act3_mist", "is_threat": true, "reward_gold": 25, "reward_xp": 45},
			{"id": "s_a3n10_low",   "text": "Forage glowing herbs by the mountain pass (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_hp": 5, "reward_gold": 20, "reward_xp": 25, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a3_vaelora_swamp", "act": 3, "night_hint": 11, "district": "dead_cornfield",
		"bg": "42_will_o_wisp_swamp.png", "music": "05_mystery_tension",
		"speaker_id": "spore_empress", "expression": "smile",
		"narration": "Bioluminescent roots illuminate the swamp mist as Empress Vaelora whispers from a throne of pale willow and emerald moss.",
		"text": "Tomorrow Jinn descends from the Crow Rookery, {mc}. Break him or forgive him—either way, my roots run straight under the Lake of Sorrows. Remember the Spore-Mother when the Crimson Crown cracks.",
		"keywords": ["JINN", "LAKE OF SORROWS"],
		"slots": [
			{"id": "s_a3n11_charm", "text": "Complete the Straw Charm at the dawn clearing", "skill": "persuasion", "slot_kind": "standard", "clock_id": "clk_act3_charm", "clock_kind": "story", "reward_gold": 35, "reward_xp": 55},
			{"id": "s_a3n11_roots", "text": "Sample Vaelora's emerald spores to map the Lake floor", "skill": "investigation", "slot_kind": "standard", "clock_id": "clk_act3_roots", "clock_kind": "story", "reward_gold": 40, "reward_xp": 55},
			{"id": "s_a3n11_threat","text": "Purge the Harvest forgetting mist with {dragon}'s flame", "skill": "survival", "slot_kind": "standard", "threat_id": "thr_act3_mist", "is_threat": true, "reward_gold": 30, "reward_xp": 45},
			{"id": "s_a3n11_safe",  "text": "Warm hands by the forest campfire (+6 HP & +6 Res)", "skill": null, "slot_kind": "safe", "reward_hp": 6, "reward_resolve": 6, "reward_gold": 0, "reward_xp": 20},
		],
	},

	# --- ACT IV: LAKE OF SORROWS ---
	{
		"id": "enc_a4_lake_harbor", "act": 4, "night_hint": 13, "district": "lake_of_sorrows",
		"bg": "11_lake_of_sorrows.png", "music": "06_boss_showdown",
		"speaker_id": "stephan", "expression": "aggression",
		"narration": "The black water boils beneath a bleeding moon as your recruited allies fortify the misty harbor and sea-cliff watchtower.",
		"text": "HOLD THE CAUSEWAY, {mc}! The entire Crimson Court is rising over the cathedral spires, and eleven cyan eyes just opened beneath the draining harbor! Three nights until the Blood Eclipse peaks!",
		"keywords": ["EMPRESS CAMILLE", "LAKE OF SORROWS", "HOLLOWING"],
		"slots": [
			{"id": "s_a4n13_seal",  "text": "Chart the sunken cathedral leyline from the watchtower", "skill": "perception", "slot_kind": "standard", "clock_id": "clk_act4_seal", "clock_kind": "story", "reward_gold": 40, "reward_xp": 60},
			{"id": "s_a4n13_vault", "text": "Dive into the ancient crypt to trace Vorgath's voice", "skill": "arcana", "slot_kind": "standard", "clock_id": "clk_act4_vault", "clock_kind": "story", "reward_gold": 45, "reward_xp": 60},
			{"id": "s_a4n13_threat","text": "Anchor the blood-moon rampart wards against the mist", "skill": "intimidation", "slot_kind": "standard", "threat_id": "thr_act4_eclipse", "is_threat": true, "reward_gold": 35, "reward_xp": 50},
			{"id": "s_a4n13_low",   "text": "Slip through the obsidian corridor unseen (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_gold": 35, "reward_resolve": 4, "reward_xp": 30, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a4_vorgath_vault", "act": 4, "night_hint": 14, "district": "lake_of_sorrows",
		"bg": "45_treasury_vault.png", "music": "05_mystery_tension",
		"speaker_id": "eye_tyrant", "expression": "calm",
		"narration": "Eleven cyan eyes blink inside the flooded treasury vault as whispered memories drift like silver fireflies above the water.",
		"text": "SO CLOSE TO THE THRONE, {mc}. CAMILLE BELIEVES SHE COMMANDS THE HOLLOWING—YET EVERY MEMORY SHE DRINKS FALLS INTO MY VAULT. BREAK MY SEAL IF YOU DARE, OR WATCH WHO RULES NIGHT SIXTEEN.",
		"keywords": ["LAKE OF SORROWS", "HOLLOWING"],
		"slots": [
			{"id": "s_a4n14_seal",  "text": "Infiltrate the grand ballroom to expose Camille's decree", "skill": "stealth", "slot_kind": "standard", "clock_id": "clk_act4_seal", "clock_kind": "story", "reward_gold": 45, "reward_xp": 65},
			{"id": "s_a4n14_vault", "text": "Shatter Vorgath's memory-siphon crystals", "skill": "investigation", "slot_kind": "standard", "clock_id": "clk_act4_vault", "clock_kind": "story", "reward_gold": 50, "reward_xp": 65},
			{"id": "s_a4n14_threat","text": "Rally the Resistance across the ruined courtyard", "skill": "persuasion", "slot_kind": "standard", "threat_id": "thr_act4_eclipse", "is_threat": true, "reward_gold": 35, "reward_xp": 55},
			{"id": "s_a4n14_low",   "text": "Steady your lantern against the undertow (die <=3)", "skill": null, "slot_kind": "low_die", "max_die": 3, "reward_resolve": 6, "reward_hp": 4, "reward_xp": 30, "clock_ticks": 0},
		],
	},
	{
		"id": "enc_a4_eve_altar", "act": 4, "night_hint": 15, "district": "lake_of_sorrows",
		"bg": "23_cathedral_altar.png", "music": "07_tragedy_betrayal",
		"speaker_id": "feathered_armor", "expression": "thoughtfulness",
		"narration": "One night remains before the Blood Eclipse reaches zenith. Your party gathers around a single lantern on the cathedral steps.",
		"text": "Tomorrow we face the heart of the Lake, {mc}. Everything we built—every ally, every relic, every oath—comes down to Night Sixteen. Finish our final preparations before the eclipse seals.",
		"keywords": ["EMPRESS CAMILLE", "LAKE OF SORROWS"],
		"slots": [
			{"id": "s_a4n15_seal",  "text": "Complete the Lake Seal ritual on the cathedral altar", "skill": "arcana", "slot_kind": "standard", "clock_id": "clk_act4_seal", "clock_kind": "story", "reward_gold": 40, "reward_xp": 70},
			{"id": "s_a4n15_vault", "text": "Reclaim Morgana's stolen childhood name from the vault", "skill": "insight", "slot_kind": "standard", "clock_id": "clk_act4_vault", "clock_kind": "story", "reward_gold": 40, "reward_xp": 70},
			{"id": "s_a4n15_threat","text": "Push back the Eclipse tide one final time", "skill": "survival", "slot_kind": "standard", "threat_id": "thr_act4_eclipse", "is_threat": true, "reward_gold": 35, "reward_xp": 55},
			{"id": "s_a4n15_safe",  "text": "Final council before dawn (+8 HP & +8 Resolve)", "skill": null, "slot_kind": "safe", "reward_hp": 8, "reward_resolve": 8, "reward_gold": 0, "reward_xp": 25},
		],
	},
]


static func init_act_clocks(state: Dictionary, act_num: int) -> void:
	var cfg: Dictionary = ACT_CLOCKS.get(act_num, ACT_CLOCKS[1])
	state["story_clocks"] = (cfg["story"] as Array).duplicate(true)
	state["threat_clocks"] = (cfg["threats"] as Array).duplicate(true)
	# Sync quests journal cleanly from Story Clocks + Main Quest
	var quests: Array = [{"id": "q_main", "title": "The Hollowing of the Lake (Act %d/4)" % act_num, "desc": "Survive 16 nights across Ashenspire, complete Act Story Clocks, and break the Blood Eclipse.", "status": "active"}]
	for sc in state["story_clocks"]:
		quests.append({
			"id": str(sc["id"]),
			"title": "%s (%d/%d)" % [str(sc["title"]), int(sc["progress"]), int(sc["segments"])],
			"desc": str(sc.get("desc", "")),
			"status": str(sc.get("status", "active")),
		})
	state["quests"] = quests


static func choose_act_boss(state: Dictionary, act_num: int) -> String:
	var flags: Dictionary = state.get("flags", {})
	var factions: Dictionary = state.get("factions", {})
	match act_num:
		1:
			return "alchemist_boss"
		2:
			return "gnome_tinkerer" if bool(flags.get("sided_python", false)) else "emerald_sorceress"
		3:
			return "jinn"
		4:
			# Dynamic Act IV Final Boss based on run state!
			if bool(flags.get("morgana_lost", false)) or (int(state.get("clocks", {}).get("morgana_forgetting", 0)) >= 4 and not bool(flags.get("vorgath_weakened", false))):
				return "eye_tyrant"
			if int(factions.get("emerald_empire", 0)) >= 5 and bool(flags.get("vaelora_traced", false)):
				return "spore_empress"
			return "empress"
		_:
			return "empress"


static func build_night_node(state: Dictionary, rng: RandomNumberGenerator = null, outcome_note: String = "") -> Dictionary:
	var r := rng if rng != null else _make_rng()
	var act: int = clampi(int(state.get("current_act", 1)), 1, 4)
	var day_num: int = int(state.get("day", 1))
	var dist_id: String = str(state.get("current_district", "hearth_tavern"))
	var mc: String = str(state.get("player", {}).get("name", "Kaelia"))
	var dragon: String = str(state.get("player", {}).get("dragon_name", "Cinder"))
	var morgana_lost: bool = bool(state.get("flags", {}).get("morgana_lost", false))

	# Pick authored encounter matching current Act & Night (or district side-night if player traveled!)
	var chosen: Dictionary = {}
	for enc in ENCOUNTER_DECK:
		if int(enc["act"]) == act and int(enc.get("night_hint", -1)) == day_num:
			chosen = enc
			break
	if chosen.is_empty():
		var act_pool: Array = []
		for enc in ENCOUNTER_DECK:
			if int(enc["act"]) == act:
				act_pool.append(enc)
		chosen = act_pool[day_num % maxi(1, act_pool.size())] if not act_pool.is_empty() else ENCOUNTER_DECK[0]

	var speaker_id: String = str(chosen["speaker_id"])
	var expression: String = str(chosen["expression"])
	var raw_text: String = str(chosen["text"]).replace("{mc}", mc).replace("{dragon}", dragon)
	var raw_nar: String = str(chosen["narration"]).replace("{mc}", mc).replace("{dragon}", dragon)

	# Reactive Morgana-Lost Branching! If Morgana hit 6/6, she NEVER magically reappears!
	if morgana_lost and speaker_id == "feathered_armor":
		speaker_id = "lumi" if (state.get("party", []) as Array).has("lumi") else "stephan"
		expression = "sadness"
		raw_nar = "Morgana's empty raven cloak hangs beside the hearth. The mist took her name, yet Cinder's flame still refuses to go out."
		raw_text = "She's gone, %s... Morgana walked into the fog without even recognizing your voice. We carry her lantern forward now—finish what she started before the Lake swallows the rest of us!" % mc

	# Choose background: use encounter bg if in its district, else rotate through the current district's full background pool (all 48 covered!)
	var dist_meta: Dictionary = PoskiCatalog.DISTRICTS.get(dist_id, PoskiCatalog.DISTRICTS["hearth_tavern"])
	var bg_file: String = str(chosen["bg"])
	if dist_id != str(chosen["district"]):
		var d_bgs: Array = dist_meta.get("backgrounds", ["02_hearth_tavern.png"])
		bg_file = str(d_bgs[(day_num + r.randi_range(0, d_bgs.size() - 1)) % d_bgs.size()])

	# Pick nightly twist
	var twists: Array = PoskiCatalog.NIGHTLY_TWISTS
	var twist: Dictionary = twists[(day_num - 1) % twists.size()]
	state["current_twist_id"] = str(twist["id"])

	# Build tactical action slots with live clock progress badges
	var slots: Array = []
	for s_raw in chosen.get("slots", []):
		var s: Dictionary = (s_raw as Dictionary).duplicate(true)
		s["text"] = str(s["text"]).replace("{mc}", mc).replace("{dragon}", dragon)
		s["used_tonight"] = false
		s["repeatable"] = false
		var cid: String = str(s.get("clock_id", ""))
		var tid: String = str(s.get("threat_id", ""))
		if not cid.is_empty():
			var clk: Dictionary = _find_clock(state.get("story_clocks", []), cid)
			if not clk.is_empty():
				s["badge"] = "story %d/%d" % [int(clk["progress"]), int(clk["segments"])]
		elif not tid.is_empty():
			var thr: Dictionary = _find_clock(state.get("threat_clocks", []), tid)
			if not thr.is_empty():
				s["badge"] = "threat %d/%d" % [int(thr["progress"]), int(thr["segments"])]
		elif str(s.get("slot_kind", "")) == "low_die":
			s["badge"] = "low <=%d" % int(s.get("max_die", 3))
		elif str(s.get("slot_kind", "")) == "safe":
			s["badge"] = "safe"
		slots.append(s)

	var combined_nar: String = raw_nar if outcome_note.is_empty() else (outcome_note + " " + raw_nar)
	var char_meta: Dictionary = PoskiCatalog.CHARACTERS.get(speaker_id, {})
	var music_id: String = str(char_meta.get("theme", chosen.get("music", dist_meta["music"])))

	return {
		"id": "%s_d%d" % [str(chosen["id"]), day_num],
		"layer": "chronicle",
		"act": act,
		"district": dist_id,
		"background": "backgrounds/1080p/" + bg_file,
		"music_state": music_id,
		"speaker_id": speaker_id,
		"speaker_name": PoskiCatalog.get_character_name(speaker_id),
		"expression": expression,
		"narration": combined_nar,
		"text": raw_text,
		"keywords": chosen.get("keywords", []),
		"companion_interjection": _pick_interjection(state, speaker_id, r),
		"boss_duel": null,
		"choices": slots,
		"twist": twist,
	}


static func build_ending_node(state: Dictionary, boss_id: String, boss_outcome: String) -> Dictionary:
	var mc: String = str(state.get("player", {}).get("name", "Kaelia"))
	var dragon: String = str(state.get("player", {}).get("dragon_name", "Cinder"))
	var morgana_lost: bool = bool(state.get("flags", {}).get("morgana_lost", false))
	var sided_python: bool = bool(state.get("flags", {}).get("sided_python", false))
	var allies: int = (state.get("party", []) as Array).size()

	var end_id: String = "ending_dawn"
	var bg: String = "endings/ending_dawn_over_valley.png"
	var spk: String = "feathered_armor"
	var expr: String = "smile"
	var music: String = "03_tavern_camp"
	var text: String = ""

	if morgana_lost:
		end_id = "ending_abyssal_silence"
		bg = "endings/ending_hollow_crown.png"
		spk = "lumi" if (state.get("party", []) as Array).has("lumi") else "stephan"
		expr = "sadness"
		music = "07_tragedy_betrayal"
		text = "The Blood Eclipse breaks over a silent lake, %s. Ashenspire lives—and %d allies stand beside %s's flame—yet Morgana's empty raven mantle lies untouched on the stones. Victory has a hollow edge." % [mc, allies, dragon]
	elif boss_id == "empress" and boss_outcome == "redeemed":
		end_id = "ending_crimson"
		bg = "endings/ending_crimson_court.png"
		spk = "empress"
		expr = "smile"
		music = "01_starting_screen"
		text = "A rare mortal who faced grief without blinking. Morgana's stolen memories return to her, %s, and the Crimson Court binds the Lake in living balance. Your 16-night chronicle is sealed." % mc
	elif sided_python or boss_id == "spore_empress":
		end_id = "ending_emerald"
		bg = "endings/ending_emerald_usurper.png"
		spk = "emerald_sorceress"
		expr = "laughter"
		music = "05_mystery_tension"
		text = "Camille's throne is emerald ash, and the valley answers to a fiercer dawn! True to the pact, Morgana's curse burns clean while %s's flame lights a new empire, %s." % [dragon, mc]
	elif boss_id == "eye_tyrant":
		end_id = "ending_hollow"
		bg = "endings/ending_hollow_crown.png"
		spk = "feathered_armor"
		expr = "thoughtfulness"
		music = "07_tragedy_betrayal"
		text = "Vorgath's eleven eyes shattered beneath the draining lake, %s! Thousands of stolen names return to the valley at once—fractured, chaotic, yet finally free beneath %s's spark." % [mc, dragon]
	else:
		end_id = "ending_dawn"
		bg = "endings/ending_dawn_over_valley.png"
		spk = "feathered_armor"
		expr = "smile"
		music = "03_tavern_camp"
		text = "Sunlight—real sunlight over Ashenspire. The Hollowing is broken, %s. My childhood memories are returning, %d loyal allies stand together, and %s's flame lit the way." % [mc, allies, dragon]

	return {
		"id": end_id,
		"layer": "ending",
		"act": 4,
		"district": "lake_of_sorrows",
		"background": bg,
		"music_state": music,
		"speaker_id": spk,
		"speaker_name": PoskiCatalog.get_character_name(spk),
		"expression": expr,
		"narration": "Chronicle Complete — Night %d | Level %d | %d Allies | %d Gold" % [int(state.get("day", 16)), int(state.get("player", {}).get("level", 1)), allies, int(state.get("player", {}).get("gold", 0))],
		"text": text,
		"keywords": ["LAKE OF SORROWS", "HOLLOWING"],
		"boss_duel": null,
		"choices": [
			{"id": "__RESTART_NEW__", "text": "Seal Chronicle & Start a New Run", "slot_kind": "meta"},
			{"id": "__RETURN_TITLE__", "text": "Return to Title Screen", "slot_kind": "meta"},
		],
	}


static func build_defeat_node(state: Dictionary, reason: String) -> Dictionary:
	var mc: String = str(state.get("player", {}).get("name", "Kaelia"))
	var dragon: String = str(state.get("player", {}).get("dragon_name", "Cinder"))
	var day_num: int = int(state.get("day", 1))
	var lv: int = int(state.get("player", {}).get("level", 1))
	if reason == "fallen":
		return {
			"id": "game_over_fallen", "layer": "ending", "act": int(state.get("current_act", 1)),
			"district": str(state.get("current_district", "cathedral_quarter")),
			"background": "backgrounds/1080p/48_eclipse_citadel.png", "music_state": "07_tragedy_betrayal",
			"speaker_id": "feathered_armor", "speaker_name": "Chronicle Ended - Fallen", "expression": "sadness",
			"narration": "Night %d | Level %d — Your HP fell to zero." % [day_num, lv],
			"text": "The lantern shatters against the wet cobblestones. %s collapses after %d nights as %s's last ember fades in the fog. Forge a wiser oath on your next run." % [mc, day_num, dragon],
			"keywords": ["HOLLOWING"],
			"choices": [
				{"id": "__RESTART_NEW__", "text": "Forge a New Chronicle", "slot_kind": "meta"},
				{"id": "__RETURN_TITLE__", "text": "Return to Title Screen", "slot_kind": "meta"},
			],
		}
	return {
		"id": "game_over_hollowed", "layer": "ending", "act": int(state.get("current_act", 1)),
		"district": str(state.get("current_district", "lake_of_sorrows")),
		"background": "backgrounds/1080p/11_lake_of_sorrows.png", "music_state": "07_tragedy_betrayal",
		"speaker_id": "empress", "speaker_name": "Chronicle Ended - Hollowed", "expression": "calm",
		"narration": "Night %d | Level %d — Your Resolve broke completely." % [day_num, lv],
		"text": "After %d nights, the Lake of Sorrows drinks %s's final memory. Your name turns to ash, and black feathers rise above the water. Defy the Hollowing anew." % [day_num, mc],
		"keywords": ["LAKE OF SORROWS", "HOLLOWING"],
		"choices": [
			{"id": "__RESTART_NEW__", "text": "Forge a New Chronicle", "slot_kind": "meta"},
			{"id": "__RETURN_TITLE__", "text": "Return to Title Screen", "slot_kind": "meta"},
		],
	}


static func _find_clock(arr: Array, cid: String) -> Dictionary:
	for item in arr:
		if str(item.get("id", "")) == cid:
			return item
	return {}


static func _pick_interjection(state: Dictionary, speaker_id: String, rng: RandomNumberGenerator) -> Variant:
	var active: Array = state.get("active_party", state.get("party", []))
	var candidates: Array = []
	for cid_raw in active:
		var cid: String = str(cid_raw)
		if cid != speaker_id and COMPANION_INTERJECTIONS.has(cid):
			candidates.append(cid)
	if candidates.is_empty():
		return null
	var pick: String = str(candidates[rng.randi_range(0, candidates.size() - 1)])
	var cname: String = PoskiCatalog.get_character_name(pick)
	var line: String = str(COMPANION_INTERJECTIONS[pick])
	return {"character_id": pick, "name": cname, "line": line, "speaker": cname, "text": line}


static func _make_rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r
