class_name ClockSystem
extends RefCounted

## Manages Poski's Story Clocks, Threat/Crisis Clocks, Companion Bond Clocks,
## Morgana's Forgetting (0/6 with irreversible mechanical & story consequences),
## and the 16-Night Blood Eclipse progression.

static func tick_morgana(state: Dictionary, delta: int) -> String:
	var clocks: Dictionary = state.get("clocks", {})
	var flags: Dictionary = state.get("flags", {})
	# Once Morgana is lost at 6/6, the loss is permanent and cannot be wound back!
	if bool(flags.get("morgana_lost", false)):
		clocks["morgana_forgetting"] = 6
		state["clocks"] = clocks
		return ""
	var cur: int = int(clocks.get("morgana_forgetting", 0))
	var nxt: int = clampi(cur + delta, 0, 6)
	clocks["morgana_forgetting"] = nxt
	state["clocks"] = clocks

	if nxt >= 6 and not bool(flags.get("morgana_lost", false)):
		flags["morgana_lost"] = true
		state["flags"] = flags
		var party: Array = state.get("party", [])
		party.erase("feathered_armor")
		var active_party: Array = state.get("active_party", [])
		active_party.erase("feathered_armor")
		state["preserved_die"] = null
		return "Morgana's Forgetting reached 6/6. Her silver eyes go blank and she vanishes into the mist—you permanently lose Raven Keepsake."
	return ""


static func advance_story_clock(state: Dictionary, clock_id: String, ticks: int) -> Dictionary:
	## Advances a Story Clock by `ticks`. Returns {found, completed_now, clock}.
	var sclks: Array = state.get("story_clocks", [])
	for sc in sclks:
		if str(sc.get("id", "")) == clock_id:
			var before: int = int(sc.get("progress", 0))
			var segs: int = maxi(1, int(sc.get("segments", 4)))
			var after: int = clampi(before + ticks, 0, segs)
			sc["progress"] = after
			var just_done: bool = (before < segs and after >= segs)
			if just_done:
				sc["status"] = "done"
				var reward_flag: String = str(sc.get("reward_flag", ""))
				if not reward_flag.is_empty():
					state["flags"][reward_flag] = true
				var reward_item: String = str(sc.get("reward_item", ""))
				if not reward_item.is_empty() and PoskiCatalog.ITEMS.has(reward_item):
					var inv: Array = state.get("inventory", [])
					if PoskiCatalog.ITEMS[reward_item]["category"] == "consumable" or not inv.has(reward_item):
						inv.append(reward_item)
			return {"found": true, "completed_now": just_done, "clock": sc}
	return {"found": false, "completed_now": false, "clock": {}}


static func reduce_threat_clock(state: Dictionary, threat_id: String, ticks: int) -> Dictionary:
	## Reduces (or defuses) an active Threat Clock and marks it tended tonight so it won't escalate at Midnight.
	var threats: Array = state.get("threat_clocks", [])
	for th in threats:
		if str(th.get("id", "")) == threat_id:
			th["tended_tonight"] = true
			var before: int = int(th.get("progress", 0))
			var after: int = maxi(0, before - ticks)
			th["progress"] = after
			var defused: bool = (after == 0 and ticks > 0)
			if defused:
				th["defused"] = true
			return {"found": true, "defused": defused, "threat": th}
	return {"found": false, "defused": false, "threat": {}}


static func advance_bond_clock(state: Dictionary, char_id: String, delta: int = 1) -> Dictionary:
	var bonds: Dictionary = state.get("bond_clocks", {})
	var before: int = int(bonds.get(char_id, 0))
	var after: int = clampi(before + delta, 0, 3)
	bonds[char_id] = after
	state["bond_clocks"] = bonds
	var aff: Dictionary = state.get("affinity", {})
	aff[char_id] = int(aff.get(char_id, 0)) + delta
	state["affinity"] = aff
	return {"before": before, "after": after, "maxed_now": (before < 3 and after >= 3)}


static func process_midnight_ticks(state: Dictionary, is_rest_night: bool = false) -> Array:
	## Runs at Midnight (including on Hearth Tavern Rest—closing the old rest-skip exploit!).
	## Returns an Array of chronicle event log strings.
	var events: Array = []
	var player: Dictionary = state.get("player", {})
	var twist_id: String = str(state.get("current_twist_id", ""))
	var dist_id: String = str(state.get("current_district", "hearth_tavern"))
	var ironman: bool = (str(state.get("mode", "chronicle")) == "ironman")

	# Lake of Sorrows District Rule: unspent 1s at Midnight tick Morgana's Forgetting +1
	if not is_rest_night and dist_id == "lake_of_sorrows":
		var unspent_ones: int = 0
		for d in state.get("dice_pool", []):
			if not bool(d.get("spent", false)) and int(d.get("value", 0)) == 1:
				unspent_ones += 1
		if unspent_ones > 0:
			var m_msg: String = tick_morgana(state, 1)
			events.append("Hollowing Undertow: unspent 1s in the Lake drew the mist closer (Morgana +1).")
			if not m_msg.is_empty():
				events.append(m_msg)

	# Threat Clocks advance if untended (and ALWAYS advance by +1 during Rest!)
	var threats: Array = state.get("threat_clocks", [])
	for th in threats:
		if bool(th.get("defused", false)):
			continue
		var tended: bool = bool(th.get("tended_tonight", false))
		th["tended_tonight"] = false
		if tended and not is_rest_night:
			continue
		var step: int = 2 if (twist_id == "ticking_clock" and not is_rest_night) else 1
		if ironman and is_rest_night:
			step += 1
		var segs: int = maxi(2, int(th.get("segments", 3)))
		var nxt: int = int(th.get("progress", 0)) + step
		if nxt >= segs:
			th["progress"] = 0
			var penalty: String = str(th.get("penalty", "resolve"))
			var title: String = str(th.get("title", "District Crisis"))
			match penalty:
				"morgana":
					var loss_msg := tick_morgana(state, 1)
					events.append("%s erupted at midnight! Morgana's Forgetting +1." % title)
					if not loss_msg.is_empty():
						events.append(loss_msg)
				"hp":
					var dmg_hp: int = 5 if not ironman else 7
					player["hp"] = maxi(0, int(player["hp"]) - dmg_hp)
					events.append("%s struck in the dark! (-%d HP)" % [title, dmg_hp])
				"lockdown":
					state["flags"]["shop_surcharge"] = true
					player["resolve"] = maxi(0, int(player["resolve"]) - 4)
					events.append("%s locked down the streets! (-4 Resolve, Quartermaster prices spiked)" % title)
				_:
					var dmg_r: int = 5 if not ironman else 7
					player["resolve"] = maxi(0, int(player["resolve"]) - dmg_r)
					events.append("%s drained the lantern's warmth! (-%d Resolve)" % [title, dmg_r])
		else:
			th["progress"] = nxt

	# Update Blood Eclipse clock cleanly
	var day_num: int = int(state.get("day", 1))
	state["clocks"]["blood_eclipse"] = clampi(day_num, 1, 16)
	return events
