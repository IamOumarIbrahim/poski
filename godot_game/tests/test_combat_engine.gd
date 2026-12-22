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

	# 6. steal_shield when en.shield > 0: strips stolen = mini(en.shield, val), grants stolen (1x) shield, 0 HP dmg
	css["enemies"][0]["shield"] = 3
	var ss_en_hp1: int = int(css["enemies"][0]["hp"])
	var ss_h_sh1: int = int(css["heroes"][0]["shield"])
	css["heroes"][0]["used"] = false
	css["heroes"][0]["rolled_face"] = RogueliteCatalog.face("steal_shield", 5, "steal 5", "enemy")
	var ss_res1 := CombatEngine.allocate_die(css, 0, "enemy", 0)
	if not bool(ss_res1["ok"]) or int(css["enemies"][0]["shield"]) != 0 or int(css["heroes"][0]["shield"]) != ss_h_sh1 + 3 or int(css["enemies"][0]["hp"]) != ss_en_hp1:
		return "steal_shield on shielded enemy must strip 3, grant 3 (1x) shield, and deal 0 HP dmg! (en_sh=%d h_sh=%d->%d hp=%d->%d)" % [int(css["enemies"][0]["shield"]), ss_h_sh1, int(css["heroes"][0]["shield"]), ss_en_hp1, int(css["enemies"][0]["hp"])]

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

	# 11. Exhaustive Buff & Math Proof
	var math_run := {
		"act": 1, "ascension": 0,
		"relics": [],
		"squad": [
			{"id": "mc_default", "name": "Kaelia", "role": "striker", "hp": 22, "hp_max": 22, "tier": 1, "faces": heroes_cat["mc_default"]["faces"].duplicate(true)},
			{"id": "sova", "name": "Sova", "role": "striker", "hp": 20, "hp_max": 20, "tier": 1, "faces": heroes_cat["sova"]["faces"].duplicate(true)},
			{"id": "lumi", "name": "Lumi", "role": "arcanist", "hp": 20, "hp_max": 20, "tier": 1, "faces": heroes_cat["lumi"]["faces"].duplicate(true)},
		],
	}

	# 11a. empower (+3) on strike, cleave, execute(<50%), shield, heal, poison, cleanse, empower->empower chaining, consumption & preservation
	var emp_cases := [
		{"kind": "strike", "base": 6, "kw": "", "target": "enemy", "expect": 9},
		{"kind": "cleave", "base": 3, "kw": "", "target": "all_enemies", "expect": 6},
		{"kind": "execute", "base": 4, "kw": "", "target": "enemy", "expect": 14},
		{"kind": "shield", "base": 4, "kw": "", "target": "ally", "expect": 7},
		{"kind": "heal", "base": 4, "kw": "", "target": "ally", "expect": 7},
		{"kind": "poison", "base": 3, "kw": "", "target": "enemy", "expect": 6},
		{"kind": "cleanse", "base": 3, "kw": "", "target": "ally", "expect": 6},
	]
	for ec in emp_cases:
		var cm := CombatEngine.start_combat(math_run, ["en_alley_cutthroat", "en_iron_deserter"], "skirmish", "01_cathedral_street.png", rng)
		cm["eclipse"] = 0
		cm["heroes"][0]["statuses"]["empower"] = 3
		cm["heroes"][0]["used"] = false
		cm["heroes"][0]["rolled_face"] = RogueliteCatalog.face(str(ec["kind"]), int(ec["base"]), "test", str(ec["target"]), str(ec["kw"]))
		cm["heroes"][1]["hp"] = 5
		cm["heroes"][1]["shield"] = 0
		for ei in range(2):
			cm["enemies"][ei]["hp"] = 50
			cm["enemies"][ei]["hp_max"] = 50
			cm["enemies"][ei]["shield"] = 0
			cm["enemies"][ei]["statuses"]["poison"] = 0
			cm["enemies"][ei]["statuses"]["ember_ward"] = 0
		if str(ec["kind"]) == "execute":
			cm["enemies"][0]["hp"] = 20 # 40% <= 50% threshold
			var pv := CombatEngine.preview_attack_on_enemy(cm, 0, 0)
			if int(pv.get("hp_dmg", -1)) != int(ec["expect"]):
				return "empower execute preview expected %d, got %d" % [int(ec["expect"]), int(pv.get("hp_dmg", -1))]
		var hp0_e0: int = int(cm["enemies"][0]["hp"])
		var hp0_e1: int = int(cm["enemies"][1]["hp"])
		var sh0_h1: int = int(cm["heroes"][1]["shield"])
		var hp0_h1: int = int(cm["heroes"][1]["hp"])
		var t_type := "enemy" if str(ec["target"]) in ["enemy", "all_enemies"] else "ally"
		var t_idx := 0 if t_type == "enemy" else 1
		var res := CombatEngine.allocate_die(cm, 0, t_type, t_idx)
		if not bool(res["ok"]):
			return "empower case %s failed allocation: %s" % [str(ec["kind"]), str(res.get("error", ""))]
		if int(cm["heroes"][0]["statuses"].get("empower", -1)) != 0:
			return "empower was not consumed to 0 after casting %s" % str(ec["kind"])
		match str(ec["kind"]):
			"strike", "execute":
				if hp0_e0 - int(cm["enemies"][0]["hp"]) != int(ec["expect"]):
					return "empower %s dmg mismatch: expected %d, got %d" % [str(ec["kind"]), int(ec["expect"]), hp0_e0 - int(cm["enemies"][0]["hp"])]
			"cleave":
				if hp0_e0 - int(cm["enemies"][0]["hp"]) != int(ec["expect"]) or hp0_e1 - int(cm["enemies"][1]["hp"]) != int(ec["expect"]):
					return "empower cleave dmg mismatch"
			"shield":
				if int(cm["heroes"][1]["shield"]) - sh0_h1 != int(ec["expect"]):
					return "empower shield mismatch: expected %d, got %d" % [int(ec["expect"]), int(cm["heroes"][1]["shield"]) - sh0_h1]
			"heal", "cleanse":
				if int(cm["heroes"][1]["hp"]) - hp0_h1 != int(ec["expect"]):
					return "empower %s heal mismatch: expected %d, got %d" % [str(ec["kind"]), int(ec["expect"]), int(cm["heroes"][1]["hp"]) - hp0_h1]
			"poison":
				if int(cm["enemies"][0]["statuses"].get("poison", 0)) != int(ec["expect"]):
					return "empower poison mismatch: expected %d, got %d" % [int(ec["expect"]), int(cm["enemies"][0]["statuses"].get("poison", 0))]

	# 11b. empower -> empower chaining (2 + 3 = +5), reroll/copy_die preservation, cantrip shield consumption
	var cm_chain := CombatEngine.start_combat(math_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	cm_chain["eclipse"] = 0
	cm_chain["heroes"][0]["statuses"]["empower"] = 3
	cm_chain["heroes"][0]["used"] = false
	cm_chain["heroes"][0]["rolled_face"] = RogueliteCatalog.face("empower", 2, "emp 2", "ally")
	CombatEngine.allocate_die(cm_chain, 0, "ally", 1)
	if int(cm_chain["heroes"][1]["statuses"].get("empower", 0)) != 5 or int(cm_chain["heroes"][0]["statuses"].get("empower", -1)) != 0:
		return "empower -> empower chaining failed!"
	cm_chain["heroes"][1]["used"] = false
	cm_chain["heroes"][1]["rolled_face"] = RogueliteCatalog.face("reroll", 1, "reroll 1", "self")
	CombatEngine.allocate_die(cm_chain, 1, "self", 1)
	if int(cm_chain["heroes"][1]["statuses"].get("empower", 0)) != 5:
		return "reroll should preserve empower on hero!"
	cm_chain["heroes"][1]["used"] = false
	cm_chain["heroes"][1]["rolled_face"] = RogueliteCatalog.face("copy_die", 0, "echo", "ally")
	cm_chain["heroes"][2]["rolled_face"] = RogueliteCatalog.face("strike", 4, "strike 4", "enemy")
	CombatEngine.allocate_die(cm_chain, 1, "ally", 2)
	if int(cm_chain["heroes"][1]["statuses"].get("empower", 0)) != 5:
		return "copy_die should preserve empower until copied face is cast!"
	cm_chain["heroes"][2]["statuses"]["empower"] = 3
	cm_chain["heroes"][2]["shield"] = 0
	cm_chain["heroes"][2]["used"] = false
	cm_chain["heroes"][2]["rolled_face"] = RogueliteCatalog.face("shield", 4, "cantrip ward", "self", "cantrip")
	CombatEngine._trigger_cantrip(cm_chain, cm_chain["heroes"][2], cm_chain["heroes"][2]["rolled_face"], false)
	if int(cm_chain["heroes"][2]["shield"]) != 7 or int(cm_chain["heroes"][2]["statuses"].get("empower", -1)) != 0:
		return "cantrip shield did not apply or consume empower!"

	# 11c. blessed (+1, x2 with elder_arcanist) & blessed_carry when granted to already-used hero
	var bless_run := math_run.duplicate(true)
	bless_run["squad"][2] = {"id": "elder_arcanist", "name": "Master Tori", "role": "arcanist", "hp": 22, "hp_max": 22, "tier": 1, "faces": heroes_cat["elder_arcanist"]["faces"].duplicate(true)}
	bless_run["squad"][1] = {"id": "eclipse_light", "name": "Dawn", "role": "arcanist", "hp": 22, "hp_max": 22, "tier": 1, "faces": heroes_cat["eclipse_light"]["faces"].duplicate(true)}
	var cbl := CombatEngine.start_combat(bless_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	cbl["eclipse"] = 0
	cbl["heroes"][0]["used"] = true # already spent this turn
	cbl["heroes"][1]["used"] = false
	cbl["heroes"][1]["rolled_face"] = RogueliteCatalog.face("heal", 4, "dawn heal", "ally")
	cbl["heroes"][0]["hp"] = 10
	CombatEngine.allocate_die(cbl, 1, "ally", 0)
	if int(cbl["heroes"][0]["statuses"].get("blessed", 0)) != 1 or not bool(cbl["heroes"][0].get("blessed_carry", false)):
		return "eclipse_light heal on used hero did not set blessed + blessed_carry!"
	cbl["heroes"][2]["statuses"]["blessed"] = 1 # unused this turn -> should expire at end_player_turn
	CombatEngine.end_player_turn(cbl, rng)
	if int(cbl["heroes"][0]["statuses"].get("blessed", 0)) != 1:
		return "blessed_carry hero lost blessed before rolling next turn!"
	if int(cbl["heroes"][2]["statuses"].get("blessed", -1)) != 0:
		return "non-carried blessed should clear at end_player_turn!"
	var base_rf := RogueliteCatalog.face("strike", 5, "s5", "enemy")
	if CombatEngine._effective_face_value(cbl, cbl["heroes"][0], base_rf) != 7:
		return "elder_arcanist x2 blessed should give +2 (5 -> 7)!"

	# 11d. Relics & Total Eclipse scope checks
	var rel_run := math_run.duplicate(true)
	rel_run["relics"] = ["relic_crimson_crown", "relic_blood_moon", "relic_signet_ring", "relic_vitality_vial", "relic_emerald_shard", "relic_academy_crest", "relic_blessed_bell", "relic_rebel_banner"]
	var cr := CombatEngine.start_combat(rel_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	cr["eclipse"] = 0
	var h0: Dictionary = cr["heroes"][0]
	h0["hp"] = int(h0["hp_max"])
	h0["statuses"]["blessed"] = 0
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("strike", 4, "s4", "enemy")) != 7:
		return "crimson_crown (+1) + blood_moon (+2) should make strike 4 -> 7"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("cleave", 3, "c3", "all_enemies")) != 6:
		return "crimson_crown (+1) + blood_moon (+2) should make cleave 3 -> 6"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("execute", 4, "x4", "enemy")) != 4:
		return "crimson_crown/blood_moon must NOT buff execute!"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("shock", 2, "sh2", "enemy")) != 2:
		return "crimson_crown/blood_moon must NOT buff shock!"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("shield", 4, "sh", "ally")) != 6:
		return "relic_signet_ring should give +2 shield"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("heal", 4, "hl", "ally")) != 6:
		return "relic_vitality_vial should give +2 heal"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("poison", 3, "ps", "enemy")) != 4:
		return "relic_emerald_shard should give +1 poison"
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("empower", 2, "em", "ally")) != 3:
		return "relic_academy_crest should give +1 empower"
	h0["hp"] = 5 # <= 50% HP -> relic_rebel_banner +2
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("execute", 4, "x4", "enemy")) != 6:
		return "relic_rebel_banner should give +2 below 50% HP"
	cr["eclipse"] = -2
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("execute", 4, "x4", "enemy")) != 9:
		return "Total Umbra (-2) should give +3 to execute"
	cr["eclipse"] = 2
	h0["hp"] = int(h0["hp_max"])
	if CombatEngine._effective_face_value(cr, h0, RogueliteCatalog.face("shield", 4, "sh", "ally")) != 8:
		return "Total Radiance (+2) should give +2 to shield"

	# 11e. preview_attack_on_enemy() exact match for eye_tyrant curse_flip + alchemist_boss
	var et_run := math_run.duplicate(true)
	et_run["squad"][0] = {"id": "eye_tyrant", "name": "Vael", "role": "arcanist", "hp": 22, "hp_max": 22, "tier": 1, "faces": heroes_cat["eye_tyrant"]["faces"].duplicate(true)}
	et_run["squad"][2] = {"id": "alchemist_boss", "name": "Doctor Voss", "role": "arcanist", "hp": 21, "hp_max": 21, "tier": 1, "faces": heroes_cat["alchemist_boss"]["faces"].duplicate(true)}
	var cet := CombatEngine.start_combat(et_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	cet["eclipse"] = 0
	cet["enemies"][0]["hp"] = 30
	cet["enemies"][0]["hp_max"] = 30
	cet["enemies"][0]["shield"] = 2
	cet["enemies"][0]["statuses"]["shock"] = 0
	cet["enemies"][0]["statuses"]["ember_ward"] = 0
	cet["heroes"][0]["used"] = false
	cet["heroes"][0]["rolled_face"] = RogueliteCatalog.face("curse_flip", 3, "unravel 3", "enemy")
	var pv_et := CombatEngine.preview_attack_on_enemy(cet, 0, 0)
	var hp_before_et: int = int(cet["enemies"][0]["hp"])
	CombatEngine.allocate_die(cet, 0, "enemy", 0)
	var actual_hp_lost: int = hp_before_et - int(cet["enemies"][0]["hp"])
	if int(pv_et.get("hp_dmg", -1)) != actual_hp_lost:
		return "preview_attack_on_enemy curse_flip mismatch: preview=%d actual=%d" % [int(pv_et.get("hp_dmg", -1)), actual_hp_lost]

	# 11f. execute above threshold deals 0.75x (rounded, min 1)
	var cex := CombatEngine.start_combat(math_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	cex["eclipse"] = 0
	cex["enemies"][0]["hp"] = 40
	cex["enemies"][0]["hp_max"] = 40
	cex["enemies"][0]["shield"] = 0
	cex["heroes"][0]["statuses"]["empower"] = 3
	cex["heroes"][0]["used"] = false
	cex["heroes"][0]["rolled_face"] = RogueliteCatalog.face("execute", 5, "exec 5", "enemy")
	var pv_ex := CombatEngine.preview_attack_on_enemy(cex, 0, 0)
	if int(pv_ex.get("hp_dmg", -1)) != 6 or bool(pv_ex.get("execute_2x", true)):
		return "execute above 50% preview expected 6 (0.75x of 8), got %s" % str(pv_ex)
	CombatEngine.allocate_die(cex, 0, "enemy", 0)
	if int(cex["enemies"][0]["hp"]) != 34:
		return "execute above 50% expected 6 HP damage (40 -> 34), got %d" % int(cex["enemies"][0]["hp"])

	# 12. Boss Fight Mechanics Proof
	# 12a. Enemy/Boss shock persists into the player's next turn, then clears after that turn
	var cb_shock := CombatEngine.start_combat(math_run, ["boss_vorgath"], "boss", "06_lightning_lab.png", rng)
	cb_shock["enemies"][0]["intent"] = {"kind": "shock", "value": 4, "label": "central gaze 4", "target_hero_idx": 0}
	cb_shock["heroes"][0]["statuses"]["shock"] = 0
	cb_shock["heroes"][0]["statuses"]["ember_ward"] = 0
	cb_shock["heroes"][0]["shield"] = 0
	CombatEngine.end_player_turn(cb_shock, rng)
	if int(cb_shock["heroes"][0]["statuses"].get("shock", 0)) != 1:
		return "Boss shock should persist into the player's next turn (expected 1, got %d)" % int(cb_shock["heroes"][0]["statuses"].get("shock", 0))
	cb_shock["enemies"][0]["intent"] = {"kind": "shield", "value": 5, "label": "guard 5", "target_hero_idx": 0}
	CombatEngine.end_player_turn(cb_shock, rng)
	if int(cb_shock["heroes"][0]["statuses"].get("shock", -1)) != 0:
		return "Hero shock should expire after lasting 1 player turn (expected 0, got %d)" % int(cb_shock["heroes"][0]["statuses"].get("shock", -1))

	# 12b. Solenne Phase 2 immediately boosts current intent +3 and sets phase2_dmg_bonus = 3
	var cb_sol := CombatEngine.start_combat(math_run, ["boss_solenne"], "boss", "07_eclipse_sanctum.png", rng)
	cb_sol["enemies"][0]["hp"] = 35
	cb_sol["enemies"][0]["hp_max"] = 60
	cb_sol["enemies"][0]["shield"] = 0
	cb_sol["enemies"][0]["intent"] = {"kind": "heal_self", "value": 8, "label": "solar halo 8", "target_hero_idx": 0}
	CombatEngine._damage_enemy(cb_sol, cb_sol["enemies"][0], 10, true, 0)
	if int(cb_sol["enemies"][0]["phase"]) != 2 or int(cb_sol["enemies"][0]["phase2_dmg_bonus"]) != 3 or int(cb_sol["enemies"][0]["intent"]["value"]) != 11:
		return "Solenne Phase 2 failed to boost active intent +3 or set phase2_dmg_bonus!"

	# 12c. Jinn Phase 2 does NOT heal on hollow, heals +4 HP on landed attack & Oathbreaker triggers on hollowed blanks
	var cb_jinn := CombatEngine.start_combat(math_run, ["boss_jinn"], "boss", "05_shattered_spire.png", rng)
	cb_jinn["enemies"][0]["phase"] = 2
	cb_jinn["enemies"][0]["hp"] = 20
	cb_jinn["enemies"][0]["hp_max"] = 72
	cb_jinn["enemies"][0]["intent"] = {"kind": "hollow", "value": 8, "label": "betrayal 8", "target_hero_idx": 0}
	CombatEngine._execute_enemy_intent(cb_jinn, 0, 0)
	if int(cb_jinn["enemies"][0]["hp"]) != 20:
		return "Jinn Phase 2 should NOT heal on hollow intent (expected 20, got %d)" % int(cb_jinn["enemies"][0]["hp"])
	cb_jinn["heroes"][0]["shield"] = 0
	cb_jinn["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "label": "oathbreak 6", "target_hero_idx": 0}
	CombatEngine._execute_enemy_intent(cb_jinn, 0, 0)
	if int(cb_jinn["enemies"][0]["hp"]) != 24:
		return "Jinn Phase 2 should heal +4 HP on landed attack (20 -> 24, got %d)" % int(cb_jinn["enemies"][0]["hp"])
	cb_jinn["enemies"][0]["intent"] = {"kind": "attack", "value": 10, "label": "oathbreak 10", "target_hero_idx": 0}
	cb_jinn["heroes"][0]["statuses"]["hollowed"] = 1
	cb_jinn["heroes"][0]["locked"] = false
	cb_jinn["heroes"][0]["used"] = false
	cb_jinn["heroes"][0]["faces"] = [RogueliteCatalog.face("strike", 5, "s5", "enemy")]
	CombatEngine._roll_hero_dice(cb_jinn, rng, false, false)
	if int(cb_jinn["enemies"][0]["intent"]["value"]) != 12:
		return "Jinn Oathbreaker should add +2 attack when a hero rolls a hollowed blank (10 -> 12, got %d)" % int(cb_jinn["enemies"][0]["intent"]["value"])

	return ""
