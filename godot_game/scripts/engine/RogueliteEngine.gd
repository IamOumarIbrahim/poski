class_name RogueliteEngine
extends RefCounted

## Master Orchestrator for POSKI's Pure Tactical Portrait-Combat Dice-Allocation Roguelite.
## Drives Standard Runs, Ascension 0-20, 3-Act Map + Optional Endless Loop (Act 4+),
## Combat Turns, Die-Forge, Relic Vaults, Tinctures, Hearth Tavern, & Curios.

var store: MetaStore
var _fixed_seed: int = 0


func _init(custom_store: MetaStore = null, deterministic_seed: int = 0) -> void:
	store = custom_store if custom_store != null else MetaStore.new()
	_fixed_seed = deterministic_seed


func _make_rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


static func max_hero_tier_for_act(act: int) -> int:
	return 3 if act <= 3 else mini(10, 3 + (act - 3))


func _build_vault_stock(st: Dictionary, rng: RandomNumberGenerator) -> Array:
	var stock: Array = []
	var rolled: Array = RunMapEngine.roll_relic_offers(st["relics"], 3, rng, st.get("shattered_relics", []))
	for r in rolled:
		var item: Dictionary = (r as Dictionary).duplicate(true)
		item["price"] = RogueliteCatalog.relic_price(str(item.get("rarity", "common")))
		item["bought"] = false
		item["is_boon"] = false
		stock.append(item)
	if stock.size() < 3:
		var boons: Array = [
			{"id": "boon_max_hp", "name": "Bloodstone Tonic", "rarity": "rare", "icon": "item_health_vial", "desc": "All heroes gain +4 Max HP and heal +4 HP.", "price": 60, "bought": false, "is_boon": true},
			{"id": "boon_temper_dice", "name": "Astral Whetstone", "rarity": "legendary", "icon": "item_dagger", "desc": "Upgrade +1 value on a random die face for every hero.", "price": 80, "bought": false, "is_boon": true},
			{"id": "boon_full_heal", "name": "Hearth Draught", "rarity": "uncommon", "icon": "item_lantern", "desc": "Restore all 3 heroes to full HP.", "price": 40, "bought": false, "is_boon": true},
		]
		var bi: int = 0
		while stock.size() < 3 and bi < boons.size():
			stock.append((boons[bi] as Dictionary).duplicate(true))
			bi += 1
	return stock


func create_run(hero_ids: Array, ascension: int = 0) -> Dictionary:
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

	var seed_val: int = 0
	if _fixed_seed != 0:
		seed_val = _fixed_seed
	else:
		seed_val = int(Time.get_unix_time_from_system()) ^ (randi() & 0x7FFFFFFF)

	var rng := _make_rng(seed_val)
	var asc: int = clampi(ascension, 0, 20)

	var squad: Array = []
	for hid in clean_ids:
		var tmpl: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		var hp_m: int = int(tmpl["hp_max"])
		if asc >= 13:
			hp_m = maxi(10, hp_m - 2)
		squad.append({
			"id": str(tmpl["id"]),
			"name": str(tmpl["name"]),
			"title": str(tmpl["title"]),
			"role": str(tmpl["role"]),
			"hp": hp_m,
			"hp_max": hp_m,
			"tier": 1,
			"passive": tmpl["passive"],
			"faces": (tmpl["faces"] as Array).duplicate(true),
		})

	var relics: Array = []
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
		"gold": 0 if asc >= 9 else 35,
		"score": 0,
		"combats_won": 0,
		"bosses_defeated": 0,
		"squad": squad,
		"relics": relics,
		"shattered_relics": [],
		"tinctures": [],
		"spurned_heroes": [],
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
			"reroll_cost": 20,
		}
	elif ntype == "vault":
		node["cleared"] = true
		var bonus_g: int = 20 if (st["relics"] as Array).has("relic_skeleton_key") else 0
		st["gold"] = int(st["gold"]) + bonus_g
		st["status"] = "vault"
		st["pending_modal"] = {
			"kind": "vault",
			"bg": str(node["bg"]),
			"offers": _build_vault_stock(st, rng),
			"vault_key_gold": bonus_g,
		}
	elif ntype == "tavern":
		node["cleared"] = true
		var asc_tax: int = 20 if int(st["ascension"]) >= 6 else 0
		var endless_tax: int = maxi(0, int(st["act"]) - 3) * 5
		var prom_cost: int = 55 + asc_tax + endless_tax
		var heal_cost: int = 25 + asc_tax + endless_tax
		var recruit_cost: int = 30 + endless_tax
		st["status"] = "tavern"
		st["pending_modal"] = {
			"kind": "tavern",
			"bg": str(node["bg"]),
			"heal_cost": heal_cost,
			"promote_cost": prom_cost,
			"recruit_cost": recruit_cost,
			"recruits": RunMapEngine.roll_tavern_recruits(st["squad"], 3, rng, st.get("spurned_heroes", [])),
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
	st["rng_state"] = int(st["combat"].get("rng_state", rng.state))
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
	st["rng_state"] = int(st["combat"].get("rng_state", rng.state))
	_check_post_combat(st, rng)
	store.save_run(st)
	return {"ok": true, "state": st, "events": st["combat"].get("events", [])}


func combat_use_tincture(run_id: String, slot_idx: int) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "combat":
		return {"ok": false, "error": "Not in combat"}
	if not st.has("tinctures"):
		st["tinctures"] = []
	var res := CombatEngine.use_tincture(st["combat"], st["tinctures"], slot_idx)
	if not bool(res["ok"]):
		return res
	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	_check_post_combat(st, rng)
	store.save_run(st)
	var tinc_name: String = str((res.get("tincture", {}) as Dictionary).get("name", "Tincture"))
	return {"ok": true, "state": st, "events": st["combat"].get("events", []), "msg": "Used %s!" % tinc_name}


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

	if bool((c.get("counters", {}) as Dictionary).get("straw_charm_shattered", false)):
		(st["relics"] as Array).erase("relic_straw_charm")
		if not st.has("shattered_relics"):
			st["shattered_relics"] = []
		if not (st["shattered_relics"] as Array).has("relic_straw_charm"):
			(st["shattered_relics"] as Array).append("relic_straw_charm")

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
	gold_gain += maxi(0, int(st["act"]) - 3) * 5
	for h in st["squad"]:
		if str(h["id"]) == "kora":
			gold_gain += 10
	if relics.has("relic_thief_lockpick") and int(c["counters"].get("kills_combat", 0)) > 0:
		gold_gain += 15
	if relics.has("relic_skeleton_key"):
		gold_gain += 20

	var redeemed_names: Array = []
	var spurned: Array = st.get("spurned_heroes", [])
	if not st.has("spurned_heroes"):
		st["spurned_heroes"] = spurned
	for en in c.get("enemies", []):
		if bool(en.get("is_revenge_hero", false)):
			var rhid: String = str(en.get("revenge_hero_id", ""))
			spurned.erase(rhid)
			gold_gain += 15
			redeemed_names.append(str(en.get("name", rhid)).split(",")[0])

	st["gold"] = int(st["gold"]) + gold_gain

	if ntype == "boss":
		st["bosses_defeated"] = int(st["bosses_defeated"]) + 1
		st["score"] = _compute_score(st, int(st["act"]) >= 3)
		var boss_relics := RunMapEngine.roll_relic_offers(st["relics"], 3, rng, st.get("shattered_relics", []))
		var endless_trophy: bool = boss_relics.is_empty()
		if endless_trophy:
			st["gold"] = int(st["gold"]) + 100
			for h in st["squad"]:
				h["hp_max"] = int(h["hp_max"]) + 4
				h["hp"] = int(h["hp"]) + 4
		if int(st["act"]) == 3 and not bool(st.get("act3_cleared", false)):
			st["act3_cleared"] = true
			if not bool(st.get("outcome_recorded", false)):
				st["outcome_recorded"] = true
				store.record_run_outcome(st, true)
			st["status"] = "act_victory"
			st["pending_modal"] = {
				"kind": "act3_victory",
				"gold_gained": gold_gain,
				"relic_offers": boss_relics,
				"relic_claimed": endless_trophy,
				"endless_trophy": endless_trophy,
			}
		else:
			if bool(st.get("act3_cleared", false)):
				store.record_run_outcome(st, true, true)
			st["status"] = "act_victory"
			st["pending_modal"] = {
				"kind": "act_clear",
				"gold_gained": gold_gain,
				"relic_offers": boss_relics,
				"relic_claimed": endless_trophy,
				"endless_trophy": endless_trophy,
			}
	else:
		st["score"] = _compute_score(st, bool(st.get("act3_cleared", false)) or int(st.get("act", 1)) >= 4)
		st["status"] = "reward"
		var pm_reward := {
			"kind": "reward",
			"gold_gained": gold_gain,
			"forge_offers": RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng),
			"relic_offers": RunMapEngine.roll_relic_offers(st["relics"], 2, rng, st.get("shattered_relics", [])) if ntype == "elite" else [],
			"bonus_gold": 40 if ntype == "elite" else 25,
			"reroll_cost": 20,
			"redeemed_heroes": redeemed_names,
		}
		if ntype == "elite" and (st.get("tinctures", []) as Array).size() < 3:
			var t_rolled: Array = RunMapEngine.roll_tincture_offers(1, rng)
			if not t_rolled.is_empty():
				var tdrop: Dictionary = (t_rolled[0] as Dictionary).duplicate(true)
				tdrop["bought"] = false
				pm_reward["tincture_drop"] = tdrop
		st["pending_modal"] = pm_reward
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

	if mode == "vault":
		var offers: Array = pm.get("offers", [])
		var found_offer: Dictionary = {}
		for o in offers:
			if str(o.get("id", "")) == relic_id:
				found_offer = o
				break
		if found_offer.is_empty():
			return {"ok": false, "error": "Item not in vault stock"}
		if bool(found_offer.get("bought", false)):
			return {"ok": false, "error": "Item already purchased"}
		var price: int = int(found_offer.get("price", 0))
		if int(st["gold"]) < price:
			return {"ok": false, "error": "Need %dg to buy %s" % [price, str(found_offer.get("name", "item"))]}
		st["gold"] = int(st["gold"]) - price
		var rng := _make_rng(int(st["seed"]))
		rng.state = int(st.get("rng_state", rng.state))
		if bool(found_offer.get("is_boon", false)):
			if relic_id == "boon_max_hp":
				for h in st["squad"]:
					h["hp_max"] = int(h["hp_max"]) + 4
					h["hp"] = int(h["hp"]) + 4
			elif relic_id == "boon_temper_dice":
				for h in st["squad"]:
					var cands: Array = []
					for f in h["faces"]:
						if int(f["value"]) > 0 and not (str(f["kind"]) in ["copy_die", "reroll", "blank"]):
							cands.append(f)
					if not cands.is_empty():
						var f: Dictionary = cands[rng.randi_range(0, cands.size() - 1)]
						var new_val: int = int(f["value"]) + 1
						f["value"] = new_val
						var lbl: String = str(f["label"])
						var parts: PackedStringArray = lbl.split(" ", false)
						if parts.size() > 0 and parts[parts.size() - 1].is_valid_int():
							var prefix_plus: String = "+" if parts[parts.size() - 1].begins_with("+") else ""
							parts[parts.size() - 1] = prefix_plus + str(new_val)
							f["label"] = " ".join(parts)
						else:
							f["label"] = "%s +1" % lbl
			elif relic_id == "boon_full_heal":
				for h in st["squad"]:
					h["hp"] = int(h["hp_max"])
		else:
			if not RogueliteCatalog.RELICS.has(relic_id):
				return {"ok": false, "error": "Relic not in catalog"}
			_grant_relic(st, relic_id)
		found_offer["bought"] = true
		st["status"] = "map"
		st["pending_modal"] = {}
		st["rng_state"] = rng.state
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "Purchased %s (-%dg)!" % [str(found_offer["name"]), price]}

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


func reroll_draft_offers(run_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty():
		return {"ok": false, "error": "Run not found"}
	var mode: String = str(st.get("status", ""))
	if not (mode in ["reward", "forge"]):
		return {"ok": false, "error": "Cannot reroll offers here"}
	var pm: Dictionary = st.get("pending_modal", {})
	var cost: int = int(pm.get("reroll_cost", 20))
	if int(st["gold"]) < cost:
		return {"ok": false, "error": "Need %dg to reroll" % cost}
	st["gold"] = int(st["gold"]) - cost
	pm["reroll_cost"] = cost + 10
	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	if mode == "reward":
		pm["forge_offers"] = RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng)
		var old_relics: Array = pm.get("relic_offers", [])
		if not old_relics.is_empty():
			var old_ids: Array[String] = []
			for r in old_relics:
				old_ids.append(str(r.get("id", "")))
			var new_relics: Array = RunMapEngine.roll_relic_offers(st["relics"], old_relics.size(), rng)
			for _retry in range(5):
				var new_ids: Array[String] = []
				for r in new_relics:
					new_ids.append(str(r.get("id", "")))
				if new_ids != old_ids:
					break
				new_relics = RunMapEngine.roll_relic_offers(st["relics"], old_relics.size(), rng)
			pm["relic_offers"] = new_relics
	elif mode == "forge":
		pm["offers"] = RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng)
	st["rng_state"] = rng.state
	store.save_run(st)
	return {"ok": true, "state": st, "msg": "Offers rerolled (-%dg)!" % cost}


func buy_tincture(run_id: String, tincture_id: String) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty():
		return {"ok": false, "error": "Run not found"}
	var mode: String = str(st.get("status", ""))
	if not (mode in ["vault", "reward"]):
		return {"ok": false, "error": "No tincture available here"}
	var tincs: Array = st.get("tinctures", [])
	st["tinctures"] = tincs
	if tincs.size() >= 3:
		return {"ok": false, "error": "Tincture belt full (max 3)"}
	var pm: Dictionary = st.get("pending_modal", {})

	if mode == "vault":
		var toffers: Array = pm.get("tincture_offers", [])
		var found: Dictionary = {}
		for to in toffers:
			if str(to.get("id", "")) == tincture_id:
				found = to
				break
		if found.is_empty():
			return {"ok": false, "error": "Tincture not in vault stock"}
		if bool(found.get("bought", false)):
			return {"ok": false, "error": "Tincture already purchased"}
		var price: int = int(found.get("price", 20))
		if int(st["gold"]) < price:
			return {"ok": false, "error": "Need %dg to buy %s" % [price, str(found.get("name", "tincture"))]}
		st["gold"] = int(st["gold"]) - price
		found["bought"] = true
		if RogueliteCatalog.TINCTURES.has(tincture_id):
			tincs.append((RogueliteCatalog.TINCTURES[tincture_id] as Dictionary).duplicate(true))
		else:
			tincs.append(found.duplicate(true))
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "Purchased %s (-%dg)!" % [str(found["name"]), price]}

	# mode == "reward" (free claim for tincture_drop)
	var tdrop: Dictionary = pm.get("tincture_drop", {})
	if tdrop.is_empty() or str(tdrop.get("id", "")) != tincture_id:
		return {"ok": false, "error": "Tincture drop not available"}
	if bool(tdrop.get("bought", false)):
		return {"ok": false, "error": "Tincture already claimed"}
	tdrop["bought"] = true
	if RogueliteCatalog.TINCTURES.has(tincture_id):
		tincs.append((RogueliteCatalog.TINCTURES[tincture_id] as Dictionary).duplicate(true))
	else:
		tincs.append(tdrop.duplicate(true))
	store.save_run(st)
	return {"ok": true, "state": st, "msg": "Claimed %s!" % str(tdrop["name"])}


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
		var squad_ids: Array = []
		for sh in squad:
			squad_ids.append(str(sh["id"]))
		var spurned: Array = st.get("spurned_heroes", [])
		st["spurned_heroes"] = spurned
		for rec in pm.get("recruits", []):
			var rid: String = str(rec.get("id", ""))
			if not rid.is_empty() and not squad_ids.has(rid) and not spurned.has(rid):
				spurned.append(rid)
		st["status"] = "map"
		st["pending_modal"] = {}
		store.save_run(st)
		return {"ok": true, "state": st}

	if action == "heal":
		if bool(pm.get("used_heal", false)) or bool(pm.get("used_promote", false)):
			return {"ok": false, "error": "Already used hearth action (rest or promote) here"}
		var any_below_45 := false
		for h in squad:
			var cap_hp: int = maxi(1, int(roundf(float(h["hp_max"]) * 0.45)))
			if int(h["hp"]) < cap_hp:
				any_below_45 = true
				break
		if not any_below_45:
			return {"ok": false, "error": "All heroes are already at or above 45% HP"}
		var cost: int = int(pm.get("heal_cost", 20))
		if int(st["gold"]) < cost:
			return {"ok": false, "error": "Need %dg to rest" % cost}
		st["gold"] = int(st["gold"]) - cost
		for h in squad:
			var cap_hp: int = maxi(1, int(roundf(float(h["hp_max"]) * 0.45)))
			h["hp"] = maxi(int(h["hp"]), cap_hp)
		pm["used_heal"] = true
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "Squad healed up to 45% HP!"}

	if action == "promote":
		if bool(pm.get("used_heal", false)) or bool(pm.get("used_promote", false)):
			return {"ok": false, "error": "Already used hearth action (rest or promote) here"}
		if hero_idx < 0 or hero_idx >= squad.size():
			return {"ok": false, "error": "Invalid hero"}
		var h: Dictionary = squad[hero_idx]
		var max_t: int = max_hero_tier_for_act(int(st["act"]))
		if int(h["tier"]) >= max_t:
			return {"ok": false, "error": "Hero already at max Tier %d for Act %d" % [max_t, int(st["act"])]}
		var cost: int = int(pm.get("promote_cost", 55))
		if int(st["gold"]) < cost:
			return {"ok": false, "error": "Need %dg to promote" % cost}
		st["gold"] = int(st["gold"]) - cost
		h["tier"] = int(h["tier"]) + 1
		h["hp_max"] = int(h["hp_max"]) + 4
		h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + 4)
		pm["used_promote"] = true
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "%s promoted to Tier %d (+1 to all dice)!" % [str(h["name"]), int(h["tier"])]}

	if action == "recruit":
		if bool(pm.get("used_recruit", false)):
			return {"ok": false, "error": "Already swapped a hero here"}
		var rcost: int = int(pm.get("recruit_cost", 30))
		if int(st["gold"]) < rcost:
			return {"ok": false, "error": "Need %dg to recruit" % rcost}
		var recruits: Array = pm.get("recruits", [])
		if recruit_idx < 0 or recruit_idx >= recruits.size() or hero_idx < 0 or hero_idx >= squad.size():
			return {"ok": false, "error": "Invalid recruit or slot"}
		st["gold"] = int(st["gold"]) - rcost
		var tmpl: Dictionary = (recruits[recruit_idx] as Dictionary).duplicate(true)
		var old_tier: int = int(squad[hero_idx]["tier"])
		var hp_m: int = int(tmpl["hp_max"])
		if int(st["ascension"]) >= 13:
			hp_m = maxi(10, hp_m - 2)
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


func _grant_relic_or_endless_fallback(st: Dictionary, rng: RandomNumberGenerator) -> String:
	var ro := RunMapEngine.roll_relic_offers(st["relics"], 1, rng, st.get("shattered_relics", []))
	if not ro.is_empty():
		_grant_relic(st, str(ro[0]["id"]))
		return str(ro[0]["name"])
	st["gold"] = int(st["gold"]) + 60
	for h in st["squad"]:
		h["hp_max"] = int(h["hp_max"]) + 3
		h["hp"] = int(h["hp"]) + 3
	return "+60 gold & +3 max hp (all relics owned)"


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
	var outcome_sfx: String = ""
	var tone: String = "neutral"
	var squad: Array = st["squad"]

	if op == "hp_for_relic":
		for h in squad:
			h["hp"] = maxi(1, int(h["hp"]) - 5)
		msg = "crimson font: -5 hp each, claimed %s!" % _grant_relic_or_endless_fallback(st, rng)
		outcome_sfx = "relic_pickup"
		tone = "positive"
	elif op == "gain_gold_55":
		st["gold"] = int(st["gold"]) + 55
		msg = "smashed the font: +55 gold!"
		outcome_sfx = "coin_pickup"
		tone = "positive"
	elif op == "gain_gold_45":
		st["gold"] = int(st["gold"]) + 45
		msg = "salvaged brass: +45 gold!"
		outcome_sfx = "coin_pickup"
		tone = "positive"
	elif op == "heal_all_4":
		for h in squad:
			h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + 4)
		msg = "all heroes healed +4 hp!"
		outcome_sfx = "tavern_heal"
		tone = "positive"
	elif op == "leave_curio":
		msg = "walked past untouched."
		outcome_sfx = "page"
		tone = "neutral"
	elif op == "promote_lead":
		var max_t: int = max_hero_tier_for_act(int(st["act"]))
		if int(squad[0]["tier"]) >= max_t:
			return {"ok": false, "error": "Lead hero already max Tier %d for Act %d" % [max_t, int(st["act"])]}
		if int(st["gold"]) < 30:
			return {"ok": false, "error": "Need 30g"}
		st["gold"] = int(st["gold"]) - 30
		squad[0]["tier"] = int(squad[0]["tier"]) + 1
		squad[0]["hp_max"] = int(squad[0]["hp_max"]) + 4
		squad[0]["hp"] = mini(int(squad[0]["hp_max"]), int(squad[0]["hp"]) + 4)
		msg = "%s tempered to tier %d (-30 gold, +4 max hp)!" % [str(squad[0]["name"]), int(squad[0]["tier"])]
		outcome_sfx = "nat20"
		tone = "positive"
	elif op == "open_forge":
		st["status"] = "forge"
		st["pending_modal"] = {
			"kind": "forge",
			"bg": str(curio.get("bg", "35_blacksmith_forge.png")),
			"offers": RunMapEngine.roll_forge_offers(int(st["act"]), 3, rng),
			"reroll_cost": 20,
		}
		st["rng_state"] = rng.state
		store.save_run(st)
		return {"ok": true, "state": st, "msg": "the anvil glows: forge a die face!", "sfx": "nat20", "tone": "positive"}
	elif op == "buy_relic_45":
		if int(st["gold"]) < 45:
			return {"ok": false, "error": "Need 45g"}
		st["gold"] = int(st["gold"]) - 45
		msg = "claimed %s (-45 gold)!" % _grant_relic_or_endless_fallback(st, rng)
		outcome_sfx = "relic_pickup"
		tone = "positive"
	elif op == "heal_half":
		for h in squad:
			h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + int(roundf(float(h["hp_max"]) * 0.5)))
		msg = "party restored +50% hp!"
		outcome_sfx = "tavern_heal"
		tone = "positive"
	elif op == "gold_for_hp":
		for h in squad:
			h["hp"] = maxi(1, int(h["hp"]) - 4)
		st["gold"] = int(st["gold"]) + 75
		msg = "blood tithe: +75 gold, -4 hp each!"
		outcome_sfx = "curse_flip"
		tone = "negative"
	elif op == "pry_chest":
		squad[0]["hp"] = maxi(1, int(squad[0]["hp"]) - 3)
		st["gold"] = int(st["gold"]) + 70
		msg = "pried lock: +70 gold, lead -3 hp!"
		outcome_sfx = "coin_pickup"
		tone = "positive"
	elif op == "free_relic":
		msg = "found %s!" % _grant_relic_or_endless_fallback(st, rng)
		outcome_sfx = "relic_pickup"
		tone = "positive"
	elif op == "max_hp_3":
		for h in squad:
			h["hp_max"] = int(h["hp_max"]) + 3
			h["hp"] = int(h["hp"]) + 3
		msg = "all heroes gained +3 max hp!"
		outcome_sfx = "nat20"
		tone = "positive"
	elif op == "tarot_random":
		var roll_t: float = rng.randf()
		if roll_t < 0.25:
			msg = "Tarot revealed: %s!" % _grant_relic_or_endless_fallback(st, rng)
			outcome_sfx = "nat20"
			tone = "positive"
		elif roll_t < 0.45:
			st["gold"] = int(st["gold"]) + 60
			msg = "Tarot of Coin: gained +60 Gold!"
			outcome_sfx = "coin_pickup"
			tone = "positive"
		elif roll_t < 0.65:
			for h in squad:
				h["hp"] = mini(int(h["hp_max"]), int(h["hp"]) + int(roundf(float(h["hp_max"]) * 0.5)))
			msg = "Tarot of Starlight: party healed +50% HP!"
			outcome_sfx = "tavern_heal"
			tone = "positive"
		elif roll_t < 0.80:
			for h in squad:
				h["hp_max"] = int(h["hp_max"]) + 3
				h["hp"] = int(h["hp"]) + 3
			msg = "Tarot of Vitality: all heroes gained +3 Max HP!"
			outcome_sfx = "nat20"
			tone = "positive"
		elif roll_t < 0.90:
			for h in squad:
				h["hp"] = maxi(1, int(h["hp"]) - 4)
			st["gold"] = int(st["gold"]) + 85
			msg = "Eclipsed Tarot: +85 Gold, -4 HP each!"
			outcome_sfx = "curse_flip"
			tone = "negative"
		else:
			squad[0]["hp"] = maxi(1, int(squad[0]["hp"]) - 5)
			st["gold"] = int(st["gold"]) + 25
			msg = "Hollow Tarot: trap! Lead -5 HP, +25 Gold."
			outcome_sfx = "hollowed"
			tone = "negative"
	elif op == "blind_chest":
		var roll_c: float = rng.randf()
		if roll_c < 0.45:
			msg = "Found %s!" % _grant_relic_or_endless_fallback(st, rng)
			outcome_sfx = "relic_pickup"
			tone = "positive"
		elif roll_c < 0.75:
			st["gold"] = int(st["gold"]) + 65
			msg = "Found a hidden pouch (+65 Gold)!"
			outcome_sfx = "coin_pickup"
			tone = "positive"
		else:
			squad[0]["hp"] = maxi(1, int(squad[0]["hp"]) - 5)
			st["gold"] = int(st["gold"]) + 20
			msg = "Mimic needle trap! Lead -5 HP, +20 Gold."
			outcome_sfx = "hollowed"
			tone = "negative"

	st["rng_state"] = rng.state
	st["status"] = "map"
	st["pending_modal"] = {}
	store.save_run(st)
	var out := {"ok": true, "state": st, "msg": msg, "tone": tone}
	if not outcome_sfx.is_empty():
		out["sfx"] = outcome_sfx
	return out


func advance_after_boss(run_id: String, continue_endless: bool = false) -> Dictionary:
	var st: Dictionary = store.load_run(run_id)
	if st.is_empty() or str(st["status"]) != "act_victory":
		return {"ok": false, "error": "Not awaiting act transition"}
	var cur_act: int = int(st["act"])
	if cur_act >= 3 and not continue_endless:
		st["status"] = "victory"
		st["score"] = _compute_score(st, true)
		store.save_run(st)
		return {"ok": true, "state": st}

	# Advance to next Act (Act 2, Act 3, or Endless Act 4+)
	var rng := _make_rng(int(st["seed"]))
	rng.state = int(st.get("rng_state", rng.state))
	var act_floor_pct: float = 0.40 if int(st.get("ascension", 0)) >= 5 else 0.50
	for h in st["squad"]:
		var target_hp: int = maxi(1, int(roundf(float(h["hp_max"]) * act_floor_pct)))
		h["hp"] = maxi(int(h["hp"]), target_hp)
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
	base += maxi(0, int(st.get("act", 1)) - 3) * 300
	if won_act3:
		base += 500
	var asc_mult: float = 1.0 + float(int(st.get("ascension", 0))) * 0.10
	return int(roundf(float(base) * asc_mult))
