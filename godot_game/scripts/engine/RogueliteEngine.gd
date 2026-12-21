class_name RogueliteEngine
extends RefCounted

## Master Orchestrator for POSKI's Pure Tactical Portrait-Combat Dice-Allocation Roguelite.
## Drives Standard Runs, Daily Eclipse Seeded Runs (YYYY-MM-DD), Ascension 0-20, 3-Act Map +
## Optional Endless Loop (Act 4+), Combat Turns, Die-Forge, Relic Vaults, Hearth Tavern, & Curios.

var store: MetaStore
var _fixed_seed: int = 0


func _init(custom_store: MetaStore = null, deterministic_seed: int = 0) -> void:
	store = custom_store if custom_store != null else MetaStore.new()
	_fixed_seed = deterministic_seed


func _make_rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


func get_daily_preview(date_str: String = "") -> Dictionary:
	var dstr: String = date_str if not date_str.is_empty() else Time.get_date_string_from_system()
	var prof: Dictionary = store.load_profile()
	var rec: Dictionary = prof.get("daily_records", {}).get(dstr, {})
	return {
		"date": dstr,
		"seed": RogueliteCatalog.daily_seed_for_date(dstr),
		"modifier": RogueliteCatalog.daily_modifier_for_date(dstr),
		"suggested_squad": RogueliteCatalog.daily_squad_for_date(dstr),
		"best_record": rec,
	}


func create_run(hero_ids: Array, ascension: int = 0, is_daily: bool = false, daily_date: String = "") -> Dictionary:
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var clean_ids: Array = []
	for hid_raw in hero_ids:
		var hid: String = str(hid_raw)
		if heroes_cat.has(hid) and not clean_ids.has(hid) and clean_ids.size() < 3:
			clean_ids.append(hid)
	while clean_ids.size() < 3:
		for fallback in RogueliteCatalog.HERO_ORDER:
			if not clean_ids.has(fallback):
				clean_ids.append(fallback)
				break

	var dstr: String = daily_date if not daily_date.is_empty() else Time.get_date_string_from_system()
	var seed_val: int = 0
	if is_daily:
		seed_val = RogueliteCatalog.daily_seed_for_date(dstr)
	elif _fixed_seed != 0:
		seed_val = _fixed_seed
	else:
		seed_val = int(Time.get_unix_time_from_system()) ^ (randi() & 0x7FFFFFFF)

	var rng := _make_rng(seed_val)
	var asc: int = clampi(ascension, 0, 20)
	var daily_mod: Dictionary = RogueliteCatalog.daily_modifier_for_date(dstr) if is_daily else {}
	var dmod_id: String = str(daily_mod.get("id", ""))

	var squad: Array = []
	for hid in clean_ids:
		var tmpl: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		var hp_m: int = int(tmpl["hp_max"])
		if asc >= 13:
			hp_m = maxi(10, hp_m - 2)
		if dmod_id == "mod_glass_eclipse":
			hp_m = maxi(10, int(roundf(float(hp_m) * 0.75)))
		var start_tier: int = 2 if dmod_id == "mod_high_council" else 1
		if start_tier > 1:
			hp_m += 4
		squad.append({
			"id": str(tmpl["id"]),
			"name": str(tmpl["name"]),
			"title": str(tmpl["title"]),
			"role": str(tmpl["role"]),
			"hp": hp_m,
			"hp_max": hp_m,
			"tier": start_tier,
			"passive": tmpl["passive"],
			"faces": (tmpl["faces"] as Array).duplicate(true),
		})

	var relics: Array = []
	if dmod_id == "mod_twin_relics":
		for r in RunMapEngine.roll_relic_offers(relics, 2, rng):
			relics.append(str(r["id"]))
	elif dmod_id == "mod_cursed_tide":
		var leg_pool: Array = []
		for rid in RogueliteCatalog.RELICS.keys():
			if str(RogueliteCatalog.RELICS[rid]["rarity"]) == "legendary":
				leg_pool.append(rid)
		if not leg_pool.is_empty():
			relics.append(leg_pool[rng.randi_range(0, leg_pool.size() - 1)])

	var act_map: Dictionary = RunMapEngine.generate_act_map(1, asc, rng, clean_ids)
	var rid_str: String = "run_%d_%d" % [int(Time.get_unix_time_from_system()), rng.randi_range(1000, 99999)]
	var run_state := {
		"run_id": rid_str,
		"seed": seed_val,
		"rng_state": rng.state,
		"act": 1,
		"current_col": -1,
		"last_node_id": "",
		"ascension": asc,
		"is_daily": is_daily,
		"daily_date": dstr if is_daily else "",
		"daily_modifier": daily_mod,
		"gold": 0 if asc >= 9 else 35,
		"score": 0,
		"combats_won": 0,
		"bosses_defeated": 0,
		"squad": squad,
		"relics": relics,
		"active_duos": RogueliteCatalog.active_duos_for_squad(clean_ids),
		"act_map": act_map,
		"status": "map", # map | combat | reward | forge | vault | tavern | curio | act_victory | victory | defeat
		"combat": {},
		"pending_modal": {},
		"outcome_recorded": false,
		"act3_cleared": false,
	}
	store.save_run(run_state)
	return run_state


func enter_node(run_id: String, node_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty():
		return {"ok": false, "error": "Run not found"}
	if str(st.get("status", "")) != "map":
		return {"ok": false, "error": "Finish current encounter first"}
	var reachable: Array = RunMapEngine.reachable_node_ids(st)
	if not reachable.has(node_id):
		return {"ok": false, "error": "Node not reachable from current path"}
	var node: Dictionary = RunMapEngine.find_node(st["act_map"], node_id)
	if node.is_empty():
		return {"ok": false, "error": "Node not found"}

	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	st["last_node_id"] = node_id
	st["current_col"] = int(node["col"])
	var ntype: String = str(node["type"])

	if ntype in ["skirmish", "elite", "boss"]:
		st["combat"] = CombatEngine.start_combat(st, node["enemies"], ntype, str(node["bg"]), rng)
		st["status"] = "combat"
		st["pending_modal"] = {}
	elif ntype == "forge":
		node["cleared"] = true
		st["status"] = "forge"
		st["pending_modal"] = {
			"kind": "forge",
			"bg": str(node["bg"]),
			"offers": RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng),
		}
	elif ntype == "vault":
		node["cleared"] = true
		var bonus_g: int = 20 if (st["relics"] as Array).has("relic_skeleton_key") else 0
		st["gold"] = int(st["gold"]) + bonus_g
		st["status"] = "vault"
		st["pending_modal"] = {
			"kind": "vault",
			"bg": str(node["bg"]),
			"offers": RunMapEngine.roll_relic_offers(st["relics"], 3, rng),
			"vault_key_gold": bonus_g,
		}
	elif ntype == "tavern":
		node["cleared"] = true
		var dmod_id: String = str(st.get("daily_modifier", {}).get("id", ""))
		var asc_tax: int = 20 if int(st["ascension"]) >= 6 else 0
		var prom_cost: int = int(roundf(float(40 + asc_tax) * (0.5 if dmod_id == "mod_gilded_hunt" else 1.0)))
		var heal_cost: int = 20 + asc_tax
		st["status"] = "tavern"
		st["pending_modal"] = {
			"kind": "tavern",
			"bg": str(node["bg"]),
			"heal_cost": heal_cost,
			"promote_cost": prom_cost,
			"recruits": RunMapEngine.roll_tavern_recruits(st["squad"], 3, rng),
			"used_heal": false,
			"used_promote": false,
			"used_recruit": false,
		}
	elif ntype == "curio":
		node["cleared"] = true
		var c_list: Array = RogueliteCatalog.CURIOS
		var pick_c: Dictionary = (c_list[rng.randi_range(0, c_list.size() - 1)] as Dictionary).duplicate(true)
		st["status"] = "curio"
		st["pending_modal"] = {
			"kind": "curio",
			"curio": pick_c,
		}

	st["rng_state"] = rng.state
	store.save_run(st)
	return {"ok": true, "state": st}


func combat_toggle_lock(run_id: String, hero_idx: int) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "combat":
		return {"ok": false, "error": "Not in combat"}
	var res := CombatEngine.toggle_lock(st["combat"], hero_idx)
	if not bool(res["ok"]):
		return res
	store.save_run(st)
	return {"ok": true, "state": st}


func combat_reroll(run_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "combat":
		return {"ok": false, "error": "Not in combat"}
	var rng := _make_rng(int(st["seed"]))
	var res := CombatEngine.reroll_dice(st["combat"], rng)
	if not bool(res["ok"]):
		return res
	_check_post_combat(st, rng)
	store.save_run(st)
	return {"ok": true, "state": st, "events": st["combat"].get("events", [])}


func combat_allocate(run_id: String, hero_idx: int, target_side: String, target_idx: int) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "combat":
		return {"ok": false, "error": "Not in combat"}
	var res := CombatEngine.allocate_die(st["combat"], hero_idx, target_side, target_idx)
	if not bool(res["ok"]):
		return res
	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	_check_post_combat(st, rng)
	store.save_run(st)
	return {"ok": true, "state": st, "events": st["combat"].get("events", [])}


func combat_undo(run_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "combat":
		return {"ok": false, "error": "Not in combat"}
	var res := CombatEngine.undo_last_action(st["combat"])
	if not bool(res["ok"]):
		return res
	store.save_run(st)
	return {"ok": true, "state": st}


func combat_end_turn(run_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "combat":
		return {"ok": false, "error": "Not in combat"}
	var rng := _make_rng(int(st["seed"]))
	var res := CombatEngine.end_player_turn(st["combat"], rng)
	if not bool(res["ok"]):
		return res
	_check_post_combat(st, rng)
	store.save_run(st)
	return {"ok": true, "state": st, "events": st["combat"].get("events", [])}


func _check_post_combat(st: Dictionary, rng: RandomNumberGenerator) -> void:
	var c: Dictionary = st["combat"]
	var cstat: String = str(c.get("status", "active"))
	if cstat == "active":
		return

	# Sync HP back to squad (revive fallen heroes at 25% HP on victory so 3-hero synergy persists!)
	var relics: Array = st["relics"]
	var asc: int = int(st["ascension"])
	for i in range(mini((st["squad"] as Array).size(), (c["heroes"] as Array).size())):
		var sh: Dictionary = st["squad"][i]
		var ch: Dictionary = c["heroes"][i]
		var hp_val: int = int(ch["hp"])
		if cstat == "victory":
			if hp_val <= 0:
				hp_val = maxi(3, int(roundf(float(sh["hp_max"]) * 0.25)))
			if relics.has("relic_ancient_map"):
				var h_amt: int = 2 if asc >= 15 else 3
				hp_val = mini(int(sh["hp_max"]), hp_val + h_amt)
		sh["hp"] = hp_val

	if cstat == "defeat":
		st["status"] = "defeat"
		st["score"] = _compute_score(st, bool(st.get("act3_cleared", false)))
		if not bool(st.get("outcome_recorded", false)):
			st["outcome_recorded"] = true
			store.record_run_outcome(st, false, false)
		else:
			# Update high score & deepest endless act without double-counting total_runs!
			store.record_run_outcome(st, false, true)
		return

	# Victory!
	var node: Dictionary = RunMapEngine.find_node(st["act_map"], str(st["last_node_id"]))
	if not node.is_empty():
		node["cleared"] = true
	var ntype: String = str(c.get("node_type", "skirmish"))
	st["combats_won"] = int(st["combats_won"]) + 1

	var gold_gain: int = 25 if ntype == "skirmish" else (45 if ntype == "elite" else 80)
	for h in st["squad"]:
		if str(h["id"]) == "kora":
			gold_gain += 10
	if relics.has("relic_thief_lockpick") and int(c["counters"].get("kills_combat", 0)) > 0:
		gold_gain += 15
	if relics.has("relic_skeleton_key"):
		gold_gain += 20
	if str(st.get("daily_modifier", {}).get("id", "")) == "mod_gilded_hunt":
		gold_gain *= 2
	st["gold"] = int(st["gold"]) + gold_gain

	if ntype == "boss":
		st["bosses_defeated"] = int(st["bosses_defeated"]) + 1
		st["score"] = _compute_score(st, int(st["act"]) >= 3)
		if int(st["act"]) == 3 and not bool(st.get("act3_cleared", false)):
			st["act3_cleared"] = true
			if not bool(st.get("outcome_recorded", false)):
				st["outcome_recorded"] = true
				store.record_run_outcome(st, true)
			st["status"] = "act_victory"
			st["pending_modal"] = {
				"kind": "act3_victory",
				"gold_gained": gold_gain,
				"relic_offers": RunMapEngine.roll_relic_offers(st["relics"], 3, rng),
			}
		else:
			if bool(st.get("act3_cleared", false)):
				store.record_run_outcome(st, true, true)
			st["status"] = "act_victory"
			st["pending_modal"] = {
				"kind": "act_clear",
				"gold_gained": gold_gain,
				"relic_offers": RunMapEngine.roll_relic_offers(st["relics"], 3, rng),
			}
	else:
		st["score"] = _compute_score(st, false)
		st["status"] = "reward"
		st["pending_modal"] = {
			"kind": "reward",
			"gold_gained": gold_gain,
			"forge_offers": RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng),
			"relic_offers": RunMapEngine.roll_relic_offers(st["relics"], 2 if ntype == "elite" else 1, rng),
			"bonus_gold": 35,
		}
	st["rng_state"] = rng.state


func _grant_relic(st: Dictionary, relic_id: String) -> void:
	if not RogueliteCatalog.RELICS.has(relic_id):
		return
	if not (st["relics"] as Array).has(relic_id):
		(st["relics"] as Array).append(relic_id)
		if relic_id == "relic_gold_pouch":
			st["gold"] = int(st["gold"]) + 50


func claim_forge_face(run_id: String, offer_idx: int, hero_idx: int, face_slot_idx: int) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty():
		return {"ok": false, "error": "Run not found"}
	if not (str(st.get("status", "")) in ["reward", "forge"]):
		return {"ok": false, "error": "Not in Die-Forge"}
	var pm: Dictionary = st.get("pending_modal", {})
	var offers: Array = pm.get("offers", pm.get("forge_offers", []))
	if offer_idx < 0 or offer_idx >= offers.size():
		return {"ok": false, "error": "Invalid forge offer"}
	var squad: Array = st["squad"]
	if hero_idx < 0 or hero_idx >= squad.size():
		return {"ok": false, "error": "Invalid hero index"}
	if face_slot_idx < 0 or face_slot_idx >= 6:
		return {"ok": false, "error": "Invalid die face slot"}

	var new_face: Dictionary = (offers[offer_idx]["face"] as Dictionary).duplicate(true)
	squad[hero_idx]["faces"][face_slot_idx] = new_face
	st["status"] = "map"
	st["pending_modal"] = {}
	store.save_run(st)
	return {"ok": true, "state": st, "msg": "Forged %s onto %s!" % [str(new_face["label"]), str(squad[hero_idx]["name"])]}


func claim_relic(run_id: String, relic_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty():
		return {"ok": false, "error": "Run not found"}
	var mode: String = str(st.get("status", ""))
	if not (mode in ["reward", "vault", "act_victory"]):
		return {"ok": false, "error": "No relic claim available"}
	var pm: Dictionary = st.get("pending_modal", {})
	if bool(pm.get("relic_claimed", false)):
		return {"ok": false, "error": "Relic already claimed"}
	var allowed: Array = pm.get("offers", pm.get("relic_offers", []))
	var valid_offer := false
	for o in allowed:
		if str(o.get("id", "")) == relic_id:
			valid_offer = true
			break
	if not valid_offer or not RogueliteCatalog.RELICS.has(relic_id):
		return {"ok": false, "error": "Relic not in current offer"}
	_grant_relic(st, relic_id)
	if mode == "act_victory":
		st["pending_modal"]["relic_claimed"] = true
	else:
		st["status"] = "map"
		st["pending_modal"] = {}
	store.save_run(st)
	return {"ok": true, "state": st, "msg": "Claimed %s!" % str(RogueliteCatalog.RELICS[relic_id]["name"])}


func claim_bonus_gold_or_skip(run_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty():
		return {"ok": false, "error": "Run not found"}
	if not (str(st.get("status", "")) in ["reward", "forge", "vault"]):
		return {"ok": false, "error": "Nothing to skip"}
	var pm: Dictionary = st.get("pending_modal", {})
	var bonus: int = int(pm.get("bonus_gold", 0))
	if bonus > 0 and str(st.get("status", "")) == "reward":
		st["gold"] = int(st["gold"]) + bonus
		for h in st["squad"]:
			h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + 4)
	st["status"] = "map"
	st["pending_modal"] = {}
	store.save_run(st)
	return {"ok": true, "state": st}


func tavern_action(run_id: String, action: String, hero_idx: int = 0, recruit_idx: int = 0) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "tavern":
		return {"ok": false, "error": "Not at Hearth Tavern"}
	var pm: Dictionary = st["pending_modal"]
	var squad: Array = st["squad"]

	if action == "leave":
		st["status"] = "map"
		st["pending_modal"] = {}
		store.save_run(st)
		return {"ok": true, "state": st}

	if action == "heal":
		if bool(pm.get("used_heal", false)):
			return {"ok": false, "error": "Already rested here"}
		var cost: int = int(pm.get("heal_cost", 20))
		if int(st["gold"]) < cost:
			return {"ok": false, "error": "Need %dg to rest" % cost}
		st["gold"] = int(st["gold"]) - cost
		for h in squad:
			var add_hp: int = maxi(4, int(roundf(float(h["hp_max"]) * 0.45)))
			h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + add_hp)
		pm["used_heal"] = true
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "Squad healed +45% HP!"}

	if action == "promote":
		if bool(pm.get("used_promote", false)):
			return {"ok": false, "error": "Already promoted a hero here"}
		if hero_idx < 0 or hero_idx >= squad.size():
			return {"ok": false, "error": "Invalid hero"}
		var h: Dictionary = squad[hero_idx]
		if int(h["tier"]) >= 3:
			return {"ok": false, "error": "Hero already at max Tier III"}
		var cost: int = int(pm.get("promote_cost", 40))
		if int(st["gold"]) < cost:
			return {"ok": false, "error": "Need %dg to promote" % cost}
		st["gold"] = int(st["gold"]) - cost
		h["tier"] = int(h["tier"]) + 1
		h["hp_max"] = int(h["hp_max"]) + 4
		h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + 6)
		pm["used_promote"] = true
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "%s promoted to Tier %d (+1 to all dice)!" % [str(h["name"]), int(h["tier"])]}

	if action == "recruit":
		if bool(pm.get("used_recruit", false)):
			return {"ok": false, "error": "Already swapped a hero here"}
		var recruits: Array = pm.get("recruits", [])
		if recruit_idx < 0 or recruit_idx >= recruits.size() or hero_idx < 0 or hero_idx >= squad.size():
			return {"ok": false, "error": "Invalid recruit or slot"}
		var tmpl: Dictionary = (recruits[recruit_idx] as Dictionary).duplicate(true)
		var old_tier: int = int(squad[hero_idx]["tier"])
		var hp_m: int = int(tmpl["hp_max"])
		if int(st["ascension"]) >= 13:
			hp_m = maxi(10, hp_m - 2)
		if str(st.get("daily_modifier", {}).get("id", "")) == "mod_glass_eclipse":
			hp_m = maxi(10, int(roundf(float(hp_m) * 0.75)))
		hp_m += (old_tier - 1) * 4
		squad[hero_idx] = {
			"id": str(tmpl["id"]),
			"name": str(tmpl["name"]),
			"title": str(tmpl["title"]),
			"role": str(tmpl["role"]),
			"hp": hp_m,
			"hp_max": hp_m,
			"tier": old_tier,
			"passive": tmpl["passive"],
			"faces": (tmpl["faces"] as Array).duplicate(true),
		}
		var new_ids: Array = []
		for hh in squad:
			new_ids.append(str(hh["id"]))
		st["active_duos"] = RogueliteCatalog.active_duos_for_squad(new_ids)
		pm["used_recruit"] = true
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "%s joined your squad!" % str(tmpl["name"])}

	return {"ok": false, "error": "Unknown tavern action"}


func resolve_curio(run_id: String, choice_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "curio":
		return {"ok": false, "error": "Not in curio event"}
	var curio: Dictionary = st["pending_modal"].get("curio", {})
	var chosen: Dictionary = {}
	for ch in curio.get("choices", []):
		if str(ch["id"]) == choice_id:
			chosen = ch
			break
	if chosen.is_empty():
		return {"ok": false, "error": "Invalid curio choice"}

	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	var op: String = str(chosen["op"])
	var msg: String = "Curio resolved."
	var squad: Array = st["squad"]

	if op == "hp_for_relic":
		for h in squad:
			h["hp"] = maxi(1, int(h["hp"]) - 5)
		var ro := RunMapEngine.roll_relic_offers(st["relics"], 1, rng)
		if not ro.is_empty():
			_grant_relic(st, str(ro[0]["id"]))
			msg = "Claimed %s!" % str(ro[0]["name"])
	elif op == "gain_gold_55":
		st["gold"] = int(st["gold"]) + 55
		msg = "Gained +55 Gold!"
	elif op == "gain_gold_45":
		st["gold"] = int(st["gold"]) + 45
		msg = "Gained +45 Gold!"
	elif op == "heal_all_4":
		for h in squad:
			h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + 4)
		msg = "All heroes healed +4 HP."
	elif op == "promote_lead":
		if int(squad[0]["tier"]) >= 3:
			return {"ok": false, "error": "Lead hero already max Tier III"}
		if int(st["gold"]) < 30:
			return {"ok": false, "error": "Need 30g"}
		st["gold"] = int(st["gold"]) - 30
		squad[0]["tier"] = int(squad[0]["tier"]) + 1
		squad[0]["hp_max"] = int(squad[0]["hp_max"]) + 4
		squad[0]["hp"] = mini(int(squad[0]["hp_max"]), int(squad[0]["hp"]) + 4)
		msg = "%s tempered to Tier %d!" % [str(squad[0]["name"]), int(squad[0]["tier"])]
	elif op == "open_forge":
		st["status"] = "forge"
		st["pending_modal"] = {
			"kind": "forge",
			"bg": str(curio.get("bg", "35_blacksmith_forge.png")),
			"offers": RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng),
		}
		st["rng_state"] = rng.state
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "Choose a die face to forge!"}
	elif op == "buy_relic_45":
		if int(st["gold"]) < 45:
			return {"ok": false, "error": "Need 45g"}
		st["gold"] = int(st["gold"]) - 45
		var ro2 := RunMapEngine.roll_relic_offers(st["relics"], 1, rng)
		if not ro2.is_empty():
			_grant_relic(st, str(ro2[0]["id"]))
			msg = "Claimed %s!" % str(ro2[0]["name"])
	elif op == "heal_half":
		for h in squad:
			h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + int(roundf(float(h["hp_max"]) * 0.5)))
		msg = "Party restored +50% HP!"
	elif op == "gold_for_hp":
		for h in squad:
			h["hp"] = maxi(1, int(h["hp"]) - 4)
		st["gold"] = int(st["gold"]) + 75
		msg = "Gained +75 Gold!"
	elif op == "pry_chest":
		squad[0]["hp"] = maxi(1, int(squad[0]["hp"]) - 3)
		st["gold"] = int(st["gold"]) + 70
		msg = "Pried open chest for +70 Gold!"
	elif op == "free_relic":
		var ro3 := RunMapEngine.roll_relic_offers(st["relics"], 1, rng)
		if not ro3.is_empty():
			_grant_relic(st, str(ro3[0]["id"]))
			msg = "Found %s!" % str(ro3[0]["name"])
	elif op == "max_hp_3":
		for h in squad:
			h["hp_max"] = int(h["hp_max"]) + 3
			h["hp"] = int(h["hp"]) + 3
		msg = "All heroes gained +3 Max HP!"

	st["rng_state"] = rng.state
	st["status"] = "map"
	st["pending_modal"] = {}
	store.save_run(st)
	return {"ok": true, "state": st, "msg": msg}


func advance_after_boss(run_id: String, continue_endless: bool = false) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "act_victory":
		return {"ok": false, "error": "Not awaiting act transition"}
	var cur_act: int = int(st["act"])
	if cur_act == 3 and not continue_endless:
		st["status"] = "victory"
		st["score"] = _compute_score(st, true)
		store.save_run(st)
		return {"ok": true, "state": st}

	# Advance to next Act (Act 2, Act 3, or Endless Act 4+)
	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	var heal_pct: float = 0.50 if int(st["ascension"]) >= 5 else 0.65
	for h in st["squad"]:
		h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + int(roundf(float(h["hp_max"]) * heal_pct)))
	st["act"] = cur_act + 1
	st["current_col"] = -1
	st["last_node_id"] = ""
	var cur_squad_ids: Array = []
	for sh in st["squad"]:
		cur_squad_ids.append(str(sh["id"]))
	st["act_map"] = RunMapEngine.generate_act_map(int(st["act"]), int(st["ascension"]), rng, cur_squad_ids)
	st["status"] = "map"
	st["pending_modal"] = {}
	st["rng_state"] = rng.state
	store.save_run(st)
	return {"ok": true, "state": st}


func _compute_score(st: Dictionary, won_act3: bool) -> int:
	var base: int = int(st.get("combats_won", 0)) * 50 + int(st.get("bosses_defeated", 0)) * 200
	base += (st.get("relics", []) as Array).size() * 35 + int(st.get("gold", 0))
	if won_act3:
		base += 500
	var asc_mult: float = 1.0 + float(int(st.get("ascension", 0))) * 0.10
	return int(roundf(float(base) * asc_mult))
