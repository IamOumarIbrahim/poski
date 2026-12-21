class_name TestBossDuels
extends RefCounted

## 1-to-1 V-Model test module for BossDuelEngine.gd

static func run() -> String:
	var state := {
		"flags": {"voss_notes_decoded": true},
		"inventory": ["item_arcane_scroll"],
		"party": ["feathered_armor"],
		"active_party": ["feathered_armor"],
		"temp_armor": 3,
		"temp_ward": false,
		"clocks": {"morgana_forgetting": 0},
		"player": {"hp": 24, "hp_max": 24, "resolve": 30, "resolve_max": 30},
	}

	# Verify ALL 8 boss specs initialize cleanly with dual tracks & 2 telegraphed intents
	for bid in BossDuelEngine.BOSS_SPECS.keys():
		var b := BossDuelEngine.start_boss_duel(bid, state)
		if (b["intents"] as Array).size() != 2:
			return "Boss %s did not spawn 2 telegraphed intents" % bid
		var node := BossDuelEngine.build_boss_node(b, state)
		if (node["choices"] as Array).size() != 4:
			return "Boss %s node expected 4 tactical slots, got %d" % [bid, (node["choices"] as Array).size()]

	# Verify Voss Redemption head-start from Act I clock + key item (2 + 1 = 3 / 5)
	var voss := BossDuelEngine.start_boss_duel("alchemist_boss", state)
	if int(voss["truth_progress"]) != 3:
		return "Expected Voss truth head-start 3/5 with clock+scroll, got %d" % int(voss["truth_progress"])

	# Verify Round End: Countering Intent 0 negates it; uncountered Intent 1 deals Resolve damage; round increments to 2
	voss["intents"][0]["countered"] = true
	var r_end := BossDuelEngine.resolve_boss_round_end(voss, state)
	if int(r_end["hp_taken"]) != 0 or int(r_end["resolve_taken"]) <= 0:
		return "Expected Intent 0 negated (0 HP) and Intent 1 to deal Resolve dmg, got %s" % str(r_end)
	if int(voss["round_num"]) != 2:
		return "Expected boss round_num to advance to 2"

	# Verify Dual Victory Outcomes (Redemption vs Break)
	voss["truth_progress"] = int(voss["truth_max"])
	if BossDuelEngine.check_boss_outcome(voss) != "redeemed":
		return "Expected 'redeemed' when truth_progress == truth_max"
	voss["truth_progress"] = 0
	voss["break_progress"] = int(voss["break_max"])
	if BossDuelEngine.check_boss_outcome(voss) != "broken":
		return "Expected 'broken' when break_progress == break_max"

	return ""
