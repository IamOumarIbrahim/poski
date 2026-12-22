class_name CombatEngine
extends RefCounted

## Pure deterministic Portrait-Combat Dice-Allocation Engine (Slice & Dice x Darkest Dungeon).
## - Supports 3-Hero Party vs 1-3 Living-Portrait Enemies/Bosses
## - Custom 6-face Ability Dice per hero with Lock + 1 Reroll + Cantrip auto-triggers
## - Anti-scum Undo Stack (reverts die allocations freely; clears on Reroll)
## - All 16 Face Kinds, 8 Statuses, 24 Relics, 6 Tinctures, 14 Duo Synergies, 20 Ascensions, Boss Phase II & Revenge Enemies
## - Live Incoming / Lethal Preview + 12-Expression Snaps & 5-Word Combat Bark Event Stream

static func start_combat(run_state: Dictionary, enemy_ids: Array, node_type: String, bg_file: String, rng: RandomNumberGenerator) -> Dictionary:
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var enemies_cat: Dictionary = RogueliteCatalog.get_enemies()
	var relics: Array = run_state.get("relics", [])
	var asc: int = int(run_state.get("ascension", 0))
	var act: int = int(run_state.get("act", 1))
	var squad_ids: Array = []
	var heroes: Array = []

	for h_raw in run_state.get("squad", []):
		var h: Dictionary = (h_raw as Dictionary).duplicate(true)
		squad_ids.append(str(h["id"]))
		h["shield"] = 0
		h["statuses"] = {
			"poison": 0, "shock": 0, "blessed": 0, "empower": 0,
			"ember_ward": 0, "hollowed": 0, "cursed": 0, "inspired": 0,
		}
		h["rolled_face_idx"] = 0
		h["rolled_face"] = {}
		h["locked"] = false
		h["used"] = false
		h["expression"] = "calm"
		h["bark"] = ""
		h["alive"] = int(h["hp"]) > 0
		# Hero passives at battle start
		var cid: String = str(h["id"])
		if cid == "mc_default":
			h["statuses"]["ember_ward"] = 1
		if cid == "stephan":
			h["shield"] = int(h["shield"]) + 4
		if relics.has("relic_ember_lantern"):
			h["shield"] = int(h["shield"]) + 3
			h["statuses"]["ember_ward"] = int(h["statuses"]["ember_ward"]) + 1
		if relics.has("relic_tori_tome"):
			h["statuses"]["blessed"] = int(h["statuses"]["blessed"]) + 1
		heroes.append(h)

	var active_duos: Array = RogueliteCatalog.active_duos_for_squad(squad_ids)
	var has_duo := func(did: String) -> bool:
		for d in active_duos:
			if str(d["id"]) == did:
				return true
		return false

	if has_duo.call("duo_ashen_eclipse"):
		for h in heroes:
			if bool(h["alive"]):
				h["statuses"]["ember_ward"] = int(h["statuses"]["ember_ward"]) + 1

	# Build enemies with Act/Endless/Ascension scaling (NEVER spawn a hero currently in the player's squad!)
	var clean_enemy_ids: Array = _sanitize_enemy_ids(enemy_ids, squad_ids, act, node_type, rng)
	var enemies: Array = []
	var endless_mult: float = 1.0
	if act >= 4:
		var biome_act_e: int = ((act - 1) % 3) + 1
		var biome_norm: float = 1.35 if biome_act_e == 1 else (1.18 if biome_act_e == 2 else 1.0)
		endless_mult = biome_norm * (1.0 + float(act - 3) * 0.22)
	for i in range(clean_enemy_ids.size()):
		var eid: String = str(clean_enemy_ids[i])
		var tmpl: Dictionary = enemies_cat.get(eid, enemies_cat["en_synod_acolyte"])
		var base_hp: float = float(tmpl["hp"]) * endless_mult
		var tier_s: String = str(tmpl.get("tier", "normal"))
		if tier_s == "boss":
			if asc >= 16:
				base_hp *= 1.30
			elif asc >= 2:
				base_hp *= 1.15
		elif tier_s == "elite":
			if asc >= 10:
				base_hp *= 1.20
		else:
			if asc >= 7:
				base_hp *= 1.15
		var final_hp: int = maxi(6, int(roundf(base_hp)))
		var ew_start: int = (2 if eid == "boss_isolde" else 0) + (1 if (tier_s == "boss" and act >= 2 and asc >= 12) else 0)
		var en := {
			"uid": "e_%d" % i,
			"id": eid,
			"name": str(tmpl["name"]),
			"portrait_id": str(tmpl["portrait_id"]),
			"tier": tier_s,
			"is_boss": (tier_s == "boss"),
			"phase": 1,
			"last_intent_idx": -1,
			"phase2_dmg_bonus": 0,
			"trait": (tmpl.get("trait", {}) as Dictionary).duplicate(true),
			"phase2": (tmpl.get("phase2", {}) as Dictionary).duplicate(true),
			"hp": final_hp,
			"hp_max": final_hp,
			"shield": 4 if (tier_s == "elite" and asc >= 4) else 0,
			"statuses": {"poison": 0, "shock": 0, "blessed": 0, "ember_ward": ew_start},
			"intents": (tmpl["intents"] as Array).duplicate(true),
			"intent": {},
			"expression": "aggression" if tier_s == "boss" else "calm",
			"bark": "",
			"alive": true,
		}
		enemies.append(en)

	var revenge_callout: String = ""
	if act >= 4 and (node_type in ["skirmish", "elite"]) and not enemies.is_empty():
		var spurned_pool: Array = []
		for sid_raw in run_state.get("spurned_heroes", []):
			var sid: String = str(sid_raw)
			if not squad_ids.has(sid) and heroes_cat.has(sid):
				spurned_pool.append(sid)
		if not spurned_pool.is_empty() and (spurned_pool.size() >= 3 or rng.randf() < 0.75):
			var rev_hid: String = str(spurned_pool[rng.randi_range(0, spurned_pool.size() - 1)])
			var rev_en: Dictionary = _build_revenge_enemy(rev_hid, act, asc, endless_mult, "e_0", relics.has("relic_fog_censer"))
			enemies[0] = rev_en
			var short_name: String = str(rev_en["name"]).split(",")[0].to_lower()
			revenge_callout = "%s seeks revenge!" % short_name

	var base_rerolls: int = 1
	if relics.has("relic_fletch_gear"):
		base_rerolls += 1

	var turn1_bonus: int = 0
	if has_duo.call("duo_ashen_eclipse"):
		turn1_bonus += 1
	for h in heroes:
		if bool(h["alive"]) and (str(h["id"]) == "gnome_tinkerer" or str(h["id"]) == "vex"):
			turn1_bonus += 1
	if node_type == "boss" and asc >= 18:
		turn1_bonus -= 1

	var combat := {
		"node_type": node_type,
		"bg": bg_file,
		"act": act,
		"ascension": asc,
		"relics": relics.duplicate(),
		"active_duos": active_duos,
		"heroes": heroes,
		"enemies": enemies,
		"turn": 1,
		"eclipse": 0, # -2 Total Umbra (all +3 dmg) .. 0 Twilight Balance (cross for +2) .. +2 Total Radiance (+2 sh/heal)
		"rerolls_max": base_rerolls,
		"rerolls_left": maxi(0, base_rerolls + turn1_bonus),
		"hollow_rerolls_max": 3,
		"status": "active",
		"undo_stack": [],
		"counters": {
			"rerolls_total": 0,
			"rerolls_turn": 0,
			"hollow_rerolls_turn": 0,
			"casts_turn": 0,
			"strikes_combat": 0,
			"strikes_turn": 0,
			"kills_combat": 0,
			"straw_charm_shattered": false,
			"next_die_bonus": 0,
			"black_cat_used_turn": false,
			"baski_attack_used_turn": false,
		},
		"events": [],
		"fx_events": [],
		"rng_state": rng.state,
	}

	if relics.has("relic_fog_censer"):
		for en in combat["enemies"]:
			_apply_enemy_debuff(combat, en, "poison", 2)
	_roll_enemy_intents(combat, rng)
	_roll_hero_dice(combat, rng, false)
	if not revenge_callout.is_empty():
		_emit_fx(combat, {"type": "callout", "text": revenge_callout, "color": "crimson"})
	combat["rng_state"] = rng.state
	combat["preview"] = compute_incoming_preview(combat)
	return combat


static func _build_revenge_enemy(hero_id: String, act: int, asc: int, endless_mult: float, uid: String, has_fog: bool) -> Dictionary:
	var tmpl: Dictionary = RogueliteCatalog.get_heroes().get(hero_id, {})
	var hp_base: float = float(int(tmpl.get("hp_max", 20)) + 12) * endless_mult
	if asc >= 10:
		hp_base *= 1.20
	var hp: int = maxi(16, int(roundf(hp_base)))
	var intents: Array = []
	for f in tmpl.get("faces", []):
		var fkind: String = str(f.get("kind", "blank"))
		if fkind == "blank" or fkind == "reroll" or fkind == "copy_die" or fkind == "cleanse" or fkind == "empower" or fkind == "steal_shield":
			continue
		var ikind: String = ""
		match fkind:
			"strike", "execute":
				ikind = "attack"
			"cleave":
				ikind = "attack_all"
			"shield", "shield_all":
				ikind = "shield"
			"heal", "heal_all":
				ikind = "heal_self"
			"poison":
				ikind = "poison"
			"shock":
				ikind = "shock"
			"curse_flip":
				ikind = "hollow"
		if not ikind.is_empty():
			var ival: int = maxi(3, int(f.get("value", 3)) + 2)
			intents.append({"kind": ikind, "value": ival, "label": str(f.get("label", ikind))})
	if intents.size() < 2:
		intents = [
			{"kind": "attack", "value": 8, "label": "vengeful strike 8"},
			{"kind": "attack_all", "value": 5, "label": "spurned wrath 5"},
		]
	return {
		"uid": uid,
		"id": "revenge_" + hero_id,
		"name": "%s, the Spurned" % str(tmpl.get("name", hero_id)).split(",")[0],
		"portrait_id": hero_id,
		"tier": "elite",
		"is_boss": false,
		"is_revenge_hero": true,
		"revenge_hero_id": hero_id,
		"phase": 1,
		"last_intent_idx": -1,
		"phase2_dmg_bonus": 0,
		"trait": {},
		"phase2": {},
		"hp": hp,
		"hp_max": hp,
		"shield": 4 if asc >= 4 else 0,
		"statuses": {"poison": 0, "shock": 0, "blessed": 0, "ember_ward": 0, "revenge": 1},
		"intents": intents,
		"intent": {},
		"expression": "aggression",
		"bark": "",
		"alive": true,
	}


static func _has_duo(combat: Dictionary, duo_id: String) -> bool:
	for d in combat.get("active_duos", []):
		if str(d.get("id", "")) == duo_id:
			return true
	return false


static func _has_hero(combat: Dictionary, hero_id: String) -> bool:
	for h in combat.get("heroes", []):
		if str(h.get("id", "")) == hero_id and bool(h.get("alive", false)):
			return true
	return false


static func _has_relic(combat: Dictionary, relic_id: String) -> bool:
	return (combat.get("relics", []) as Array).has(relic_id)


static func _sanitize_enemy_ids(enemy_ids: Array, squad_ids: Array, act: int, node_type: String, rng: RandomNumberGenerator) -> Array:
	var enemies_cat: Dictionary = RogueliteCatalog.get_enemies()
	var biome_act: int = ((act - 1) % 3) + 1
	var used_ids: Array = []
	var out: Array = []
	for eid_raw in enemy_ids:
		var eid: String = str(eid_raw)
		var tmpl: Dictionary = enemies_cat.get(eid, enemies_cat["en_synod_acolyte"])
		var pid: String = str(tmpl.get("portrait_id", ""))
		if not squad_ids.has(pid):
			out.append(eid)
			used_ids.append(eid)
			continue
		var want_tier: String = str(tmpl.get("tier", "boss" if node_type == "boss" else ("elite" if node_type == "elite" else "normal")))
		var pool_same_act: Array = []
		var pool_any_act: Array = []
		for cand_id in enemies_cat.keys():
			var ce: Dictionary = enemies_cat[cand_id]
			if squad_ids.has(str(ce.get("portrait_id", ""))):
				continue
			if str(ce.get("tier", "")) != want_tier:
				continue
			if int(ce.get("act", 1)) == biome_act:
				pool_same_act.append(str(cand_id))
			pool_any_act.append(str(cand_id))
		var pick_pool: Array = pool_same_act if not pool_same_act.is_empty() else pool_any_act
		var fresh_pool: Array = []
		for c_id in pick_pool:
			if not used_ids.has(c_id):
				fresh_pool.append(c_id)
		var final_pool: Array = fresh_pool if not fresh_pool.is_empty() else pick_pool
		var chosen: String = str(final_pool[rng.randi_range(0, final_pool.size() - 1)]) if not final_pool.is_empty() else eid
		out.append(chosen)
		used_ids.append(chosen)
	return out


static func _emit_fx(combat: Dictionary, fx: Dictionary) -> void:
	if not combat.has("fx_events"):
		combat["fx_events"] = []
	(combat["fx_events"] as Array).append(fx)


static func _shift_eclipse(combat: Dictionary, delta: int) -> void:
	if delta == 0:
		return
	var old_e: int = int(combat.get("eclipse", 0))
	var new_e: int = clampi(old_e + delta, -2, 2)
	combat["eclipse"] = new_e
	if old_e != 0 and new_e == 0:
		combat["counters"]["next_die_bonus"] = int(combat["counters"].get("next_die_bonus", 0)) + 2
		_emit_ev(combat, "", "smile", "", "empower", false, "", "", "")
		_emit_fx(combat, {"type": "callout", "text": "twilight surge: next die +2!", "color": "gold"})
	elif new_e == -2 and old_e != -2:
		_emit_ev(combat, "", "aggression", "", "", false, "", "", "")
		_emit_fx(combat, {"type": "callout", "text": "total umbra: all attacks +3!", "color": "crimson"})
	elif new_e == 2 and old_e != 2:
		_emit_ev(combat, "", "smile", "", "", false, "", "", "")
		_emit_fx(combat, {"type": "callout", "text": "total radiance: +2 shield & heal!", "color": "cyan"})


static func _emit_ev(combat: Dictionary, actor_id: String, expr: String, bark: String, sfx: String = "", motif: bool = false, vocal: String = "", voice_line: String = "", narrator: String = "") -> void:
	(combat["events"] as Array).append({
		"actor_id": actor_id,
		"expr": expr,
		"bark": bark,
		"sfx": sfx,
		"motif": motif,
		"vocal": vocal,
		"voice_line": voice_line,
		"narrator": narrator,
	})


static func _set_hero_expr(combat: Dictionary, h: Dictionary, expr: String, bark_key: String = "", custom_bark: String = "", sfx: String = "", emit_voice: bool = true) -> void:
	h["expression"] = expr
	var b: String = custom_bark
	if b.is_empty() and not bark_key.is_empty():
		var hcat: Dictionary = RogueliteCatalog.get_heroes().get(str(h["id"]), {})
		b = str(hcat.get("barks", {}).get(bark_key, ""))
	if not b.is_empty():
		h["bark"] = b
	_emit_ev(combat, str(h["id"]), expr, b, sfx, false, "", bark_key if emit_voice else "")


static func _roll_enemy_intents(combat: Dictionary, rng: RandomNumberGenerator, target_enemy_idx: int = -1) -> void:
	var living_h: Array[int] = []
	for i in range((combat["heroes"] as Array).size()):
		if bool(combat["heroes"][i]["alive"]):
			living_h.append(i)
	if living_h.is_empty():
		return
	var asc: int = int(combat.get("ascension", 0))
	var act: int = int(combat.get("act", 1))
	var has_blood_moon_relic: bool = _has_relic(combat, "relic_blood_moon")

	for ei in range((combat["enemies"] as Array).size()):
		if target_enemy_idx >= 0 and ei != target_enemy_idx:
			continue
		var en: Dictionary = combat["enemies"][ei]
		if not bool(en["alive"]):
			en["intent"] = {}
			continue
		var pool: Array = en["intents"]
		var last_idx: int = int(en.get("last_intent_idx", -1))
		var pick_idx: int = rng.randi_range(0, pool.size() - 1)
		if pool.size() > 1 and pick_idx == last_idx:
			pick_idx = (pick_idx + rng.randi_range(1, pool.size() - 1)) % pool.size()
		en["last_intent_idx"] = pick_idx
		var raw: Dictionary = (pool[pick_idx] as Dictionary).duplicate(true)
		var kind: String = str(raw["kind"])
		var val: int = int(raw["value"])
		if act >= 4:
			var endless_depth: int = act - 3
			if kind in ["poison", "poison_all"]:
				val += int(endless_depth / 2)
			else:
				var biome_act_i: int = ((act - 1) % 3) + 1
				var biome_dmg_floor: int = 2 if biome_act_i == 1 else (1 if biome_act_i == 2 else 0)
				val += biome_dmg_floor + endless_depth
		if kind in ["attack", "attack_all", "shock", "hollow"]:
			var tier_s: String = str(en.get("tier", "normal"))
			if tier_s == "normal" and asc >= 3:
				val += 1
			if tier_s == "elite" and asc >= 4:
				val += 1
			if tier_s == "boss" and asc >= 8:
				val += 1
			if act >= 3 and asc >= 14:
				val += 1
			if asc >= 19:
				val += 1
			if has_blood_moon_relic:
				val += 1
		if kind in ["attack", "attack_all", "shock", "hollow", "heal_self"]:
			val += int(en.get("phase2_dmg_bonus", 0))
		if kind in ["poison", "poison_all"]:
			if asc >= 17:
				val += 1
		raw["value"] = val
		raw["target_hero_idx"] = living_h[rng.randi_range(0, living_h.size() - 1)]
		en["intent"] = raw
		en["expression"] = "aggression" if kind in ["attack", "attack_all", "hollow", "shock"] else "thoughtfulness"


static func _roll_hero_dice(combat: Dictionary, rng: RandomNumberGenerator, only_unlocked: bool, emit_voice: bool = true) -> void:
	var rolled_idxs: Array[int] = []
	for i in range((combat["heroes"] as Array).size()):
		var h: Dictionary = combat["heroes"][i]
		if not bool(h["alive"]):
			h["used"] = true
			continue
		if only_unlocked and (bool(h["locked"]) or bool(h["used"])):
			continue
		var faces: Array = h["faces"]
		var f_idx: int = rng.randi_range(0, faces.size() - 1)
		h["rolled_face_idx"] = f_idx
		var rf: Dictionary = (faces[f_idx] as Dictionary).duplicate(true)
		# Hollowed status turns 1 rolled face into a temporary blank
		var was_hollowed := false
		if int(h["statuses"].get("hollowed", 0)) > 0 and str(rf["kind"]) != "blank":
			h["statuses"]["hollowed"] = int(h["statuses"]["hollowed"]) - 1
			rf = RogueliteCatalog.face("blank", 0, "hollowed!", "self")
			was_hollowed = true
			_set_hero_expr(combat, h, "sadness", "", "my die went hollow!", "hollowed", emit_voice)
		h["rolled_face"] = rf
		h["used"] = false
		rolled_idxs.append(i)

		# Blank triggers (Relic / Boss Trait)
		if str(rf["kind"]) == "blank":
			if not was_hollowed:
				_set_hero_expr(combat, h, "awkwardness", "blank", "", "blank", emit_voice)
			if _has_relic(combat, "relic_crow_feather"):
				for ally in combat["heroes"]:
					if bool(ally["alive"]):
						ally["shield"] = int(ally["shield"]) + 3
				_emit_ev(combat, str(h["id"]), "smile", "", "shield", false)
			for en in combat["enemies"]:
				if bool(en["alive"]) and str(en.get("id", "")) == "boss_jinn":
					var j_it: Dictionary = en.get("intent", {})
					if not j_it.is_empty() and str(j_it.get("kind", "")) in ["attack", "attack_all", "shock", "hollow"]:
						j_it["value"] = int(j_it.get("value", 0)) + 2
						_emit_fx(combat, {"type": "callout", "text": "oathbreaker: jinn +2 attack!", "color": "crimson"})
	# Resolve Cantrip faces left-to-right as real casts
	for hi in rolled_idxs:
		if str(combat.get("status", "")) != "active":
			break
		var ch: Dictionary = combat["heroes"][hi]
		if bool(ch["alive"]) and not bool(ch["used"]):
			var crf: Dictionary = ch.get("rolled_face", {})
			if str(crf.get("keyword", "")) == "cantrip":
				_trigger_cantrip(combat, hi, crf)


static func _trigger_cantrip(combat: Dictionary, h_or_idx, rf: Dictionary, _emit_voice: bool = true) -> void:
	var hero_idx: int = int(h_or_idx) if (h_or_idx is int) else (combat["heroes"] as Array).find(h_or_idx)
	if hero_idx < 0:
		return
	var expected_t: String = str(rf.get("target", "self"))
	var t_side: String = expected_t
	var t_idx: int = hero_idx
	if expected_t == "all_enemies" or expected_t == "all_allies":
		t_idx = 0
	elif expected_t == "enemy":
		t_idx = -1
		for ei in range((combat["enemies"] as Array).size()):
			if bool(combat["enemies"][ei]["alive"]):
				t_idx = ei
				break
		if t_idx < 0:
			return
	allocate_die(combat, hero_idx, t_side, t_idx, false)


static func eclipse_delta_for_face(rf: Dictionary) -> int:
	var kind: String = str(rf.get("kind", "blank"))
	if kind in ["strike", "cleave", "execute", "poison", "shock", "steal_shield", "curse_flip"]:
		return -1
	if kind in ["shield", "shield_all", "heal", "heal_all", "empower", "cleanse"]:
		return 1
	return 0


static func preview_attack_on_enemy(combat: Dictionary, hero_idx: int, enemy_idx: int) -> Dictionary:
	var heroes: Array = combat.get("heroes", [])
	var enemies: Array = combat.get("enemies", [])
	if hero_idx < 0 or hero_idx >= heroes.size() or enemy_idx < 0 or enemy_idx >= enemies.size():
		return {}
	var h: Dictionary = heroes[hero_idx]
	var en: Dictionary = enemies[enemy_idx]
	if not bool(h.get("alive", false)) or not bool(en.get("alive", false)):
		return {}
	var rf: Dictionary = h.get("rolled_face", {})
	var kind: String = str(rf.get("kind", "blank"))
	var kw: String = str(rf.get("keyword", ""))
	var val: int = _effective_face_value(combat, h, rf)
	var raw_dmg: int = 0
	var pierce: bool = false
	var is_exec_2x: bool = false
	var stolen_sh: int = 0
	var sh_now: int = int(en.get("shield", 0))
	var en_hp: int = int(en.get("hp", 0))
	var en_max: int = maxi(1, int(en.get("hp_max", 1)))

	var baski_first: bool = (str(h["id"]) == "baski" and not bool(combat["counters"].get("baski_attack_used_turn", false)))
	if kind == "strike":
		raw_dmg = val
		if _has_relic(combat, "relic_iron_dagger") and int(combat["counters"].get("strikes_combat", 0)) == 0:
			raw_dmg += 3
		if baski_first and sh_now > 0:
			raw_dmg += 2
		if _has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0:
			raw_dmg += 2
		if _has_duo(combat, "duo_sanctum_guard") and kw == "ranged" and not bool(combat["counters"].get("night_watch_used", false)):
			raw_dmg += 2
		pierce = (kw == "ranged" or str(h["id"]) == "sova")
	elif kind == "cleave":
		raw_dmg = val
		if baski_first and sh_now > 0:
			raw_dmg += 2
		if _has_duo(combat, "duo_sanctum_guard") and not bool(combat["counters"].get("night_watch_used", false)):
			raw_dmg += 2
		if _has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0:
			raw_dmg += 2
	elif kind == "execute":
		var thresh: float = 0.60 if _has_relic(combat, "relic_emerald_ring") else 0.50
		is_exec_2x = (float(en_hp) <= float(en_max) * thresh)
		var exec_val: int = val + (1 if (int(en["statuses"].get("shock", 0)) > 0 and _has_hero(combat, "alchemist_boss")) else 0) + (2 if (baski_first and sh_now > 0) else 0)
		raw_dmg = exec_val * 2 if is_exec_2x else maxi(1, int(round(float(exec_val) * 0.75)))
		pierce = (kw == "ranged")
	elif kind == "shock":
		raw_dmg = val
	elif kind == "steal_shield":
		var stolen: int = mini(sh_now, val)
		stolen_sh = stolen
		sh_now -= stolen
		raw_dmg = 0
	elif kind == "curse_flip":
		var has_alch: bool = _has_hero(combat, "alchemist_boss")
		var already_shocked: bool = int(en["statuses"].get("shock", 0)) > 0
		var hit1: int = val + (1 if already_shocked and has_alch else 0)
		var blk1: int = mini(sh_now, hit1)
		var sh_after1: int = sh_now - blk1
		var hp_dmg1: int = hit1 - blk1
		var hp_after1: int = maxi(0, en_hp - hp_dmg1)
		var total_eff: int = hit1
		var total_hp_dmg: int = hp_dmg1
		if str(h["id"]) == "eye_tyrant" and hp_after1 > 0:
			var will_be_shocked: bool = already_shocked or int(en["statuses"].get("ember_ward", 0)) == 0
			var hit2: int = 2 + (1 if will_be_shocked and has_alch else 0)
			var blk2: int = mini(sh_after1, hit2)
			total_eff += hit2
			total_hp_dmg += (hit2 - blk2)
		return {
			"kind": kind,
			"val": val,
			"raw_dmg": total_eff,
			"hp_dmg": total_hp_dmg,
			"pierce": false,
			"execute_2x": false,
			"lethal": (total_hp_dmg >= en_hp and total_hp_dmg > 0),
			"stolen": 0,
		}
	elif kind == "poison":
		if _has_hero(combat, "emerald_sorceress") and int(en["statuses"].get("ember_ward", 0)) == 0:
			raw_dmg = 1
			pierce = true

	var eff_dmg: int = raw_dmg
	if kind != "execute" and eff_dmg > 0 and int(en["statuses"].get("shock", 0)) > 0 and _has_hero(combat, "alchemist_boss"):
		eff_dmg += 1
	var hp_dmg: int = eff_dmg if pierce else maxi(0, eff_dmg - sh_now)
	var lethal: bool = (hp_dmg >= en_hp and hp_dmg > 0)
	return {
		"kind": kind,
		"val": val,
		"raw_dmg": eff_dmg,
		"hp_dmg": hp_dmg,
		"pierce": pierce,
		"execute_2x": is_exec_2x,
		"lethal": lethal,
		"stolen": stolen_sh,
	}


static func effective_enemy_intent_value(combat: Dictionary, en: Dictionary) -> int:
	var it: Dictionary = en.get("intent", {})
	if it.is_empty():
		return 0
	var kind: String = str(it.get("kind", ""))
	var shock_pen: int = 2 if _has_hero(combat, "eclipse_shadow") else 1
	var ecl: int = int(combat.get("eclipse", 0))
	var shock_stacks: int = int(en.get("statuses", {}).get("shock", 0))
	var val: int = int(it.get("value", 0))
	if kind in ["attack", "attack_all"]:
		val = maxi(0, val - shock_stacks * shock_pen)
	if val > 0:
		if kind in ["attack", "attack_all", "shock", "hollow"] and ecl == -2:
			val += 3
		elif kind in ["shield", "heal_self"] and ecl == 2:
			val += 2
	return val


static func _effective_face_value(combat: Dictionary, h: Dictionary, rf: Dictionary) -> int:
	var kind: String = str(rf["kind"])
	if kind == "blank" or kind == "copy_die" or kind == "reroll":
		return int(rf.get("value", 0))
	var val: int = int(rf.get("value", 0))
	var tier_bonus: int = maxi(0, int(h.get("tier", 1)) - 1)
	val += tier_bonus
	var st: Dictionary = h["statuses"]
	var bless_mult: int = 2 if _has_hero(combat, "elder_arcanist") else 1
	val += int(st.get("blessed", 0)) * bless_mult
	val += int(st.get("empower", 0))
	val += int(combat["counters"].get("next_die_bonus", 0))
	if _has_relic(combat, "relic_rebel_banner") and int(h["hp"]) * 2 <= int(h["hp_max"]):
		val += 2
	var ecl: int = int(combat.get("eclipse", 0))
	if kind in ["strike", "cleave", "execute", "shock"]:
		if ecl == -2:
			val += 3
		if kind in ["strike", "cleave"]:
			if _has_relic(combat, "relic_crimson_crown"):
				val += 1
			if _has_relic(combat, "relic_blood_moon"):
				val += 2
		if kind == "strike" and str(h["id"]) == "fiddlestik" and int(h["hp"]) * 2 <= int(h["hp_max"]):
			val += 2
		if kind == "shock" and _has_relic(combat, "relic_seal_scroll"):
			val += 2
	elif kind in ["shield", "shield_all"]:
		if ecl == 2:
			val += 2
		if _has_relic(combat, "relic_signet_ring"):
			val += 2
		if str(h["id"]) == "brigette":
			val += 1
	elif kind in ["heal", "heal_all"]:
		if ecl == 2:
			val += 2
		if _has_relic(combat, "relic_vitality_vial"):
			val += 2
		if str(h["id"]) == "celeste":
			val += 1
	elif kind == "poison":
		if _has_relic(combat, "relic_emerald_shard"):
			val += 1
	elif kind == "empower":
		if _has_relic(combat, "relic_academy_crest"):
			val += 1
	if kind in ["strike", "cleave", "execute", "shock", "curse_flip"]:
		if _has_hero(combat, "shadow_duelist") and (int(combat["counters"].get("casts_turn", 0)) % 2 == 1):
			val += 3
	if int(st.get("shock", 0)) > 0 and kind in ["strike", "cleave", "execute", "shock", "curse_flip"]:
		val = maxi(1, val - int(st.get("shock", 0)))
	return maxi(1, val)


static func toggle_lock(combat: Dictionary, hero_idx: int) -> Dictionary:
	if str(combat.get("status", "")) != "active":
		return {"ok": false, "error": "Combat is over"}
	var heroes: Array = combat["heroes"]
	if hero_idx < 0 or hero_idx >= heroes.size():
		return {"ok": false, "error": "Invalid hero index"}
	var h: Dictionary = heroes[hero_idx]
	if not bool(h["alive"]) or bool(h["used"]):
		return {"ok": false, "error": "Die already spent or hero fallen"}
	h["locked"] = not bool(h["locked"])
	return {"ok": true, "combat": combat}


static func reroll_dice(combat: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if str(combat.get("status", "")) != "active":
		return {"ok": false, "error": "Combat is over"}
	var unlocked_idxs: Array[int] = []
	for hi in range((combat["heroes"] as Array).size()):
		var h: Dictionary = combat["heroes"][hi]
		if bool(h["alive"]) and not bool(h["used"]) and not bool(h["locked"]):
			unlocked_idxs.append(hi)
	if unlocked_idxs.is_empty():
		return {"ok": false, "error": "All unspent dice are locked"}

	var is_hollow_overclock: bool = int(combat.get("rerolls_left", 0)) <= 0
	var h_used: int = int(combat["counters"].get("hollow_rerolls_turn", 0))
	var h_max: int = int(combat.get("hollow_rerolls_max", 3))
	if is_hollow_overclock and h_used >= h_max:
		return {"ok": false, "error": "Max Hollow Overclocks reached this turn"}
	var eligible_hollow_idxs: Array[int] = []
	if is_hollow_overclock:
		for hi in unlocked_idxs:
			if int(combat["heroes"][hi]["hp"]) > 2:
				eligible_hollow_idxs.append(hi)
		if eligible_hollow_idxs.is_empty():
			return {"ok": false, "error": "Too wounded for Hollow Overclock (need > 2 HP)"}

	combat["events"] = []
	combat["fx_events"] = []
	# Anti-scum: Reroll clears undo_stack so RNG cannot be rewound
	combat["undo_stack"] = []
	if is_hollow_overclock:
		combat["counters"]["hollow_rerolls_turn"] = h_used + 1
	else:
		combat["rerolls_left"] = int(combat["rerolls_left"]) - 1
	combat["counters"]["rerolls_total"] = int(combat["counters"]["rerolls_total"]) + 1
	combat["counters"]["rerolls_turn"] = int(combat["counters"]["rerolls_turn"]) + 1

	rng.state = int(combat.get("rng_state", rng.state))
	_roll_hero_dice(combat, rng, true)

	# Hollowing Overclock: push-your-luck reroll grants +2 Empower this turn at the real price of 2 direct HP + 1 Hollowed!
	# Prefer a hero whose newly rolled die is still usable (never waste +2 on a spent cantrip or blank!)
	if is_hollow_overclock:
		var usable_hollow: Array[int] = []
		var unused_hollow: Array[int] = []
		for hi in eligible_hollow_idxs:
			var ch: Dictionary = combat["heroes"][hi]
			if bool(ch["alive"]) and not bool(ch["used"]):
				unused_hollow.append(hi)
				if str(ch.get("rolled_face", {}).get("kind", "blank")) != "blank":
					usable_hollow.append(hi)
		var pick_pool: Array[int] = usable_hollow if not usable_hollow.is_empty() else unused_hollow
		if not pick_pool.is_empty():
			var pick_hi: int = pick_pool[rng.randi_range(0, pick_pool.size() - 1)]
			var hh: Dictionary = combat["heroes"][pick_hi]
			hh["hp"] = maxi(1, int(hh["hp"]) - 2)
			hh["statuses"]["empower"] = int(hh["statuses"].get("empower", 0)) + 2
			if str(hh["id"]) != "pale_inquisitor":
				hh["statuses"]["hollowed"] = int(hh["statuses"].get("hollowed", 0)) + 1
			_set_hero_expr(combat, hh, "aggression", "", "hollow overclock +2!", "hollowed")
			_emit_ev(combat, str(hh["id"]), "discomfort", "", "", false, "hurt")
			_emit_fx(combat, {"type": "hit", "side": "hero", "idx": pick_hi, "style": "hollow", "dmg": 2})
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": pick_hi, "style": "empower", "val": 2})
			_emit_fx(combat, {"type": "callout", "text": "hollow overclock: +2 power / -2 hp!", "color": "crimson"})

	# Duo: Twin Blades (first reroll/turn deals 2 dmg to random enemy)
	if _has_duo(combat, "duo_twin_blades") and int(combat["counters"]["rerolls_turn"]) == 1:
		var living_e: Array = []
		for ei in range((combat["enemies"] as Array).size()):
			if bool(combat["enemies"][ei]["alive"]):
				living_e.append(ei)
		if not living_e.is_empty():
			var pe_i: int = int(living_e[rng.randi_range(0, living_e.size() - 1)])
			_emit_ev(combat, "shadow_duelist", "smile", "twin blades cut!", "strike", false)
			_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": pe_i, "style": "slash", "dmg": 2})
			_emit_fx(combat, {"type": "callout", "text": "twin blades: 2 dmg!", "color": "gold"})
			_damage_enemy(combat, combat["enemies"][pe_i], 2, false)

	# Duo: Separated Coils (every reroll deals 2 lightning dmg to lowest-HP enemy)
	if _has_duo(combat, "duo_separated_coils"):
		var low_e: Dictionary = _lowest_hp_enemy(combat)
		if not low_e.is_empty():
			var lei: int = (combat["enemies"] as Array).find(low_e)
			_emit_ev(combat, "alchemist_boss", "smile", "coils arc!", "shock", false)
			if lei >= 0:
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": lei, "style": "shock", "dmg": 2})
			_emit_fx(combat, {"type": "callout", "text": "separated coils: 2 shock!", "color": "cyan"})
			_damage_enemy(combat, low_e, 2, false)

	# Relic: Voss's Voltaic Coil (every 2nd reroll deals 3 AoE lightning)
	if _has_relic(combat, "relic_voss_coil") and (int(combat["counters"]["rerolls_total"]) % 2 == 0):
		var coil_actor: String = ""
		for ch in combat["heroes"]:
			if bool(ch["alive"]):
				coil_actor = str(ch["id"])
				break
		_emit_ev(combat, coil_actor, "laughter", "voltaic discharge!", "shock", false)
		_emit_fx(combat, {"type": "callout", "text": "voltaic coil: 3 aoe shock!", "color": "cyan"})
		for ei in range((combat["enemies"] as Array).size()):
			var en: Dictionary = combat["enemies"][ei]
			if bool(en["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "shock", "dmg": 3})
				_damage_enemy(combat, en, 3, false)

	_check_victory(combat)
	combat["rng_state"] = rng.state
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat, "hollow_overclock": is_hollow_overclock}


static func _push_undo(combat: Dictionary) -> void:
	var snap := {
		"heroes": (combat["heroes"] as Array).duplicate(true),
		"enemies": (combat["enemies"] as Array).duplicate(true),
		"counters": (combat["counters"] as Dictionary).duplicate(true),
		"rerolls_left": int(combat["rerolls_left"]),
		"eclipse": int(combat.get("eclipse", 0)),
	}
	(combat["undo_stack"] as Array).append(snap)


static func undo_last_action(combat: Dictionary) -> Dictionary:
	if str(combat.get("status", "")) != "active":
		return {"ok": false, "error": "Combat is over"}
	var stack: Array = combat.get("undo_stack", [])
	if stack.is_empty():
		return {"ok": false, "error": "Nothing to undo"}
	var snap: Dictionary = stack.pop_back()
	combat["heroes"] = snap["heroes"]
	combat["enemies"] = snap["enemies"]
	combat["counters"] = snap["counters"]
	combat["rerolls_left"] = int(snap["rerolls_left"])
	combat["eclipse"] = int(snap.get("eclipse", 0))
	combat["events"] = []
	combat["fx_events"] = []
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat}


static func allocate_die(combat: Dictionary, hero_idx: int, target_side: String, target_idx: int, is_player_action: bool = true) -> Dictionary:
	if str(combat.get("status", "")) != "active":
		return {"ok": false, "error": "Combat is over"}
	var heroes: Array = combat["heroes"]
	var enemies: Array = combat["enemies"]
	if hero_idx < 0 or hero_idx >= heroes.size():
		return {"ok": false, "error": "Invalid hero index"}
	var h: Dictionary = heroes[hero_idx]
	if not bool(h["alive"]):
		return {"ok": false, "error": "Hero has fallen"}
	if bool(h["used"]):
		return {"ok": false, "error": "Die already used this turn"}
	var rf: Dictionary = h["rolled_face"]
	var kind: String = str(rf.get("kind", "blank"))
	if kind == "blank":
		return {"ok": false, "error": "Blank face cannot be cast (reroll it!)"}

	# Validate target
	var expected_t: String = str(rf.get("target", "enemy"))
	if expected_t == "enemy":
		if target_side != "enemy" or target_idx < 0 or target_idx >= enemies.size() or not bool(enemies[target_idx]["alive"]):
			return {"ok": false, "error": "Select a living enemy target"}
	elif expected_t == "ally":
		if target_side != "ally" or target_idx < 0 or target_idx >= heroes.size() or not bool(heroes[target_idx]["alive"]):
			return {"ok": false, "error": "Select a living ally target"}
		if kind == "copy_die":
			if target_idx == hero_idx:
				return {"ok": false, "error": "Pick a different ally to copy"}
			var tkind: String = str(heroes[target_idx].get("rolled_face", {}).get("kind", "blank"))
			if tkind == "blank" or tkind == "copy_die":
				return {"ok": false, "error": "Ally has no copyable die face"}

	if is_player_action:
		_push_undo(combat)
		combat["events"] = []
		combat["fx_events"] = []
	var val: int = _effective_face_value(combat, h, rf)
	var kw: String = str(rf.get("keyword", ""))
	_emit_fx(combat, {"type": "lunge", "side": "hero", "idx": hero_idx})

	# Consume one-shot turn bonuses ONLY on real value-scaling dice (preserve for copy_die & reroll!)
	if kind != "copy_die" and kind != "reroll":
		combat["counters"]["next_die_bonus"] = 0
		h["statuses"]["empower"] = 0
		h["empower_carry"] = false
	if kind != "copy_die":
		combat["counters"]["casts_turn"] = int(combat["counters"]["casts_turn"]) + 1
	h["used"] = true
	h["locked"] = false

	# Duo: Shattered Spire (+1 Empower to next die after Arcanist cast)
	if kind != "copy_die" and _has_duo(combat, "duo_shattered_spire") and str(h.get("role", "")) == "arcanist":
		combat["counters"]["next_die_bonus"] = int(combat["counters"]["next_die_bonus"]) + 1

	# Execute ability
	var baski_first: bool = (str(h["id"]) == "baski" and not bool(combat["counters"].get("baski_attack_used_turn", false)))
	if kind == "strike":
		var en: Dictionary = enemies[target_idx]
		var dmg: int = val
		combat["counters"]["strikes_combat"] = int(combat["counters"]["strikes_combat"]) + 1
		combat["counters"]["strikes_turn"] = int(combat["counters"]["strikes_turn"]) + 1
		if _has_relic(combat, "relic_iron_dagger") and int(combat["counters"]["strikes_combat"]) == 1:
			dmg += 3
		if baski_first:
			combat["counters"]["baski_attack_used_turn"] = true
			if int(en["shield"]) > 0:
				dmg += 2
		if _has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0:
			dmg += 2
		if _has_duo(combat, "duo_sanctum_guard") and kw == "ranged" and not bool(combat["counters"].get("night_watch_used", false)):
			dmg += 2
			combat["counters"]["night_watch_used"] = true
		var pierce: bool = (kw == "ranged" or str(h["id"]) == "sova")
		var atk_sfx: String = "ranged" if pierce else ("vampiric" if kw == "vampiric" else ("strike_heavy" if dmg >= 8 else "strike"))
		_emit_ev(combat, str(h["id"]), "aggression", "", atk_sfx, false)
		_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": target_idx, "style": "slash", "dmg": dmg})
		var dealt: int = _damage_enemy(combat, en, dmg, pierce, hero_idx)
		if kw == "vampiric" and dealt > 0:
			var vheal: int = maxi(1, int(ceilf(float(dealt) * 0.5))) + (1 if str(h["id"]) == "empress" else 0)
			_heal_hero(combat, h, vheal)
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "heal", "val": vheal})
			if _has_duo(combat, "duo_two_empresses"):
				h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1
				if bool(h.get("used", false)):
					h["empower_carry"] = true
				_emit_fx(combat, {"type": "callout", "text": "two empresses: +1 power!", "color": "gold"})
		if kw == "pain":
			h["hp"] = maxi(1, int(h["hp"]) - 2)
			_emit_ev(combat, str(h["id"]), "discomfort", "", "", false, "hurt")
			_emit_fx(combat, {"type": "hit", "side": "hero", "idx": hero_idx, "style": "hollow", "dmg": 2})
		if _has_duo(combat, "duo_ember_crow") and int(combat["counters"]["strikes_turn"]) == 1:
			var low: Dictionary = _lowest_hp_hero(combat)
			if not low.is_empty():
				low["shield"] = int(low["shield"]) + 2
				_emit_fx(combat, {"type": "callout", "text": "ember & crow: +2 shield!", "color": "cyan"})
		_set_hero_expr(combat, h, "laughter" if (not bool(en["alive"]) or dealt >= 8) else "aggression", "crit" if dealt >= 8 else "attack", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "cleave":
		if baski_first:
			combat["counters"]["baski_attack_used_turn"] = true
		var any_kill := false
		var nw_bonus: int = 0
		if _has_duo(combat, "duo_sanctum_guard") and not bool(combat["counters"].get("night_watch_used", false)):
			nw_bonus = 2
			combat["counters"]["night_watch_used"] = true
			_emit_fx(combat, {"type": "callout", "text": "great war vets: +2 cleave!", "color": "gold"})
		_emit_ev(combat, str(h["id"]), "aggression", "", "cleave", false)
		for ei in range(enemies.size()):
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				var dmg: int = val + nw_bonus + (2 if (_has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0) else 0) + (2 if (baski_first and int(en["shield"]) > 0) else 0)
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "cleave", "dmg": dmg})
				_damage_enemy(combat, en, dmg, false, hero_idx)
				if not bool(en["alive"]):
					any_kill = true
		_set_hero_expr(combat, h, "laughter" if any_kill else "aggression", "crit" if any_kill else "attack", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "execute":
		var en: Dictionary = enemies[target_idx]
		if baski_first:
			combat["counters"]["baski_attack_used_turn"] = true
		var thresh: float = 0.60 if _has_relic(combat, "relic_emerald_ring") else 0.50
		var exec_val: int = val + (1 if (int(en["statuses"].get("shock", 0)) > 0 and _has_hero(combat, "alchemist_boss")) else 0) + (2 if (baski_first and int(en["shield"]) > 0) else 0)
		var dmg: int = exec_val * 2 if (float(en["hp"]) <= float(en["hp_max"]) * thresh) else maxi(1, int(round(float(exec_val) * 0.75)))
		var pierce: bool = (kw == "ranged")
		_emit_ev(combat, str(h["id"]), "aggression", "", "execute", false)
		_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": target_idx, "style": "execute", "dmg": dmg})
		_damage_enemy(combat, en, dmg, pierce, hero_idx, true)
		_set_hero_expr(combat, h, "laughter" if not bool(en["alive"]) else "aggression", "crit", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "shield":
		var ally_i: int = target_idx if expected_t == "ally" else hero_idx
		var ally: Dictionary = heroes[ally_i]
		ally["shield"] = int(ally["shield"]) + val
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ally_i, "style": "shield", "val": val})
		_trigger_alley_brawlers(combat)
		_set_hero_expr(combat, h, "smile", "defend", "", "shield")
		_shift_eclipse(combat, 1)

	elif kind == "shield_all":
		for ai in range(heroes.size()):
			var ally: Dictionary = heroes[ai]
			if bool(ally["alive"]):
				ally["shield"] = int(ally["shield"]) + val
				_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ai, "style": "shield", "val": val})
		_trigger_alley_brawlers(combat)
		_set_hero_expr(combat, h, "smile", "defend", "", "shield_all")
		_shift_eclipse(combat, 1)

	elif kind == "heal":
		var ally_i: int = target_idx if expected_t == "ally" else hero_idx
		var ally: Dictionary = heroes[ally_i]
		_heal_hero(combat, ally, val, h)
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ally_i, "style": "heal", "val": val})
		if _has_duo(combat, "duo_pauldron_bell"):
			ally["shield"] = int(ally["shield"]) + 2
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ally_i, "style": "shield", "val": 2})
			_emit_fx(combat, {"type": "callout", "text": "pauldron & bell: +2 shield!", "color": "cyan"})
		_set_hero_expr(combat, h, "smile", "defend", "", "heal")
		_shift_eclipse(combat, 1)

	elif kind == "heal_all":
		for ai in range(heroes.size()):
			var ally: Dictionary = heroes[ai]
			if bool(ally["alive"]):
				_heal_hero(combat, ally, val, h)
				_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ai, "style": "heal", "val": val})
				if _has_duo(combat, "duo_pauldron_bell"):
					ally["shield"] = int(ally["shield"]) + 2
					_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ai, "style": "shield", "val": 2})
		if _has_duo(combat, "duo_pauldron_bell"):
			_emit_fx(combat, {"type": "callout", "text": "pauldron & bell: +2 shield all!", "color": "cyan"})
		_set_hero_expr(combat, h, "smile", "defend", "", "heal_all")
		_shift_eclipse(combat, 1)

	elif kind == "poison":
		var target_idxs: Array[int] = []
		if expected_t == "all_enemies":
			for ei in range(enemies.size()):
				target_idxs.append(ei)
		else:
			target_idxs.append(target_idx)
		var landed := false
		_emit_ev(combat, str(h["id"]), "smile", "", "poison", false)
		for ei in target_idxs:
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "poison", "dmg": val})
				if _apply_enemy_debuff(combat, en, "poison", val, true):
					landed = true
					en["expression"] = "disgust"
		if landed and _has_duo(combat, "duo_under_root"):
			var low_a: Dictionary = _lowest_hp_hero(combat)
			if not low_a.is_empty():
				_heal_hero(combat, low_a, 2, h)
				_emit_fx(combat, {"type": "callout", "text": "under-root: +2 heal!", "color": "emerald"})
		if landed and _has_duo(combat, "duo_two_empresses"):
			h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1
			if bool(h.get("used", false)):
				h["empower_carry"] = true
			_emit_fx(combat, {"type": "callout", "text": "two empresses: +1 power!", "color": "gold"})
		_set_hero_expr(combat, h, "smile", "attack", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "shock":
		var target_idxs: Array[int] = []
		if kw == "cleave":
			for ei in range(enemies.size()):
				target_idxs.append(ei)
		else:
			target_idxs.append(target_idx)
		var landed := false
		var any_kill := false
		_emit_ev(combat, str(h["id"]), "aggression", "", "shock", false)
		for ei in target_idxs:
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "shock", "dmg": val})
				_damage_enemy(combat, en, val, false, hero_idx)
				if bool(en["alive"]):
					if _apply_enemy_debuff(combat, en, "shock", 1):
						landed = true
						en["expression"] = "discomfort"
				else:
					any_kill = true
		if (landed or any_kill) and _has_duo(combat, "duo_heresy_scalpel"):
			h["shield"] = int(h["shield"]) + 2
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "shield", "val": 2})
			_emit_fx(combat, {"type": "callout", "text": "heresy & scalpel: +2 shield!", "color": "cyan"})
		if landed and _has_duo(combat, "duo_sunken_pact"):
			var low_a: Dictionary = _lowest_hp_hero(combat)
			if not low_a.is_empty():
				_heal_hero(combat, low_a, 2, h)
		_set_hero_expr(combat, h, "aggression", "attack", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "empower":
		var ally: Dictionary = heroes[target_idx]
		ally["statuses"]["empower"] = int(ally["statuses"].get("empower", 0)) + val
		if bool(ally.get("used", false)):
			ally["empower_carry"] = true
		ally["expression"] = "smile"
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": target_idx, "style": "empower", "val": val})
		_trigger_vorgath_eleven_eyes(combat)
		_set_hero_expr(combat, h, "thoughtfulness", "", "+%d power!" % val, "empower")
		_shift_eclipse(combat, 1)

	elif kind == "cleanse":
		var ally: Dictionary = heroes[target_idx]
		ally["statuses"]["poison"] = 0
		ally["statuses"]["shock"] = 0
		ally["statuses"]["hollowed"] = 0
		ally["statuses"]["cursed"] = 0
		ally["statuses"]["ember_ward"] = int(ally["statuses"].get("ember_ward", 0)) + 1
		var c_heal: int = val + (3 if _has_relic(combat, "relic_blessed_bell") else 0)
		_heal_hero(combat, ally, c_heal, h)
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": target_idx, "style": "cleanse", "val": c_heal})
		if _has_duo(combat, "duo_pauldron_bell"):
			ally["shield"] = int(ally["shield"]) + 2
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": target_idx, "style": "shield", "val": 2})
			_emit_fx(combat, {"type": "callout", "text": "pauldron & bell: +2 shield!", "color": "cyan"})
		_set_hero_expr(combat, h, "calm", "", "cleansed!", "cleanse")
		_shift_eclipse(combat, 1)

	elif kind == "reroll":
		combat["rerolls_left"] = int(combat["rerolls_left"]) + maxi(1, val)
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "empower", "val": val})
		_set_hero_expr(combat, h, "thoughtfulness", "", "+%d reroll!" % maxi(1, val), "dice")

	elif kind == "copy_die":
		var ally: Dictionary = heroes[target_idx]
		var copied: Dictionary = (ally["rolled_face"] as Dictionary).duplicate(true)
		if str(copied.get("kind", "blank")) != "copy_die" and str(copied.get("kind", "blank")) != "blank":
			h["rolled_face"] = copied
			h["used"] = false
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "copy", "val": 1})
			if str(h["id"]) == "eye_tyrant":
				for ei in range(enemies.size()):
					if bool(enemies[ei]["alive"]):
						_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "curse", "dmg": 2})
						_damage_enemy(combat, enemies[ei], 2, false)
			if _has_duo(combat, "duo_sunken_pact"):
				var low_a: Dictionary = _lowest_hp_hero(combat)
				if not low_a.is_empty():
					_heal_hero(combat, low_a, 2, h)
			_trigger_vorgath_eleven_eyes(combat)
			_set_hero_expr(combat, h, "thoughtfulness", "", "mirrored %s!" % str(copied.get("label", "die")), "copy_die")
		else:
			_set_hero_expr(combat, h, "doubt", "", "nothing to copy.", "blank")

	elif kind == "steal_shield":
		var en: Dictionary = enemies[target_idx]
		var stolen: int = mini(int(en["shield"]), val)
		if stolen > 0:
			var gained: int = stolen
			en["shield"] = int(en["shield"]) - stolen
			h["shield"] = int(h["shield"]) + gained
			_emit_ev(combat, str(h["id"]), "laughter", "", "steal_shield", false)
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "shield", "val": gained})
			_trigger_alley_brawlers(combat)
			if _has_duo(combat, "duo_black_cat") and not bool(combat["counters"].get("black_cat_used_turn", false)):
				combat["counters"]["black_cat_used_turn"] = true
				combat["rerolls_left"] = int(combat["rerolls_left"]) + 1
				_emit_fx(combat, {"type": "callout", "text": "black cat's lesson: +1 reroll!", "color": "gold"})
			_set_hero_expr(combat, h, "laughter", "attack", "stole %d (+%d shield)!" % [stolen, gained], "")
			_shift_eclipse(combat, -1)
		else:
			_set_hero_expr(combat, h, "doubt", "", "no shield to steal!", "blank")

	elif kind == "curse_flip":
		var en: Dictionary = enemies[target_idx]
		_emit_ev(combat, str(h["id"]), "thoughtfulness", "", "curse_flip", false)
		_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": target_idx, "style": "curse", "dmg": val})
		_damage_enemy(combat, en, val, false, hero_idx)
		if bool(en["alive"]):
			_apply_enemy_debuff(combat, en, "shock", 1)
			if not (en["intent"] as Dictionary).is_empty() and str(en["intent"].get("kind", "")) in ["attack", "attack_all"]:
				en["intent"]["value"] = maxi(0, int(en["intent"]["value"]) - 2)
			if str(h["id"]) == "rouge":
				_apply_enemy_debuff(combat, en, "poison", 2)
		if _has_duo(combat, "duo_black_cat") and not bool(combat["counters"].get("black_cat_used_turn", false)):
			combat["counters"]["black_cat_used_turn"] = true
			combat["rerolls_left"] = int(combat["rerolls_left"]) + 1
			_emit_fx(combat, {"type": "callout", "text": "black cat's lesson: +1 reroll!", "color": "gold"})
		if str(h["id"]) == "eye_tyrant":
			for ei in range(enemies.size()):
				if bool(enemies[ei]["alive"]):
					_damage_enemy(combat, enemies[ei], 2, false, hero_idx)
		_set_hero_expr(combat, h, "thoughtfulness", "attack", "", "")
		_shift_eclipse(combat, -1)

	_check_victory(combat)
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat}


static func _apply_enemy_debuff(combat: Dictionary, en: Dictionary, status_key: String, amount: int, from_poison_face: bool = false) -> bool:
	if not bool(en["alive"]) or amount <= 0:
		return false
	if int(en["statuses"].get("ember_ward", 0)) > 0:
		en["statuses"]["ember_ward"] = int(en["statuses"]["ember_ward"]) - 1
		en["bark"] = "warded!"
		_emit_ev(combat, str(en.get("portrait_id", "")), "calm", "warded!", "ward_block", false)
		return false
	en["statuses"][status_key] = int(en["statuses"].get(status_key, 0)) + amount
	if status_key == "poison":
		if not from_poison_face and _has_relic(combat, "relic_emerald_shard"):
			en["statuses"]["poison"] = int(en["statuses"]["poison"]) + 1
		if _has_hero(combat, "emerald_sorceress"):
			_damage_enemy(combat, en, 1, true)
	return true


static func _trigger_vorgath_eleven_eyes(combat: Dictionary) -> void:
	for ei in range((combat["enemies"] as Array).size()):
		var en: Dictionary = combat["enemies"][ei]
		if bool(en["alive"]) and str(en.get("id", "")) == "boss_vorgath":
			en["shield"] = int(en["shield"]) + 2
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": 2})
			_emit_fx(combat, {"type": "callout", "text": "eleven eyes: +2 shield!", "color": "cyan"})


static func _highest_hp_living_hero_idx(combat: Dictionary) -> int:
	var best_idx: int = -1
	var best_hp: int = -1
	var heroes: Array = combat.get("heroes", [])
	for hi in range(heroes.size()):
		var h: Dictionary = heroes[hi]
		if bool(h.get("alive", false)) and int(h.get("hp", 0)) > best_hp:
			best_hp = int(h["hp"])
			best_idx = hi
	return best_idx


static func _damage_enemy(combat: Dictionary, en: Dictionary, raw_dmg: int, pierce: bool, attacker_hero_idx: int = -1, skip_alch: bool = false) -> int:
	if not bool(en["alive"]) or raw_dmg <= 0:
		return 0
	var had_shield: bool = int(en["shield"]) > 0
	var dmg: int = raw_dmg
	var blocked: int = 0
	if not skip_alch and int(en["statuses"].get("shock", 0)) > 0 and _has_hero(combat, "alchemist_boss"):
		dmg += 1
	if not pierce and had_shield:
		blocked = mini(int(en["shield"]), dmg)
		en["shield"] = int(en["shield"]) - blocked
		dmg -= blocked
	var e_pid: String = str(en.get("portrait_id", ""))
	if blocked > 0:
		_emit_ev(combat, e_pid, "calm", "", "shield_block", false)
	if str(en.get("id", "")) == "boss_python" and had_shield and attacker_hero_idx >= 0:
		_apply_hero_debuff(combat, attacker_hero_idx, "poison", 1)
		_emit_fx(combat, {"type": "callout", "text": "venomous scales: 1 poison!", "color": "emerald"})
	if dmg > 0:
		en["hp"] = maxi(0, int(en["hp"]) - dmg)
		en["expression"] = "discomfort"
	if int(en["hp"]) <= 0:
		en["alive"] = false
		en["expression"] = "sadness"
		en["bark"] = "fallen..."
		_emit_ev(combat, e_pid, "sadness", "fallen...", "", false, "death")
		combat["counters"]["kills_combat"] = int(combat["counters"]["kills_combat"]) + 1
		# On-kill hooks
		if _has_hero(combat, "jinn"):
			for hh in combat["heroes"]:
				if str(hh["id"]) == "jinn" and bool(hh["alive"]):
					_heal_hero(combat, hh, 4)
		if _has_relic(combat, "relic_court_chalice"):
			for hh in combat["heroes"]:
				if bool(hh["alive"]):
					_heal_hero(combat, hh, 2)
		if _has_duo(combat, "duo_house_on_bend"):
			for hh in combat["heroes"]:
				if bool(hh["alive"]):
					hh["shield"] = int(hh["shield"]) + 2
					hh["statuses"]["empower"] = int(hh["statuses"].get("empower", 0)) + 1
					if bool(hh.get("used", false)):
						hh["empower_carry"] = true
			_emit_fx(combat, {"type": "callout", "text": "house on the bend: +2 sh & +1 pwr!", "color": "gold"})
	elif dmg > 0:
		_emit_ev(combat, e_pid, "discomfort", "", "", false, "hurt")
		if bool(en.get("is_boss", false)) and int(en.get("phase", 1)) == 1 and bool(en["alive"]) and int(en["hp"]) <= int(ceil(float(en["hp_max"]) * 0.5)):
			_trigger_boss_phase2(combat, en)
	return dmg


static func _trigger_boss_phase2(combat: Dictionary, en: Dictionary) -> void:
	en["phase"] = 2
	var p2_name: String = str(en.get("phase2", {}).get("name", "enrage")).to_lower()
	_emit_fx(combat, {"type": "callout", "text": "phase ii: %s!" % p2_name, "color": "crimson"})
	_emit_ev(combat, str(en.get("portrait_id", "")), "aggression", p2_name + "!", "empower", false)
	var eid: String = str(en.get("id", ""))
	var ei: int = (combat.get("enemies", []) as Array).find(en)
	if eid == "boss_voss":
		en["hp"] = mini(int(en["hp_max"]), int(en["hp"]) + 8)
		if ei >= 0:
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "heal", "val": 8})
		_shift_eclipse(combat, -2 - int(combat["eclipse"]))
	elif eid == "boss_isolde":
		en["shield"] = int(en["shield"]) + 12
		if ei >= 0:
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": 12})
		var hi_best: int = _highest_hp_living_hero_idx(combat)
		if hi_best >= 0:
			_apply_hero_debuff(combat, hi_best, "hollowed", 1)
	elif eid == "boss_python":
		en["statuses"]["poison"] = 0
		for hi in range((combat["heroes"] as Array).size()):
			if bool(combat["heroes"][hi]["alive"]):
				_apply_hero_debuff(combat, hi, "poison", 2)
	elif eid == "boss_jinn":
		en["shield"] = int(en["shield"]) + 10
		if ei >= 0:
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": 10})
	elif eid == "boss_camille":
		en["shield"] = int(en["shield"]) + 8
		if ei >= 0:
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": 8})
		_shift_eclipse(combat, -1)
	elif eid == "boss_vorgath":
		en["shield"] = int(en["shield"]) + 10
		if ei >= 0:
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": 10})
		var hi_best: int = _highest_hp_living_hero_idx(combat)
		if hi_best >= 0:
			_apply_hero_debuff(combat, hi_best, "hollowed", 1)
	elif eid == "boss_solenne" or eid == "boss_nyxara":
		en["shield"] = int(en["shield"]) + 10
		if ei >= 0:
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": 10})
		en["phase2_dmg_bonus"] = 3
		var cur_it: Dictionary = en.get("intent", {})
		if not cur_it.is_empty() and str(cur_it.get("kind", "")) in ["attack", "attack_all", "shock", "hollow", "heal_self"]:
			cur_it["value"] = int(cur_it.get("value", 0)) + 3


static func _heal_hero(combat: Dictionary, ally: Dictionary, amount: int, caster: Dictionary = {}) -> void:
	if not bool(ally["alive"]) or amount <= 0:
		return
	var missing: int = int(ally["hp_max"]) - int(ally["hp"])
	var actual: int = mini(missing, amount)
	ally["hp"] = int(ally["hp"]) + actual
	var over: int = amount - actual
	if over > 0 and _has_hero(combat, "lumi"):
		ally["shield"] = int(ally["shield"]) + over
	if _has_duo(combat, "duo_clockwork_grace"):
		var ast: Dictionary = ally["statuses"]
		if int(ast.get("poison", 0)) > 0:
			ast["poison"] = int(ast["poison"]) - 1
		elif int(ast.get("shock", 0)) > 0:
			ast["shock"] = int(ast["shock"]) - 1
		elif int(ast.get("hollowed", 0)) > 0:
			ast["hollowed"] = int(ast["hollowed"]) - 1
		ast["blessed"] = int(ast.get("blessed", 0)) + 1
		if bool(ally.get("used", false)):
			ally["blessed_carry"] = true
	if _has_duo(combat, "duo_vanguard_coven"):
		ally["shield"] = int(ally["shield"]) + 2
	if not caster.is_empty() and str(caster.get("id", "")) == "eclipse_light":
		ally["statuses"]["blessed"] = int(ally["statuses"].get("blessed", 0)) + 1
		if bool(ally.get("used", false)):
			ally["blessed_carry"] = true


static func _trigger_alley_brawlers(combat: Dictionary) -> void:
	if not _has_duo(combat, "duo_tavern_scouts") or bool(combat["counters"].get("brawlers_used", false)):
		return
	combat["counters"]["brawlers_used"] = true
	var best: Dictionary = {}
	var best_hp: int = 99999
	for en in combat["enemies"]:
		if bool(en["alive"]) and int(en["hp"]) < best_hp:
			best_hp = int(en["hp"])
			best = en
	if not best.is_empty():
		_damage_enemy(combat, best, 3, false)


static func _lowest_hp_hero(combat: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_hp: int = 99999
	for h in combat["heroes"]:
		if bool(h["alive"]) and int(h["hp"]) < best_hp:
			best_hp = int(h["hp"])
			best = h
	return best


static func _lowest_hp_enemy(combat: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_hp: int = 99999
	for en in combat["enemies"]:
		if bool(en["alive"]) and int(en["hp"]) < best_hp:
			best_hp = int(en["hp"])
			best = en
	return best


static func _check_victory(combat: Dictionary) -> void:
	for en in combat["enemies"]:
		if bool(en["alive"]):
			return
	combat["status"] = "victory"
	_emit_ev(combat, "", "laughter", "", "victory", false)
	for h in combat["heroes"]:
		if bool(h["alive"]):
			h["expression"] = "laughter"


static func compute_incoming_preview(combat: Dictionary) -> Array:
	var out: Array = []
	var sim_ward: Array[int] = []
	var sim_hp: Array[int] = []
	var sim_sh: Array[int] = []
	var sim_alive: Array[bool] = []
	for i in range((combat["heroes"] as Array).size()):
		var h: Dictionary = combat["heroes"][i]
		out.append({"damage": 0, "after_shield": 0, "lethal": false, "poison_tick": int(h["statuses"].get("poison", 0))})
		sim_ward.append(int(h["statuses"].get("ember_ward", 0)))
		sim_hp.append(int(h.get("hp", 0)))
		sim_sh.append(int(h.get("shield", 0)))
		sim_alive.append(bool(h.get("alive", false)))
	for en in combat["enemies"]:
		if not bool(en["alive"]):
			continue
		var it: Dictionary = en.get("intent", {})
		if it.is_empty():
			continue
		var kind: String = str(it.get("kind", ""))
		var val: int = effective_enemy_intent_value(combat, en)
		if val <= 0:
			continue
		if kind in ["attack", "shock", "hollow"]:
			var ti: int = int(it.get("target_hero_idx", 0))
			if ti < 0 or ti >= out.size() or not sim_alive[ti]:
				ti = -1
				for fi in range(out.size()):
					if sim_alive[fi]:
						ti = fi
						break
			if ti >= 0:
				out[ti]["damage"] = int(out[ti]["damage"]) + val
				var blk: int = mini(sim_sh[ti], val)
				sim_sh[ti] -= blk
				sim_hp[ti] = maxi(0, sim_hp[ti] - (val - blk))
				if sim_hp[ti] <= 0:
					sim_alive[ti] = false
		elif kind == "attack_all":
			for i in range(out.size()):
				if sim_alive[i]:
					out[i]["damage"] = int(out[i]["damage"]) + val
					var blk: int = mini(sim_sh[i], val)
					sim_sh[i] -= blk
					sim_hp[i] = maxi(0, sim_hp[i] - (val - blk))
					if sim_hp[i] <= 0:
						sim_alive[i] = false
		elif kind == "poison":
			var ti: int = int(it.get("target_hero_idx", 0))
			if ti < 0 or ti >= out.size() or not sim_alive[ti]:
				ti = -1
				for fi in range(out.size()):
					if sim_alive[fi]:
						ti = fi
						break
			if ti >= 0:
				var th: Dictionary = combat["heroes"][ti]
				if str(th["id"]) != "pale_inquisitor":
					if sim_ward[ti] > 0:
						sim_ward[ti] -= 1
					else:
						out[ti]["poison_tick"] = int(out[ti]["poison_tick"]) + val
		elif kind == "poison_all":
			for i in range(out.size()):
				var th: Dictionary = combat["heroes"][i]
				if sim_alive[i] and str(th["id"]) != "pale_inquisitor":
					if sim_ward[i] > 0:
						sim_ward[i] -= 1
					else:
						out[i]["poison_tick"] = int(out[i]["poison_tick"]) + val
	for i in range(out.size()):
		var h: Dictionary = combat["heroes"][i]
		if not bool(h["alive"]):
			continue
		var unblocked: int = maxi(0, int(out[i]["damage"]) - int(h["shield"])) + int(out[i]["poison_tick"])
		out[i]["after_shield"] = unblocked
		out[i]["lethal"] = (unblocked >= int(h["hp"]))
	return out


static func end_player_turn(combat: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if str(combat.get("status", "")) != "active":
		return {"ok": false, "error": "Combat is over"}

	combat["events"] = []
	combat["fx_events"] = []
	combat["undo_stack"] = []
	combat["counters"]["undo_blocked_tincture"] = false
	rng.state = int(combat.get("rng_state", rng.state))
	var asc: int = int(combat.get("ascension", 0))
	var ecl: int = int(combat.get("eclipse", 0))
	var rad_bonus: int = 2 if ecl == 2 else 0

	# Expire prior-turn hero shock before enemies act so newly applied shock lasts into the upcoming player turn
	for h in combat["heroes"]:
		if bool(h["alive"]):
			h["statuses"]["shock"] = maxi(0, int(h["statuses"].get("shock", 0)) - 1)

	# 1. Poison ticks on enemies
	for en in combat["enemies"]:
		if not bool(en["alive"]):
			continue
		var psn: int = int(en["statuses"].get("poison", 0))
		if psn > 0:
			_emit_ev(combat, str(en.get("portrait_id", "")), "disgust", "", "poison_tick", false)
			_damage_enemy(combat, en, psn, true)
			en["statuses"]["poison"] = maxi(0, psn - 1)
			if _has_hero(combat, "spore_empress"):
				var low: Dictionary = _lowest_hp_hero(combat)
				if not low.is_empty():
					_heal_hero(combat, low, 1)
	_check_victory(combat)
	if str(combat["status"]) == "victory":
		combat["rng_state"] = rng.state
		combat["preview"] = compute_incoming_preview(combat)
		return {"ok": true, "combat": combat}

	# 2. Enemies execute telegraphed intents
	for ei in range((combat["enemies"] as Array).size()):
		var en: Dictionary = combat["enemies"][ei]
		if not bool(en["alive"]):
			continue
		var it_kind_e: String = str((en.get("intent", {}) as Dictionary).get("kind", ""))
		en["shield"] = 0 if it_kind_e == "shield" else rad_bonus # Total Radiance grants +2 fortification (shield intents already get +2 in effective_enemy_intent_value)
		if str(en.get("id", "")) == "boss_camille" and ecl > 0:
			en["shield"] = int(en["shield"]) + 4
		_execute_enemy_intent(combat, ei, asc)

		var any_h_alive := false
		for hh in combat["heroes"]:
			if bool(hh["alive"]):
				any_h_alive = true
				break
		if bool(en["alive"]) and int(en["statuses"].get("revenge", 0)) > 0 and rng.randf() < 0.50 and any_h_alive:
			var r_short: String = str(en["name"]).split(",")[0].to_lower()
			_emit_fx(combat, {"type": "callout", "text": "%s: revenge! acts twice!" % r_short, "color": "crimson"})
			_roll_enemy_intents(combat, rng, ei)
			_execute_enemy_intent(combat, ei, asc)

		if bool(en["alive"]):
			var b_id: String = str(en.get("id", ""))
			if b_id == "boss_camille" and int(en.get("phase", 1)) == 2:
				_shift_eclipse(combat, -1)
			elif b_id == "boss_solenne":
				_shift_eclipse(combat, 1)
			elif b_id == "boss_nyxara":
				_shift_eclipse(combat, -1)
			elif b_id == "boss_voss" and (int(combat.get("turn", 1)) % 2 == 0):
				var living_hi: Array[int] = []
				for hi in range((combat["heroes"] as Array).size()):
					if bool(combat["heroes"][hi]["alive"]):
						living_hi.append(hi)
				if not living_hi.is_empty():
					var target_hi: int = living_hi[rng.randi_range(0, living_hi.size() - 1)]
					_apply_hero_debuff(combat, target_hi, "shock", 1)
					_emit_fx(combat, {"type": "callout", "text": "voltaic aura: hero shocked!", "color": "cyan"})

	# 3. Poison ticks on heroes & check defeat
	var any_alive := false
	for hi in range((combat["heroes"] as Array).size()):
		var h: Dictionary = combat["heroes"][hi]
		if not bool(h["alive"]):
			continue
		var psn: int = int(h["statuses"].get("poison", 0))
		if psn > 0:
			h["hp"] = maxi(0, int(h["hp"]) - psn)
			h["statuses"]["poison"] = maxi(0, psn - 1)
			_emit_ev(combat, str(h["id"]), "disgust", "", "poison_tick", false, "hurt" if int(h["hp"]) > 0 else "")
			if int(h["hp"]) <= 0:
				_handle_hero_death(combat, h)
		if bool(h["alive"]):
			any_alive = true

	if not any_alive:
		combat["status"] = "defeat"
		_emit_ev(combat, "", "sadness", "", "defeat", false)
		combat["rng_state"] = rng.state
		combat["preview"] = compute_incoming_preview(combat)
		return {"ok": true, "combat": combat}

	# 4. Prepare next Player Turn
	combat["turn"] = int(combat["turn"]) + 1
	combat["counters"]["casts_turn"] = 0
	combat["counters"]["strikes_turn"] = 0
	combat["counters"]["rerolls_turn"] = 0
	combat["counters"]["hollow_rerolls_turn"] = 0
	combat["counters"]["next_die_bonus"] = 0
	combat["counters"]["night_watch_used"] = false
	combat["counters"]["brawlers_used"] = false
	combat["counters"]["black_cat_used_turn"] = false
	combat["counters"]["baski_attack_used_turn"] = false
	combat["rerolls_left"] = int(combat["rerolls_max"])

	var keep_half_shield: bool = _has_duo(combat, "duo_iron_wall")
	for h in combat["heroes"]:
		if not bool(h["alive"]):
			continue
		h["shield"] = int(floor(float(h["shield"]) * 0.5)) if keep_half_shield else 0
		h["locked"] = false
		h["used"] = false
		h["bark"] = ""
		if bool(h.get("blessed_carry", false)):
			h["blessed_carry"] = false
		else:
			h["statuses"]["blessed"] = 0
		if bool(h.get("empower_carry", false)):
			h["empower_carry"] = false
		else:
			h["statuses"]["empower"] = 0
		if _has_relic(combat, "relic_clock_pendulum") and int(combat["turn"]) >= 3:
			h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1

	_roll_enemy_intents(combat, rng)
	_roll_hero_dice(combat, rng, false, false)
	combat["rng_state"] = rng.state
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat}


static func _hit_hero(combat: Dictionary, hero_idx: int, raw_dmg: int, debuff: String, debuff_stacks: int = 1) -> int:
	var heroes: Array = combat["heroes"]
	if hero_idx < 0 or hero_idx >= heroes.size():
		return 0
	var h: Dictionary = heroes[hero_idx]
	if not bool(h["alive"]):
		# Retarget first living hero so intents don't whiff into corpses
		for alt in heroes:
			if bool(alt["alive"]):
				h = alt
				break
	if not bool(h["alive"]):
		return 0
	var dmg: int = raw_dmg
	var blocked: int = 0
	if int(h["shield"]) > 0:
		blocked = mini(int(h["shield"]), dmg)
		h["shield"] = int(h["shield"]) - blocked
		dmg -= blocked
	if blocked > 0:
		_emit_ev(combat, str(h["id"]), "calm", "", "shield_block", false)
	if dmg > 0:
		h["hp"] = maxi(0, int(h["hp"]) - dmg)
		if int(h["hp"]) <= 0:
			_handle_hero_death(combat, h)
		else:
			_set_hero_expr(combat, h, "discomfort", "hurt", "", "")
			_emit_ev(combat, str(h["id"]), "discomfort", "", "", false, "hurt")
			if str(h["id"]) == "brynn":
				h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1
		if _has_hero(combat, "feathered_armor"):
			for ally in heroes:
				if str(ally["id"]) == "feathered_armor" and bool(ally["alive"]):
					ally["shield"] = int(ally["shield"]) + 1
	if not debuff.is_empty() and bool(h["alive"]):
		_apply_hero_debuff(combat, heroes.find(h), debuff, debuff_stacks)
	return dmg


static func _apply_hero_debuff(combat: Dictionary, hero_idx: int, status_key: String, amount: int) -> void:
	var heroes: Array = combat["heroes"]
	if hero_idx < 0 or hero_idx >= heroes.size():
		return
	var h: Dictionary = heroes[hero_idx]
	if not bool(h["alive"]):
		return
	if str(h["id"]) == "pale_inquisitor" and (status_key == "poison" or status_key == "hollowed"):
		return
	if int(h["statuses"].get("ember_ward", 0)) > 0:
		h["statuses"]["ember_ward"] = int(h["statuses"]["ember_ward"]) - 1
		_set_hero_expr(combat, h, "calm", "", "ward blocked debuff!", "ward_block")
		return
	h["statuses"][status_key] = int(h["statuses"].get(status_key, 0)) + amount
	_set_hero_expr(combat, h, "disgust" if status_key == "poison" else "sadness", "", "", "")


static func _handle_hero_death(combat: Dictionary, h: Dictionary) -> void:
	if _has_relic(combat, "relic_straw_charm") and not bool(combat["counters"].get("straw_charm_shattered", false)):
		combat["counters"]["straw_charm_shattered"] = true
		(combat["relics"] as Array).erase("relic_straw_charm")
		h["hp"] = 4
		h["shield"] = int(h["shield"]) + 4
		h["alive"] = true
		_set_hero_expr(combat, h, "laughter", "", "straw charm shattered to save me!", "revive")
		return
	h["alive"] = false
	h["used"] = true
	h["expression"] = "sadness"
	h["bark"] = "fallen..."
	_emit_ev(combat, str(h["id"]), "sadness", "fallen...", "", false, "death")


static func _execute_enemy_intent(combat: Dictionary, ei: int, asc: int) -> void:
	var enemies: Array = combat["enemies"]
	if ei < 0 or ei >= enemies.size():
		return
	var en: Dictionary = enemies[ei]
	if not bool(en["alive"]):
		return
	var it: Dictionary = en.get("intent", {})
	if it.is_empty():
		return
	var kind: String = str(it.get("kind", ""))
	var val: int = effective_enemy_intent_value(combat, en)
	en["statuses"]["shock"] = maxi(0, int(en["statuses"].get("shock", 0)) - 1)
	var e_pid: String = str(en.get("portrait_id", ""))
	if val <= 0:
		_emit_ev(combat, e_pid, "awkwardness", "disrupted!", "blank", false)
		return
	_emit_fx(combat, {"type": "lunge", "side": "enemy", "idx": ei})

	if kind == "shield":
		en["shield"] = int(en["shield"]) + val
		_emit_ev(combat, e_pid, "calm", "", "shield", false)
		_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "shield", "val": val})
	elif kind == "heal_self":
		en["hp"] = mini(int(en["hp_max"]), int(en["hp"]) + val)
		_emit_ev(combat, e_pid, "smile", "", "heal", false)
		_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "heal", "val": val})
	elif kind == "attack":
		var ti: int = int(it.get("target_hero_idx", 0))
		_emit_ev(combat, e_pid, "aggression", "", "strike_heavy" if val >= 9 else "strike", false)
		_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "slash", "dmg": val})
		_hit_hero(combat, ti, val, "")
		if asc >= 11:
			en["shield"] = int(en["shield"]) + 1
		if str(en.get("id", "")) == "boss_jinn" and int(en.get("phase", 1)) == 2:
			en["hp"] = mini(int(en["hp_max"]), int(en["hp"]) + 4)
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "heal", "val": 4})
	elif kind == "attack_all":
		_emit_ev(combat, e_pid, "aggression", "", "cleave", false)
		for hi in range((combat["heroes"] as Array).size()):
			if bool(combat["heroes"][hi]["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "hero", "idx": hi, "style": "cleave", "dmg": val})
				_hit_hero(combat, hi, val, "")
		if asc >= 11:
			en["shield"] = int(en["shield"]) + 1
		if str(en.get("id", "")) == "boss_jinn" and int(en.get("phase", 1)) == 2:
			en["hp"] = mini(int(en["hp_max"]), int(en["hp"]) + 4)
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "heal", "val": 4})
	elif kind == "shock":
		var ti: int = int(it.get("target_hero_idx", 0))
		_emit_ev(combat, e_pid, "aggression", "", "shock", false)
		_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "shock", "dmg": val})
		_hit_hero(combat, ti, val, "shock", 2 if asc >= 17 else 1)
	elif kind == "hollow":
		var ti: int = int(it.get("target_hero_idx", 0))
		_emit_ev(combat, e_pid, "aggression", "", "hollowed", false)
		_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "hollow", "dmg": val})
		_hit_hero(combat, ti, val, "hollowed")
		if str(en.get("id", "")) == "boss_jinn" and int(en.get("phase", 1)) == 2:
			en["hp"] = mini(int(en["hp_max"]), int(en["hp"]) + 4)
			_emit_fx(combat, {"type": "buff", "side": "enemy", "idx": ei, "style": "heal", "val": 4})
	elif kind == "poison":
		var ti: int = int(it.get("target_hero_idx", 0))
		var h_arr: Array = combat["heroes"]
		if ti < 0 or ti >= h_arr.size() or not bool(h_arr[ti]["alive"]):
			ti = -1
			for fi in range(h_arr.size()):
				if bool(h_arr[fi]["alive"]):
					ti = fi
					break
		if ti >= 0:
			_emit_ev(combat, e_pid, "smile", "", "poison", false)
			_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "poison", "dmg": val})
			_apply_hero_debuff(combat, ti, "poison", val)
	elif kind == "poison_all":
		_emit_ev(combat, e_pid, "smile", "", "poison", false)
		for hi in range((combat["heroes"] as Array).size()):
			if bool(combat["heroes"][hi]["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "hero", "idx": hi, "style": "poison", "dmg": val})
			_apply_hero_debuff(combat, hi, "poison", val)


static func use_tincture(combat: Dictionary, tinctures: Array, slot_idx: int) -> Dictionary:
	if str(combat.get("status", "")) != "active":
		return {"ok": false, "error": "Combat is over"}
	if slot_idx < 0 or slot_idx >= tinctures.size():
		return {"ok": false, "error": "Invalid tincture slot"}
	var tinc: Dictionary = (tinctures[slot_idx] as Dictionary).duplicate(true)
	tinctures.remove_at(slot_idx)
	var tid: String = str(tinc.get("id", ""))
	combat["events"] = []
	combat["fx_events"] = []
	combat["undo_stack"] = []
	combat["counters"]["undo_blocked_tincture"] = true

	var heroes: Array = combat["heroes"]
	var enemies: Array = combat["enemies"]

	if tid == "tinc_hearth_elixir":
		var low: Dictionary = _lowest_hp_hero(combat)
		if not low.is_empty():
			var hi: int = heroes.find(low)
			low["statuses"]["poison"] = 0
			low["statuses"]["shock"] = 0
			low["statuses"]["hollowed"] = 0
			low["statuses"]["cursed"] = 0
			_heal_hero(combat, low, 8)
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hi, "style": "heal", "val": 8})
			_set_hero_expr(combat, low, "smile", "", "hearth elixir!", "heal")
		_emit_fx(combat, {"type": "callout", "text": "hearth elixir: +8 hp & cleansed!", "color": "emerald"})
	elif tid == "tinc_voltaic_draught":
		for ei in range(enemies.size()):
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "shock", "dmg": 7})
				_damage_enemy(combat, en, 7, false)
				if bool(en["alive"]):
					_apply_enemy_debuff(combat, en, "shock", 1)
		_emit_ev(combat, "", "aggression", "", "shock", false)
		_emit_fx(combat, {"type": "callout", "text": "voltaic draught: 7 dmg & shock all!", "color": "cyan"})
	elif tid == "tinc_iron_ward":
		for hi in range(heroes.size()):
			var h: Dictionary = heroes[hi]
			if bool(h["alive"]):
				h["shield"] = int(h["shield"]) + 7
				_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hi, "style": "shield", "val": 7})
		_emit_ev(combat, "", "smile", "", "shield_all", false)
		_emit_fx(combat, {"type": "callout", "text": "iron ward: +7 shield all!", "color": "cyan"})
	elif tid == "tinc_aether_oil":
		combat["rerolls_left"] = int(combat["rerolls_left"]) + 2
		_emit_ev(combat, "", "smile", "", "dice", false)
		_emit_fx(combat, {"type": "callout", "text": "aether oil: +2 rerolls!", "color": "gold"})
	elif tid == "tinc_eclipse_ash":
		var ecl: int = int(combat.get("eclipse", 0))
		if ecl > 0:
			_shift_eclipse(combat, -1)
		elif ecl < 0:
			_shift_eclipse(combat, 1)
		combat["counters"]["next_die_bonus"] = int(combat["counters"].get("next_die_bonus", 0)) + 2
		_emit_ev(combat, "", "thoughtfulness", "", "empower", false)
		_emit_fx(combat, {"type": "callout", "text": "eclipse ash: twilight & +2 next die!", "color": "gold"})
	elif tid == "tinc_blight_vial":
		for ei in range(enemies.size()):
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "poison", "dmg": 4})
				_apply_enemy_debuff(combat, en, "poison", 4)
		_emit_ev(combat, "", "smile", "", "poison", false)
		_emit_fx(combat, {"type": "callout", "text": "blight vial: 4 poison all!", "color": "emerald"})

	_check_victory(combat)
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat, "tincture": tinc}
