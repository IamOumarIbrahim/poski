class_name NodeMapOverlay
extends Control

## Icon-First Branching 3-Act x 7-Column Roguelite Map rendered directly over
## res://assets/maps/world_map_parchment.png with glowing gold path lines,
## bespoke Gothic Map Pins, compact Hero HP pills, and Relic Icon strip!

signal node_selected(node_id: String)
signal settings_requested()
signal title_requested()

var _font: Font
var _tex_loader: Callable
var _run_state: Dictionary = {}
var _act_lbl: Label
var _gold_lbl: Label
var _asc_lbl: Label
var _party_row: HBoxContainer
var _relic_row: HBoxContainer
var _map_canvas: Control
var _node_positions: Dictionary = {}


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
	shade.color = Color(0.03, 0.03, 0.05, 1.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var map_bg := TextureRect.new()
	map_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_bg.texture = _tex("res://assets/maps/world_map_parchment.png")
	map_bg.position = Vector2(56, 98)
	map_bg.size = Vector2(1808, 868)
	map_bg.modulate = Color(0.88, 0.85, 0.78, 1.0)
	add_child(map_bg)

	# Dark parchment tint frame so icons & glowing gold paths pop sharply
	var tint := ColorRect.new()
	tint.color = Color(0.04, 0.03, 0.05, 0.42)
	tint.position = Vector2(56, 98)
	tint.size = Vector2(1808, 868)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	# Top Run HUD Strip (Minimal Text — Icons + Numbers!)
	var hud := Panel.new()
	hud.position = Vector2(56, 16)
	hud.size = Vector2(1808, 72)
	add_child(hud)

	_act_lbl = _make_lbl("act i", Vector2(24, 16), Vector2(510, 42), 28, Color(0.96, 0.82, 0.46))
	hud.add_child(_act_lbl)

	var g_ico := TextureRect.new()
	g_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g_ico.texture = _tex("res://assets/ui/rpg_systems/map_factions/hud_gold_coin.png")
	g_ico.position = Vector2(552, 18)
	g_ico.size = Vector2(36, 36)
	hud.add_child(g_ico)

	_gold_lbl = _make_lbl("35", Vector2(596, 18), Vector2(94, 38), 28, Color(1.0, 0.86, 0.36))
	hud.add_child(_gold_lbl)

	var a_ico := TextureRect.new()
	a_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	a_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	a_ico.texture = _tex(RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png"))
	a_ico.position = Vector2(704, 18)
	a_ico.size = Vector2(36, 36)
	hud.add_child(a_ico)

	_asc_lbl = _make_lbl("0", Vector2(748, 18), Vector2(126, 38), 26, Color(0.90, 0.78, 0.96))
	hud.add_child(_asc_lbl)

	_party_row = HBoxContainer.new()
	_party_row.position = Vector2(890, 12)
	_party_row.size = Vector2(730, 48)
	_party_row.add_theme_constant_override("separation", 18)
	hud.add_child(_party_row)

	var btn_title := _make_sq_btn(_tex(RogueliteCatalog.ui_icon_res("icon_back_arrow", "ui/controls/icons/btn_back_normal.png")), Vector2(1672, 10), Vector2(52, 52), "main menu")
	btn_title.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		title_requested.emit()
	)
	hud.add_child(btn_title)

	var btn_set := _make_sq_btn(_tex(RogueliteCatalog.ui_icon_res("icon_settings_gear", "ui/controls/icons/icon_settings_normal.png")), Vector2(1738, 10), Vector2(52, 52), "settings")
	btn_set.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		settings_requested.emit()
	)
	hud.add_child(btn_set)

	# Interactive DAG Canvas
	_map_canvas = Control.new()
	_map_canvas.position = Vector2(56, 98)
	_map_canvas.size = Vector2(1808, 868)
	_map_canvas.draw.connect(_draw_edges)
	add_child(_map_canvas)

	# Bottom Relic & Legend Strip
	var bot := Panel.new()
	bot.position = Vector2(56, 978)
	bot.size = Vector2(1808, 84)
	add_child(bot)

	_relic_row = HBoxContainer.new()
	_relic_row.position = Vector2(20, 16)
	_relic_row.size = Vector2(1060, 52)
	_relic_row.add_theme_constant_override("separation", 10)
	bot.add_child(_relic_row)

	# Compact Icon Legend (Right side of Bottom Strip)
	var leg := HBoxContainer.new()
	leg.position = Vector2(1110, 18)
	leg.size = Vector2(680, 48)
	leg.alignment = BoxContainer.ALIGNMENT_END
	leg.add_theme_constant_override("separation", 16)
	bot.add_child(leg)
	for item in [
		["skirmish", _pin_tex("skirmish")],
		["elite",    _pin_tex("elite")],
		["forge",    _pin_tex("forge")],
		["vault",    _pin_tex("vault")],
		["tavern",   _pin_tex("tavern")],
		["curio",    _pin_tex("curio")],
		["boss",     _pin_tex("boss")],
	]:
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = item[1]
		ic.custom_minimum_size = Vector2(36, 36)
		ic.tooltip_text = str(item[0])
		leg.add_child(ic)


func refresh(run_state: Dictionary) -> void:
	_run_state = run_state if run_state != null else {}
	var act_map: Dictionary = _run_state.get("act_map", {})
	_act_lbl.text = str(act_map.get("title", "act 1")).to_lower()
	_gold_lbl.text = str(int(_run_state.get("gold", 0)))
	if bool(_run_state.get("is_daily", false)):
		_asc_lbl.text = "daily"
		_asc_lbl.tooltip_text = str(_run_state.get("daily_modifier", {}).get("desc", "")).to_lower()
	else:
		_asc_lbl.text = "asc %d" % int(_run_state.get("ascension", 0))

	# Party mini-pills (Portrait + Heart + HP)
	for c in _party_row.get_children():
		c.queue_free()
	for h in _run_state.get("squad", []):
		var pill := HBoxContainer.new()
		pill.add_theme_constant_override("separation", 6)
		pill.tooltip_text = "%s (tier %d)" % [str(h["name"]).to_lower(), int(h.get("tier", 1))]
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.custom_minimum_size = Vector2(56, 44)
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), "calm"))
		pill.add_child(pt)
		var hl := _make_lbl("%d/%d" % [int(h["hp"]), int(h["hp_max"])], Vector2.ZERO, Vector2(90, 44), 20, Color(0.96, 0.56, 0.52))
		hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pill.add_child(hl)
		_party_row.add_child(pill)

	# Relic Icons
	for c in _relic_row.get_children():
		c.queue_free()
	var relics: Array = _run_state.get("relics", [])
	if relics.is_empty():
		var rl := _make_lbl("relics: 0", Vector2.ZERO, Vector2(180, 48), 20, Color(0.66, 0.64, 0.60))
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_relic_row.add_child(rl)
	else:
		for rid_raw in relics:
			var rid: String = str(rid_raw)
			var rmeta: Dictionary = RogueliteCatalog.RELICS.get(rid, {})
			var ico := TextureRect.new()
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.custom_minimum_size = Vector2(48, 48)
			ico.texture = _tex(RogueliteCatalog.icon_res(str(rmeta.get("icon", "item_lantern"))))
			ico.tooltip_text = "%s: %s" % [str(rmeta.get("name", rid)).to_lower(), str(rmeta.get("desc", "")).to_lower()]
			_relic_row.add_child(ico)

	# Rebuild DAG Nodes
	for c in _map_canvas.get_children():
		c.queue_free()
	_node_positions.clear()

	var cols: Array = act_map.get("columns", [])
	var reachable: Array = RunMapEngine.reachable_node_ids(_run_state)
	var last_id: String = str(_run_state.get("last_node_id", ""))

	for ci in range(cols.size()):
		var col_nodes: Array = cols[ci]
		var cx: float = 154.0 + float(ci) * 250.0
		var cnt: int = col_nodes.size()
		for ri in range(cnt):
			var node: Dictionary = col_nodes[ri]
			var nid: String = str(node["id"])
			var cy: float = 434.0 if cnt == 1 else (274.0 + float(ri) * 320.0 if cnt == 2 else (194.0 + float(ri) * 240.0))
			_node_positions[nid] = Vector2(cx, cy)

			var ntype: String = str(node["type"])
			var is_reach: bool = reachable.has(nid)
			var is_clear: bool = bool(node.get("cleared", false))
			var is_curr: bool = (nid == last_id)
			var sz: float = 112.0 if ntype == "boss" else 88.0

			var btn := TextureButton.new()
			btn.ignore_texture_size = true
			btn.stretch_mode = TextureButton.STRETCH_SCALE
			btn.texture_normal = _tex("res://assets/ui/buttons/%s.png" % ("btn_light_gold_xs_square_64x64" if is_reach else "btn_dark_xs_square_64x64"))
			btn.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_xs_square_64x64.png")
			btn.position = Vector2(cx - sz * 0.5, cy - sz * 0.5)
			btn.size = Vector2(sz, sz)
			btn.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
			btn.disabled = not is_reach
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_reach else Control.CURSOR_ARROW
			btn.tooltip_text = ntype
			btn.modulate = Color(1.18, 1.12, 0.96, 1.0) if is_reach else (Color(0.60, 0.92, 0.66, 0.85) if is_clear else Color(0.62, 0.62, 0.68, 0.72))

			var pin := TextureRect.new()
			pin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pin.texture = _pin_tex(ntype)
			pin.set_anchors_preset(Control.PRESET_FULL_RECT)
			pin.offset_left = 10
			pin.offset_right = -10
			pin.offset_top = 10
			pin.offset_bottom = -10
			pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(pin)

			if is_curr:
				var here := TextureRect.new()
				here.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				here.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				here.texture = _tex("res://assets/ui/rpg_systems/map_factions/pin_player_here.png")
				here.position = Vector2(sz - 28, -14)
				here.size = Vector2(36, 36)
				here.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(here)

			var cap_nid: String = nid
			btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("map_step", 0.05)
				node_selected.emit(cap_nid)
			)
			_map_canvas.add_child(btn)

			var tag := _make_lbl(ntype, Vector2(cx - 56, cy + sz * 0.5 + 4), Vector2(112, 24), 17, Color(0.98, 0.90, 0.62) if is_reach else Color(0.78, 0.75, 0.68))
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05))
			tag.add_theme_constant_override("outline_size", 5)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_map_canvas.add_child(tag)

	_map_canvas.queue_redraw()


func _draw_edges() -> void:
	var act_map: Dictionary = _run_state.get("act_map", {})
	var reachable: Array = RunMapEngine.reachable_node_ids(_run_state)
	var last_id: String = str(_run_state.get("last_node_id", ""))
	for col_nodes in act_map.get("columns", []):
		for n in col_nodes:
			var from_id: String = str(n["id"])
			if not _node_positions.has(from_id):
				continue
			var p1: Vector2 = _node_positions[from_id]
			for to_id_raw in n.get("next", []):
				var to_id: String = str(to_id_raw)
				if not _node_positions.has(to_id):
					continue
				var p2: Vector2 = _node_positions[to_id]
				var is_hot: bool = (from_id == last_id and reachable.has(to_id))
				var col: Color = Color(0.98, 0.82, 0.36, 0.92) if is_hot else Color(0.72, 0.62, 0.44, 0.48)
				_map_canvas.draw_line(p1, p2, col, 4.5 if is_hot else 2.5, true)


func _pin_tex(ntype: String) -> Texture2D:
	match ntype:
		"skirmish": return _tex(RogueliteCatalog.ui_icon_res("pin_skirmish", "ui/rpg_systems/inventory_items/item_dagger.png"))
		"elite":    return _tex(RogueliteCatalog.ui_icon_res("pin_elite", "ui/rpg_systems/map_factions/pin_quest_active.png"))
		"forge":    return _tex(RogueliteCatalog.ui_icon_res("pin_forge", "ui/rpg_systems/inventory_items/item_clockwork_gear.png"))
		"vault":    return _tex(RogueliteCatalog.ui_icon_res("pin_vault", "ui/rpg_systems/inventory_items/item_gold_pouch.png"))
		"tavern":   return _tex(RogueliteCatalog.ui_icon_res("pin_tavern", "ui/rpg_systems/map_factions/pin_tavern_safe.png"))
		"curio":    return _tex(RogueliteCatalog.ui_icon_res("pin_curio", "ui/rpg_systems/map_factions/pin_location.png"))
		_:          return _tex(RogueliteCatalog.ui_icon_res("pin_boss", "ui/rpg_systems/map_factions/pin_boss_danger.png"))


func _make_lbl(txt: String, pos: Vector2, sz: Vector2, fsz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", col)
	l.text = txt.to_lower()
	l.position = pos
	l.size = sz
	return l


func _make_sq_btn(tex: Texture2D, pos: Vector2, sz: Vector2, tip: String) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_xs_square_64x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_xs_square_64x64.png")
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
