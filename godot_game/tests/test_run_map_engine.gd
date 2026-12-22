class_name TestRunMapEngine
extends RefCounted

## 1-to-1 V-Model test module for RunMapEngine.gd

static func run() -> String:
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = 20261221
	var map1 := RunMapEngine.generate_act_map(1, 0, rng1)

	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 20261221
	var map2 := RunMapEngine.generate_act_map(1, 0, rng2)

	# Seeded map generation determinism check
	if JSON.stringify(map1) != JSON.stringify(map2):
		return "Seeded map generation was not deterministic!"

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

	# Verify high combat density (>= 11 combat nodes out of 18) and col 5 = 2 pre-boss Taverns
	var combat_nodes: int = 0
	for ci in range(7):
		for n in cols[ci]:
			if str(n["type"]) in ["skirmish", "elite", "boss"]:
				combat_nodes += 1
	if combat_nodes < 11:
		return "Expected >= 11 combat nodes out of 18, got %d" % combat_nodes
	if str(cols[5][0]["type"]) != "tavern" or str(cols[5][1]["type"]) != "tavern":
		return "Column 5 must have both row 0 and row 1 as pre-boss Hearth Taverns"

	# Verify all 3 Column 0 starting nodes are reachable at run start
	var start_reach := RunMapEngine.reachable_node_ids({"act_map": map1, "last_node_id": ""})
	if start_reach != ["a1_c0_r0", "a1_c0_r1", "a1_c0_r2"]:
		return "Expected all 3 starting lanes reachable at run start, got %s" % str(start_reach)

	# Verify Endless Act 4 generates cleanly with biome_act == 1
	var map4 := RunMapEngine.generate_act_map(4, 5, rng1)
	if int(map4["act"]) != 4 or int(map4["biome_act"]) != 1:
		return "Endless Act 4 map failed biome wrap"

	# Verify across Acts 1..4 that every vault and forge node has >= 1 incoming edge
	# and 100% of incoming edges to vault/forge nodes originate exclusively from "elite" nodes.
	for test_act in range(1, 5):
		for seed_i in range(4):
			var trng := RandomNumberGenerator.new()
			trng.seed = 1000 + test_act * 100 + seed_i
			var tmap := RunMapEngine.generate_act_map(test_act, 1, trng)
			var tcols: Array = tmap["columns"]
			var node_by_id: Dictionary = {}
			var incoming_sources: Dictionary = {}
			for ci in range(tcols.size()):
				for n in tcols[ci]:
					var nid: String = str(n["id"])
					node_by_id[nid] = n
					incoming_sources[nid] = []
			for ci in range(tcols.size() - 1):
				for n in tcols[ci]:
					for nxt_id in (n["next"] as Array):
						var s_nxt: String = str(nxt_id)
						if incoming_sources.has(s_nxt):
							(incoming_sources[s_nxt] as Array).append(str(n["type"]))
			var col1_types: Array = []
			for n1 in tcols[1]:
				col1_types.append(str(n1["type"]))
			col1_types.sort()
			if col1_types != ["curio", "forge", "tavern"]:
				return "Act %d seed %d Column 1 must contain 1 curio, 1 forge, 1 tavern freebie; got %s" % [test_act, seed_i, str(col1_types)]
			for nid in node_by_id.keys():
				var nd: Dictionary = node_by_id[nid]
				var ntype: String = str(nd["type"])
				if (ntype == "vault" or ntype == "forge") and int(nd["col"]) >= 3:
					var srcs: Array = incoming_sources.get(nid, [])
					if srcs.is_empty():
						return "Act %d %s node %s has 0 incoming edges!" % [test_act, ntype, nid]
					for src_t in srcs:
						if str(src_t) != "elite":
							return "Act %d %s node %s has non-elite incoming edge from %s!" % [test_act, ntype, nid, str(src_t)]

			# Strict planarity (0 crossing edges): for every col 0..5 and every r1 < r2,
			# every target row t1 in col[r1].next must satisfy t1 <= t2 for every target row t2 in col[r2].next.
			for ci in range(tcols.size() - 1):
				var cur_c: Array = tcols[ci]
				var nxt_c: Array = tcols[ci + 1]
				var row_of_id: Dictionary = {}
				for nr in range(nxt_c.size()):
					row_of_id[str(nxt_c[nr]["id"])] = nr
				for r1 in range(cur_c.size()):
					for r2 in range(r1 + 1, cur_c.size()):
						for nxt1 in (cur_c[r1]["next"] as Array):
							var t1: int = int(row_of_id.get(str(nxt1), -1))
							for nxt2 in (cur_c[r2]["next"] as Array):
								var t2: int = int(row_of_id.get(str(nxt2), -1))
								if t1 > t2:
									return "Crossing edge in Act %d seed %d col %d: r%d->%d crosses r%d->%d" % [test_act, seed_i, ci, r1, t1, r2, t2]

	# Verify roll_forge_offers(4, 3, rng) excludes "common" faces and boosts numeric face values for Endless Act 4
	var base_faces_by_id: Dictionary = {}
	for bf in RogueliteCatalog.get_forge_faces():
		base_faces_by_id[str(bf["id"])] = bf
	var frng := RandomNumberGenerator.new()
	frng.seed = 4242
	var offers4 := RunMapEngine.roll_forge_offers(4, 3, frng)
	if offers4.size() != 3:
		return "Expected 3 Endless Act 4 forge offers, got %d" % offers4.size()
	for off in offers4:
		if str(off.get("rarity", "")) == "common":
			return "Endless Act 4 roll_forge_offers included common face: %s" % str(off.get("id", ""))
		var oid: String = str(off.get("id", ""))
		if base_faces_by_id.has(oid):
			var base_face: Dictionary = base_faces_by_id[oid]["face"]
			var rolled_face: Dictionary = off["face"]
			if int(base_face["value"]) > 0 and not (str(base_face["kind"]) in ["copy_die", "reroll"]):
				if int(rolled_face["value"]) != int(base_face["value"]) + 1:
					return "Endless Act 4 forge offer %s did not boost numeric value (+1): expected %d, got %d" % [oid, int(base_face["value"]) + 1, int(rolled_face["value"])]

	return ""
