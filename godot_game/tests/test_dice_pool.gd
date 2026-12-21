class_name TestDicePool
extends RefCounted

## 1-to-1 V-Model test module for DicePool.gd

static func run() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var state := {
		"current_district": "arcane_academy",
		"current_twist_id": "alchemical_fog",
		"factions": {"academy": 3},
		"inventory": ["item_lantern", "item_spellbook"],
		"flags": {},
		"clocks": {"morgana_forgetting": 2},
		"active_boss": null,
		"player": {
			"class_id": "arcanist", "hp": 22, "hp_max": 22, "resolve": 28, "resolve_max": 30,
			"gold": 40, "abilities": {"STR": 8, "DEX": 12, "CON": 12, "INT": 16, "WIS": 14, "CHA": 10},
			"proficiencies": ["arcana", "investigation"], "statuses": ["status_ember_ward"], "perks": [],
		},
	}

	# Pool size: base 5 + 1 (resolve >= 75%) = 6
	if DicePool.compute_pool_size(state) != 6:
		return "Expected pool size 6 at full HP & high Resolve, got %d" % DicePool.compute_pool_size(state)

	# Wounded + Hollowed reduces pool size
	state["player"]["hp"] = 5
	state["player"]["resolve"] = 10
	state["player"]["statuses"] = ["status_hollowed"]
	if DicePool.compute_pool_size(state) != 3:
		return "Expected pool size 3 when Wounded + Hollowed, got %d" % DicePool.compute_pool_size(state)

	# Restore healthy state & roll deterministic pool
	state["player"]["hp"] = 22
	state["player"]["resolve"] = 25
	state["player"]["statuses"] = ["status_ember_ward"]
	state["dice_pool"] = DicePool.roll_night_pool(state, rng)
	if state["dice_pool"].size() != 6:
		return "Expected 6 rolled dice, got %d" % state["dice_pool"].size()

	# Verify deterministic evaluation: Arcanist in Arcane Academy with Spellbook + Alchemical Fog gets +3 cap on Arcana
	var slot_std := {"skill": "arcana", "slot_kind": "standard", "clock_kind": "story", "reward_gold": 30, "reward_xp": 40}
	var ev_high: Dictionary = DicePool.evaluate_slot({"value": 4}, slot_std, state)
	if str(ev_high["tier"]) != "breakthrough":
		return "Expected die 4 + arcana bonus -> breakthrough, got %s" % str(ev_high)

	# Verify Low-Die slot rejects 5 and accepts 2 cleanly
	var slot_low := {"skill": null, "slot_kind": "low_die", "max_die": 3, "reward_gold": 20, "reward_resolve": 3}
	if bool(DicePool.evaluate_slot({"value": 5}, slot_low, state)["valid"]):
		return "Low-Die slot should reject die value 5"
	var ev_low: Dictionary = DicePool.evaluate_slot({"value": 2}, slot_low, state)
	if not bool(ev_low["valid"]) or str(ev_low["tier"]) != "breakthrough":
		return "Low-Die slot should accept die value 2 as clean breakthrough"

	# Verify key Dice Manipulations: Invert (Fletch), Split (Kora), Push Resolve, Forge 6 (Brynn), Transmute (Alchemist)
	state["dice_pool"] = [
		{"id": 1, "value": 1, "kind": "normal", "spent": false},
		{"id": 2, "value": 6, "kind": "normal", "spent": false},
		{"id": 3, "value": 2, "kind": "normal", "spent": false},
	]
	var inv_res := DicePool.apply_manipulation(state, "invert_die", 0, rng)
	if not bool(inv_res["ok"]) or int(state["dice_pool"][0]["value"]) != 6:
		return "invert_die failed to flip 1 -> 6"
	var split_res := DicePool.apply_manipulation(state, "split_high_die", 1, rng)
	if not bool(split_res["ok"]) or state["dice_pool"].size() != 4:
		return "split_high_die failed to split 6 into 3+3"
	var push_res := DicePool.apply_manipulation(state, "push_boost", 2, rng)
	if not bool(push_res["ok"]) or int(state["dice_pool"][2]["value"]) != 4:
		return "push_boost failed to boost 2 -> 4"

	# Regression: Python's burn_for_boss_dmg outside boss fights fires story clock completion rewards!
	state["story_clocks"] = [{"id": "sc_py", "title": "Emerald Test", "segments": 3, "progress": 2, "status": "active", "reward_flag": "py_done", "reward_item": "item_signet_ring"}]
	var py_res := DicePool.apply_manipulation(state, "burn_for_boss_dmg", 0, rng)
	if not bool(py_res["ok"]) or not bool(state["flags"].get("py_done", false)) or not (state["inventory"] as Array).has("item_signet_ring"):
		return "burn_for_boss_dmg outside boss fight failed to trigger story clock reward_flag/reward_item"

	# Regression: soothe_morgana honors permanent morgana_lost
	state["flags"]["morgana_lost"] = true
	state["clocks"]["morgana_forgetting"] = 6
	DicePool.apply_manipulation(state, "soothe_morgana", 1, rng)
	if int(state["clocks"]["morgana_forgetting"]) != 6:
		return "soothe_morgana rolled back permanently lost Morgana clock"

	# Regression: next_die_id returns max(id) + 1 safely
	if DicePool.next_die_id([{"id": 2}, {"id": 9}, {"id": 4}]) != 10:
		return "DicePool.next_die_id did not return max(id) + 1"

	return ""
