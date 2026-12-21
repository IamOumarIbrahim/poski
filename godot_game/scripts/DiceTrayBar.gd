class_name DiceTrayBar
extends Panel

## Nightly Gothic Fate Dice Tray:
## Displays rolled d6 dice (select with click or keys 1-6), Push Resolve, Class Signature Power,
## up to 3 Active Companion Dice Powers, and End Night / Resolve Boss Round button.

signal die_selected(die_idx: int)
signal push_resolve_requested(die_idx: int)
signal class_power_requested(die_idx: int)
signal companion_power_requested(companion_id: String, die_idx: int)
signal end_night_requested(preserve_die_idx: int)

var _font: Font
var _tex_loader: Callable
var _dice_row: HBoxContainer
var _powers_row: HBoxContainer
var _btn_end_night: TextureButton
var _end_lbl: Label
var _selected_idx: int = -1
var _state: Dictionary = {}


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	position = Vector2(360, 732)
	size = Vector2(1200, 76)
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	_dice_row = HBoxContainer.new()
	_dice_row.position = Vector2(12, 10)
	_dice_row.size = Vector2(372, 56)
	_dice_row.add_theme_constant_override("separation", 6)
	add_child(_dice_row)

	var sep := ColorRect.new()
	sep.color = Color(0.62, 0.48, 0.24, 0.65)
	sep.position = Vector2(392, 12)
	sep.size = Vector2(2, 52)
	add_child(sep)

	_powers_row = HBoxContainer.new()
	_powers_row.position = Vector2(404, 12)
	_powers_row.size = Vector2(598, 52)
	_powers_row.add_theme_constant_override("separation", 6)
	add_child(_powers_row)

	_btn_end_night = TextureButton.new()
	_btn_end_night.position = Vector2(1012, 12)
	_btn_end_night.size = Vector2(174, 52)
	_btn_end_night.ignore_texture_size = true
	_btn_end_night.stretch_mode = TextureButton.STRETCH_SCALE
	_btn_end_night.texture_normal = _tex("res://assets/ui/buttons/btn_dark_sm_pill_150x52.png")
	_btn_end_night.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_sm_pill_150x52.png")
	_btn_end_night.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_sm_pill_150x52.png")
	_btn_end_night.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_end_lbl = Label.new()
	_end_lbl.text = "end night"
	_end_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_lbl.add_theme_font_override("font", _font)
	_end_lbl.add_theme_font_size_override("font_size", 22)
	_end_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	_end_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_end_night.add_child(_end_lbl)
	_btn_end_night.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("hover", 0.05)
		_end_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04))
	)
	_btn_end_night.mouse_exited.connect(func() -> void:
		_end_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	)
	_btn_end_night.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		end_night_requested.emit(_selected_idx)
	)
	add_child(_btn_end_night)


func get_selected_die_idx() -> int:
	return _selected_idx


func select_die_by_index(idx: int) -> void:
	var pool: Array = _state.get("dice_pool", [])
	if idx >= 0 and idx < pool.size() and not bool(pool[idx].get("spent", false)):
		_selected_idx = idx
		_rebuild_dice()
		die_selected.emit(_selected_idx)


func refresh(state: Dictionary) -> void:
	_state = state if state != null else {}
	var status: String = str(_state.get("status", "active"))
	visible = (status == "active")
	if not visible:
		return

	var pool: Array = _state.get("dice_pool", [])
	# Keep selection valid or auto-select first unspent die
	if _selected_idx < 0 or _selected_idx >= pool.size() or bool(pool[_selected_idx].get("spent", false)):
		_selected_idx = -1
		for i in range(pool.size()):
			if not bool(pool[i].get("spent", false)):
				_selected_idx = i
				break

	var in_boss: bool = (_state.get("active_boss") != null and typeof(_state.get("active_boss")) == TYPE_DICTIONARY and not (_state.get("active_boss") as Dictionary).is_empty())
	_end_lbl.text = "end round" if in_boss else "end night"
	_btn_end_night.tooltip_text = "resolve boss intents & roll next round" if in_boss else "advance to midnight (morgana preserves 1 unspent die if active)"

	_rebuild_dice()
	_rebuild_powers()


func _rebuild_dice() -> void:
	for c in _dice_row.get_children():
		c.queue_free()

	var pool: Array = _state.get("dice_pool", [])
	var frame_dark: Texture2D = _tex("res://assets/ui/buttons/btn_dark_xs_square_64x64.png")
	var frame_gold: Texture2D = _tex("res://assets/ui/buttons/btn_light_gold_xs_square_64x64.png")

	for i in range(pool.size()):
		var d: Dictionary = pool[i]
		var val: int = clampi(int(d.get("value", 1)), 1, 6)
		var spent: bool = bool(d.get("spent", false))
		var kind: String = str(d.get("kind", "normal"))
		var is_sel: bool = (i == _selected_idx and not spent)

		var btn := TextureButton.new()
		btn.custom_minimum_size = Vector2(56, 56)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_SCALE
		btn.texture_normal = frame_gold if is_sel else frame_dark
		btn.texture_hover = frame_gold
		btn.disabled = spent
		btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if spent else Control.CURSOR_POINTING_HAND
		btn.tooltip_text = "die #%d: %d (%s)%s" % [i + 1, val, kind, " - spent" if spent else " - click to select"]

		# Load bespoke gothic pixel-art d6 face if present, else clean Alagard die face
		var die_tex: Texture2D = _tex("res://assets/ui/dice_pool/die_%d.png" % val)
		if die_tex != null:
			var ico := TextureRect.new()
			ico.texture = die_tex
			ico.set_anchors_preset(Control.PRESET_FULL_RECT)
			ico.offset_left = 5
			ico.offset_right = -5
			ico.offset_top = 5
			ico.offset_bottom = -5
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(ico)
		else:
			var num_lbl := Label.new()
			num_lbl.text = str(val)
			num_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			num_lbl.add_theme_font_override("font", _font)
			num_lbl.add_theme_font_size_override("font_size", 34)
			var num_col: Color = Color(0.16, 0.10, 0.04) if is_sel else (Color(1.0, 0.86, 0.36) if val == 6 else (Color(0.96, 0.42, 0.40) if val == 1 else Color(0.95, 0.90, 0.80)))
			num_lbl.add_theme_color_override("font_color", num_col)
			num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(num_lbl)

		# Small corner badge for special die kind (ember / radiant / umbral / cursed)
		if kind != "normal" and not spent:
			var tag := Label.new()
			tag.text = kind.substr(0, 1)
			tag.position = Vector2(42, 2)
			tag.size = Vector2(16, 16)
			tag.add_theme_font_override("font", _font)
			tag.add_theme_font_size_override("font_size", 14)
			var tcol: Color = Color(1.0, 0.78, 0.28) if kind == "radiant" else (Color(0.56, 0.86, 1.0) if kind == "umbral" else (Color(0.96, 0.36, 0.44) if kind == "cursed" else Color(1.0, 0.56, 0.26)))
			tag.add_theme_color_override("font_color", tcol)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tag)

		if spent:
			btn.modulate = Color(0.45, 0.45, 0.50, 0.45)
		elif is_sel:
			btn.modulate = Color(1.12, 1.06, 0.94, 1.0)
		elif kind == "radiant":
			btn.modulate = Color(1.10, 1.04, 0.78, 1.0)
		elif kind == "umbral":
			btn.modulate = Color(0.84, 0.94, 1.12, 1.0)
		elif kind == "cursed":
			btn.modulate = Color(1.10, 0.76, 0.80, 1.0)

		var captured_i: int = i
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.06)
			_selected_idx = captured_i
			_rebuild_dice()
			die_selected.emit(_selected_idx)
		)
		_dice_row.add_child(btn)


func _rebuild_powers() -> void:
	for c in _powers_row.get_children():
		c.queue_free()

	var player: Dictionary = _state.get("player", {})
	var perks: Array = player.get("perks", [])
	var pool: Array = _state.get("dice_pool", [])
	var push_cost: int = 3 if perks.has("perk_blood_conduit") else 4
	var sel_val: int = int(pool[_selected_idx].get("value", 6)) if (_selected_idx >= 0 and _selected_idx < pool.size()) else 6
	var can_push: bool = (int(player.get("resolve", 0)) > push_cost and _selected_idx >= 0 and sel_val < 6)

	# 1. Push Resolve button
	var btn_push := _make_power_btn("push +2", "spend %d resolve to boost selected die by +2 (max 6)" % push_cost, not can_push)
	btn_push.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.06)
		push_resolve_requested.emit(_selected_idx)
	)
	_powers_row.add_child(btn_push)

	# 2. Class Signature Dice Power
	var cls_id: String = str(player.get("class_id", "oathspeaker"))
	var cls: Dictionary = PoskiCatalog.CLASSES.get(cls_id, PoskiCatalog.CLASSES["oathspeaker"])
	var cp: Dictionary = cls.get("power", {})
	var cp_used: bool = bool(player.get("class_power_used", false))
	var btn_cls := _make_power_btn(str(cp.get("name", "power")).to_lower(), str(cp.get("desc", "")).to_lower(), cp_used)
	btn_cls.pressed.connect(func() -> void:
		AudioManager.play_sfx("nat20", 0.05)
		class_power_requested.emit(_selected_idx)
	)
	_powers_row.add_child(btn_cls)

	# 3. Up to 3 Active Companion Dice Powers
	var active_party: Array = _state.get("active_party", [])
	var used_map: Dictionary = _state.get("companion_powers_used", {})
	for cid_raw in active_party:
		var cid: String = str(cid_raw)
		if not PoskiCatalog.CHARACTERS.has(cid):
			continue
		var cmeta: Dictionary = PoskiCatalog.CHARACTERS[cid]
		if not cmeta.has("power"):
			continue
		var pinfo: Dictionary = cmeta["power"]
		var used: bool = bool(used_map.get(cid, false)) or used_map.size() >= 3
		var raw_n: String = str(cmeta["name"]).split(",")[0].strip_edges()
		var words: PackedStringArray = raw_n.split(" ")
		var short_n: String = words[words.size() - 1].to_lower()
		var b := _make_power_btn(short_n, "%s - %s: %s" % [raw_n.to_lower(), str(pinfo["name"]).to_lower(), str(pinfo["desc"]).to_lower()], used, "res://assets/portraits/%s/framed/calm.png" % cid)
		var cap_cid: String = cid
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("nat20", 0.06)
			companion_power_requested.emit(cap_cid, _selected_idx)
		)
		_powers_row.add_child(b)


func _make_power_btn(lbl_txt: String, tip: String, is_disabled: bool, icon_path: String = "") -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(80, 50)
	b.disabled = is_disabled
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if is_disabled else Control.CURSOR_POINTING_HAND
	b.modulate = Color(0.55, 0.55, 0.60, 0.65) if is_disabled else Color.WHITE

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 4
	hb.offset_right = -4
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)

	if not icon_path.is_empty():
		var t: Texture2D = _tex(icon_path)
		if t != null:
			var ico := TextureRect.new()
			ico.texture = t
			ico.custom_minimum_size = Vector2(26, 26)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(ico)

	var l := Label.new()
	l.text = lbl_txt
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.76))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)
	return b
