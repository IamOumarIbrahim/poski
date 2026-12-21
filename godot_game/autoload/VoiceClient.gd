extends Node

## Pure-Godot Musical Motif & Living-Portrait Amplitude Driver (Zero TTS / Zero Sidecar).
## Plays each character's unique musical entrance stinger on speaker change and softly drives
## `voice_amplitude` during text reveal so the 5-layer Living Portrait shader & 5-bar gold
## equalizer stay expressive with zero external servers.

signal voice_started(character_id: String)
signal voice_finished(character_id: String)

var enabled := true
var voice_amplitude: float = 0.0
var _last_char := ""
var _last_expr := "calm"
var _pulse_timer: float = 0.0


func _process(delta: float) -> void:
	if _pulse_timer > 0.0:
		_pulse_timer = maxf(0.0, _pulse_timer - delta)
		var target: float = clampf(0.35 + 0.45 * absf(sin(float(Time.get_ticks_msec()) * 0.015)), 0.0, 1.0)
		voice_amplitude = lerpf(voice_amplitude, target, clampf(delta * 18.0, 0.0, 1.0))
	else:
		voice_amplitude = lerpf(voice_amplitude, 0.0, clampf(delta * 10.0, 0.0, 1.0))


func speak(character_id: String, _text: String, expression: String = "calm") -> void:
	_last_char = character_id
	_last_expr = expression
	if not enabled:
		return
	AudioManager.play_character_motif(character_id)
	_pulse_timer = 1.4
	voice_started.emit(character_id)


func pulse_reveal_tick(character_id: String, expression: String, shown_idx: int) -> void:
	## Called gently during Rune Decode text reveal for subtle gothic quill cadence + portrait life.
	if not enabled:
		return
	_pulse_timer = 0.16
	if shown_idx % 3 == 1:
		AudioManager.play_quill_tick(character_id, expression)


func replay_last() -> void:
	if not _last_char.is_empty():
		speak(_last_char, "", _last_expr)


func stop() -> void:
	_pulse_timer = 0.0
	voice_amplitude = 0.0
	if not _last_char.is_empty():
		voice_finished.emit(_last_char)
