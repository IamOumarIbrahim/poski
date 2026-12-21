class_name SaveSlotsOverlay
extends Control

## Icon-First Roguelite Run Archive (CRUD: Resume / Duplicate / Delete / New Descent).

signal load_requested(run_id: String)
signal duplicate_requested(run_id: String)
signal delete_requested(run_id: String)
signal new_run_requested()
signal back_requested()

var _font: Font
var _tex_loader: Callable
var _list_box: VBoxContainer
var _empty_lbl: Label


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
	bg.texture = _tex("res://assets/key_art/save_chronicle_backdrop.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.55, 0.62, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.04, 0.07, 0.76)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title := Label.new()
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 50)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	title.text = "saved runs"
	title.position = Vector2(0, 44)
	title.size = Vector2(1920, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(260, 134)
	scroll.size = Vector2(1400, 760)
	add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 16)
	scroll.add_child(_list_box)

	_empty_lbl = Label.new()
	_empty_lbl.add_theme_font_override("font", _font)
	_empty_lbl.add_theme_font_size_override("font_size", 30)
	_empty_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	_empty_lbl.text = "no saved runs yet"
	_empty_lbl.position = Vector2(260, 420)
	_empty_lbl.size = Vector2(1400, 60)
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_empty_lbl)

	var btn_back := _make_btn("back", Vector2(260, 936), Vector2(240, 64), 25)
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		back_requested.emit()
	)
	add_child(btn_back)

	var btn_new := _make_btn("new descent", Vector2(1300, 936), Vector2(360, 64), 25)
	btn_new.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		new_run_requested.emit()
	)
	add_child(btn_new)


func populate_runs(runs: Array) -> void:
	for c in _list_box.get_children():
		c.queue_free()
	_empty_lbl.visible = runs.is_empty()

	for r_raw in runs:
		if typeof(r_raw) != TYPE_DICTIONARY:
			continue
		var r: Dictionary = r_raw
		var rid: String = str(r.get("run_id", ""))
		var row := Panel.new()
		row.custom_minimum_size = Vector2(1360, 122)
		_list_box.add_child(row)

		# 3 Mini Hero Portraits
		var ids: Array = r.get("squad_ids", [])
		for pi in range(mini(3, ids.size())):
			var pt := TextureRect.new()
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture = _tex(RogueliteCatalog.portrait_res(str(ids[pi]), "calm"))
			pt.position = Vector2(16 + pi * 102, 16)
			pt.size = Vector2(96, 90)
			row.add_child(pt)

		var names: Array = r.get("squad_names", [])
		var title_s: String = " / ".join(names).to_lower()
		var nl := Label.new()
		nl.add_theme_font_override("font", _font)
		nl.add_theme_font_size_override("font_size", 26)
		nl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
		nl.text = title_s
		nl.position = Vector2(340, 18)
		nl.size = Vector2(500, 36)
		nl.clip_text = true
		row.add_child(nl)

		var meta_row := HBoxContainer.new()
		meta_row.position = Vector2(340, 68)
		meta_row.size = Vector2(500, 36)
		meta_row.add_theme_constant_override("separation", 18)
		row.add_child(meta_row)

		_add_chip(meta_row, "res://assets/ui/rpg_systems/map_factions/pin_location.png", "act %d" % int(r.get("act", 1)), Color(0.94, 0.88, 0.74))
		if bool(r.get("is_daily", false)):
			_add_chip(meta_row, RogueliteCatalog.ui_icon_res("icon_daily_eclipse", "ui/icons_extra/factions_twists/twist_blood_moon.png"), str(r.get("daily_date", "daily")), Color(0.98, 0.66, 0.44))
		else:
			_add_chip(meta_row, RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png"), "asc %d" % int(r.get("ascension", 0)), Color(0.88, 0.76, 0.96))
		_add_chip(meta_row, "res://assets/ui/rpg_systems/map_factions/hud_gold_coin.png", str(int(r.get("gold", 0))), Color(1.0, 0.86, 0.36))

		var b_load := _make_btn("resume", Vector2(856, 29), Vector2(154, 64), 22)
		b_load.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.05)
			load_requested.emit(rid)
		)
		row.add_child(b_load)

		var b_dup := _make_btn("copy", Vector2(1022, 29), Vector2(146, 64), 22)
		b_dup.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			duplicate_requested.emit(rid)
		)
		row.add_child(b_dup)

		var b_del := _make_btn("delete", Vector2(1180, 29), Vector2(156, 64), 22)
		b_del.modulate = Color(1.0, 0.72, 0.72, 1.0)
		b_del.set_meta("_armed", false)
		b_del.pressed.connect(func() -> void:
			if not bool(b_del.get_meta("_armed")):
				b_del.set_meta("_armed", true)
				var dl: Label = b_del.get_child(0) as Label
				if dl != null:
					dl.text = "confirm?"
				b_del.modulate = Color(1.0, 0.36, 0.36, 1.0)
				AudioManager.play_sfx("click", 0.05)
				return
			AudioManager.play_sfx("nat1", 0.05)
			delete_requested.emit(rid)
		)
		row.add_child(b_del)


func _add_chip(parent: HBoxContainer, ico_path: String, txt: String, col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent.add_child(hb)
	var ic := TextureRect.new()
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(28, 28)
	ic.texture = _tex(ico_path)
	hb.add_child(ic)
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 21)
	l.add_theme_color_override("font_color", col)
	l.text = txt.to_lower()
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)


func _make_btn(txt: String, pos: Vector2, sz: Vector2, fsz: int) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.position = pos
	b.size = sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77)))
	return b
