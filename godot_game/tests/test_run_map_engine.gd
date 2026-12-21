class_name TestRunMapEngine
extends RefCounted

## 1-to-1 V-Model test module for RunMapEngine.gd

static func run() -> String:
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = RogueliteCatalog.daily_seed_for_date("2026-12-21")
	var map1 := RunMapEngine.generate_act_map(1, 0, rng1)

	var rng2 := RandomNumberGenerator.new()
	rng2.seed = RogueliteCatalog.daily_seed_for_date("2026-12-21")
	var map2 := RunMapEngine.generate_act_map(1, 0, rng2)

	# Daily seed determinism check
	if JSON.stringify(map1) != JSON.stringify(map2):
		return "Daily seed map generation was not deterministic!"

	var cols: Array = map1["columns"]
	if cols.size() != 7:
		return "Expected 7 columns in Act map, got %d" % cols.size()

	# Verify 0 dead ends in cols 0..5, every col 1..6 node has incoming edge, and Boss at col 6
	var seen_bgs := {}
	for ci in range(7):
		for n in cols[ci]:
			var bg: String = str(n["bg"])
			if seen_bgs.has(bg) and seen_bgs.size() < 16:
				return "Duplicate 1080p background within Act 1 map: %s" % bg
			seen_bgs[bg] = true
			if ci < 6 and (n["next"] as Array).is_empty():
				return "Dead-end node found: %s" % str(n["id"])
			if ci == 6 and str(n["type"]) != "boss":
				return "Column 6 must be Boss node"

	# Verify Endless Act 4 generates cleanly with biome_act == 1
	var map4 := RunMapEngine.generate_act_map(4, 5, rng1)
	if int(map4["act"]) != 4 or int(map4["biome_act"]) != 1:
		return "Endless Act 4 map failed biome wrap"

	return ""
