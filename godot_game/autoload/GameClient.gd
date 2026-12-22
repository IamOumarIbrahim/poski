extends Node

## Pure-Godot In-Process Game Client for POSKI Roguelite (Zero HTTP, Zero Python Sidecar).
## Wraps RogueliteEngine directly and emits reactive signals for the entire UI layer.

signal run_updated(state: Dictionary)
signal combat_events(events: Array)
signal saves_loaded(runs: Array)
signal meta_updated(profile: Dictionary)
signal request_failed(message: String)
signal toast_feedback(message: String, tone: String)

var engine: RogueliteEngine
var current_state: Dictionary = {}
var profile: Dictionary = {}


func _ready() -> void:
	engine = RogueliteEngine.new()
	profile = engine.store.load_profile()


func refresh_meta() -> void:
	profile = engine.store.load_profile()
	meta_updated.emit(profile)


func fetch_runs() -> void:
	saves_loaded.emit(engine.store.list_runs())


func create_run(hero_ids: Array, ascension: int = 0) -> void:
	current_state = engine.create_run(hero_ids, ascension)
	run_updated.emit(current_state)


func load_run(run_id: String) -> void:
	var st: Dictionary = engine.store.load_run(run_id)
	if st.is_empty():
		request_failed.emit("run not found")
		return
	current_state = st
	run_updated.emit(current_state)


func duplicate_run(run_id: String) -> void:
	var clone: Dictionary = engine.store.duplicate_run(run_id)
	if clone.is_empty():
		request_failed.emit("could not duplicate run")
		return
	fetch_runs()


func delete_run(run_id: String) -> void:
	engine.store.delete_run(run_id)
	fetch_runs()


func enter_node(run_id: String, node_id: String) -> void:
	_handle(engine.enter_node(run_id, node_id))


func combat_toggle_lock(run_id: String, hero_idx: int) -> void:
	_handle(engine.combat_toggle_lock(run_id, hero_idx))


func combat_reroll(run_id: String) -> void:
	_handle(engine.combat_reroll(run_id))


func combat_allocate(run_id: String, hero_idx: int, target_side: String, target_idx: int) -> void:
	_handle(engine.combat_allocate(run_id, hero_idx, target_side, target_idx))


func combat_undo(run_id: String) -> void:
	_handle(engine.combat_undo(run_id))


func combat_end_turn(run_id: String) -> void:
	_handle(engine.combat_end_turn(run_id))


func combat_use_tincture(run_id: String, slot_idx: int) -> void:
	_handle(engine.combat_use_tincture(run_id, slot_idx))


func buy_tincture(run_id: String, tincture_id: String) -> void:
	_handle(engine.buy_tincture(run_id, tincture_id))


func claim_forge_face(run_id: String, offer_idx: int, hero_idx: int, face_slot_idx: int) -> void:
	_handle(engine.claim_forge_face(run_id, offer_idx, hero_idx, face_slot_idx))


func claim_relic(run_id: String, relic_id: String) -> void:
	_handle(engine.claim_relic(run_id, relic_id))


func claim_bonus_gold_or_skip(run_id: String) -> void:
	_handle(engine.claim_bonus_gold_or_skip(run_id))


func reroll_draft_offers(run_id: String) -> void:
	_handle(engine.reroll_draft_offers(run_id))


func tavern_action(run_id: String, action: String, hero_idx: int = 0, recruit_idx: int = 0) -> void:
	_handle(engine.tavern_action(run_id, action, hero_idx, recruit_idx))


func resolve_curio(run_id: String, choice_id: String) -> void:
	_handle(engine.resolve_curio(run_id, choice_id))


func advance_after_boss(run_id: String, continue_endless: bool = false) -> void:
	_handle(engine.advance_after_boss(run_id, continue_endless))


func mark_cutscene_seen(cutscene_id: String) -> void:
	profile = engine.store.mark_cutscene_seen(cutscene_id)
	meta_updated.emit(profile)


func set_fullscreen(enabled: bool) -> void:
	profile = engine.store.set_fullscreen(enabled)
	meta_updated.emit(profile)


func set_audio_settings(audio_cfg: Dictionary) -> void:
	profile = engine.store.set_audio_settings(audio_cfg)
	meta_updated.emit(profile)


func _handle(res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		request_failed.emit(str(res.get("error", "action failed")).to_lower())
		return
	if res.has("sfx") and not str(res["sfx"]).is_empty():
		AudioManager.play_sfx(str(res["sfx"]), 0.04)
	if res.has("msg"):
		toast_feedback.emit(str(res["msg"]).to_lower(), str(res.get("tone", "positive")))
	current_state = res["state"]
	profile = engine.store.load_profile()
	meta_updated.emit(profile)
	if res.has("events") and not (res["events"] as Array).is_empty():
		combat_events.emit(res["events"])
	run_updated.emit(current_state)
