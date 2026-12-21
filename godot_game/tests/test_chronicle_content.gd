class_name TestChronicleContent
extends RefCounted

## 1-to-1 V-Model test module for ChronicleContent.gd

static func run() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	# Verify all 4 Acts initialize story & threat clocks cleanly and generate valid night nodes
	for act in [1, 2, 3, 4]:
		var st := {
			"current_act": act, "day": (act - 1) * 4 + 1, "current_district": ChronicleContent.ACT_CLOCKS[act]["district"],
			"player": {"name": "Kaelia", "dragon_name": "Cinder", "level": 2, "gold": 50},
			"party": ["feathered_armor", "kora"], "active_party": ["feathered_armor", "kora"],
			"flags": {}, "factions": {"academy": 0, "emerald_empire": 0, "crimson_court": 0, "resistance": 2},
			"clocks": {"morgana_forgetting": 0, "blood_eclipse": 1},
		}
		ChronicleContent.init_act_clocks(st, act)
		var node := ChronicleContent.build_night_node(st, rng)
		if (node["choices"] as Array).size() != 4:
			return "Act %d night node expected 4 tactical slots" % act

	# Verify Morgana-Lost reactive branching (she NEVER speaks in Night 15 or Ending when morgana_lost == true!)
	var lost_st := {
		"current_act": 4, "day": 15, "current_district": "lake_of_sorrows",
		"player": {"name": "Kaelia", "dragon_name": "Cinder", "level": 4, "gold": 120},
		"party": ["lumi", "stephan"], "active_party": ["lumi", "stephan"],
		"flags": {"morgana_lost": true}, "factions": {}, "clocks": {"morgana_forgetting": 6},
		"story_clocks": [], "threat_clocks": [],
	}
	var lost_node := ChronicleContent.build_night_node(lost_st, rng)
	if str(lost_node["speaker_id"]) == "feathered_armor":
		return "Morgana-Lost branch failed: feathered_armor still spoke on Night 15!"
	var lost_end := ChronicleContent.build_ending_node(lost_st, "empress", "broken")
	if str(lost_end["id"]) != "ending_abyssal_silence":
		return "Expected ending_abyssal_silence when Morgana is lost, got %s" % str(lost_end["id"])

	# Verify all 25 characters are accounted for across Protagonist, Encounter Speakers, Recruits, Bosses, and Interjections!
	var covered: Dictionary = {"mc_default": true}
	for bid in BossDuelEngine.BOSS_SPECS.keys():
		covered[bid] = true
	for cid in ChronicleContent.COMPANION_INTERJECTIONS.keys():
		covered[cid] = true
	for enc in ChronicleContent.ENCOUNTER_DECK:
		covered[str(enc["speaker_id"])] = true
		for s in enc["slots"]:
			if s.has("recruit"):
				covered[str(s["recruit"])] = true
			if s.has("also_recruit"):
				covered[str(s["also_recruit"])] = true
	for ch_id in PoskiCatalog.CHARACTERS.keys():
		if not covered.has(ch_id):
			return "Character %s is unreachable / unused in ChronicleContent!" % ch_id

	return ""
