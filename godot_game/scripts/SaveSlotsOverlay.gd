class_name SaveSlotsOverlay
extends Control

## Dark Gothic Save Slot Manager (SQLite CRUD: Load / Delete / New Chronicle).

signal load_requested(save_id: String)
signal delete_requested(save_id: String)
signal new_chronicle_requested()
signal back_requested()

var _font: Font
var _tex_loader: Callable
var _list_box: VBoxContainer
var _empty_lbl: Label


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.04, 0.07, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title := Label.new()
	title.text = "CHRONICLE ARCHIVES"
	title.position = Vector2(0, 48)
	title.size = Vector2(1920, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	add_child(title)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(310, 140)
	scroll.size = Vector2(1300, 760)
	add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 18)
	scroll.add_child(_list_box)

	_empty_lbl = Label.new()
	_empty_lbl.text = "No saved chronicles found yet. Forge a new legend!"
	_empty_lbl.position = Vector2(310, 420)
	_empty_lbl.size = Vector2(1300, 60)
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lbl.add_theme_font_override("font", _font)
	_empty_lbl.add_theme_font_size_override("font_size", 30)
	_empty_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	add_child(_empty_lbl)

	var btn_back := _make_btn("BACK", Vector2(310, 940), Vector2(240, 64), 24)
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		back_requested.emit()
	)
	add_child(btn_back)

	var btn_new := _make_btn("FORGE NEW CHRONICLE", Vector2(1210, 940), Vector2(400, 64), 24)
	btn_new.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		new_chronicle_requested.emit()
	)
	add_child(btn_new)


func populate_saves(saves: Array) -> void:
	for c in _list_box.get_children():
		c.queue_free()
	_empty_lbl.visible = saves.is_empty()

	for s in saves:
		var item: Dictionary = s
		var sid: String = str(item.get("save_id", ""))
		var row := Panel.new()
		row.custom_minimum_size = Vector2(1260, 112)
		_list_box.add_child(row)

		var info := Label.new()
		info.text = "%s  |  Lv.%d %s  |  Day %d  |  %s  |  Mode: %s" % [
			str(item.get("player_name", item.get("name", "Kaelia"))),
			int(item.get("level", 1)),
			str(item.get("class_id", "oathspeaker")).capitalize(),
			int(item.get("day", 1)),
			str(item.get("district", "Arcane Academy")).replace("_", " ").capitalize(),
			str(item.get("mode", "campaign")).to_upper(),
		]
		info.position = Vector2(28, 34)
		info.size = Vector2(820, 44)
		info.add_theme_font_override("font", _font)
		info.add_theme_font_size_override("font_size", 26)
		info.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
		row.add_child(info)

		var btn_load := _make_btn("RESUME", Vector2(870, 24), Vector2(180, 64), 22)
		btn_load.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.05)
			load_requested.emit(sid)
		)
		row.add_child(btn_load)

		var btn_del := _make_btn("DELETE", Vector2(1066, 24), Vector2(160, 64), 22)
		btn_del.modulate = Color(1.0, 0.72, 0.72, 1.0)
		btn_del.pressed.connect(func() -> void:
			AudioManager.play_sfx("nat1", 0.06)
			delete_requested.emit(sid)
		)
		row.add_child(btn_del)


func _make_btn(label_text: String, pos: Vector2, sz: Vector2, font_sz: int) -> TextureButton:
	var btn := TextureButton.new()
	btn.position = pos
	btn.size = sz
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	btn.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lbl := Label.new()
	lbl.text = label_text
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)
	return btn
