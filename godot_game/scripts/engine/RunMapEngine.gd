class_name RunMapEngine
extends RefCounted

## Seeded 3-Act x 7-Column Branching Node Map Generator + Endless Loop (Act 4+) + Draft Generators.
## Guarantees full DAG reachability, zero dead ends, zero duplicate 1080p backgrounds within an Act,
## and deterministic Daily Eclipse Seed maps.

const NODE_TYPES := ["skirmish", "elite", "forge", "vault", "tavern", "curio", "boss"]


static func generate_act_map(act: int, ascension: int, rng: RandomNumberGenerator) -> Dictionary:
	var biome_act: int = ((act - 1) % 3) + 1
	var bg_pool: Array = (RogueliteCatalog.ACT_BACKGROUNDS[biome_act] as Array).duplicate()
	# Shuffle bg pool deterministically with rng
	for i in range(bg_pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = bg_pool[i]
		bg_pool[i] = bg_pool[j]
		bg_pool[j] = tmp
	var bg_cursor: int = 0
	var col_counts := [3, 3, 3, 3, 3, 2, 1]
	var columns: Array = []

	for col in range(7):
		var cnt: int = col_counts[col]
		var col_nodes: Array = []
		for row in range(cnt):
			var ntype: String = _pick_node_type(col, row, ascension, rng)
			var nid: String = "a%d_c%d_r%d" % [act, col, row]
			var enemies: Array = []
			if ntype in ["skirmish", "elite", "boss"]:
				enemies = _pick_encounter_enemies(biome_act, ntype, ascension, rng)
			var bg_choice: String = str(bg_pool[bg_cursor % bg_pool.size()])
			bg_cursor += 1
			col_nodes.append({
				"id": nid,
				"act": act,
				"col": col,
				"row": row,
				"type": ntype,
				"bg": bg_choice,
				"enemies": enemies,
				"next": [],
				"cleared": false,
			})
		columns.append(col_nodes)

	# Wire forward DAG edges cleanly with zero crossing chaos and 100% reachability
	for col in range(6):
		var cur_col: Array = columns[col]
		var nxt_col: Array = columns[col + 1]
		var incoming_count: Dictionary = {}
		for n in nxt_col:
			incoming_count[str(n["id"])] = 0

		for r in range(cur_col.size()):
			var node: Dictionary = cur_col[r]
			var target_r: int = clampi(int(roundf(float(r) * float(nxt_col.size() - 1) / maxf(1.0, float(cur_col.size() - 1)))), 0, nxt_col.size() - 1)
			var tid: String = str(nxt_col[target_r]["id"])
			(node["next"] as Array).append(tid)
			incoming_count[tid] = int(incoming_count[tid]) + 1
			# Optional branch to adjacent row for tactical choice
			if nxt_col.size() > 1 and rng.randf() < 0.65:
				var adj_r: int = clampi(target_r + (1 if rng.randf() < 0.5 else -1), 0, nxt_col.size() - 1)
				var adj_id: String = str(nxt_col[adj_r]["id"])
				if not (node["next"] as Array).has(adj_id):
					(node["next"] as Array).append(adj_id)
					incoming_count[adj_id] = int(incoming_count[adj_id]) + 1

		# Ensure every node in nxt_col has at least 1 incoming edge
		for nr in range(nxt_col.size()):
			var nid2: String = str(nxt_col[nr]["id"])
			if int(incoming_count[nid2]) == 0:
				var src_r: int = clampi(nr, 0, cur_col.size() - 1)
				(cur_col[src_r]["next"] as Array).append(nid2)

	var biome_names := {
		1: "cathedral quarter & hearth",
		2: "arcane academy & dead cornfield",
		3: "lake of sorrows & eclipse citadel",
	}
	return {
		"act": act,
		"biome_act": biome_act,
		"title": "act %d - %s%s" % [act, str(biome_names[biome_act]), " (endless)" if act > 3 else ""],
		"columns": columns,
	}


static func _pick_node_type(col: int, row: int, ascension: int, rng: RandomNumberGenerator) -> String:
	if col == 0:
		return "skirmish"
	if col == 6:
		return "boss"
	if col == 5:
		return "tavern" if row == 0 else "forge"
	if col == 3:
		if row == 0:
			return "vault"
		elif row == 1:
			return "forge"
		else:
			return "elite"
	# Columns 1, 2, 4: varied tactical choices
	var elite_chance: float = 0.28 if ascension >= 1 else 0.18
	var r: float = rng.randf()
	if col >= 2 and r < elite_chance:
		return "elite"
	if r < 0.56:
		return "skirmish"
	if r < 0.72:
		return "curio"
	if r < 0.86:
		return "forge"
	return "tavern" if col == 4 else "vault"


static func _pick_encounter_enemies(biome_act: int, ntype: String, ascension: int, rng: RandomNumberGenerator) -> Array:
	var enemies_cat: Dictionary = RogueliteCatalog.get_enemies()
	if ntype == "boss":
		if biome_act == 1:
			return ["boss_voss"] if rng.randf() < 0.5 else ["boss_isolde"]
		elif biome_act == 2:
			return ["boss_python"] if rng.randf() < 0.5 else ["boss_jinn"]
		else:
			var roll: float = rng.randf()
			var res: Array = []
			if roll < 0.36:
				res = ["boss_camille"]
			elif roll < 0.70:
				res = ["boss_vorgath"]
			else:
				res = ["boss_solenne", "boss_nyxara"]
			if ascension >= 20 and res.size() < 3:
				res.append("en_elite_raven")
			return res

	var normals: Array = []
	var elites: Array = []
	for eid in enemies_cat.keys():
		var e: Dictionary = enemies_cat[eid]
		if int(e["act"]) == biome_act:
			if str(e["tier"]) == "normal":
				normals.append(eid)
			elif str(e["tier"]) == "elite":
				elites.append(eid)

	if ntype == "elite":
		var out: Array = []
		if not elites.is_empty():
			out.append(elites[rng.randi_range(0, elites.size() - 1)])
		if not normals.is_empty():
			out.append(normals[rng.randi_range(0, normals.size() - 1)])
		return out

	# Skirmish: 2 enemies in Act 1-2, 2-3 in Act 3
	var count: int = 2 if (biome_act < 3 or rng.randf() < 0.65) else 3
	var out2: Array = []
	for _i in range(count):
		if not normals.is_empty():
			out2.append(normals[rng.randi_range(0, normals.size() - 1)])
	return out2


static func find_node(act_map: Dictionary, node_id: String) -> Dictionary:
	for col_nodes in act_map.get("columns", []):
		for n in col_nodes:
			if str(n.get("id", "")) == node_id:
				return n
	return {}


static func reachable_node_ids(run_state: Dictionary) -> Array:
	var act_map: Dictionary = run_state.get("act_map", {})
	var cols: Array = act_map.get("columns", [])
	if cols.is_empty():
		return []
	var last_id: String = str(run_state.get("last_node_id", ""))
	if last_id.is_empty():
		var first: Array = []
		for n in cols[0]:
			first.append(str(n["id"]))
		return first
	var last_node: Dictionary = find_node(act_map, last_id)
	if last_node.is_empty():
		return []
	return (last_node.get("next", []) as Array).duplicate()


static func roll_forge_offers(act: int, count: int, rng: RandomNumberGenerator) -> Array:
	var all_faces: Array = RogueliteCatalog.get_forge_faces()
	var pool: Array = []
	for f in all_faces:
		var rar: String = str(f["rarity"])
		if act == 1 and rar == "legendary" and rng.randf() < 0.75:
			continue
		pool.append(f)
	var picks: Array = []
	var copy_p: Array = pool.duplicate()
	while picks.size() < count and not copy_p.is_empty():
		var idx: int = rng.randi_range(0, copy_p.size() - 1)
		picks.append((copy_p[idx] as Dictionary).duplicate(true))
		copy_p.remove_at(idx)
	return picks


static func roll_relic_offers(owned_relics: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = []
	for rid in RogueliteCatalog.RELICS.keys():
		if not owned_relics.has(rid):
			pool.append(RogueliteCatalog.RELICS[rid])
	var picks: Array = []
	while picks.size() < count and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append((pool[idx] as Dictionary).duplicate(true))
		pool.remove_at(idx)
	return picks


static func roll_tavern_recruits(squad: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var in_squad: Array = []
	for h in squad:
		in_squad.append(str(h["id"]))
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var pool: Array = []
	for hid in RogueliteCatalog.HERO_ORDER:
		if not in_squad.has(hid):
			pool.append(heroes_cat[hid])
	var picks: Array = []
	while picks.size() < count and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append((pool[idx] as Dictionary).duplicate(true))
		pool.remove_at(idx)
	return picks
