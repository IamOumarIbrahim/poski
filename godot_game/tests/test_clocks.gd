class_name TestClocks
extends RefCounted

## 1-to-1 V-Model test module for ClockSystem.gd

static func run() -> String:
	var state := {
		"day": 2,
		"mode": "chronicle",
		"current_district": "cathedral_quarter",
		"current_twist_id": "blood_moon",
		"player": {"hp": 24, "hp_max": 24, "resolve": 30, "resolve_max": 30},
		"party": ["feathered_armor", "kora"],
		"active_party": ["feathered_armor", "kora"],
		"inventory": ["item_lantern"],
		"flags": {},
		"clocks": {"morgana_forgetting": 5, "blood_eclipse": 2},
		"preserved_die": {"id": 1, "value": 5, "kind": "normal", "spent": false},
		"story_clocks": [{"id": "c1", "title": "Test Clock", "segments": 3, "progress": 1, "status": "active", "reward_flag": "c1_done", "reward_item": "item_arcane_scroll"}],
		"threat_clocks": [{"id": "t1", "title": "Inquisition Patrol", "segments": 2, "progress": 1, "penalty": "hp", "defused": false, "tended_tonight": false}],
		"dice_pool": [],
	}

	# Completing a Story Clock sets reward_flag and grants reward_item
	var sc_res := ClockSystem.advance_story_clock(state, "c1", 2)
	if not bool(sc_res["completed_now"]) or not bool(state["flags"].get("c1_done", false)) or not (state["inventory"] as Array).has("item_arcane_scroll"):
		return "Story clock completion failed to set flag & grant reward item"

	# Anti-Rest-Exploit invariant: Resting MUST tick Threat Clocks and trigger penalty at cap!
	var rest_evs := ClockSystem.process_midnight_ticks(state, true)
	if rest_evs.is_empty() or int(state["player"]["hp"]) >= 24:
		return "Rest failed to tick and trigger active threat clock (rest exploit regression!)"

	# Morgana Forgetting reaching 6/6 removes Morgana from party & active_party and clears preserved_die permanently!
	var loss_msg := ClockSystem.tick_morgana(state, 1)
	if loss_msg.is_empty() or not bool(state["flags"].get("morgana_lost", false)):
		return "Morgana 6/6 did not set morgana_lost flag"
	if (state["party"] as Array).has("feathered_armor") or state["preserved_die"] != null:
		return "Morgana 6/6 did not remove her from party & clear preserved_die"

	# Regression: Once Morgana is permanently lost, soothing (-1) MUST NOT roll back 6 -> 5!
	ClockSystem.tick_morgana(state, -1)
	if int(state["clocks"]["morgana_forgetting"]) != 6:
		return "Morgana clock rolled back from 6 after permanent loss!"

	return ""
