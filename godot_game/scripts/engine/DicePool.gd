class_name DicePool
extends RefCounted

## Roll-First Gothic d6 Fate Dice Pool Engine.
## At Dusk, players roll 4-6 d6 dice, manipulate them with Class Abilities, Companion Powers,
## Items, and Resolve, then allocate exact dice to Action Cards and Boss Intents with
## 100% deterministic outcome previews (zero blind % gambling).

static func compute_pool_size(state: Dictionary) -> int:
	var player: Dictionary = state.get("player", {})
	var hp: int = int(player.get("hp", 24))
	var hp_max: int = maxi(1, int(player.get("hp_max", 24)))
	var res: int = int(player.get("resolve", 30))
	var res_max: int = maxi(1, int(player.get("resolve_max", 30)))
	var cls_id: String = str(player.get("class_id", "oathspeaker"))
	var statuses: Array = player.get("statuses", [])
	var perks: Array = player.get("perks", [])
	var inv: Array = state.get("inventory", [])
	var in_boss: bool = (state.get("active_boss") != null and typeof(state.get("active_boss")) == TYPE_DICTIONARY and not (state.get("active_boss") as Dictionary).is_empty())

	var count: int = 5
	var wound_pct: float = 0.20 if cls_id == "vanguard" else 0.35
	if float(hp) / float(hp_max) <= wound_pct:
		count -= 1
	if statuses.has("status_hollowed") and not statuses.has("status_ember_ward"):
		count -= 1
	if float(res) / float(res_max) >= 0.75:
		count += 1
	if in_boss and perks.has("perk_oathbound"):
		count += 1
	if in_boss and cls_id == "crow_touched":
		count += 1
	if inv.has("item_crimson_crown"):
		count += 1
	return clampi(count, 3, 6)


static func roll_night_pool(state: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	var r := rng if rng != null else _make_rng()
	var pool: Array = []
	var next_id: int = 1

	# Morgana's Preservation passive: carry 1 preserved die into tonight if Morgana is not lost!
	var flags: Dictionary = state.get("flags", {})
	var preserved: Variant = state.get("preserved_die", null)
	if preserved != null and typeof(preserved) == TYPE_DICTIONARY and not bool(flags.get("morgana_lost", false)):
		var pd: Dictionary = (preserved as Dictionary).duplicate(true)
		pd["id"] = next_id
		pd["spent"] = false
		pd["kind"] = "ember"
		pool.append(pd)
		next_id += 1

	var target_count: int = compute_pool_size(state)
	var player: Dictionary = state.get("player", {})
	var perks: Array = player.get("perks", [])
	var inv: Array = state.get("inventory", [])
	var in_boss: bool = (state.get("active_boss") != null and typeof(state.get("active_boss")) == TYPE_DICTIONARY and not (state.get("active_boss") as Dictionary).is_empty())
	var rerolled_one: bool = false
	var floored_one: bool = false

	# Check special boon dice (Solenne's Radiant Boon, Nyxara's Umbral Boon, Crimson Crown)
	var radiant_slots: int = 0
	if inv.has("item_crimson_crown"):
		radiant_slots += 1
	if bool(flags.get("boon_solenne", false)):
		radiant_slots += 1
	if in_boss and perks.has("perk_oathbound"):
		radiant_slots += 1

	var umbral_slots: int = 0
	if bool(flags.get("boon_nyxara", false)):
		umbral_slots += 1
	if in_boss and str(player.get("class_id", "")) == "crow_touched":
		umbral_slots += 1

	while pool.size() < target_count:
		var kind: String = "normal"
		var val: int = r.randi_range(1, 6)
		if radiant_slots > 0:
			kind = "radiant"
			val = r.randi_range(4, 6)
			radiant_slots -= 1
		elif umbral_slots > 0:
			kind = "umbral"
			val = r.randi_range(1, 6)
			if val == 1:
				val = 6
			umbral_slots -= 1
		else:
			if val == 1 and perks.has("perk_loaded_ember") and not rerolled_one:
				val = r.randi_range(2, 6)
				rerolled_one = true
			elif val == 1 and inv.has("item_clockwork_gear") and not floored_one:
				val = 2
				floored_one = true
		pool.append({
			"id": next_id,
			"value": val,
			"kind": kind,
			"spent": false,
		})
		next_id += 1

	# Sort descending for immediate tactical readability
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["value"]) > int(b["value"])
	)
	return pool


static func compute_skill_bonus(state: Dictionary, skill: String) -> int:
	if skill.is_empty():
		return 0
	var sk := skill.to_lower()
	var player: Dictionary = state.get("player", {})
	var ab_key: String = PoskiCatalog.get_skill_ability(sk)
	var abilities: Dictionary = player.get("abilities", {})
	var ab_mod: int = PoskiCatalog.ability_modifier(int(abilities.get(ab_key, 10)))
	# Convert D&D modifier cleanly to d6 tactical bonus (-1 to +2)
	var bonus: int = clampi(int(floor(float(ab_mod) / 2.0)), -1, 2)

	var profs: Array = player.get("proficiencies", [])
	if profs.has(sk):
		bonus += 1

	var inv: Array = state.get("inventory", [])
	for iid_raw in inv:
		var iid: String = str(iid_raw)
		if PoskiCatalog.ITEMS.has(iid):
			var eff: Dictionary = PoskiCatalog.ITEMS[iid].get("effect", {})
			var sb: Variant = eff.get("skill_bonus", null)
			if typeof(sb) == TYPE_DICTIONARY and (sb as Dictionary).has(sk):
				bonus += int((sb as Dictionary)[sk])

	var perks: Array = player.get("perks", [])
	if sk == "persuasion" and perks.has("perk_unbroken_oath"):
		bonus += 1

	# District rule: Arcane Academy grants +1 on Arcana & Investigation
	var dist_id: String = str(state.get("current_district", "hearth_tavern"))
	if dist_id == "arcane_academy" and (sk == "arcana" or sk == "investigation"):
		bonus += 1

	# Nightly Twist: Alchemical Fog grants +1 on Stealth & Arcana
	var twist_id: String = str(state.get("current_twist_id", ""))
	if twist_id == "alchemical_fog" and (sk == "stealth" or sk == "arcana"):
		bonus += 1

	# Faction standing modifier in current district
	var fac_id: String = PoskiCatalog.district_faction_id(dist_id)
	var standing: int = int((state.get("factions", {}) as Dictionary).get(fac_id, 0))
	if standing >= 3:
		bonus += 1
	elif standing <= -3:
		bonus -= 1

	return clampi(bonus, -2, 3)


static func evaluate_slot(die: Dictionary, slot: Dictionary, state: Dictionary) -> Dictionary:
	## Deterministic evaluation of slotting `die` into `slot`.
	## Slot kinds:
	##   - "standard": skill check (effective >= 6 breakthrough, 4-5 partial, <=3 complication)
	##   - "low_die": requires raw die <= max_die (default 3); clean reward, zero failure!
	##   - "safe": accepts any die cleanly for utility/heal/gold
	##   - "boss_counter": counters a boss intent if effective >= threshold (default 4 or 5)
	##   - "boss_break" / "boss_truth": pushes boss Break or Redemption track
	var raw_val: int = int(die.get("value", 1))
	var slot_kind: String = str(slot.get("slot_kind", "standard"))
	var skill: String = str(slot.get("skill", "") if slot.get("skill") != null else "")
	var player: Dictionary = state.get("player", {})
	var perks: Array = player.get("perks", [])
	var inv: Array = state.get("inventory", [])
	var dist_id: String = str(state.get("current_district", "hearth_tavern"))
	var twist_id: String = str(state.get("current_twist_id", ""))
	var riposte_bonus: int = 1 if bool(state.get("temp_riposte_ready", false)) else 0

	# Affordability / item / low-die gate check
	var gold_cost: int = int(slot.get("gold_cost", 0))
	if gold_cost > 0 and int(player.get("gold", 0)) < gold_cost:
		return {"valid": false, "reason": "need %dg" % gold_cost, "tier": "invalid"}
	var req_item: String = str(slot.get("requires_item", "") if slot.get("requires_item") != null else "")
	if not req_item.is_empty() and not inv.has(req_item):
		return {"valid": false, "reason": "requires %s" % req_item.replace("item_", "").replace("_", " "), "tier": "invalid"}
	if bool(slot.get("used_tonight", false)):
		return {"valid": false, "reason": "already completed tonight", "tier": "invalid"}

	var sk_bonus: int = compute_skill_bonus(state, skill) if not skill.is_empty() else 0
	if perks.has("perk_lantern_reach") and (slot_kind == "low_die" or slot_kind == "boss_counter" or bool(slot.get("is_threat", false))):
		sk_bonus += 1
	var eff_val: int = raw_val + sk_bonus

	# Low-Die Slot (turns bad 1-3 rolls into smart plays!)
	if slot_kind == "low_die":
		var max_allowed: int = int(slot.get("max_die", 3))
		if raw_val > max_allowed:
			return {"valid": false, "reason": "needs die <= %d" % max_allowed, "tier": "invalid", "effective_value": eff_val}
		var gold_gain: int = int(slot.get("reward_gold", 15))
		if str(player.get("class_id", "")) == "shadowblade":
			gold_gain += 10
		if perks.has("perk_gilded_hands") and gold_gain > 0:
			gold_gain = int(round(gold_gain * 1.35))
		var res_gain: int = int(slot.get("reward_resolve", 3))
		if dist_id == "hearth_tavern":
			res_gain += 2
		var armor_gain: int = 3 if dist_id == "dead_cornfield" else int(slot.get("reward_armor", 0))
		var xp_gain: int = int(slot.get("reward_xp", 20)) + (10 if dist_id == "dead_cornfield" else 0)
		return {
			"valid": true,
			"tier": "breakthrough",
			"effective_value": eff_val,
			"skill_bonus": sk_bonus,
			"clock_ticks": int(slot.get("clock_ticks", 1)),
			"boss_break": 0,
			"boss_truth": 0,
			"hp_delta": int(slot.get("reward_hp", 0)),
			"resolve_delta": res_gain,
			"armor_delta": armor_gain,
			"gold_delta": gold_gain - gold_cost,
			"xp_delta": xp_gain,
			"summary": _fmt_outcome("clean play", int(slot.get("clock_ticks", 1)), gold_gain - gold_cost, int(slot.get("reward_hp", 0)), res_gain, armor_gain, 0, 0),
		}

	# Safe Utility Slot (accepts any die)
	if slot_kind == "safe":
		var gold_gain_s: int = int(slot.get("reward_gold", 0))
		if perks.has("perk_gilded_hands") and gold_gain_s > 0:
			gold_gain_s = int(round(gold_gain_s * 1.35))
		var res_gain_s: int = int(slot.get("reward_resolve", 4)) + (2 if dist_id == "hearth_tavern" else 0)
		var hp_gain_s: int = int(slot.get("reward_hp", 4))
		return {
			"valid": true,
			"tier": "partial",
			"effective_value": eff_val,
			"skill_bonus": sk_bonus,
			"clock_ticks": int(slot.get("clock_ticks", 0)),
			"boss_break": 0,
			"boss_truth": 0,
			"hp_delta": hp_gain_s,
			"resolve_delta": res_gain_s,
			"armor_delta": int(slot.get("reward_armor", 0)),
			"gold_delta": gold_gain_s - gold_cost,
			"xp_delta": int(slot.get("reward_xp", 15)),
			"summary": _fmt_outcome("steady", int(slot.get("clock_ticks", 0)), gold_gain_s - gold_cost, hp_gain_s, res_gain_s, int(slot.get("reward_armor", 0)), 0, 0),
		}

	# Boss Intent Counter Slot
	if slot_kind == "boss_counter":
		var threshold: int = int(slot.get("threshold", 5))
		var countered: bool = (eff_val >= threshold)
		var bonus_break: int = (1 if (countered and perks.has("perk_twin_ash_tempo")) else 0) + (riposte_bonus if countered else 0)
		return {
			"valid": true,
			"tier": "breakthrough" if countered else "complication",
			"effective_value": eff_val,
			"skill_bonus": sk_bonus,
			"countered": countered,
			"clock_ticks": 0,
			"boss_break": bonus_break,
			"boss_truth": 0,
			"hp_delta": 0,
			"resolve_delta": 1 if countered else -2,
			"armor_delta": 0,
			"gold_delta": 0,
			"xp_delta": 20 if countered else 5,
			"summary": ("countered! intent negated" + (" (+%d break)" % bonus_break if bonus_break > 0 else "")) if countered else ("too low (%d < %d) - intent remains" % [eff_val, threshold]),
		}

	# Boss Break or Boss Truth Track Slot
	if slot_kind == "boss_break" or slot_kind == "boss_truth":
		var is_truth: bool = (slot_kind == "boss_truth")
		var boss: Dictionary = state.get("active_boss", {})
		var boss_id: String = str(boss.get("boss_id", ""))
		var has_key: bool = false
		for iid_raw in inv:
			var iid: String = str(iid_raw)
			if PoskiCatalog.ITEMS.has(iid) and str(PoskiCatalog.ITEMS[iid].get("effect", {}).get("boss_key", "")) == boss_id:
				has_key = true
		var tier: String = "breakthrough" if eff_val >= 6 else ("partial" if eff_val >= 4 else "complication")
		var dmg: int = 2 if tier == "breakthrough" else (1 if tier == "partial" else 0)
		if tier == "breakthrough":
			if dist_id == "lake_of_sorrows":
				dmg += 1
			if str(player.get("class_id", "")) == "arcanist" and skill == "arcana":
				dmg += 1
			if not is_truth and inv.has("item_emerald_shard"):
				dmg += 1
		if is_truth and has_key and dmg > 0:
			dmg += 1
		if not is_truth and dmg > 0:
			dmg += riposte_bonus
		var hp_d: int = 0
		var res_d: int = 0
		var comp_dmg: int = _complication_dmg(state, 4)
		if tier == "partial":
			if PoskiCatalog.is_physical_skill(skill):
				hp_d = -2
			else:
				res_d = -2
		elif tier == "complication":
			if PoskiCatalog.is_physical_skill(skill):
				hp_d = -comp_dmg
			else:
				res_d = -comp_dmg
		return {
			"valid": true,
			"tier": tier,
			"effective_value": eff_val,
			"skill_bonus": sk_bonus,
			"clock_ticks": 0,
			"boss_break": 0 if is_truth else dmg,
			"boss_truth": dmg if is_truth else 0,
			"hp_delta": hp_d,
			"resolve_delta": res_d,
			"armor_delta": 0,
			"gold_delta": 0,
			"xp_delta": 30 if tier == "breakthrough" else (18 if tier == "partial" else 5),
			"summary": _fmt_outcome(tier, 0, 0, hp_d, res_d, 0, 0 if is_truth else dmg, dmg if is_truth else 0),
		}

	# Standard Action / Story Clock / Threat Mitigation Slot
	var tier_s: String = "breakthrough" if eff_val >= 6 else ("partial" if eff_val >= 4 else "complication")
	var base_gold: int = int(slot.get("reward_gold", 25))
	var base_xp: int = int(slot.get("reward_xp", 30))
	var ticks: int = 0
	var hp_delta: int = 0
	var res_delta: int = 0
	var gold_out: int = -gold_cost
	var xp_out: int = 10

	if tier_s == "breakthrough":
		ticks = int(slot.get("breakthrough_ticks", 2))
		if dist_id == "lake_of_sorrows":
			ticks += 1
		if twist_id == "ticking_clock" and str(slot.get("clock_kind", "")) == "story":
			ticks += 1
		gold_out += base_gold
		if dist_id == "cathedral_quarter":
			gold_out += 10
		if twist_id == "impostor_spy" and (skill == "insight" or skill == "investigation"):
			gold_out += 25
		if perks.has("perk_gilded_hands") and gold_out > 0:
			gold_out = int(round(gold_out * 1.35))
		xp_out = base_xp + (20 if twist_id == "blood_moon" else 0)
		if str(player.get("class_id", "")) == "oathspeaker" and str(slot.get("clock_kind", "")) == "story":
			res_delta += 1
		hp_delta += int(slot.get("reward_hp", 0))
		res_delta += int(slot.get("reward_resolve", 0))
	elif tier_s == "partial":
		ticks = int(slot.get("partial_ticks", 1))
		gold_out += int(base_gold * 0.6)
		if perks.has("perk_gilded_hands") and gold_out > 0:
			gold_out = int(round(gold_out * 1.35))
		xp_out = int(base_xp * 0.7)
		var free_partial: bool = (perks.has("perk_clockwork_edge") and str(slot.get("clock_kind", "")) == "story")
		if not free_partial:
			if PoskiCatalog.is_physical_skill(skill):
				hp_delta = -2
			else:
				res_delta = -2
	else:
		ticks = 0
		var cdmg: int = _complication_dmg(state, 5)
		if PoskiCatalog.is_physical_skill(skill):
			hp_delta = -cdmg
		else:
			res_delta = -cdmg

	return {
		"valid": true,
		"tier": tier_s,
		"effective_value": eff_val,
		"skill_bonus": sk_bonus,
		"clock_ticks": ticks,
		"boss_break": 0,
		"boss_truth": 0,
		"hp_delta": hp_delta,
		"resolve_delta": res_delta,
		"armor_delta": 0,
		"gold_delta": gold_out,
		"xp_delta": xp_out,
		"summary": _fmt_outcome(tier_s, ticks, gold_out, hp_delta, res_delta, 0, 0, 0),
	}


static func apply_manipulation(state: Dictionary, op: String, die_idx: int, rng: RandomNumberGenerator = null) -> Dictionary:
	## Executes a Class Power, Companion Dice Power, or Push Resolve directly on state["dice_pool"].
	var r := rng if rng != null else _make_rng()
	var pool: Array = state.get("dice_pool", [])
	var player: Dictionary = state.get("player", {})

	var has_die: bool = (die_idx >= 0 and die_idx < pool.size() and not bool(pool[die_idx].get("spent", false)))

	match op:
		"push_boost":
			var cost: int = 3 if (player.get("perks", []) as Array).has("perk_blood_conduit") else 4
			if int(player.get("resolve", 0)) <= cost:
				return {"ok": false, "msg": "need more than %d resolve to push" % cost}
			if not has_die:
				return {"ok": false, "msg": "select an unspent die first"}
			var cur_v: int = int(pool[die_idx]["value"])
			if cur_v >= 6:
				return {"ok": false, "msg": "die is already at 6"}
			player["resolve"] = int(player["resolve"]) - cost
			pool[die_idx]["value"] = mini(6, cur_v + 2)
			pool[die_idx]["kind"] = "ember"
			return {"ok": true, "msg": "pushed resolve (-%d res): die boosted %d -> %d" % [cost, cur_v, int(pool[die_idx]["value"])]}

		"set_six_if_three_plus": # Oathspeaker Silver Vow
			if not has_die:
				return {"ok": false, "msg": "select an unspent die (3+)"}
			var v: int = int(pool[die_idx]["value"])
			if v < 3:
				return {"ok": false, "msg": "silver vow requires a 3+ die"}
			pool[die_idx]["value"] = 6
			pool[die_idx]["kind"] = "radiant"
			return {"ok": true, "msg": "silver vow: elevated %d into a radiant 6" % v}

		"clone_die_minus_one": # Arcanist Leyline Surge
			if not has_die:
				return {"ok": false, "msg": "select an unspent die to clone"}
			var cv: int = maxi(2, int(pool[die_idx]["value"]) - 1)
			pool.append({"id": _next_die_id(pool), "value": cv, "kind": "ember", "spent": false})
			return {"ok": true, "msg": "leyline surge: cloned a fresh %d ember die" % cv}

		"invert_and_ward": # Shadowblade Smoke Step
			if not has_die:
				return {"ok": false, "msg": "select an unspent die to flip"}
			var old_v: int = int(pool[die_idx]["value"])
			pool[die_idx]["value"] = 7 - old_v
			state["temp_ward"] = true
			return {"ok": true, "msg": "smoke step: flipped %d -> %d & gained ward" % [old_v, 7 - old_v]}

		"transmute_to_vial": # Alchemist Field Brew
			if not has_die or int(pool[die_idx]["value"]) > 2:
				return {"ok": false, "msg": "select a 1 or 2 die to transmute"}
			pool[die_idx]["spent"] = true
			(state["inventory"] as Array).append("item_health_vial")
			var sts: Array = player.get("statuses", [])
			sts.erase("status_hollowed")
			return {"ok": true, "msg": "field brew: transmuted low die into a vitality vial & cured hollowed"}

		"boost_and_armor": # Vanguard Iron Bulwark
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			var ov: int = int(pool[die_idx]["value"])
			pool[die_idx]["value"] = mini(6, ov + 2)
			state["temp_armor"] = int(state.get("temp_armor", 0)) + 6
			return {"ok": true, "msg": "iron bulwark: die %d -> %d & +6 armor" % [ov, int(pool[die_idx]["value"])]}

		"reroll_lows_and_soothe": # Crow-Touched Raven's Omen
			var rerolled: int = 0
			for d in pool:
				if not bool(d["spent"]) and int(d["value"]) <= 2:
					d["value"] = r.randi_range(2, 6)
					d["kind"] = "umbral"
					rerolled += 1
			player["resolve"] = mini(int(player["resolve_max"]), int(player["resolve"]) + 3)
			ClockSystem.tick_morgana(state, -1)
			return {"ok": true, "msg": "raven's omen: rerolled %d low dice, +3 resolve, morgana clock -1" % rerolled}

		"boost_one": # Morgana
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			var mv: int = int(pool[die_idx]["value"])
			pool[die_idx]["value"] = mini(6, mv + 1)
			return {"ok": true, "msg": "raven keepsake: nudged die %d -> %d" % [mv, int(pool[die_idx]["value"])]}

		"shock_plus_two": # Doctor Voss
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			if int(player.get("hp", 0)) <= 2:
				return {"ok": false, "msg": "too low on hp for voltaic shock"}
			player["hp"] = int(player["hp"]) - 2
			var vv: int = int(pool[die_idx]["value"])
			pool[die_idx]["value"] = mini(6, vv + 2)
			pool[die_idx]["kind"] = "ember"
			return {"ok": true, "msg": "voltaic nudge (-2 hp): die %d -> %d" % [vv, int(pool[die_idx]["value"])]}

		"invert_die": # Doctor Fletch
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			var fv: int = int(pool[die_idx]["value"])
			pool[die_idx]["value"] = 7 - fv
			return {"ok": true, "msg": "clockwork invert: flipped %d -> %d" % [fv, 7 - fv]}

		"split_high_die": # Kora
			if not has_die or int(pool[die_idx]["value"]) < 5:
				return {"ok": false, "msg": "select a 5 or 6 die to split"}
			var kv: int = int(pool[die_idx]["value"])
			var a: int = 3
			var b: int = kv - 3
			pool[die_idx]["value"] = a
			pool.append({"id": _next_die_id(pool), "value": b, "kind": "ember", "spent": false})
			return {"ok": true, "msg": "sleight split: split %d into %d + %d" % [kv, a, b]}

		"reroll_selected_high": # Vex
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			var r1: int = r.randi_range(1, 6)
			var r2: int = r.randi_range(1, 6)
			pool[die_idx]["value"] = maxi(r1, r2)
			return {"ok": true, "msg": "owl's foresight: rerolled with advantage -> %d" % int(pool[die_idx]["value"])}

		"copy_highest": # Jinn
			if int(player.get("resolve", 0)) <= 3:
				return {"ok": false, "msg": "need >3 resolve for crow mirror"}
			var best: int = 0
			for d in pool:
				if not bool(d["spent"]):
					best = maxi(best, int(d["value"]))
			if best <= 0:
				return {"ok": false, "msg": "no unspent dice left"}
			player["resolve"] = int(player["resolve"]) - 3
			pool.append({"id": _next_die_id(pool), "value": best, "kind": "umbral", "spent": false})
			return {"ok": true, "msg": "crow mirror (-3 res): duplicated a %d umbral die" % best}

		"consume_low_for_ward": # Fiddlestik
			if not has_die or int(pool[die_idx]["value"]) > 2:
				return {"ok": false, "msg": "select a 1 or 2 die for straw ward"}
			pool[die_idx]["spent"] = true
			state["temp_ward"] = true
			return {"ok": true, "msg": "straw ward: low die woven into full damage negation"}

		"burn_for_boss_dmg": # Empress Python
			if not has_die:
				return {"ok": false, "msg": "select an unspent die to burn"}
			pool[die_idx]["spent"] = true
			var boss: Variant = state.get("active_boss", null)
			if boss != null and typeof(boss) == TYPE_DICTIONARY and not (boss as Dictionary).is_empty():
				boss["break_progress"] = mini(int(boss.get("break_max", 8)), int(boss.get("break_progress", 0)) + 2)
				return {"ok": true, "msg": "emerald burn: dealt +2 direct boss break damage"}
			# Outside boss: advance first active story clock via ClockSystem so rewards/flags fire cleanly!
			var sclks: Array = state.get("story_clocks", [])
			for sc in sclks:
				if int(sc.get("progress", 0)) < int(sc.get("segments", 4)):
					var adv: Dictionary = ClockSystem.advance_story_clock(state, str(sc["id"]), 2)
					var done_sfx: String = " (completed!)" if bool(adv.get("completed_now", false)) else ""
					return {"ok": true, "msg": "emerald burn: surged +2 on %s%s" % [str(sc.get("title", "clock")), done_sfx]}
			return {"ok": true, "msg": "emerald burn: scorched the mist"}

		"lock_to_five": # Master Tori
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			pool[die_idx]["value"] = 5
			pool[die_idx]["kind"] = "radiant"
			return {"ok": true, "msg": "sigil lock: stabilized die to an exact 5"}

		"convert_to_resolve": # Lumi
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			pool[die_idx]["spent"] = true
			player["resolve"] = mini(int(player["resolve_max"]), int(player["resolve"]) + 5)
			(player.get("statuses", []) as Array).erase("status_hollowed")
			return {"ok": true, "msg": "fey radiance: +5 resolve & purged hollowed"}

		"boost_low_dice": # Baski
			var cnt: int = 0
			for d in pool:
				if not bool(d["spent"]) and int(d["value"]) <= 3:
					d["value"] = int(d["value"]) + 1
					cnt += 1
			return {"ok": true, "msg": "shadow edge: boosted %d low dice by +1" % cnt}

		"cursed_six": # Rouge
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			if int(player.get("resolve", 0)) <= 2:
				return {"ok": false, "msg": "need >2 resolve for hex bargain"}
			player["resolve"] = int(player["resolve"]) - 2
			pool[die_idx]["value"] = 6
			pool[die_idx]["kind"] = "cursed"
			return {"ok": true, "msg": "hex bargain (-2 res): forged a cursed 6"}

		"convert_to_armor": # Stephan
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			pool[die_idx]["spent"] = true
			state["temp_armor"] = int(state.get("temp_armor", 0)) + 7
			player["hp"] = mini(int(player["hp_max"]), int(player["hp"]) + 3)
			return {"ok": true, "msg": "vanguard shield: +7 armor & +3 hp"}

		"spawn_scout_die": # Sova
			pool.append({"id": _next_die_id(pool), "value": 4, "kind": "ember", "spent": false})
			return {"ok": true, "msg": "night track: scouted an extra 4 ember die"}

		"soothe_morgana": # Celeste
			if not has_die or int(pool[die_idx]["value"]) < 3:
				return {"ok": false, "msg": "select a 3+ die for amethyst grace"}
			pool[die_idx]["spent"] = true
			ClockSystem.tick_morgana(state, -1)
			player["hp"] = mini(int(player["hp_max"]), int(player["hp"]) + 4)
			return {"ok": true, "msg": "amethyst grace: morgana clock -1 & +4 hp"}

		"forge_six_from_two": # Brynn
			var unspent_idxs: Array = []
			for i in range(pool.size()):
				if not bool(pool[i]["spent"]):
					unspent_idxs.append(i)
			if unspent_idxs.size() < 2:
				return {"ok": false, "msg": "need at least 2 unspent dice"}
			unspent_idxs.sort_custom(func(a: int, b: int) -> bool: return int(pool[a]["value"]) < int(pool[b]["value"]))
			var i1: int = unspent_idxs[0]
			var i2: int = unspent_idxs[1]
			pool[i1]["spent"] = true
			pool[i2]["value"] = 6
			pool[i2]["kind"] = "ember"
			return {"ok": true, "msg": "iron smash: forged 2 low dice into a guaranteed 6"}

		"convert_to_gold": # Brigette
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			pool[die_idx]["spent"] = true
			player["gold"] = int(player.get("gold", 0)) + 25
			state["temp_armor"] = int(state.get("temp_armor", 0)) + 2
			return {"ok": true, "msg": "quartermaster's cut: +25 gold & +2 armor"}

		"boost_two_for_hp": # Cassian
			if not has_die:
				return {"ok": false, "msg": "select an unspent die"}
			pool[die_idx]["value"] = mini(6, int(pool[die_idx]["value"]) + 1)
			state["temp_riposte_ready"] = true
			return {"ok": true, "msg": "twin-ash riposte: +1 die & +1 bonus boss break next slot"}

		_:
			return {"ok": false, "msg": "unknown manipulation op: " + op}


static func _complication_dmg(state: Dictionary, base_dmg: int) -> int:
	var dmg: int = base_dmg
	if str(state.get("current_twist_id", "")) == "blood_moon":
		dmg += 2
	var perks: Array = (state.get("player", {}) as Dictionary).get("perks", [])
	if perks.has("perk_crows_mercy"):
		dmg = maxi(1, dmg - 2)
	return dmg


static func next_die_id(pool: Array) -> int:
	return _next_die_id(pool)


static func _next_die_id(pool: Array) -> int:
	var mx: int = 0
	for d in pool:
		mx = maxi(mx, int(d.get("id", 0)))
	return mx + 1


static func _fmt_outcome(tier: String, ticks: int, gold: int, hp: int, res: int, armor: int, bbreak: int, btruth: int) -> String:
	var parts: PackedStringArray = [tier]
	if ticks > 0:
		parts.append("+%d clock" % ticks)
	if bbreak > 0:
		parts.append("+%d break" % bbreak)
	if btruth > 0:
		parts.append("+%d truth" % btruth)
	if gold != 0:
		parts.append("%+dg" % gold)
	if hp != 0:
		parts.append("%+d hp" % hp)
	if res != 0:
		parts.append("%+d res" % res)
	if armor > 0:
		parts.append("+%d arm" % armor)
	return " | ".join(parts)


static func _make_rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r
