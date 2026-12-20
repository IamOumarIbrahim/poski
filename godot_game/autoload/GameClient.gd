extends Node

## Async HTTP client connecting Godot 4.8 natively to Poski's local 3-Layer Infinite Story
## Engine & SQLite Save Store (http://127.0.0.1:8765/api/...).

signal catalog_loaded(catalog: Dictionary)
signal saves_loaded(saves: Array)
signal state_updated(state: Dictionary)
signal stats_rolled(scores: Array)
signal request_failed(message: String)

const API_BASE := "http://127.0.0.1:8765/api"

var catalog: Dictionary = {}
var current_state: Dictionary = {}
var _pending_tag := ""
var _http: HTTPRequest


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_completed)


func _send(tag: String, path: String, method: int = HTTPClient.METHOD_GET, payload: Dictionary = {}) -> void:
	_http.cancel_request()
	_pending_tag = tag
	var headers := PackedStringArray(["Content-Type: application/json"])
	var body := JSON.stringify(payload) if method != HTTPClient.METHOD_GET else ""
	var err := _http.request(API_BASE + path, headers, method, body)
	if err != OK:
		request_failed.emit("Cannot reach Poski backend at " + API_BASE)


func fetch_catalog() -> void:
	_send("catalog", "/catalog")


func fetch_saves() -> void:
	_send("saves", "/saves")


func roll_stats() -> void:
	_send("roll_stats", "/roll-stats")


func create_save(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary) -> void:
	_send("state", "/saves", HTTPClient.METHOD_POST, {
		"name": player_name,
		"dragon_name": dragon_name,
		"class_id": class_id,
		"mode": mode,
		"abilities": abilities,
	})


func load_save(save_id: String) -> void:
	_send("state", "/saves/" + save_id)


func delete_save(save_id: String) -> void:
	_send("deleted", "/saves/" + save_id, HTTPClient.METHOD_DELETE)


func make_choice(save_id: String, choice_id: String, custom_input: String = "") -> void:
	var body := {"choice_id": choice_id}
	if not custom_input.is_empty():
		body["custom_input"] = custom_input
	_send("state", "/saves/" + save_id + "/choose", HTTPClient.METHOD_POST, body)


func travel(save_id: String, district_id: String, mode: String = "") -> void:
	var body := {"district_id": district_id}
	if not mode.is_empty():
		body["mode"] = mode
	_send("state", "/saves/" + save_id + "/travel", HTTPClient.METHOD_POST, body)


func use_item(save_id: String, item_id: String) -> void:
	_send("state", "/saves/" + save_id + "/use-item", HTTPClient.METHOD_POST, {"item_id": item_id})


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code >= 400:
		request_failed.emit("Backend error (%d)" % code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		request_failed.emit("Invalid JSON from backend")
		return
	match _pending_tag:
		"catalog":
			catalog = parsed
			catalog_loaded.emit(catalog)
		"saves":
			saves_loaded.emit(parsed.get("saves", []))
		"roll_stats":
			stats_rolled.emit(parsed.get("scores", [15, 14, 13, 12, 10, 8]))
		"state":
			current_state = parsed
			state_updated.emit(current_state)
		"deleted":
			fetch_saves()
