class_name SaveSlotsOverlay
extends Control

## Dark Gothic Save Slot Manager (SQLite CRUD: Load / Delete / New Chronicle).

signal load_requested(save_id: String)
signal duplicate_requested(save_id: String)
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
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = _tex("res://assets/key_art/save_chronicle_backdrop.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.55, 0.62, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.04, 0.07, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title := Label.new()
	title.text = "chronicle archives"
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
	_empty_lbl.text = "no saved chronicles found yet. forge a new legend!"
	_empty_lbl.position = Vector2(310, 420)
	_empty_lbl.size = Vector2(1300, 60)
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lbl.add_theme_font_override("font", _font)
	_empty_lbl.add_theme_font_size_override("font_size", 30)
	_empty_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	add_child(_empty_lbl)

	var btn_back := _make_btn("back", Vector2(310, 940), Vector2(240, 64), 26)
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		back_requested.emit()
	)
	add_child(btn_back)

	var btn_new := _make_btn("forge new chronicle", Vector2(1210, 940), Vector2(400, 64), 26)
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
		if typeof(s) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = s
		var sid: String = str(item.get("save_id", ""))
		var cid: String = str(item.get("class_id", "oathspeaker"))
		var row := Panel.new()
		row.custom_minimum_size = Vector2(1260, 118)
		_list_box.add_child(row)

		var crest := TextureRect.new()
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.texture = _tex("res://assets/ui/rpg_systems/classes_stats/class_%s.png" % cid)
		crest.position = Vector2(20, 23)
		crest.size = Vector2(72, 72)
		row.add_child(crest)

		var name_lbl := Label.new()
		name_lbl.text = ("%s  -  %s" % [str(item.get("player_name", item.get("name", "kaelia"))), cid.replace("_", " ")]).to_lower()
		name_lbl.position = Vector2(112, 18)
		name_lbl.size = Vector2(720, 38)
		name_lbl.add_theme_font_override("font", _font)
		name_lbl.add_theme_font_size_override("font_size", 30)
		name_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
		row.add_child(name_lbl)

		var meta_row := HBoxContainer.new()
		meta_row.position = Vector2(112, 64)
		meta_row.size = Vector2(730, 36)
		meta_row.add_theme_constant_override("separation", 20)
		row.add_child(meta_row)

		_add_chip(meta_row, "res://assets/ui/rpg_systems/map_factions/hud_xp_star.png", str(int(item.get("level", 1))), Color(0.65, 0.86, 1.0))
		_add_chip(meta_row, "res://assets/ui/rpg_systems/map_factions/hud_day_sun.png", str(int(item.get("day", 1))), Color(0.95, 0.88, 0.72))
		_add_chip(meta_row, "res://assets/ui/rpg_systems/map_factions/pin_location.png", str(item.get("district", "hearth_tavern")).replace("_", " ").capitalize(), Color(0.90, 0.86, 0.78))
		var mode_raw: String = str(item.get("mode", "chronicle")).to_lower()
		var mode_disp: String = "eclipse ironman" if mode_raw == "ironman" else "4-act chronicle"
		_add_chip(meta_row, "res://assets/ui/icons_extra/utility/icon_quest_new.png", mode_disp, Color(0.60, 0.94, 0.68))

		var btn_load := _make_btn("resume", Vector2(730, 27), Vector2(160, 64), 23)
		btn_load.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.05)
			load_requested.emit(sid)
		)
		row.add_child(btn_load)

		var btn_dup := _make_btn("duplicate", Vector2(906, 27), Vector2(160, 64), 22)
		btn_dup.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			duplicate_requested.emit(sid)
		)
		row.add_child(btn_dup)

		var btn_del := _make_btn("delete", Vector2(1082, 27), Vector2(154, 64), 23)
		btn_del.modulate = Color(1.0, 0.72, 0.72, 1.0)
		btn_del.set_meta("_armed_del", false)
		btn_del.pressed.connect(func() -> void:
			if not bool(btn_del.get_meta("_armed_del")):
				btn_del.set_meta("_armed_del", true)
				var dl: Label = btn_del.get_child(0) as Label
				if dl != null:
					dl.text = "confirm?"
				btn_del.modulate = Color(1.0, 0.40, 0.40, 1.0)
				AudioManager.play_sfx("click", 0.06)
				return
			btn_del.disabled = true
			btn_load.disabled = true
			btn_dup.disabled = true
			AudioManager.play_sfx("nat1", 0.06)
			delete_requested.emit(sid)
		)
		row.add_child(btn_del)


func _add_chip(parent: HBoxContainer, icon_path: String, txt: String, col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent.add_child(hb)
	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _tex(icon_path)
	ico.custom_minimum_size = Vector2(28, 28)
	hb.add_child(ico)
	var l := Label.new()
	l.text = txt.to_lower()
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", col)
	hb.add_child(l)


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
	lbl.text = label_text.to_lower()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)
	btn.mouse_entered.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04))
	)
	btn.mouse_exited.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	)
	return btn
