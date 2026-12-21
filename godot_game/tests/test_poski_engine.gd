class_name TestPoskiEngine
extends RefCounted

## 1-to-1 V-Model test module for PoskiEngine.gd:
## Runs a full automated 16-Night playthrough across all 4 Acts + 4 Multi-Round Boss Showdowns
## + Shop/Items/Companion Powers/Level-Up Shuffled Perk Draft + Victory verification!

static func run() -> String:
	var store := SaveStore.new("user://test_saves_engine_sim")
	for existing in store.list_saves():
		store.delete_save(str(existing["save_id"]))

	var eng := PoskiEngine.new(store, 2026)
	var st := eng.create_new_run("Kaelia", "Cinder", "oathspeaker", "chronicle", {"STR": 10, "DEX": 12, "CON": 14, "INT": 14, "WIS": 14, "CHA": 16})
	var sid: String = str(st["save_id"])
	if (st["dice_pool"] as Array).size() < 4:
		return "New run did not roll initial Fate Dice pool"

	# Verify Class Power works once per night and rejects second call
	var cp1 := eng.use_class_power(sid, 0)
	if not bool(cp1["ok"]):
		return "First class power call failed: %s" % str(cp1)
	var cp2 := eng.use_class_power(sid, 0)
	if bool(cp2["ok"]):
		return "Class power should not allow second use in same night"

	# Verify Companion Power (Morgana) works once per night
	var mp1 := eng.use_companion_power(sid, "feathered_armor", 1)
	if not bool(mp1["ok"]):
		return "Morgana companion power failed: %s" % str(mp1)

	# --- REGRESSION SUITE: Exploits & Edge Cases ---
	var reg_st := eng.create_new_run("AuditHero", "Ember", "arcanist", "chronicle", {})
	var reg_sid: String = str(reg_st["save_id"])

	# 1. Rest allowed at most once per night
	reg_st["player"]["gold"] = 120
	store.save_state(reg_st)
	var r1 := eng.shop_action(reg_sid, "rest", "")
	if not bool(r1["ok"]):
		store.delete_save(reg_sid)
		return "First rest on night failed: %s" % str(r1)
	var r2 := eng.shop_action(reg_sid, "rest", "")
	if bool(r2["ok"]):
		store.delete_save(reg_sid)
		return "Infinite rest exploit regression: second rest on same night succeeded!"

	# 2. Travel to current district rejected; travel to other district spends lowest unspent die; Ancient Map makes travel free
	var t_same := eng.travel_district(reg_sid, str(r1["state"]["current_district"]))
	if bool(t_same["ok"]):
		store.delete_save(reg_sid)
		return "Traveling to current district should be rejected"
	var before_unspent: int = 0
	for d_raw in (r1["state"]["dice_pool"] as Array):
		if not bool(d_raw["spent"]):
			before_unspent += 1
	var t_paid := eng.travel_district(reg_sid, "arcane_academy")
	if not bool(t_paid["ok"]):
		store.delete_save(reg_sid)
		return "Paid travel to arcane_academy failed: %s" % str(t_paid)
	var after_unspent: int = 0
	for d_raw in (t_paid["state"]["dice_pool"] as Array):
		if not bool(d_raw["spent"]):
			after_unspent += 1
	if after_unspent != before_unspent - 1:
		store.delete_save(reg_sid)
		return "Paid travel did not spend exactly 1 unspent die (before=%d after=%d)" % [before_unspent, after_unspent]

	# Free travel with Ancient Map
	var map_st: Dictionary = store.load_state(reg_sid)
	(map_st["inventory"] as Array).append("item_ancient_map")
	store.save_state(map_st)
	var t_free := eng.travel_district(reg_sid, "hearth_tavern")
	if not bool(t_free["ok"]):
		store.delete_save(reg_sid)
		return "Free travel with Ancient Map failed: %s" % str(t_free)
	var after_free_unspent: int = 0
	for d_raw in (t_free["state"]["dice_pool"] as Array):
		if not bool(d_raw["spent"]):
			after_free_unspent += 1
	if after_free_unspent != after_unspent:
		store.delete_save(reg_sid)
		return "Ancient Map travel unexpectedly spent a die"

	# 3. Shop price multiplier matches surcharge + perk_gilded_hands
	var shop_st: Dictionary = store.load_state(reg_sid)
	shop_st["flags"]["shop_surcharge"] = true
	(shop_st["player"]["perks"] as Array).append("perk_gilded_hands")
	shop_st["player"]["gold"] = 100
	store.save_state(shop_st)
	var expected_mult: float = PoskiEngine.compute_shop_price_multiplier(shop_st)
	var expected_vial_cost: int = int(roundf(20.0 * expected_mult))
	var buy_res := eng.shop_action(reg_sid, "buy", "item_health_vial")
	if not bool(buy_res["ok"]) or int(buy_res["state"]["player"]["gold"]) != 100 - expected_vial_cost:
		store.delete_save(reg_sid)
		return "Shop price mismatch with compute_shop_price_multiplier"

	# 4. Party swap blocked during boss & failed boss_counter allows retry!
	var boss_st: Dictionary = store.load_state(reg_sid)
	boss_st["party"] = ["feathered_armor", "kora", "jinn", "celeste"]
	boss_st["active_party"] = ["feathered_armor", "kora", "jinn"]
	var b_obj := BossDuelEngine.start_boss_duel("voss", boss_st)
	boss_st["active_boss"] = b_obj
	boss_st["current_node"] = BossDuelEngine.build_boss_node(b_obj, boss_st)
	boss_st["dice_pool"] = [
		{"id": 1, "value": 1, "kind": "normal", "spent": false},
		{"id": 2, "value": 6, "kind": "normal", "spent": false},
	]
	store.save_state(boss_st)
	var swap_boss := eng.set_active_party(reg_sid, ["celeste", "kora", "jinn"])
	if bool(swap_boss["ok"]):
		store.delete_save(reg_sid)
		return "Party swap should be blocked during active Boss Showdown"
	# Find a boss_counter slot with min_die > 1 and fail it with die value 1 -> slot MUST stay unlocked!
	var counter_id: String = ""
	for ch_raw in (boss_st["current_node"]["choices"] as Array):
		if str(ch_raw.get("slot_kind", "")) == "boss_counter":
			counter_id = str(ch_raw["id"])
			break
	if not counter_id.is_empty():
		var fail_ctr := eng.allocate_die(reg_sid, 0, counter_id)
		if not bool(fail_ctr["ok"]):
			store.delete_save(reg_sid)
			return "Allocating low die to boss_counter failed unexpectedly: %s" % str(fail_ctr)
		var retry_ctr := eng.allocate_die(reg_sid, 1, counter_id)
		if not bool(retry_ctr["ok"]):
			store.delete_save(reg_sid)
			return "Boss counter lockout regression: failed counter prevented retry with die 6!"

	# 5. Companion power 3-per-night cap across party swaps outside boss
	var cap_st: Dictionary = store.load_state(reg_sid)
	cap_st["active_boss"] = null
	cap_st["companion_powers_used"] = {"feathered_armor": true, "kora": true, "jinn": true}
	cap_st["active_party"] = ["celeste", "kora", "jinn"]
	cap_st["dice_pool"] = [{"id": 1, "value": 3, "kind": "normal", "spent": false}]
	store.save_state(cap_st)
	var fourth_pwr := eng.use_companion_power(reg_sid, "celeste", 0)
	if bool(fourth_pwr["ok"]):
		store.delete_save(reg_sid)
		return "Party-swap companion power exploit regression: 4th companion power succeeded in one night!"

	store.delete_save(reg_sid)

	# Full Automated 4-Act / 16-Night Playthrough Simulation!
	var bosses_cleared: int = 0
	var max_steps: int = 120
	var step: int = 0
	while step < max_steps:
		step += 1
		st = store.load_state(sid)
		if str(st["status"]) == "victory":
			break
		if str(st["status"]) == "defeated":
			return "Simulated playthrough unexpectedly died on Night %d: %s" % [int(st["day"]), str(st["defeat_reason"])]

		# Pick level-up perk immediately if pending
		var pending: Array = st["player"]["pending_perk_choices"]
		if not pending.is_empty():
			var pk := eng.pick_perk(sid, str(pending[0]))
			if not bool(pk["ok"]):
				return "pick_perk failed: %s" % str(pk)
			st = pk["state"]

		# Heal if HP or Resolve drops low (using vials or shop)
		if int(st["player"]["hp"]) < 14 and (st["inventory"] as Array).has("item_health_vial"):
			eng.use_item(sid, "item_health_vial")
			st = store.load_state(sid)
		elif int(st["player"]["hp"]) < 14 and int(st["player"]["gold"]) >= 25:
			var bought := eng.shop_action(sid, "buy", "item_health_vial")
			if bool(bought["ok"]):
				eng.use_item(sid, "item_health_vial")
				st = store.load_state(sid)

		var in_boss: bool = (st.get("active_boss") != null and typeof(st["active_boss"]) == TYPE_DICTIONARY and not (st["active_boss"] as Dictionary).is_empty())
		var prev_act: int = int(st["current_act"])

		# Allocate unspent dice smartly!
		for _alloc in range(6):
			st = store.load_state(sid)
			if str(st["status"]) != "active":
				break
			var pool: Array = st["dice_pool"]
			var best_idx: int = -1
			var best_val: int = -1
			for i in range(pool.size()):
				if not bool(pool[i]["spent"]) and int(pool[i]["value"]) > best_val:
					best_val = int(pool[i]["value"])
					best_idx = i
			if best_idx < 0:
				break
			var choices: Array = st["current_node"]["choices"]
			var picked_slot: String = ""
			for ch in choices:
				var ev := DicePool.evaluate_slot(pool[best_idx], ch, st)
				if bool(ev.get("valid", false)):
					# Prefer countering boss intents or breakthroughs
					if str(ch.get("slot_kind", "")) == "boss_counter" and bool(ev.get("countered", false)):
						picked_slot = str(ch["id"])
						break
					if str(ev["tier"]) == "breakthrough":
						picked_slot = str(ch["id"])
						break
					if picked_slot.is_empty():
						picked_slot = str(ch["id"])
			if picked_slot.is_empty():
				break
			var a_res := eng.allocate_die(sid, best_idx, picked_slot)
			if not bool(a_res["ok"]):
				break
			st = a_res["state"]
			if in_boss and (st.get("active_boss") == null or str(st["status"]) == "victory"):
				bosses_cleared += 1
				break

		st = store.load_state(sid)
		if str(st["status"]) == "active" and int(st["current_act"]) == prev_act:
			eng.end_night(sid)

	st = store.load_state(sid)
	store.delete_save(sid)
	if str(st["status"]) != "victory":
		return "16-Night automated playthrough did not reach victory within %d steps (stopped at Act %d Night %d, status=%s)" % [max_steps, int(st["current_act"]), int(st["day"]), str(st["status"])]
	if bosses_cleared < 4:
		return "Expected all 4 Act Bosses cleared in full playthrough, got %d" % bosses_cleared
	if not (st["inventory"] as Array).has("item_crimson_crown"):
		return "Expected item_crimson_crown rewarded on Chronicle Victory"
	if st.get("last_outcome", null) != null:
		return "Victory screen should keep last_outcome null (no stale outcome pill), got: %s" % str(st.get("last_outcome"))

	return ""
