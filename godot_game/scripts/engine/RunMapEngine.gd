class_name RunMapEngine
extends RefCounted

## Seeded 3-Act x 7-Column Branching Node Map Generator + Endless Loop (Act 4+) + Draft Generators.
## Guarantees full DAG reachability, zero dead ends, and zero duplicate 1080p backgrounds within an Act.

const NODE_TYPES := ["skirmish", "elite", "forge", "vault", "tavern", "curio", "boss"]


static func generate_act_map(act: int, ascension: int, rng: RandomNumberGenerator, excluded_portrait_ids: Array = []) -> Dictionary:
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
	var col1_freebies := ["forge", "curio", "tavern"]
	for i in range(col1_freebies.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp_f: String = str(col1_freebies[i])
		col1_freebies[i] = col1_freebies[j]
		col1_freebies[j] = tmp_f
	var columns: Array = []

	for col in range(7):
		var cnt: int = col_counts[col]
		var col_nodes: Array = []
		for row in range(cnt):
			var ntype: String = str(col1_freebies[row]) if col == 1 else _pick_node_type(col, row, ascension, rng)
			var nid: String = "a%d_c%d_r%d" % [act, col, row]
			var enemies: Array = []
			if ntype in ["skirmish", "elite", "boss"]:
				enemies = _pick_encounter_enemies(biome_act, ntype, ascension, rng, excluded_portrait_ids)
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

	# Ensure >= 11 combat nodes per Act
	var combat_count: int = 0
	for col_nodes in columns:
		for n in col_nodes:
			if str(n["type"]) in ["skirmish", "elite", "boss"]:
				combat_count += 1
	if combat_count < 11:
		for c_idx in [4, 1]:
			for n in columns[c_idx]:
				if str(n["type"]) == "curio":
					n["type"] = "skirmish"
					n["enemies"] = _pick_encounter_enemies(biome_act, "skirmish", ascension, rng, excluded_portrait_ids)
					combat_count += 1
					if combat_count >= 11:
						break
			if combat_count >= 11:
				break

	# Wire forward DAG edges cleanly with zero crossing chaos (strictly planar) and 100% reachability
	# Hard invariant: ONLY "elite" nodes in cur_col may connect to "vault" or "forge" in nxt_col.
	for col in range(6):
		var cur_col: Array = columns[col]
		var nxt_col: Array = columns[col + 1]
		var incoming_count: Dictionary = {}
		for n in nxt_col:
			incoming_count[str(n["id"])] = 0

		if cur_col.size() == 3 and nxt_col.size() == 2:
			# col 4 -> col 5 (both row 0 and row 1 are pre-boss Hearth Taverns)
			var fixed_map := [[0], [0, 1], [1]]
			for r in range(3):
				var node: Dictionary = cur_col[r]
				for t_idx in fixed_map[r]:
					var tid: String = str(nxt_col[int(t_idx)]["id"])
					(node["next"] as Array).append(tid)
					incoming_count[tid] = int(incoming_count[tid]) + 1
		elif cur_col.size() == 2 and nxt_col.size() == 1:
			# col 5 -> col 6 (boss)
			var boss_id: String = str(nxt_col[0]["id"])
			for r in range(2):
				(cur_col[r]["next"] as Array).append(boss_id)
				incoming_count[boss_id] = int(incoming_count[boss_id]) + 1
		else:
			# col 0..3 (3 -> 3): strictly planar (for r1 < r2, max(next(r1)) <= min(next(r2)))
			var enforce_elite_gate: bool = col >= 2
			var prev_max_t: int = 0
			for r in range(cur_col.size()):
				var node: Dictionary = cur_col[r]
				var is_elite: bool = str(node["type"]) == "elite"
				var same_is_gated: bool = enforce_elite_gate and r < nxt_col.size() and (str(nxt_col[r]["type"]) in ["vault", "forge"])

				# Clean Elite -> Vault/Forge payoff: connect directly without pointless downgrade branch
				if enforce_elite_gate and is_elite and same_is_gated and r >= prev_max_t:
					var direct_id: String = str(nxt_col[r]["id"])
					(node["next"] as Array).append(direct_id)
					incoming_count[direct_id] = int(incoming_count[direct_id]) + 1
					prev_max_t = maxi(prev_max_t, r)
					continue

				var target_r: int = clampi(maxi(r, prev_max_t), 0, nxt_col.size() - 1)
				if enforce_elite_gate and not is_elite and (str(nxt_col[target_r]["type"]) in ["vault", "forge"]):
					var best_k: int = -1
					var best_dist: int = 999
					for k in range(prev_max_t, nxt_col.size()):
						if not (str(nxt_col[k]["type"]) in ["vault", "forge"]):
							var d: int = absi(k - target_r)
							if d < best_dist:
								best_dist = d
								best_k = k
					if best_k != -1:
						target_r = best_k

				var tid: String = str(nxt_col[target_r]["id"])
				(node["next"] as Array).append(tid)
				incoming_count[tid] = int(incoming_count[tid]) + 1
				var local_max_t: int = target_r

				# Optional planar diagonal branch to adjacent row
				if nxt_col.size() > 1 and rng.randf() < 0.55:
					var adj_r: int = clampi(target_r + (1 if rng.randf() < 0.5 else -1), 0, nxt_col.size() - 1)
					var adj_is_gated: bool = enforce_elite_gate and (str(nxt_col[adj_r]["type"]) in ["vault", "forge"])
					if adj_r != target_r and adj_r >= prev_max_t and absi(adj_r - r) <= 1 and (not enforce_elite_gate or is_elite or not adj_is_gated):
						var adj_id: String = str(nxt_col[adj_r]["id"])
						if not (node["next"] as Array).has(adj_id):
							(node["next"] as Array).append(adj_id)
							incoming_count[adj_id] = int(incoming_count[adj_id]) + 1
							local_max_t = maxi(local_max_t, adj_r)

				prev_max_t = maxi(prev_max_t, local_max_t)

			# Ensure every node in nxt_col has at least 1 incoming edge while preserving planarity & Elite-only gating
			for nr in range(nxt_col.size()):
				var nid2: String = str(nxt_col[nr]["id"])
				if int(incoming_count[nid2]) == 0:
					var is_gated_nr: bool = enforce_elite_gate and (str(nxt_col[nr]["type"]) in ["vault", "forge"])
					var best_src: int = -1
					var best_sdist: int = 999
					for sr in range(cur_col.size()):
						if is_gated_nr and str(cur_col[sr]["type"]) != "elite":
							continue
						# Check planarity: for all sr_prev < sr, max_target(sr_prev) <= nr; for all sr_next > sr, min_target(sr_next) >= nr
						var planar_ok: bool = true
						for sr_other in range(cur_col.size()):
							if sr_other == sr:
								continue
							for existing_id in (cur_col[sr_other]["next"] as Array):
								var existing_r: int = -1
								for k2 in range(nxt_col.size()):
									if str(nxt_col[k2]["id"]) == str(existing_id):
										existing_r = k2
										break
								if existing_r != -1:
									if sr_other < sr and existing_r > nr:
										planar_ok = false
										break
									if sr_other > sr and existing_r < nr:
										planar_ok = false
										break
							if not planar_ok:
								break
						if planar_ok:
							var sd: int = absi(sr - nr)
							if sd < best_sdist:
								best_sdist = sd
								best_src = sr
					if best_src != -1:
						if not (cur_col[best_src]["next"] as Array).has(nid2):
							(cur_col[best_src]["next"] as Array).append(nid2)
						incoming_count[nid2] = int(incoming_count[nid2]) + 1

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
		return "tavern"
	if col == 1:
		return "skirmish" if rng.randf() < 0.80 else "curio"
	if col == 2:
		if row == 2:
			return "elite"
		var elite_c2: float = 0.35 if ascension >= 1 else 0.25
		return "elite" if rng.randf() < elite_c2 else "skirmish"
	if col == 3:
		if row == 0:
			return "elite"
		elif row == 1:
			return "skirmish"
		else:
			return "vault" if rng.randf() < 0.5 else "forge"
	# Column 4:
	if row == 0:
		return "forge" if rng.randf() < 0.5 else "vault"
	if row == 1:
		return "skirmish"
	var elite_c4: float = 0.35 if ascension >= 1 else 0.25
	if rng.randf() < elite_c4:
		return "elite"
	return "curio" if rng.randf() < 0.18 else "skirmish"


static func _pick_encounter_enemies(biome_act: int, ntype: String, ascension: int, rng: RandomNumberGenerator, excluded_portrait_ids: Array = []) -> Array:
	var enemies_cat: Dictionary = RogueliteCatalog.get_enemies()
	var is_allowed := func(eid: String) -> bool:
		var e: Dictionary = enemies_cat.get(eid, {})
		return not excluded_portrait_ids.has(str(e.get("portrait_id", "")))

	if ntype == "boss":
		var boss_choices: Array = []
		if biome_act == 1:
			boss_choices = [["boss_voss"], ["boss_isolde"]]
		elif biome_act == 2:
			boss_choices = [["boss_python"], ["boss_jinn"]]
		else:
			boss_choices = [["boss_camille"], ["boss_vorgath"], ["boss_solenne", "boss_nyxara"]]
		var valid_bosses: Array = []
		for grp in boss_choices:
			var ok := true
			for bid in grp:
				if not is_allowed.call(str(bid)):
					ok = false
					break
			if ok:
				valid_bosses.append(grp)
		if valid_bosses.is_empty():
			for eid in enemies_cat.keys():
				if str(enemies_cat[eid]["tier"]) == "boss" and is_allowed.call(str(eid)):
					valid_bosses.append([str(eid)])
		var res: Array = (valid_bosses[rng.randi_range(0, valid_bosses.size() - 1)] as Array).duplicate() if not valid_bosses.is_empty() else ["boss_vorgath"]
		if biome_act == 3 and ascension >= 20 and res.size() < 3:
			if is_allowed.call("en_elite_raven"):
				res.append("en_elite_raven")
			else:
				var fallback_elites: Array = []
				var any_elites: Array = []
				for eid in enemies_cat.keys():
					var e: Dictionary = enemies_cat[eid]
					if str(e.get("tier", "")) == "elite" and is_allowed.call(str(eid)) and not res.has(str(eid)):
						if int(e.get("act", 1)) == biome_act:
							fallback_elites.append(str(eid))
						any_elites.append(str(eid))
				var pool_elites: Array = fallback_elites if not fallback_elites.is_empty() else any_elites
				if not pool_elites.is_empty():
					res.append(str(pool_elites[rng.randi_range(0, pool_elites.size() - 1)]))
		return res

	var normals: Array = []
	var elites: Array = []
	for eid in enemies_cat.keys():
		var e: Dictionary = enemies_cat[eid]
		if int(e["act"]) == biome_act and is_allowed.call(str(eid)):
			if str(e["tier"]) == "normal":
				normals.append(eid)
			elif str(e["tier"]) == "elite":
				elites.append(eid)
	if normals.is_empty():
		for eid in enemies_cat.keys():
			if str(enemies_cat[eid]["tier"]) == "normal" and is_allowed.call(str(eid)):
				normals.append(eid)
	if elites.is_empty():
		for eid in enemies_cat.keys():
			if str(enemies_cat[eid]["tier"]) == "elite" and is_allowed.call(str(eid)):
				elites.append(eid)

	if ntype == "elite":
		var out: Array = []
		if not elites.is_empty():
			out.append(elites[rng.randi_range(0, elites.size() - 1)])
		if not normals.is_empty():
			out.append(normals[rng.randi_range(0, normals.size() - 1)])
		return out

	# Skirmish: 2 enemies in Act 1-2, 2-3 in Act 3 (avoid duplicate foes in same fight when pool allows)
	var count: int = 2 if (biome_act < 3 or rng.randf() < 0.65) else 3
	var out2: Array = []
	var pool_n: Array = normals.duplicate()
	for _i in range(count):
		if pool_n.is_empty():
			pool_n = normals.duplicate()
		if not pool_n.is_empty():
			var pi: int = rng.randi_range(0, pool_n.size() - 1)
			out2.append(pool_n[pi])
			pool_n.remove_at(pi)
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
		if act >= 4 and rar == "common":
			continue
		if act == 1 and rar == "legendary" and rng.randf() < 0.75:
			continue
		pool.append(f)
	var endless_bonus: int = int((act - 2) / 2) if act >= 4 else 0
	var picks: Array = []
	var copy_p: Array = pool.duplicate()
	var used_kinds: Dictionary = {}
	while picks.size() < count and not copy_p.is_empty():
		var eligible_idxs: Array = []
		for i in range(copy_p.size()):
			var fk: String = str((copy_p[i] as Dictionary)["face"]["kind"])
			if not used_kinds.has(fk):
				eligible_idxs.append(i)
		var idx: int = int(eligible_idxs[rng.randi_range(0, eligible_idxs.size() - 1)]) if not eligible_idxs.is_empty() else rng.randi_range(0, copy_p.size() - 1)
		var offer: Dictionary = (copy_p[idx] as Dictionary).duplicate(true)
		used_kinds[str(offer["face"]["kind"])] = true
		if endless_bonus > 0:
			var face: Dictionary = offer["face"]
			if int(face["value"]) > 0 and not (str(face["kind"]) in ["copy_die", "reroll"]):
				var new_val: int = int(face["value"]) + endless_bonus
				face["value"] = new_val
				var lbl: String = str(face["label"])
				var parts: PackedStringArray = lbl.split(" ", false)
				if parts.size() > 0 and parts[parts.size() - 1].is_valid_int():
					var prefix_plus: String = "+" if parts[parts.size() - 1].begins_with("+") else ""
					parts[parts.size() - 1] = prefix_plus + str(new_val)
					face["label"] = " ".join(parts)
				else:
					face["label"] = "%s +%d" % [lbl, endless_bonus]
		picks.append(offer)
		copy_p.remove_at(idx)
	return picks


static func roll_relic_offers(owned_relics: Array, count: int, rng: RandomNumberGenerator, excluded_relics: Array = []) -> Array:
	var pool: Array = []
	for rid in RogueliteCatalog.RELICS.keys():
		if not owned_relics.has(rid) and not excluded_relics.has(rid):
			pool.append(RogueliteCatalog.RELICS[rid])
	var picks: Array = []
	if count == 2 and pool.size() >= 2:
		var idx0: int = rng.randi_range(0, pool.size() - 1)
		var first: Dictionary = (pool[idx0] as Dictionary).duplicate(true)
		picks.append(first)
		pool.remove_at(idx0)
		var first_high: bool = str(first.get("rarity", "common")) in ["rare", "legendary"]
		var same_band: Array = []
		for i in range(pool.size()):
			var is_high: bool = str((pool[i] as Dictionary).get("rarity", "common")) in ["rare", "legendary"]
			if is_high == first_high:
				same_band.append(i)
		var idx1: int = int(same_band[rng.randi_range(0, same_band.size() - 1)]) if not same_band.is_empty() else rng.randi_range(0, pool.size() - 1)
		picks.append((pool[idx1] as Dictionary).duplicate(true))
		return picks
	while picks.size() < count and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append((pool[idx] as Dictionary).duplicate(true))
		pool.remove_at(idx)
	return picks


static func roll_tavern_recruits(squad: Array, count: int, rng: RandomNumberGenerator, excluded_ids: Array = []) -> Array:
	var in_squad: Array = []
	for h in squad:
		in_squad.append(str(h["id"]))
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var pool: Array = []
	for hid in RogueliteCatalog.HERO_ORDER:
		if not in_squad.has(hid) and not excluded_ids.has(hid):
			pool.append(heroes_cat[hid])
	var picks: Array = []
	while picks.size() < count and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append((pool[idx] as Dictionary).duplicate(true))
		pool.remove_at(idx)
	return picks


static func roll_tincture_offers(count: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = RogueliteCatalog.TINCTURES.values().duplicate()
	var picks: Array = []
	while picks.size() < count and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append((pool[idx] as Dictionary).duplicate(true))
		pool.remove_at(idx)
	return picks
