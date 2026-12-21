class_name GalleryOverlay
extends Control

## Cutscene, Painting & Daily Records Gallery:
## - Replay all 4 voiced 28-frame illustrated cutscenes anytime
## - Browse all 14 painterly HD loading paintings
## - Inspect Ascension Mastery & Daily Eclipse Personal-Best history

signal play_cutscene_requested(cutscene_id: String)
signal close_requested()

var _font: Font
var _tex_loader: Callable
var _tab_cutscenes: Control
var _tab_paintings: Control
var _tab_daily: Control
var _tab_btns: Dictionary = {}
var _paint_grid: GridContainer
var _daily_box: VBoxContainer
var _summary_lbl: Label


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func open_gallery(profile: Dictionary) -> void:
	_refresh_daily(profile)
	_switch_tab("cutscenes")
	visible = true


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.90)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var frame := Panel.new()
	frame.position = Vector2(180, 74)
	frame.size = Vector2(1560, 932)
	add_child(frame)

	var b1 := _make_btn("cutscenes (4)", Vector2(36, 22), Vector2(280, 56))
	b1.pressed.connect(func() -> void: _switch_tab("cutscenes"))
	frame.add_child(b1)
	_tab_btns["cutscenes"] = b1

	var b2 := _make_btn("paintings (14)", Vector2(336, 22), Vector2(280, 56))
	b2.pressed.connect(func() -> void: _switch_tab("paintings"))
	frame.add_child(b2)
	_tab_btns["paintings"] = b2

	var b3 := _make_btn("daily & asc", Vector2(636, 22), Vector2(280, 56))
	b3.pressed.connect(func() -> void: _switch_tab("daily"))
	frame.add_child(b3)
	_tab_btns["daily"] = b3

	var bx := _make_btn("x", Vector2(1468, 22), Vector2(56, 56))
	bx.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(bx)

	# Tab 1: 4 Voiced 28-Frame Cutscenes
	_tab_cutscenes = Control.new()
	_tab_cutscenes.position = Vector2(36, 104)
	_tab_cutscenes.size = Vector2(1488, 796)
	frame.add_child(_tab_cutscenes)

	var cgrid := GridContainer.new()
	cgrid.columns = 2
	cgrid.position = Vector2(0, 10)
	cgrid.add_theme_constant_override("h_separation", 28)
	cgrid.add_theme_constant_override("v_separation", 28)
	_tab_cutscenes.add_child(cgrid)

	for cs in [
		{"id": "prologue", "title": "prologue - ember & lake",     "thumb": "res://assets/cutscenes/widescreen/prologue_beat1_lake.png"},
		{"id": "act2",     "title": "act ii - academy schism",     "thumb": "res://assets/cutscenes/widescreen/act2_academy_schism.png"},
		{"id": "act3",     "title": "act iii - the black harvest", "thumb": "res://assets/cutscenes/widescreen/act3_harvest_betrayal.png"},
		{"id": "act4",     "title": "act iv - the crimson throne", "thumb": "res://assets/cutscenes/widescreen/act4_eclipse_showdown.png"},
	]:
		var cid: String = str(cs["id"])
		var card := Button.new()
		card.custom_minimum_size = Vector2(728, 368)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.08, 0.11, 0.96)
		sb.border_color = Color(0.56, 0.46, 0.28)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		card.add_theme_stylebox_override("normal", sb)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.border_color = Color(0.98, 0.82, 0.36)
		card.add_theme_stylebox_override("hover", sbh)

		var img := TextureRect.new()
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.texture = _tex(str(cs["thumb"]))
		img.position = Vector2(14, 14)
		img.size = Vector2(700, 290)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(img)

		var lbl := _make_lbl(str(cs["title"]), Vector2(16, 316), Vector2(696, 40), 26, Color(0.96, 0.84, 0.48))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(lbl)

		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.05)
			visible = false
			play_cutscene_requested.emit(cid)
		)
		cgrid.add_child(card)

	# Tab 2: 14 Painterly Loading Paintings
	_tab_paintings = Control.new()
	_tab_paintings.position = Vector2(36, 104)
	_tab_paintings.size = Vector2(1488, 796)
	frame.add_child(_tab_paintings)

	var pscroll := ScrollContainer.new()
	pscroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tab_paintings.add_child(pscroll)

	_paint_grid = GridContainer.new()
	_paint_grid.columns = 3
	_paint_grid.add_theme_constant_override("h_separation", 20)
	_paint_grid.add_theme_constant_override("v_separation", 20)
	pscroll.add_child(_paint_grid)

	for p in RogueliteCatalog.LOADING_PAINTINGS:
		var pan := Panel.new()
		pan.custom_minimum_size = Vector2(474, 304)
		_paint_grid.add_child(pan)
		var im := TextureRect.new()
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		im.texture = _tex(str(p["file"]))
		im.position = Vector2(10, 10)
		im.size = Vector2(454, 248)
		pan.add_child(im)
		var tl := _make_lbl(str(p["title"]), Vector2(10, 264), Vector2(454, 32), 20, Color(0.94, 0.86, 0.72))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pan.add_child(tl)

	# Tab 3: Daily Eclipse History & Ascension Mastery
	_tab_daily = Control.new()
	_tab_daily.position = Vector2(36, 104)
	_tab_daily.size = Vector2(1488, 796)
	frame.add_child(_tab_daily)

	_summary_lbl = _make_lbl("", Vector2(0, 10), Vector2(1488, 46), 30, Color(0.96, 0.82, 0.44))
	_tab_daily.add_child(_summary_lbl)

	var dscroll := ScrollContainer.new()
	dscroll.position = Vector2(0, 74)
	dscroll.size = Vector2(1488, 710)
	_tab_daily.add_child(dscroll)

	_daily_box = VBoxContainer.new()
	_daily_box.add_theme_constant_override("separation", 14)
	dscroll.add_child(_daily_box)


func _switch_tab(tid: String) -> void:
	_tab_cutscenes.visible = (tid == "cutscenes")
	_tab_paintings.visible = (tid == "paintings")
	_tab_daily.visible = (tid == "daily")
	for k in _tab_btns.keys():
		var b: TextureButton = _tab_btns[k]
		var is_act: bool = (str(k) == tid)
		b.set_meta("_is_act", is_act)
		b.texture_normal = _tex("res://assets/ui/buttons/%s.png" % ("btn_light_gold_md_menu_260x64" if is_act else "btn_dark_md_menu_260x64"))
		var lbl: Label = b.get_child(0) as Label
		if lbl != null:
			lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04) if is_act else Color(0.95, 0.89, 0.77))


func _refresh_daily(profile: Dictionary) -> void:
	_summary_lbl.text = "ascension %d/20  |  wins %d/%d  |  best score %d  |  deepest act %d" % [
		int(profile.get("max_ascension_unlocked", 0)),
		int(profile.get("total_wins", 0)),
		int(profile.get("total_runs", 0)),
		int(profile.get("best_score", 0)),
		int(profile.get("best_endless_act", 0)),
	]
	for c in _daily_box.get_children():
		c.queue_free()
	var recs: Dictionary = profile.get("daily_records", {})
	if recs.is_empty():
		_daily_box.add_child(_make_lbl("no daily eclipse runs logged yet.", Vector2.ZERO, Vector2(600, 40), 24, Color(0.75, 0.72, 0.66)))
		return
	var keys: Array = recs.keys()
	keys.sort()
	keys.reverse()
	for k in keys:
		var r: Dictionary = recs[k]
		var row := Panel.new()
		row.custom_minimum_size = Vector2(1440, 72)
		_daily_box.add_child(row)
		var l := _make_lbl(
			"%s  |  %s  |  score %d  |  act %d  |  %s" % [
				str(r.get("date", k)),
				str(r.get("modifier", "")),
				int(r.get("score", 0)),
				int(r.get("act", 1)),
				"cleared" if bool(r.get("won", false)) else "attempted",
			],
			Vector2(24, 20), Vector2(1380, 34), 23, Color(0.56, 0.94, 0.64) if bool(r.get("won", false)) else Color(0.92, 0.86, 0.76)
		)
		row.add_child(l)


func _make_btn(txt: String, pos: Vector2, sz: Vector2) -> TextureButton:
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
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void:
		var is_act: bool = bool(b.get_meta("_is_act")) if b.has_meta("_is_act") else false
		l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04) if is_act else Color(0.95, 0.89, 0.77))
	)
	return b


func _make_lbl(txt: String, pos: Vector2, sz: Vector2, fsz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", col)
	l.text = txt.to_lower()
	l.position = pos
	l.size = sz
	return l
