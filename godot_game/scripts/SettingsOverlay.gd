class_name SettingsOverlay
extends Control

## [Esc] Dark Gothic Settings Modal:
## Real draggable custom pixel-art audio sliders controlling Godot's Master/Music/Voice/SFX buses,
## plus Living Portrait shader & Voice Acting toggles.

signal living_portraits_toggled(enabled: bool)
signal close_requested()

var _font: Font
var _tex_loader: Callable
var _living_enabled: bool = true
var _voice_enabled: bool = true
var _living_btn: TextureButton
var _voice_btn: TextureButton


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var panel := Panel.new()
	panel.position = Vector2(510, 140)
	panel.size = Vector2(900, 790)
	add_child(panel)

	var title := Label.new()
	title.text = "CHRONICLE SETTINGS"
	title.position = Vector2(0, 26)
	title.size = Vector2(900, 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	panel.add_child(title)

	var buses := [
		{"bus": "Master", "label": "MASTER VOLUME", "default": 40.0, "y": 118.0},
		{"bus": "Music",  "label": "MUSIC VOLUME",  "default": 25.0, "y": 212.0},
		{"bus": "Voice",  "label": "VOICE ACTING",  "default": 65.0, "y": 306.0},
		{"bus": "SFX",    "label": "SOUND EFFECTS", "default": 35.0, "y": 400.0},
	]
	for b in buses:
		_add_gothic_slider(panel, str(b["label"]), str(b["bus"]), float(b["default"]), float(b["y"]))

	# Toggles
	_add_lbl(panel, "5-LAYER LIVING PORTRAITS", Vector2(70, 520), 26, Color(0.94, 0.88, 0.76))
	_living_btn = TextureButton.new()
	_living_btn.texture_normal = _tex("res://assets/ui/controls/toggles/toggle_track_on.png")
	_living_btn.position = Vector2(690, 514)
	_living_btn.size = Vector2(128, 48)
	_living_btn.ignore_texture_size = true
	_living_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_living_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_living_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_living_enabled = not _living_enabled
		_living_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if _living_enabled else "toggle_track_off"))
		living_portraits_toggled.emit(_living_enabled)
	)
	panel.add_child(_living_btn)

	_add_lbl(panel, "AI VOICE SYNTHESIS (19 VOICES)", Vector2(70, 600), 26, Color(0.94, 0.88, 0.76))
	_voice_btn = TextureButton.new()
	_voice_btn.texture_normal = _tex("res://assets/ui/controls/toggles/toggle_track_on.png")
	_voice_btn.position = Vector2(690, 594)
	_voice_btn.size = Vector2(128, 48)
	_voice_btn.ignore_texture_size = true
	_voice_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_voice_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_voice_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_voice_enabled = not _voice_enabled
		VoiceClient.enabled = _voice_enabled
		if not _voice_enabled:
			VoiceClient.stop()
		_voice_btn.texture_normal = _tex("res://assets/ui/controls/toggles/%s.png" % ("toggle_track_on" if _voice_enabled else "toggle_track_off"))
	)
	panel.add_child(_voice_btn)

	var btn_close := TextureButton.new()
	btn_close.position = Vector2(300, 690)
	btn_close.size = Vector2(300, 66)
	btn_close.ignore_texture_size = true
	btn_close.stretch_mode = TextureButton.STRETCH_SCALE
	btn_close.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	btn_close.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	var clbl := Label.new()
	clbl.text = "CLOSE [ESC]"
	clbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clbl.add_theme_font_override("font", _font)
	clbl.add_theme_font_size_override("font_size", 26)
	clbl.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_close.add_child(clbl)
	panel.add_child(btn_close)


func _add_gothic_slider(parent: Control, label_txt: String, bus_name: String, init_pct: float, y: float) -> void:
	_add_lbl(parent, label_txt, Vector2(70, y), 24, Color(0.94, 0.88, 0.76))
	var val_lbl := _add_lbl(parent, "%d%%" % int(init_pct), Vector2(760, y), 24, Color(0.96, 0.80, 0.44))

	var track_bg := TextureRect.new()
	track_bg.texture = _tex("res://assets/ui/controls/sliders/slider_track_empty.png")
	track_bg.position = Vector2(310, y + 4)
	track_bg.size = Vector2(420, 26)
	track_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(track_bg)

	var fill_clip := Control.new()
	fill_clip.clip_contents = true
	fill_clip.position = Vector2(310, y + 4)
	fill_clip.size = Vector2(420.0 * (init_pct / 100.0), 26)
	fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(fill_clip)

	var fill_tex := TextureRect.new()
	fill_tex.texture = _tex("res://assets/ui/controls/sliders/slider_fill_gold.png")
	fill_tex.size = Vector2(420, 26)
	fill_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill_clip.add_child(fill_tex)

	var slider := HSlider.new()
	slider.position = Vector2(310, y - 4)
	slider.size = Vector2(420, 42)
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = init_pct
	slider.add_theme_icon_override("grabber", _tex("res://assets/ui/controls/sliders/slider_knob_normal.png"))
	slider.add_theme_icon_override("grabber_highlight", _tex("res://assets/ui/controls/sliders/slider_knob_hover.png"))
	slider.value_changed.connect(func(v: float) -> void:
		fill_clip.size.x = 420.0 * (v / 100.0)
		val_lbl.text = "%d%%" % int(v)
		AudioManager.set_bus_volume_pct(bus_name, v)
	)
	parent.add_child(slider)


func _add_lbl(parent: Node, t: String, pos: Vector2, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l
