class_name PoskiEngine
extends RefCounted

## Standalone Pure-GDScript Game Orchestrator for POSKI.
## Unifies Roll-First Fate Dice Pool, 4-Act Story-Led Chronicle (16 Nights),
## Multi-Round Dual-Track Boss Showdowns, Companion Dice Powers, Clocks, Perks,
## Quartermaster Shop/Rest (exploit-free), and Local JSON SaveStore CRUD.

var store: SaveStore
var _rng: RandomNumberGenerator


func _init(save_store: SaveStore = null, seed_val: int = 0) -> void:
	store = save_store if save_store != null else SaveStore.new()
	_rng = RandomNumberGenerator.new()
	if seed_val != 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()


func create_new_run(player_name: String, dragon_name: String, class_id: String, mode: String = "chronicle", abilities_in: Dictionary = {}) -> Dictionary:
	var cls: Dictionary = PoskiCatalog.CLASSES.get(class_id, PoskiCatalog.CLASSES["oathspeaker"])
	var abilities: Dictionary = abilities_in.duplicate() if not abilities_in.is_empty() else {
		"STR": 10, "DEX": 12, "CON": 13, "INT": 14, "WIS": 12, "CHA": 15,
	}
	for ab_key in (cls["bonuses"] as Dictionary).keys():
		abilities[ab_key] = int(abilities.get(ab_key, 10)) + int(cls["bonuses"][ab_key])

	var inv: Array = ["item_lantern", "item_health_vial"]
	var start_item: String = str(cls["starting_item"])
	if not inv.has(start_item):
		inv.append(start_item)

	var save_id: String = "save_%d_%d" % [Time.get_ticks_msec(), _rng.randi_range(1000, 99999)]
	var clean_mode: String = "ironman" if mode == "ironman" else "chronicle"

	var state := {
		"save_id": save_id,
		"mode": clean_mode,
		"status": "active",
		"defeat_reason": null,
		"day": 1,
		"is_night": true,
		"current_act": 1,
		"current_district": "hearth_tavern",
		"current_twist_id": "blood_moon",
		"player": {
			"name": player_name.strip_edges() if not player_name.strip_edges().is_empty() else "Kaelia",
			"dragon_name": dragon_name.strip_edges() if not dragon_name.strip_edges().is_empty() else "Cinder",
			"class_id": str(cls["id"]),
			"level": 1,
			"xp": 0,
			"gold": 45,
			"hp": int(cls["hp_max"]),
			"hp_max": int(cls["hp_max"]),
			"resolve": int(cls["resolve_max"]),
			"resolve_max": int(cls["resolve_max"]),
			"abilities": abilities,
			"proficiencies": (cls["proficiencies"] as Array).duplicate(),
			"statuses": ["status_ember_ward"],
			"perks": [],
			"pending_perk_choices": [],
			"class_power_used": false,
		},
		"party": ["feathered_armor"],
		"active_party": ["feathered_armor"],
		"companion_powers_used": {},
		"inventory": inv,
		"affinity": {"feathered_armor": 2},
		"bond_clocks": {"feathered_armor": 1},
		"factions": {"academy": 0, "emerald_empire": 0, "crimson_court": -1, "resistance": 2},
		"flags": {},
		"clocks": {"morgana_forgetting": 0, "blood_eclipse": 1},
		"story_clocks": [],
		"threat_clocks": [],
		"quests": [],
		"history": [],
		"active_boss": null,
		"dice_pool": [],
		"preserved_die": null,
		"temp_armor": 0,
		"temp_ward": false,
		"temp_riposte_ready": false,
		"lantern_shield_used": false,
		"shadow_split_used": false,
		"rested_tonight": false,
		"used_slots_tonight": [],
		"last_outcome": null,
		"current_node": null,
	}

	ChronicleContent.init_act_clocks(state, 1)
	state["current_node"] = ChronicleContent.build_night_node(state, _rng)
	_begin_night_pool(state)
	_append_history(state, str(state["current_node"]["speaker_name"]), str(state["current_node"]["text"]))
	store.save_state(state)
	return state


func _begin_night_pool(state: Dictionary, reset_night_limits: bool = true) -> void:
	var player: Dictionary = state["player"]
	player["class_power_used"] = false
	state["companion_powers_used"] = {}
	state["temp_armor"] = 2 if (player["perks"] as Array).has("perk_iron_lungs") else 0
	state["temp_ward"] = false
	state["temp_riposte_ready"] = false
	state["lantern_shield_used"] = false
	state["shadow_split_used"] = false
	if reset_night_limits:
		state["rested_tonight"] = false
		state["used_slots_tonight"] = []
	state["dice_pool"] = DicePool.roll_night_pool(state, _rng)
	state["preserved_die"] = null


func allocate_die(save_id: String, die_idx: int, slot_id: String) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has already ended"}

	var pool: Array = state.get("dice_pool", [])
	if die_idx < 0 or die_idx >= pool.size():
		return {"ok": false, "error": "Invalid die index"}
	var die: Dictionary = pool[die_idx]
	if bool(die.get("spent", false)):
		return {"ok": false, "error": "Die already spent tonight"}

	var node: Dictionary = state.get("current_node", {})
	var slot: Dictionary = {}
	var slot_idx: int = -1
	var choices: Array = node.get("choices", [])
	for i in range(choices.size()):
		if str(choices[i].get("id", "")) == slot_id:
			slot = choices[i]
			slot_idx = i
			break
	if slot_idx < 0:
		return {"ok": false, "error": "Unknown action slot: " + slot_id}

	var ev: Dictionary = DicePool.evaluate_slot(die, slot, state)
	if not bool(ev.get("valid", false)):
		return {"ok": false, "error": str(ev.get("reason", "Cannot allocate die here"))}

	# Spend die (boss_counter stays retryable if you failed, locking ONLY when countered == true!)
	die["spent"] = true
	var skind_alloc: String = str(slot.get("slot_kind", "standard"))
	if not bool(slot.get("repeatable", false)) and skind_alloc != "boss_counter":
		slot["used_tonight"] = true
		var used_list: Array = state.get("used_slots_tonight", [])
		if not used_list.has(slot_id):
			used_list.append(slot_id)
		state["used_slots_tonight"] = used_list
	if bool(state.get("temp_riposte_ready", false)) and (int(ev.get("boss_break", 0)) > 0 or bool(ev.get("countered", false))):
		state["temp_riposte_ready"] = false

	var player: Dictionary = state["player"]
	var tier: String = str(ev["tier"])

	# Apply Gold & XP
	player["gold"] = maxi(0, int(player["gold"]) + int(ev.get("gold_delta", 0)))
	_grant_xp(state, int(ev.get("xp_delta", 0)))

	# Apply HP & Resolve (respecting temp_ward, temp_armor, and Lantern Ember Ward shield!)
	var hp_d: int = int(ev.get("hp_delta", 0))
	var res_d: int = int(ev.get("resolve_delta", 0))
	if hp_d < 0 or res_d < 0:
		if bool(state.get("temp_ward", false)):
			state["temp_ward"] = false
			hp_d = maxi(0, hp_d)
			res_d = maxi(0, res_d)
		elif hp_d < 0:
			var armor: int = int(state.get("temp_armor", 0))
			var blocked: int = mini(armor, absi(hp_d))
			state["temp_armor"] = armor - blocked
			hp_d += blocked
	player["hp"] = clampi(int(player["hp"]) + hp_d, 0, int(player["hp_max"]))
	player["resolve"] = clampi(int(player["resolve"]) + res_d, 0, int(player["resolve_max"]))
	state["temp_armor"] = int(state.get("temp_armor", 0)) + int(ev.get("armor_delta", 0))

	# Lantern shields Ember Ward from the first Complication each night!
	if tier == "complication":
		if (state["inventory"] as Array).has("item_lantern") and not bool(state.get("lantern_shield_used", false)):
			state["lantern_shield_used"] = true
		elif int(player["resolve"]) <= 8:
			if not (player["statuses"] as Array).has("status_hollowed"):
				(player["statuses"] as Array).append("status_hollowed")
			(player["statuses"] as Array).erase("status_ember_ward")

	# Shadow Momentum perk: first Breakthrough each night refunds a fresh 3 Ember die!
	if tier == "breakthrough" and (player["perks"] as Array).has("perk_shadow_split") and not bool(state.get("shadow_split_used", false)):
		state["shadow_split_used"] = true
		pool.append({"id": DicePool.next_die_id(pool), "value": 3, "kind": "ember", "spent": false})

	var logs: Array = ["[die %d] %s -> %s" % [int(die["value"]), str(slot["text"]), str(ev["summary"])]]

	# Boss Showdown slot effects
	var boss: Variant = state.get("active_boss", null)
	if boss != null and typeof(boss) == TYPE_DICTIONARY and not (boss as Dictionary).is_empty():
		var bdict: Dictionary = boss as Dictionary
		if str(slot.get("slot_kind", "")) == "boss_counter" and bool(ev.get("countered", false)):
			var i_idx: int = int(slot.get("intent_index", 0))
			var intents: Array = bdict.get("intents", [])
			if i_idx >= 0 and i_idx < intents.size():
				intents[i_idx]["countered"] = true
				slot["badge"] = "COUNTERED"
				slot["used_tonight"] = true
		if int(ev.get("boss_break", 0)) > 0:
			bdict["break_progress"] = mini(int(bdict["break_max"]), int(bdict["break_progress"]) + int(ev["boss_break"]))
		if int(ev.get("boss_truth", 0)) > 0:
			bdict["truth_progress"] = mini(int(bdict["truth_max"]), int(bdict["truth_progress"]) + int(ev["boss_truth"]))
		bdict["resolve"] = maxi(0, int(bdict["break_max"]) - int(bdict["break_progress"]))
		# Refresh boss node badges & check immediate Boss Victory!
		var boss_res: String = BossDuelEngine.check_boss_outcome(bdict)
		if not boss_res.is_empty():
			_complete_boss_victory(state, bdict, boss_res)
			if str(state.get("status", "active")) == "active":
				state["last_outcome"] = {"tier": "breakthrough", "raw_die": int(die["value"]), "effective": int(ev["effective_value"]), "summary": "Boss %s!" % boss_res}
			store.save_state(state)
			return {"ok": true, "state": state, "outcome": state["last_outcome"]}
		else:
			state["current_node"] = BossDuelEngine.build_boss_node(bdict, state, logs[0])
	else:
		# Normal Night: Story Clocks, Threat Clocks, Recruits, Flags, Factions
		var ticks: int = int(ev.get("clock_ticks", 0))
		if ticks > 0:
			var cid: String = str(slot.get("clock_id", ""))
			if not cid.is_empty():
				var c_res: Dictionary = ClockSystem.advance_story_clock(state, cid, ticks)
				if bool(c_res.get("completed_now", false)):
					logs.append("Clock completed: %s!" % str(c_res["clock"]["title"]))
				_refresh_clock_badges(state)
			var tid: String = str(slot.get("threat_id", ""))
			if not tid.is_empty():
				var t_res: Dictionary = ClockSystem.reduce_threat_clock(state, tid, ticks)
				if bool(t_res.get("defused", false)):
					logs.append("Threat defused: %s!" % str(t_res["threat"]["title"]))
				_refresh_clock_badges(state)

		if tier != "complication":
			var rec: String = str(slot.get("recruit", ""))
			if not rec.is_empty():
				_recruit_companion(state, rec)
			var rec2: String = str(slot.get("also_recruit", ""))
			if not rec2.is_empty():
				_recruit_companion(state, rec2)
			var sflag: String = str(slot.get("set_flag", ""))
			if not sflag.is_empty():
				state["flags"][sflag] = true
			var dist_fac: String = PoskiCatalog.district_faction_id(str(state["current_district"]))
			state["factions"][dist_fac] = int(state["factions"].get(dist_fac, 0)) + (1 if tier == "breakthrough" else 0)

	_append_history(state, str(player["name"]), " | ".join(logs))

	if _check_defeat(state):
		store.save_state(state)
		return {"ok": true, "state": state, "outcome": ev}

	state["last_outcome"] = {
		"tier": tier,
		"raw_die": int(die["value"]),
		"effective": int(ev["effective_value"]),
		"skill": str(slot.get("skill", "") if slot.get("skill") != null else "fate"),
		"summary": str(ev["summary"]),
	}
	store.save_state(state)
	return {"ok": true, "state": state, "outcome": state["last_outcome"]}


func use_class_power(save_id: String, die_idx: int) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}
	var player: Dictionary = state["player"]
	if bool(player.get("class_power_used", false)):
		return {"ok": false, "error": "Class power already used tonight"}
	var cls: Dictionary = PoskiCatalog.CLASSES.get(str(player["class_id"]), PoskiCatalog.CLASSES["oathspeaker"])
	var op: String = str(cls["power"]["op"])
	var res: Dictionary = DicePool.apply_manipulation(state, op, die_idx, _rng)
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": str(res.get("msg", "Cannot use power"))}
	player["class_power_used"] = true
	_append_history(state, str(cls["power"]["name"]), str(res["msg"]))
	_check_defeat(state)
	store.save_state(state)
	return {"ok": true, "state": state, "msg": str(res["msg"])}


func use_companion_power(save_id: String, companion_id: String, die_idx: int) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}
	if not (state.get("active_party", []) as Array).has(companion_id):
		return {"ok": false, "error": "Companion not in active party"}
	var used_map: Dictionary = state.get("companion_powers_used", {})
	if bool(used_map.get(companion_id, false)):
		return {"ok": false, "error": "Companion power already used tonight"}
	if used_map.size() >= 3:
		return {"ok": false, "error": "Maximum 3 companion powers per night reached"}
	var cmeta: Dictionary = PoskiCatalog.CHARACTERS.get(companion_id, {})
	if not cmeta.has("power"):
		return {"ok": false, "error": "No dice power for this character"}
	var op: String = str(cmeta["power"]["op"])
	var res: Dictionary = DicePool.apply_manipulation(state, op, die_idx, _rng)
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": str(res.get("msg", "Cannot use companion power"))}
	used_map[companion_id] = true
	state["companion_powers_used"] = used_map
	ClockSystem.advance_bond_clock(state, companion_id, 1)
	_append_history(state, PoskiCatalog.get_character_name(companion_id), str(res["msg"]))

	var boss: Variant = state.get("active_boss", null)
	if boss != null and typeof(boss) == TYPE_DICTIONARY and not (boss as Dictionary).is_empty():
		var br: String = BossDuelEngine.check_boss_outcome(boss as Dictionary)
		if not br.is_empty():
			_complete_boss_victory(state, boss as Dictionary, br)
		else:
			state["current_node"] = BossDuelEngine.build_boss_node(boss as Dictionary, state, str(res["msg"]))
	else:
		_refresh_clock_badges(state)

	_check_defeat(state)
	store.save_state(state)
	return {"ok": true, "state": state, "msg": str(res["msg"])}


func push_resolve(save_id: String, die_idx: int) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}
	var res: Dictionary = DicePool.apply_manipulation(state, "push_boost", die_idx, _rng)
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": str(res.get("msg", "Cannot push resolve"))}
	_append_history(state, "Push Resolve", str(res["msg"]))
	store.save_state(state)
	return {"ok": true, "state": state, "msg": str(res["msg"])}


func end_night(save_id: String, preserve_die_idx: int = -1) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}

	# Boss Showdown round end!
	var boss: Variant = state.get("active_boss", null)
	if boss != null and typeof(boss) == TYPE_DICTIONARY and not (boss as Dictionary).is_empty():
		var bdict: Dictionary = boss as Dictionary
		var r_res: Dictionary = BossDuelEngine.resolve_boss_round_end(bdict, state)
		_append_history(state, str(bdict["boss_name"]), str(r_res["summary"]))
		if _check_defeat(state):
			store.save_state(state)
			return {"ok": true, "state": state}
		_begin_night_pool(state)
		state["current_node"] = BossDuelEngine.build_boss_node(bdict, state, str(r_res["summary"]))
		store.save_state(state)
		return {"ok": true, "state": state}

	# Morgana's Preservation passive (carry 1 unspent die if Morgana is in party & not lost)
	if not bool(state["flags"].get("morgana_lost", false)) and (state["party"] as Array).has("feathered_armor"):
		var pool: Array = state.get("dice_pool", [])
		if preserve_die_idx >= 0 and preserve_die_idx < pool.size() and not bool(pool[preserve_die_idx]["spent"]):
			state["preserved_die"] = (pool[preserve_die_idx] as Dictionary).duplicate(true)
		else:
			# Auto-preserve highest unspent die if player didn't pick one explicitly
			var best_d: Dictionary = {}
			for d in pool:
				if not bool(d["spent"]) and int(d["value"]) > int(best_d.get("value", 0)):
					best_d = d
			if not best_d.is_empty():
				state["preserved_die"] = best_d.duplicate(true)

	# Midnight threat ticks
	var mid_events: Array = ClockSystem.process_midnight_ticks(state, false)
	for ev_s in mid_events:
		_append_history(state, "Midnight", str(ev_s))
	if _check_defeat(state):
		store.save_state(state)
		return {"ok": true, "state": state}

	# Advance Night!
	state["day"] = int(state["day"]) + 1
	state["is_night"] = true
	var day_num: int = int(state["day"])
	var act: int = int(state["current_act"])
	state["clocks"]["blood_eclipse"] = clampi(day_num, 1, 16)

	# Trigger Act Climax Boss Showdown every 4th Night (Nights 4, 8, 12, 16)!
	if day_num >= act * 4:
		var boss_id: String = ChronicleContent.choose_act_boss(state, act)
		var new_boss: Dictionary = BossDuelEngine.start_boss_duel(boss_id, state)
		state["active_boss"] = new_boss
		state["current_district"] = str(BossDuelEngine.BOSS_SPECS[boss_id]["district"])
		_begin_night_pool(state)
		state["current_node"] = BossDuelEngine.build_boss_node(new_boss, state)
		_append_history(state, str(new_boss["boss_name"]), str(state["current_node"]["text"]))
	else:
		var note: String = " ".join(mid_events) if not mid_events.is_empty() else ""
		_begin_night_pool(state)
		state["current_node"] = ChronicleContent.build_night_node(state, _rng, note)
		_append_history(state, str(state["current_node"]["speaker_name"]), str(state["current_node"]["text"]))

	state["last_outcome"] = null
	store.save_state(state)
	return {"ok": true, "state": state}


func _complete_boss_victory(state: Dictionary, boss: Dictionary, outcome: String) -> void:
	var boss_id: String = str(boss["boss_id"])
	var act: int = int(state["current_act"])
	var player: Dictionary = state["player"]

	state["active_boss"] = null
	state["flags"]["boss_%s_%s" % [boss_id, outcome]] = true
	player["gold"] = int(player["gold"]) + 65
	_grant_xp(state, 100)

	# Recruit redeemable bosses if redeemed (or Voss even when subdued, with lower affinity)
	if outcome == "redeemed" and boss_id in ["alchemist_boss", "gnome_tinkerer", "emerald_sorceress", "jinn"]:
		_recruit_companion(state, boss_id)
		state["affinity"][boss_id] = int(state["affinity"].get(boss_id, 0)) + 3
	elif boss_id == "alchemist_boss":
		_recruit_companion(state, "alchemist_boss")
		state["affinity"]["alchemist_boss"] = -1

	if act >= 4:
		state["status"] = "victory"
		state["last_outcome"] = null
		if not (state["inventory"] as Array).has("item_crimson_crown"):
			(state["inventory"] as Array).append("item_crimson_crown")
		state["current_node"] = ChronicleContent.build_ending_node(state, boss_id, outcome)
		_append_history(state, "Chronicle Complete", str(state["current_node"]["text"]))
		return

	# Advance to Next Act!
	var next_act: int = act + 1
	state["current_act"] = next_act
	state["day"] = int(state["day"]) + 1
	var act_cfg: Dictionary = ChronicleContent.ACT_CLOCKS[next_act]
	state["current_district"] = str(act_cfg["district"])
	ChronicleContent.init_act_clocks(state, next_act)
	_begin_night_pool(state)
	var victory_note: String = "%s %s! (+65g, +100 XP) Act %d begins." % [str(boss["boss_name"]), outcome, next_act]
	state["current_node"] = ChronicleContent.build_night_node(state, _rng, victory_note)
	_append_history(state, "Act %d" % next_act, victory_note)


func travel_district(save_id: String, district_id: String) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}
	if not PoskiCatalog.DISTRICTS.has(district_id):
		return {"ok": false, "error": "Unknown district"}
	if str(state.get("current_district", "")) == district_id:
		return {"ok": false, "error": "Already in " + str(PoskiCatalog.DISTRICTS[district_id]["name"])}
	if state.get("active_boss") != null and typeof(state["active_boss"]) == TYPE_DICTIONARY and not (state["active_boss"] as Dictionary).is_empty():
		return {"ok": false, "error": "Cannot flee during an active Boss Showdown"}

	# Traveling costs lowest unspent die UNLESS player owns Valley Leyline Map or has Sova active!
	var free_travel: bool = (state.get("inventory", []) as Array).has("item_ancient_map") or (state.get("active_party", []) as Array).has("sova")
	if not free_travel:
		var pool: Array = state.get("dice_pool", [])
		var low_idx: int = -1
		var low_val: int = 99
		for i in range(pool.size()):
			if not bool(pool[i].get("spent", false)) and int(pool[i]["value"]) < low_val:
				low_val = int(pool[i]["value"])
				low_idx = i
		if low_idx < 0:
			return {"ok": false, "error": "Need 1 unspent die (or Valley Leyline Map) to travel tonight"}
		pool[low_idx]["spent"] = true

	state["current_district"] = district_id
	var new_node: Dictionary = ChronicleContent.build_night_node(state, _rng, "Arrived at %s." % str(PoskiCatalog.DISTRICTS[district_id]["name"]))
	# Preserve already-used slots tonight so traveling cannot be abused to farm infinite slots!
	var used_list: Array = state.get("used_slots_tonight", [])
	for ch in new_node.get("choices", []):
		if used_list.has(str(ch.get("id", ""))):
			ch["used_tonight"] = true
	state["current_node"] = new_node
	_append_history(state, "Travel", "Traveled to %s%s." % [str(PoskiCatalog.DISTRICTS[district_id]["name"]), " (free via map/scout)" if free_travel else " (-1 die)"])
	store.save_state(state)
	return {"ok": true, "state": state}


func shop_action(save_id: String, action: String, item_id: String = "") -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}
	var player: Dictionary = state["player"]
	var mult: float = compute_shop_price_multiplier(state)

	if action == "rest":
		if state.get("active_boss") != null and typeof(state["active_boss"]) == TYPE_DICTIONARY and not (state["active_boss"] as Dictionary).is_empty():
			return {"ok": false, "error": "Cannot rest during a Boss Showdown"}
		if bool(state.get("rested_tonight", false)):
			return {"ok": false, "error": "Already rested tonight - end night to advance"}
		var price_r: int = int(round(15.0 * mult))
		if int(player["gold"]) < price_r:
			return {"ok": false, "error": "Need %dg to rest" % price_r}
		player["gold"] = int(player["gold"]) - price_r
		player["hp"] = mini(int(player["hp_max"]), int(player["hp"]) + 10)
		player["resolve"] = mini(int(player["resolve_max"]), int(player["resolve"]) + 10)
		state["rested_tonight"] = true
		# Anti-exploit: Rest ALWAYS ticks active Threat Clocks at Midnight and cannot be spammed!
		var rest_events: Array = ClockSystem.process_midnight_ticks(state, true)
		_begin_night_pool(state, false)
		_refresh_clock_badges(state)
		_append_history(state, "Hearth Rest", "Rested (-%dg, +10 HP, +10 Resolve). Active threats ticked!" % price_r)
		for re in rest_events:
			_append_history(state, "Midnight", str(re))
		_check_defeat(state)
		store.save_state(state)
		return {"ok": true, "state": state}

	var found: Dictionary = {}
	for entry in PoskiCatalog.SHOP_STOCK:
		if str(entry["item_id"]) == item_id:
			found = entry
			break
	if found.is_empty():
		return {"ok": false, "error": "Item not in shop stock"}
	var price: int = int(round(float(found["base_price"]) * mult))
	if int(player["gold"]) < price:
		return {"ok": false, "error": "Need %dg (have %dg)" % [price, int(player["gold"])]}
	var meta: Dictionary = PoskiCatalog.ITEMS[item_id]
	if str(meta["category"]) != "consumable" and (state["inventory"] as Array).has(item_id):
		return {"ok": false, "error": "Already own " + str(meta["name"])}
	player["gold"] = int(player["gold"]) - price
	(state["inventory"] as Array).append(item_id)
	_append_history(state, "Quartermaster", "Bought %s for %dg." % [str(meta["name"]), price])
	store.save_state(state)
	return {"ok": true, "state": state}


func use_item(save_id: String, item_id: String) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if str(state.get("status", "active")) != "active":
		return {"ok": false, "error": "Chronicle has ended"}
	var inv: Array = state["inventory"]
	if not inv.has(item_id):
		return {"ok": false, "error": "Item not in inventory"}
	var meta: Dictionary = PoskiCatalog.ITEMS.get(item_id, {})
	if str(meta.get("category", "")) != "consumable":
		return {"ok": false, "error": "Relics are passive and cannot be consumed"}

	var player: Dictionary = state["player"]
	var eff: Dictionary = meta.get("effect", {})
	var mult: float = 1.5 if (player["perks"] as Array).has("perk_voss_anatomy") else 1.0
	if eff.has("hp"):
		player["hp"] = mini(int(player["hp_max"]), int(player["hp"]) + int(round(float(eff["hp"]) * mult)))
	if eff.has("resolve"):
		player["resolve"] = mini(int(player["resolve_max"]), int(player["resolve"]) + int(round(float(eff["resolve"]) * mult)))
	if bool(eff.get("cure_hollowed", false)):
		(player["statuses"] as Array).erase("status_hollowed")
	if eff.has("clock_morgana"):
		ClockSystem.tick_morgana(state, int(eff["clock_morgana"]))
	if eff.has("gold"):
		player["gold"] = int(player["gold"]) + int(eff["gold"])

	if (player["perks"] as Array).has("perk_voss_anatomy") and (eff.has("hp") or eff.has("resolve")):
		state["temp_armor"] = int(state.get("temp_armor", 0)) + 3

	# Alchemist passive: drinking a Vial or Serum spawns a bonus Ember 4 die immediately!
	if str(player["class_id"]) == "alchemist" and (eff.has("hp") or eff.has("resolve")):
		var pool: Array = state.get("dice_pool", [])
		pool.append({"id": DicePool.next_die_id(pool), "value": 4, "kind": "ember", "spent": false})

	inv.erase(item_id)
	_append_history(state, "Item", "Used %s." % str(meta["name"]))
	store.save_state(state)
	return {"ok": true, "state": state}


func pick_perk(save_id: String, perk_id: String) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if not PoskiCatalog.PERKS.has(perk_id):
		return {"ok": false, "error": "Unknown perk"}
	var player: Dictionary = state["player"]
	if (player["perks"] as Array).has(perk_id):
		return {"ok": false, "error": "Perk already owned"}
	(player["perks"] as Array).append(perk_id)
	player["pending_perk_choices"] = []
	if perk_id == "perk_iron_lungs":
		player["hp_max"] = int(player["hp_max"]) + 8
		player["hp"] = mini(int(player["hp_max"]), int(player["hp"]) + 8)
		state["temp_armor"] = int(state.get("temp_armor", 0)) + 2
	elif perk_id == "perk_unbroken_oath":
		player["resolve_max"] = int(player["resolve_max"]) + 8
		player["resolve"] = mini(int(player["resolve_max"]), int(player["resolve"]) + 8)
	_append_history(state, "Level Up", "Unlocked perk: %s." % str(PoskiCatalog.PERKS[perk_id]["name"]))
	store.save_state(state)
	return {"ok": true, "state": state}


func set_active_party(save_id: String, companion_ids: Array) -> Dictionary:
	var state: Dictionary = store.load_state(save_id)
	if state.is_empty():
		return {"ok": false, "error": "Save not found"}
	if state.get("active_boss") != null and typeof(state["active_boss"]) == TYPE_DICTIONARY and not (state["active_boss"] as Dictionary).is_empty():
		return {"ok": false, "error": "Cannot swap active party during a Boss Showdown"}
	var party: Array = state.get("party", [])
	var clean: Array = []
	for cid_raw in companion_ids:
		var cid: String = str(cid_raw)
		if party.has(cid) and not clean.has(cid) and clean.size() < 3:
			clean.append(cid)
	state["active_party"] = clean
	store.save_state(state)
	return {"ok": true, "state": state}


func _recruit_companion(state: Dictionary, cid: String) -> void:
	if not PoskiCatalog.CHARACTERS.has(cid):
		return
	var party: Array = state["party"]
	if not party.has(cid):
		party.append(cid)
		state["affinity"][cid] = int(state["affinity"].get(cid, 0)) + 2
		state["bond_clocks"][cid] = int(state["bond_clocks"].get(cid, 0)) + 1
		var active: Array = state["active_party"]
		if active.size() < 3 and not active.has(cid):
			active.append(cid)


func _grant_xp(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var player: Dictionary = state["player"]
	player["xp"] = int(player["xp"]) + amount
	while int(player["xp"]) >= int(player["level"]) * 100:
		player["xp"] = int(player["xp"]) - int(player["level"]) * 100
		player["level"] = int(player["level"]) + 1
		player["hp_max"] = int(player["hp_max"]) + 4
		player["hp"] = mini(int(player["hp_max"]), int(player["hp"]) + 6)
		player["resolve_max"] = int(player["resolve_max"]) + 2
		player["resolve"] = mini(int(player["resolve_max"]), int(player["resolve"]) + 4)
		# Shuffled 3-card Perk Draft (fixes the old unshuffled unowned[:3] bug!)
		var unowned: Array = []
		for pid in PoskiCatalog.PERKS.keys():
			if not (player["perks"] as Array).has(pid):
				unowned.append(pid)
		if not unowned.is_empty() and (player["pending_perk_choices"] as Array).is_empty():
			var picks: Array = []
			var pool_copy: Array = unowned.duplicate()
			while picks.size() < 3 and not pool_copy.is_empty():
				var idx: int = _rng.randi_range(0, pool_copy.size() - 1)
				picks.append(pool_copy[idx])
				pool_copy.remove_at(idx)
			player["pending_perk_choices"] = picks


static func compute_shop_price_multiplier(state: Dictionary) -> float:
	var dist_fac: String = PoskiCatalog.district_faction_id(str(state.get("current_district", "hearth_tavern")))
	var st: int = int(state.get("factions", {}).get(dist_fac, 0))
	var mult: float = 0.75 if st >= 3 else (1.25 if st <= -3 else 1.0)
	if bool(state.get("flags", {}).get("shop_surcharge", false)):
		mult += 0.20
	if (state.get("player", {}).get("perks", []) as Array).has("perk_gilded_hands"):
		mult *= 0.85
	return clampf(mult, 0.55, 1.50)


func _shop_price_multiplier(state: Dictionary) -> float:
	return compute_shop_price_multiplier(state)


func _refresh_clock_badges(state: Dictionary) -> void:
	var node: Dictionary = state.get("current_node", {})
	for s in node.get("choices", []):
		var cid: String = str(s.get("clock_id", ""))
		var tid: String = str(s.get("threat_id", ""))
		if not cid.is_empty():
			for sc in state.get("story_clocks", []):
				if str(sc["id"]) == cid:
					s["badge"] = "story %d/%d" % [int(sc["progress"]), int(sc["segments"])]
		elif not tid.is_empty():
			for th in state.get("threat_clocks", []):
				if str(th["id"]) == tid:
					s["badge"] = "threat %d/%d" % [int(th["progress"]), int(th["segments"])]
	# Also refresh quest titles
	for q in state.get("quests", []):
		for sc in state.get("story_clocks", []):
			if str(q["id"]) == str(sc["id"]):
				q["title"] = "%s (%d/%d)" % [str(sc["title"]), int(sc["progress"]), int(sc["segments"])]
				q["status"] = str(sc.get("status", "active"))


func _check_defeat(state: Dictionary) -> bool:
	var player: Dictionary = state["player"]
	if int(player["hp"]) <= 0 or int(player["resolve"]) <= 0:
		var reason: String = "fallen" if int(player["hp"]) <= 0 else "hollowed"
		state["status"] = "defeated"
		state["defeat_reason"] = reason
		state["active_boss"] = null
		state["current_node"] = ChronicleContent.build_defeat_node(state, reason)
		_append_history(state, "Defeat", str(state["current_node"]["text"]))
		return true
	return false


func _append_history(state: Dictionary, speaker: String, text: String) -> void:
	var hist: Array = state.get("history", [])
	hist.append({"speaker": speaker, "text": text})
	if hist.size() > 80:
		hist = hist.slice(hist.size() - 80)
	state["history"] = hist
