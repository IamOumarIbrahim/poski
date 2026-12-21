class_name CutscenePlayerOverlay
extends Control

## 28-Frame Illustrated Voiced Prologue Cutscene Player:
## Smoothly crossfades all 28 upscaled 1920x1080 frames with gentle Ken Burns motion,
## plays prologue_narration.wav on Godot's Voice bus, and displays lowercase Alagard subtitles.

signal cutscene_finished()

const FRAME_COUNT := 28

const CUTSCENES := {
	"prologue": {
		"frame_dir": "res://assets/cutscenes/prologue_frames/frame_%02d.png",
		"narration": "res://assets/cutscenes/prologue_narration.wav",
		"duration": 62.4,
		"subtitles": [
			{"start": 1.5,   "text": "there is a lake beneath the spires that does not reflect the sky. it drinks what you love, one quiet night at a time, until even your own name feels borrowed."},
			{"start": 16.82, "text": "above the mist, crowns fracture and old towers burn from within. every oath in this valley has a price, and the darkness always collects."},
			{"start": 31.29, "text": "some fight the forgetting with lightning. some surrender to the crows. and some stand by the black water, watching the last face they remember slip away."},
			{"start": 46.04, "text": "yet tonight, a single ember refuses to go cold. cross the stone bridge, wanderer. push open the tavern door. whatever waits inside still remembers your warmth."},
		],
	},
	"act2": {
		"frame_dir": "res://assets/cutscenes/act2_frames/frame_%02d.png",
		"narration": "res://assets/cutscenes/act2_narration.wav",
		"duration": 47.8,
		"subtitles": [
			{"start": 1.5,   "text": "once, the arcane academy shone beneath a single golden astrolabe, where two gifted minds studied side by side. then pride soured into poison."},
			{"start": 16.02, "text": "one reached for forbidden emerald flame. the other sealed himself behind brass gears and amber wards."},
			{"start": 26.50, "text": "their war cracked the great hall in two, leaving only shattered glass, silent weeping, and a broken gate."},
			{"start": 37.20, "text": "now the lake's dark tide climbs the steps. beneath a cold moon, a lantern approaches the threshold."},
		],
	},
	"act3": {
		"frame_dir": "res://assets/cutscenes/act3_frames/frame_%02d.png",
		"narration": "res://assets/cutscenes/act3_narration.wav",
		"duration": 50.1,
		"subtitles": [
			{"start": 1.5,   "text": "under a gentler harvest moon, two steadfast friends braided straw charms in golden fields. then came the black frost, and with it a whisper on crow wings."},
			{"start": 17.66, "text": "a dark crown promised mercy for the dying soil, yet every bargain demands flesh."},
			{"start": 27.39, "text": "green wool tore as monstrous feathers erupted into the storm, leaving straw and sorrow nailed to a splintered post."},
			{"start": 38.89, "text": "deep beneath the sinkholes, emerald roots pulse in the dark, waiting for a warm lantern to step into the mist."},
		],
	},
	"act4": {
		"frame_dir": "res://assets/cutscenes/act4_frames/frame_%02d.png",
		"narration": "res://assets/cutscenes/act4_narration.wav",
		"duration": 49.1,
		"subtitles": [
			{"start": 1.5,   "text": "the lake of sorrows boils beneath a bleeding moon. from her obsidian throne, a tempest of black wings blots out the cathedral sky."},
			{"start": 14.05, "text": "on stone bridges and rain-slicked rooftops, the last defenders hold the line with pale lanterns and drawn steel."},
			{"start": 24.92, "text": "below the draining waters, eleven cyan eyes open in the sunken dark while ancient titans tear the eclipse apart."},
			{"start": 37.36, "text": "at the obsidian causeway, one small ember unfurls its wings, answering the night in defiant gold and crimson fire."},
		],
	},
}

var _active_id: String = "prologue"
var _active_frame_dir: String = "res://assets/cutscenes/prologue_frames/frame_%02d.png"
var _active_duration: float = 62.8
var _active_subtitles: Array = []

var _font: Font
var _tex_loader: Callable
var _img_a: TextureRect
var _img_b: TextureRect
var _sub_lbl: Label
var _prog_fill: ColorRect
var _btn_pause: Button
var _voice_player: AudioStreamPlayer
var _playing: bool = false
var _paused: bool = false
var _elapsed: float = 0.0
var _cur_frame: int = 0
var _cur_sub_text: String = ""
var _use_a: bool = true
var _fade_tw: Tween
var _sub_tw: Tween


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

	# Subtitle band at bottom (opaque so pillarboxed frame borders never bleed through)
	var sub_bg := ColorRect.new()
	sub_bg.color = Color(0.03, 0.03, 0.05, 1.0)
	sub_bg.position = Vector2(0, 932)
	sub_bg.size = Vector2(1920, 148)
	add_child(sub_bg)

	# Subtle golden timeline progress bar along the top edge of the subtitle band
	var prog_bg := ColorRect.new()
	prog_bg.color = Color(0.16, 0.14, 0.18, 0.90)
	prog_bg.position = Vector2(0, 932)
	prog_bg.size = Vector2(1920, 4)
	add_child(prog_bg)

	_prog_fill = ColorRect.new()
	_prog_fill.color = Color(0.92, 0.76, 0.38, 0.95)
	_prog_fill.position = Vector2(0, 932)
	_prog_fill.size = Vector2(0, 4)
	add_child(_prog_fill)

	_sub_lbl = Label.new()
	_sub_lbl.position = Vector2(180, 948)
	_sub_lbl.size = Vector2(1560, 114)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_override("font", _font)
	_sub_lbl.add_theme_font_size_override("font_size", 30)
	_sub_lbl.add_theme_color_override("font_color", Color(0.96, 0.91, 0.80))
	add_child(_sub_lbl)

	_btn_pause = _make_cutscene_btn("pause", Vector2(1612, 24), Vector2(134, 48), "space to pause or resume")
	_btn_pause.pressed.connect(toggle_pause)
	add_child(_btn_pause)

	var btn_skip := _make_cutscene_btn("skip", Vector2(1760, 24), Vector2(130, 48), "esc to skip")
	btn_skip.pressed.connect(stop_and_finish)
	add_child(btn_skip)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = &"Voice"
	add_child(_voice_player)


func _make_cutscene_btn(txt: String, pos: Vector2, sz: Vector2, tip: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	b.add_theme_color_override("font_hover_color", Color(0.98, 0.86, 0.46))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.10, 0.86)
	sb.border_color = Color(0.58, 0.47, 0.30, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.16, 0.13, 0.09, 0.94)
	sbh.border_color = Color(0.98, 0.84, 0.44)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	return b


func play_prologue() -> void:
	play_cutscene("prologue")


func play_cutscene(cutscene_id: String) -> void:
	if _fade_tw != null:
		_fade_tw.kill()
		_fade_tw = null
	if _sub_tw != null:
		_sub_tw.kill()
		_sub_tw = null
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	var cfg: Dictionary = CUTSCENES.get(cutscene_id, CUTSCENES["prologue"])
	_active_id = cutscene_id if CUTSCENES.has(cutscene_id) else "prologue"
	_active_frame_dir = str(cfg.get("frame_dir", ""))
	_active_duration = float(cfg.get("duration", 50.0))
	_active_subtitles = cfg.get("subtitles", []) as Array

	visible = true
	_playing = true
	_paused = false
	_elapsed = 0.0
	_cur_frame = 0
	_cur_sub_text = ""
	_use_a = true
	if _btn_pause != null:
		_btn_pause.text = "pause"
	if _prog_fill != null:
		_prog_fill.size.x = 0.0
	_img_a.texture = null
	_img_b.texture = null
	_img_a.scale = Vector2.ONE
	_img_b.scale = Vector2.ONE
	_img_a.modulate.a = 1.0
	_img_b.modulate.a = 0.0
	_sub_lbl.text = ""
	_sub_lbl.modulate.a = 0.0
	_show_frame(1)

	AudioManager.stop_voices()
	AudioManager.play_music("02_loading_screen", 1.0)
	var nar_path: String = str(cfg.get("narration", ""))
	var abs_wav: String = ProjectSettings.globalize_path(nar_path)
	if AudioManager.voices_enabled and FileAccess.file_exists(abs_wav):
		var f := FileAccess.open(abs_wav, FileAccess.READ)
		if f != null:
			var wav := AudioManager.parse_wav_bytes(f.get_buffer(f.get_length()))
			if wav != null:
				AudioManager.duck_music(true)
				_voice_player.stream = wav
				_voice_player.stream_paused = false
				_voice_player.play()


func toggle_pause() -> void:
	if not _playing:
		return
	_paused = not _paused
	if _voice_player != null:
		_voice_player.stream_paused = _paused
	if _fade_tw != null and _fade_tw.is_valid():
		if _paused:
			_fade_tw.pause()
		else:
			_fade_tw.play()
	if _sub_tw != null and _sub_tw.is_valid():
		if _paused:
			_sub_tw.pause()
		else:
			_sub_tw.play()
	if _btn_pause != null:
		_btn_pause.text = "resume" if _paused else "pause"


func _exit_tree() -> void:
	cancel()


func cancel() -> void:
	if _fade_tw != null:
		_fade_tw.kill()
		_fade_tw = null
	if _sub_tw != null:
		_sub_tw.kill()
		_sub_tw = null
	if _voice_player != null:
		_voice_player.stream_paused = false
		_voice_player.stop()
		_voice_player.stream = null
	if _img_a != null:
		_img_a.texture = null
	if _img_b != null:
		_img_b.texture = null
	AudioManager.duck_music(false)
	if _sub_lbl != null:
		_sub_lbl.text = ""
		_sub_lbl.modulate.a = 1.0
	if _prog_fill != null:
		_prog_fill.size.x = 0.0
	_playing = false
	_paused = false
	_cur_sub_text = ""
	visible = false


func stop_and_finish() -> void:
	var was_playing: bool = _playing
	cancel()
	if was_playing:
		cutscene_finished.emit()


func _process(delta: float) -> void:
	if not _playing or _paused:
		return
	_elapsed += delta
	if _elapsed >= _active_duration:
		stop_and_finish()
		return

	if _prog_fill != null and _active_duration > 0.0:
		_prog_fill.size.x = clampf(_elapsed / _active_duration, 0.0, 1.0) * 1920.0

	var frame_dur: float = _active_duration / float(FRAME_COUNT)
	var target_frame: int = clampi(int(floor(_elapsed / frame_dur)) + 1, 1, FRAME_COUNT)
	if target_frame != _cur_frame:
		_show_frame(target_frame)

	# Update subtitle with smooth fade-in on line transitions
	var sub_txt: String = ""
	for s in _active_subtitles:
		if _elapsed >= float(s["start"]):
			sub_txt = str(s["text"])
	if sub_txt != _cur_sub_text:
		_cur_sub_text = sub_txt
		_sub_lbl.text = sub_txt
		if _sub_tw != null:
			_sub_tw.kill()
		if sub_txt.is_empty():
			_sub_lbl.modulate.a = 0.0
		else:
			_sub_lbl.modulate.a = 0.0
			_sub_tw = create_tween()
			_sub_tw.tween_property(_sub_lbl, "modulate:a", 1.0, 0.50).set_trans(Tween.TRANS_SINE)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			toggle_pause()
		elif kev.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			stop_and_finish()


func _load_frame_uncached(res_path: String) -> Texture2D:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var img := Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func _show_frame(frame_idx: int) -> void:
	_cur_frame = frame_idx
	var tex: Texture2D = _load_frame_uncached(_active_frame_dir % frame_idx)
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
	var frame_dur: float = _active_duration / float(FRAME_COUNT)
	var fade_s: float = 0.35 if frame_idx == 1 else clampf(frame_dur * 0.50, 0.85, 1.15)
	var drift_s: float = maxf(2.4, frame_dur * 1.35)
	_fade_tw = create_tween().set_parallel(true)
	_fade_tw.tween_property(incoming, "modulate:a", 1.0, fade_s).set_trans(Tween.TRANS_SINE)
	_fade_tw.tween_property(outgoing, "modulate:a", 0.0, fade_s).set_trans(Tween.TRANS_SINE)
	_fade_tw.tween_property(incoming, "scale", Vector2(1.035, 1.035), drift_s).set_trans(Tween.TRANS_SINE)
