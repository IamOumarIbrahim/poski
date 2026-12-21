class_name TestCombatEngine
extends RefCounted

## 1-to-1 V-Model test module for CombatEngine.gd

static func run() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var heroes_cat := RogueliteCatalog.get_heroes()
	var run_st := {
		"act": 1, "ascension": 0, "daily_modifier": {},
		"relics": ["relic_voss_coil", "relic_ember_lantern"],
		"squad": [
			{"id": "mc_default", "name": "Kaelia", "role": "striker", "hp": 22, "hp_max": 22, "tier": 1, "faces": heroes_cat["mc_default"]["faces"].duplicate(true)},
			{"id": "feathered_armor", "name": "Morgana", "role": "warden", "hp": 24, "hp_max": 24, "tier": 1, "faces": heroes_cat["feathered_armor"]["faces"].duplicate(true)},
			{"id": "alchemist_boss", "name": "Doctor Voss", "role": "arcanist", "hp": 21, "hp_max": 21, "tier": 1, "faces": heroes_cat["alchemist_boss"]["faces"].duplicate(true)},
		],
	}

	var c := CombatEngine.start_combat(run_st, ["en_synod_acolyte", "en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	if (c["heroes"] as Array).size() != 3 or (c["enemies"] as Array).size() != 2:
		return "Expected 3 heroes and 2 enemies"
	if (c["active_duos"] as Array).size() != 1:
		return "Expected Kaelia + Morgana Ember & Crow Duo active"
	# Relic Ember-Kin Lantern grants +3 starting shield
	if int(c["heroes"][0]["shield"]) < 3:
		return "Ember-Kin Lantern failed to grant +3 starting shield"

	# Force a Strike 5 on Hero 0, test Allocate -> Undo -> Re-Allocate -> Reroll clears Undo!
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "ember 5", "enemy")
	c["heroes"][0]["used"] = false
	var hp_before: int = int(c["enemies"][0]["hp"])
	var a1 := CombatEngine.allocate_die(c, 0, "enemy", 0)
	if not bool(a1["ok"]) or int(c["enemies"][0]["hp"]) >= hp_before:
		return "Allocating strike die did not damage enemy"
	if (c["undo_stack"] as Array).is_empty():
		return "Allocate die did not push to undo_stack"

	# Undo restores enemy HP and marks die unused!
	var u1 := CombatEngine.undo_last_action(c)
	if not bool(u1["ok"]) or int(c["enemies"][0]["hp"]) != hp_before or bool(c["heroes"][0]["used"]):
		return "Undo failed to restore enemy HP and unspend hero die"

	# Lock Hero 0, reroll Hero 1 & 2, verify Hero 0 stays locked and undo_stack cleared
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	CombatEngine.toggle_lock(c, 1)
	var face1_locked: Dictionary = (c["heroes"][1]["rolled_face"] as Dictionary).duplicate(true)
	c["rerolls_left"] = 2
	var rr := CombatEngine.reroll_dice(c, rng)
	if not bool(rr["ok"]):
		return "Reroll failed: %s" % str(rr)
	if not (c["undo_stack"] as Array).is_empty():
		return "Anti-scum violation: reroll did not clear undo_stack!"
	if str(c["heroes"][1]["rolled_face"]["label"]) != str(face1_locked["label"]):
		return "Locked die changed during reroll!"

	# Verify Lethal Preview accurately flags fatal incoming damage
	c["heroes"][0]["hp"] = 3
	c["heroes"][0]["shield"] = 0
	c["enemies"][0]["alive"] = true
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 9, "target_hero_idx": 0}
	var prev := CombatEngine.compute_incoming_preview(c)
	if not bool(prev[0]["lethal"]):
		return "Lethal preview did not flag fatal incoming attack!"

	# End turn advances to turn 2 safely
	c["heroes"][0]["hp"] = 22
	var et := CombatEngine.end_player_turn(c, rng)
	if not bool(et["ok"]) or int(c["turn"]) != 2:
		return "end_player_turn did not advance cleanly to turn 2"

	# --- REGRESSION TESTS (Adversarial Bug Hunt) ---
	# 1. Cantrip must consume the hero's die (used=true) so it cannot be double-cast!
	var cantrip_face := RogueliteCatalog.face("reroll", 1, "quick luck +1", "self", "cantrip")
	c["heroes"][0]["faces"] = [cantrip_face, cantrip_face, cantrip_face, cantrip_face, cantrip_face, cantrip_face]
	c["heroes"][0]["used"] = false
	c["heroes"][0]["locked"] = false
	c["rerolls_left"] = 1
	CombatEngine.reroll_dice(c, rng)
	if not bool(c["heroes"][0]["used"]):
		return "Regression: Cantrip auto-triggered without setting used=true (double-cast exploit!)"
	var dbl_cast := CombatEngine.allocate_die(c, 0, "self", 0)
	if bool(dbl_cast["ok"]):
		return "Regression: Cantrip die was allowed to be manually cast a second time!"

	# 2. copy_die must reject self-copy & blank-copy WITHOUT consuming the die!
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("copy_die", 1, "mimic die", "ally")
	c["heroes"][0]["used"] = false
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("blank", 0, "blank", "none")
	var self_cp := CombatEngine.allocate_die(c, 0, "ally", 0)
	if bool(self_cp["ok"]) or bool(c["heroes"][0]["used"]):
		return "Regression: copy_die allowed self-copy or wasted die on self-copy!"
	var blank_cp := CombatEngine.allocate_die(c, 0, "ally", 1)
	if bool(blank_cp["ok"]) or bool(c["heroes"][0]["used"]):
		return "Regression: copy_die allowed copying a blank face or wasted die!"

	# 3. Ascension 12 Act II+ Boss ember_ward must block 1 debuff (poison/shock) and decrement!
	var asc12_run := run_st.duplicate(true)
	asc12_run["act"] = 2
	asc12_run["ascension"] = 12
	var cb := CombatEngine.start_combat(asc12_run, ["boss_python"], "boss", "14_obsidian_throne.png", rng)
	if int(cb["enemies"][0]["statuses"].get("ember_ward", 0)) != 1:
		return "Regression: Asc 12 boss did not start with ember_ward=1"
	cb["heroes"][0]["rolled_face"] = RogueliteCatalog.face("poison", 3, "venom 3", "enemy")
	cb["heroes"][0]["used"] = false
	CombatEngine.allocate_die(cb, 0, "enemy", 0)
	if int(cb["enemies"][0]["statuses"].get("ember_ward", 0)) != 0 or int(cb["enemies"][0]["statuses"].get("poison", 0)) != 0:
		return "Regression: Asc 12 boss ember_ward did not block first poison debuff!"
	cb["heroes"][1]["rolled_face"] = RogueliteCatalog.face("poison", 3, "venom 3", "enemy")
	cb["heroes"][1]["used"] = false
	CombatEngine.allocate_die(cb, 1, "enemy", 0)
	if int(cb["enemies"][0]["statuses"].get("poison", 0)) != 3:
		return "Regression: Poison did not land on boss after ember_ward was consumed!"

	# 4. compute_incoming_preview must mirror _hit_hero fallback when target hero is dead!
	c["heroes"][0]["alive"] = false
	c["heroes"][0]["hp"] = 0
	c["heroes"][1]["alive"] = true
	c["heroes"][1]["hp"] = 5
	c["heroes"][1]["shield"] = 0
	c["enemies"][0]["alive"] = true
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 7, "target_hero_idx": 0}
	for ei in range(1, (c["enemies"] as Array).size()):
		c["enemies"][ei]["alive"] = false
	var prev_fb := CombatEngine.compute_incoming_preview(c)
	if int(prev_fb[1]["after_shield"]) != 7 or not bool(prev_fb[1]["lethal"]):
		return "Regression: compute_incoming_preview did not fall back to first living hero when target dead!"

	# 5. Alchemical Fog enemy poison intent must honestly match actual applied poison!
	var fog_run := run_st.duplicate(true)
	fog_run["daily_modifier"] = {"id": "mod_alchemical_fog", "name": "Alchemical Fog"}
	var cf := CombatEngine.start_combat(fog_run, ["en_plague_brewer"], "skirmish", "01_cathedral_street.png", rng)
	cf["enemies"][0]["intent"] = {"kind": "poison", "value": 3, "target_hero_idx": 0}
	cf["heroes"][0]["statuses"]["ember_ward"] = 0
	cf["heroes"][0]["statuses"]["poison"] = 0
	# Ensure _roll_enemy_intents bakes +1 into intent value and end_player_turn does not add a hidden extra +1
	CombatEngine.end_player_turn(cf, rng)
	# Poison applied was 3 (not 4), then decayed by 1 on end of turn -> 2 remaining!
	if int(cf["heroes"][0]["statuses"].get("poison", 0)) != 2:
		return "Regression: Alchemical Fog added hidden un-telegraphed extra poison on end_player_turn! Got %d" % int(cf["heroes"][0]["statuses"].get("poison", 0))

	return ""
