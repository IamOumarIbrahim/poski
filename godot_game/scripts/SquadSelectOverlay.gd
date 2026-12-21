class_name SquadSelectOverlay
extends Control

## Icon-First 25-Hero Sandbox Squad Picker (All 25 Unlocked Day 1):
## - Left: Compact 5x5 portrait grid with Role Icon Filters
## - Right: Selected 3-Hero Squad slots, Duo Synergy emblems, visual 6-Face Die Inspector,
##   Ascension 0-20 stepper, Standard vs Daily Eclipse toggle, Random 3, and Launch button!

signal start_run_requested(hero_ids: Array, ascension: int, is_daily: bool)
signal back_requested()
signal help_requested()

const ROLES := [
	{"id": "all",       "tip": "all heroes", "icon": "ui/rpg_systems/map_factions/hud_xp_star.png"},
	{"id": "striker",   "tip": "strikers",   "icon": "ui/roguelite/icon_intent_attack.png"},
	{"id": "warden",    "tip": "wardens",    "icon": "ui/rpg_systems/classes_stats/class_vanguard.png"},
	{"id": "arcanist",  "tip": "arcanists",  "icon": "ui/rpg_systems/classes_stats/class_arcanist.png"},
	{"id": "mender",    "tip": "menders",    "icon": "ui/rpg_systems/classes_stats/stat_con.png"},
	{"id": "trickster", "tip": "tricksters", "icon": "ui/rpg_systems/inventory_items/item_lockpick.png"},
]

var _font: Font
var _tex_loader: Callable
var _selected: Array[String] = []
var _inspected_id: String = "mc_default"
var _role_filter: String = "all"
var _ascension: int = 0
var _max_asc: int = 0
var _is_daily: bool = false
var _daily_info: Dictionary = {}

var _roster_grid: GridContainer
var _role_btns: Dictionary = {}
var _role_lbl: Label
var _squad_row: HBoxContainer
var _duo_row: HBoxContainer
var _inspect_portrait: TextureRect
var _inspect_name: Label
var _inspect_hp: Label
var _inspect_passive: Label
var _inspect_duo_row: HBoxContainer
var _inspect_faces_grid: GridContainer
var _asc_lbl: Label
var _asc_tip_lbl: Label
var _asc_ico: TextureRect
var _btn_asc_m: TextureButton
var _btn_asc_p: TextureButton
var _mode_std_btn: TextureButton
var _mode_daily_btn: TextureButton
var _daily_badge_lbl: Label
var _btn_go: TextureButton
var _btn_go_lbl: Label


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func open_picker(profile: Dictionary, daily_info: Dictionary, start_in_daily: bool = false) -> void:
	_max_asc = clampi(int(profile.get("max_ascension_unlocked", 0)), 0, 20)
	_ascension = mini(_ascension, _max_asc)
	_daily_info = daily_info
	_is_daily = start_in_daily
	_selected = []
	_inspected_id = "mc_default"
	_refresh_all()
	visible = true


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = _tex("res://assets/key_art/mc_class_select_backdrop.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.55, 0.62, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	# Top Bar
	var btn_back := _make_icon_btn(_tex(RogueliteCatalog.ui_icon_res("icon_back_arrow", "ui/controls/icons/btn_back_normal.png")), Vector2(48, 28), Vector2(56, 56), "back")
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		back_requested.emit()
	)
	add_child(btn_back)

	var btn_help := _make_pill_btn("?", null, Vector2(116, 28), Vector2(56, 56), "how to play & icon guide", 28)
	btn_help.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		help_requested.emit()
	)
	add_child(btn_help)

	_role_lbl = _make_lbl("filter: all heroes", Vector2(190, 38), Vector2(420, 36), 24, Color(0.88, 0.84, 0.72))
	add_child(_role_lbl)

	# Mode Toggle Pills (Standard vs Daily Eclipse) — Top-Right Corner flush with right panels (x=1872)
	_daily_badge_lbl = _make_lbl("", Vector2(980, 36), Vector2(442, 38), 22, Color(0.96, 0.72, 0.44))
	_daily_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_daily_badge_lbl)

	_mode_std_btn = _make_pill_btn("standard", _tex("res://assets/ui/rpg_systems/map_factions/hud_xp_star.png"), Vector2(1438, 28), Vector2(210, 54), "standard descent (ascension 0-20)")
	_mode_std_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_is_daily = false
		_refresh_all()
	)
	add_child(_mode_std_btn)

	_mode_daily_btn = _make_pill_btn("daily", _tex(RogueliteCatalog.ui_icon_res("icon_daily_eclipse", "ui/icons_extra/factions_twists/twist_blood_moon.png")), Vector2(1662, 28), Vector2(210, 54), "daily seeded eclipse run")
	_mode_daily_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_is_daily = true
		_refresh_all()
	)
	add_child(_mode_daily_btn)

	# Role Icon Filter Strip (Left Panel Top)
	var role_bar := HBoxContainer.new()
	role_bar.position = Vector2(48, 102)
	role_bar.size = Vector2(520, 56)
	role_bar.add_theme_constant_override("separation", 10)
	add_child(role_bar)
	for r in ROLES:
		var rid: String = str(r["id"])
		var rb := _make_icon_btn(_tex("res://assets/" + str(r["icon"])), Vector2.ZERO, Vector2(56, 56), str(r["tip"]))
		rb.custom_minimum_size = Vector2(56, 56)
		rb.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_role_filter = rid
			_refresh_roster()
			_refresh_role_btns()
		)
		role_bar.add_child(rb)
		_role_btns[rid] = rb

	var btn_starter := _make_pill_btn("starter 3", _tex(RogueliteCatalog.ui_icon_res("icon_duo_synergy", "ui/icons_extra/status_stats/status_inspired.png")), Vector2(544, 102), Vector2(190, 56), "pick a balanced beginner squad: kaelia (striker) + morgana (warden) + celeste (mender)")
	btn_starter.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_selected = ["mc_default", "feathered_armor", "celeste"]
		_inspected_id = "mc_default"
		AudioManager.play_hero_voice("mc_default", "select", true)
		_refresh_all()
	)
	add_child(btn_starter)

	var btn_rand := _make_pill_btn("randomize", _tex(RogueliteCatalog.ui_icon_res("icon_random", "ui/controls/icons/icon_d20_die.png")), Vector2(746, 102), Vector2(210, 56), "roll 3 random heroes")
	btn_rand.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.06)
		var pool: Array = RogueliteCatalog.HERO_ORDER.duplicate()
		pool.shuffle()
		_selected = [str(pool[0]), str(pool[1]), str(pool[2])]
		_inspected_id = _selected[0]
		_refresh_all()
	)
	add_child(btn_rand)

	# Left Panel: 5x5 Portrait Roster Grid (exact 16px inner padding, 5x164 + 4x14 = 876 inside 908)
	var left_panel := Panel.new()
	left_panel.position = Vector2(48, 170)
	left_panel.size = Vector2(908, 868)
	add_child(left_panel)

	var rscroll := ScrollContainer.new()
	rscroll.position = Vector2(16, 16)
	rscroll.size = Vector2(876, 836)
	left_panel.add_child(rscroll)

	_roster_grid = GridContainer.new()
	_roster_grid.columns = 5
	_roster_grid.add_theme_constant_override("h_separation", 14)
	_roster_grid.add_theme_constant_override("v_separation", 14)
	rscroll.add_child(_roster_grid)

	# Right Top Panel: Active 3-Hero Squad + Duos (exact 20px inner padding, 3x274 + 2x15 = 852 inside 892)
	var sq_panel := Panel.new()
	sq_panel.position = Vector2(980, 102)
	sq_panel.size = Vector2(892, 252)
	add_child(sq_panel)

	_squad_row = HBoxContainer.new()
	_squad_row.position = Vector2(20, 18)
	_squad_row.size = Vector2(852, 168)
	_squad_row.add_theme_constant_override("separation", 15)
	sq_panel.add_child(_squad_row)

	_duo_row = HBoxContainer.new()
	_duo_row.position = Vector2(20, 198)
	_duo_row.size = Vector2(852, 40)
	_duo_row.add_theme_constant_override("separation", 14)
	sq_panel.add_child(_duo_row)

	# Right Mid Panel: Visual 6-Face Die Inspector (exact 20px padding, 3x274 + 2x15 = 852)
	var insp_panel := Panel.new()
	insp_panel.position = Vector2(980, 370)
	insp_panel.size = Vector2(892, 514)
	add_child(insp_panel)

	_inspect_portrait = TextureRect.new()
	_inspect_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inspect_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_inspect_portrait.position = Vector2(20, 18)
	_inspect_portrait.size = Vector2(220, 150)
	insp_panel.add_child(_inspect_portrait)

	_inspect_name = _make_lbl("kaelia", Vector2(258, 18), Vector2(460, 44), 36, Color(0.96, 0.82, 0.46))
	insp_panel.add_child(_inspect_name)

	var hp_box := HBoxContainer.new()
	hp_box.position = Vector2(722, 18)
	hp_box.size = Vector2(150, 42)
	hp_box.alignment = BoxContainer.ALIGNMENT_END
	hp_box.add_theme_constant_override("separation", 10)
	insp_panel.add_child(hp_box)

	var hp_ico := TextureRect.new()
	hp_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_ico.texture = _tex("res://assets/ui/rpg_systems/classes_stats/stat_con.png")
	hp_ico.custom_minimum_size = Vector2(38, 38)
	hp_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_box.add_child(hp_ico)

	_inspect_hp = _make_lbl("22", Vector2.ZERO, Vector2(56, 42), 34, Color(0.96, 0.46, 0.44))
	_inspect_hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_inspect_hp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hp_box.add_child(_inspect_hp)

	_inspect_passive = Label.new()
	_inspect_passive.add_theme_font_override("font", _font)
	_inspect_passive.add_theme_font_size_override("font_size", 23)
	_inspect_passive.add_theme_color_override("font_color", Color(0.88, 0.91, 0.84))
	_inspect_passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_passive.position = Vector2(258, 66)
	_inspect_passive.size = Vector2(614, 62)
	insp_panel.add_child(_inspect_passive)

	_inspect_duo_row = HBoxContainer.new()
	_inspect_duo_row.position = Vector2(258, 128)
	_inspect_duo_row.size = Vector2(614, 38)
	_inspect_duo_row.add_theme_constant_override("separation", 8)
	insp_panel.add_child(_inspect_duo_row)

	# 6-Face Custom Ability Die Grid (3x2 big visual tiles: Icon + Value + Keyword Micro-Icon)
	_inspect_faces_grid = GridContainer.new()
	_inspect_faces_grid.columns = 3
	_inspect_faces_grid.position = Vector2(20, 184)
	_inspect_faces_grid.size = Vector2(852, 310)
	_inspect_faces_grid.add_theme_constant_override("h_separation", 15)
	_inspect_faces_grid.add_theme_constant_override("v_separation", 14)
	insp_panel.add_child(_inspect_faces_grid)

	# Right Bottom Bar: Ascension/Daily Panel + Flush-Height Descend Button (exact y=900, h=138!)
	var asc_panel := Panel.new()
	asc_panel.position = Vector2(980, 900)
	asc_panel.size = Vector2(464, 138)
	add_child(asc_panel)

	_asc_ico = TextureRect.new()
	_asc_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_asc_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_asc_ico.texture = _tex(RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png"))
	_asc_ico.position = Vector2(68, 16)
	_asc_ico.size = Vector2(44, 44)
	asc_panel.add_child(_asc_ico)

	_btn_asc_m = _make_icon_btn(_tex("res://assets/ui/rpg_systems/classes_stats/btn_stat_minus.png"), Vector2(130, 16), Vector2(44, 44), "lower ascension")
	_btn_asc_m.pressed.connect(func() -> void:
		if _ascension <= 0:
			_flash_asc_limit("already at minimum ascension (0).")
			return
		AudioManager.play_sfx("click", 0.05)
		_ascension = maxi(0, _ascension - 1)
		_refresh_ascension()
	)
	asc_panel.add_child(_btn_asc_m)

	_asc_lbl = _make_lbl("asc 0/0", Vector2(182, 18), Vector2(154, 40), 28, Color(0.96, 0.82, 0.48))
	_asc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	asc_panel.add_child(_asc_lbl)

	_btn_asc_p = _make_icon_btn(_tex("res://assets/ui/rpg_systems/classes_stats/btn_stat_plus.png"), Vector2(344, 16), Vector2(44, 44), "raise ascension")
	_btn_asc_p.pressed.connect(func() -> void:
		if _ascension >= _max_asc:
			if _max_asc < 20:
				_flash_asc_limit("win a run on asc %d to unlock asc %d." % [_max_asc, _max_asc + 1])
			else:
				_flash_asc_limit("already at max ascension (20).")
			return
		AudioManager.play_sfx("click", 0.05)
		_ascension = mini(_max_asc, _ascension + 1)
		_refresh_ascension()
	)
	asc_panel.add_child(_btn_asc_p)

	_asc_tip_lbl = Label.new()
	_asc_tip_lbl.add_theme_font_override("font", _font)
	_asc_tip_lbl.add_theme_font_size_override("font_size", 20)
	_asc_tip_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
	_asc_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_asc_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_asc_tip_lbl.clip_text = true
	_asc_tip_lbl.position = Vector2(18, 68)
	_asc_tip_lbl.size = Vector2(428, 64)
	asc_panel.add_child(_asc_tip_lbl)

	_btn_go = _make_pill_btn("descend", _tex(RogueliteCatalog.ui_icon_res("icon_play_emblem", "ui/controls/icons/icon_play.png")), Vector2(1460, 900), Vector2(412, 138), "begin run with selected 3 heroes", 36)
	_btn_go_lbl = _btn_go.get_meta("_lbl")
	_btn_go.pressed.connect(func() -> void:
		if _selected.size() != 3:
			return
		AudioManager.play_sfx("nat20", 0.05)
		visible = false
		start_run_requested.emit(_selected.duplicate(), 0 if _is_daily else _ascension, _is_daily)
	)
	add_child(_btn_go)


func _refresh_all() -> void:
	_mode_std_btn.modulate = Color(1.15, 1.08, 0.92, 1.0) if not _is_daily else Color(0.72, 0.72, 0.76, 0.85)
	_mode_daily_btn.modulate = Color(1.15, 1.08, 0.92, 1.0) if _is_daily else Color(0.72, 0.72, 0.76, 0.85)
	if _is_daily:
		var mod_d: Dictionary = _daily_info.get("modifier", {})
		_daily_badge_lbl.text = "%s  -  %s" % [str(_daily_info.get("date", "")), str(mod_d.get("name", "")).to_lower()]
		_daily_badge_lbl.tooltip_text = str(mod_d.get("desc", "")).to_lower()
	else:
		_daily_badge_lbl.text = ""
	_refresh_role_btns()
	_refresh_roster()
	_refresh_squad()
	_refresh_inspector()
	_refresh_ascension()
	if _btn_go != null:
		var ready_3: bool = (_selected.size() == 3)
		_btn_go.disabled = not ready_3
		_btn_go.modulate = Color.WHITE if ready_3 else Color(0.55, 0.55, 0.60, 0.65)
		if _btn_go_lbl != null:
			_btn_go_lbl.text = "descend" if ready_3 else ("pick 3 heroes" if _selected.is_empty() else ("pick %d more" % (3 - _selected.size())))


func _refresh_role_btns() -> void:
	for r in ROLES:
		var rid: String = str(r["id"])
		if rid == _role_filter and _role_lbl != null:
			_role_lbl.text = "filter: " + str(r["tip"])
		var b: TextureButton = _role_btns[rid]
		b.modulate = Color(1.18, 1.08, 0.85, 1.0) if (rid == _role_filter) else Color(0.72, 0.72, 0.78, 0.85)


func _refresh_roster() -> void:
	for c in _roster_grid.get_children():
		c.queue_free()
	var heroes: Dictionary = RogueliteCatalog.get_heroes()
	# Precompute unselected heroes that complete a Duo Synergy with the currently selected squad!
	var duo_matches: Dictionary = {}
	for sel_id in _selected:
		for d in RogueliteCatalog.duos_for_hero(sel_id):
			var pid: String = str(d["partner_id"])
			if not _selected.has(pid):
				duo_matches[pid] = d

	for hid in RogueliteCatalog.HERO_ORDER:
		var h: Dictionary = heroes[hid]
		if _role_filter != "all" and str(h["role"]) != _role_filter:
			continue
		var is_sel: bool = _selected.has(hid)
		var is_duo_match: bool = duo_matches.has(hid)
		var card := Button.new()
		card.custom_minimum_size = Vector2(162, 152)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tip_s: String = "%s (%s) - hp %d" % [str(h["name"]).to_lower(), str(h["role"]), int(h["hp_max"])]
		if is_duo_match:
			var dm: Dictionary = duo_matches[hid]
			tip_s += "\nduo: %s - %s" % [str(dm["name"]).to_lower(), str(dm["desc"]).to_lower()]
		card.tooltip_text = tip_s
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.13, 0.08, 0.96) if is_sel else (Color(0.08, 0.18, 0.22, 0.98) if is_duo_match else Color(0.08, 0.08, 0.11, 0.94))
		sb.border_color = Color(0.96, 0.78, 0.36) if is_sel else (Color(0.46, 0.96, 1.0) if is_duo_match else Color(0.42, 0.36, 0.26))
		sb.set_border_width_all(4 if is_duo_match else (3 if is_sel else 2))
		sb.set_corner_radius_all(6)
		if is_duo_match:
			sb.shadow_color = Color(0.32, 0.92, 1.0, 0.78)
			sb.shadow_size = 14
		card.add_theme_stylebox_override("normal", sb)
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.border_color = Color(1.0, 0.90, 0.56)
		card.add_theme_stylebox_override("hover", sb_h)
		card.add_theme_stylebox_override("pressed", sb_h)
		if is_duo_match:
			var glow_tw := card.create_tween().set_loops()
			glow_tw.tween_property(card, "modulate", Color(1.22, 1.24, 1.28, 1.0), 0.75).set_trans(Tween.TRANS_SINE)
			glow_tw.tween_property(card, "modulate", Color(0.96, 1.02, 1.06, 1.0), 0.75).set_trans(Tween.TRANS_SINE)

		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(hid, "smile" if is_sel else "calm"))
		pt.position = Vector2(6, 6)
		pt.size = Vector2(150, 108)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pt)

		if is_duo_match:
			var dbadge := TextureRect.new()
			dbadge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dbadge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			dbadge.texture = _tex(RogueliteCatalog.ui_icon_res("icon_duo_synergy", "ui/icons_extra/status_stats/status_inspired.png"))
			dbadge.position = Vector2(124, 8)
			dbadge.size = Vector2(30, 30)
			dbadge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(dbadge)

		var nm := _make_lbl(str(h["name"]).split(",")[0], Vector2(4, 116), Vector2(154, 30), 20, Color(0.98, 0.88, 0.56) if is_sel else (Color(0.68, 0.98, 1.0) if is_duo_match else Color(0.92, 0.88, 0.80)))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)

		var cap_id: String = hid
		card.mouse_entered.connect(func() -> void:
			_inspected_id = cap_id
			_refresh_inspector()
		)
		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_inspected_id = cap_id
			if _selected.has(cap_id):
				_selected.erase(cap_id)
			else:
				if _selected.size() >= 3:
					_selected.remove_at(0)
				_selected.append(cap_id)
				AudioManager.play_hero_voice(cap_id, "select", true)
			_refresh_all()
		)
		_roster_grid.add_child(card)


func _refresh_squad() -> void:
	for c in _squad_row.get_children():
		c.queue_free()
	for c in _duo_row.get_children():
		c.queue_free()
	var heroes: Dictionary = RogueliteCatalog.get_heroes()
	for i in range(3):
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(274, 166)
		_squad_row.add_child(slot)
		if i < _selected.size():
			var hid: String = _selected[i]
			var h: Dictionary = heroes[hid]
			slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			slot.tooltip_text = "click to remove %s" % str(h["name"]).split(",")[0].to_lower()
			var rm_btn := Button.new()
			rm_btn.flat = true
			rm_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
			rm_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var cap_rm_id: String = hid
			rm_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("click", 0.05)
				_selected.erase(cap_rm_id)
				_refresh_all()
			)
			slot.add_child(rm_btn)
			var pt := TextureRect.new()
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture = _tex(RogueliteCatalog.portrait_res(hid, "calm"))
			pt.position = Vector2(10, 12)
			pt.size = Vector2(124, 94)
			pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(pt)

			var short_nm: String = str(h["name"]).split(",")[0].replace("Empress ", "").replace("Doctor ", "dr. ").replace("Sister ", "").replace("Master ", "")
			var nm := _make_lbl(short_nm, Vector2(140, 12), Vector2(126, 30), 23, Color(0.96, 0.84, 0.48))
			nm.clip_text = true
			nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(nm)

			var hp_l := RichTextLabel.new()
			hp_l.position = Vector2(140, 44)
			hp_l.size = Vector2(126, 32)
			hp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			RogueliteCatalog.populate_icon_richtext(hp_l, "hp %d" % int(h["hp_max"]), _tex_loader, _font, 21, Color(0.96, 0.50, 0.48), 22, HORIZONTAL_ALIGNMENT_LEFT)
			slot.add_child(hp_l)

			var rl := _make_lbl(str(h["role"]), Vector2(140, 78), Vector2(122, 28), 19, Color(0.76, 0.84, 0.88))
			rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(rl)

			# Mini 6-face icon strip at bottom of squad card (6x36 + 5x7 = 251 centered in 274!)
			var strip := HBoxContainer.new()
			strip.position = Vector2(12, 120)
			strip.size = Vector2(250, 36)
			strip.alignment = BoxContainer.ALIGNMENT_CENTER
			strip.add_theme_constant_override("separation", 6)
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(strip)
			for f in h["faces"]:
				var fi := TextureRect.new()
				fi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				fi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				fi.custom_minimum_size = Vector2(34, 34)
				fi.texture = _tex(RogueliteCatalog.icon_res(str(f["icon"])))
				fi.tooltip_text = str(f["label"]).to_lower()
				fi.mouse_filter = Control.MOUSE_FILTER_IGNORE
				strip.add_child(fi)

	# Duo Synergy Badges (or live partner hint for currently selected heroes!)
	var duos: Array = RogueliteCatalog.active_duos_for_squad(_selected)
	if duos.is_empty():
		var suggested: Array[String] = []
		for sel_id in _selected:
			for d in RogueliteCatalog.duos_for_hero(sel_id):
				var pid: String = str(d["partner_id"])
				if not _selected.has(pid) and heroes.has(pid):
					var pnm: String = str(heroes[pid]["name"]).split(",")[0].to_lower()
					if not suggested.has(pnm):
						suggested.append(pnm)
		if not suggested.is_empty():
			var di_h := TextureRect.new()
			di_h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			di_h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			di_h.custom_minimum_size = Vector2(32, 32)
			di_h.texture = _tex(RogueliteCatalog.ui_icon_res("icon_duo_synergy", "ui/icons_extra/status_stats/status_inspired.png"))
			_duo_row.add_child(di_h)
			var hl := _make_lbl(", ".join(suggested), Vector2.ZERO, Vector2(780, 36), 22, Color(0.56, 0.90, 0.98))
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			hl.clip_text = true
			_duo_row.add_child(hl)
	else:
		for d in duos:
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			hb.tooltip_text = str(d["desc"]).to_lower()
			var di := TextureRect.new()
			di.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			di.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			di.custom_minimum_size = Vector2(34, 34)
			di.texture = _tex(RogueliteCatalog.ui_icon_res("icon_duo_synergy", "ui/icons_extra/status_stats/status_inspired.png"))
			hb.add_child(di)
			var dl := _make_lbl(str(d["name"]), Vector2.ZERO, Vector2(260, 36), 23, Color(0.98, 0.84, 0.42))
			dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			hb.add_child(dl)
			_duo_row.add_child(hb)


func _refresh_inspector() -> void:
	for c in _inspect_faces_grid.get_children():
		c.queue_free()
	var heroes: Dictionary = RogueliteCatalog.get_heroes()
	var h: Dictionary = heroes.get(_inspected_id, heroes["mc_default"])
	_inspect_portrait.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), "talking"))
	_inspect_name.text = str(h["name"]).to_lower()
	_inspect_hp.text = str(int(h["hp_max"]))
	var pas: Dictionary = h["passive"]
	_inspect_passive.text = str(pas["desc"]).to_lower()

	for c in _inspect_duo_row.get_children():
		c.queue_free()
	var h_duos: Array = RogueliteCatalog.duos_for_hero(str(h["id"]))
	if not h_duos.is_empty():
		var pnames: Array[String] = []
		var tips: Array[String] = []
		for hd in h_duos:
			var pid: String = str(hd["partner_id"])
			var pnm: String = str(heroes.get(pid, {}).get("name", pid)).split(",")[0].to_lower()
			if not pnames.has(pnm):
				pnames.append(pnm)
			tips.append("%s (%s): %s" % [pnm, str(hd["name"]).to_lower(), str(hd["desc"]).to_lower()])
		var dic := TextureRect.new()
		dic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dic.custom_minimum_size = Vector2(28, 28)
		dic.texture = _tex(RogueliteCatalog.ui_icon_res("icon_duo_synergy", "ui/icons_extra/status_stats/status_inspired.png"))
		_inspect_duo_row.add_child(dic)
		var dl := _make_lbl("+ " + ", ".join(pnames), Vector2.ZERO, Vector2(560, 34), 22, Color(0.56, 0.90, 0.98))
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dl.tooltip_text = "\n".join(tips)
		_inspect_duo_row.add_child(dl)

	for f in h["faces"]:
		var card := Panel.new()
		card.custom_minimum_size = Vector2(274, 146)
		card.tooltip_text = "%s (%s)%s" % [str(f["label"]).to_lower(), str(f["target"]).replace("_", " "), (" [" + str(f["keyword"]) + "]") if not str(f.get("keyword", "")).is_empty() else ""]
		_inspect_faces_grid.add_child(card)

		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex(RogueliteCatalog.icon_res(str(f["icon"])))
		ico.position = Vector2(20, 30)
		ico.size = Vector2(86, 86)
		card.add_child(ico)

		var fkind: String = str(f["kind"])
		var val_s: String = "-" if (int(f["value"]) <= 0 or fkind == "copy_die") else str(int(f["value"]))
		var vl := _make_lbl(val_s, Vector2(122, 22), Vector2(106, 52), 48, Color(0.98, 0.86, 0.48))
		vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card.add_child(vl)

		var kw: String = str(f.get("keyword", ""))
		if kw in ["cantrip", "vampiric", "cleave"]:
			var kw_ic := TextureRect.new()
			kw_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			kw_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			kw_ic.texture = _tex("res://assets/ui/roguelite/icon_%s.png" % kw)
			kw_ic.position = Vector2(226, 12)
			kw_ic.size = Vector2(36, 36)
			kw_ic.tooltip_text = kw
			card.add_child(kw_ic)
		var sl := _make_lbl(fkind.replace("_", " "), Vector2(122, 78), Vector2(140, 48), 25, Color(0.90, 0.88, 0.82))
		sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(sl)


func _refresh_ascension() -> void:
	_btn_asc_m.visible = not _is_daily
	_btn_asc_p.visible = not _is_daily
	if _is_daily:
		_asc_ico.texture = _tex(RogueliteCatalog.ui_icon_res("icon_daily_eclipse", "ui/icons_extra/factions_twists/twist_blood_moon.png"))
		_asc_ico.position = Vector2(22, 16)
		_asc_lbl.position = Vector2(78, 18)
		_asc_lbl.size = Vector2(364, 40)
		_asc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_asc_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48))
		_asc_lbl.text = str(_daily_info.get("modifier", {}).get("name", "daily eclipse")).to_lower()
		_asc_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_asc_tip_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
		_asc_tip_lbl.text = str(_daily_info.get("modifier", {}).get("desc", "daily eclipse rules")).to_lower()
	else:
		_asc_ico.texture = _tex(RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png"))
		_asc_ico.position = Vector2(68, 16)
		_asc_lbl.position = Vector2(182, 18)
		_asc_lbl.size = Vector2(154, 40)
		_asc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_asc_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48))
		_asc_lbl.text = "asc %d/%d" % [_ascension, _max_asc]
		_asc_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_asc_tip_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
		_asc_tip_lbl.text = str(RogueliteCatalog.ASCENSION_RULES[_ascension]).to_lower()
		var can_m: bool = (_ascension > 0)
		var can_p: bool = (_ascension < _max_asc)
		_btn_asc_m.modulate = Color.WHITE if can_m else Color(0.50, 0.50, 0.55, 0.55)
		_btn_asc_p.modulate = Color.WHITE if can_p else Color(0.50, 0.50, 0.55, 0.55)
		_btn_asc_m.tooltip_text = "lower ascension" if can_m else "already at asc 0"
		_btn_asc_p.tooltip_text = "raise ascension" if can_p else (("locked - win asc %d to unlock asc %d" % [_max_asc, _max_asc + 1]) if _max_asc < 20 else "max ascension reached")


func _flash_asc_limit(reason: String) -> void:
	AudioManager.play_sfx("nat1", 0.04)
	_asc_lbl.add_theme_color_override("font_color", Color(0.98, 0.42, 0.40))
	_asc_tip_lbl.add_theme_color_override("font_color", Color(0.98, 0.56, 0.48))
	_asc_tip_lbl.text = reason.to_lower()
	var base_x: float = 182.0
	var tw := create_tween()
	tw.tween_property(_asc_lbl, "position:x", base_x - 5.0, 0.04)
	tw.tween_property(_asc_lbl, "position:x", base_x + 5.0, 0.04)
	tw.tween_property(_asc_lbl, "position:x", base_x, 0.04)
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void:
		if not _is_daily:
			_refresh_ascension()
	)


func _make_lbl(txt: String, pos: Vector2, sz: Vector2, fsz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", col)
	l.text = txt.to_lower()
	l.position = pos
	l.size = sz
	return l


func _make_icon_btn(tex: Texture2D, pos: Vector2, sz: Vector2, tip: String) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_xs_square_64x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_xs_square_64x64.png")
	b.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_xs_square_64x64.png")
	b.position = pos
	b.size = sz
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = tex
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 8
	ico.offset_right = -8
	ico.offset_top = 8
	ico.offset_bottom = -8
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)
	return b


func _make_pill_btn(txt: String, ico_tex: Texture2D, pos: Vector2, sz: Vector2, tip: String, fsz: int = 23) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.position = pos
	b.size = sz
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 12
	hb.offset_right = -12
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	if ico_tex != null:
		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = ico_tex
		ico.custom_minimum_size = Vector2(32, 32)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)
	b.set_meta("_lbl", l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77)))
	return b
