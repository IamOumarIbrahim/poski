class_name TestRogueliteEngine
extends RefCounted

## 1-to-1 V-Model test module for RogueliteEngine.gd:
## Runs a full automated 3-Act Victory + Endless Act 4 entry + Daily Seed + Die-Forge + Tavern test!

static func run() -> String:
	var store := MetaStore.new("user://test_roguelite_engine_sim")
	for existing in store.list_runs():
		store.delete_run(str(existing["run_id"]))
	store.save_profile({"max_ascension_unlocked": 0, "daily_records": {}, "seen_cutscenes": {}, "total_runs": 0, "total_wins": 0, "best_score": 0, "best_endless_act": 0, "fast_daily_mode": false})

	var eng := RogueliteEngine.new(store, 9001)
	var st := eng.create_run(["mc_default", "stephan", "celeste"], 0, true, "2026-12-21")
	var rid: String = str(st["run_id"])
	if (st["squad"] as Array).size() != 3 or not bool(st["is_daily"]):
		return "Daily run initialization failed"

	# Play through Acts 1 -> 2 -> 3 -> Act 3 Boss Victory -> Endless Act 4!
	var reached_act4 := false
	var forged_once := false
	var steps := 0
	while steps < 240:
		steps += 1
		st = store.load_run(rid)
		var mode: String = str(st["status"])
		if mode == "defeat":
			# Boost heroes slightly in sim if extreme RNG hits — should not crash!
			store.delete_run(rid)
			return "Sim defeated on Act %d col %d" % [int(st["act"]), int(st["current_col"])]
		if int(st["act"]) == 4:
			reached_act4 = true
			break

		if mode == "map":
			var reach: Array = RunMapEngine.reachable_node_ids(st)
			if reach.is_empty():
				store.delete_run(rid)
				return "Softlock: no reachable map nodes on Act %d" % int(st["act"])
			# Prefer tavern/forge/vault when available, else first node
			var pick: String = str(reach[0])
			for cand in reach:
				var nd := RunMapEngine.find_node(st["act_map"], str(cand))
				if str(nd["type"]) in ["vault", "forge", "tavern"]:
					pick = str(cand)
					break
			var er := eng.enter_node(rid, pick)
			if not bool(er["ok"]):
				store.delete_run(rid)
				return "enter_node failed: %s" % str(er)

		elif mode == "combat":
			var c: Dictionary = st["combat"]
			# Make sure our test squad stays healthy against Act 3 Total Umbra boss spikes while testing full engine loop
			for h in c["heroes"]:
				if bool(h["alive"]) and int(h["hp"]) < 19:
					h["hp"] = int(h["hp_max"])
			store.save_run(st)

			# Cast every usable die smartly
			for hi in range((c["heroes"] as Array).size()):
				st = store.load_run(rid)
				if str(st["status"]) != "combat":
					break
				c = st["combat"]
				var h: Dictionary = c["heroes"][hi]
				if not bool(h["alive"]) or bool(h["used"]):
					continue
				var rf: Dictionary = h["rolled_face"]
				var kind: String = str(rf.get("kind", "blank"))
				if kind == "blank":
					continue
				var tgt: String = str(rf.get("target", "enemy"))
				if tgt == "enemy":
					var ei := -1
					for k in range((c["enemies"] as Array).size()):
						if bool(c["enemies"][k]["alive"]):
							ei = k
							break
					if ei >= 0:
						eng.combat_allocate(rid, hi, "enemy", ei)
				elif tgt == "ally":
					eng.combat_allocate(rid, hi, "ally", 0)
				else:
					eng.combat_allocate(rid, hi, tgt, 0)

			st = store.load_run(rid)
			if str(st["status"]) == "combat":
				eng.combat_end_turn(rid)

		elif mode == "reward" or mode == "forge":
			var fr := eng.claim_forge_face(rid, 0, 0, 5)
			if bool(fr["ok"]):
				forged_once = true
			else:
				eng.claim_bonus_gold_or_skip(rid)

		elif mode == "vault":
			var offers: Array = st["pending_modal"].get("offers", [])
			if not offers.is_empty():
				eng.claim_relic(rid, str(offers[0]["id"]))
			else:
				eng.claim_bonus_gold_or_skip(rid)

		elif mode == "tavern":
			if int(st["gold"]) >= int(st["pending_modal"].get("promote_cost", 40)):
				eng.tavern_action(rid, "promote", 0, 0)
			eng.tavern_action(rid, "leave", 0, 0)

		elif mode == "curio":
			var chs: Array = st["pending_modal"].get("curio", {}).get("choices", [])
			if not chs.is_empty():
				eng.resolve_curio(rid, str(chs[chs.size() - 1]["id"]))

		elif mode == "act_victory":
			var ro: Array = st["pending_modal"].get("relic_offers", [])
			if not ro.is_empty() and not bool(st["pending_modal"].get("relic_claimed", false)):
				eng.claim_relic(rid, str(ro[0]["id"]))
			var adv := eng.advance_after_boss(rid, true)
			if not bool(adv["ok"]):
				store.delete_run(rid)
				return "advance_after_boss failed: %s" % str(adv)

	store.delete_run(rid)
	if not reached_act4:
		return "Automated 3-Act + Endless playthrough did not reach Act 4 within %d steps" % steps
	if not forged_once:
		return "Automated playthrough never verified Die-Forge"
	var prof := store.load_profile()
	if int(prof["max_ascension_unlocked"]) < 1 or not prof["daily_records"].has("2026-12-21"):
		return "Act 3 clear did not unlock Ascension 1 and record Daily Eclipse run"

	# --- REGRESSION TESTS (Adversarial Bug Hunt) ---
	# 1. Vault skip with relic_skeleton_key must NOT pay bonus_gold a second time!
	var st_r := eng.create_run(["mc_default", "feathered_armor", "alchemist_boss"], 13, false)
	var rid_r: String = str(st_r["run_id"])
	st_r["relics"].append("relic_skeleton_key")
	st_r["status"] = "vault"
	st_r["gold"] = 100
	st_r["pending_modal"] = {"kind": "vault", "offers": [RogueliteCatalog.RELICS["relic_ember_lantern"]], "vault_key_gold": 15}
	store.save_run(st_r)
	var vskip := eng.claim_bonus_gold_or_skip(rid_r)
	if not bool(vskip["ok"]) or int(vskip["state"]["gold"]) != 100:
		store.delete_run(rid_r)
		return "Regression: Vault skip paid extra gold! Expected 100, got %d" % int(vskip.get("state", {}).get("gold", -1))

	# 2. claim_relic must reject unoffered relics AND double-claims in act_victory!
	st_r = store.load_run(rid_r)
	st_r["status"] = "act_victory"
	st_r["pending_modal"] = {"kind": "act_victory", "relic_offers": [RogueliteCatalog.RELICS["relic_ember_lantern"]], "relic_claimed": false}
	store.save_run(st_r)
	var bad_rel := eng.claim_relic(rid_r, "relic_gold_pouch")
	if bool(bad_rel["ok"]):
		store.delete_run(rid_r)
		return "Regression: claim_relic allowed claiming an unoffered relic!"
	var good_rel := eng.claim_relic(rid_r, "relic_ember_lantern")
	if not bool(good_rel["ok"]):
		store.delete_run(rid_r)
		return "Regression: Valid act_victory relic claim failed!"
	var dup_rel := eng.claim_relic(rid_r, "relic_ember_lantern")
	if bool(dup_rel["ok"]):
		store.delete_run(rid_r)
		return "Regression: act_victory allowed claiming multiple boss relics!"

	# 3. Curio promote_lead must reject when lead hero is already Tier 3 (no gold wasted)!
	st_r = store.load_run(rid_r)
	st_r["status"] = "curio"
	st_r["gold"] = 100
	st_r["squad"][0]["tier"] = 3
	st_r["pending_modal"] = {"kind": "curio", "curio": RogueliteCatalog.CURIOS[2]} # curio_shrine_iron
	store.save_run(st_r)
	var max_p := eng.resolve_curio(rid_r, "pay")
	if bool(max_p["ok"]) or int(store.load_run(rid_r)["gold"]) != 100:
		store.delete_run(rid_r)
		return "Regression: Curio promote_lead charged gold on a Tier 3 hero!"

	# 4. Curio relic_gold_pouch must grant +50g via shared _grant_relic helper!
	st_r = store.load_run(rid_r)
	st_r["gold"] = 50
	st_r["relics"] = []
	eng._grant_relic(st_r, "relic_gold_pouch")
	if int(st_r["gold"]) != 100 or not (st_r["relics"] as Array).has("relic_gold_pouch"):
		store.delete_run(rid_r)
		return "Regression: _grant_relic did not award +50g for relic_gold_pouch!"

	# 5. Tavern recruit must respect Ascension 13 (-2 Max HP) scaling!
	st_r["status"] = "tavern"
	var base_rec: Dictionary = RogueliteCatalog.get_heroes()["stephan"]
	st_r["pending_modal"] = {"kind": "tavern", "recruits": [base_rec], "used_recruit": false, "heal_cost": 20, "promote_cost": 40}
	store.save_run(st_r)
	var trec := eng.tavern_action(rid_r, "recruit", 1, 0)
	if not bool(trec["ok"]):
		store.delete_run(rid_r)
		return "Regression: Tavern recruit failed: %s" % str(trec)
	if int(trec["state"]["squad"][1]["hp_max"]) != int(base_rec["hp_max"]) - 2:
		store.delete_run(rid_r)
		return "Regression: Tavern recruit bypassed Ascension 13 (-2 Max HP) scaling!"

	store.delete_run(rid_r)
	return ""
