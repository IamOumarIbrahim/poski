class_name CombatEngine
extends RefCounted

## Pure deterministic Portrait-Combat Dice-Allocation Engine (Slice & Dice x Darkest Dungeon).
## - Supports 3-Hero Party vs 1-3 Living-Portrait Enemies/Bosses
## - Custom 6-face Ability Dice per hero with Lock + 2 Rerolls + Cantrip auto-triggers
## - Anti-scum Undo Stack (reverts die allocations freely; clears on Reroll)
## - All 16 Face Kinds, 8 Statuses, 24 Relics, 8 Duo Synergies, 20 Ascensions, 10 Daily Modifiers
## - Live Incoming / Lethal Preview + 12-Expression Snaps & 5-Word Combat Bark Event Stream

static func start_combat(run_state: Dictionary, enemy_ids: Array, node_type: String, bg_file: String, rng: RandomNumberGenerator) -> Dictionary:
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var enemies_cat: Dictionary = RogueliteCatalog.get_enemies()
	var relics: Array = run_state.get("relics", [])
	var asc: int = int(run_state.get("ascension", 0))
	var act: int = int(run_state.get("act", 1))
	var daily_mod_id: String = str(run_state.get("daily_modifier", {}).get("id", ""))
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
		if daily_mod_id == "mod_iron_vigil":
			h["shield"] = int(h["shield"]) + 5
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

	# Build enemies with Act/Endless/Ascension/Daily scaling (NEVER spawn a hero currently in the player's squad!)
	var clean_enemy_ids: Array = _sanitize_enemy_ids(enemy_ids, squad_ids, act, node_type, rng)
	var enemies: Array = []
	var endless_mult: float = 1.0 + maxf(0.0, float(act - 3)) * 0.25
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
			if daily_mod_id == "mod_cursed_tide":
				base_hp *= 1.25
		elif tier_s == "elite":
			if asc >= 10:
				base_hp *= 1.20
		else:
			if asc >= 7:
				base_hp *= 1.15
		if daily_mod_id == "mod_iron_vigil":
			base_hp *= 1.15
		elif daily_mod_id == "mod_vampiric_lake":
			base_hp *= 1.20
		var final_hp: int = maxi(6, int(roundf(base_hp)))
		var en := {
			"uid": "e_%d" % i,
			"id": eid,
			"name": str(tmpl["name"]),
			"portrait_id": str(tmpl["portrait_id"]),
			"tier": tier_s,
			"is_boss": (tier_s == "boss"),
			"hp": final_hp,
			"hp_max": final_hp,
			"shield": 4 if (tier_s == "elite" and asc >= 4) else 0,
			"statuses": {"poison": 2 if relics.has("relic_fog_censer") else 0, "shock": 0, "blessed": 0, "ember_ward": 1 if (tier_s == "boss" and act >= 2 and asc >= 12) else 0},
			"intents": (tmpl["intents"] as Array).duplicate(true),
			"intent": {},
			"expression": "aggression" if tier_s == "boss" else "calm",
			"bark": "",
			"alive": true,
		}
		enemies.append(en)

	var base_rerolls: int = 1
	if relics.has("relic_fletch_gear"):
		base_rerolls += 1
	if daily_mod_id == "mod_blood_moon" or daily_mod_id == "mod_cantrip_surge":
		base_rerolls += 1
	if has_duo.call("duo_ashen_eclipse"):
		base_rerolls += 1

	var turn1_bonus: int = 0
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
		"daily_mod_id": daily_mod_id,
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
			"straw_charm_used": false,
			"next_die_bonus": 0,
		},
		"events": [],
		"fx_events": [],
		"rng_state": rng.state,
	}

	_roll_enemy_intents(combat, rng)
	_roll_hero_dice(combat, rng, false)
	combat["rng_state"] = rng.state
	combat["preview"] = compute_incoming_preview(combat)
	return combat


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
		_emit_ev(combat, "", "smile", "", "empower", false, "", "", "twilight_surge")
		_emit_fx(combat, {"type": "callout", "text": "twilight surge: next die +2!", "color": "gold"})
	elif new_e == -2 and old_e != -2:
		_emit_ev(combat, "", "aggression", "", "", false, "", "", "total_umbra")
		_emit_fx(combat, {"type": "callout", "text": "total umbra: all attacks +3!", "color": "crimson"})
	elif new_e == 2 and old_e != 2:
		_emit_ev(combat, "", "smile", "", "", false, "", "", "total_radiance")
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


static func _set_hero_expr(combat: Dictionary, h: Dictionary, expr: String, bark_key: String = "", custom_bark: String = "", sfx: String = "") -> void:
	h["expression"] = expr
	var b: String = custom_bark
	if b.is_empty() and not bark_key.is_empty():
		var hcat: Dictionary = RogueliteCatalog.get_heroes().get(str(h["id"]), {})
		b = str(hcat.get("barks", {}).get(bark_key, ""))
	if not b.is_empty():
		h["bark"] = b
	_emit_ev(combat, str(h["id"]), expr, b, sfx, false, "", bark_key)


static func _roll_enemy_intents(combat: Dictionary, rng: RandomNumberGenerator) -> void:
	var living_h: Array[int] = []
	for i in range((combat["heroes"] as Array).size()):
		if bool(combat["heroes"][i]["alive"]):
			living_h.append(i)
	if living_h.is_empty():
		return
	var asc: int = int(combat.get("ascension", 0))
	var act: int = int(combat.get("act", 1))
	var dmod: String = str(combat.get("daily_mod_id", ""))
	var has_blood_moon_relic: bool = _has_relic(combat, "relic_blood_moon")

	for en in combat["enemies"]:
		if not bool(en["alive"]):
			en["intent"] = {}
			continue
		var pool: Array = en["intents"]
		var raw: Dictionary = (pool[rng.randi_range(0, pool.size() - 1)] as Dictionary).duplicate(true)
		var kind: String = str(raw["kind"])
		var val: int = int(raw["value"]) + maxi(0, act - 3)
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
			if dmod == "mod_blood_moon":
				val += 1
			elif dmod == "mod_high_council":
				val += 2
			if has_blood_moon_relic:
				val += 1
		if kind in ["poison", "poison_all"]:
			if asc >= 17:
				val += 1
			if dmod == "mod_alchemical_fog":
				val += 1
		raw["value"] = val
		raw["target_hero_idx"] = living_h[rng.randi_range(0, living_h.size() - 1)]
		en["intent"] = raw
		en["expression"] = "aggression" if kind in ["attack", "attack_all", "hollow", "shock"] else "thoughtfulness"


static func _roll_hero_dice(combat: Dictionary, rng: RandomNumberGenerator, only_unlocked: bool) -> void:
	var dmod: String = str(combat.get("daily_mod_id", ""))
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
		if int(h["statuses"].get("hollowed", 0)) > 0 and str(rf["kind"]) != "blank":
			h["statuses"]["hollowed"] = int(h["statuses"]["hollowed"]) - 1
			rf = RogueliteCatalog.face("blank", 0, "hollowed!", "self")
			_set_hero_expr(combat, h, "sadness", "", "my die went hollow!", "hollowed")
			_emit_ev(combat, "", "sadness", "", "", false, "", "", "hollowed")
		h["rolled_face"] = rf
		h["used"] = false

		# Blank triggers (Relic / Daily Mod)
		if str(rf["kind"]) == "blank":
			_set_hero_expr(combat, h, "awkwardness", "blank", "", "blank")
			if _has_relic(combat, "relic_crow_feather"):
				for ally in combat["heroes"]:
					if bool(ally["alive"]):
						ally["shield"] = int(ally["shield"]) + 3
				_emit_ev(combat, str(h["id"]), "smile", "", "shield", false)
			if dmod == "mod_cantrip_surge":
				for en in combat["enemies"]:
					if bool(en["alive"]):
						_damage_enemy(combat, en, 2, false)
		# Cantrip faces fire immediately on roll!
		elif str(rf.get("keyword", "")) == "cantrip":
			_trigger_cantrip(combat, h, rf)


static func _trigger_cantrip(combat: Dictionary, h: Dictionary, rf: Dictionary) -> void:
	var kind: String = str(rf["kind"])
	var val: int = _effective_face_value(combat, h, rf)
	# Mark die spent immediately so Cantrips cannot be double-cast or infinitely looped!
	h["used"] = true
	h["locked"] = false
	if kind == "reroll":
		combat["rerolls_left"] = int(combat["rerolls_left"]) + maxi(1, val)
		_set_hero_expr(combat, h, "smile", "", "+%d reroll!" % maxi(1, val), "dice")
	elif kind == "shield":
		h["shield"] = int(h["shield"]) + val
		_set_hero_expr(combat, h, "smile", "defend", "", "shield")
	elif kind == "cleave":
		_set_hero_expr(combat, h, "laughter", "attack", "", "cleave")
		for en in combat["enemies"]:
			if bool(en["alive"]):
				_damage_enemy(combat, en, val, false)
		_check_victory(combat)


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
	var sh_now: int = int(en.get("shield", 0))
	var en_hp: int = int(en.get("hp", 0))
	var en_max: int = maxi(1, int(en.get("hp_max", 1)))

	if kind == "strike":
		raw_dmg = val
		if _has_relic(combat, "relic_iron_dagger") and int(combat["counters"].get("strikes_combat", 0)) == 0:
			raw_dmg += 3
		if str(h["id"]) == "baski" and int(combat["counters"].get("strikes_turn", 0)) == 0 and sh_now > 0:
			raw_dmg += 2
		if _has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0:
			raw_dmg += 2
		if _has_duo(combat, "duo_sanctum_guard") and kw == "ranged" and not bool(combat["counters"].get("night_watch_used", false)):
			raw_dmg += 2
		pierce = (kw == "ranged" or str(h["id"]) == "sova")
	elif kind == "cleave":
		raw_dmg = val
		if _has_duo(combat, "duo_sanctum_guard") and not bool(combat["counters"].get("night_watch_used", false)):
			raw_dmg += 2
		if _has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0:
			raw_dmg += 2
	elif kind == "execute":
		var thresh: float = 0.60 if _has_relic(combat, "relic_emerald_ring") else 0.50
		is_exec_2x = (float(en_hp) <= float(en_max) * thresh)
		raw_dmg = val * 2 if is_exec_2x else val
		pierce = (kw == "ranged" or str(h["id"]) == "sova")
	elif kind == "shock":
		raw_dmg = val
	elif kind == "steal_shield":
		var stolen: int = mini(sh_now, val)
		sh_now -= stolen
		raw_dmg = maxi(1, val - stolen)
	elif kind == "curse_flip":
		raw_dmg = val + (2 if str(h["id"]) == "eye_tyrant" else 0)
	elif kind == "poison":
		if str(h["id"]) == "emerald_sorceress" and int(en["statuses"].get("ember_ward", 0)) == 0:
			raw_dmg = 1
			pierce = true

	var eff_dmg: int = raw_dmg
	if eff_dmg > 0 and int(en["statuses"].get("shock", 0)) > 0 and _has_hero(combat, "alchemist_boss"):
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
	}


static func effective_enemy_intent_value(combat: Dictionary, en: Dictionary) -> int:
	var it: Dictionary = en.get("intent", {})
	if it.is_empty():
		return 0
	var kind: String = str(it.get("kind", ""))
	var shock_pen: int = 2 if _has_hero(combat, "eclipse_shadow") else 1
	var ecl: int = int(combat.get("eclipse", 0))
	var val: int = maxi(1, int(it.get("value", 0)) - (shock_pen if int(en.get("statuses", {}).get("shock", 0)) > 0 else 0))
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
	if int(st.get("shock", 0)) > 0:
		val -= 1
	if _has_relic(combat, "relic_rebel_banner") and int(h["hp"]) * 2 <= int(h["hp_max"]):
		val += 2
	var dmod: String = str(combat.get("daily_mod_id", ""))
	var ecl: int = int(combat.get("eclipse", 0))
	if kind in ["strike", "cleave", "execute", "shock"]:
		if ecl == -2:
			val += 3
		if _has_relic(combat, "relic_crimson_crown"):
			val += 1
		if _has_relic(combat, "relic_blood_moon"):
			val += 2
		if dmod == "mod_blood_moon":
			val += 1
		elif dmod == "mod_glass_eclipse":
			val += 2
		if kind == "strike" and str(h["id"]) == "fiddlestik" and int(h["hp"]) * 2 <= int(h["hp_max"]):
			val += 2
		if kind == "shock" and _has_relic(combat, "relic_seal_scroll"):
			val += 2
		if _has_hero(combat, "shadow_duelist") and (int(combat["counters"].get("casts_turn", 0)) % 2 == 1):
			val += 3
	elif kind in ["shield", "shield_all"]:
		if ecl == 2:
			val += 2
		if _has_relic(combat, "relic_signet_ring"):
			val += 1
		if str(h["id"]) == "brigette":
			val += 1
	elif kind in ["heal", "heal_all"]:
		if ecl == 2:
			val += 2
		if _has_relic(combat, "relic_vitality_vial"):
			val += 1
		if str(h["id"]) == "celeste":
			val += 1
	elif kind == "poison":
		if _has_relic(combat, "relic_emerald_shard"):
			val += 1
		if dmod == "mod_alchemical_fog":
			val += 1
	elif kind == "empower":
		if _has_relic(combat, "relic_academy_crest"):
			val += 1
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
		for hi in eligible_hollow_idxs:
			var ch: Dictionary = combat["heroes"][hi]
			if bool(ch["alive"]) and not bool(ch["used"]) and str(ch.get("rolled_face", {}).get("kind", "blank")) != "blank":
				usable_hollow.append(hi)
		var pick_pool: Array[int] = usable_hollow if not usable_hollow.is_empty() else eligible_hollow_idxs
		var pick_hi: int = pick_pool[rng.randi_range(0, pick_pool.size() - 1)]
		var hh: Dictionary = combat["heroes"][pick_hi]
		hh["hp"] = maxi(1, int(hh["hp"]) - 2)
		hh["statuses"]["empower"] = int(hh["statuses"].get("empower", 0)) + 2
		if str(hh["id"]) != "pale_inquisitor":
			hh["statuses"]["hollowed"] = int(hh["statuses"].get("hollowed", 0)) + 1
		_set_hero_expr(combat, hh, "aggression", "", "hollow overclock +2!", "hollowed")
		_emit_ev(combat, str(hh["id"]), "discomfort", "", "", false, "hurt", "", "overclock")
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

	# Relic: Voss's Voltaic Coil (every 2nd reroll deals 3 AoE lightning)
	if _has_relic(combat, "relic_voss_coil") and (int(combat["counters"]["rerolls_total"]) % 2 == 0):
		_emit_ev(combat, "alchemist_boss", "laughter", "voltaic discharge!", "shock", false)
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


static func allocate_die(combat: Dictionary, hero_idx: int, target_side: String, target_idx: int) -> Dictionary:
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
	combat["counters"]["casts_turn"] = int(combat["counters"]["casts_turn"]) + 1
	h["used"] = true
	h["locked"] = false

	# Duo: Shattered Spire (+1 Empower to next die after Arcanist cast)
	if _has_duo(combat, "duo_shattered_spire") and str(h.get("role", "")) == "arcanist":
		combat["counters"]["next_die_bonus"] = int(combat["counters"]["next_die_bonus"]) + 1

	# Execute ability
	if kind == "strike":
		var en: Dictionary = enemies[target_idx]
		var dmg: int = val
		combat["counters"]["strikes_combat"] = int(combat["counters"]["strikes_combat"]) + 1
		combat["counters"]["strikes_turn"] = int(combat["counters"]["strikes_turn"]) + 1
		if _has_relic(combat, "relic_iron_dagger") and int(combat["counters"]["strikes_combat"]) == 1:
			dmg += 3
		if str(h["id"]) == "baski" and int(combat["counters"]["strikes_turn"]) == 1 and int(en["shield"]) > 0:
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
		var dealt: int = _damage_enemy(combat, en, dmg, pierce)
		if kw == "vampiric" and dealt > 0:
			var vheal: int = dealt + (1 if str(h["id"]) == "empress" else 0)
			_heal_hero(combat, h, vheal)
			_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "heal", "val": vheal})
			if _has_duo(combat, "duo_two_empresses"):
				h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1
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
		var any_kill := false
		var nw_bonus: int = 0
		if _has_duo(combat, "duo_sanctum_guard") and not bool(combat["counters"].get("night_watch_used", false)):
			nw_bonus = 2
			combat["counters"]["night_watch_used"] = true
			_emit_fx(combat, {"type": "callout", "text": "sanctum guard: +2 cleave!", "color": "gold"})
		_emit_ev(combat, str(h["id"]), "aggression", "", "cleave", false)
		for ei in range(enemies.size()):
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				var dmg: int = val + nw_bonus + (2 if (_has_duo(combat, "duo_broken_oath") and int(en["statuses"].get("poison", 0)) > 0) else 0)
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "cleave", "dmg": dmg})
				_damage_enemy(combat, en, dmg, false)
				if not bool(en["alive"]):
					any_kill = true
		_set_hero_expr(combat, h, "laughter" if any_kill else "aggression", "crit" if any_kill else "attack", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "execute":
		var en: Dictionary = enemies[target_idx]
		var thresh: float = 0.60 if _has_relic(combat, "relic_emerald_ring") else 0.50
		var dmg: int = val * 2 if (float(en["hp"]) <= float(en["hp_max"]) * thresh) else val
		var pierce: bool = (kw == "ranged" or str(h["id"]) == "sova")
		_emit_ev(combat, str(h["id"]), "aggression", "", "execute", false)
		_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": target_idx, "style": "execute", "dmg": dmg})
		_damage_enemy(combat, en, dmg, pierce)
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
		_set_hero_expr(combat, h, "smile", "defend", "", "heal")
		_shift_eclipse(combat, 1)

	elif kind == "heal_all":
		for ai in range(heroes.size()):
			var ally: Dictionary = heroes[ai]
			if bool(ally["alive"]):
				_heal_hero(combat, ally, val, h)
				_emit_fx(combat, {"type": "buff", "side": "hero", "idx": ai, "style": "heal", "val": val})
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
				if _apply_enemy_debuff(combat, en, "poison", val):
					landed = true
					en["expression"] = "disgust"
					if str(h["id"]) == "emerald_sorceress":
						_damage_enemy(combat, en, 1, true)
		if landed and _has_duo(combat, "duo_under_root"):
			var low_a: Dictionary = _lowest_hp_hero(combat)
			if not low_a.is_empty():
				_heal_hero(combat, low_a, 2, h)
				_emit_fx(combat, {"type": "callout", "text": "under-root: +2 heal!", "color": "emerald"})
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
		_emit_ev(combat, str(h["id"]), "aggression", "", "shock", false)
		for ei in target_idxs:
			var en: Dictionary = enemies[ei]
			if bool(en["alive"]):
				_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": ei, "style": "shock", "dmg": val})
				_damage_enemy(combat, en, val, false)
				if bool(en["alive"]):
					if _apply_enemy_debuff(combat, en, "shock", 1):
						landed = true
						en["expression"] = "discomfort"
		if _has_duo(combat, "duo_heresy_scalpel"):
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
		ally["expression"] = "smile"
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": target_idx, "style": "empower", "val": val})
		_set_hero_expr(combat, h, "thoughtfulness", "", "+%d power!" % val, "empower")
		_shift_eclipse(combat, 1)

	elif kind == "cleanse":
		var ally: Dictionary = heroes[target_idx]
		ally["statuses"]["poison"] = 0
		ally["statuses"]["shock"] = 0
		ally["statuses"]["hollowed"] = 0
		ally["statuses"]["cursed"] = 0
		ally["statuses"]["ember_ward"] = int(ally["statuses"].get("ember_ward", 0)) + 1
		if str(h["id"]) == "eclipse_light":
			ally["statuses"]["blessed"] = int(ally["statuses"].get("blessed", 0)) + 1
		var c_heal: int = 3 if _has_relic(combat, "relic_blessed_bell") else maxi(1, val - 1)
		_heal_hero(combat, ally, c_heal, h)
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": target_idx, "style": "cleanse", "val": c_heal})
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
			_set_hero_expr(combat, h, "thoughtfulness", "", "mirrored %s!" % str(copied.get("label", "die")), "copy_die")
		else:
			_set_hero_expr(combat, h, "doubt", "", "nothing to copy.", "blank")

	elif kind == "steal_shield":
		var en: Dictionary = enemies[target_idx]
		var stolen: int = mini(int(en["shield"]), val)
		en["shield"] = int(en["shield"]) - stolen
		h["shield"] = int(h["shield"]) + stolen + 2
		_emit_ev(combat, str(h["id"]), "laughter", "", "steal_shield", false)
		_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": target_idx, "style": "slash", "dmg": maxi(1, val - stolen)})
		_emit_fx(combat, {"type": "buff", "side": "hero", "idx": hero_idx, "style": "shield", "val": stolen + 2})
		_damage_enemy(combat, en, maxi(1, val - stolen), false)
		_trigger_alley_brawlers(combat)
		_set_hero_expr(combat, h, "laughter", "attack", "", "")
		_shift_eclipse(combat, -1)

	elif kind == "curse_flip":
		var en: Dictionary = enemies[target_idx]
		_emit_ev(combat, str(h["id"]), "thoughtfulness", "", "curse_flip", false)
		_emit_fx(combat, {"type": "hit", "side": "enemy", "idx": target_idx, "style": "curse", "dmg": val})
		_damage_enemy(combat, en, val, false)
		if bool(en["alive"]):
			_apply_enemy_debuff(combat, en, "shock", 1)
			if not (en["intent"] as Dictionary).is_empty() and str(en["intent"].get("kind", "")) in ["attack", "attack_all", "hollow", "shock"]:
				en["intent"]["value"] = maxi(1, int(en["intent"]["value"]) - 2)
			if str(h["id"]) == "rouge":
				_apply_enemy_debuff(combat, en, "poison", 2)
		if _has_duo(combat, "duo_two_empresses"):
			h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1
		if str(h["id"]) == "eye_tyrant":
			for ei in range(enemies.size()):
				if bool(enemies[ei]["alive"]):
					_damage_enemy(combat, enemies[ei], 2, false)
		_set_hero_expr(combat, h, "thoughtfulness", "attack", "", "")
		_shift_eclipse(combat, -1)

	_check_victory(combat)
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat}


static func _apply_enemy_debuff(combat: Dictionary, en: Dictionary, status_key: String, amount: int) -> bool:
	if not bool(en["alive"]) or amount <= 0:
		return false
	if int(en["statuses"].get("ember_ward", 0)) > 0:
		en["statuses"]["ember_ward"] = int(en["statuses"]["ember_ward"]) - 1
		en["bark"] = "warded!"
		_emit_ev(combat, str(en.get("portrait_id", "")), "calm", "warded!", "ward_block", false)
		return false
	en["statuses"][status_key] = int(en["statuses"].get(status_key, 0)) + amount
	return true


static func _damage_enemy(combat: Dictionary, en: Dictionary, raw_dmg: int, pierce: bool) -> int:
	if not bool(en["alive"]) or raw_dmg <= 0:
		return 0
	var dmg: int = raw_dmg
	var blocked: int = 0
	if int(en["statuses"].get("shock", 0)) > 0 and _has_hero(combat, "alchemist_boss"):
		dmg += 1
	if not pierce and int(en["shield"]) > 0:
		blocked = mini(int(en["shield"]), dmg)
		en["shield"] = int(en["shield"]) - blocked
		dmg -= blocked
	var e_pid: String = str(en.get("portrait_id", ""))
	if blocked > 0:
		_emit_ev(combat, e_pid, "calm", "", "shield_block", false)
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
		if str(combat.get("daily_mod_id", "")) == "mod_vampiric_lake":
			for hh in combat["heroes"]:
				if bool(hh["alive"]):
					_heal_hero(combat, hh, 3)
	elif dmg > 0:
		_emit_ev(combat, e_pid, "discomfort", "", "", false, "hurt")
	return dmg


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
		ally["statuses"]["poison"] = 0
		ally["statuses"]["shock"] = 0
		ally["statuses"]["blessed"] = int(ally["statuses"].get("blessed", 0)) + 1
	if _has_duo(combat, "duo_vanguard_coven"):
		ally["shield"] = int(ally["shield"]) + 2
	if not caster.is_empty() and str(caster.get("id", "")) == "eclipse_light":
		ally["statuses"]["blessed"] = int(ally["statuses"].get("blessed", 0)) + 1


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
	for i in range((combat["heroes"] as Array).size()):
		var h: Dictionary = combat["heroes"][i]
		out.append({"damage": 0, "after_shield": 0, "lethal": false, "poison_tick": int(h["statuses"].get("poison", 0))})
	for en in combat["enemies"]:
		if not bool(en["alive"]):
			continue
		var it: Dictionary = en.get("intent", {})
		if it.is_empty():
			continue
		var kind: String = str(it.get("kind", ""))
		var val: int = effective_enemy_intent_value(combat, en)
		if kind in ["attack", "shock", "hollow"]:
			var ti: int = int(it.get("target_hero_idx", 0))
			if ti < 0 or ti >= out.size() or not bool(combat["heroes"][ti]["alive"]):
				ti = -1
				for fi in range(out.size()):
					if bool(combat["heroes"][fi]["alive"]):
						ti = fi
						break
			if ti >= 0:
				out[ti]["damage"] = int(out[ti]["damage"]) + val
		elif kind == "attack_all":
			for i in range(out.size()):
				if bool(combat["heroes"][i]["alive"]):
					out[i]["damage"] = int(out[i]["damage"]) + val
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
	rng.state = int(combat.get("rng_state", rng.state))
	var asc: int = int(combat.get("ascension", 0))
	var shock_pen: int = 2 if _has_hero(combat, "eclipse_shadow") else 1
	var ecl: int = int(combat.get("eclipse", 0))
	var umbra_bonus: int = 3 if ecl == -2 else 0
	var rad_bonus: int = 2 if ecl == 2 else 0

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
		en["shield"] = rad_bonus # Total Radiance grants enemies +2 fortification if player turtles!
		var it: Dictionary = en.get("intent", {})
		if it.is_empty():
			continue
		var kind: String = str(it.get("kind", ""))
		var val: int = effective_enemy_intent_value(combat, en)
		en["statuses"]["shock"] = 0
		var e_pid: String = str(en.get("portrait_id", ""))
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
		elif kind == "attack_all":
			_emit_ev(combat, e_pid, "aggression", "", "cleave", false)
			for hi in range((combat["heroes"] as Array).size()):
				if bool(combat["heroes"][hi]["alive"]):
					_emit_fx(combat, {"type": "hit", "side": "hero", "idx": hi, "style": "cleave", "dmg": val})
				_hit_hero(combat, hi, val, "")
			if asc >= 11:
				en["shield"] = int(en["shield"]) + 1
		elif kind == "shock":
			var ti: int = int(it.get("target_hero_idx", 0))
			_emit_ev(combat, e_pid, "aggression", "", "shock", false)
			_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "shock", "dmg": val})
			_hit_hero(combat, ti, val, "shock")
		elif kind == "hollow":
			var ti: int = int(it.get("target_hero_idx", 0))
			_emit_ev(combat, e_pid, "aggression", "", "hollowed", false)
			_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "hollow", "dmg": val})
			_hit_hero(combat, ti, val, "hollowed")
		elif kind == "poison":
			var ti: int = int(it.get("target_hero_idx", 0))
			_emit_ev(combat, e_pid, "smile", "", "poison", false)
			_emit_fx(combat, {"type": "hit", "side": "hero", "idx": ti, "style": "poison", "dmg": val})
			_apply_hero_debuff(combat, ti, "poison", val)
		elif kind == "poison_all":
			_emit_ev(combat, e_pid, "smile", "", "poison", false)
			for hi in range((combat["heroes"] as Array).size()):
				if bool(combat["heroes"][hi]["alive"]):
					_emit_fx(combat, {"type": "hit", "side": "hero", "idx": hi, "style": "poison", "dmg": val})
				_apply_hero_debuff(combat, hi, "poison", val)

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
	combat["rerolls_left"] = int(combat["rerolls_max"])

	var keep_half_shield: bool = _has_duo(combat, "duo_iron_wall")
	for h in combat["heroes"]:
		if not bool(h["alive"]):
			continue
		h["shield"] = int(floor(float(h["shield"]) * 0.5)) if keep_half_shield else 0
		h["locked"] = false
		h["used"] = false
		h["statuses"]["shock"] = maxi(0, int(h["statuses"].get("shock", 0)) - 1)
		h["statuses"]["blessed"] = 0
		if _has_relic(combat, "relic_clock_pendulum") and int(combat["turn"]) >= 3:
			h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1

	_roll_enemy_intents(combat, rng)
	_roll_hero_dice(combat, rng, false)
	combat["rng_state"] = rng.state
	combat["preview"] = compute_incoming_preview(combat)
	return {"ok": true, "combat": combat}


static func _hit_hero(combat: Dictionary, hero_idx: int, raw_dmg: int, debuff: String) -> void:
	var heroes: Array = combat["heroes"]
	if hero_idx < 0 or hero_idx >= heroes.size():
		return
	var h: Dictionary = heroes[hero_idx]
	if not bool(h["alive"]):
		# Retarget first living hero so intents don't whiff into corpses
		for alt in heroes:
			if bool(alt["alive"]):
				h = alt
				break
	if not bool(h["alive"]):
		return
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
		_set_hero_expr(combat, h, "discomfort", "hurt", "", "")
		if int(h["hp"]) > 0:
			_emit_ev(combat, str(h["id"]), "discomfort", "", "", false, "hurt")
		if str(h["id"]) == "brynn" and int(h["hp"]) > 0:
			h["statuses"]["empower"] = int(h["statuses"].get("empower", 0)) + 1
		if _has_hero(combat, "feathered_armor"):
			for ally in heroes:
				if str(ally["id"]) == "feathered_armor" and bool(ally["alive"]):
					ally["shield"] = int(ally["shield"]) + 1
		if int(h["hp"]) <= 0:
			_handle_hero_death(combat, h)
	if not debuff.is_empty() and bool(h["alive"]):
		_apply_hero_debuff(combat, heroes.find(h), debuff, 1)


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
	if _has_relic(combat, "relic_straw_charm") and not bool(combat["counters"].get("straw_charm_used", false)):
		combat["counters"]["straw_charm_used"] = true
		h["hp"] = 3
		h["alive"] = true
		_set_hero_expr(combat, h, "laughter", "", "straw charm saved me!", "revive")
		return
	h["alive"] = false
	h["used"] = true
	h["expression"] = "sadness"
	h["bark"] = "fallen..."
	_emit_ev(combat, str(h["id"]), "sadness", "fallen...", "", false, "death")
