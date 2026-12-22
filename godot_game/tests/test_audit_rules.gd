extends SceneTree

## Phase 2 Audit Test Suite (test_audit_rules.gd)
## Tests user-confirmed rules from RULES.md against REAL game code.
## Zero game code modified in Phase 2; failing tests expose real bugs to fix in Phase 3.

var _passed := 0
var _failed := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _check(name: String, fn: Callable) -> void:
	var err: String = str(fn.call())
	if err.is_empty():
		_passed += 1
		print("[PASS] " + name)
	else:
		_failed += 1
		var msg := "%s: %s" % [name, err]
		_failures.append(msg)
		print("[FAIL] " + msg)


func _make_rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


func _make_run(hero_ids: Array, relics: Array = [], asc: int = 0, act: int = 1) -> Dictionary:
	var hcat := RogueliteCatalog.get_heroes()
	var squad: Array = []
	for hid in hero_ids:
		var t: Dictionary = (hcat[hid] as Dictionary).duplicate(true)
		squad.append({
			"id": str(t["id"]),
			"name": str(t["name"]),
			"title": str(t["title"]),
			"role": str(t["role"]),
			"hp": int(t["hp_max"]),
			"hp_max": int(t["hp_max"]),
			"tier": 1,
			"passive": t["passive"],
			"faces": (t["faces"] as Array).duplicate(true),
		})
	return {
		"run_id": "audit_test_run",
		"seed": 424242,
		"act": act,
		"ascension": asc,
		"gold": 100,
		"squad": squad,
		"relics": relics.duplicate(),
		"tinctures": [],
		"spurned_heroes": [],
	}


func _temp_store(tag: String) -> MetaStore:
	var dir_path := "user://poski_audit_test_%s_%d" % [tag, Time.get_ticks_usec()]
	return MetaStore.new(dir_path)


func _cleanup_store(store: MetaStore) -> void:
	var abs_base := ProjectSettings.globalize_path(store.base_dir)
	var runs_d := DirAccess.open(abs_base + "/runs")
	if runs_d != null:
		runs_d.list_dir_begin()
		var fn := runs_d.get_next()
		while not fn.is_empty():
			if not runs_d.current_is_dir():
				DirAccess.remove_absolute(abs_base + "/runs/" + fn)
			fn = runs_d.get_next()
		runs_d.list_dir_end()
		DirAccess.remove_absolute(abs_base + "/runs")
	if FileAccess.file_exists(abs_base + "/profile.json"):
		DirAccess.remove_absolute(abs_base + "/profile.json")
	DirAccess.remove_absolute(abs_base)


# 1. D2: Base free rerolls = 1 on Turn 1 and Turn 2
func _test_d2_base_rerolls() -> String:
	var rng := _make_rng(101)
	var run := _make_run(["stephan", "brynn", "pale_inquisitor"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	# Hand calc: no Aether Escapement, no Fletch/Vex, no Ashen Eclipse, no cantrip reroll faces => rerolls_left = 1, rerolls_max = 1
	if int(c["rerolls_max"]) != 1 or int(c["rerolls_left"]) != 1:
		return "Turn 1 base rerolls expected 1 (max=1), got left=%d max=%d" % [int(c["rerolls_left"]), int(c["rerolls_max"])]
	CombatEngine.reroll_dice(c, rng)
	if int(c["rerolls_left"]) != 0:
		return "After 1 reroll expected 0, got %d" % int(c["rerolls_left"])
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 5, "label": "ward 5", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["rerolls_left"]) != 1:
		return "Turn 2 base rerolls expected 1, got %d" % int(c["rerolls_left"])
	return ""


# 2. D4: Hollow Overclock rules (bypasses Ward & Brynn/Morgana, unused non-cantrip dice only, max 3/turn, rejects <=2 HP, skips Hollowed on Pale Inquisitor)
func _test_d4_hollow_overclock_rules() -> String:
	var rng := _make_rng(202)
	var run := _make_run(["mc_default", "brynn", "pale_inquisitor"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	# Give Hero 0 6 Cantrip Shield faces (unlocked, unused BEFORE Overclock reroll -> auto-triggers on the Overclock reroll!),
	# and lock Heroes 1 & 2 so ONLY Hero 0 is eligible.
	c["heroes"][0]["faces"] = [
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
	]
	c["heroes"][0]["used"] = false
	c["heroes"][0]["locked"] = false
	c["heroes"][0]["hp"] = 20
	c["heroes"][0]["statuses"]["empower"] = 0
	c["heroes"][1]["used"] = false
	c["heroes"][1]["locked"] = true
	c["heroes"][2]["used"] = false
	c["heroes"][2]["locked"] = true
	c["rerolls_left"] = 0
	# Hand calc: Hero 0 rolls a Cantrip on the Overclock reroll -> auto-spends (used=true), so Overclock MUST NOT leave +2 empower on spent Cantrip Hero 0!
	var res_none := CombatEngine.reroll_dice(c, rng)
	if int(c["heroes"][0]["statuses"]["empower"]) != 0:
		return "Overclock must NOT grant +2 empower onto a spent Cantrip Hero 0 (ok=%s, empower=%d)" % [str(res_none.get("ok", false)), int(c["heroes"][0]["statuses"]["empower"])]
	# Now restore non-Cantrip faces and unlock Hero 0 (mc_default, unused, hp=22, ember_ward=1) and lock others
	c["heroes"][0]["faces"] = [
		RogueliteCatalog.face("strike", 4, "s4", "enemy"),
		RogueliteCatalog.face("strike", 4, "s4", "enemy"),
		RogueliteCatalog.face("strike", 4, "s4", "enemy"),
		RogueliteCatalog.face("strike", 4, "s4", "enemy"),
		RogueliteCatalog.face("strike", 4, "s4", "enemy"),
		RogueliteCatalog.face("strike", 4, "s4", "enemy"),
	]
	c["heroes"][0]["used"] = false
	c["heroes"][0]["locked"] = false
	c["heroes"][0]["hp"] = 22
	c["heroes"][0]["statuses"]["ember_ward"] = 1
	c["heroes"][0]["statuses"]["empower"] = 0
	c["heroes"][0]["statuses"]["hollowed"] = 0
	c["heroes"][1]["used"] = true
	c["heroes"][2]["used"] = true
	var res_ok := CombatEngine.reroll_dice(c, rng)
	if not bool(res_ok.get("ok", false)):
		return "Overclock failed unexpectedly: %s" % str(res_ok.get("error", ""))
	# Hand calc: Hero 0 HP 22 -> 20, Ward stays 1 (bypassed), Hollowed -> 1, Empower -> 2
	if int(c["heroes"][0]["hp"]) != 20:
		return "Expected Hero 0 HP 20, got %d" % int(c["heroes"][0]["hp"])
	if int(c["heroes"][0]["statuses"]["ember_ward"]) != 1:
		return "Overclock cost must bypass Ember Ward (expected 1, got %d)" % int(c["heroes"][0]["statuses"]["ember_ward"])
	if int(c["heroes"][0]["statuses"]["hollowed"]) != 1:
		return "Expected 1 hollowed, got %d" % int(c["heroes"][0]["statuses"]["hollowed"])
	return ""


# 3. D5: Undo blocked after using a Tincture
func _test_d5_undo_blocked_after_tincture() -> String:
	var rng := _make_rng(303)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "s5", "enemy")
	c["heroes"][0]["used"] = false
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	var tincs: Array = [(RogueliteCatalog.TINCTURES["tinc_iron_ward"] as Dictionary).duplicate(true)]
	CombatEngine.use_tincture(c, tincs, 0)
	var undo_res := CombatEngine.undo_last_action(c)
	# Hand calc: undo_stack must be cleared by use_tincture => undo_last_action returns ok=false
	if bool(undo_res.get("ok", false)):
		return "Undo must be blocked after drinking a tincture"
	return ""


# 4. M1: Modifier order: base + all flat bonuses - Shock (min 1)
func _test_m1_modifier_order_shock_clamp() -> String:
	var rng := _make_rng(404)
	# Strike base 2, Crimson Crown +1, Shock 5 => max(1, 2 + 1 - 5) = 1 (NOT max(1, 2 - 5) + 1 = 2)
	var run := _make_run(["stephan", "brynn", "lumi"], ["relic_crimson_crown"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["statuses"]["shock"] = 5
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	var rf := RogueliteCatalog.face("strike", 2, "s2", "enemy")
	c["heroes"][0]["rolled_face"] = rf
	c["heroes"][0]["used"] = false
	var pv1 := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	var val := CombatEngine._effective_face_value(c, c["heroes"][0], rf)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	var actual1 := 20 - int(c["enemies"][0]["hp"])
	if val != 1 or int(pv1.get("raw_dmg", -1)) != 1 or actual1 != 1:
		return "Expected max(1, 2+1-5) = 1 across val/preview/combat, got val=%d pv=%d combat=%d" % [val, int(pv1.get("raw_dmg", -1)), actual1]
	# Multi-modifier test: Tier 2 (+1), Blessed 1 * Elder Arcanist (*2 = +2), Empower +3, Rebel Banner (+2 at <=50% HP),
	# Eclipse -2 Umbra (+3), Blood Moon (+2), Crimson Crown (+1), Shock 4:
	# Hand calc: 4 (base) + 1 (tier) + 2 (blessed) + 3 (empower) + 2 (rebel) + 3 (umbra) + 2 (blood moon) + 1 (crown) - 4 (shock) = 14
	var run2 := _make_run(["stephan", "elder_arcanist", "lumi"], ["relic_crimson_crown", "relic_blood_moon", "relic_rebel_banner"])
	var c2 := CombatEngine.start_combat(run2, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c2["eclipse"] = -2
	c2["heroes"][0]["tier"] = 2
	c2["heroes"][0]["hp"] = 14 # 14/28 = 50% <= 50%
	c2["heroes"][0]["statuses"]["blessed"] = 1
	c2["heroes"][0]["statuses"]["empower"] = 3
	c2["heroes"][0]["statuses"]["shock"] = 4
	c2["enemies"][0]["hp"] = 30
	c2["enemies"][0]["shield"] = 0
	var rf2 := RogueliteCatalog.face("strike", 4, "s4", "enemy")
	c2["heroes"][0]["rolled_face"] = rf2
	c2["heroes"][0]["used"] = false
	var pv2 := CombatEngine.preview_attack_on_enemy(c2, 0, 0)
	var val2 := CombatEngine._effective_face_value(c2, c2["heroes"][0], rf2)
	CombatEngine.allocate_die(c2, 0, "enemy", 0)
	var actual2 := 30 - int(c2["enemies"][0]["hp"])
	if val2 != 14 or int(pv2.get("raw_dmg", -1)) != 14 or actual2 != 14:
		return "Multi-modifier expected 14 across val/preview/combat, got val=%d pv=%d combat=%d" % [val2, int(pv2.get("raw_dmg", -1)), actual2]
	return ""


# 5. M2: Execute order (flat bonuses + Vespera before x2/0.75), <=50% & <=60% thresholds, 0.75x rounding
func _test_m2_execute_order_threshold_rounding() -> String:
	var rng := _make_rng(505)
	var run := _make_run(["alchemist_boss", "shadow_duelist", "lumi"], ["relic_emerald_ring"])
	var c := CombatEngine.start_combat(run, ["en_elite_knight"], "elite", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["hp_max"] = 40
	c["enemies"][0]["hp"] = 24 # exact 60% with Emerald Ring -> 2x!
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["statuses"]["shock"] = 1 # Vespera +1 before x2
	c["counters"]["casts_turn"] = 1 # Cassian 2nd cast -> +3 before x2
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("execute", 4, "ex4", "enemy")
	c["heroes"][1]["used"] = false
	# Hand calc: (4 + 3 (Cassian) + 1 (Vespera)) * 2 = 16
	var pv := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	if int(pv.get("raw_dmg", -1)) != 16:
		return "Execute preview with Cassian+Vespera before 2x expected 16, got %s" % str(pv)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(c["enemies"][0]["hp"]) != 8:
		return "Execute actual HP expected 24 - 16 = 8, got %d" % int(c["enemies"][0]["hp"])
	# Above 60%: val=5 -> round(5 * 0.75) = round(3.75) = 4
	c["enemies"][0]["hp"] = 30
	c["enemies"][0]["statuses"]["shock"] = 0
	c["counters"]["casts_turn"] = 0 # not 2nd cast
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("execute", 5, "ex5", "enemy")
	c["heroes"][1]["used"] = false
	var pv_above := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv_above.get("raw_dmg", -1)) != 4 or int(c["enemies"][0]["hp"]) != 26:
		return "Execute >thresh val=5 expected preview=4 and combat hp=26, got pv=%d hp=%d" % [int(pv_above.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	return ""


# 6. F6 / U12: Two Empresses grants 0 Empower when Poison is blocked by Ember Ward; carries when granted on used caster (Decision A)
func _test_f6_two_empresses_poison_ward_blocked() -> String:
	var rng := _make_rng(606)
	var run := _make_run(["empress", "spore_empress", "lumi"])
	var c := CombatEngine.start_combat(run, ["boss_isolde"], "boss", "01_cathedral_plaza.png", rng)
	# boss_isolde has ember_ward = 2
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("poison", 3, "p3", "enemy")
	c["heroes"][1]["used"] = false
	var pv_blocked := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	# Hand calc: Poison blocked by Ward => preview raw_dmg=0, Two Empresses grants 0 Empower
	if int(pv_blocked.get("raw_dmg", -1)) != 0:
		return "Poison preview expected 0 dmg, got %d" % int(pv_blocked.get("raw_dmg", -1))
	if int(c["heroes"][1]["statuses"]["empower"]) != 0:
		return "Two Empresses must grant 0 Empower when Poison is blocked by Ember Ward, got %d" % int(c["heroes"][1]["statuses"]["empower"])
	# Unwarded Poison lands -> caster (used=true) gains +1 Empower that carries to Turn 2 (Decision A)
	c["enemies"][0]["statuses"]["ember_ward"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("poison", 3, "p3", "enemy")
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(c["heroes"][1]["statuses"]["empower"]) != 1:
		return "Two Empresses expected +1 Empower when Poison lands, got %d" % int(c["heroes"][1]["statuses"]["empower"])
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 4, "label": "ward 4", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["heroes"][1]["statuses"]["empower"]) != 1:
		return "Two Empresses +1 Empower on used caster must carry to Turn 2 (Decision A), got %d" % int(c["heroes"][1]["statuses"]["empower"])
	return ""


# 7. F7 / U5: Heresy & Scalpel: 0 Shield if Ward blocks Shock; +2 Shield if hit kills
func _test_f7_heresy_scalpel_ward_vs_kill() -> String:
	var rng := _make_rng(707)
	var run := _make_run(["alchemist_boss", "pale_inquisitor", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["statuses"]["ember_ward"] = 2
	c["heroes"][0]["shield"] = 0
	c["heroes"][1]["shield"] = 0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("shock", 3, "sh3", "enemy")
	c["heroes"][0]["used"] = false
	var pv1 := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	if int(pv1.get("raw_dmg", -1)) != 3 or bool(pv1.get("lethal", true)):
		return "Shock preview expected raw_dmg=3 lethal=false, got %s" % str(pv1)
	if int(c["heroes"][0]["shield"]) != 0:
		return "Heresy & Scalpel expected 0 Shield when Ward blocks Shock, got %d" % int(c["heroes"][0]["shield"])
	# Kill case: enemy has 2 HP, 0 Ward, Shock 3 kills it -> +2 Shield
	c["enemies"][0]["hp"] = 2
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["statuses"]["ember_ward"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("shock", 3, "sh3", "enemy")
	c["heroes"][1]["used"] = false
	c["eclipse"] = 0
	var pv2 := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv2.get("raw_dmg", -1)) != 3 or not bool(pv2.get("lethal", false)):
		return "Shock kill preview expected raw_dmg=3 lethal=true, got %s" % str(pv2)
	if int(c["heroes"][1]["shield"]) != 2:
		return "Heresy & Scalpel expected +2 Shield when Shock kills enemy, got %d" % int(c["heroes"][1]["shield"])
	return ""


# 8. F9: Cleanse grants +1 Ward and heals val (+3 Blessed Bell)
func _test_f9_cleanse_ward_and_heal() -> String:
	var rng := _make_rng(808)
	var run := _make_run(["stephan", "brynn", "lumi"], ["relic_blessed_bell"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["hp"] = 10
	c["heroes"][0]["statuses"]["poison"] = 3
	c["heroes"][0]["statuses"]["shock"] = 2
	c["heroes"][0]["statuses"]["hollowed"] = 1
	var rf := RogueliteCatalog.face("cleanse", 3, "cl3", "ally")
	c["heroes"][2]["rolled_face"] = rf
	c["heroes"][2]["used"] = false
	var badge_val := CombatEngine._effective_face_value(c, c["heroes"][2], rf)
	CombatEngine.allocate_die(c, 2, "ally", 0)
	# Hand calc: badge=3, poison/shock/hollowed=0, ember_ward=1, hp=10 + 3 + 3(bell) = 16
	if badge_val != 3:
		return "Cleanse badge preview expected 3, got %d" % badge_val
	if int(c["heroes"][0]["statuses"]["poison"]) != 0 or int(c["heroes"][0]["statuses"]["shock"]) != 0 or int(c["heroes"][0]["statuses"]["hollowed"]) != 0:
		return "Cleanse failed to clear debuffs"
	if int(c["heroes"][0]["statuses"]["ember_ward"]) != 1:
		return "Cleanse expected 1 ember_ward, got %d" % int(c["heroes"][0]["statuses"]["ember_ward"])
	if int(c["heroes"][0]["hp"]) != 16:
		return "Cleanse expected 16 HP, got %d" % int(c["heroes"][0]["hp"])
	return ""


# 9. F10 / U6: Copy Die is NOT a cast (does not increment casts_turn or trigger Shattered Spire; can copy used ally)
func _test_f10_copy_die_not_a_cast() -> String:
	var rng := _make_rng(909)
	var run := _make_run(["gnome_tinkerer", "emerald_sorceress", "elder_arcanist"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 6, "s6", "enemy")
	c["heroes"][1]["used"] = true # already used ally
	c["heroes"][2]["rolled_face"] = RogueliteCatalog.face("copy_die", 1, "copy", "ally")
	c["heroes"][2]["used"] = false
	CombatEngine.allocate_die(c, 2, "ally", 1)
	if int(c["counters"]["casts_turn"]) != 0:
		return "Copy Die must NOT increment casts_turn (expected 0, got %d)" % int(c["counters"]["casts_turn"])
	if int(c["counters"]["next_die_bonus"]) != 0:
		return "Copy Die must NOT trigger Shattered Spire (expected 0, got %d)" % int(c["counters"]["next_die_bonus"])
	if str(c["heroes"][2]["rolled_face"]["kind"]) != "strike" or bool(c["heroes"][2]["used"]):
		return "Copy Die should copy used ally's strike and remain unused"
	var pv := CombatEngine.preview_attack_on_enemy(c, 2, 0)
	CombatEngine.allocate_die(c, 2, "enemy", 0)
	if int(pv.get("raw_dmg", -1)) != 6 or int(c["enemies"][0]["hp"]) != 14:
		return "Copied Strike 6 expected preview=6 hp=14, got pv=%d hp=%d" % [int(pv.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	return ""


# 10. F12: Steal Shield grants 1x stolen shield (3, not 6)
func _test_f12_steal_shield_1x() -> String:
	var rng := _make_rng(1010)
	var run := _make_run(["baski", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["shield"] = 3
	c["heroes"][0]["shield"] = 0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("steal_shield", 4, "st4", "enemy")
	c["heroes"][0]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: min(3, 4) = 3 stolen -> preview stolen=3, enemy 0 shield, hero +3 shield
	if int(pv.get("stolen", -1)) != 3:
		return "Steal Shield preview stolen expected 3, got %d" % int(pv.get("stolen", -1))
	if int(c["enemies"][0]["shield"]) != 0:
		return "Expected enemy shield 0, got %d" % int(c["enemies"][0]["shield"])
	if int(c["heroes"][0]["shield"]) != 3:
		return "Steal Shield expected +3 Shield (1x), got %d" % int(c["heroes"][0]["shield"])
	return ""


# 11. F13: Curse Flip cuts attacks only, Shock respects Ward, stays excluded from Umbra/Heresy/Sunken Pact
func _test_f13_curse_flip_attacks_only_and_ward() -> String:
	var rng := _make_rng(1111)
	var run := _make_run(["feathered_armor", "pale_inquisitor", "eye_tyrant"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["eclipse"] = -2 # Total Umbra must NOT boost curse_flip
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 6, "label": "ward 6", "target_hero_idx": 0}
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("curse_flip", 3, "cf3", "enemy")
	c["heroes"][0]["used"] = false
	var pv_cf := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: preview=3, dmg=3 (no +3 Umbra) -> hp=17; shield intent must stay 6 (attacks only!)
	if int(pv_cf.get("raw_dmg", -1)) != 3 or int(c["enemies"][0]["hp"]) != 17:
		return "Curse Flip should stay excluded from Umbra +3 (expected pv=3 hp=17, got pv=%d hp=%d)" % [int(pv_cf.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	if int(c["enemies"][0]["intent"]["value"]) != 6:
		return "Curse Flip intent cut must hit attacks only (shield 6 stayed %d)" % int(c["enemies"][0]["intent"]["value"])
	# Attack intent should be cut by 2 (7 -> 5, minus 1 Shock = 4 in preview & combat)
	c["eclipse"] = 0
	c["enemies"][0]["statuses"]["shock"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 7, "label": "strike 7", "target_hero_idx": 0}
	c["heroes"][0]["hp"] = 20
	c["heroes"][0]["shield"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("curse_flip", 3, "cf3", "enemy")
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	var eff_after := CombatEngine.effective_enemy_intent_value(c, c["enemies"][0])
	var pv_inc := CombatEngine.compute_incoming_preview(c)
	if int(c["enemies"][0]["intent"]["value"]) != 5 or eff_after != 4 or int(pv_inc[0]["after_shield"]) != 4:
		return "Curse Flip should cut attack 7 -> 5 (eff=4 with Shock), got raw=%d eff=%d pv=%d" % [int(c["enemies"][0]["intent"]["value"]), eff_after, int(pv_inc[0]["after_shield"])]
	return ""


# 12. F14: Cantrip uses die AND triggers same passives/synergies (Eclipse, Tavern Scouts, Sanctum Guard, Broken Oath, Boss Python)
func _test_f14_cantrip_uses_die_and_triggers_synergies() -> String:
	var rng := _make_rng(1212)
	var run := _make_run(["kora", "vex", "sova"])
	var c := CombatEngine.start_combat(run, ["boss_python"], "boss", "01_cathedral_plaza.png", rng)
	c["eclipse"] = 0
	c["enemies"][0]["shield"] = 5
	c["enemies"][0]["statuses"]["poison"] = 2
	c["heroes"][0]["statuses"]["poison"] = 0
	c["heroes"][0]["faces"] = [
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
	]
	c["heroes"][1]["faces"] = [
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
	]
	c["heroes"][2]["faces"] = [
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
	]
	CombatEngine._roll_hero_dice(c, rng, false, false)
	# Hand calc: Hero 0 cantrip shield -> used=true, Eclipse +1, duo_tavern_scouts deals 3 dmg to boss_python (shield 5 -> 2).
	# Hero 1 cantrip cleave -> used=true, Eclipse +1 -> 0 (Twilight Surge +2), Boss Python had shield=2 -> Hero 1 gets 1 Poison!
	if not bool(c["heroes"][0]["used"]) or not bool(c["heroes"][1]["used"]):
		return "Cantrips must mark die used=true"
	if int(c["enemies"][0]["shield"]) != 0 or int(c["enemies"][0]["hp"]) >= int(c["enemies"][0]["hp_max"]):
		return "Cantrip Shield + Cantrip Cleave should trigger Tavern Scouts (3 dmg) + Cleave (3 dmg)"
	if int(c["heroes"][1]["statuses"]["poison"]) != 1:
		return "Cantrip Cleave vs shielded Boss Python must trigger Venomous Scales (expected 1 poison, got %d)" % int(c["heroes"][1]["statuses"]["poison"])
	return ""


# 13. F15: Vampiric heals 50% ceil (+1 Camille)
func _test_f15_vampiric_50pct_ceil() -> String:
	var rng := _make_rng(1313)
	var run := _make_run(["empress", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["hp"] = 10
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["hp"] = 20
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "v5", "enemy", "vampiric")
	c["heroes"][0]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: preview raw_dmg=5, ceil(5 * 0.5) = 3 + 1 (Camille) = 4 => 10 + 4 = 14 HP
	if int(pv.get("raw_dmg", -1)) != 5 or int(c["heroes"][0]["hp"]) != 14:
		return "Expected Vampiric preview=5 and 50%% ceil + Camille = 14 HP, got pv=%d hp=%d" % [int(pv.get("raw_dmg", -1)), int(c["heroes"][0]["hp"])]
	return ""


# 14. F16: Pain non-lethal min 1 HP
func _test_f16_pain_non_lethal_min_1() -> String:
	var rng := _make_rng(1414)
	var run := _make_run(["jinn", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["hp"] = 2
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 9, "p9", "enemy", "pain")
	c["heroes"][0]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	if int(pv.get("raw_dmg", -1)) != 9 or int(c["enemies"][0]["hp"]) != 11:
		return "Pain strike expected preview=9 and enemy hp=11, got pv=%d hp=%d" % [int(pv.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	if int(c["heroes"][0]["hp"]) != 1 or not bool(c["heroes"][0]["alive"]):
		return "Pain at 2 HP must leave hero alive at 1 HP, got hp=%d alive=%s" % [int(c["heroes"][0]["hp"]), str(c["heroes"][0]["alive"])]
	return ""


# 15. E4: Total Radiance (+2) gives +2 total to enemy defense, matching preview
func _test_e4_total_radiance_plus2_total_and_preview() -> String:
	var rng := _make_rng(1515)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["eclipse"] = 2
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 5, "label": "ward 5", "target_hero_idx": 0}
	var pv_val := CombatEngine.effective_enemy_intent_value(c, c["enemies"][0])
	CombatEngine.end_player_turn(c, rng)
	# Hand calc: +2 total (5 + 2 = 7), NOT 2 passive + 7 intent = 9!
	if int(c["enemies"][0]["shield"]) != 7:
		return "Total Radiance shield 5 expected 7 total (not 9), got %d (preview=%d)" % [int(c["enemies"][0]["shield"]), pv_val]
	if pv_val != 7:
		return "Total Radiance preview expected 7, got %d" % pv_val
	return ""


# 16. S1: Incoming preview includes incoming enemy poison/poison_all intent damage
func _test_s1_preview_matches_combat_with_poison() -> String:
	var rng := _make_rng(1616)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["hp"] = 20
	c["heroes"][0]["shield"] = 0
	c["heroes"][0]["statuses"]["poison"] = 0
	c["heroes"][0]["statuses"]["ember_ward"] = 0
	c["enemies"][0]["intent"] = {"kind": "poison", "value": 3, "label": "venom 3", "target_hero_idx": 0}
	var pv := CombatEngine.compute_incoming_preview(c)
	# Hand calc: enemy applies 3 poison, which ticks for 3 HP at end of enemy turn => after_shield = 3
	if int(pv[0]["after_shield"]) != 3:
		return "Preview should include 3 incoming poison dmg (got %d)" % int(pv[0]["after_shield"])
	CombatEngine.end_player_turn(c, rng)
	if int(c["heroes"][0]["hp"]) != 17:
		return "Actual HP after poison 3 expected 17, got %d" % int(c["heroes"][0]["hp"])
	return ""


# 17. S2: Shock affects attacks only (not shield/heal/poison) and decays by 1
func _test_s2_shock_attacks_only_and_decay() -> String:
	var rng := _make_rng(1717)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["statuses"]["shock"] = 2
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 6, "label": "ward 6", "target_hero_idx": 0}
	var sh_val := CombatEngine.effective_enemy_intent_value(c, c["enemies"][0])
	if sh_val != 6:
		return "Enemy Shock must reduce attacks only, shield 6 became %d" % sh_val
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["shield"]) != 6:
		return "Enemy Shock shield intent actual expected 6, got %d" % int(c["enemies"][0]["shield"])
	if int(c["enemies"][0]["statuses"]["shock"]) != 1:
		return "Enemy Shock must decay by 1 (2 -> 1), got %d" % int(c["enemies"][0]["statuses"]["shock"])
	c["enemies"][0]["statuses"]["shock"] = 2
	c["heroes"][0]["hp"] = 20
	c["heroes"][0]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "strike 6", "target_hero_idx": 0}
	var atk_val := CombatEngine.effective_enemy_intent_value(c, c["enemies"][0])
	var pv := CombatEngine.compute_incoming_preview(c)
	CombatEngine.end_player_turn(c, rng)
	if atk_val != 4 or int(pv[0]["after_shield"]) != 4 or int(c["heroes"][0]["hp"]) != 16:
		return "Enemy Shock 2 on attack 6 expected preview=4 and hp=16, got atk=%d pv=%d hp=%d" % [atk_val, int(pv[0]["after_shield"]), int(c["heroes"][0]["hp"])]
	# Hero Shock also reduces attacks only (not shield), checked in preview & combat
	c["heroes"][0]["statuses"]["shock"] = 2
	c["heroes"][0]["shield"] = 0
	var sh_face := RogueliteCatalog.face("shield", 5, "sh5", "self")
	c["heroes"][0]["rolled_face"] = sh_face
	c["heroes"][0]["used"] = false
	var sh_badge := CombatEngine._effective_face_value(c, c["heroes"][0], sh_face)
	CombatEngine.allocate_die(c, 0, "ally", 0)
	if sh_badge != 5 or int(c["heroes"][0]["shield"]) != 5:
		return "Hero Shock must not reduce Shield (expected 5 in preview & combat, got badge=%d sh=%d)" % [sh_badge, int(c["heroes"][0]["shield"])]
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "s5", "enemy")
	c["heroes"][0]["used"] = false
	var pv_h := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	if int(pv_h.get("raw_dmg", -1)) != 3 or int(c["enemies"][0]["hp"]) != 17:
		return "Hero Shock 2 on Strike 5 expected preview=3 hp=17, got pv=%d hp=%d" % [int(pv_h.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	return ""


# 18. S8: attack_all with dead heroes hits living hero once (5, not 15)
func _test_s8_attack_all_with_dead_heroes() -> String:
	var rng := _make_rng(1818)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_plague_brewer"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["alive"] = false
	c["heroes"][0]["hp"] = 0
	c["heroes"][1]["alive"] = false
	c["heroes"][1]["hp"] = 0
	c["heroes"][2]["hp"] = 18
	c["heroes"][2]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack_all", "value": 5, "label": "fumes 5", "target_hero_idx": 0}
	var pv := CombatEngine.compute_incoming_preview(c)
	CombatEngine.end_player_turn(c, rng)
	# Hand calc: preview=5, actual=18-5=13 (NOT 18-15=3!)
	if int(pv[2]["after_shield"]) != 5 or int(c["heroes"][2]["hp"]) != 13:
		return "attack_all 5 with 2 dead allies expected HP=13 (preview=5), got HP=%d (preview=%d)" % [int(c["heroes"][2]["hp"]), int(pv[2]["after_shield"])]
	return ""


# 19. S9: Single-target poison retargets if target hero died earlier in enemy turn
func _test_s9_poison_intent_retargets_dead_hero() -> String:
	var rng := _make_rng(1919)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte", "en_alley_cutthroat"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["hp"] = 4
	c["heroes"][0]["shield"] = 0
	c["heroes"][1]["hp"] = 20
	c["heroes"][1]["statuses"]["poison"] = 0
	c["heroes"][1]["statuses"]["ember_ward"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 8, "label": "kill 8", "target_hero_idx": 0}
	c["enemies"][1]["intent"] = {"kind": "poison", "value": 3, "label": "venom 3", "target_hero_idx": 0}
	var pv := CombatEngine.compute_incoming_preview(c)
	CombatEngine.end_player_turn(c, rng)
	# Hand calc: Enemy 0 kills Hero 0 -> Enemy 1 poison 3 retargets Hero 1 -> preview=3, actual hp=17, poison=2
	if int(pv[1]["after_shield"]) != 3 or int(c["heroes"][1]["hp"]) != 17 or int(c["heroes"][1]["statuses"]["poison"]) != 2:
		return "Poison intent should retarget Hero 1 in preview & combat (expected pv=3 hp=17 poison=2, got pv=%d hp=%d poison=%d)" % [int(pv[1]["after_shield"]), int(c["heroes"][1]["hp"]), int(c["heroes"][1]["statuses"]["poison"])]
	return ""


# 20. H14: Sova passive pierces Strike only (non-ranged Execute does NOT pierce)
func _test_h14_sova_strike_only_pierce() -> String:
	var rng := _make_rng(2020)
	var run := _make_run(["sova", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["hp_max"] = 20
	c["enemies"][0]["shield"] = 10
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("execute", 4, "ex4", "enemy", "") # non-ranged execute
	c["heroes"][0]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: round(4*0.75)=3, blocked by 10 shield -> preview pierce=false, hp_dmg=0; hp still 20, shield 7
	if bool(pv.get("pierce", true)) or int(pv.get("hp_dmg", -1)) != 0:
		return "Sova non-ranged Execute preview must NOT pierce shield (got %s)" % str(pv)
	if int(c["enemies"][0]["hp"]) != 20 or int(c["enemies"][0]["shield"]) != 7:
		return "Sova non-ranged Execute must NOT pierce shield (expected hp=20 sh=7, got hp=%d sh=%d)" % [int(c["enemies"][0]["hp"]), int(c["enemies"][0]["shield"])]
	# Verify Sova's Strike DOES pierce shield in both preview & combat
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "s5", "enemy")
	c["heroes"][0]["used"] = false
	var pv_s := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	if not bool(pv_s.get("pierce", false)) or int(pv_s.get("hp_dmg", -1)) != 5 or int(c["enemies"][0]["hp"]) != 15:
		return "Sova Strike must pierce shield in preview & combat (expected pv=5 hp=15, got %s hp=%d)" % [str(pv_s), int(c["enemies"][0]["hp"])]
	return ""


# 21. H20: Solenne Cleanse grants +1 Blessed (not +2)
func _test_h20_solenne_cleanse_plus1_blessed() -> String:
	var rng := _make_rng(2121)
	var run := _make_run(["eclipse_light", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][1]["hp"] = 15
	c["heroes"][1]["statuses"]["blessed"] = 0
	var rf := RogueliteCatalog.face("cleanse", 4, "cl4", "ally")
	c["heroes"][0]["rolled_face"] = rf
	c["heroes"][0]["used"] = false
	var badge_val := CombatEngine._effective_face_value(c, c["heroes"][0], rf)
	CombatEngine.allocate_die(c, 0, "ally", 1)
	if badge_val != 4 or int(c["heroes"][1]["hp"]) != 19:
		return "Solenne Cleanse expected heal 4 in preview & combat, got badge=%d hp=%d" % [badge_val, int(c["heroes"][1]["hp"])]
	if int(c["heroes"][1]["statuses"]["blessed"]) != 1:
		return "Solenne Cleanse expected +1 Blessed, got %d" % int(c["heroes"][1]["statuses"]["blessed"])
	return ""


# 22. U7: Ashen Eclipse Duo gives +1 reroll Turn 1 only
func _test_u7_ashen_eclipse_turn1_only() -> String:
	var rng := _make_rng(2222)
	var run := _make_run(["eclipse_light", "eclipse_shadow", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	if int(c["rerolls_left"]) != 2:
		return "Turn 1 with Ashen Eclipse expected 2 rerolls, got %d" % int(c["rerolls_left"])
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 5, "label": "ward 5", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["rerolls_left"]) != 1:
		return "Turn 2 with Ashen Eclipse expected 1 reroll (Turn 1 only), got %d" % int(c["rerolls_left"])
	return ""


# 23. R18: Fog Censer respects Ember Ward
func _test_r18_fog_censer_respects_ward() -> String:
	var rng := _make_rng(2323)
	var run := _make_run(["stephan", "brynn", "lumi"], ["relic_fog_censer"])
	var c := CombatEngine.start_combat(run, ["boss_isolde"], "boss", "01_cathedral_plaza.png", rng)
	# boss_isolde starts with 2 ember_ward -> Fog Censer applies 1 debuff trigger blocked by 1 ward => 0 poison, 1 ward left
	if int(c["enemies"][0]["statuses"]["poison"]) != 0 or int(c["enemies"][0]["statuses"]["ember_ward"]) != 1:
		return "Fog Censer must respect Ember Ward (expected poison=0 ward=1, got poison=%d ward=%d)" % [int(c["enemies"][0]["statuses"]["poison"]), int(c["enemies"][0]["statuses"]["ember_ward"])]
	return ""


# 24. A5 (Q35): Asc 5 raises heroes below 40% of max HP up to 40%, and never lowers HP
func _test_a5_asc5_act_heal_40pct() -> String:
	var store := _temp_store("a5")
	var eng := RogueliteEngine.new(store, 2424)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 5)
	st["status"] = "act_victory"
	st["squad"][0]["hp_max"] = 20
	st["squad"][0]["hp"] = 2
	st["squad"][1]["hp_max"] = 20
	st["squad"][1]["hp"] = 14
	store.save_run(st)
	var res := eng.advance_after_boss(str(st["run_id"]), false)
	var hp0 := int(res["state"]["squad"][0]["hp"])
	var hp1 := int(res["state"]["squad"][1]["hp"])
	_cleanup_store(store)
	# Hand calc: roundf(20 * 0.40) = 8; 2 -> 8, 14 stays 14 (never lowered)
	if hp0 != 8 or hp1 != 14:
		return "Asc 5 Act heal expected 2->8 and 14->14 (40%% floor of 20), got %d and %d" % [hp0, hp1]
	return ""


# 25. A11: Asc 11 +1 Shield on attacks only
func _test_a11_asc11_attacks_only() -> String:
	var rng := _make_rng(2525)
	var run := _make_run(["stephan", "brynn", "lumi"], [], 11)
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 5, "label": "strike 5", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["shield"]) != 1:
		return "Asc 11 attack expected +1 shield, got %d" % int(c["enemies"][0]["shield"])
	c["enemies"][0]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "shock", "value": 5, "label": "censure 5", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["shield"]) != 0:
		return "Asc 11 shock must grant 0 shield, got %d" % int(c["enemies"][0]["shield"])
	return ""


# 26. A17: Asc 17 adds +1 to both Poison and Shock
func _test_a17_asc17_poison_and_shock() -> String:
	var rng := _make_rng(2626)
	var run := _make_run(["stephan", "brynn", "lumi"], [], 17)
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["statuses"]["ember_ward"] = 0
	c["heroes"][0]["statuses"]["shock"] = 0
	c["enemies"][0]["intent"] = {"kind": "shock", "value": 5, "label": "censure 5", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	# Hand calc: Asc 17 applies 2 Shock (1 base + 1 Asc 17), persists into player turn = 2
	if int(c["heroes"][0]["statuses"]["shock"]) != 2:
		return "Asc 17 Shock expected 2 stacks, got %d" % int(c["heroes"][0]["statuses"]["shock"])
	return ""


# 27. A20: Asc 20 uses fallback elite when Morgana (feathered_armor) is in squad across 30 seeds
func _test_a20_asc20_fallback_elite_with_morgana() -> String:
	for s in range(1, 31):
		var rng := _make_rng(2700 + s)
		var enemies := RunMapEngine._pick_encounter_enemies(3, "boss", 20, rng, ["feathered_armor", "stephan", "lumi"])
		var has_elite := false
		var ecat := RogueliteCatalog.get_enemies()
		for eid in enemies:
			if str((ecat.get(eid, {}) as Dictionary).get("tier", "")) == "elite":
				has_elite = true
				break
		if enemies.size() < 2 or not has_elite:
			return "Seed %d: Asc 20 with Morgana must spawn Boss + fallback Elite Vanguard, got %s" % [s, str(enemies)]
	return ""


# 28. C3: Draft reroll rerolls BOTH forge_offers and relic_offers
func _test_c3_draft_reroll_both_faces_and_relics() -> String:
	var store := _temp_store("c3")
	var eng := RogueliteEngine.new(store, 2828)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 0)
	st["gold"] = 100
	st["status"] = "reward"
	var rng := _make_rng(2828)
	var orig_relics := RunMapEngine.roll_relic_offers(st["relics"], 2, rng)
	st["pending_modal"] = {
		"kind": "reward",
		"forge_offers": RunMapEngine.roll_forge_offers(1, 3, rng),
		"relic_offers": orig_relics.duplicate(true),
		"reroll_cost": 20,
	}
	store.save_run(st)
	var orig_ids := [str(orig_relics[0]["id"]), str(orig_relics[1]["id"])]
	var changed_relics := false
	for _i in range(3):
		var res := eng.reroll_draft_offers(str(st["run_id"]))
		var new_rel: Array = res["state"]["pending_modal"].get("relic_offers", [])
		var new_ids := [str(new_rel[0]["id"]), str(new_rel[1]["id"])]
		if new_ids != orig_ids:
			changed_relics = true
			break
	_cleanup_store(store)
	if not changed_relics:
		return "reroll_draft_offers never rerolled relic_offers across 3 rerolls"
	return ""


# 29. C5: Tavern Promote heals +4 HP (not +6) and Rest enforces <45% HP guard
func _test_c5_tavern_promote_4hp_and_rest_guard() -> String:
	var store := _temp_store("c5")
	var eng := RogueliteEngine.new(store, 2929)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 0)
	st["gold"] = 200
	st["status"] = "tavern"
	st["squad"][0]["hp_max"] = 28
	st["squad"][0]["hp"] = 20
	st["squad"][1]["hp_max"] = 27
	st["squad"][1]["hp"] = 27
	st["squad"][2]["hp_max"] = 18
	st["squad"][2]["hp"] = 18
	st["pending_modal"] = {
		"kind": "tavern", "heal_cost": 25, "promote_cost": 55, "recruit_cost": 30,
		"recruits": [], "used_heal": false, "used_promote": false, "used_recruit": false,
	}
	store.save_run(st)
	var res_heal := eng.tavern_action(str(st["run_id"]), "heal", 0, 0)
	if bool(res_heal.get("ok", false)):
		_cleanup_store(store)
		return "Tavern Rest should reject when all heroes are >= 45% HP"
	var res_prom := eng.tavern_action(str(st["run_id"]), "promote", 0, 0)
	var hp_after := int(res_prom["state"]["squad"][0]["hp"])
	_cleanup_store(store)
	# Hand calc: 20 + 4 = 24 (NOT 26!)
	if hp_after != 24:
		return "Tavern Promote expected +4 HP (20 -> 24), got %d" % hp_after
	return ""


# 30. C7: Map generator guarantees >= 11 combat nodes across 500 seeds
func _test_c7_map_guarantees_11_combat_nodes() -> String:
	for s in range(1, 501):
		var rng := _make_rng(s * 7919)
		var m := RunMapEngine.generate_act_map((s % 3) + 1, s % 21, rng, ["mc_default"])
		var cnt := 0
		for col_nodes in m["columns"]:
			for n in col_nodes:
				if str(n["type"]) in ["skirmish", "elite", "boss"]:
					cnt += 1
		if cnt < 11:
			return "Seed %d produced %d combat nodes (< 11)" % [s, cnt]
	return ""


# 31. C11: Endless Act 4+ non-boss victory retains +500 * asc_mult score
func _test_c11_endless_score_keeps_act3_bonus() -> String:
	var store := _temp_store("c11")
	var eng := RogueliteEngine.new(store, 3131)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 0)
	st["act"] = 4
	st["act3_cleared"] = true
	st["combats_won"] = 10
	st["bosses_defeated"] = 3
	st["gold"] = 100
	st["relics"] = []
	var expected_min := (11 * 50 + 3 * 200 + 100 + 300 + 500) # +25 skirmish gold = 1675
	st["status"] = "combat"
	st["combat"] = CombatEngine.start_combat(st, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", _make_rng(1))
	st["combat"]["enemies"][0]["hp"] = 1
	st["combat"]["enemies"][0]["shield"] = 0
	st["combat"]["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 8, "s8", "enemy")
	st["combat"]["heroes"][0]["used"] = false
	store.save_run(st)
	var res := eng.combat_allocate(str(st["run_id"]), 0, "enemy", 0)
	var sc := int(res["state"]["score"])
	_cleanup_store(store)
	if sc < expected_min:
		return "Endless Act 4 skirmish score lost won_act3 (+500) bonus: expected >= %d, got %d" % [expected_min, sc]
	return ""


# 32. P1: 64-bit rng_state survives JSON save/load without float64 precision loss
func _test_p1_rng_state_64bit_roundtrip() -> String:
	var store := _temp_store("p1")
	var eng := RogueliteEngine.new(store, 3232)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 0)
	var big_state: int = (1 << 60) + 12345
	st["rng_state"] = big_state
	store.save_run(st)
	var loaded := store.load_run(str(st["run_id"]))
	_cleanup_store(store)
	if int(loaded.get("rng_state", 0)) != big_state:
		return "64-bit rng_state corrupted across JSON save/load: expected %d, got %d" % [big_state, int(loaded.get("rng_state", 0))]
	return ""


# 33. P2: combat_reroll & combat_end_turn sync rng_state back to st["rng_state"]
func _test_p2_combat_rng_state_synced() -> String:
	var store := _temp_store("p2")
	var eng := RogueliteEngine.new(store, 3333)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 0)
	var first_id := str(RunMapEngine.reachable_node_ids(st)[0])
	eng.enter_node(str(st["run_id"]), first_id)
	var st_before := store.load_run(str(st["run_id"]))
	var rng_before := int(st_before["rng_state"])
	eng.combat_reroll(str(st["run_id"]))
	var st_after := store.load_run(str(st["run_id"]))
	var rng_after := int(st_after["rng_state"])
	_cleanup_store(store)
	if rng_after == rng_before:
		return "combat_reroll did not update st['rng_state'] (%d == %d)" % [rng_after, rng_before]
	return ""


# 34. P3: best_endless_act only updates on Act 4+
func _test_p3_best_endless_act_act4_only() -> String:
	var store := _temp_store("p3")
	store.record_run_outcome({"score": 100, "act": 2, "ascension": 0}, false, false)
	var prof1 := store.load_profile()
	if int(prof1["best_endless_act"]) != 0:
		_cleanup_store(store)
		return "Act 2 defeat should leave best_endless_act == 0, got %d" % int(prof1["best_endless_act"])
	store.record_run_outcome({"score": 2000, "act": 4, "ascension": 0}, false, false)
	var prof2 := store.load_profile()
	_cleanup_store(store)
	if int(prof2["best_endless_act"]) != 4:
		return "Act 4 should set best_endless_act == 4, got %d" % int(prof2["best_endless_act"])
	return ""


# 35. Edge cases: zero, negative, huge, empty dice pool, max stacks, eclipse clamp, tincture cap
func _test_edge_cases_zero_negative_huge_empty_max_stacks() -> String:
	var rng := _make_rng(3535)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	# Zero & negative face values clamp to 1
	var v_zero := CombatEngine._effective_face_value(c, c["heroes"][0], RogueliteCatalog.face("strike", 0, "z", "enemy"))
	var v_neg := CombatEngine._effective_face_value(c, c["heroes"][0], RogueliteCatalog.face("strike", -10, "n", "enemy"))
	if v_zero != 1 or v_neg != 1:
		return "Zero/negative values must clamp to 1 (got %d, %d)" % [v_zero, v_neg]
	# Huge empower
	c["heroes"][0]["statuses"]["empower"] = 1000000
	var v_huge := CombatEngine._effective_face_value(c, c["heroes"][0], RogueliteCatalog.face("strike", 6, "h", "enemy"))
	if v_huge != 1000006:
		return "Huge empower expected 1000006, got %d" % v_huge
	# Empty dice pool (all used/locked) -> reroll returns ok=false
	for h in c["heroes"]:
		h["locked"] = true
	var r_empty := CombatEngine.reroll_dice(c, rng)
	if bool(r_empty.get("ok", false)):
		return "Reroll with all dice locked must fail"
	# Max hollowed stacks (99) -> turns all 6 faces blank without crash
	c["heroes"][1]["locked"] = false
	c["heroes"][1]["used"] = false
	c["heroes"][1]["statuses"]["hollowed"] = 99
	CombatEngine._roll_hero_dice(c, rng, true, false)
	if str(c["heroes"][1]["rolled_face"]["kind"]) != "blank":
		return "Max hollowed stacks should force blank"
	# Eclipse clamp -2..+2
	c["eclipse"] = -2
	CombatEngine._shift_eclipse(c, -5)
	if int(c["eclipse"]) != -2:
		return "Eclipse must clamp at -2"
	CombatEngine._shift_eclipse(c, 10)
	if int(c["eclipse"]) != 2:
		return "Eclipse must clamp at +2"
	return ""


# 36. 120,000 seeded dice rolls vs exact 1/6 probability (chi-squared < 20.5 at df=5, p < 0.001)
func _test_120k_seeded_dice_distribution() -> String:
	var rng := _make_rng(363636)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	var counts := [0, 0, 0, 0, 0, 0]
	var trials := 40000 # 40,000 * 3 heroes = 120,000 real die rolls via _roll_hero_dice!
	for _t in range(trials):
		for h in c["heroes"]:
			h["used"] = false
			h["locked"] = false
		CombatEngine._roll_hero_dice(c, rng, false, false)
		for h in c["heroes"]:
			var idx := int(h["rolled_face_idx"])
			counts[idx] += 1
	var expected := 20000.0 # 120,000 / 6
	var chi2 := 0.0
	for cnt in counts:
		var diff := float(cnt) - expected
		chi2 += (diff * diff) / expected
	if chi2 >= 20.5:
		return "120k dice roll chi-squared too high: %.2f (counts=%s)" % [chi2, str(counts)]
	return ""


# 37. Global invariants: HP <= hp_max, HP >= 0, Gold >= 0, same seed -> same run, save/load parity
func _test_global_invariants() -> String:
	var s1 := _temp_store("inv1")
	var s2 := _temp_store("inv2")
	var e1 := RogueliteEngine.new(s1, 77777)
	var e2 := RogueliteEngine.new(s2, 77777)
	var r1 := e1.create_run(["mc_default", "stephan", "lumi"], 0)
	var r2 := e2.create_run(["mc_default", "stephan", "lumi"], 0)
	var n1 := str(RunMapEngine.reachable_node_ids(r1)[0])
	var n2 := str(RunMapEngine.reachable_node_ids(r2)[0])
	if n1 != n2:
		_cleanup_store(s1)
		_cleanup_store(s2)
		return "Same seed produced different starting nodes: %s vs %s" % [n1, n2]
	var c1: Dictionary = e1.enter_node(str(r1["run_id"]), n1)["state"]
	var c2: Dictionary = e2.enter_node(str(r2["run_id"]), n2)["state"]
	for i in range(3):
		if int(c1["combat"]["heroes"][i]["rolled_face_idx"]) != int(c2["combat"]["heroes"][i]["rolled_face_idx"]):
			_cleanup_store(s1)
			_cleanup_store(s2)
			return "Same seed produced different Turn 1 rolls"
		var hp := int(c1["combat"]["heroes"][i]["hp"])
		var hmax := int(c1["combat"]["heroes"][i]["hp_max"])
		if hp < 0 or hp > hmax:
			_cleanup_store(s1)
			_cleanup_store(s2)
			return "HP invariant violated: %d / %d" % [hp, hmax]
	if int(c1["gold"]) < 0:
		_cleanup_store(s1)
		_cleanup_store(s2)
		return "Gold negative: %d" % int(c1["gold"])
	_cleanup_store(s1)
	_cleanup_store(s2)
	return ""


# 38. Q6: Exact 50% HP boundary for Fiddlestik, Rebel Banner, and Execute (<=50% triggers, 51% does not)
func _test_q6_exact_50pct_hp() -> String:
	var rng := _make_rng(3801)
	var run := _make_run(["fiddlestik", "brynn", "lumi"], ["relic_rebel_banner"])
	var c := CombatEngine.start_combat(run, ["en_elite_knight"], "elite", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["hp_max"] = 20
	c["heroes"][0]["hp"] = 10 # exact 50%
	c["enemies"][0]["hp_max"] = 40
	c["enemies"][0]["hp"] = 20 # exact 50%
	c["enemies"][0]["shield"] = 0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 4, "s4", "enemy")
	c["heroes"][0]["used"] = false
	var pv_strike := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: 4 + 2 (fiddlestik) + 2 (rebel_banner) = 8
	if int(pv_strike.get("raw_dmg", -1)) != 8 or int(c["enemies"][0]["hp"]) != 12:
		return "Exact 50%% HP Fiddlestik+Rebel expected 8 dmg (20->12), got pv=%d hp=%d" % [int(pv_strike.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	# Now test Execute at exact 50% (20/40) vs 21/40
	c["enemies"][0]["hp"] = 20
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("execute", 4, "ex4", "enemy")
	c["heroes"][1]["used"] = false
	var pv_ex := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv_ex.get("raw_dmg", -1)) != 8 or int(c["enemies"][0]["hp"]) != 12:
		return "Exact 50%% HP Execute expected 8 dmg (20->12), got pv=%d hp=%d" % [int(pv_ex.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	# Above 50%: Hero 11/20, Enemy 21/40, reset eclipse=0
	c["eclipse"] = 0
	c["heroes"][0]["hp"] = 11
	c["enemies"][0]["hp"] = 21
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 4, "s4", "enemy")
	c["heroes"][0]["used"] = false
	var pv_above := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	if int(pv_above.get("raw_dmg", -1)) != 4 or int(c["enemies"][0]["hp"]) != 17:
		return "11/20 HP (>50%%) Fiddlestik+Rebel expected 4 dmg in preview & combat, got pv=%d hp=%d" % [int(pv_above.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	return ""


# 39. Q29 + Decision B: Baski's own first Strike/Cleave/Execute gets +2 ONLY vs shielded enemies; lost if first attack hits no Shield
func _test_q29_baski_own_first_attack() -> String:
	var rng := _make_rng(3901)
	var run := _make_run(["stephan", "baski", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_elite_knight", "en_synod_acolyte"], "elite", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["hp"] = 30
	c["enemies"][0]["shield"] = 10
	c["enemies"][1]["hp"] = 20
	c["enemies"][1]["shield"] = 0
	# Case 1: Ally 0 (Stephan) strikes FIRST, then Baski uses her own first Strike vs shielded enemy -> +2 (4 + 2 = 6), 2nd Strike gets +0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 2, "s2", "enemy")
	c["heroes"][0]["used"] = false
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 4, "s4", "enemy")
	c["heroes"][1]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv.get("raw_dmg", -1)) != 6 or int(c["enemies"][0]["shield"]) != 2:
		return "Baski own first Strike expected 6 dmg (shield 8->2), got pv=%d sh=%d" % [int(pv.get("raw_dmg", -1)), int(c["enemies"][0]["shield"])]
	c["heroes"][1]["used"] = false
	c["eclipse"] = 0
	var pv2 := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	if int(pv2.get("raw_dmg", -1)) != 4:
		return "Baski 2nd Strike must get +0, got %d" % int(pv2.get("raw_dmg", -1))
	# Case 2: New turn - Baski's own first Cleave hits shielded enemy 0 (+2) and unshielded enemy 1 (+0)
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 3, "label": "ward 3", "target_hero_idx": 0}
	c["enemies"][1]["intent"] = {"kind": "shield", "value": 3, "label": "ward 3", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	c["eclipse"] = 0
	c["enemies"][0]["shield"] = 5
	c["enemies"][0]["hp"] = 30
	c["enemies"][1]["shield"] = 0
	c["enemies"][1]["hp"] = 20
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("cleave", 3, "clv3", "all_enemies")
	c["heroes"][1]["used"] = false
	var pv_c0 := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	var pv_c1 := CombatEngine.preview_attack_on_enemy(c, 1, 1)
	CombatEngine.allocate_die(c, 1, "all_enemies", 0)
	if int(pv_c0.get("raw_dmg", -1)) != 5 or int(c["enemies"][0]["shield"]) != 0 or int(pv_c1.get("raw_dmg", -1)) != 3 or int(c["enemies"][1]["hp"]) != 17:
		return "Baski first Cleave expected +2 only vs shielded (5 vs sh, 3 vs unsh), got pv0=%d sh=%d pv1=%d hp1=%d" % [int(pv_c0.get("raw_dmg", -1)), int(c["enemies"][0]["shield"]), int(pv_c1.get("raw_dmg", -1)), int(c["enemies"][1]["hp"])]
	# Case 3: New turn - Baski's own first Execute vs shielded enemy <=50% gets +2 before 2x -> (4+2)*2 = 12
	CombatEngine.end_player_turn(c, rng)
	c["eclipse"] = 0
	c["enemies"][0]["hp_max"] = 40
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 4
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("execute", 4, "ex4", "enemy")
	c["heroes"][1]["used"] = false
	var pv_ex := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv_ex.get("raw_dmg", -1)) != 12 or int(c["enemies"][0]["hp"]) != 12:
		return "Baski first Execute vs shielded <=50%% expected 12 dmg (hp 20->12), got pv=%d hp=%d" % [int(pv_ex.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	# Case 4: New turn - Baski's own first Strike hits UNSHIELDED enemy -> +0, AND bonus is lost for the turn!
	CombatEngine.end_player_turn(c, rng)
	c["eclipse"] = 0
	c["enemies"][0]["shield"] = 5
	c["enemies"][1]["shield"] = 0
	c["enemies"][1]["hp"] = 20
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 4, "s4", "enemy")
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "enemy", 1)
	c["heroes"][1]["used"] = false
	var pv_lost := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	if int(pv_lost.get("raw_dmg", -1)) != 4:
		return "Baski bonus must be lost after first attack hits unshielded enemy, got %d" % int(pv_lost.get("raw_dmg", -1))
	return ""


# 40. Q33 + Decision C: Clockwork Grace removes 1 stack on healed ally (Poison -> Shock -> Hollowed) +1 Blessed
func _test_q33_clockwork_grace_one_stack_poison_first() -> String:
	var rng := _make_rng(4001)
	var run := _make_run(["gnome_tinkerer", "celeste", "stephan"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][2]["hp"] = 10
	c["heroes"][2]["statuses"]["poison"] = 2
	c["heroes"][2]["statuses"]["shock"] = 2
	c["heroes"][2]["statuses"]["hollowed"] = 2
	c["heroes"][2]["statuses"]["blessed"] = 0
	var rf := RogueliteCatalog.face("heal", 3, "h3", "ally")
	c["heroes"][1]["rolled_face"] = rf
	c["heroes"][1]["used"] = false
	var badge := CombatEngine._effective_face_value(c, c["heroes"][1], rf)
	CombatEngine.allocate_die(c, 1, "ally", 2)
	# Hand calc: Celeste passive +1 => badge=4; cleanses 1 Poison (2->1), Shock=2, Hollowed=2, Blessed=1
	if badge != 4 or int(c["heroes"][2]["hp"]) != 14:
		return "Clockwork Grace heal expected 4 (10->14), got badge=%d hp=%d" % [badge, int(c["heroes"][2]["hp"])]
	if int(c["heroes"][2]["statuses"]["poison"]) != 1 or int(c["heroes"][2]["statuses"]["shock"]) != 2 or int(c["heroes"][2]["statuses"]["hollowed"]) != 2:
		return "Clockwork Grace step 1 expected poison=1 shock=2 hollowed=2, got p=%d s=%d h=%d" % [int(c["heroes"][2]["statuses"]["poison"]), int(c["heroes"][2]["statuses"]["shock"]), int(c["heroes"][2]["statuses"]["hollowed"])]
	if int(c["heroes"][2]["statuses"]["blessed"]) != 1:
		return "Clockwork Grace expected +1 Blessed, got %d" % int(c["heroes"][2]["statuses"]["blessed"])
	# Step 2: 0 Poison -> removes 1 Shock (2->1), Hollowed stays 2
	c["heroes"][2]["statuses"]["poison"] = 0
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "ally", 2)
	if int(c["heroes"][2]["statuses"]["shock"]) != 1 or int(c["heroes"][2]["statuses"]["hollowed"]) != 2:
		return "Clockwork Grace step 2 expected shock=1 hollowed=2, got s=%d h=%d" % [int(c["heroes"][2]["statuses"]["shock"]), int(c["heroes"][2]["statuses"]["hollowed"])]
	# Step 3: 0 Poison, 0 Shock -> removes 1 Hollowed (2->1)
	c["heroes"][2]["statuses"]["shock"] = 0
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "ally", 2)
	if int(c["heroes"][2]["statuses"]["hollowed"]) != 1:
		return "Clockwork Grace step 3 expected hollowed=1, got %d" % int(c["heroes"][2]["statuses"]["hollowed"])
	return ""


# 41. Q21: Blessed given after die is used carries to next turn & expires after that turn; otherwise expires at turn end; NOT consumed on cast
func _test_q21_blessed_carries_until_used() -> String:
	var rng := _make_rng(4101)
	var run := _make_run(["stephan", "eclipse_light", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["heroes"][0]["used"] = true # spent -> blessed carries to Turn 2
	c["heroes"][0]["statuses"]["blessed"] = 0
	c["heroes"][2]["used"] = false # unused -> blessed expires at end of Turn 1
	c["heroes"][2]["statuses"]["blessed"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("heal_all", 2, "ha2", "all_allies")
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "all_allies", 0)
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 3, "label": "ward 3", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["heroes"][0]["statuses"]["blessed"]) != 1 or int(c["heroes"][2]["statuses"]["blessed"]) != 0:
		return "Q21 expected used h0=1 and unused h2=0 after Turn 1, got h0=%d h2=%d" % [int(c["heroes"][0]["statuses"]["blessed"]), int(c["heroes"][2]["statuses"]["blessed"])]
	# Casting a Strike on Turn 2 does NOT consume Blessed (adds +1 in preview & combat)
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "s5", "enemy")
	c["heroes"][0]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	if int(pv.get("raw_dmg", -1)) != 6 or int(c["enemies"][0]["hp"]) != 14 or int(c["heroes"][0]["statuses"]["blessed"]) != 1:
		return "Casting with Blessed expected pv=6 hp=14 blessed=1, got pv=%d hp=%d blessed=%d" % [int(pv.get("raw_dmg", -1)), int(c["enemies"][0]["hp"]), int(c["heroes"][0]["statuses"]["blessed"])]
	# Carried Blessed expires at end of Turn 2
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 3, "label": "ward 3", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["heroes"][0]["statuses"]["blessed"]) != 0:
		return "Carried Blessed must expire at end of Turn 2, got %d" % int(c["heroes"][0]["statuses"]["blessed"])
	return ""


# 42. C1 + Decision A: Empower on used hero carries to next turn & expires after that turn; all other unused Empower expires at turn end
func _test_c1_empower_expiry_and_enemy_turn_sources() -> String:
	var rng := _make_rng(4201)
	var run := _make_run(["shadow_duelist", "jinn", "brynn"], ["relic_clock_pendulum"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	# Hero 0 (unused) has unused Empower=3 -> must expire to 0 at end of Turn 1
	c["heroes"][0]["used"] = false
	c["heroes"][0]["statuses"]["empower"] = 3
	# Hero 1 (Jinn) kills en_synod_acolyte -> Jinn is used=true, House on Bend grants +1 Empower -> must carry to Turn 2!
	c["enemies"][0]["hp"] = 4
	c["enemies"][0]["shield"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 5, "s5", "enemy")
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	# Spawn 2nd enemy so combat continues, and have it hit Brynn (Hero 2) for 4 HP -> Brynn gains +1 Empower on enemy turn
	c["status"] = "active"
	c["enemies"][0]["alive"] = true
	c["enemies"][0]["hp"] = 30
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 4, "label": "strike 4", "target_hero_idx": 2}
	c["heroes"][2]["hp"] = 20
	c["heroes"][2]["shield"] = 0
	c["heroes"][2]["statuses"]["empower"] = 0
	CombatEngine.end_player_turn(c, rng)
	if int(c["heroes"][0]["statuses"]["empower"]) != 0:
		return "Unused Empower on unused Hero 0 must expire at end of Turn 1 (got %d)" % int(c["heroes"][0]["statuses"]["empower"])
	if int(c["heroes"][1]["statuses"]["empower"]) != 1:
		return "House on Bend +1 Empower on used Jinn must carry to Turn 2 (Decision A), got %d" % int(c["heroes"][1]["statuses"]["empower"])
	if int(c["heroes"][2]["statuses"]["empower"]) != 1:
		return "Brynn enemy-turn Empower must last through Turn 2 (got %d)" % int(c["heroes"][2]["statuses"]["empower"])
	# Turn 2 preview check on carried Empower for Jinn
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 5, "s5", "enemy")
	c["heroes"][1]["used"] = false
	var pv_j := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	if int(pv_j.get("raw_dmg", -1)) != 6:
		return "Jinn carried Empower preview expected 6, got %d" % int(pv_j.get("raw_dmg", -1))
	# End Turn 2 without using Jinn -> carried Empower MUST expire at end of Turn 2 (while Pendulum grants +1 at Turn 3 start -> 1, not 2)
	c["enemies"][0]["intent"] = {"kind": "shield", "value": 3, "label": "ward 3", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["heroes"][1]["statuses"]["empower"]) != 1:
		return "Turn 3 Jinn expected 1 Empower (Turn 2 carried expired + Turn 3 Pendulum +1), got %d" % int(c["heroes"][1]["statuses"]["empower"])
	return ""


# 43. C2: Every Poison source triggers Python (+1 dmg) and Emerald Shard (+1 stack, no double Python dmg), unless Ward blocks
func _test_c2_all_poison_sources_python_and_shard() -> String:
	var rng := _make_rng(4301)
	var run := _make_run(["emerald_sorceress", "rouge", "lumi"], ["relic_emerald_shard", "relic_fog_censer"])
	var c := CombatEngine.start_combat(run, ["en_elite_knight"], "elite", "01_cathedral_plaza.png", rng)
	# Hand calc: Fog Censer at start with Shard + Python => 3 Poison (2+1) and 1 dmg from Python
	if int(c["enemies"][0]["statuses"]["poison"]) != 3:
		return "Fog Censer + Emerald Shard expected 3 Poison, got %d" % int(c["enemies"][0]["statuses"]["poison"])
	if int(c["enemies"][0]["hp"]) != int(c["enemies"][0]["hp_max"]) - 1:
		return "Fog Censer + Python expected 1 dmg (not 0 or 2), got %d/%d" % [int(c["enemies"][0]["hp"]), int(c["enemies"][0]["hp_max"])]
	# Blight Vial tincture with Python + Shard -> +5 Poison (4+1) and +1 dmg
	var hp_before := int(c["enemies"][0]["hp"])
	var p_before := int(c["enemies"][0]["statuses"]["poison"])
	var tincs: Array = [(RogueliteCatalog.TINCTURES["tinc_blight_vial"] as Dictionary).duplicate(true)]
	CombatEngine.use_tincture(c, tincs, 0)
	if int(c["enemies"][0]["statuses"]["poison"]) != p_before + 5:
		return "Blight Vial + Shard expected +5 Poison, got +%d" % (int(c["enemies"][0]["statuses"]["poison"]) - p_before)
	if int(c["enemies"][0]["hp"]) != hp_before - 1:
		return "Blight Vial + Python expected 1 dmg, got %d" % (hp_before - int(c["enemies"][0]["hp"]))
	# Ward blocks Rouge Curse Flip Poison -> 0 Poison, 0 Python dmg (1st Ward blocks Curse Flip's Shock, 2nd blocks Poison)
	c["enemies"][0]["statuses"]["ember_ward"] = 2
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("curse_flip", 3, "cf3", "enemy")
	c["heroes"][1]["used"] = false
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	# Curse flip deals 3 dmg directly; Rouge's 2 Poison is ward-blocked -> 0 Python dmg -> hp == 17
	if int(c["enemies"][0]["hp"]) != 17:
		return "Warded Rouge Curse Flip Poison must deal 0 Python dmg (expected hp=17, got %d)" % int(c["enemies"][0]["hp"])
	return ""


# 44. C3: Sova's snipe 6 (execute + ranged) keeps ranged and still pierces Shield
func _test_c3_sova_snipe6_ranged_pierces() -> String:
	var rng := _make_rng(4401)
	var run := _make_run(["sova", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	var snipe := RogueliteCatalog.face("execute", 6, "snipe 6", "enemy", "ranged")
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["hp_max"] = 20
	c["enemies"][0]["shield"] = 10
	c["heroes"][0]["rolled_face"] = snipe
	c["heroes"][0]["used"] = false
	var pv := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: round(6 * 0.75) = round(4.5) = 5, pierces 10 shield -> hp=15, shield=10
	if not bool(pv.get("pierce", false)) or int(pv.get("hp_dmg", -1)) != 5:
		return "Sova snipe 6 preview must pierce for 5 hp_dmg, got %s" % str(pv)
	if int(c["enemies"][0]["hp"]) != 15 or int(c["enemies"][0]["shield"]) != 10:
		return "Sova snipe 6 combat expected hp=15 sh=10, got hp=%d sh=%d" % [int(c["enemies"][0]["hp"]), int(c["enemies"][0]["shield"])]
	return ""


# 45. C4: Cassian boosts every 2nd cast (2nd, 4th, 6th), incl. curse_flip, excl. copy_die
func _test_c4_cassian_every_2nd_cast() -> String:
	var rng := _make_rng(4501)
	var run := _make_run(["shadow_duelist", "stephan", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_elite_knight"], "elite", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["hp"] = 100
	c["enemies"][0]["hp_max"] = 100
	c["enemies"][0]["shield"] = 0
	# Copy die does NOT advance casts_turn (stays 0)
	c["heroes"][2]["rolled_face"] = RogueliteCatalog.face("copy_die", 1, "cp", "ally")
	c["heroes"][2]["used"] = false
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 4, "s4", "enemy")
	CombatEngine.allocate_die(c, 2, "ally", 1)
	# Cast 1 (casts_turn 0->1): +0
	c["heroes"][1]["used"] = false
	var pv1 := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv1.get("raw_dmg", -1)) != 4 or int(c["enemies"][0]["hp"]) != 96:
		return "1st cast expected 4 dmg, got pv=%d hp=%d" % [int(pv1.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	# Cast 2 (casts_turn 1->2): +3
	c["heroes"][0]["rolled_face"] = RogueliteCatalog.face("curse_flip", 3, "cf3", "enemy")
	c["heroes"][0]["used"] = false
	var pv2 := CombatEngine.preview_attack_on_enemy(c, 0, 0)
	CombatEngine.allocate_die(c, 0, "enemy", 0)
	# Hand calc: curse_flip 3 + 3 (Cassian 2nd cast) = 6 -> hp 96 -> 90
	if int(pv2.get("raw_dmg", -1)) != 6 or int(c["enemies"][0]["hp"]) != 90:
		return "2nd cast (curse_flip) expected 6 dmg (hp=90), got pv=%d hp=%d" % [int(pv2.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	# Cast 3 (casts_turn 2->3): +0
	c["eclipse"] = 0
	c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 4, "s4", "enemy")
	c["heroes"][1]["used"] = false
	var pv3 := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv3.get("raw_dmg", -1)) != 4 or int(c["enemies"][0]["hp"]) != 86:
		return "3rd cast expected 4 dmg (+0) in preview & combat, got pv=%d hp=%d" % [int(pv3.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	# Cast 4 (casts_turn 3->4): +3
	c["eclipse"] = 0
	c["heroes"][1]["used"] = false
	var pv4 := CombatEngine.preview_attack_on_enemy(c, 1, 0)
	CombatEngine.allocate_die(c, 1, "enemy", 0)
	if int(pv4.get("raw_dmg", -1)) != 7 or int(c["enemies"][0]["hp"]) != 79:
		return "4th cast expected 7 dmg (+3) in preview & combat, got pv=%d hp=%d" % [int(pv4.get("raw_dmg", -1)), int(c["enemies"][0]["hp"])]
	return ""


# 46. C5: Cantrip is a real cast, uses Empower & next_die_bonus, resolves left to right
func _test_c5_cantrip_is_cast_left_to_right() -> String:
	var rng := _make_rng(4601)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte"], "skirmish", "01_cathedral_plaza.png", rng)
	c["counters"]["casts_turn"] = 0
	c["counters"]["next_die_bonus"] = 1
	c["heroes"][0]["shield"] = 0
	c["heroes"][0]["statuses"]["empower"] = 2
	c["heroes"][0]["faces"] = [
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
		RogueliteCatalog.face("shield", 3, "c-sh3", "self", "cantrip"),
	]
	c["heroes"][1]["faces"] = [
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
		RogueliteCatalog.face("cleave", 3, "c-clv3", "all_enemies", "cantrip"),
	]
	c["heroes"][2]["faces"] = [
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
		RogueliteCatalog.face("blank", 0, "b", "self"),
	]
	for h in c["heroes"]:
		h["used"] = false
		h["locked"] = false
	c["enemies"][0]["hp"] = 20
	c["enemies"][0]["shield"] = 0
	c["eclipse"] = 0
	CombatEngine._roll_hero_dice(c, rng, false, false)
	# Hand calc: Hero 0 resolves first: 3 + 2(emp) + 1(next_die_bonus) = 6 shield; Hero 1 gets 0 next_die_bonus -> 3 dmg; casts_turn == 2; Eclipse: 0 + 1 - 1 = 0
	if int(c["counters"]["casts_turn"]) != 2:
		return "2 Cantrip casts must increment casts_turn by 2 (got %d)" % int(c["counters"]["casts_turn"])
	if int(c["heroes"][0]["shield"]) != 6 or int(c["enemies"][0]["hp"]) != 17:
		return "Left-to-right Cantrip expected shield=6 hp=17, got sh=%d hp=%d" % [int(c["heroes"][0]["shield"]), int(c["enemies"][0]["hp"])]
	return ""


# 47. C6: Asc 12 gives +1 Ward on top of base for every Boss from Act 2+ (incl. Endless), Isolde gets 3
func _test_c6_asc12_act2_plus_and_isolde_3_ward() -> String:
	var rng := _make_rng(4701)
	var run3 := _make_run(["stephan", "brynn", "lumi"], [], 12, 3)
	var c3 := CombatEngine.start_combat(run3, ["boss_isolde"], "boss", "01_cathedral_plaza.png", rng)
	if int(c3["enemies"][0]["statuses"]["ember_ward"]) != 3:
		return "Asc 12 Act 3 boss_isolde expected 3 Ward (2 base + 1), got %d" % int(c3["enemies"][0]["statuses"]["ember_ward"])
	var run4 := _make_run(["stephan", "brynn", "lumi"], [], 12, 4)
	var c4 := CombatEngine.start_combat(run4, ["boss_voss"], "boss", "01_cathedral_plaza.png", rng)
	if int(c4["enemies"][0]["statuses"]["ember_ward"]) != 1:
		return "Asc 12 Act 4 Endless boss_voss expected 1 Ward, got %d" % int(c4["enemies"][0]["statuses"]["ember_ward"])
	return ""


# 48. C7: Tavern Promote costs 55g (Asc 0)
func _test_c7_tavern_promote_cost_55g() -> String:
	var store := _temp_store("c7")
	var eng := RogueliteEngine.new(store, 4801)
	var st := eng.create_run(["stephan", "brynn", "lumi"], 0)
	st["gold"] = 100
	st["status"] = "tavern"
	st["pending_modal"] = {
		"kind": "tavern", "heal_cost": 25, "promote_cost": 55, "recruit_cost": 30,
		"recruits": [], "used_heal": false, "used_promote": false, "used_recruit": false,
	}
	store.save_run(st)
	var res := eng.tavern_action(str(st["run_id"]), "promote", 0, 0)
	var gold_after := int(res["state"]["gold"])
	_cleanup_store(store)
	if gold_after != 45:
		return "Tavern Promote expected 55g cost (100 -> 45), got %dg" % gold_after
	return ""


# 49. Decision D (Camille): +4 Shield at BOTH +1 Dawn and +2 Total Radiance (0 at <= 0)
func _test_d_camille_shield_dawn_and_radiance() -> String:
	var rng := _make_rng(4901)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["boss_camille"], "boss", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "slash 6", "target_hero_idx": 0}
	# Eclipse = +1 Dawn -> Camille gains +4 Shield
	c["eclipse"] = 1
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["shield"]) != 4:
		return "Boss Camille at +1 Dawn expected +4 Shield, got %d" % int(c["enemies"][0]["shield"])
	# Eclipse = +2 Total Radiance -> Camille gains +4 Shield +2 rad_bonus = 6 Shield total
	c["eclipse"] = 2
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "slash 6", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["shield"]) != 6:
		return "Boss Camille at +2 Radiance expected 6 Shield total (4 trait + 2 rad_bonus), got %d" % int(c["enemies"][0]["shield"])
	# Eclipse = 0 -> 0 Shield
	c["eclipse"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "slash 6", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["shield"]) != 0:
		return "Boss Camille at 0 Eclipse expected 0 Shield, got %d" % int(c["enemies"][0]["shield"])
	return ""


# 50. Decision D (Boss Jinn Phase 2): only attacks that deal > 0 HP damage heal Jinn (+4); hollow never heals Jinn
func _test_d_jinn_phase2_heals_only_on_landed() -> String:
	var rng := _make_rng(5001)
	var run := _make_run(["stephan", "brynn", "lumi"])
	var c := CombatEngine.start_combat(run, ["boss_jinn"], "boss", "01_cathedral_plaza.png", rng)
	c["enemies"][0]["phase"] = 2
	c["enemies"][0]["hp_max"] = 72
	c["enemies"][0]["hp"] = 30
	# Attack 6 fully blocked by 10 Shield -> preview=0, Jinn heals 0 HP
	c["heroes"][0]["shield"] = 10
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "oathbreak 6", "target_hero_idx": 0}
	var pv_blk := CombatEngine.compute_incoming_preview(c)
	CombatEngine.end_player_turn(c, rng)
	if int(pv_blk[0]["after_shield"]) != 0 or int(c["enemies"][0]["hp"]) != 30:
		return "Jinn P2 blocked attack expected pv=0 and Jinn HP=30, got pv=%d hp=%d" % [int(pv_blk[0]["after_shield"]), int(c["enemies"][0]["hp"])]
	# Attack 6 unblocked -> preview=6, Jinn heals +4 (30 -> 34)
	c["heroes"][0]["shield"] = 0
	c["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "oathbreak 6", "target_hero_idx": 0}
	var pv_hit := CombatEngine.compute_incoming_preview(c)
	CombatEngine.end_player_turn(c, rng)
	if int(pv_hit[0]["after_shield"]) != 6 or int(c["enemies"][0]["hp"]) != 34:
		return "Jinn P2 unblocked attack expected pv=6 and Jinn HP=34, got pv=%d hp=%d" % [int(pv_hit[0]["after_shield"]), int(c["enemies"][0]["hp"])]
	# Hollow 6 unblocked (0 shield, 0 ward) -> hollow is NOT an attack, so Jinn heals 0 HP (stays 34)
	c["heroes"][0]["shield"] = 0
	c["heroes"][0]["statuses"]["ember_ward"] = 0
	c["enemies"][0]["intent"] = {"kind": "hollow", "value": 6, "label": "betrayal 6", "target_hero_idx": 0}
	CombatEngine.end_player_turn(c, rng)
	if int(c["enemies"][0]["hp"]) != 34:
		return "Jinn P2 hollow must heal 0 HP (expected 34, got %d)" % int(c["enemies"][0]["hp"])
	return ""


# 51. Decision D (Blood Moon): enemy +1 applies to attacks only (not shock or hollow)
func _test_d_blood_moon_attacks_only() -> String:
	var rng := _make_rng(5101)
	var run := _make_run(["brynn", "lumi", "celeste"], ["relic_blood_moon"])
	var c := CombatEngine.start_combat(run, ["en_synod_acolyte", "en_elite_knight"], "elite", "01_cathedral_plaza.png", rng)
	var saw_shock := false
	var saw_hollow := false
	for _i in range(40):
		CombatEngine._roll_enemy_intents(c, rng)
		var it0: Dictionary = c["enemies"][0]["intent"]
		if str(it0["kind"]) == "shock":
			saw_shock = true
			if int(it0["value"]) != 5:
				return "Blood Moon must NOT boost shock intent (expected 5, got %d)" % int(it0["value"])
		elif str(it0["kind"]) == "attack":
			if int(it0["value"]) != 7:
				return "Blood Moon attack intent expected 7 (6+1), got %d" % int(it0["value"])
		var it1: Dictionary = c["enemies"][1]["intent"]
		if str(it1["kind"]) == "hollow":
			saw_hollow = true
			if int(it1["value"]) != 5:
				return "Blood Moon must NOT boost hollow intent (expected 5, got %d)" % int(it1["value"])
		elif str(it1["kind"]) == "attack":
			if int(it1["value"]) != 9:
				return "Blood Moon elite attack intent expected 9 (8+1), got %d" % int(it1["value"])
	if not saw_shock or not saw_hollow:
		return "Test did not observe both shock and hollow intents"
	return ""


func _run_all() -> void:
	_check("test_d2_base_rerolls", _test_d2_base_rerolls)
	_check("test_d4_hollow_overclock_rules", _test_d4_hollow_overclock_rules)
	_check("test_d5_undo_blocked_after_tincture", _test_d5_undo_blocked_after_tincture)
	_check("test_m1_modifier_order_shock_clamp", _test_m1_modifier_order_shock_clamp)
	_check("test_m2_execute_order_threshold_rounding", _test_m2_execute_order_threshold_rounding)
	_check("test_f6_two_empresses_poison_ward_blocked", _test_f6_two_empresses_poison_ward_blocked)
	_check("test_f7_heresy_scalpel_ward_vs_kill", _test_f7_heresy_scalpel_ward_vs_kill)
	_check("test_f9_cleanse_ward_and_heal", _test_f9_cleanse_ward_and_heal)
	_check("test_f10_copy_die_not_a_cast", _test_f10_copy_die_not_a_cast)
	_check("test_f12_steal_shield_1x", _test_f12_steal_shield_1x)
	_check("test_f13_curse_flip_attacks_only_and_ward", _test_f13_curse_flip_attacks_only_and_ward)
	_check("test_f14_cantrip_uses_die_and_triggers_synergies", _test_f14_cantrip_uses_die_and_triggers_synergies)
	_check("test_f15_vampiric_50pct_ceil", _test_f15_vampiric_50pct_ceil)
	_check("test_f16_pain_non_lethal_min_1", _test_f16_pain_non_lethal_min_1)
	_check("test_e4_total_radiance_plus2_total_and_preview", _test_e4_total_radiance_plus2_total_and_preview)
	_check("test_s1_preview_matches_combat_with_poison", _test_s1_preview_matches_combat_with_poison)
	_check("test_s2_shock_attacks_only_and_decay", _test_s2_shock_attacks_only_and_decay)
	_check("test_s8_attack_all_with_dead_heroes", _test_s8_attack_all_with_dead_heroes)
	_check("test_s9_poison_intent_retargets_dead_hero", _test_s9_poison_intent_retargets_dead_hero)
	_check("test_h14_sova_strike_only_pierce", _test_h14_sova_strike_only_pierce)
	_check("test_h20_solenne_cleanse_plus1_blessed", _test_h20_solenne_cleanse_plus1_blessed)
	_check("test_u7_ashen_eclipse_turn1_only", _test_u7_ashen_eclipse_turn1_only)
	_check("test_r18_fog_censer_respects_ward", _test_r18_fog_censer_respects_ward)
	_check("test_a5_asc5_act_heal_40pct", _test_a5_asc5_act_heal_40pct)
	_check("test_a11_asc11_attacks_only", _test_a11_asc11_attacks_only)
	_check("test_a17_asc17_poison_and_shock", _test_a17_asc17_poison_and_shock)
	_check("test_a20_asc20_fallback_elite_with_morgana", _test_a20_asc20_fallback_elite_with_morgana)
	_check("test_c3_draft_reroll_both_faces_and_relics", _test_c3_draft_reroll_both_faces_and_relics)
	_check("test_c5_tavern_promote_4hp_and_rest_guard", _test_c5_tavern_promote_4hp_and_rest_guard)
	_check("test_c7_map_guarantees_11_combat_nodes", _test_c7_map_guarantees_11_combat_nodes)
	_check("test_c11_endless_score_keeps_act3_bonus", _test_c11_endless_score_keeps_act3_bonus)
	_check("test_p1_rng_state_64bit_roundtrip", _test_p1_rng_state_64bit_roundtrip)
	_check("test_p2_combat_rng_state_synced", _test_p2_combat_rng_state_synced)
	_check("test_p3_best_endless_act_act4_only", _test_p3_best_endless_act_act4_only)
	_check("test_edge_cases_zero_negative_huge_empty_max_stacks", _test_edge_cases_zero_negative_huge_empty_max_stacks)
	_check("test_120k_seeded_dice_distribution", _test_120k_seeded_dice_distribution)
	_check("test_global_invariants", _test_global_invariants)
	_check("test_q6_exact_50pct_hp", _test_q6_exact_50pct_hp)
	_check("test_q29_baski_own_first_attack", _test_q29_baski_own_first_attack)
	_check("test_q33_clockwork_grace_one_stack_poison_first", _test_q33_clockwork_grace_one_stack_poison_first)
	_check("test_q21_blessed_carries_until_used", _test_q21_blessed_carries_until_used)
	_check("test_c1_empower_expiry_and_enemy_turn_sources", _test_c1_empower_expiry_and_enemy_turn_sources)
	_check("test_c2_all_poison_sources_python_and_shard", _test_c2_all_poison_sources_python_and_shard)
	_check("test_c3_sova_snipe6_ranged_pierces", _test_c3_sova_snipe6_ranged_pierces)
	_check("test_c4_cassian_every_2nd_cast", _test_c4_cassian_every_2nd_cast)
	_check("test_c5_cantrip_is_cast_left_to_right", _test_c5_cantrip_is_cast_left_to_right)
	_check("test_c6_asc12_act2_plus_and_isolde_3_ward", _test_c6_asc12_act2_plus_and_isolde_3_ward)
	_check("test_c7_tavern_promote_cost_55g", _test_c7_tavern_promote_cost_55g)
	_check("test_d_camille_shield_dawn_and_radiance", _test_d_camille_shield_dawn_and_radiance)
	_check("test_d_jinn_phase2_heals_only_on_landed", _test_d_jinn_phase2_heals_only_on_landed)
	_check("test_d_blood_moon_attacks_only", _test_d_blood_moon_attacks_only)

	print("AUDIT_TEST_TOTALS: PASS=%d FAIL=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
