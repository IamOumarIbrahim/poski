class_name RogueliteCatalog
extends RefCounted

## Single source of truth for POSKI's Pure Tactical Portrait-Combat Dice-Allocation Roguelite.
## All 25 heroes unlocked Day 1 with bespoke 6-face Ability Dice, 18 Duo Synergies,
## 24 Gothic Relics, 6 Tinctures, 30 Forgeable Die Faces, 24 Enemies & 8 Act Bosses,
## all 48 native 1080p pixel backgrounds, 14 painterly loading cards, 20 Ascensions,
## and 4 Mystery Curios.

const EXPRESSIONS := [
	"calm", "talking", "laughter", "disgust",
	"embarrassment", "doubt", "awkwardness", "discomfort",
	"sadness", "aggression", "thoughtfulness", "smile",
]

const ICON_PATHS := {
	"strike":       "ui/roguelite/icon_intent_attack.png",
	"cleave":       "ui/roguelite/icon_cleave.png",
	"shield":       "ui/rpg_systems/classes_stats/class_vanguard.png",
	"shield_all":   "ui/rpg_systems/classes_stats/class_oathspeaker.png",
	"heal":         "ui/rpg_systems/inventory_items/item_health_vial.png",
	"heal_all":     "ui/rpg_systems/classes_stats/stat_con.png",
	"poison":       "ui/icons_extra/status_stats/status_poisoned.png",
	"shock":        "ui/roguelite/icon_shocked.png",
	"empower":      "ui/icons_extra/status_stats/status_inspired.png",
	"cleanse":      "ui/icons_extra/status_stats/status_blessed.png",
	"reroll":       "ui/roguelite/icon_reroll.png",
	"copy_die":     "ui/roguelite/icon_copy_mirror.png",
	"steal_shield": "ui/rpg_systems/inventory_items/item_lockpick.png",
	"execute":      "ui/roguelite/icon_execute.png",
	"curse_flip":   "ui/rpg_systems/inventory_items/item_crow_feather.png",
	"blank":        "ui/icons_extra/status_stats/status_hollowed.png",
	"ember_ward":   "ui/icons_extra/status_stats/status_ember_ward.png",
	"cursed":       "ui/icons_extra/status_stats/status_cursed.png",
	"wounded":      "ui/roguelite/icon_lethal_skull.png",
	"gold":         "ui/rpg_systems/map_factions/hud_gold_coin.png",
	"hp":           "ui/rpg_systems/classes_stats/stat_con.png",
	"vampiric":     "ui/roguelite/icon_vampiric.png",
	"revenge":      "ui/roguelite/icon_revenge.png",
	"boss_phase2":  "ui/roguelite/icon_boss_phase2.png",
}

static func face(kind: String, val: int, lbl: String, target: String, kw: String = "", icon_key: String = "") -> Dictionary:
	return {
		"kind": kind,
		"value": val,
		"label": lbl,
		"target": target,
		"keyword": kw,
		"icon": icon_key if not icon_key.is_empty() else kind,
	}

static func icon_res(icon_key: String) -> String:
	if icon_key.begins_with("res://"):
		return icon_key
	var custom_rg: String = "res://assets/ui/roguelite/icon_%s.png" % icon_key
	if FileAccess.file_exists(ProjectSettings.globalize_path(custom_rg)):
		return custom_rg
	if icon_key.begins_with("ui/"):
		return "res://assets/" + icon_key
	if ICON_PATHS.has(icon_key):
		return "res://assets/" + str(ICON_PATHS[icon_key])
	return "res://assets/ui/rpg_systems/inventory_items/%s.png" % icon_key


static func ui_icon_res(name_key: String, fallback_rel: String) -> String:
	var p: String = "res://assets/ui/roguelite/%s.png" % name_key
	if FileAccess.file_exists(ProjectSettings.globalize_path(p)):
		return p
	return "res://assets/" + fallback_rel


static func relic_price(rarity: String) -> int:
	match rarity:
		"common":
			return 45
		"uncommon":
			return 65
		"rare":
			return 85
		"legendary":
			return 115
		_:
			return 65


static func hp_color(hp: int, hp_max: int) -> Color:
	var ratio: float = clampf(float(hp) / maxf(1.0, float(hp_max)), 0.0, 1.0)
	if ratio >= 0.5:
		return Color(0.98, 0.78, 0.30).lerp(Color(0.42, 0.92, 0.52), (ratio - 0.5) / 0.5)
	return Color(0.98, 0.32, 0.30).lerp(Color(0.98, 0.78, 0.30), ratio / 0.5)


const INLINE_ICON_TOKENS := [
	{"pat": "ember ward",  "icon": "ember_ward"},
	{"pat": "copy die",    "icon": "copy_die"},
	{"pat": "curse-flips", "icon": "curse_flip"},
	{"pat": "curse flips", "icon": "curse_flip"},
	{"pat": "curse flip",  "icon": "curse_flip"},
	{"pat": "curse-flip",  "icon": "curse_flip"},
	{"pat": "steal shield","icon": "steal_shield"},
	{"pat": "heal faces",  "icon": "heal", "suffix": " faces"},
	{"pat": "& heal",      "icon": "heal", "prefix": "& "},
	{"pat": "max hp",      "icon": "hp",   "prefix": "max "},
	{"pat": "hp",          "icon": "hp"},
	{"pat": "shields",     "icon": "shield"},
	{"pat": "shield",      "icon": "shield"},
	{"pat": "gold",        "icon": "gold"},
	{"pat": "poisoned",    "icon": "poison"},
	{"pat": "poison",      "icon": "poison"},
	{"pat": "shocked",     "icon": "shock"},
	{"pat": "shock",       "icon": "shock"},
	{"pat": "lightning",   "icon": "shock"},
	{"pat": "empower",     "icon": "empower"},
	{"pat": "cleansing",   "icon": "cleanse"},
	{"pat": "cleanse",     "icon": "cleanse"},
	{"pat": "blessed",     "icon": "cleanse"},
	{"pat": "rerolls",     "icon": "reroll"},
	{"pat": "reroll",      "icon": "reroll"},
	{"pat": "hollowed",    "icon": "blank"},
	{"pat": "blank",       "icon": "blank"},
	{"pat": "strikes",     "icon": "strike"},
	{"pat": "strike",      "icon": "strike"},
	{"pat": "attacks",     "icon": "strike"},
	{"pat": "attack",      "icon": "strike"},
	{"pat": "cleaves",     "icon": "cleave"},
	{"pat": "cleave",      "icon": "cleave"},
	{"pat": "execute",     "icon": "execute"},
	{"pat": "vampiric",    "icon": "vampiric"},
	{"pat": "cantrip",     "icon": "cantrip"},
	{"pat": "copy",        "icon": "copy_die"},
]


static func _is_word_char(ch: String) -> bool:
	if ch.is_empty():
		return false
	var c: int = ch.unicode_at(0)
	return (c >= 97 and c <= 122) or (c >= 65 and c <= 90) or (c >= 48 and c <= 57) or ch == "_"


static func populate_icon_richtext(rtl: RichTextLabel, raw_text: String, tex_loader: Callable, font: Font, font_size: int, col: Color, icon_px: int = 24, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	rtl.clear()
	rtl.bbcode_enabled = false
	rtl.scroll_active = false
	rtl.fit_content = false
	rtl.add_theme_font_override("normal_font", font)
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_color_override("default_color", col)
	rtl.push_paragraph(align)

	var s: String = raw_text.to_lower()
	var n: int = s.length()
	var i: int = 0
	var buf: String = ""
	while i < n:
		var matched: Dictionary = {}
		var prev_ok: bool = (i == 0) or not _is_word_char(s.substr(i - 1, 1))
		if prev_ok:
			for tok in INLINE_ICON_TOKENS:
				var pat: String = str(tok["pat"])
				var plen: int = pat.length()
				if i + plen <= n and s.substr(i, plen) == pat:
					var next_ok: bool = (i + plen == n) or not _is_word_char(s.substr(i + plen, 1))
					if next_ok:
						matched = tok
						break
		if not matched.is_empty():
			var pre: String = str(matched.get("prefix", ""))
			var suf: String = str(matched.get("suffix", ""))
			if not pre.is_empty():
				buf += pre
			if not buf.is_empty():
				rtl.add_text(buf)
				buf = ""
			var tex: Texture2D = tex_loader.call(icon_res(str(matched["icon"])))
			if tex != null:
				rtl.add_image(tex, icon_px, icon_px, Color.WHITE, INLINE_ALIGNMENT_CENTER)
			else:
				rtl.add_text(str(matched["pat"]))
			if not suf.is_empty():
				buf += suf
			i += str(matched["pat"]).length()
		else:
			buf += s.substr(i, 1)
			i += 1
	if not buf.is_empty():
		rtl.add_text(buf)
	rtl.pop()

static func portrait_res(char_id: String, expr: String = "calm") -> String:
	var e: String = expr if EXPRESSIONS.has(expr) else "calm"
	return "res://assets/portraits/%s/framed/%s.png" % [char_id, e]

static func bg_res(filename: String) -> String:
	if filename.begins_with("res://"):
		return filename
	return "res://assets/backgrounds/1080p/" + filename

## All 48 native 1080p pixel backgrounds split cleanly across Acts 1-3 (16 per Act)
const ACT_BACKGROUNDS := {
	1: [
		"01_cathedral_street.png", "02_hearth_tavern.png", "03_rainy_alley.png", "04_dusk_market.png",
		"06_lightning_lab.png", "10_misty_pine_road.png", "12_stone_bridge.png", "15_dungeon_cell.png",
		"16_burning_ambush.png", "19_alchemy_cellar.png", "23_cathedral_altar.png", "24_apothecary_shop.png",
		"35_blacksmith_forge.png", "41_forest_campfire.png", "46_gallows_square.png", "47_ruined_courtyard.png",
	],
	2: [
		"05_arcane_academy.png", "08_mentors_study.png", "09_dead_cornfield.png", "17_ancient_crypt.png",
		"18_flooded_sewers.png", "20_sunken_library.png", "21_war_room_table.png", "22_clocktower_gears.png",
		"25_moonlit_graveyard.png", "26_cursed_orchard.png", "28_haunted_crossroads.png", "29_crow_rookery.png",
		"34_thieves_den.png", "38_emerald_sanctum.png", "39_tinkerers_loft.png", "44_old_windmill.png",
	],
	3: [
		"07_sunken_vault.png", "11_lake_of_sorrows.png", "13_crimson_throne.png", "14_blood_moon_rampart.png",
		"27_misty_harbor.png", "30_snowy_mountain_pass.png", "31_obsidian_corridor.png", "32_dawn_clearing.png",
		"33_grand_ballroom.png", "36_seers_tent.png", "37_star_observatory.png", "40_astral_rift.png",
		"42_will_o_wisp_swamp.png", "43_sea_cliff_watchtower.png", "45_treasury_vault.png", "48_eclipse_citadel.png",
	],
}

const LOADING_PAINTINGS := [
	{"file": "res://assets/poski_loading_screen.png",          "title": "the lightning spire"},
	{"file": "res://assets/poski_loading_screen_2.png",        "title": "the black harvest"},
	{"file": "res://assets/poski_loading_screen_3.png",        "title": "rivals of the academy"},
	{"file": "res://assets/poski_loading_screen_4.png",        "title": "the crimson throne"},
	{"file": "res://assets/poski_loading_screen_5.png",        "title": "vault of eleven eyes"},
	{"file": "res://assets/poski_loading_screen_6.png",        "title": "the ashen eclipse"},
	{"file": "res://assets/key_art/loading_hearth_fellowship.png", "title": "hearth fellowship"},
	{"file": "res://assets/key_art/loading_morgana_memory.png",    "title": "morgana's vow"},
	{"file": "res://assets/key_art/loading_pale_inquisitor.png",   "title": "the pale cordon"},
	{"file": "res://assets/key_art/loading_spore_empress.png",     "title": "the under-root"},
	{"file": "res://assets/key_art/loading_tori_regret.png",       "title": "tori's astrolabe"},
	{"file": "res://assets/key_art/loading_camille_solitude.png",  "title": "camille's vigil"},
	{"file": "res://assets/key_art/eclipse_awakening.png",         "title": "eclipse awakening"},
	{"file": "res://assets/key_art/prologue_hearth_council.png",   "title": "hearth council"},
]

## All 25 Playable Heroes — 100% Unlocked Day 1!
const HERO_ORDER := [
	"mc_default", "feathered_armor", "alchemist_boss", "gnome_tinkerer", "elder_arcanist",
	"fiddlestik", "jinn", "emerald_sorceress", "empress",
	"lumi", "baski", "rouge", "stephan", "sova",
	"celeste", "vex", "brynn", "kora", "brigette",
	"eclipse_light", "eclipse_shadow", "pale_inquisitor", "eye_tyrant", "spore_empress", "shadow_duelist",
]

static func get_heroes() -> Dictionary:
	return {
		"mc_default": {
			"id": "mc_default", "name": "Kaelia", "title": "Ember-Kin Rider", "role": "striker", "hp_max": 22, "particle": "amber",
			"theme": "04_gothic_exploration",
			"motif": {"instrument": "musicbox", "notes": [440.0, 523.25, 659.25], "step": 0.16, "blip_hz": 280.0},
			"passive": {"id": "ember_spark", "name": "Ember-Kin", "desc": "Start every battle with Ember Ward (blocks 1 debuff)."},
			"barks": {"attack": "cinder, burn them!", "crit": "ember-kin never falters!", "defend": "hold the flame!", "hurt": "watch the dragon!", "blank": "cinder, focus!"},
			"faces": [
				face("strike", 4, "ember 4", "enemy"),
				face("strike", 5, "flame 5", "enemy"),
				face("cleave", 3, "breath 3", "all_enemies"),
				face("shield", 4, "ward 4", "ally"),
				face("empower", 2, "kindle +2", "ally"),
				face("reroll", 1, "spark +1r", "self", "cantrip"),
			],
		},
		"feathered_armor": {
			"id": "feathered_armor", "name": "Morgana", "title": "Raven-Mantled Guide", "role": "warden", "hp_max": 24, "particle": "ash",
			"theme": "07_tragedy_betrayal",
			"motif": {"instrument": "musicbox", "notes": [587.33, 698.46, 659.25, 440.0], "step": 0.22, "blip_hz": 220.0},
			"passive": {"id": "raven_feathers", "name": "Raven Mantle", "desc": "Gains +1 Shield whenever any ally is hit."},
			"barks": {"attack": "the mist answers.", "crit": "remember my blade.", "defend": "behind my feathers.", "hurt": "the curse bites...", "blank": "hollow static..."},
			"faces": [
				face("shield", 5, "mantle 5", "ally"),
				face("shield_all", 3, "flock 3", "all_allies"),
				face("strike", 4, "talon 4", "enemy"),
				face("curse_flip", 3, "unravel 3", "enemy"),
				face("cleanse", 2, "calm +2", "ally"),
				face("blank", 0, "forgetting", "self"),
			],
		},
		"alchemist_boss": {
			"id": "alchemist_boss", "name": "Doctor Voss", "title": "Lightning Surgeon", "role": "arcanist", "hp_max": 21, "particle": "cyan",
			"theme": "05_mystery_tension",
			"motif": {"instrument": "pluck", "notes": [329.63, 493.88, 659.25, 622.25], "step": 0.10, "blip_hz": 310.0},
			"passive": {"id": "voltaic_coil", "name": "Voltaic Coil", "desc": "Shocked enemies take +1 extra damage from all sources."},
			"barks": {"attack": "hold still for surgery!", "crit": "clean incision!", "defend": "stabilizing vitals.", "hurt": "crude laceration!", "blank": "coil misfired!"},
			"faces": [
				face("shock", 4, "arc 4", "enemy"),
				face("shock", 3, "jolt 3", "enemy", "cleave"),
				face("heal", 4, "serum 4", "ally"),
				face("empower", 3, "charge +3", "ally"),
				face("strike", 5, "scalpel 5", "enemy"),
				face("blank", 0, "overload", "self"),
			],
		},
		"gnome_tinkerer": {
			"id": "gnome_tinkerer", "name": "Doctor Fletch", "title": "Clockwork Prodigy", "role": "trickster", "hp_max": 19, "particle": "cyan",
			"theme": "04_gothic_exploration",
			"motif": {"instrument": "pluck", "notes": [440.0, 554.37, 659.25, 880.0], "step": 0.11, "blip_hz": 395.0},
			"passive": {"id": "aether_spring", "name": "Aether Spring", "desc": "+1 extra Reroll on Turn 1 of every battle."},
			"barks": {"attack": "calibrated to the gear!", "crit": "textbook trajectory!", "defend": "aether ward online!", "hurt": "my lenses!", "blank": "jammed cog!"},
			"faces": [
				face("copy_die", 1, "mirror", "ally"),
				face("reroll", 2, "wind +2r", "self", "cantrip"),
				face("shield_all", 3, "ward 3", "all_allies"),
				face("shock", 3, "spark 3", "enemy"),
				face("empower", 2, "tune +2", "ally"),
				face("strike", 3, "bolt 3", "enemy"),
			],
		},
		"elder_arcanist": {
			"id": "elder_arcanist", "name": "Master Tori", "title": "Elder Arcanist", "role": "arcanist", "hp_max": 20, "particle": "amber",
			"theme": "05_mystery_tension",
			"motif": {"instrument": "bell", "notes": [261.63, 392.0], "step": 0.30, "blip_hz": 180.0},
			"passive": {"id": "old_sigil", "name": "Archmage Seal", "desc": "All Blessed statuses grant +2 instead of +1."},
			"barks": {"attack": "as written in ash.", "crit": "ancient law holds.", "defend": "sigil stands firm.", "hurt": "old bones ache...", "blank": "sigil faded."},
			"faces": [
				face("cleave", 3, "nova 3", "all_enemies"),
				face("empower", 3, "sigil +3", "ally"),
				face("cleanse", 3, "sanctify 3", "ally"),
				face("shield_all", 4, "dome 4", "all_allies"),
				face("shock", 4, "seal 4", "enemy"),
				face("blank", 0, "weary", "self"),
			],
		},
		"fiddlestik": {
			"id": "fiddlestik", "name": "Fiddlestik", "title": "The Red-Eyed", "role": "trickster", "hp_max": 21, "particle": "crimson",
			"theme": "07_tragedy_betrayal",
			"motif": {"instrument": "musicbox", "notes": [293.66, 349.23, 329.63], "step": 0.26, "blip_hz": 175.0},
			"passive": {"id": "straw_grudge", "name": "Red-Eyed Grudge", "desc": "Deals +2 damage on Strikes while below 50% HP."},
			"barks": {"attack": "left in the corn...", "crit": "harvest comes!", "defend": "straw bends, never snaps.", "hurt": "tearing seams...", "blank": "just wind..."},
			"faces": [
				face("poison", 3, "blight 3", "enemy"),
				face("cleave", 2, "scythe 2", "all_enemies"),
				face("strike", 5, "reap 5", "enemy"),
				face("curse_flip", 3, "dread 3", "enemy"),
				face("shield", 4, "straw 4", "self", "cantrip"),
				face("blank", 0, "hollow", "self"),
			],
		},
		"jinn": {
			"id": "jinn", "name": "Jinn", "title": "The Oathbreaker", "role": "striker", "hp_max": 23, "particle": "ash",
			"theme": "07_tragedy_betrayal",
			"motif": {"instrument": "abyss", "notes": [110.0, 164.81, 130.81], "step": 0.20, "blip_hz": 145.0},
			"passive": {"id": "black_wings", "name": "Oathbreaker Wings", "desc": "Killing an enemy heals Jinn +4 HP."},
			"barks": {"attack": "vows break like bone!", "crit": "feathers and blood!", "defend": "dark wings fold.", "hurt": "not enough to ground me!", "blank": "guilt weighs heavy."},
			"faces": [
				face("execute", 5, "rend 5", "enemy"),
				face("strike", 5, "dive 5", "enemy"),
				face("poison", 3, "carrion 3", "enemy"),
				face("cleave", 3, "gale 3", "all_enemies"),
				face("strike", 6, "oathbreak 6", "enemy", "pain"),
				face("blank", 0, "remorse", "self"),
			],
		},
		"emerald_sorceress": {
			"id": "emerald_sorceress", "name": "Empress Python", "title": "Emerald Usurper", "role": "arcanist", "hp_max": 20, "particle": "emerald",
			"theme": "05_mystery_tension",
			"motif": {"instrument": "chord", "notes": [164.81, 246.94, 311.13, 392.0], "step": 0.0, "blip_hz": 245.0},
			"passive": {"id": "venom_crown", "name": "Emerald Dominion", "desc": "Every Poison applied deals 1 immediate damage."},
			"barks": {"attack": "kneel to emerald fire!", "crit": "absolute order!", "defend": "untouchable.", "hurt": "insolent wretch!", "blank": "beneath me."},
			"faces": [
				face("poison", 4, "serpent 4", "enemy"),
				face("cleave", 4, "emerald 4", "all_enemies"),
				face("execute", 6, "usurp 6", "enemy"),
				face("empower", 3, "decree +3", "ally"),
				face("strike", 4, "fang 4", "enemy"),
				face("blank", 0, "hubris", "self"),
			],
		},
		"empress": {
			"id": "empress", "name": "Empress Camille", "title": "Crimson Monarch", "role": "striker", "hp_max": 24, "particle": "crimson",
			"theme": "06_boss_showdown",
			"motif": {"instrument": "chord", "notes": [146.83, 220.0, 277.18, 349.23], "step": 0.0, "blip_hz": 195.0},
			"passive": {"id": "crimson_court", "name": "Crimson Tithe", "desc": "Vampiric strikes heal +1 extra HP."},
			"barks": {"attack": "the lake obeys!", "crit": "bow before the throne!", "defend": "crows, shield me.", "hurt": "you dare bleed royalty?", "blank": "tiresome."},
			"faces": [
				face("strike", 5, "siphon 5", "enemy", "vampiric"),
				face("cleave", 4, "murder 4", "all_enemies"),
				face("curse_flip", 4, "edict 4", "enemy"),
				face("shield_all", 4, "court 4", "all_allies"),
				face("execute", 7, "crown 7", "enemy"),
				face("blank", 0, "ennui", "self"),
			],
		},
		"lumi": {
			"id": "lumi", "name": "Lumi", "title": "Fey Light Mage", "role": "mender", "hp_max": 18, "particle": "amber",
			"theme": "03_tavern_camp",
			"motif": {"instrument": "musicbox", "notes": [523.25, 659.25, 783.99, 1046.5], "step": 0.12, "blip_hz": 370.0},
			"passive": {"id": "fey_glow", "name": "Fey Glow", "desc": "Overhealing converts into Shield on the healed ally."},
			"barks": {"attack": "starlight stings!", "crit": "brightest spark!", "defend": "warm light holds!", "hurt": "oh! my lantern!", "blank": "flickering..."},
			"faces": [
				face("heal", 5, "glow 5", "ally"),
				face("heal_all", 3, "dawn 3", "all_allies"),
				face("cleanse", 3, "purify 3", "ally"),
				face("empower", 2, "shine +2", "ally"),
				face("strike", 3, "ray 3", "enemy"),
				face("reroll", 1, "glint +1r", "self", "cantrip"),
			],
		},
		"baski": {
			"id": "baski", "name": "Baski", "title": "Shadow Duelist", "role": "striker", "hp_max": 20, "particle": "cyan",
			"theme": "04_gothic_exploration",
			"motif": {"instrument": "pluck", "notes": [246.94, 293.66, 369.99], "step": 0.13, "blip_hz": 235.0},
			"passive": {"id": "duelist_tempo", "name": "Quick Riposte", "desc": "First Strike each turn deals +2 vs shielded enemies."},
			"barks": {"attack": "too slow!", "crit": "clean parry!", "defend": "missed me.", "hurt": "clipped my cloak!", "blank": "off balance!"},
			"faces": [
				face("strike", 4, "thrust 4", "enemy"),
				face("strike", 5, "lunge 5", "enemy"),
				face("steal_shield", 3, "feint 3", "enemy"),
				face("shield", 4, "parry 4", "self"),
				face("execute", 6, "finisher 6", "enemy"),
				face("reroll", 1, "dash +1r", "self", "cantrip"),
			],
		},
		"rouge": {
			"id": "rouge", "name": "Rouge", "title": "Tiefling Witch", "role": "arcanist", "hp_max": 19, "particle": "crimson",
			"theme": "05_mystery_tension",
			"motif": {"instrument": "chord", "notes": [220.0, 261.63, 311.13], "step": 0.0, "blip_hz": 295.0},
			"passive": {"id": "familiar_luck", "name": "Black Cat Hex", "desc": "Curse-Flips also apply 2 Poison."},
			"barks": {"attack": "hexes for everyone!", "crit": "kitty approves!", "defend": "warded in brimstone.", "hurt": "hiss! watch the claws!", "blank": "wrong incantation..."},
			"faces": [
				face("curse_flip", 3, "hex 3", "enemy"),
				face("poison", 3, "brew 3", "enemy"),
				face("cleave", 3, "cinder 3", "all_enemies"),
				face("strike", 4, "claw 4", "enemy", "vampiric"),
				face("empower", 3, "charm +3", "ally"),
				face("blank", 0, "cat nap", "self"),
			],
		},
		"stephan": {
			"id": "stephan", "name": "Stephan", "title": "Vanguard Knight", "role": "warden", "hp_max": 28, "particle": "amber",
			"theme": "03_tavern_camp",
			"motif": {"instrument": "bell", "notes": [220.0, 329.63], "step": 0.24, "blip_hz": 190.0},
			"passive": {"id": "vanguard_oath", "name": "Vanguard Oath", "desc": "Starts every battle with +4 Shield."},
			"barks": {"attack": "hold the line!", "crit": "for ashenspire!", "defend": "none shall pass!", "hurt": "merely a dent!", "blank": "regrouping!"},
			"faces": [
				face("shield", 6, "bastion 6", "ally"),
				face("shield_all", 4, "phalanx 4", "all_allies"),
				face("strike", 4, "cleaver 4", "enemy"),
				face("shield", 5, "guard 5", "ally"),
				face("cleave", 3, "sweep 3", "all_enemies"),
				face("heal", 3, "rally 3", "self"),
			],
		},
		"sova": {
			"id": "sova", "name": "Sova", "title": "Night Ranger", "role": "striker", "hp_max": 20, "particle": "ash",
			"theme": "04_gothic_exploration",
			"motif": {"instrument": "pluck", "notes": [196.0, 293.66, 233.08], "step": 0.18, "blip_hz": 170.0},
			"passive": {"id": "night_arrow", "name": "Moonlit Aim", "desc": "Strikes ignore enemy Shield."},
			"barks": {"attack": "drawn and loosed.", "crit": "heart of the mark.", "defend": "fade into pines.", "hurt": "bad vantage...", "blank": "wind shifted."},
			"faces": [
				face("strike", 5, "arrow 5", "enemy", "ranged"),
				face("strike", 4, "volley 4", "enemy", "ranged"),
				face("poison", 3, "thorn 3", "enemy"),
				face("execute", 6, "snipe 6", "enemy", "ranged"),
				face("reroll", 1, "track +1r", "self", "cantrip"),
				face("shield", 3, "cloak 3", "self"),
			],
		},
		"celeste": {
			"id": "celeste", "name": "Celeste", "title": "Amethyst Cleric", "role": "mender", "hp_max": 21, "particle": "ash",
			"theme": "03_tavern_camp",
			"motif": {"instrument": "musicbox", "notes": [392.0, 493.88, 587.33], "step": 0.20, "blip_hz": 270.0},
			"passive": {"id": "grace_bell", "name": "Amethyst Grace", "desc": "All Heal faces restore +1 bonus HP."},
			"barks": {"attack": "mercy has teeth.", "crit": "radiant absolution!", "defend": "amethyst ward!", "hurt": "grant me strength...", "blank": "prayer unheard."},
			"faces": [
				face("heal", 6, "mend 6", "ally"),
				face("heal_all", 3, "hymn 3", "all_allies"),
				face("cleanse", 4, "grace 4", "ally"),
				face("shield_all", 3, "sanctuary 3", "all_allies"),
				face("shock", 3, "smite 3", "enemy"),
				face("empower", 2, "bless +2", "ally"),
			],
		},
		"vex": {
			"id": "vex", "name": "Vex", "title": "Owlin Scout", "role": "trickster", "hp_max": 18, "particle": "amber",
			"theme": "03_tavern_camp",
			"motif": {"instrument": "pluck", "notes": [587.33, 739.99, 880.0], "step": 0.09, "blip_hz": 410.0},
			"passive": {"id": "owl_eyes", "name": "Owl's Foresight", "desc": "Start every battle with +1 Reroll."},
			"barks": {"attack": "silent talons!", "crit": "never heard me!", "defend": "up to the rafters!", "hurt": "ruffled feathers!", "blank": "perching..."},
			"faces": [
				face("reroll", 2, "scout +2r", "self", "cantrip"),
				face("steal_shield", 4, "pilfer 4", "enemy"),
				face("strike", 4, "swoop 4", "enemy"),
				face("copy_die", 1, "mimic", "ally"),
				face("shock", 3, "screech 3", "enemy"),
				face("shield", 3, "evade 3", "self"),
			],
		},
		"brynn": {
			"id": "brynn", "name": "Brynn", "title": "Half-Orc Bruiser", "role": "warden", "hp_max": 27, "particle": "amber",
			"theme": "04_gothic_exploration",
			"motif": {"instrument": "abyss", "notes": [98.0, 146.83], "step": 0.16, "blip_hz": 135.0},
			"passive": {"id": "iron_grit", "name": "Iron Grit", "desc": "Gains +1 Empower whenever Brynn takes HP damage."},
			"barks": {"attack": "smash 'em flat!", "crit": "crunched like gravel!", "defend": "hit me harder!", "hurt": "hah! now i'm mad!", "blank": "missed swing!"},
			"faces": [
				face("strike", 6, "maul 6", "enemy", "heavy"),
				face("cleave", 4, "quake 4", "all_enemies"),
				face("shield", 5, "brace 5", "self"),
				face("strike", 5, "crush 5", "enemy"),
				face("steal_shield", 3, "shatter 3", "enemy"),
				face("blank", 0, "winded", "self"),
			],
		},
		"kora": {
			"id": "kora", "name": "Kora", "title": "Shadow Thief", "role": "trickster", "hp_max": 19, "particle": "cyan",
			"theme": "03_tavern_camp",
			"motif": {"instrument": "pluck", "notes": [392.0, 466.16, 587.33], "step": 0.10, "blip_hz": 350.0},
			"passive": {"id": "cutpurse", "name": "Cutpurse", "desc": "Earn +10 bonus Gold after every combat victory."},
			"barks": {"attack": "mine now!", "crit": "right between the ribs!", "defend": "smoke and mirrors!", "hurt": "hey, that's my good vest!", "blank": "empty pockets..."},
			"faces": [
				face("steal_shield", 4, "mug 4", "enemy"),
				face("poison", 3, "venom 3", "enemy"),
				face("strike", 4, "shiv 4", "enemy"),
				face("copy_die", 1, "sleight", "ally"),
				face("reroll", 1, "flip +1r", "self", "cantrip"),
				face("execute", 5, "backstab 5", "enemy"),
			],
		},
		"brigette": {
			"id": "brigette", "name": "Brigette", "title": "Iron Vanguard", "role": "warden", "hp_max": 26, "particle": "amber",
			"theme": "03_tavern_camp",
			"motif": {"instrument": "bell", "notes": [246.94, 369.99], "step": 0.22, "blip_hz": 255.0},
			"passive": {"id": "quartermaster", "name": "Steel Ledger", "desc": "Shield faces grant +1 bonus Shield."},
			"barks": {"attack": "paid in iron!", "crit": "ledger balanced!", "defend": "tight formation!", "hurt": "cheap shot!", "blank": "checking straps."},
			"faces": [
				face("shield", 5, "aegis 5", "ally"),
				face("shield_all", 4, "bulwark 4", "all_allies"),
				face("strike", 4, "halberd 4", "enemy"),
				face("empower", 2, "supply +2", "ally"),
				face("heal", 3, "ration 3", "ally"),
				face("shield", 4, "brace 4", "self", "cantrip"),
			],
		},
		"eclipse_light": {
			"id": "eclipse_light", "name": "Solenne", "title": "The Pale Radiance", "role": "mender", "hp_max": 22, "particle": "amber",
			"theme": "05_mystery_tension",
			"motif": {"instrument": "bell", "notes": [523.25, 659.25, 783.99], "step": 0.25, "blip_hz": 330.0},
			"passive": {"id": "pale_halo", "name": "Solar Halo", "desc": "Healing or Cleansing grants Blessed (+1) to target."},
			"barks": {"attack": "be cleansed in glass.", "crit": "blinding absolution!", "defend": "light endures.", "hurt": "fractured mirror...", "blank": "fading ray."},
			"faces": [
				face("heal_all", 4, "radiance 4", "all_allies"),
				face("cleanse", 4, "absolve 4", "ally"),
				face("cleave", 4, "scorch 4", "all_enemies"),
				face("shield_all", 4, "halo 4", "all_allies"),
				face("empower", 3, "dawn +3", "ally"),
				face("blank", 0, "waning", "self"),
			],
		},
		"eclipse_shadow": {
			"id": "eclipse_shadow", "name": "Nyxara", "title": "Umbral Sovereign", "role": "arcanist", "hp_max": 21, "particle": "cyan",
			"theme": "07_tragedy_betrayal",
			"motif": {"instrument": "chord", "notes": [130.81, 196.0, 233.08, 311.13], "step": 0.0, "blip_hz": 205.0},
			"passive": {"id": "velvet_void", "name": "Velvet Sanctuary", "desc": "Enemies afflicted with Shock deal -2 instead of -1."},
			"barks": {"attack": "rest, if you dare.", "crit": "into velvet night.", "defend": "stars veil us.", "hurt": "cold intrusion...", "blank": "starless hush."},
			"faces": [
				face("curse_flip", 4, "eclipse 4", "enemy"),
				face("shock", 4, "void 4", "enemy"),
				face("copy_die", 1, "mirror", "ally"),
				face("cleave", 3, "umbra 3", "all_enemies"),
				face("strike", 5, "dusk 5", "enemy", "vampiric"),
				face("blank", 0, "slumber", "self"),
			],
		},
		"pale_inquisitor": {
			"id": "pale_inquisitor", "name": "Sister Isolde", "title": "Pale Confessor", "role": "warden", "hp_max": 25, "particle": "ash",
			"theme": "06_boss_showdown",
			"motif": {"instrument": "bell", "notes": [293.66, 220.0], "step": 0.45, "blip_hz": 215.0},
			"passive": {"id": "synod_cordon", "name": "Pale Cordon", "desc": "Immune to Hollowed and Poisoned."},
			"barks": {"attack": "confess your fracture!", "crit": "purged cleanly!", "defend": "cordon holds.", "hurt": "my pauldron...!", "blank": "silent penance."},
			"faces": [
				face("shield", 5, "cordon 5", "ally"),
				face("strike", 5, "censure 5", "enemy"),
				face("cleanse", 4, "confess 4", "ally"),
				face("shock", 4, "condemn 4", "enemy"),
				face("shield_all", 3, "synod 3", "all_allies"),
				face("execute", 6, "purge 6", "enemy"),
			],
		},
		"eye_tyrant": {
			"id": "eye_tyrant", "name": "Vorgath", "title": "The Abyssal Gaze", "role": "arcanist", "hp_max": 24, "particle": "cyan",
			"theme": "06_boss_showdown",
			"motif": {"instrument": "abyss", "notes": [73.42, 110.0, 103.83], "step": 0.28, "blip_hz": 110.0},
			"passive": {"id": "eleven_eyes", "name": "Eleven Eyes", "desc": "Copy and Curse-Flip faces also deal 2 damage to all enemies."},
			"barks": {"attack": "we see eleven flaws!", "crit": "archived in ash!", "defend": "vault sealed!", "hurt": "stop poking our stalks!", "blank": "blinking..."},
			"faces": [
				face("shock", 4, "gaze 4", "enemy"),
				face("cleave", 4, "beam 4", "all_enemies"),
				face("copy_die", 1, "archive", "ally"),
				face("curse_flip", 4, "unmake 4", "enemy"),
				face("poison", 3, "rot-eye 3", "enemy"),
				face("blank", 0, "paranoia", "self"),
			],
		},
		"spore_empress": {
			"id": "spore_empress", "name": "Empress Vaelora", "title": "The Spore-Mother", "role": "mender", "hp_max": 23, "particle": "emerald",
			"theme": "07_tragedy_betrayal",
			"motif": {"instrument": "chord", "notes": [138.59, 207.65, 261.63, 329.63], "step": 0.0, "blip_hz": 210.0},
			"passive": {"id": "mycelial_web", "name": "Under-Root", "desc": "Whenever Poison ticks on enemies, heal lowest-HP ally +1."},
			"barks": {"attack": "the root endures.", "crit": "bloom in decay!", "defend": "spores shelter you.", "hurt": "do not scorch the root!", "blank": "dormant mycelium."},
			"faces": [
				face("poison", 4, "spores 4", "enemy"),
				face("heal_all", 3, "bloom 3", "all_allies"),
				face("poison", 3, "blight 3", "all_enemies"),
				face("heal", 5, "nectar 5", "ally"),
				face("shield_all", 3, "canopy 3", "all_allies"),
				face("blank", 0, "wilting", "self"),
			],
		},
		"shadow_duelist": {
			"id": "shadow_duelist", "name": "Cassian", "title": "Twin-Ash Blade", "role": "striker", "hp_max": 22, "particle": "crimson",
			"theme": "04_gothic_exploration",
			"motif": {"instrument": "pluck", "notes": [220.0, 329.63, 277.18], "step": 0.12, "blip_hz": 200.0},
			"passive": {"id": "lie_and_bill", "name": "The Lie & The Bill", "desc": "Every 2nd die cast in a turn deals +3 bonus damage."},
			"barks": {"attack": "here comes the bill.", "crit": "debt collected.", "defend": "ash hides the blade.", "hurt": "still standing.", "blank": "exhaling smoke..."},
			"faces": [
				face("strike", 5, "oathblade 5", "enemy"),
				face("execute", 6, "shadowfang 6", "enemy"),
				face("cleave", 3, "twin-ash 3", "all_enemies"),
				face("steal_shield", 3, "disarm 3", "enemy"),
				face("shield", 4, "smoke 4", "self"),
				face("reroll", 1, "step +1r", "self", "cantrip"),
			],
		},
	}

## 18 Named Duo Synergies (auto-active when both characters are in your 3-hero squad)
const DUO_SYNERGIES := [
	{"id": "duo_ember_crow",     "pair": ["mc_default", "feathered_armor"],    "name": "Ember & Crow",      "desc": "First Strike each turn grants +2 Shield to the lowest-HP ally."},
	{"id": "duo_clockwork_grace","pair": ["gnome_tinkerer", "celeste"],        "name": "Clockwork Grace",   "desc": "Healing an ally also cleanses 1 debuff and grants Blessed (+1)."},
	{"id": "duo_broken_oath",    "pair": ["jinn", "fiddlestik"],               "name": "Broken Oath",       "desc": "Poisoned enemies take +2 bonus damage from all Strikes & Cleaves."},
	{"id": "duo_twin_blades",    "pair": ["shadow_duelist", "baski"],          "name": "Twin Blades",       "desc": "First Reroll each turn deals 2 damage to a random enemy."},
	{"id": "duo_heresy_scalpel", "pair": ["alchemist_boss", "pale_inquisitor"],"name": "Heresy & Scalpel",  "desc": "Shocking an enemy grants +2 Shield to the caster."},
	{"id": "duo_shattered_spire","pair": ["emerald_sorceress", "elder_arcanist"],"name": "Shattered Spire", "desc": "Casting an Arcanist die grants +1 Empower to the next die this turn."},
	{"id": "duo_ashen_eclipse",  "pair": ["eclipse_light", "eclipse_shadow"],  "name": "Ashen Eclipse",     "desc": "Start every fight with +1 extra Reroll and Ember Ward on all heroes."},
	{"id": "duo_iron_wall",      "pair": ["stephan", "brigette"],              "name": "Iron Wall",         "desc": "Carry over 50% of unused Shield into the next turn."},
	{"id": "duo_tavern_scouts",  "pair": ["kora", "vex"],                      "name": "Perch & Pocket",    "desc": "First Shield or Steal Shield each turn deals 3 damage to the lowest-HP enemy."},
	{"id": "duo_sanctum_guard",  "pair": ["sova", "brynn"],                    "name": "Great War Vets",    "desc": "First Cleave or Ranged Strike each turn deals +2 bonus damage."},
	{"id": "duo_vanguard_coven", "pair": ["lumi", "rouge"],                    "name": "Vanguard Coven",    "desc": "Healing an ally also grants +2 Shield to that ally."},
	{"id": "duo_two_empresses",  "pair": ["empress", "spore_empress"],         "name": "Two Empresses",     "desc": "Vampiric Strikes and Poison casts grant +1 Empower to the caster."},
	{"id": "duo_sunken_pact",    "pair": ["eye_tyrant", "elder_arcanist"],     "name": "Sunken Pact",       "desc": "Applying Shock or Copy Die heals the lowest-HP ally +2 HP."},
	{"id": "duo_under_root",     "pair": ["spore_empress", "fiddlestik"],      "name": "Under-Root",        "desc": "Applying Poison heals the lowest-HP ally +2 HP."},
	{"id": "duo_house_on_bend",  "pair": ["shadow_duelist", "jinn"],           "name": "House on the Bend", "desc": "Killing an enemy grants +2 Shield and +1 Empower to all living allies."},
	{"id": "duo_separated_coils","pair": ["alchemist_boss", "gnome_tinkerer"], "name": "Separated Coils",   "desc": "Every Reroll deals 2 lightning damage to the lowest-HP enemy."},
	{"id": "duo_pauldron_bell",  "pair": ["celeste", "pale_inquisitor"],       "name": "Pauldron & Bell",   "desc": "Cleanse or Heal casts also grant +2 Shield to the target."},
	{"id": "duo_black_cat",      "pair": ["rouge", "baski"],                   "name": "Black Cat's Lesson","desc": "Curse Flip or Steal Shield grants +1 Reroll (once per turn)."},
]

## 24 Gothic Relics using existing verified Hi-Bit icons
const RELICS := {
	"relic_voss_coil":      {"id": "relic_voss_coil",      "name": "Voss's Voltaic Coil", "rarity": "rare",      "icon": "item_voss_syringe",  "desc": "Every 2nd Reroll deals 3 lightning damage to all enemies."},
	"relic_crow_feather":   {"id": "relic_crow_feather",   "name": "Black Crow Feather",  "rarity": "uncommon",  "icon": "item_crow_feather",  "desc": "Rolling a Blank face grants +3 Shield to all allies."},
	"relic_ember_lantern":  {"id": "relic_ember_lantern",  "name": "Ember-Kin Lantern",   "rarity": "legendary", "icon": "item_lantern",       "desc": "All heroes start battle with +3 Shield and Ember Ward."},
	"relic_fletch_gear":    {"id": "relic_fletch_gear",    "name": "Aether Escapement",   "rarity": "rare",      "icon": "item_clockwork_gear","desc": "+1 max Reroll every turn."},
	"relic_crimson_crown":  {"id": "relic_crimson_crown",  "name": "Crimson Crown Shard", "rarity": "legendary", "icon": "item_crimson_crown", "desc": "All Strikes & Cleaves deal +1 bonus damage."},
	"relic_straw_charm":    {"id": "relic_straw_charm",    "name": "Fiddlestik's Charm",  "rarity": "legendary", "icon": "item_straw_charm",   "desc": "Once per run: when a hero would die, survive with 4 HP & +4 Shield, then the charm shatters."},
	"relic_tori_tome":      {"id": "relic_tori_tome",      "name": "Master Tori's Tome",  "rarity": "rare",      "icon": "item_spellbook",     "desc": "Turn 1 of every battle: all heroes gain Blessed (+1)."},
	"relic_signet_ring":    {"id": "relic_signet_ring",    "name": "Oathspeaker Signet",  "rarity": "common",    "icon": "item_signet_ring",   "desc": "All Shield faces grant +2 extra Shield."},
	"relic_skeleton_key":   {"id": "relic_skeleton_key",   "name": "Wrought Skeleton Key","rarity": "uncommon",  "icon": "item_skeleton_key",  "desc": "Relic Vaults & Post-Fight Drafts yield +20 bonus Gold."},
	"relic_ancient_map":    {"id": "relic_ancient_map",    "name": "Valley Leyline Map",  "rarity": "common",    "icon": "item_ancient_map",   "desc": "Heal all heroes +3 HP after every combat victory."},
	"relic_emerald_shard":  {"id": "relic_emerald_shard",  "name": "Emerald Fire Shard",  "rarity": "rare",      "icon": "item_emerald_shard", "desc": "Applying Poison applies +1 extra Poison stack."},
	"relic_thief_lockpick": {"id": "relic_thief_lockpick", "name": "Thief's Lockpicks",   "rarity": "common",    "icon": "item_lockpick",      "desc": "First enemy killed each combat drops +15 Gold."},
	"relic_iron_dagger":    {"id": "relic_iron_dagger",    "name": "Gothic Iron Dagger",  "rarity": "common",    "icon": "item_dagger",        "desc": "First Strike each combat deals +3 bonus damage."},
	"relic_seal_scroll":    {"id": "relic_seal_scroll",    "name": "Academy Seal Scroll", "rarity": "uncommon",  "icon": "item_arcane_scroll", "desc": "Shock faces deal +2 bonus damage."},
	"relic_vitality_vial":  {"id": "relic_vitality_vial",  "name": "Alchemical Flask",    "rarity": "common",    "icon": "item_health_vial",   "desc": "All Heal faces restore +2 extra HP."},
	"relic_gold_pouch":     {"id": "relic_gold_pouch",     "name": "Quartermaster Pouch", "rarity": "common",    "icon": "item_gold_pouch",    "desc": "Gain +50 Gold immediately when claimed."},
	"relic_blood_moon":     {"id": "relic_blood_moon",     "name": "Blood Moon Sigil",    "rarity": "legendary", "icon": "ui/icons_extra/factions_twists/twist_blood_moon.png", "desc": "All heroes gain +2 Strike/Cleave damage, enemies gain +1 attack."},
	"relic_fog_censer":     {"id": "relic_fog_censer",     "name": "Alchemical Censer",   "rarity": "uncommon",  "icon": "ui/icons_extra/factions_twists/twist_alchemical_fog.png", "desc": "Start every battle applying 2 Poison to all enemies."},
	"relic_clock_pendulum": {"id": "relic_clock_pendulum", "name": "Midnight Pendulum",   "rarity": "rare",      "icon": "ui/icons_extra/factions_twists/twist_ticking_clock.png", "desc": "On Turn 3+, all heroes gain +1 Empower every turn."},
	"relic_academy_crest":  {"id": "relic_academy_crest",  "name": "Academy Crest",       "rarity": "uncommon",  "icon": "ui/icons_extra/factions_twists/faction_academy.png", "desc": "Empower faces grant +1 extra Empower."},
	"relic_court_chalice":  {"id": "relic_court_chalice",  "name": "Crimson Chalice",     "rarity": "rare",      "icon": "ui/icons_extra/factions_twists/faction_crimson_court.png", "desc": "Every kill heals all living heroes +2 HP."},
	"relic_emerald_ring":   {"id": "relic_emerald_ring",   "name": "Emerald Ring",        "rarity": "uncommon",  "icon": "ui/icons_extra/factions_twists/faction_emerald_empire.png", "desc": "Execute faces trigger threshold increases to 60% enemy HP."},
	"relic_rebel_banner":   {"id": "relic_rebel_banner",   "name": "Resistance Banner",   "rarity": "rare",      "icon": "ui/icons_extra/factions_twists/faction_resistance.png", "desc": "Heroes below 50% HP gain +2 to all die values."},
	"relic_blessed_bell":   {"id": "relic_blessed_bell",   "name": "Cathedral Handbell",  "rarity": "uncommon",  "icon": "ui/icons_extra/status_stats/status_blessed.png", "desc": "Cleanse also heals +3 HP."},
}

## 6 Gothic Tinctures (single-use combat consumables, max 3 slots)
const TINCTURES := {
	"tinc_hearth_elixir": {
		"id": "tinc_hearth_elixir", "name": "Hearth Elixir", "price": 25,
		"icon": "ui/roguelite/tinc_hearth_elixir.png",
		"desc": "Hearth-Hall tonic: heal lowest-HP hero +8 HP and cleanse debuffs.",
	},
	"tinc_voltaic_draught": {
		"id": "tinc_voltaic_draught", "name": "Voltaic Draught", "price": 25,
		"icon": "ui/roguelite/tinc_voltaic_draught.png",
		"desc": "Voss's coil brew: deal 7 damage and apply Shock to all enemies.",
	},
	"tinc_iron_ward": {
		"id": "tinc_iron_ward", "name": "Iron Ward Phial", "price": 25,
		"icon": "ui/roguelite/tinc_iron_ward.png",
		"desc": "Synod vanguard oil: grant +7 Shield to all living heroes.",
	},
	"tinc_aether_oil": {
		"id": "tinc_aether_oil", "name": "Aether Oil", "price": 20,
		"icon": "ui/roguelite/tinc_aether_oil.png",
		"desc": "Fletch's gear-loft oil: gain +2 Rerolls this turn.",
	},
	"tinc_eclipse_ash": {
		"id": "tinc_eclipse_ash", "name": "Eclipse Ash", "price": 20,
		"icon": "ui/roguelite/tinc_eclipse_ash.png",
		"desc": "Solenne & Nyxara's ash: shift Eclipse toward Twilight and +2 to next die.",
	},
	"tinc_blight_vial": {
		"id": "tinc_blight_vial", "name": "Blight Vial", "price": 25,
		"icon": "ui/roguelite/tinc_blight_vial.png",
		"desc": "Vaelora's Low-Mire sap: apply 4 Poison to all enemies.",
	},
}

## 30 Forgeable Die Faces (offered at Die-Forge Shrines & Post-Combat Drafts)
static func get_forge_faces() -> Array:
	return [
		# Common (10)
		{"id": "ff_slash_5",     "rarity": "common",    "face": face("strike", 5, "slash 5", "enemy")},
		{"id": "ff_guard_5",     "rarity": "common",    "face": face("shield", 5, "guard 5", "ally")},
		{"id": "ff_mend_5",      "rarity": "common",    "face": face("heal", 5, "mend 5", "ally")},
		{"id": "ff_cleave_3",    "rarity": "common",    "face": face("cleave", 3, "cleave 3", "all_enemies")},
		{"id": "ff_venom_3",     "rarity": "common",    "face": face("poison", 3, "venom 3", "enemy")},
		{"id": "ff_spark_4",     "rarity": "common",    "face": face("shock", 4, "spark 4", "enemy")},
		{"id": "ff_aegis_3",     "rarity": "common",    "face": face("shield_all", 3, "aegis 3", "all_allies")},
		{"id": "ff_bless_3",     "rarity": "common",    "face": face("empower", 3, "surge +3", "ally")},
		{"id": "ff_purify_4",    "rarity": "common",    "face": face("cleanse", 4, "purify 4", "ally")},
		{"id": "ff_cantrip_sh2", "rarity": "common",    "face": face("shield", 3, "auto-sh 3", "self", "cantrip")},
		# Rare (12)
		{"id": "ff_vamp_6",      "rarity": "rare",      "face": face("strike", 6, "siphon 6", "enemy", "vampiric")},
		{"id": "ff_cleave_5",    "rarity": "rare",      "face": face("cleave", 5, "tempest 5", "all_enemies")},
		{"id": "ff_aegis_5",     "rarity": "rare",      "face": face("shield_all", 5, "fortress 5", "all_allies")},
		{"id": "ff_hymn_4",      "rarity": "rare",      "face": face("heal_all", 4, "chorus 4", "all_allies")},
		{"id": "ff_venom_all_3", "rarity": "rare",      "face": face("poison", 3, "plague 3", "all_enemies")},
		{"id": "ff_shock_clv_4", "rarity": "rare",      "face": face("shock", 4, "arc-clv 4", "enemy", "cleave")},
		{"id": "ff_exec_7",      "rarity": "rare",      "face": face("execute", 7, "reap 7", "enemy")},
		{"id": "ff_steal_5",     "rarity": "rare",      "face": face("steal_shield", 5, "plunder 5", "enemy")},
		{"id": "ff_curse_5",     "rarity": "rare",      "face": face("curse_flip", 5, "hex-flip 5", "enemy")},
		{"id": "ff_copy",        "rarity": "rare",      "face": face("copy_die", 1, "echo die", "ally")},
		{"id": "ff_reroll_2",    "rarity": "rare",      "face": face("reroll", 2, "fate +2r", "self", "cantrip")},
		{"id": "ff_pierce_6",    "rarity": "rare",      "face": face("strike", 6, "pierce 6", "enemy", "ranged")},
		# Legendary (8)
		{"id": "ff_eclipse_8",   "rarity": "legendary", "face": face("strike", 8, "eclipse 8", "enemy", "vampiric")},
		{"id": "ff_cataclysm_6", "rarity": "legendary", "face": face("cleave", 6, "cataclysm 6", "all_enemies")},
		{"id": "ff_miracle_6",   "rarity": "legendary", "face": face("heal_all", 6, "miracle 6", "all_allies")},
		{"id": "ff_bastion_7",   "rarity": "legendary", "face": face("shield_all", 7, "citadel 7", "all_allies")},
		{"id": "ff_exec_10",     "rarity": "legendary", "face": face("execute", 10, "guillotine 10", "enemy")},
		{"id": "ff_empower_5",   "rarity": "legendary", "face": face("empower", 5, "ascend +5", "ally")},
		{"id": "ff_cantrip_cl3", "rarity": "legendary", "face": face("cleave", 3, "auto-clv 3", "all_enemies", "cantrip")},
		{"id": "ff_plague_5",    "rarity": "legendary", "face": face("poison", 5, "blight 5", "all_enemies")},
	]

## 24 Enemies & 7 Act Bosses — every foe uses a living portrait from our 25-character cast!
static func get_enemies() -> Dictionary:
	return {
		# Act 1 Skirmish & Elite
		"en_synod_acolyte": {"id": "en_synod_acolyte", "name": "Synod Zealot",    "portrait_id": "pale_inquisitor", "act": 1, "tier": "normal", "hp": 20, "intents": [
			{"kind": "attack", "value": 6, "label": "strike 6"},
			{"kind": "shield", "value": 6, "label": "ward 6"},
			{"kind": "shock",  "value": 5, "label": "censure 5"},
		]},
		"en_alley_cutthroat": {"id": "en_alley_cutthroat", "name": "Dusk Cutthroat", "portrait_id": "kora", "act": 1, "tier": "normal", "hp": 18, "intents": [
			{"kind": "attack", "value": 7, "label": "shiv 7"},
			{"kind": "poison", "value": 3, "label": "venom 3"},
			{"kind": "attack", "value": 5, "label": "slash 5"},
		]},
		"en_plague_brewer": {"id": "en_plague_brewer", "name": "Plague Brewer",   "portrait_id": "alchemist_boss", "act": 1, "tier": "normal", "hp": 21, "intents": [
			{"kind": "poison", "value": 3, "label": "blight 3"},
			{"kind": "attack_all", "value": 4, "label": "fumes 4"},
			{"kind": "heal_self", "value": 5, "label": "tonic 5"},
		]},
		"en_iron_deserter": {"id": "en_iron_deserter", "name": "Iron Deserter",   "portrait_id": "brynn", "act": 1, "tier": "normal", "hp": 24, "intents": [
			{"kind": "attack", "value": 7, "label": "maul 7"},
			{"kind": "shield", "value": 7, "label": "brace 7"},
			{"kind": "attack", "value": 8, "label": "crush 8"},
		]},
		"en_night_stalker": {"id": "en_night_stalker", "name": "Mist Stalker",    "portrait_id": "sova", "act": 1, "tier": "normal", "hp": 19, "intents": [
			{"kind": "attack", "value": 6, "label": "snipe 6"},
			{"kind": "poison", "value": 3, "label": "thorn 3"},
			{"kind": "attack", "value": 7, "label": "arrow 7"},
		]},
		"en_elite_duelist": {"id": "en_elite_duelist", "name": "Ash Duelist",     "portrait_id": "shadow_duelist", "act": 1, "tier": "elite", "hp": 34, "intents": [
			{"kind": "attack", "value": 9, "label": "oathblade 9"},
			{"kind": "attack_all", "value": 5, "label": "twin-ash 5"},
			{"kind": "shield", "value": 8, "label": "smoke 8"},
		]},
		"en_elite_knight": {"id": "en_elite_knight", "name": "Hollow Knight",     "portrait_id": "stephan", "act": 1, "tier": "elite", "hp": 36, "intents": [
			{"kind": "shield", "value": 9, "label": "bastion 9"},
			{"kind": "attack", "value": 8, "label": "halberd 8"},
			{"kind": "hollow", "value": 5, "label": "curse 5"},
		]},
		# Act 2 Skirmish & Elite
		"en_academy_mage": {"id": "en_academy_mage", "name": "Rogue Arcanist",    "portrait_id": "elder_arcanist", "act": 2, "tier": "normal", "hp": 20, "intents": [
			{"kind": "shock",  "value": 6, "label": "arc 6"},
			{"kind": "attack_all", "value": 4, "label": "nova 4"},
			{"kind": "shield", "value": 6, "label": "sigil 6"},
		]},
		"en_clockwork_fiend": {"id": "en_clockwork_fiend", "name": "Clockwork Imp", "portrait_id": "gnome_tinkerer", "act": 2, "tier": "normal", "hp": 18, "intents": [
			{"kind": "shock",  "value": 5, "label": "jolt 5"},
			{"kind": "attack", "value": 7, "label": "bolt 7"},
			{"kind": "shield", "value": 6, "label": "gear 6"},
		]},
		"en_corn_reaper": {"id": "en_corn_reaper", "name": "Harvest Husk",        "portrait_id": "fiddlestik", "act": 2, "tier": "normal", "hp": 21, "intents": [
			{"kind": "attack", "value": 7, "label": "scythe 7"},
			{"kind": "poison", "value": 3, "label": "blight 3"},
			{"kind": "hollow", "value": 5, "label": "dread 5"},
		]},
		"en_hex_witch": {"id": "en_hex_witch", "name": "Brimstone Witch",         "portrait_id": "rouge", "act": 2, "tier": "normal", "hp": 19, "intents": [
			{"kind": "hollow", "value": 5, "label": "hex 5"},
			{"kind": "poison", "value": 3, "label": "venom 3"},
			{"kind": "attack_all", "value": 4, "label": "cinder 4"},
		]},
		"en_elite_spore": {"id": "en_elite_spore", "name": "Spore Matriarch",     "portrait_id": "spore_empress", "act": 2, "tier": "elite", "hp": 36, "intents": [
			{"kind": "poison_all", "value": 3, "label": "spores 3"},
			{"kind": "heal_self", "value": 6, "label": "bloom 6"},
			{"kind": "attack_all", "value": 5, "label": "roots 5"},
		]},
		"en_elite_watcher": {"id": "en_elite_watcher", "name": "Vault Beholder",  "portrait_id": "eye_tyrant", "act": 2, "tier": "elite", "hp": 34, "intents": [
			{"kind": "shock",  "value": 8, "label": "gaze 8"},
			{"kind": "hollow", "value": 6, "label": "unmake 6"},
			{"kind": "attack_all", "value": 5, "label": "beam 5"},
		]},
		# Act 3 Skirmish & Elite
		"en_crimson_guard": {"id": "en_crimson_guard", "name": "Crimson Guard",   "portrait_id": "brigette", "act": 3, "tier": "normal", "hp": 28, "intents": [
			{"kind": "shield", "value": 9, "label": "citadel 9"},
			{"kind": "attack", "value": 9, "label": "halberd 9"},
			{"kind": "attack_all", "value": 5, "label": "sweep 5"},
		]},
		"en_umbral_blade": {"id": "en_umbral_blade", "name": "Umbral Blade",      "portrait_id": "baski", "act": 3, "tier": "normal", "hp": 25, "intents": [
			{"kind": "attack", "value": 10, "label": "lunge 10"},
			{"kind": "poison", "value": 4, "label": "night 4"},
			{"kind": "shield", "value": 7, "label": "parry 7"},
		]},
		"en_radiant_seraph": {"id": "en_radiant_seraph", "name": "Pale Zealot",   "portrait_id": "celeste", "act": 3, "tier": "normal", "hp": 24, "intents": [
			{"kind": "heal_self", "value": 7, "label": "hymn 7"},
			{"kind": "shock",  "value": 8, "label": "smite 8"},
			{"kind": "attack_all", "value": 5, "label": "flare 5"},
		]},
		"en_elite_raven": {"id": "en_elite_raven", "name": "Hollowed Guide",      "portrait_id": "feathered_armor", "act": 3, "tier": "elite", "hp": 44, "intents": [
			{"kind": "attack_all", "value": 6, "label": "flock 6"},
			{"kind": "hollow", "value": 8, "label": "forget 8"},
			{"kind": "shield", "value": 10, "label": "mantle 10"},
		]},
		# 8 Act Bosses
		"boss_voss": {
			"id": "boss_voss", "name": "Doctor Voss, Lightning Surgeon", "portrait_id": "alchemist_boss", "act": 1, "tier": "boss", "hp": 60,
			"trait": {"name": "Voltaic Aura", "desc": "Shocks a hero every 2nd turn."},
			"phase2": {"name": "Surgical Frenzy", "desc": "+8 HP & shifts Eclipse to Total Umbra."},
			"intents": [
				{"kind": "shock",      "value": 8, "label": "voltaic surge 8"},
				{"kind": "attack_all", "value": 5, "label": "coil storm 5"},
				{"kind": "heal_self",  "value": 7, "label": "serum drip 7"},
				{"kind": "attack",     "value": 10,"label": "scalpel 10"},
			],
		},
		"boss_isolde": {
			"id": "boss_isolde", "name": "Sister Isolde, Pale Confessor", "portrait_id": "pale_inquisitor", "act": 1, "tier": "boss", "hp": 64,
			"trait": {"name": "Sanctified", "desc": "Starts with 2 Ember Ward."},
			"phase2": {"name": "Pale Cordon", "desc": "+12 Shield & Hollows highest-HP hero."},
			"intents": [
				{"kind": "shield",     "value": 10,"label": "pale cordon 10"},
				{"kind": "attack",     "value": 9, "label": "censure 9"},
				{"kind": "hollow",     "value": 6, "label": "confess 6"},
				{"kind": "attack_all", "value": 5, "label": "synod toll 5"},
			],
		},
		"boss_python": {
			"id": "boss_python", "name": "Empress Python, Emerald Usurper", "portrait_id": "emerald_sorceress", "act": 2, "tier": "boss", "hp": 68,
			"trait": {"name": "Venomous Scales", "desc": "Attackers suffer 1 Poison while she has Shield."},
			"phase2": {"name": "Shed Skin", "desc": "Cleanses own Poison & applies 2 Poison to all heroes."},
			"intents": [
				{"kind": "poison_all", "value": 3, "label": "emerald venom 3"},
				{"kind": "attack_all", "value": 7, "label": "serpent fire 7"},
				{"kind": "attack",     "value": 12,"label": "usurp 12"},
				{"kind": "shield",     "value": 10,"label": "sanctum ward 10"},
			],
		},
		"boss_jinn": {
			"id": "boss_jinn", "name": "Jinn, the Oathbreaker", "portrait_id": "jinn", "act": 2, "tier": "boss", "hp": 72,
			"trait": {"name": "Oathbreaker", "desc": "Gains +2 attack whenever a hero rolls Blank."},
			"phase2": {"name": "Black Wings", "desc": "+10 Shield & attacks heal Jinn."},
			"intents": [
				{"kind": "attack",     "value": 13,"label": "oathbreak 13"},
				{"kind": "attack_all", "value": 6, "label": "black gale 6"},
				{"kind": "hollow",     "value": 8, "label": "betrayal 8"},
				{"kind": "heal_self",  "value": 8, "label": "carrion feast 8"},
			],
		},
		"boss_camille": {
			"id": "boss_camille", "name": "Empress Camille, Crimson Monarch", "portrait_id": "empress", "act": 3, "tier": "boss", "hp": 96,
			"trait": {"name": "Crimson Court", "desc": "Gains +4 Shield in Radiance."},
			"phase2": {"name": "Blood Moon", "desc": "Pulls Eclipse -1 each turn & +8 Shield."},
			"intents": [
				{"kind": "attack_all", "value": 8, "label": "murder of crows 8"},
				{"kind": "attack",     "value": 15,"label": "crimson decree 15"},
				{"kind": "hollow",     "value": 10,"label": "lake's toll 10"},
				{"kind": "shield",     "value": 14,"label": "obsidian throne 14"},
			],
		},
		"boss_vorgath": {
			"id": "boss_vorgath", "name": "Vorgath, Abyssal Archive", "portrait_id": "eye_tyrant", "act": 3, "tier": "boss", "hp": 92,
			"trait": {"name": "Eleven Eyes", "desc": "Gains +2 Shield when heroes cast Copy or Empower."},
			"phase2": {"name": "Memory Wipe", "desc": "Hollows a hero & gains +10 Shield."},
			"intents": [
				{"kind": "shock",      "value": 12,"label": "central gaze 12"},
				{"kind": "poison_all", "value": 4, "label": "memory rot 4"},
				{"kind": "attack_all", "value": 8, "label": "eleven beams 8"},
				{"kind": "hollow",     "value": 9, "label": "erase 9"},
			],
		},
		"boss_solenne": {
			"id": "boss_solenne", "name": "Solenne, Pale Radiance", "portrait_id": "eclipse_light", "act": 3, "tier": "boss", "hp": 60,
			"trait": {"name": "Radiant Twin", "desc": "Shifts Eclipse +1 each turn."},
			"phase2": {"name": "Eclipse Fury", "desc": "+10 Shield & +3 intent power."},
			"intents": [
				{"kind": "attack_all", "value": 7, "label": "glass dawn 7"},
				{"kind": "heal_self",  "value": 8, "label": "solar halo 8"},
				{"kind": "shock",      "value": 10,"label": "absolution 10"},
			],
		},
		"boss_nyxara": {
			"id": "boss_nyxara", "name": "Nyxara, Umbral Sovereign", "portrait_id": "eclipse_shadow", "act": 3, "tier": "boss", "hp": 58,
			"trait": {"name": "Umbral Twin", "desc": "Shifts Eclipse -1 each turn."},
			"phase2": {"name": "Eclipse Fury", "desc": "+10 Shield & +3 intent power."},
			"intents": [
				{"kind": "hollow",     "value": 9, "label": "velvet hush 9"},
				{"kind": "attack",     "value": 12,"label": "starless rend 12"},
				{"kind": "attack_all", "value": 6, "label": "eternal dusk 6"},
			],
		},
	}

## 20 Escalating Ascension Tiers (cumulative!)
const ASCENSION_RULES := [
	"Standard Descent - balanced tactical baseline.",
	"Ascension 1: Elites appear more frequently on the map.",
	"Ascension 2: Act Bosses have +15% Max HP.",
	"Ascension 3: Normal enemies deal +1 damage.",
	"Ascension 4: Elites deal +1 damage and start with +4 Shield.",
	"Ascension 5: Heroes heal 10% less between Acts.",
	"Ascension 6: Tavern healing and promotions cost +20 Gold.",
	"Ascension 7: Normal enemies have +15% Max HP.",
	"Ascension 8: Act Bosses deal +1 damage.",
	"Ascension 9: Start the run with 0 Gold.",
	"Ascension 10: Elites have +20% Max HP.",
	"Ascension 11: Enemies gain +1 Shield every turn they attack.",
	"Ascension 12: Act 2 & Act 3 Bosses start with Ember Ward.",
	"Ascension 13: All heroes start with -2 Max HP.",
	"Ascension 14: Act 3 enemies deal +1 extra damage.",
	"Ascension 15: Post-combat heal relics heal 1 less.",
	"Ascension 16: Bosses have +30% total Max HP.",
	"Ascension 17: Enemies with Poison/Shock apply +1 stack.",
	"Ascension 18: Lose 1 Reroll on Turn 1 of Boss Fights.",
	"Ascension 19: All enemies deal +1 additional damage.",
	"Ascension 20: Eclipse Apex - Act 3 Boss spawns alongside an Elite Vanguard.",
]

## 12 Short 1-Screen Mystery Curios for '?' map nodes
const CURIOS := [
	{
		"id": "curio_blood_altar", "title": "the crimson font", "bg": "23_cathedral_altar.png", "portrait": "empress",
		"desc": "a crimson basin from brine hall's feast still pulses. drink for power, or smash it for coin.",
		"choices": [
			{"id": "drink", "label": "drink (-5 hp each, gain a random relic)", "op": "hp_for_relic"},
			{"id": "smash", "label": "smash the font (+55 gold)", "op": "gain_gold_55"},
			{"id": "leave", "label": "walk past (leave untouched)", "op": "leave_curio"},
		],
	},
	{
		"id": "curio_anvil", "title": "the obsidian anvil", "bg": "35_blacksmith_forge.png", "portrait": "brynn",
		"desc": "an old split-mill anvil hums with cinder's heat. temper your squad's dice or strip the brass.",
		"choices": [
			{"id": "promote", "label": "temper arms (promote lead hero +1 tier, -30g)", "op": "promote_lead"},
			{"id": "forge",   "label": "free die-forge (upgrade 1 hero die face)", "op": "open_forge"},
			{"id": "salvage", "label": "salvage brass (+45 gold)", "op": "gain_gold_45"},
		],
	},
	{
		"id": "curio_seer", "title": "the blind seer's tent", "bg": "36_seers_tent.png", "portrait": "eclipse_shadow",
		"desc": "Three face-down tarots hover in starlight. Draw a card and let luck decide your fate.",
		"choices": [
			{"id": "tarot_moon",  "label": "draw the veiled moon (unknown fate)", "op": "tarot_random"},
			{"id": "tarot_sun",   "label": "draw the eclipsed sun (unknown fate)", "op": "tarot_random"},
			{"id": "tarot_tower", "label": "draw the hollow tower (unknown fate)", "op": "tarot_random"},
		],
	},
	{
		"id": "curio_vault", "title": "sunken treasury chest", "bg": "45_treasury_vault.png", "portrait": "kora",
		"desc": "a salt-dock strongbox bound in corroded iron waits beneath dripping stone.",
		"choices": [
			{"id": "pry",   "label": "pry open (+70 gold, -3 hp to lead hero)", "op": "pry_chest"},
			{"id": "relic", "label": "reach inside blindly (unknown outcome)", "op": "blind_chest"},
			{"id": "leave", "label": "leave it sealed (walk away)", "op": "leave_curio"},
		],
	},
]

static func active_duos_for_squad(hero_ids: Array) -> Array:
	var out: Array = []
	for d in DUO_SYNERGIES:
		var pair: Array = d["pair"]
		if hero_ids.has(pair[0]) and hero_ids.has(pair[1]):
			out.append(d)
	return out

static func duos_for_hero(hero_id: String) -> Array:
	var out: Array = []
	for d in DUO_SYNERGIES:
		var pair: Array = d["pair"]
		if pair[0] == hero_id:
			var item: Dictionary = d.duplicate()
			item["partner_id"] = str(pair[1])
			out.append(item)
		elif pair[1] == hero_id:
			var item: Dictionary = d.duplicate()
			item["partner_id"] = str(pair[0])
			out.append(item)
	return out
