class_name CutscenePlayerOverlay
extends Control

## 28-Frame Illustrated Voiced Prologue Cutscene Player:
## Smoothly crossfades all 28 upscaled 1920x1080 frames with gentle Ken Burns motion,
## plays prologue_narration.wav on Godot's Voice bus, and displays lowercase Alagard subtitles.

signal cutscene_finished()

const FRAME_COUNT := 28
const FRAME_DIR := "res://assets/cutscenes/prologue_frames/frame_%02d.png"
const NARRATION_PATH := "res://assets/cutscenes/prologue_narration.wav"
const TOTAL_DURATION := 36.7

const SUBTITLES := [
	{"start": 0.0,   "text": "there is a lake beneath the spires that does not reflect the sky. it drinks what you love, one quiet night at a time, until even your own name feels borrowed."},
	{"start": 9.7,   "text": "above the mist, crowns fracture and old towers burn from within. every oath in this valley has a price, and the darkness always collects."},
	{"start": 18.36, "text": "some fight the forgetting with lightning. some surrender to the crows. and some stand by the black water, watching the last face they remember slip away."},
	{"start": 27.47, "text": "yet tonight, a single ember refuses to go cold. cross the stone bridge, wanderer. push open the tavern door. whatever waits inside still remembers your warmth."},
]

var _font: Font
var _tex_loader: Callable
var _img_a: TextureRect
var _img_b: TextureRect
var _sub_lbl: Label
var _voice_player: AudioStreamPlayer
var _playing: bool = false
var _elapsed: float = 0.0
var _cur_frame: int = 0
var _use_a: bool = true
var _fade_tw: Tween


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	if not _tex_loader.is_valid():
		return null
	return _tex_loader.call(path)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_img_a = TextureRect.new()
	_img_a.set_anchors_preset(Control.PRESET_FULL_RECT)
	_img_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_img_a.pivot_offset = Vector2(960, 540)
	add_child(_img_a)

	_img_b = TextureRect.new()
	_img_b.set_anchors_preset(Control.PRESET_FULL_RECT)
	_img_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_img_b.pivot_offset = Vector2(960, 540)
	_img_b.modulate.a = 0.0
	add_child(_img_b)

	# Subtitle band at bottom
	var sub_bg := ColorRect.new()
	sub_bg.color = Color(0.03, 0.03, 0.05, 0.78)
	sub_bg.position = Vector2(0, 932)
	sub_bg.size = Vector2(1920, 148)
	add_child(sub_bg)

	_sub_lbl = Label.new()
	_sub_lbl.position = Vector2(180, 948)
	_sub_lbl.size = Vector2(1560, 110)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_override("font", _font)
	_sub_lbl.add_theme_font_size_override("font_size", 28)
	_sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
	add_child(_sub_lbl)

	var btn_skip := Button.new()
	btn_skip.text = "skip"
	btn_skip.position = Vector2(1760, 24)
	btn_skip.size = Vector2(130, 48)
	btn_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_skip.add_theme_font_override("font", _font)
	btn_skip.add_theme_font_size_override("font_size", 24)
	btn_skip.pressed.connect(stop_and_finish)
	add_child(btn_skip)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = &"Voice"
	add_child(_voice_player)


func play_prologue() -> void:
	if _fade_tw != null:
		_fade_tw.kill()
		_fade_tw = null
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	visible = true
	_playing = true
	_elapsed = 0.0
	_cur_frame = 0
	_use_a = true
	_img_a.texture = null
	_img_b.texture = null
	_img_a.scale = Vector2.ONE
	_img_b.scale = Vector2.ONE
	_img_a.modulate.a = 1.0
	_img_b.modulate.a = 0.0
	_sub_lbl.text = str(SUBTITLES[0]["text"]) if not SUBTITLES.is_empty() else ""
	_show_frame(1)

	AudioManager.play_music("02_loading_screen", 1.0)
	var abs_wav: String = ProjectSettings.globalize_path(NARRATION_PATH)
	if FileAccess.file_exists(abs_wav):
		var f := FileAccess.open(abs_wav, FileAccess.READ)
		if f != null:
			var wav := AudioManager.parse_wav_bytes(f.get_buffer(f.get_length()))
			if wav != null:
				AudioManager.duck_music(true)
				_voice_player.stream = wav
				_voice_player.play()


func stop_and_finish() -> void:
	if _fade_tw != null:
		_fade_tw.kill()
		_fade_tw = null
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	AudioManager.duck_music(false)
	_sub_lbl.text = ""
	visible = false
	if not _playing:
		return
	_playing = false
	cutscene_finished.emit()


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	if _elapsed >= TOTAL_DURATION:
		stop_and_finish()
		return

	var target_frame: int = clampi(int(floor(_elapsed / (TOTAL_DURATION / float(FRAME_COUNT)))) + 1, 1, FRAME_COUNT)
	if target_frame != _cur_frame:
		_show_frame(target_frame)

	# Update subtitle
	var sub_txt: String = ""
	for s in SUBTITLES:
		if _elapsed >= float(s["start"]):
			sub_txt = str(s["text"])
	_sub_lbl.text = sub_txt


func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_SPACE or kev.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			stop_and_finish()


func _show_frame(frame_idx: int) -> void:
	_cur_frame = frame_idx
	var tex: Texture2D = _tex(FRAME_DIR % frame_idx)
	if tex == null:
		return
	var incoming: TextureRect = _img_a if _use_a else _img_b
	var outgoing: TextureRect = _img_b if _use_a else _img_a
	_use_a = not _use_a

	incoming.texture = tex
	incoming.scale = Vector2(1.0, 1.0)
	incoming.modulate.a = 0.0
	if _fade_tw != null:
		_fade_tw.kill()
	_fade_tw = create_tween().set_parallel(true)
	_fade_tw.tween_property(incoming, "modulate:a", 1.0, 0.45)
	_fade_tw.tween_property(outgoing, "modulate:a", 0.0, 0.45)
	_fade_tw.tween_property(incoming, "scale", Vector2(1.03, 1.03), 1.65)
