class_name TestRogueliteEngine
extends RefCounted

## 1-to-1 V-Model test module for RogueliteEngine.gd:
## Runs a full automated 3-Act Victory + Endless Act 4 entry + Daily Seed + Die-Forge + Tavern test!

static func run() -> String:
	var store := MetaStore.new("user://test_roguelite_engine_sim")
	for existing in store.list_runs():
		store.delete_run(str(existing["run_id"]))
	store.save_profile({"max_ascension_unlocked": 0, "seen_cutscenes": {}, "total_runs": 0, "total_wins": 0, "best_score": 0, "best_endless_act": 0})

	var eng := RogueliteEngine.new(store, 9001)
	var st := eng.create_run(["mc_default", "stephan", "celeste"], 0)
	var rid: String = str(st["run_id"])
	if (st["squad"] as Array).size() != 3:
		return "Run initialization failed"

	# Play through Acts 1 -> 2 -> 3 -> Act 3 Boss Victory -> Endless Act 4!
	var reached_act4 := false
	var forged_once := false
	var steps := 0
	while steps < 450:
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
			for o in offers:
				if not bool(o.get("bought", false)) and int(st["gold"]) >= int(o.get("price", 999999)):
					eng.claim_relic(rid, str(o["id"]))
					break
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
	if int(prof["max_ascension_unlocked"]) < 1:
		return "Act 3 clear did not unlock Ascension 1"

	# --- REGRESSION TESTS (Adversarial Bug Hunt) ---
	# 1. Vault skip with relic_skeleton_key must NOT pay bonus_gold a second time!
	var st_r := eng.create_run(["mc_default", "feathered_armor", "alchemist_boss"], 13)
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
	st_r["pending_modal"] = {"kind": "curio", "curio": RogueliteCatalog.CURIOS[1]} # curio_anvil
	store.save_run(st_r)
	var max_p := eng.resolve_curio(rid_r, "promote")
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

	# 5. Tavern recruit must respect Ascension 13 (-2 Max HP) scaling & deduct 30g!
	st_r["status"] = "tavern"
	st_r["gold"] = 100
	var base_rec: Dictionary = RogueliteCatalog.get_heroes()["stephan"]
	st_r["pending_modal"] = {"kind": "tavern", "recruits": [base_rec], "used_recruit": false, "heal_cost": 20, "promote_cost": 40, "recruit_cost": 30}
	store.save_run(st_r)
	var trec := eng.tavern_action(rid_r, "recruit", 1, 0)
	if not bool(trec["ok"]):
		store.delete_run(rid_r)
		return "Regression: Tavern recruit failed: %s" % str(trec)
	if int(trec["state"]["gold"]) != 70:
		store.delete_run(rid_r)
		return "Regression: Tavern recruit did not deduct 30g! Expected 70, got %d" % int(trec["state"]["gold"])
	if int(trec["state"]["squad"][1]["hp_max"]) != int(base_rec["hp_max"]) - 2:
		store.delete_run(rid_r)
		return "Regression: Tavern recruit bypassed Ascension 13 (-2 Max HP) scaling!"

	# 6. Tavern Rest and Promote must be mutually exclusive (pick one per visit)!
	st_r = store.load_run(rid_r)
	st_r["status"] = "tavern"
	st_r["gold"] = 200
	var h0_max: int = int(st_r["squad"][0]["hp_max"])
	var h1_max: int = int(st_r["squad"][1]["hp_max"])
	st_r["squad"][0]["hp"] = int(roundf(float(h0_max) * 0.40))
	st_r["squad"][1]["hp"] = h1_max
	st_r["pending_modal"] = {"kind": "tavern", "recruits": [base_rec], "used_heal": false, "used_promote": false, "used_recruit": false, "heal_cost": 20, "promote_cost": 40}
	store.save_run(st_r)
	var r_heal := eng.tavern_action(rid_r, "heal", 0, 0)
	if not bool(r_heal["ok"]):
		store.delete_run(rid_r)
		return "Regression: Tavern rest failed: %s" % str(r_heal)
	var expected_45: int = maxi(1, int(roundf(float(h0_max) * 0.45)))
	if int(r_heal["state"]["squad"][0]["hp"]) != expected_45 or int(r_heal["state"]["squad"][1]["hp"]) != h1_max:
		store.delete_run(rid_r)
		return "Regression: Tavern rest should cap at 45%% HP (%d) and keep full-HP ally at %d, got %d and %d" % [expected_45, h1_max, int(r_heal["state"]["squad"][0]["hp"]), int(r_heal["state"]["squad"][1]["hp"])]
	var r_prom_after_heal := eng.tavern_action(rid_r, "promote", 0, 0)
	if bool(r_prom_after_heal["ok"]):
		store.delete_run(rid_r)
		return "Regression: Tavern allowed BOTH rest and promote in the same visit!"

	# 7. Relic Merchant: 3 mutually exclusive options, no restock, insufficient-gold rejection, and leaving via claim_bonus_gold_or_skip
	st_r = store.load_run(rid_r)
	st_r["status"] = "vault"
	st_r["relics"] = []
	var o1: Dictionary = (RogueliteCatalog.RELICS["relic_ember_lantern"] as Dictionary).duplicate(true)
	o1["price"] = 40
	o1["bought"] = false
	o1["is_boon"] = false
	var o2: Dictionary = (RogueliteCatalog.RELICS["relic_tori_tome"] as Dictionary).duplicate(true)
	o2["price"] = 50
	o2["bought"] = false
	o2["is_boon"] = false
	var o3: Dictionary = (RogueliteCatalog.RELICS["relic_ancient_map"] as Dictionary).duplicate(true)
	o3["price"] = 120
	o3["bought"] = false
	o3["is_boon"] = false
	st_r["gold"] = 100
	st_r["pending_modal"] = {"kind": "vault", "offers": [o1, o2, o3]}
	store.save_run(st_r)
	var buy_poor := eng.claim_relic(rid_r, "relic_ancient_map")
	if bool(buy_poor["ok"]) or int(store.load_run(rid_r)["gold"]) != 100 or str(store.load_run(rid_r)["status"]) != "vault":
		store.delete_run(rid_r)
		return "Regression: Relic Merchant allowed purchase with insufficient gold!"
	var restock_v := eng.reroll_draft_offers(rid_r)
	if bool(restock_v["ok"]):
		store.delete_run(rid_r)
		return "Regression: Relic Merchant should not allow restock/reroll!"
	var buy1 := eng.claim_relic(rid_r, "relic_ember_lantern")
	if not bool(buy1["ok"]) or int(buy1["state"]["gold"]) != 60 or str(buy1["state"]["status"]) != "map":
		store.delete_run(rid_r)
		return "Regression: Relic Merchant purchase should deduct gold and return to map immediately!"
	var buy2 := eng.claim_relic(rid_r, "relic_tori_tome")
	if bool(buy2["ok"]):
		store.delete_run(rid_r)
		return "Regression: Relic Merchant options must be mutually exclusive!"
	st_r = store.load_run(rid_r)
	st_r["status"] = "vault"
	st_r["pending_modal"] = {"kind": "vault", "offers": [o1, o2, o3]}
	store.save_run(st_r)
	var leave_v := eng.claim_bonus_gold_or_skip(rid_r)
	if not bool(leave_v["ok"]) or str(leave_v["state"]["status"]) != "map":
		store.delete_run(rid_r)
		return "Regression: Relic Merchant claim_bonus_gold_or_skip did not return to map"

	# 8. reroll_draft_offers gold deduction and +10g cost escalation
	st_r = store.load_run(rid_r)
	st_r["status"] = "forge"
	st_r["gold"] = 100
	st_r["pending_modal"] = {"kind": "forge", "offers": RunMapEngine.roll_forge_offers(1, 3, RandomNumberGenerator.new()), "reroll_cost": 20}
	store.save_run(st_r)
	var rr1 := eng.reroll_draft_offers(rid_r)
	if not bool(rr1["ok"]) or int(rr1["state"]["gold"]) != 80 or int(rr1["state"]["pending_modal"]["reroll_cost"]) != 30:
		store.delete_run(rid_r)
		return "Regression: reroll_draft_offers #1 failed gold/cost escalation"
	var rr2 := eng.reroll_draft_offers(rid_r)
	if not bool(rr2["ok"]) or int(rr2["state"]["gold"]) != 50 or int(rr2["state"]["pending_modal"]["reroll_cost"]) != 40:
		store.delete_run(rid_r)
		return "Regression: reroll_draft_offers #2 failed gold/cost escalation"

	# 9. Blind Tarot (curio_seer: 3 choices, no leave/decline, Good/Bad SFX) & Blind Chest (curio_vault blind_chest)
	var seer_curio: Dictionary = RogueliteCatalog.CURIOS[2]
	var seer_choices: Array = seer_curio.get("choices", [])
	if seer_choices.size() != 3:
		store.delete_run(rid_r)
		return "curio_seer must have exactly 3 tarot choices, got %d" % seer_choices.size()
	for sc in seer_choices:
		if str(sc.get("op", "")) == "leave_curio" or str(sc.get("id", "")) == "leave":
			store.delete_run(rid_r)
			return "curio_seer must NOT have a leave/decline choice!"

	var valid_tarot_sfx := ["nat20", "coin_pickup", "tavern_heal", "curse_flip", "hollowed"]
	for _ti in range(8):
		st_r = store.load_run(rid_r)
		st_r["status"] = "curio"
		st_r["pending_modal"] = {"kind": "curio", "curio": seer_curio}
		store.save_run(st_r)
		var seer_draw := eng.resolve_curio(rid_r, "tarot_moon")
		if not bool(seer_draw["ok"]) or str(seer_draw["state"]["status"]) != "map":
			store.delete_run(rid_r)
			return "Regression: Blind Tarot (tarot_moon) failed: %s" % str(seer_draw)
		if not (str(seer_draw.get("sfx", "")) in valid_tarot_sfx):
			store.delete_run(rid_r)
			return "Regression: Blind Tarot did not return valid Good/Bad sfx key: %s" % str(seer_draw.get("sfx", ""))

	var valid_chest_sfx := ["relic_pickup", "coin_pickup", "hollowed"]
	st_r = store.load_run(rid_r)
	st_r["status"] = "curio"
	st_r["pending_modal"] = {"kind": "curio", "curio": RogueliteCatalog.CURIOS[3]} # curio_vault
	store.save_run(st_r)
	var chest_open := eng.resolve_curio(rid_r, "relic")
	if not bool(chest_open["ok"]) or str(chest_open["state"]["status"]) != "map" or not (str(chest_open.get("sfx", "")) in valid_chest_sfx):
		store.delete_run(rid_r)
		return "Regression: Blind Chest (blind_chest) failed or missed sfx: %s" % str(chest_open)

	# 9b. Spurned Hero Revenge loop: unselected Tavern recruits enter spurned_heroes, spawn in Endless Act 4 with "revenge" status, and defeating them redeems them!
	st_r = store.load_run(rid_r)
	st_r["status"] = "tavern"
	st_r["spurned_heroes"] = []
	var spurn_rec: Dictionary = RogueliteCatalog.get_heroes()["sova"]
	st_r["pending_modal"] = {"kind": "tavern", "recruits": [spurn_rec], "used_heal": false, "used_promote": false, "used_recruit": false}
	store.save_run(st_r)
	eng.tavern_action(rid_r, "leave", 0, 0)
	st_r = store.load_run(rid_r)
	if not (st_r.get("spurned_heroes", []) as Array).has("sova"):
		store.delete_run(rid_r)
		return "Spurned Hero loop: leaving Tavern without recruiting sova did not add sova to spurned_heroes!"
	st_r["act"] = 4
	st_r["spurned_heroes"] = ["sova", "jinn", "celeste"] # >=3 guarantees 100% revenge spawn in Endless Act 4
	var rev_c := CombatEngine.start_combat(st_r, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", RandomNumberGenerator.new())
	var found_rev_en := false
	for en in rev_c["enemies"]:
		if bool(en.get("is_revenge_hero", false)) and int((en.get("statuses", {}) as Dictionary).get("revenge", 0)) > 0:
			found_rev_en = true
	if not found_rev_en:
		store.delete_run(rid_r)
		return "Spurned Hero loop: Endless Act 4 combat did not spawn revenge hero with 'revenge' status!"
	st_r["status"] = "combat"
	st_r["combat"] = rev_c
	st_r["combat"]["status"] = "victory"
	eng._check_post_combat(st_r, RandomNumberGenerator.new())
	var defeated_rev_id: String = ""
	for en in rev_c["enemies"]:
		if bool(en.get("is_revenge_hero", false)):
			defeated_rev_id = str(en.get("revenge_hero_id", ""))
	if not defeated_rev_id.is_empty() and (st_r.get("spurned_heroes", []) as Array).has(defeated_rev_id):
		store.delete_run(rid_r)
		return "Spurned Hero loop: defeating revenge hero %s did not redeem them from spurned_heroes!" % defeated_rev_id

	# 10. Endless Act 4+ monotonic enemy HP, Tier 4 promotion, all-24-relics Endless Boons & Trophy, and retiring victorious
	if RogueliteEngine.max_hero_tier_for_act(4) != 4:
		store.delete_run(rid_r)
		return "Regression: max_hero_tier_for_act(4) expected 4, got %d" % RogueliteEngine.max_hero_tier_for_act(4)

	st_r = store.load_run(rid_r)
	st_r["act"] = 3
	var c_act3 := CombatEngine.start_combat(st_r, ["boss_camille"], "boss", "13_crimson_throne.png", RandomNumberGenerator.new())
	var hp_camille: int = int(c_act3["enemies"][0]["hp_max"])
	st_r["act"] = 4
	var c_act4 := CombatEngine.start_combat(st_r, ["boss_voss"], "boss", "06_lightning_lab.png", RandomNumberGenerator.new())
	var hp_voss4: int = int(c_act4["enemies"][0]["hp_max"])
	if hp_voss4 <= hp_camille:
		store.delete_run(rid_r)
		return "Regression: Endless Act 4 Boss Voss HP (%d) must exceed Act 3 Boss Camille HP (%d)" % [hp_voss4, hp_camille]

	# Tier 4 promotion allowed in Act 4
	st_r["status"] = "tavern"
	st_r["gold"] = 200
	st_r["squad"][0]["tier"] = 3
	st_r["pending_modal"] = {"kind": "tavern", "recruits": [base_rec], "used_heal": false, "used_promote": false, "used_recruit": false, "heal_cost": 25, "promote_cost": 60}
	store.save_run(st_r)
	var prom4 := eng.tavern_action(rid_r, "promote", 0, 0)
	if not bool(prom4["ok"]) or int(prom4["state"]["squad"][0]["tier"]) != 4:
		store.delete_run(rid_r)
		return "Regression: Tier 4 promotion in Act 4 failed: %s" % str(prom4)

	# All 24 relics owned -> Endless Boons in Vault + Endless Trophy on Boss clear + retire victorious
	st_r = store.load_run(rid_r)
	st_r["relics"] = RogueliteCatalog.RELICS.keys()
	var boon_stock := eng._build_vault_stock(st_r, RandomNumberGenerator.new())
	if boon_stock.size() != 3 or not bool(boon_stock[0].get("is_boon", false)):
		store.delete_run(rid_r)
		return "Regression: All-24-relics Vault did not stock 3 Endless Boons!"
	st_r["status"] = "combat"
	st_r["act"] = 4
	st_r["act3_cleared"] = true
	st_r["gold"] = 100
	st_r["combat"] = CombatEngine.start_combat(st_r, ["boss_voss"], "boss", "06_lightning_lab.png", RandomNumberGenerator.new())
	st_r["combat"]["status"] = "victory"
	eng._check_post_combat(st_r, RandomNumberGenerator.new())
	if str(st_r["status"]) != "act_victory" or not bool(st_r["pending_modal"].get("endless_trophy", false)):
		store.delete_run(rid_r)
		return "Regression: All-24-relics Act 4 Boss clear did not award Endless Trophy!"
	store.save_run(st_r)
	var retire4 := eng.advance_after_boss(rid_r, false)
	if not bool(retire4["ok"]) or str(retire4["state"]["status"]) != "victory":
		store.delete_run(rid_r)
		return "Regression: Retiring victorious from Act 4 did not set status == 'victory'!"

	# 12. Post-boss advance_after_boss recovers fallen/wounded heroes to 50% max HP (not full) and keeps 80% HP heroes at 80%
	st_r = store.load_run(rid_r)
	st_r["status"] = "act_victory"
	st_r["act"] = 1
	var b0_max: int = int(st_r["squad"][0]["hp_max"])
	var b1_max: int = int(st_r["squad"][1]["hp_max"])
	var b1_80: int = int(roundf(float(b1_max) * 0.80))
	st_r["squad"][0]["hp"] = maxi(1, int(roundf(float(b0_max) * 0.25)))
	st_r["squad"][1]["hp"] = b1_80
	store.save_run(st_r)
	var adv_cap := eng.advance_after_boss(rid_r, true)
	if not bool(adv_cap["ok"]):
		store.delete_run(rid_r)
		return "Regression: advance_after_boss failed: %s" % str(adv_cap)
	var pct: float = 0.40 if int(st_r.get("ascension", 0)) >= 5 else 0.50
	var expected_floor: int = maxi(1, int(roundf(float(b0_max) * pct)))
	if int(adv_cap["state"]["squad"][0]["hp"]) != expected_floor or int(adv_cap["state"]["squad"][1]["hp"]) != b1_80:
		store.delete_run(rid_r)
		return "Regression: Post-boss recovery expected %d%% (%d) and 80%% (%d), got %d and %d" % [int(pct * 100.0), expected_floor, b1_80, int(adv_cap["state"]["squad"][0]["hp"]), int(adv_cap["state"]["squad"][1]["hp"])]

	store.delete_run(rid_r)
	return ""
