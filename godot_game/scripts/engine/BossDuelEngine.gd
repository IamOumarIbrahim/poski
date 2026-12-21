class_name BossDuelEngine
extends RefCounted

## Multi-Round Tactical Boss Showdown Engine for all 7 Act/Alternate Bosses + Sister Isolde.
## Every Boss Showdown runs 3-5 rounds with:
##   - Crimson Break Track (defeat/subdue by force)
##   - Gold Truth / Redemption Track (redeem/ally/shatter curse — accelerated by Act Clocks & Key Relics)
##   - 2 Telegraphed Boss Intents per round that players can counter or absorb with Armor/Ward.

const BOSS_SPECS := {
	"alchemist_boss": {
		"boss_id": "alchemist_boss",
		"boss_name": "Doctor Voss, The Lightning Surgeon",
		"act": 1,
		"district": "cathedral_quarter",
		"background": "backgrounds/1080p/06_lightning_lab.png",
		"break_max": 7,
		"truth_max": 5,
		"break_skill": "intimidation",
		"truth_skill": "arcana",
		"key_item": "item_arcane_scroll",
		"key_flag": "voss_notes_decoded",
		"opening_text": "Back off, crows! Did EMPRESS CAMILLE send a wanderer with a hatchling to shatter my containment spire? One careless step and my lightning coils fry the marrow out of your bones!",
		"keywords": ["EMPRESS CAMILLE", "DOCTOR VOSS", "HOLLOWING"],
		"break_text": "Drop the syringe and cut her primary lightning conduit by force",
		"truth_text": "Prove her green serum is a Hollowing stabilizer and show Morgana's eyes",
		"intents": [
			{"id": "v_surge", "title": "Voltaic Surge", "desc": "Counter with Arcana (5+) or suffer -6 HP", "skill": "arcana", "threshold": 5, "hp_dmg": 6, "res_dmg": 0, "morgana": 0},
			{"id": "v_drain", "title": "Neural Shock", "desc": "Counter with Insight (4+) or suffer -5 Resolve", "skill": "insight", "threshold": 4, "hp_dmg": 0, "res_dmg": 5, "morgana": 0},
			{"id": "v_coil",  "title": "Spire Overload", "desc": "Counter with Sleight of Hand (5+) or suffer -5 HP & -3 Res", "skill": "sleight_of_hand", "threshold": 5, "hp_dmg": 5, "res_dmg": 3, "morgana": 0},
			{"id": "v_mist",  "title": "Broken Ward Vent", "desc": "Counter with Persuasion (4+) or Morgana Clock +1", "skill": "persuasion", "threshold": 4, "hp_dmg": 0, "res_dmg": 3, "morgana": 1},
		],
		"round_barks": [
			"My coils hold back ten thousand Hollowed whispers! You think your little lantern is enough?!",
			"Wait... you actually know the neural-stabilizer cipher?! Hold still while I check your friend's pupils!",
			"Enough! The spire pressure is redlining—break my ward or prove you stand with the living!",
		],
	},
	"emerald_sorceress": {
		"boss_id": "emerald_sorceress",
		"boss_name": "Empress Python, Usurper of Emerald Fire",
		"act": 2,
		"district": "arcane_academy",
		"background": "backgrounds/1080p/38_emerald_sanctum.png",
		"break_max": 8,
		"truth_max": 6,
		"break_skill": "arcana",
		"truth_skill": "persuasion",
		"key_item": "item_clockwork_gear",
		"key_flag": "academy_archives_open",
		"opening_text": "Fletch sent his newest errand-runner into my sanctum? Master Tori's cowardice let the Lake rot this valley! Kneel to emerald fire, or watch your clockwork wards melt to slag!",
		"keywords": ["ARCANE ACADEMY", "EMPRESS CAMILLE"],
		"break_text": "Disrupt her emerald brazier and shatter the usurper's ward",
		"truth_text": "Invoke Master Tori's shared study days and force an Academy ceasefire",
		"intents": [
			{"id": "p_flame", "title": "Emerald Conflagration", "desc": "Counter with Stealth (5+) or suffer -7 HP", "skill": "stealth", "threshold": 5, "hp_dmg": 7, "res_dmg": 0, "morgana": 0},
			{"id": "p_taunt", "title": "Usurper's Temptation", "desc": "Counter with Insight (5+) or suffer -6 Resolve", "skill": "insight", "threshold": 5, "hp_dmg": 0, "res_dmg": 6, "morgana": 0},
			{"id": "p_hex",   "title": "Venomous Sigil", "desc": "Counter with Arcana (5+) or suffer -4 HP & -4 Res", "skill": "arcana", "threshold": 5, "hp_dmg": 4, "res_dmg": 4, "morgana": 0},
			{"id": "p_ash",   "title": "Stolen Memory Flame", "desc": "Counter with Investigation (4+) or Morgana Clock +1", "skill": "investigation", "threshold": 4, "hp_dmg": 0, "res_dmg": 4, "morgana": 1},
		],
		"round_barks": [
			"Fletch hides behind brass gears while Camille drowns the city—who is the real monster?!",
			"Don't speak Master Tori's name to me! He chose Fletch's toys over saving the valley!",
			"Your dragon's flame burns bright... show me if you have the spine to claim a crown!",
		],
	},
	"gnome_tinkerer": {
		"boss_id": "gnome_tinkerer",
		"boss_name": "Doctor Fletch, Clockwork Prodigy",
		"act": 2,
		"district": "arcane_academy",
		"background": "backgrounds/1080p/39_tinkerers_loft.png",
		"break_max": 8,
		"truth_max": 6,
		"break_skill": "sleight_of_hand",
		"truth_skill": "investigation",
		"key_item": "item_emerald_shard",
		"key_flag": "academy_archives_open",
		"opening_text": "You took Python's emerald poison?! Have you lost every functioning neuron?! My aether-turrets are primed—leave the loft or get recalibrated!",
		"keywords": ["ARCANE ACADEMY"],
		"break_text": "Jam his brass aether-coils and force the clockwork turrets down",
		"truth_text": "Show how Python's flame & his ward can link to seal the Lake",
		"intents": [
			{"id": "f_turret", "title": "Aether Crossfire", "desc": "Counter with Stealth (5+) or suffer -6 HP", "skill": "stealth", "threshold": 5, "hp_dmg": 6, "res_dmg": 0, "morgana": 0},
			{"id": "f_pulse",  "title": "Resonance Feedback", "desc": "Counter with Arcana (5+) or suffer -6 Resolve", "skill": "arcana", "threshold": 5, "hp_dmg": 0, "res_dmg": 6, "morgana": 0},
			{"id": "f_gear",   "title": "Clockwork Snare", "desc": "Counter with Sleight of Hand (5+) or suffer -5 HP & -3 Res", "skill": "sleight_of_hand", "threshold": 5, "hp_dmg": 5, "res_dmg": 3, "morgana": 0},
			{"id": "f_vent",   "title": "Purge Siren", "desc": "Counter with Persuasion (4+) or Morgana Clock +1", "skill": "persuasion", "threshold": 4, "hp_dmg": 0, "res_dmg": 3, "morgana": 1},
		],
		"round_barks": [
			"My calculations were flawless! It was Python who scorched the western astrolabe!",
			"Wait... those dual-phase harmonic margins actually balance?! Stop distracting me!",
			"All gears to maximum torque! Let's see how long emerald fire lasts against pure math!",
		],
	},
	"jinn": {
		"boss_id": "jinn",
		"boss_name": "Jinn, the Oathbreaker",
		"act": 3,
		"district": "dead_cornfield",
		"background": "backgrounds/1080p/29_crow_rookery.png",
		"break_max": 9,
		"truth_max": 6,
		"break_skill": "intimidation",
		"truth_skill": "insight",
		"key_item": "item_straw_charm",
		"key_flag": "fiddlestik_bond_complete",
		"opening_text": "Did the stitched puppet send you to weep over old straw?! EMPRESS CAMILLE gave me the sky! What did loyalty ever give us in that dead field but black frost and rot?!",
		"keywords": ["JINN", "EMPRESS CAMILLE"],
		"break_text": "Meet Jinn's crow-talons head-on with Ember-Kin fire",
		"truth_text": "Hold up the Straw Charm and force him to look at his torn green coat",
		"intents": [
			{"id": "j_tempest", "title": "Crow Tempest", "desc": "Counter with Perception (5+) or suffer -7 HP", "skill": "perception", "threshold": 5, "hp_dmg": 7, "res_dmg": 0, "morgana": 0},
			{"id": "j_oath",    "title": "Oathbreaker's Mockery", "desc": "Counter with Insight (5+) or suffer -7 Resolve", "skill": "insight", "threshold": 5, "hp_dmg": 0, "res_dmg": 7, "morgana": 0},
			{"id": "j_dive",    "title": "Black-Wing Dive", "desc": "Counter with Survival (5+) or suffer -6 HP & -3 Res", "skill": "survival", "threshold": 5, "hp_dmg": 6, "res_dmg": 3, "morgana": 0},
			{"id": "j_forget",  "title": "Feather of Forgetting", "desc": "Counter with Persuasion (5+) or Morgana Clock +1", "skill": "persuasion", "threshold": 5, "hp_dmg": 0, "res_dmg": 4, "morgana": 1},
		],
		"round_barks": [
			"Look at the sky! Up here nothing rots, nothing starves, and nobody begs!",
			"...No. I tore that green wool off my shoulders years ago. Why is it still knotted at my throat?!",
			"Fly or fall, Ember-Kin! The Black Harvest takes everything in the end!",
		],
	},
	"empress": {
		"boss_id": "empress",
		"boss_name": "Empress Camille, Monarch of Crows",
		"act": 4,
		"district": "lake_of_sorrows",
		"background": "backgrounds/1080p/13_crimson_throne.png",
		"break_max": 11,
		"truth_max": 8,
		"break_skill": "arcana",
		"truth_skill": "persuasion",
		"key_item": "item_crow_feather",
		"key_flag": "lake_seal_mapped",
		"opening_text": "So the last Ember-Kin climbs into my nave. Without the HOLLOWING, grief would have reduced this valley to silent dust centuries ago! Kneel, or watch every name you love drown in black feathers!",
		"keywords": ["EMPRESS CAMILLE", "HOLLOWING", "LAKE OF SORROWS"],
		"break_text": "Channel Ember-Kin fire and your allies' relics to shatter the Crimson Crown",
		"truth_text": "Confront Camille's grief and bind the Lake so living memories endure",
		"intents": [
			{"id": "c_decree", "title": "Hollowing Decree", "desc": "Counter with Arcana (5+) or suffer -8 Resolve", "skill": "arcana", "threshold": 5, "hp_dmg": 0, "res_dmg": 8, "morgana": 0},
			{"id": "c_flock",  "title": "Ten Thousand Wings", "desc": "Counter with Intimidation (5+) or suffer -8 HP", "skill": "intimidation", "threshold": 5, "hp_dmg": 8, "res_dmg": 0, "morgana": 0},
			{"id": "c_eclipse","title": "Blood Eclipse Tide", "desc": "Counter with Persuasion (5+) or Morgana Clock +1 & -5 Res", "skill": "persuasion", "threshold": 5, "hp_dmg": 0, "res_dmg": 5, "morgana": 1},
			{"id": "c_lance",  "title": "Obsidian Lance", "desc": "Counter with Stealth (5+) or suffer -6 HP & -4 Res", "skill": "stealth", "threshold": 5, "hp_dmg": 6, "res_dmg": 4, "morgana": 0},
		],
		"round_barks": [
			"Every mortal swears they can bear sorrow—until midnight strips the first loved face away!",
			"Your allies bleed for a single warm spark... how stubbornly, terribly bright!",
			"The Blood Eclipse reaches its zenith! Break my throne or bind my oath—decide Ashenspire's dawn!",
		],
	},
	"eye_tyrant": {
		"boss_id": "eye_tyrant",
		"boss_name": "Vorgath, The Abyssal Gaze",
		"act": 4,
		"district": "lake_of_sorrows",
		"background": "backgrounds/1080p/48_eclipse_citadel.png",
		"break_max": 12,
		"truth_max": 8,
		"break_skill": "intimidation",
		"truth_skill": "insight",
		"key_item": "item_lantern",
		"key_flag": "lake_seal_mapped",
		"opening_text": "LITTLE EMBER. SIXTEEN NIGHTS OF DEFIANCE, ETCHED IN MY VAULT OF STOLEN NAMES. THE LAKE WAS NEVER CAMILLE'S—IT IS MY MOUTH. SURRENDER YOUR MEMORIES, OR SHATTER ALL ELEVEN EYES!",
		"keywords": ["LAKE OF SORROWS", "HOLLOWING"],
		"break_text": "Blind the sunken monolith with concentrated Ember-Kin fire",
		"truth_text": "Speak the stolen names aloud and tear open the Vault of Memories",
		"intents": [
			{"id": "vo_gaze",  "title": "Eleven-Fold Gaze", "desc": "Counter with Insight (5+) or suffer -8 Resolve", "skill": "insight", "threshold": 5, "hp_dmg": 0, "res_dmg": 8, "morgana": 0},
			{"id": "vo_crush", "title": "Abyssal Undertow", "desc": "Counter with Survival (5+) or suffer -8 HP", "skill": "survival", "threshold": 5, "hp_dmg": 8, "res_dmg": 0, "morgana": 0},
			{"id": "vo_erase", "title": "Unnaming Whisper", "desc": "Counter with Arcana (5+) or Morgana Clock +1 & -5 Res", "skill": "arcana", "threshold": 5, "hp_dmg": 0, "res_dmg": 5, "morgana": 1},
			{"id": "vo_ray",   "title": "Cyan Disintegration", "desc": "Counter with Stealth (5+) or suffer -7 HP & -4 Res", "skill": "stealth", "threshold": 5, "hp_dmg": 7, "res_dmg": 4, "morgana": 0},
		],
		"round_barks": [
			"EVEN YOUR OWN NAME TREMBLES ON THE WATER'S EDGE, WANDERER!",
			"YOU DARE SPEAK THE FORGOTTEN NAMES BACK AT THE ABYSS?!",
			"ONE LAST TIDE BEFORE DAWN—BREAK MY VAULT OR BECOME SILENCE!",
		],
	},
	"spore_empress": {
		"boss_id": "spore_empress",
		"boss_name": "Empress Vaelora, The Spore-Mother",
		"act": 4,
		"district": "lake_of_sorrows",
		"background": "backgrounds/1080p/42_will_o_wisp_swamp.png",
		"break_max": 11,
		"truth_max": 8,
		"break_skill": "survival",
		"truth_skill": "arcana",
		"key_item": "item_emerald_shard",
		"key_flag": "lake_seal_mapped",
		"opening_text": "While crowns fought above the mist, my roots drank the Lake's grief clean. Why let Ashenspire wake in pain when my emerald garden can preserve every soul forever?",
		"keywords": ["LAKE OF SORROWS", "HOLLOWING"],
		"break_text": "Sear the mycelial heart with dragonfire before it swallows the city",
		"truth_text": "Harmonize Vaelora's roots to filter the Lake without enslaving the living",
		"intents": [
			{"id": "va_spore", "title": "Mycelial Haze", "desc": "Counter with Survival (5+) or suffer -7 Resolve", "skill": "survival", "threshold": 5, "hp_dmg": 0, "res_dmg": 7, "morgana": 0},
			{"id": "va_root",  "title": "Crushing Tendrils", "desc": "Counter with Intimidation (5+) or suffer -8 HP", "skill": "intimidation", "threshold": 5, "hp_dmg": 8, "res_dmg": 0, "morgana": 0},
			{"id": "va_bloom", "title": "Lullaby of Decay", "desc": "Counter with Insight (5+) or Morgana Clock +1 & -4 Res", "skill": "insight", "threshold": 5, "hp_dmg": 0, "res_dmg": 4, "morgana": 1},
			{"id": "va_acid",  "title": "Emerald Sap Burst", "desc": "Counter with Sleight of Hand (5+) or suffer -6 HP & -4 Res", "skill": "sleight_of_hand", "threshold": 5, "hp_dmg": 6, "res_dmg": 4, "morgana": 0},
		],
		"round_barks": [
			"Rest your lantern, wanderer. In the quiet soil, nobody forgets who they loved.",
			"Your little ember scorches my blooms—yet the roots remember even fire.",
			"Show me whether this valley deserves a harsh dawn or a gentle garden!",
		],
	},
	"pale_inquisitor": {
		"boss_id": "pale_inquisitor",
		"boss_name": "Sister Isolde, The Pale Confessor",
		"act": 2,
		"district": "cathedral_quarter",
		"background": "backgrounds/1080p/23_cathedral_altar.png",
		"break_max": 6,
		"truth_max": 4,
		"break_skill": "intimidation",
		"truth_skill": "persuasion",
		"key_item": "item_signet_ring",
		"key_flag": "",
		"opening_text": "Halt, bearer of unlicensed flame! The Belltower Inquisition smells Hollowing ash on your boots. Lay down your relics and confess—or endure the silver purge!",
		"keywords": ["HOLLOWING", "ARCANE ACADEMY"],
		"break_text": "Shatter Isolde's silver censer and break the Inquisition lockdown",
		"truth_text": "Present proof of the Lake's true culprits and turn the Inquisition aside",
		"intents": [
			{"id": "is_purge", "title": "Silver Censer Sweep", "desc": "Counter with Stealth (4+) or suffer -5 HP", "skill": "stealth", "threshold": 4, "hp_dmg": 5, "res_dmg": 0, "morgana": 0},
			{"id": "is_conf",  "title": "Rite of Confession", "desc": "Counter with Persuasion (4+) or suffer -5 Resolve", "skill": "persuasion", "threshold": 4, "hp_dmg": 0, "res_dmg": 5, "morgana": 0},
		],
		"round_barks": [
			"Mercy without discipline invites the Hollowing through every gate!",
			"Your oath rings cleaner than expected... prove it with steel or truth!",
		],
	},
}


static func start_boss_duel(boss_id: String, state: Dictionary) -> Dictionary:
	var spec: Dictionary = BOSS_SPECS.get(boss_id, BOSS_SPECS["alchemist_boss"])
	var flags: Dictionary = state.get("flags", {})
	var inv: Array = state.get("inventory", [])
	var truth_start: int = 0
	var key_flag: String = str(spec.get("key_flag", ""))
	if not key_flag.is_empty() and bool(flags.get(key_flag, false)):
		truth_start += 2
	var key_item: String = str(spec.get("key_item", ""))
	if not key_item.is_empty() and inv.has(key_item):
		truth_start += 1

	var boss := {
		"boss_id": str(spec["boss_id"]),
		"boss_name": str(spec["boss_name"]),
		"act": int(spec["act"]),
		"round_num": 1,
		"break_progress": 0,
		"break_max": int(spec["break_max"]),
		"truth_progress": mini(int(spec["truth_max"]) - 1, truth_start),
		"truth_max": int(spec["truth_max"]),
		# Keep legacy aliases for HUD compatibility
		"resolve": int(spec["break_max"]),
		"resolve_max": int(spec["break_max"]),
		"intents": [],
		"active": true,
	}
	_populate_round_intents(boss, spec)
	return boss


static func _populate_round_intents(boss: Dictionary, spec: Dictionary) -> void:
	var pool: Array = spec.get("intents", [])
	if pool.is_empty():
		boss["intents"] = []
		return
	var r: int = int(boss.get("round_num", 1))
	var idx_a: int = ((r - 1) * 2) % pool.size()
	var idx_b: int = (idx_a + 1) % pool.size()
	var ia: Dictionary = (pool[idx_a] as Dictionary).duplicate(true)
	ia["countered"] = false
	var ib: Dictionary = (pool[idx_b] as Dictionary).duplicate(true)
	ib["countered"] = false
	boss["intents"] = [ia, ib]
	boss["intent_title"] = "%s  +  %s" % [str(ia["title"]), str(ib["title"])]
	boss["intent_desc"] = "%s  |  %s" % [str(ia["desc"]), str(ib["desc"])]


static func build_boss_node(boss: Dictionary, state: Dictionary, round_summary: String = "") -> Dictionary:
	var boss_id: String = str(boss.get("boss_id", "alchemist_boss"))
	var spec: Dictionary = BOSS_SPECS.get(boss_id, BOSS_SPECS["alchemist_boss"])
	var r: int = int(boss.get("round_num", 1))
	var barks: Array = spec.get("round_barks", [])
	var speech: String = str(spec["opening_text"]) if r == 1 else str(barks[(r - 2) % maxi(1, barks.size())])
	var intents: Array = boss.get("intents", [])

	var slots: Array = []
	for i in range(intents.size()):
		var it: Dictionary = intents[i]
		slots.append({
			"id": "boss_counter_%d" % i,
			"text": "Counter %s (%s %d+)" % [str(it["title"]), str(it["skill"]).replace("_", " "), int(it["threshold"])],
			"skill": str(it["skill"]),
			"slot_kind": "boss_counter",
			"intent_index": i,
			"threshold": int(it["threshold"]),
			"used_tonight": bool(it.get("countered", false)),
			"repeatable": false,
			"badge": "COUNTERED" if bool(it.get("countered", false)) else "INTENT %d+" % int(it["threshold"]),
		})

	slots.append({
		"id": "boss_break_slot",
		"text": str(spec["break_text"]),
		"skill": str(spec["break_skill"]),
		"slot_kind": "boss_break",
		"used_tonight": false,
		"repeatable": true,
		"badge": "BREAK %d/%d" % [int(boss["break_progress"]), int(boss["break_max"])],
	})
	slots.append({
		"id": "boss_truth_slot",
		"text": str(spec["truth_text"]),
		"skill": str(spec["truth_skill"]),
		"slot_kind": "boss_truth",
		"used_tonight": false,
		"repeatable": true,
		"badge": "TRUTH %d/%d" % [int(boss["truth_progress"]), int(boss["truth_max"])],
	})

	# Update legacy resolve alias for bar display
	boss["resolve"] = maxi(0, int(boss["break_max"]) - int(boss["break_progress"]))
	boss["resolve_max"] = int(boss["break_max"])

	var short_boss: String = str(boss["boss_name"]).split(",")[0].strip_edges()
	var nar_text: String = round_summary if not round_summary.is_empty() else ("Round %d: Allocate your Fate Dice to counter %s's intents or push Break / Truth." % [r, short_boss])

	return {
		"id": "boss_showdown_%s_r%d" % [boss_id, r],
		"layer": "boss",
		"act": int(spec["act"]),
		"district": str(spec["district"]),
		"background": str(spec["background"]),
		"music_state": "06_boss_showdown",
		"speaker_id": boss_id,
		"speaker_name": PoskiCatalog.get_character_name(boss_id),
		"expression": "aggression" if int(boss["truth_progress"]) < int(boss["truth_max"]) / 2 else "doubt",
		"narration": nar_text,
		"text": speech,
		"keywords": spec.get("keywords", []),
		"boss_duel": boss.duplicate(true),
		"choices": slots,
		"companion_interjection": _boss_companion_tip(state, boss_id),
	}


static func check_boss_outcome(boss: Dictionary) -> String:
	## Returns "", "redeemed", or "broken"
	if int(boss.get("truth_progress", 0)) >= int(boss.get("truth_max", 5)):
		return "redeemed"
	if int(boss.get("break_progress", 0)) >= int(boss.get("break_max", 7)):
		return "broken"
	return ""


static func resolve_boss_round_end(boss: Dictionary, state: Dictionary) -> Dictionary:
	## Executes all UNCOUNTERED boss intents at end of round (applying temp_ward & temp_armor),
	## then advances to round + 1 and rotates telegraphed intents!
	var player: Dictionary = state.get("player", {})
	var intents: Array = boss.get("intents", [])
	var logs: Array = []
	var hp_hit_total: int = 0
	var res_hit_total: int = 0
	var morgana_hit: int = 0

	for it in intents:
		if bool(it.get("countered", false)):
			logs.append("Negated %s!" % str(it["title"]))
			continue
		if bool(state.get("temp_ward", false)):
			state["temp_ward"] = false
			logs.append("Ward absorbed %s!" % str(it["title"]))
			continue
		var hp_d: int = int(it.get("hp_dmg", 0))
		var res_d: int = int(it.get("res_dmg", 0))
		var m_d: int = int(it.get("morgana", 0))
		if hp_d > 0:
			var armor: int = int(state.get("temp_armor", 0))
			var blocked: int = mini(armor, hp_d)
			state["temp_armor"] = armor - blocked
			hp_d -= blocked
		hp_hit_total += hp_d
		res_hit_total += res_d
		morgana_hit += m_d
		logs.append("%s hit! (%s)" % [str(it["title"]), _fmt_hit(hp_d, res_d, m_d)])

	if hp_hit_total > 0:
		player["hp"] = maxi(0, int(player["hp"]) - hp_hit_total)
	if res_hit_total > 0:
		player["resolve"] = maxi(0, int(player["resolve"]) - res_hit_total)
	if morgana_hit > 0:
		var m_msg: String = ClockSystem.tick_morgana(state, morgana_hit)
		if not m_msg.is_empty():
			logs.append(m_msg)

	# Advance round & rotate intents
	boss["round_num"] = int(boss.get("round_num", 1)) + 1
	var spec: Dictionary = BOSS_SPECS.get(str(boss["boss_id"]), BOSS_SPECS["alchemist_boss"])
	_populate_round_intents(boss, spec)

	return {
		"hp_taken": hp_hit_total,
		"resolve_taken": res_hit_total,
		"morgana_ticks": morgana_hit,
		"summary": " | ".join(logs) if not logs.is_empty() else "Clean round!",
	}


static func _fmt_hit(hp: int, res: int, morg: int) -> String:
	var p: PackedStringArray = []
	if hp > 0:
		p.append("-%d hp" % hp)
	if res > 0:
		p.append("-%d res" % res)
	if morg > 0:
		p.append("+%d morgana" % morg)
	return ", ".join(p) if not p.is_empty() else "blocked"


static func _boss_companion_tip(state: Dictionary, boss_id: String) -> Dictionary:
	var party: Array = state.get("active_party", state.get("party", []))
	for cid_raw in party:
		var cid: String = str(cid_raw)
		if cid == boss_id or not PoskiCatalog.CHARACTERS.has(cid):
			continue
		var cname: String = PoskiCatalog.get_character_name(cid)
		var tip: String = ""
		match cid:
			"feathered_armor":
				tip = "Watch their twin intents—counter the lethal strike first, then push the truth."
			"alchemist_boss":
				tip = "Use my Voltaic Nudge when a 4 needs to become a clean 6 breakthrough."
			"gnome_tinkerer":
				tip = "Rolled a 1? Hand it to my Clockwork Invert and watch it snap straight to a 6!"
			"fiddlestik":
				tip = "Feed me a 1 or 2—my Straw Ward will swallow their next blow whole."
			"kora":
				tip = "Split a 6 into two 3s when you need extra actions to cover both intents."
			_:
				tip = "Hold steady—every countered intent buys us another round to break them."
		return {"character_id": cid, "name": cname, "line": tip, "speaker": cname, "text": tip}
	return {}
