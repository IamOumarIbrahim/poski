class_name CharacterCreatorOverlay
extends Control

## Dark Gothic Character Creator for POSKI:
## Customize protagonist & dragon name, choose among 6 Classes with custom crests,
## allocate 6 D&D ability scores (Standard Array or 4d6-drop-lowest), and select Game Mode.

signal chronicle_requested(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary)
signal back_requested()

const CLASSES := [
	{"id": "oathspeaker",  "name": "Oathspeaker",  "icon": "res://assets/ui/rpg_systems/classes_stats/class_oathspeaker.png",  "desc": "Silver-tongued paladin of broken vows. High CHA & WIS."},
	{"id": "arcanist",     "name": "Arcanist",     "icon": "res://assets/ui/rpg_systems/classes_stats/class_arcanist.png",     "desc": "Scholar of forbidden sigils & academy wards. High INT."},
	{"id": "shadowblade",  "name": "Shadowblade",  "icon": "res://assets/ui/rpg_systems/classes_stats/class_shadowblade.png",  "desc": "Rooftop infiltrator & lockbreaker. High DEX & Stealth."},
	{"id": "alchemist",    "name": "Alchemist",    "icon": "res://assets/ui/rpg_systems/classes_stats/class_alchemist.png",    "desc": "Brewmaster of volatile tonics & antidotes. High INT & CON."},
	{"id": "vanguard",     "name": "Vanguard",     "icon": "res://assets/ui/rpg_systems/classes_stats/class_vanguard.png",     "desc": "Ironclad sentinel who breaks sieges. High STR & CON."},
	{"id": "crow_touched", "name": "Crow-Touched", "icon": "res://assets/ui/rpg_systems/classes_stats/class_crow_touched.png", "desc": "Omen-seer whispered to by ravens. High WIS & CHA."},
]

const STATS := ["STR", "DEX", "CON", "INT", "WIS", "CHA"]
const STAT_ICONS := {
	"STR": "res://assets/ui/rpg_systems/classes_stats/stat_str.png",
	"DEX": "res://assets/ui/rpg_systems/classes_stats/stat_dex.png",
	"CON": "res://assets/ui/rpg_systems/classes_stats/stat_con.png",
	"INT": "res://assets/ui/rpg_systems/classes_stats/stat_int.png",
	"WIS": "res://assets/ui/rpg_systems/classes_stats/stat_wis.png",
	"CHA": "res://assets/ui/rpg_systems/classes_stats/stat_cha.png",
}

const MODES := [
	{"id": "chronicle", "label": "4-ACT CHRONICLE (16 NIGHTS)"},
	{"id": "ironman",   "label": "ECLIPSE IRONMAN (HARDER)"},
]

var selected_class_id: String = "oathspeaker"
var selected_mode: String = "chronicle"
var abilities: Dictionary = {"STR": 10, "DEX": 12, "CON": 13, "INT": 14, "WIS": 12, "CHA": 15}
var point_budget: int = 80

var _font: Font
var _tex_loader: Callable
var _name_edit: LineEdit
var _dragon_edit: LineEdit
var _class_desc_lbl: Label
var _mode_desc_lbl: Label
var _class_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _stat_val_lbls: Dictionary = {}
var _stat_mod_lbls: Dictionary = {}
var _points_lbl: Label

# Hold-to-repeat state for +/- buttons
var _hold_stat: String = ""
var _hold_delta: int = 0
var _hold_timer: float = 0.0
var _hold_repeating: bool = false
var _limit_tw: Tween


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_stop_hold()


func _process(delta: float) -> void:
	if not visible or _hold_stat.is_empty():
		return
	_hold_timer -= delta
	if _hold_timer <= 0.0:
		_hold_repeating = true
		_hold_timer = 0.085
		var changed: bool = _adjust_stat(_hold_stat, _hold_delta, true)
		if not changed:
			_stop_hold()


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_select_class("oathspeaker")
	_select_mode("chronicle")
	_refresh_stats_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	# Backdrop (dedicated Dark Gothic Pixel Art Class Select sanctum)
	var bg := TextureRect.new()
	bg.texture = _tex("res://assets/key_art/mc_class_select_backdrop.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.85, 0.85, 0.88, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.08, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	# Title Header
	var title := Label.new()
	title.text = "forge your chronicle"
	title.position = Vector2(0, 34)
	title.size = Vector2(1920, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	add_child(title)

	# Left Panel: Portrait + Identity + Mode
	var left_panel := Panel.new()
	left_panel.position = Vector2(90, 120)
	left_panel.size = Vector2(460, 820)
	add_child(left_panel)

	var portrait := TextureRect.new()
	portrait.texture = _tex("res://assets/portraits/mc_default/framed/calm.png")
	portrait.position = Vector2(40, 24)
	portrait.size = Vector2(380, 248)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_panel.add_child(portrait)

	_add_label(left_panel, "protagonist name", Vector2(36, 290), 24, Color(0.90, 0.76, 0.45))
	_name_edit = _make_line_edit("kaelia", Vector2(36, 322), Vector2(388, 48))
	left_panel.add_child(_name_edit)

	_add_label(left_panel, "dragon familiar", Vector2(36, 390), 24, Color(0.90, 0.76, 0.45))
	_dragon_edit = _make_line_edit("cinder", Vector2(36, 422), Vector2(388, 48))
	left_panel.add_child(_dragon_edit)

	_add_label(left_panel, "chronicle mode", Vector2(36, 496), 24, Color(0.90, 0.76, 0.45))
	for i in range(MODES.size()):
		var m: Dictionary = MODES[i]
		var m_id: String = str(m["id"])
		var btn := _make_btn(str(m["label"]).to_lower(), Vector2(36, 536 + i * 74), Vector2(388, 60), 22)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_select_mode(m_id)
		)
		left_panel.add_child(btn)
		_mode_btns[m_id] = btn

	_mode_desc_lbl = Label.new()
	_mode_desc_lbl.position = Vector2(36, 694)
	_mode_desc_lbl.size = Vector2(388, 96)
	_mode_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_desc_lbl.add_theme_font_override("font", _font)
	_mode_desc_lbl.add_theme_font_size_override("font_size", 20)
	_mode_desc_lbl.add_theme_color_override("font_color", Color(0.80, 0.78, 0.72))
	left_panel.add_child(_mode_desc_lbl)

	# Center Panel: 6 Classes Grid
	var mid_panel := Panel.new()
	mid_panel.position = Vector2(580, 120)
	mid_panel.size = Vector2(680, 820)
	add_child(mid_panel)

	_add_label(mid_panel, "choose your calling", Vector2(30, 22), 30, Color(0.95, 0.80, 0.46))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(30, 74)
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	mid_panel.add_child(grid)

	for c in CLASSES:
		var cid: String = str(c["id"])
		var card := Button.new()
		card.custom_minimum_size = Vector2(300, 180)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var hbox := HBoxContainer.new()
		hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox.offset_left = 14
		hbox.offset_right = -14
		hbox.add_theme_constant_override("separation", 14)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(hbox)

		var icon := TextureRect.new()
		icon.texture = _tex(str(c["icon"]))
		icon.custom_minimum_size = Vector2(92, 92)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(icon)

		var lbl := Label.new()
		lbl.text = str(c["name"]).to_lower()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", _font)
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.74))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(lbl)

		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_select_class(cid)
		)
		grid.add_child(card)
		_class_btns[cid] = card

	_class_desc_lbl = Label.new()
	_class_desc_lbl.position = Vector2(32, 676)
	_class_desc_lbl.size = Vector2(616, 120)
	_class_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_class_desc_lbl.add_theme_font_override("font", _font)
	_class_desc_lbl.add_theme_font_size_override("font_size", 24)
	_class_desc_lbl.add_theme_color_override("font_color", Color(0.90, 0.85, 0.75))
	mid_panel.add_child(_class_desc_lbl)

	# Right Panel: 6 D&D Ability Scores
	var right_panel := Panel.new()
	right_panel.position = Vector2(1290, 120)
	right_panel.size = Vector2(540, 820)
	add_child(right_panel)

	_add_label(right_panel, "ability scores", Vector2(30, 22), 30, Color(0.95, 0.80, 0.46))

	_points_lbl = _add_label(right_panel, "points left: 4", Vector2(30, 62), 22, Color(0.75, 0.78, 0.84))

	for i in range(STATS.size()):
		var st: String = STATS[i]
		var y: float = 110.0 + i * 94.0

		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex(str(STAT_ICONS[st]))
		ico.position = Vector2(30, y)
		ico.size = Vector2(64, 64)
		right_panel.add_child(ico)

		_add_label(right_panel, st.to_lower(), Vector2(110, y + 16), 30, Color(0.95, 0.86, 0.68))

		var minus_btn := TextureButton.new()
		minus_btn.ignore_texture_size = true
		minus_btn.stretch_mode = TextureButton.STRETCH_SCALE
		minus_btn.texture_normal = _tex("res://assets/ui/rpg_systems/classes_stats/btn_stat_minus.png")
		minus_btn.position = Vector2(215, y + 10)
		minus_btn.size = Vector2(46, 46)
		minus_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		minus_btn.button_down.connect(func() -> void: _start_hold(st, -1))
		minus_btn.button_up.connect(_stop_hold)
		minus_btn.mouse_exited.connect(_stop_hold)
		right_panel.add_child(minus_btn)

		var val_lbl := Label.new()
		val_lbl.position = Vector2(272, y + 14)
		val_lbl.size = Vector2(60, 42)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_lbl.add_theme_font_override("font", _font)
		val_lbl.add_theme_font_size_override("font_size", 32)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
		right_panel.add_child(val_lbl)
		_stat_val_lbls[st] = val_lbl

		var plus_btn := TextureButton.new()
		plus_btn.ignore_texture_size = true
		plus_btn.stretch_mode = TextureButton.STRETCH_SCALE
		plus_btn.texture_normal = _tex("res://assets/ui/rpg_systems/classes_stats/btn_stat_plus.png")
		plus_btn.position = Vector2(342, y + 10)
		plus_btn.size = Vector2(46, 46)
		plus_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		plus_btn.button_down.connect(func() -> void: _start_hold(st, 1))
		plus_btn.button_up.connect(_stop_hold)
		plus_btn.mouse_exited.connect(_stop_hold)
		right_panel.add_child(plus_btn)

		var mod_lbl := Label.new()
		mod_lbl.position = Vector2(414, y + 16)
		mod_lbl.size = Vector2(90, 42)
		mod_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mod_lbl.add_theme_font_override("font", _font)
		mod_lbl.add_theme_font_size_override("font_size", 28)
		mod_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.62))
		right_panel.add_child(mod_lbl)
		_stat_mod_lbls[st] = mod_lbl

	var btn_std := _make_btn("standard array", Vector2(30, 695), Vector2(230, 56), 22)
	btn_std.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		abilities = {"STR": 10, "DEX": 12, "CON": 13, "INT": 14, "WIS": 8, "CHA": 15}
		point_budget = 80
		_refresh_stats_ui()
	)
	right_panel.add_child(btn_std)

	var btn_roll := _make_btn("roll 4d6", Vector2(280, 695), Vector2(230, 56), 22)
	btn_roll.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.08)
		_roll_4d6_local()
	)
	right_panel.add_child(btn_roll)

	# Bottom Action Bar
	var btn_back := _make_btn("back to title", Vector2(90, 976), Vector2(280, 68), 28)
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		back_requested.emit()
	)
	add_child(btn_back)

	var btn_go := _make_btn("begin chronicle", Vector2(1430, 976), Vector2(400, 68), 30)
	btn_go.pressed.connect(func() -> void:
		AudioManager.play_sfx("nat20", 0.04)
		var pname: String = _name_edit.text.strip_edges()
		if pname.is_empty():
			pname = "Kaelia"
		var dname: String = _dragon_edit.text.strip_edges()
		if dname.is_empty():
			dname = "Cinder"
		chronicle_requested.emit(pname, dname, selected_class_id, selected_mode, abilities.duplicate())
	)
	add_child(btn_go)


func _roll_4d6_local() -> void:
	var rolled_total: int = 0
	for st in STATS:
		var rolls: Array[int] = [randi_range(1, 6), randi_range(1, 6), randi_range(1, 6), randi_range(1, 6)]
		rolls.sort()
		var val: int = rolls[1] + rolls[2] + rolls[3]
		abilities[st] = val
		rolled_total += val
	point_budget = maxi(72, rolled_total)
	_refresh_stats_ui()


func _start_hold(st: String, delta_val: int) -> void:
	_hold_stat = st
	_hold_delta = delta_val
	_hold_repeating = false
	_hold_timer = 0.30
	var changed: bool = _adjust_stat(st, delta_val, false)
	if not changed:
		_stop_hold()


func _stop_hold() -> void:
	_hold_stat = ""
	_hold_delta = 0
	_hold_repeating = false


func _total_spent() -> int:
	var total: int = 0
	for st in STATS:
		total += int(abilities[st])
	return total


func _adjust_stat(st: String, delta_val: int, is_repeat: bool) -> bool:
	var cur: int = int(abilities[st])
	var remaining: int = point_budget - _total_spent()
	if delta_val > 0:
		if cur >= 18 or remaining <= 0:
			_play_limit_feedback(st)
			return false
		abilities[st] = cur + 1
	else:
		if cur <= 6:
			_play_limit_feedback(st)
			return false
		abilities[st] = cur - 1
	AudioManager.play_sfx("click", 0.04 if is_repeat else 0.08)
	_refresh_stats_ui()
	return true


func _play_limit_feedback(st: String) -> void:
	AudioManager.play_sfx("nat1", 0.03)
	var lbl: Label = _stat_val_lbls[st]
	lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.30))
	_points_lbl.add_theme_color_override("font_color", Color(1.0, 0.38, 0.32))
	if _limit_tw != null:
		_limit_tw.kill()
	_limit_tw = create_tween()
	_limit_tw.tween_interval(0.22)
	_limit_tw.tween_callback(func() -> void:
		for k in _stat_val_lbls.keys():
			(_stat_val_lbls[k] as Label).add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
		_refresh_stats_ui()
	)


func _select_class(cid: String) -> void:
	selected_class_id = cid
	for k in _class_btns.keys():
		var b: Button = _class_btns[k]
		b.modulate = Color(1.18, 1.05, 0.78, 1.0) if k == cid else Color(0.75, 0.75, 0.80, 1.0)
	var cls_meta: Dictionary = PoskiCatalog.CLASSES.get(cid, {})
	if not cls_meta.is_empty():
		var pw: Dictionary = cls_meta.get("power", {})
		_class_desc_lbl.text = ("%s: %s\npassive: %s" % [
			str(pw.get("name", "")),
			str(pw.get("desc", "")),
			str(cls_meta.get("passive_desc", "")),
		]).to_lower()
		return
	for c in CLASSES:
		if str(c["id"]) == cid:
			_class_desc_lbl.text = str(c["name"]).to_lower() + " - " + str(c["desc"]).to_lower()
			break


func _select_mode(mid: String) -> void:
	selected_mode = mid
	for k in _mode_btns.keys():
		var b: TextureButton = _mode_btns[k]
		b.modulate = Color(1.2, 1.08, 0.82, 1.0) if k == mid else Color(0.72, 0.72, 0.76, 1.0)
	if _mode_desc_lbl != null:
		if mid == "ironman":
			_mode_desc_lbl.text = "harsher midnight threat penalties, faster rest escalation, and unforgiving boss rounds."
		else:
			_mode_desc_lbl.text = "4 acts, 16 nights, 4 multi-round boss showdowns, and full party & relic progression."


func _refresh_stats_ui() -> void:
	var total: int = 0
	for st in STATS:
		var v: int = int(abilities[st])
		total += v
		var m: int = int(floor(float(v - 10) / 2.0))
		(_stat_val_lbls[st] as Label).text = str(v)
		var ml: Label = _stat_mod_lbls[st]
		ml.text = ("+%d" % m) if m >= 0 else str(m)
		ml.add_theme_color_override("font_color", Color(0.55, 0.92, 0.62) if m >= 0 else Color(0.95, 0.45, 0.45))
	var remaining: int = point_budget - total
	_points_lbl.text = "points left: %d  (total %d / %d)" % [remaining, total, point_budget]
	_points_lbl.add_theme_color_override("font_color", Color(0.95, 0.52, 0.38) if remaining <= 0 else Color(0.75, 0.84, 0.90))


func _add_label(parent: Node, text_val: String, pos: Vector2, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text_val.to_lower()
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _make_line_edit(default_val: String, pos: Vector2, sz: Vector2) -> LineEdit:
	var le := LineEdit.new()
	le.text = default_val
	le.max_length = 24
	le.position = pos
	le.size = sz
	le.add_theme_font_override("font", _font)
	le.add_theme_font_size_override("font_size", 26)
	return le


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
		AudioManager.play_sfx("hover", 0.06)
		lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04))
	)
	btn.mouse_exited.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	)
	return btn
