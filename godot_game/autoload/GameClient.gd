extends Node

## Pure-Godot In-Process Game Client (Zero HTTP, Zero Python Sidecar!).
## Wraps PoskiEngine directly and emits reactive signals for the entire UI layer.

signal catalog_loaded(catalog: Dictionary)
signal saves_loaded(saves: Array)
signal state_updated(state: Dictionary)
signal stats_rolled(scores: Array)
signal request_failed(message: String)
signal power_feedback(message: String)

var engine: PoskiEngine
var catalog: Dictionary = {}
var current_state: Dictionary = {}


func _ready() -> void:
	engine = PoskiEngine.new()
	catalog = PoskiCatalog.to_dict()


func fetch_catalog() -> void:
	catalog = PoskiCatalog.to_dict()
	catalog_loaded.emit(catalog)


func fetch_saves() -> void:
	var saves: Array = engine.store.list_saves()
	saves_loaded.emit(saves)


func roll_stats() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var scores: Array = []
	for _i in range(6):
		var d: Array = [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)]
		d.sort()
		scores.append(int(d[1]) + int(d[2]) + int(d[3]))
	scores.sort_custom(func(a: int, b: int) -> bool: return a > b)
	stats_rolled.emit(scores)


func create_save(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary) -> void:
	var st: Dictionary = engine.create_new_run(player_name, dragon_name, class_id, mode, abilities)
	current_state = st
	state_updated.emit(current_state)


func load_save(save_id: String) -> void:
	var st: Dictionary = engine.store.load_state(save_id)
	if st.is_empty():
		request_failed.emit("Save not found: " + save_id)
		return
	current_state = st
	state_updated.emit(current_state)


func duplicate_save(save_id: String) -> void:
	var clone: Dictionary = engine.store.duplicate_save(save_id)
	if clone.is_empty():
		request_failed.emit("Could not duplicate save")
		return
	fetch_saves()


func delete_save(save_id: String) -> void:
	engine.store.delete_save(save_id)
	fetch_saves()


func allocate_die(save_id: String, die_idx: int, slot_id: String) -> void:
	_handle_res(engine.allocate_die(save_id, die_idx, slot_id))


func use_class_power(save_id: String, die_idx: int) -> void:
	_handle_res(engine.use_class_power(save_id, die_idx))


func use_companion_power(save_id: String, companion_id: String, die_idx: int) -> void:
	_handle_res(engine.use_companion_power(save_id, companion_id, die_idx))


func push_resolve(save_id: String, die_idx: int) -> void:
	_handle_res(engine.push_resolve(save_id, die_idx))


func end_night(save_id: String, preserve_die_idx: int = -1) -> void:
	_handle_res(engine.end_night(save_id, preserve_die_idx))


func shop_action(save_id: String, action: String, item_id: String = "") -> void:
	_handle_res(engine.shop_action(save_id, action, item_id))


func pick_perk(save_id: String, perk_id: String) -> void:
	_handle_res(engine.pick_perk(save_id, perk_id))


func travel(save_id: String, district_id: String, _mode: String = "") -> void:
	_handle_res(engine.travel_district(save_id, district_id))


func use_item(save_id: String, item_id: String) -> void:
	_handle_res(engine.use_item(save_id, item_id))


func set_active_party(save_id: String, companion_ids: Array) -> void:
	_handle_res(engine.set_active_party(save_id, companion_ids))


func _handle_res(res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		request_failed.emit(str(res.get("error", "Action failed")))
		return
	if res.has("msg"):
		power_feedback.emit(str(res["msg"]))
	current_state = res["state"]
	state_updated.emit(current_state)
