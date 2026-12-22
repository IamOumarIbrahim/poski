class_name MetaStore
extends RefCounted

## Atomic JSON persistence for POSKI's Roguelite Runs (CRUD) + Persistent Meta Profile:
## - Active/archived runs saved in `<base_dir>/runs/<run_id>.json`
## - Meta profile saved in `<base_dir>/profile.json` (Ascension 0-20 unlock, seen cutscenes,
##   total runs/wins, best score, best endless act, fullscreen & audio settings).

var base_dir: String
var runs_dir: String
var profile_path: String


func _init(custom_base_dir: String = "user://poski_roguelite") -> void:
	base_dir = custom_base_dir
	runs_dir = base_dir + "/runs"
	profile_path = base_dir + "/profile.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(runs_dir))


func _run_path(run_id: String) -> String:
	return "%s/%s.json" % [runs_dir, run_id]


func _write_json_atomic(res_path: String, data: Dictionary) -> bool:
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	var tmp_p: String = abs_p + ".tmp"
	var f := FileAccess.open(tmp_p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp_p, abs_p)
	return true


func _read_json(res_path: String) -> Dictionary:
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_p):
		return {}
	var f := FileAccess.open(abs_p, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func load_profile() -> Dictionary:
	var p: Dictionary = _read_json(profile_path)
	var out: Dictionary = {
		"max_ascension_unlocked": clampi(int(p.get("max_ascension_unlocked", 0)), 0, 20),
		"seen_cutscenes": p.get("seen_cutscenes", {}) if typeof(p.get("seen_cutscenes")) == TYPE_DICTIONARY else {},
		"total_runs": int(p.get("total_runs", 0)),
		"total_wins": int(p.get("total_wins", 0)),
		"best_score": int(p.get("best_score", 0)),
		"best_endless_act": int(p.get("best_endless_act", 0)),
		"fullscreen": bool(p.get("fullscreen", false)),
		"audio": p.get("audio", {}) if typeof(p.get("audio")) == TYPE_DICTIONARY else {},
	}
	return out


func save_profile(profile: Dictionary) -> bool:
	return _write_json_atomic(profile_path, profile)


func record_run_outcome(run_state: Dictionary, is_victory: bool, is_endless_update: bool = false) -> Dictionary:
	var prof: Dictionary = load_profile()
	if not is_endless_update:
		prof["total_runs"] = int(prof["total_runs"]) + 1
	var score: int = int(run_state.get("score", 0))
	if score > int(prof["best_score"]):
		prof["best_score"] = score
	var act: int = int(run_state.get("act", 1))
	if act >= 4 and act > int(prof["best_endless_act"]):
		prof["best_endless_act"] = act
	if is_victory and not is_endless_update:
		prof["total_wins"] = int(prof["total_wins"]) + 1
		var asc: int = int(run_state.get("ascension", 0))
		if asc >= int(prof["max_ascension_unlocked"]) and asc < 20:
			prof["max_ascension_unlocked"] = asc + 1
	save_profile(prof)
	return prof


func mark_cutscene_seen(cutscene_id: String) -> Dictionary:
	var prof: Dictionary = load_profile()
	prof["seen_cutscenes"][cutscene_id] = true
	save_profile(prof)
	return prof


func set_fullscreen(enabled: bool) -> Dictionary:
	var prof: Dictionary = load_profile()
	prof["fullscreen"] = enabled
	save_profile(prof)
	return prof


func set_audio_settings(audio_cfg: Dictionary) -> Dictionary:
	var prof: Dictionary = load_profile()
	prof["audio"] = audio_cfg.duplicate(true)
	save_profile(prof)
	return prof


func save_run(run_state: Dictionary) -> bool:
	var rid: String = str(run_state.get("run_id", ""))
	if rid.is_empty():
		return false
	run_state["updated_at"] = Time.get_unix_time_from_system()
	var payload: Dictionary = run_state.duplicate(false)
	if payload.has("rng_state"):
		payload["rng_state"] = str(int(payload["rng_state"]))
	if payload.has("combat") and payload["combat"] is Dictionary:
		var c_copy: Dictionary = (payload["combat"] as Dictionary).duplicate(false)
		if c_copy.has("rng_state"):
			c_copy["rng_state"] = str(int(c_copy["rng_state"]))
		payload["combat"] = c_copy
	return _write_json_atomic(_run_path(rid), payload)


func load_run(run_id: String) -> Dictionary:
	var st: Dictionary = _read_json(_run_path(run_id))
	if st.has("rng_state"):
		st["rng_state"] = str(st["rng_state"]).to_int() if st["rng_state"] is String else int(st["rng_state"])
	if st.has("combat") and st["combat"] is Dictionary:
		var c: Dictionary = st["combat"]
		if c.has("rng_state"):
			c["rng_state"] = str(c["rng_state"]).to_int() if c["rng_state"] is String else int(c["rng_state"])
	return st


func delete_run(run_id: String) -> bool:
	var abs_p: String = ProjectSettings.globalize_path(_run_path(run_id))
	if FileAccess.file_exists(abs_p):
		return DirAccess.remove_absolute(abs_p) == OK
	return false


func duplicate_run(run_id: String) -> Dictionary:
	var st: Dictionary = load_run(run_id)
	if st.is_empty():
		return {}
	var clone: Dictionary = st.duplicate(true)
	clone["run_id"] = "run_%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 99999]
	save_run(clone)
	return clone


func list_runs() -> Array:
	var out: Array = []
	var d := DirAccess.open(ProjectSettings.globalize_path(runs_dir))
	if d == null:
		return out
	d.list_dir_begin()
	var fn: String = d.get_next()
	while not fn.is_empty():
		if not d.current_is_dir() and fn.ends_with(".json"):
			var st: Dictionary = _read_json(runs_dir + "/" + fn)
			if not st.is_empty():
				var names: Array[String] = []
				var ids: Array[String] = []
				for h in st.get("squad", []):
					names.append(str(h.get("name", "")))
					ids.append(str(h.get("id", "")))
				out.append({
					"run_id": str(st.get("run_id", "")),
					"act": int(st.get("act", 1)),
					"col": int(st.get("current_col", 0)),
					"ascension": int(st.get("ascension", 0)),
					"gold": int(st.get("gold", 0)),
					"score": int(st.get("score", 0)),
					"status": str(st.get("status", "map")),
					"squad_names": names,
					"squad_ids": ids,
					"updated_at": float(st.get("updated_at", 0.0)),
				})
		fn = d.get_next()
	d.list_dir_end()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["updated_at"]) > float(b["updated_at"]))
	return out
