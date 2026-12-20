extends Node

## Streams infinite, unique 19-character voiced dialogue lines from the local Python
## Kokoro-82M / Chatterbox sidecar and plays them natively on Godot's Voice audio bus
## with automatic Music bus ducking.

signal voice_started(character_id: String)
signal voice_finished(character_id: String)

const VOICE_ENDPOINT := "http://127.0.0.1:8765/api/voice/synthesize"

var enabled := true
var voice_amplitude: float = 0.0
var _voice_bus_idx: int = -1
var _last_char := ""
var _last_text := ""
var _last_expr := "calm"
var _http: HTTPRequest
var _player: AudioStreamPlayer
var _current_char := ""
var _req_seq := 0
var _active_seq := 0


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_on_voice_received)

	_player = AudioStreamPlayer.new()
	_player.bus = &"Voice"
	add_child(_player)
	_player.finished.connect(_on_playback_finished)
	_voice_bus_idx = AudioServer.get_bus_index(&"Voice")


func _process(delta: float) -> void:
	if _player != null and _player.playing and _voice_bus_idx >= 0:
		var db: float = maxf(
			AudioServer.get_bus_peak_volume_left_db(_voice_bus_idx, 0),
			AudioServer.get_bus_peak_volume_right_db(_voice_bus_idx, 0)
		)
		var target: float = clampf((db + 42.0) / 34.0, 0.0, 1.0)
		var rate: float = 22.0 if target > voice_amplitude else 10.0
		voice_amplitude = lerpf(voice_amplitude, target, clampf(delta * rate, 0.0, 1.0))
	else:
		voice_amplitude = lerpf(voice_amplitude, 0.0, clampf(delta * 12.0, 0.0, 1.0))


func speak(character_id: String, text: String, expression: String = "calm") -> void:
	stop()
	if not enabled or text.strip_edges().is_empty():
		return
	_req_seq += 1
	_active_seq = _req_seq
	_current_char = character_id
	_last_char = character_id
	_last_text = text
	_last_expr = expression

	var body := JSON.stringify({
		"character_id": character_id,
		"text": text,
		"expression": expression,
		"engine": "auto",
	})
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _http.request(VOICE_ENDPOINT, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		AudioManager.duck_music(false)


func replay_last() -> void:
	if not _last_text.is_empty():
		speak(_last_char, _last_text, _last_expr)


func stop() -> void:
	_active_seq += 1
	_http.cancel_request()
	if _player.playing:
		_player.stop()
	AudioManager.duck_music(false)


func _on_voice_received(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _active_seq != _req_seq:
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or body.size() < 64:
		AudioManager.duck_music(false)
		return
	var wav := AudioManager.parse_wav_bytes(body)
	if wav == null:
		AudioManager.duck_music(false)
		return
	AudioManager.duck_music(true)
	_player.stream = wav
	_player.play()
	voice_started.emit(_current_char)


func _on_playback_finished() -> void:
	AudioManager.duck_music(false)
	voice_finished.emit(_current_char)
