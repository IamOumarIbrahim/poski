class_name TestCombatEngine
extends RefCounted

## 1-to-1 V-Model test module for CombatEngine.gd

static func run() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var heroes_cat := RogueliteCatalog.get_heroes()
	var run_st := {
		"act": 1, "ascension": 0,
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

	# 5. steal_shield when en.shield == 0: 0 HP damage, 0 shield gained
	var ss_run := run_st.duplicate(true)
	var css := CombatEngine.start_combat(ss_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	css["enemies"][0]["shield"] = 0
	var ss_en_hp0: int = int(css["enemies"][0]["hp"])
	var ss_h_sh0: int = int(css["heroes"][0]["shield"])
	css["heroes"][0]["used"] = false
	css["heroes"][0]["rolled_face"] = RogueliteCatalog.face("steal_shield", 4, "steal 4", "enemy")
	var ss_res0 := CombatEngine.allocate_die(css, 0, "enemy", 0)
	if not bool(ss_res0["ok"]) or int(css["enemies"][0]["hp"]) != ss_en_hp0 or int(css["heroes"][0]["shield"]) != ss_h_sh0:
		return "steal_shield on 0-shield enemy must deal 0 HP dmg and grant 0 shield!"

	# 6. steal_shield when en.shield > 0: strips stolen = mini(en.shield, val), grants stolen*2 shield, 0 HP dmg
	css["enemies"][0]["shield"] = 3
	var ss_en_hp1: int = int(css["enemies"][0]["hp"])
	var ss_h_sh1: int = int(css["heroes"][0]["shield"])
	css["heroes"][0]["used"] = false
	css["heroes"][0]["rolled_face"] = RogueliteCatalog.face("steal_shield", 5, "steal 5", "enemy")
	var ss_res1 := CombatEngine.allocate_die(css, 0, "enemy", 0)
	if not bool(ss_res1["ok"]) or int(css["enemies"][0]["shield"]) != 0 or int(css["heroes"][0]["shield"]) != ss_h_sh1 + 6 or int(css["enemies"][0]["hp"]) != ss_en_hp1:
		return "steal_shield on shielded enemy must strip 3, grant 6 (2x) shield, and deal 0 HP dmg! (en_sh=%d h_sh=%d->%d hp=%d->%d)" % [int(css["enemies"][0]["shield"]), ss_h_sh1, int(css["heroes"][0]["shield"]), ss_en_hp1, int(css["enemies"][0]["hp"])]

	# 7. Boss Phase II triggers at <= 50% HP on Act bosses
	var p2_run := run_st.duplicate(true)
	var cp2 := CombatEngine.start_combat(p2_run, ["boss_isolde"], "boss", "01_cathedral_street.png", rng)
	var boss_max: int = int(cp2["enemies"][0]["hp_max"])
	cp2["enemies"][0]["shield"] = 0
	cp2["enemies"][0]["hp"] = int(ceil(float(boss_max) * 0.5)) + 2
	cp2["heroes"][0]["used"] = false
	cp2["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "strike 5", "enemy")
	CombatEngine.allocate_die(cp2, 0, "enemy", 0)
	if int(cp2["enemies"][0].get("phase", 1)) != 2 or int(cp2["enemies"][0]["shield"]) < 12:
		return "Boss Phase II did not trigger at <= 50%% HP on boss_isolde (phase=%d, shield=%d)" % [int(cp2["enemies"][0].get("phase", 1)), int(cp2["enemies"][0]["shield"])]

	# 8. Anti-Repeat Enemy Intent AI never repeats consecutive intents when intent_pool.size() >= 2
	var ai_run := run_st.duplicate(true)
	var cai := CombatEngine.start_combat(ai_run, ["en_synod_acolyte"], "skirmish", "01_cathedral_street.png", rng)
	if (cai["enemies"][0]["intents"] as Array).size() >= 2:
		var prev_idx: int = int(cai["enemies"][0].get("last_intent_idx", -1))
		for _turn_i in range(25):
			CombatEngine._roll_enemy_intents(cai, rng)
			var cur_idx: int = int(cai["enemies"][0].get("last_intent_idx", -1))
			if cur_idx == prev_idx:
				return "Anti-Repeat Enemy Intent AI repeated consecutive intent index %d!" % cur_idx
			prev_idx = cur_idx

	# 9. Alchemical Tincture combat effects
	var tinc_run := run_st.duplicate(true)
	var ct := CombatEngine.start_combat(tinc_run, ["en_alley_cutthroat", "en_iron_deserter"], "skirmish", "01_cathedral_street.png", rng)
	var t_belt: Array = [
		RogueliteCatalog.TINCTURES["tinc_hearth_elixir"].duplicate(true),
		RogueliteCatalog.TINCTURES["tinc_iron_ward"].duplicate(true),
		RogueliteCatalog.TINCTURES["tinc_aether_oil"].duplicate(true),
	]
	ct["heroes"][0]["hp"] = 5
	ct["heroes"][0]["statuses"]["poison"] = 3
	var sh_before_tinc: int = int(ct["heroes"][1]["shield"])
	var rr_before_tinc: int = int(ct["rerolls_left"])
	var tr1 := CombatEngine.use_tincture(ct, t_belt, 0) # Hearth Elixir
	if not bool(tr1["ok"]) or int(ct["heroes"][0]["hp"]) != 13 or int(ct["heroes"][0]["statuses"]["poison"]) != 0:
		return "tinc_hearth_elixir did not heal +8 HP and cleanse poison!"
	var tr2 := CombatEngine.use_tincture(ct, t_belt, 0) # Iron Ward (now at idx 0)
	if not bool(tr2["ok"]) or int(ct["heroes"][1]["shield"]) != sh_before_tinc + 7:
		return "tinc_iron_ward did not grant +7 shield to all living heroes!"
	var tr3 := CombatEngine.use_tincture(ct, t_belt, 0) # Aether Oil (now at idx 0)
	if not bool(tr3["ok"]) or int(ct["rerolls_left"]) != rr_before_tinc + 2 or not t_belt.is_empty():
		return "tinc_aether_oil did not grant +2 rerolls!"

	# 10. curse_flip ("steal feather") + shock can reduce enemy intent all the way to 0 and deal 0 HP dmg
	var cf_run := run_st.duplicate(true)
	var ccf := CombatEngine.start_combat(cf_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	ccf["enemies"][0]["hp"] = 30
	ccf["enemies"][0]["hp_max"] = 30
	ccf["enemies"][0]["shield"] = 0
	ccf["enemies"][0]["statuses"]["shock"] = 0
	ccf["enemies"][0]["intent"] = {"kind": "attack", "value": 3, "label": "slash 3", "target_hero_idx": 0}
	ccf["heroes"][0]["used"] = false
	ccf["heroes"][0]["rolled_face"] = RogueliteCatalog.face("curse_flip", 3, "unravel 3", "enemy")
	var cf_res := CombatEngine.allocate_die(ccf, 0, "enemy", 0)
	if not bool(cf_res["ok"]):
		return "curse_flip allocation failed!"
	var cf_eff: int = CombatEngine.effective_enemy_intent_value(ccf, ccf["enemies"][0])
	if cf_eff != 0:
		return "Expected curse_flip + shock on intent 3 to reduce effective intent to 0, got %d" % cf_eff
	if int(ccf["preview"][0]["damage"]) != 0:
		return "Expected 0 preview damage when enemy intent is 0, got %d" % int(ccf["preview"][0]["damage"])
	var hp_before_cf_turn: int = int(ccf["heroes"][0]["hp"])
	CombatEngine.end_player_turn(ccf, rng)
	if int(ccf["heroes"][0]["hp"]) != hp_before_cf_turn:
		return "Expected 0 HP damage from 0-intent enemy, but hero HP dropped from %d to %d" % [hp_before_cf_turn, int(ccf["heroes"][0]["hp"])]

	return ""
