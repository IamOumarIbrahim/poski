class_name SettingsOverlay
extends Control

## [Esc] Dark Gothic Settings Modal:
## Real draggable custom pixel-art audio sliders controlling Godot's Master/Music/Voice/SFX buses,
## plus Living Portrait shader & Voice Acting toggles.

signal living_portraits_toggled(enabled: bool)
signal fullscreen_toggled(enabled: bool)
signal audio_settings_changed(cfg: Dictionary)
signal close_requested()

var _font: Font
var _tex_loader: Callable
var _fullscreen_enabled: bool = false
var _living_enabled: bool = true
var _voice_enabled: bool = true
var _fullscreen_btn: TextureButton
var _fullscreen_knob: TextureRect
var _living_btn: TextureButton
var _living_knob: TextureRect
var _voice_btn: TextureButton
var _voice_knob: TextureRect
var _quill_btn: TextureButton
var _quill_knob: TextureRect
var _sliders: Dictionary = {}
var _syncing_ui: bool = false


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = _tex("res://assets/key_art/settings_sanctum_backdrop.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.70, 0.70, 0.76, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var panel := Panel.new()
	panel.position = Vector2(510, 82)
	panel.size = Vector2(900, 916)
	add_child(panel)

	var title := Label.new()
	title.text = "settings"
	title.position = Vector2(0, 26)
	title.size = Vector2(900, 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	panel.add_child(title)

	var buses := [
		{"bus": "Master", "label": "master volume", "default": 45.0, "y": 118.0},
		{"bus": "Music",  "label": "music volume",  "default": 15.0, "y": 212.0},
		{"bus": "Voice",  "label": "voice volume",  "default": 65.0, "y": 306.0},
		{"bus": "SFX",    "label": "sound effects", "default": 38.0, "y": 400.0},
	]
	for b in buses:
		_add_gothic_slider(panel, str(b["label"]), str(b["bus"]), float(b["default"]), float(b["y"]))

	# Toggles with real sliding gold knobs (96x48 matches exact 84x42 2:1 track aspect)
	_add_lbl(panel, "full screen", Vector2(70, 492), 26, Color(0.94, 0.88, 0.76))
	_fullscreen_btn = TextureButton.new()
	_fullscreen_btn.ignore_texture_size = true
	_fullscreen_btn.stretch_mode = TextureButton.STRETCH_SCALE
	_fullscreen_btn.texture_normal = _tex("res://assets/ui/controls/toggles/toggle_track_off.png")
	_fullscreen_btn.position = Vector2(706, 486)
	_fullscreen_btn.size = Vector2(96, 48)
	_fullscreen_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fullscreen_knob = TextureRect.new()
	_fullscreen_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fullscreen_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fullscreen_knob.texture = _tex("res://assets/ui/controls/toggles/toggle_knob_normal.png")
	_fullscreen_knob.position = Vector2(8, 8)
	_fullscreen_knob.size = Vector2(32, 32)
	_fullscreen_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fullscreen_btn.add_child(_fullscreen_knob)
	_fullscreen_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_fullscreen_enabled = not _fullscreen_enabled
		_sync_fullscreen_visual()
		fullscreen_toggled.emit(_fullscreen_enabled)
	)
	panel.add_child(_fullscreen_btn)

	_add_lbl(panel, "living portraits", Vector2(70, 550), 28, Color(0.94, 0.88, 0.76))
	_living_btn = TextureButton.new()
	_living_btn.ignore_texture_size = true
	_living_btn.stretch_mode = TextureButton.STRETCH_SCALE
	_living_btn.texture_normal = _tex("res://assets/ui/controls/toggles/toggle_track_on.png")
	_living_btn.position = Vector2(706, 544)
	_living_btn.size = Vector2(96, 48)
	_living_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_living_knob = TextureRect.new()
	_living_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_living_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_living_knob.texture = _tex("res://assets/ui/controls/toggles/toggle_knob_normal.png")
	_living_knob.position = Vector2(56, 8)
	_living_knob.size = Vector2(32, 32)
	_living_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_living_btn.add_child(_living_knob)
	_living_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_living_enabled = not _living_enabled
		_living_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if _living_enabled else "toggle_track_off"))
		_living_knob.position.x = 56.0 if _living_enabled else 8.0
		living_portraits_toggled.emit(_living_enabled)
	)
	panel.add_child(_living_btn)

	_add_lbl(panel, "voice acting", Vector2(70, 608), 26, Color(0.94, 0.88, 0.76))
	_voice_btn = TextureButton.new()
	_voice_btn.ignore_texture_size = true
	_voice_btn.stretch_mode = TextureButton.STRETCH_SCALE
	_voice_btn.texture_normal = _tex("res://assets/ui/controls/toggles/toggle_track_on.png")
	_voice_btn.position = Vector2(706, 602)
	_voice_btn.size = Vector2(96, 48)
	_voice_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_voice_knob = TextureRect.new()
	_voice_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_voice_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_voice_knob.texture = _tex("res://assets/ui/controls/toggles/toggle_knob_normal.png")
	_voice_knob.position = Vector2(56, 8)
	_voice_knob.size = Vector2(32, 32)
	_voice_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voice_btn.add_child(_voice_knob)
	_voice_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_voice_enabled = not _voice_enabled
		AudioManager.motifs_enabled = _voice_enabled
		AudioManager.voices_enabled = _voice_enabled
		if not _voice_enabled:
			AudioManager.stop_voices()
		_voice_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if _voice_enabled else "toggle_track_off"))
		_voice_knob.position.x = 56.0 if _voice_enabled else 8.0
		audio_settings_changed.emit(AudioManager.get_audio_settings())
	)
	panel.add_child(_voice_btn)

	_add_lbl(panel, "quill ticks", Vector2(70, 666), 26, Color(0.86, 0.82, 0.72))
	_quill_btn = TextureButton.new()
	_quill_btn.ignore_texture_size = true
	_quill_btn.stretch_mode = TextureButton.STRETCH_SCALE
	_quill_btn.texture_normal = _tex("res://assets/ui/controls/toggles/toggle_track_on.png")
	_quill_btn.position = Vector2(706, 660)
	_quill_btn.size = Vector2(96, 48)
	_quill_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_quill_knob = TextureRect.new()
	_quill_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quill_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_quill_knob.texture = _tex("res://assets/ui/controls/toggles/toggle_knob_normal.png")
	_quill_knob.position = Vector2(56, 8)
	_quill_knob.size = Vector2(32, 32)
	_quill_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quill_btn.add_child(_quill_knob)
	_quill_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		AudioManager.quill_ticks_enabled = not AudioManager.quill_ticks_enabled
		_quill_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if AudioManager.quill_ticks_enabled else "toggle_track_off"))
		_quill_knob.position.x = 56.0 if AudioManager.quill_ticks_enabled else 8.0
		audio_settings_changed.emit(AudioManager.get_audio_settings())
	)
	panel.add_child(_quill_btn)

	var btn_close := TextureButton.new()
	btn_close.ignore_texture_size = true
	btn_close.stretch_mode = TextureButton.STRETCH_SCALE
	btn_close.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	btn_close.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn_close.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn_close.position = Vector2(300, 814)
	btn_close.size = Vector2(300, 66)
	btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	var clbl := Label.new()
	clbl.text = "close"
	clbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clbl.add_theme_font_override("font", _font)
	clbl.add_theme_font_size_override("font_size", 26)
	clbl.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_close.add_child(clbl)
	btn_close.mouse_entered.connect(func() -> void:
		clbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04))
	)
	btn_close.mouse_exited.connect(func() -> void:
		clbl.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	)
	panel.add_child(btn_close)


func _add_gothic_slider(parent: Control, label_txt: String, bus_name: String, init_pct: float, y: float) -> void:
	_add_lbl(parent, label_txt, Vector2(70, y), 24, Color(0.94, 0.88, 0.76))
	var val_lbl := _add_lbl(parent, "%d%%" % int(init_pct), Vector2(760, y), 24, Color(0.96, 0.80, 0.44))

	var track_bg := TextureRect.new()
	track_bg.texture = _tex("res://assets/ui/controls/sliders/slider_track_empty.png")
	track_bg.position = Vector2(310, y + 4)
	track_bg.size = Vector2(420, 26)
	track_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(track_bg)

	var fill_clip := Control.new()
	fill_clip.clip_contents = true
	fill_clip.position = Vector2(310, y + 4)
	fill_clip.size = Vector2((21.0 + 378.0 * (init_pct / 100.0)) if init_pct > 0.0 else 0.0, 26)
	fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(fill_clip)

	var fill_tex := TextureRect.new()
	fill_tex.texture = _tex("res://assets/ui/controls/sliders/slider_fill_gold.png")
	fill_tex.size = Vector2(420, 26)
	fill_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill_clip.add_child(fill_tex)

	var slider := HSlider.new()
	slider.position = Vector2(310, y - 6)
	slider.size = Vector2(420, 48)
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = init_pct
	var empty_sb := StyleBoxEmpty.new()
	slider.add_theme_stylebox_override("slider", empty_sb)
	slider.add_theme_stylebox_override("grabber_area", empty_sb)
	slider.add_theme_stylebox_override("grabber_area_highlight", empty_sb)
	slider.add_theme_icon_override("grabber", _tex("res://assets/ui/controls/sliders/slider_knob_normal.png"))
	slider.add_theme_icon_override("grabber_highlight", _tex("res://assets/ui/controls/sliders/slider_knob_hover.png"))
	slider.value_changed.connect(func(v: float) -> void:
		fill_clip.size.x = (21.0 + 378.0 * (v / 100.0)) if v > 0.0 else 0.0
		val_lbl.text = "%d%%" % int(v)
		if not _syncing_ui:
			AudioManager.set_bus_volume_pct(bus_name, v)
	)
	slider.drag_ended.connect(func(val_changed: bool) -> void:
		if not _syncing_ui and val_changed:
			audio_settings_changed.emit(AudioManager.get_audio_settings())
			if bus_name == "Voice" and slider.value > 0.5 and AudioManager.voices_enabled:
				AudioManager.play_hero_voice("mc_default", "select", true)
			elif bus_name == "SFX" and slider.value > 0.5:
				AudioManager.play_sfx("click", 0.04)
	)
	_sliders[bus_name] = {"slider": slider, "fill": fill_clip, "lbl": val_lbl}
	parent.add_child(slider)


func load_audio_settings(cfg: Dictionary) -> void:
	AudioManager.apply_audio_settings(cfg)
	_syncing_ui = true
	for bus_name in _sliders.keys():
		var pct: float = AudioManager.get_bus_volume_pct(str(bus_name))
		var entry: Dictionary = _sliders[bus_name]
		var sl: HSlider = entry["slider"]
		var fc: Control = entry["fill"]
		var lb: Label = entry["lbl"]
		sl.value = pct
		fc.size.x = (21.0 + 378.0 * (pct / 100.0)) if pct > 0.0 else 0.0
		lb.text = "%d%%" % int(pct)
	_voice_enabled = AudioManager.voices_enabled
	if _voice_btn != null and _voice_knob != null:
		_voice_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if _voice_enabled else "toggle_track_off"))
		_voice_knob.position.x = 56.0 if _voice_enabled else 8.0
	if _quill_btn != null and _quill_knob != null:
		_quill_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if AudioManager.quill_ticks_enabled else "toggle_track_off"))
		_quill_knob.position.x = 56.0 if AudioManager.quill_ticks_enabled else 8.0
	_syncing_ui = false


func _add_lbl(parent: Node, t: String, pos: Vector2, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t.to_lower()
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func set_fullscreen(enabled: bool) -> void:
	_fullscreen_enabled = enabled
	_sync_fullscreen_visual()


func _sync_fullscreen_visual() -> void:
	if _fullscreen_btn == null or _fullscreen_knob == null:
		return
	_fullscreen_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if _fullscreen_enabled else "toggle_track_off"))
	_fullscreen_knob.position.x = 56.0 if _fullscreen_enabled else 8.0
