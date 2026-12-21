class_name SaveStore
extends RefCounted

## Pure-Godot Local JSON Save Store (`user://saves/*.json`) with full CRUD:
## Create / List / Load / Duplicate / Delete + corrupt-file safety.

const SCHEMA_VERSION := 2
var _base_dir: String = "user://saves"


func _init(base_dir: String = "user://saves") -> void:
	_base_dir = base_dir
	_ensure_dir()


func _ensure_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(_base_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _path_for(save_id: String) -> String:
	var safe_id: String = save_id.strip_edges().replace("/", "_").replace("\\", "_").replace("..", "_")
	return _base_dir.path_join("%s.json" % safe_id)


func save_state(state: Dictionary) -> bool:
	_ensure_dir()
	var sid: String = str(state.get("save_id", "")).strip_edges()
	if sid.is_empty():
		return false
	state["schema_version"] = SCHEMA_VERSION
	state["updated_at"] = Time.get_unix_time_from_system()
	var path: String = _path_for(sid)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state, "\t"))
	f.close()
	return true


func load_state(save_id: String) -> Dictionary:
	var path: String = _path_for(save_id)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var raw: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary


func list_saves() -> Array:
	_ensure_dir()
	var out: Array = []
	var abs_dir: String = ProjectSettings.globalize_path(_base_dir)
	var da := DirAccess.open(abs_dir)
	if da == null:
		return out
	da.list_dir_begin()
	var fname: String = da.get_next()
	while not fname.is_empty():
		if not da.current_is_dir() and fname.ends_with(".json"):
			var sid: String = fname.trim_suffix(".json")
			var st: Dictionary = load_state(sid)
			if not st.is_empty():
				var pl: Dictionary = st.get("player", {})
				out.append({
					"save_id": str(st.get("save_id", sid)),
					"player_name": str(pl.get("name", "Kaelia")),
					"dragon_name": str(pl.get("dragon_name", "Cinder")),
					"class_id": str(pl.get("class_id", "oathspeaker")),
					"level": int(pl.get("level", 1)),
					"day": int(st.get("day", 1)),
					"act": int(st.get("current_act", 1)),
					"district": str(st.get("current_district", "hearth_tavern")),
					"mode": str(st.get("mode", "chronicle")),
					"status": str(st.get("status", "active")),
					"updated_at": float(st.get("updated_at", 0.0)),
				})
		fname = da.get_next()
	da.list_dir_end()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("updated_at", 0.0)) > float(b.get("updated_at", 0.0))
	)
	return out


func duplicate_save(save_id: String) -> Dictionary:
	var orig: Dictionary = load_state(save_id)
	if orig.is_empty():
		return {}
	var clone: Dictionary = orig.duplicate(true)
	var new_id: String = "save_%d_%d" % [Time.get_ticks_msec(), randi() % 99999]
	clone["save_id"] = new_id
	var pl: Dictionary = clone.get("player", {})
	var base_name: String = str(pl.get("name", "Kaelia"))
	if not base_name.ends_with(" (copy)"):
		pl["name"] = base_name + " (copy)"
	clone["player"] = pl
	save_state(clone)
	return clone


func delete_save(save_id: String) -> bool:
	var path: String = _path_for(save_id)
	if not FileAccess.file_exists(path):
		return false
	var abs_p: String = ProjectSettings.globalize_path(path)
	return DirAccess.remove_absolute(abs_p) == OK
