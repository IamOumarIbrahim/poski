class_name NodeMapOverlay
extends Control

## Icon-First Branching 3-Act x 7-Column Roguelite Map rendered directly over
## res://assets/maps/world_map_parchment.png with glowing gold path lines,
## bespoke Gothic Map Pins, compact Hero HP pills, and Relic Icon strip!

signal node_selected(node_id: String)
signal settings_requested()
signal title_requested()
signal help_requested()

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
var _hero_die_popup: Panel = null
var _hovered_node_id: String = ""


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

	_act_lbl = _make_lbl("act i", Vector2(24, 15), Vector2(500, 42), 26, Color(0.96, 0.82, 0.46))
	_act_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(_act_lbl)

	var g_ico := TextureRect.new()
	g_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g_ico.texture = _tex("res://assets/ui/rpg_systems/map_factions/hud_gold_coin.png")
	g_ico.position = Vector2(544, 18)
	g_ico.size = Vector2(36, 36)
	hud.add_child(g_ico)

	_gold_lbl = _make_lbl("35", Vector2(588, 18), Vector2(84, 36), 26, Color(1.0, 0.86, 0.36))
	_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(_gold_lbl)

	var a_ico := TextureRect.new()
	a_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	a_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	a_ico.texture = _tex(RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png"))
	a_ico.position = Vector2(688, 18)
	a_ico.size = Vector2(36, 36)
	hud.add_child(a_ico)

	_asc_lbl = _make_lbl("0", Vector2(732, 18), Vector2(118, 36), 26, Color(0.90, 0.78, 0.96))
	_asc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(_asc_lbl)

	_party_row = HBoxContainer.new()
	_party_row.position = Vector2(870, 14)
	_party_row.size = Vector2(710, 44)
	_party_row.add_theme_constant_override("separation", 18)
	hud.add_child(_party_row)

	var btn_help := _make_text_sq_btn("?", Vector2(1606, 10), Vector2(52, 52), "how to play & icon guide")
	btn_help.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		help_requested.emit()
	)
	hud.add_child(btn_help)

	var btn_title := _make_sq_btn(_tex(RogueliteCatalog.ui_icon_res("icon_back_arrow", "ui/controls/icons/btn_back_normal.png")), Vector2(1672, 10), Vector2(52, 52), "main menu")
	btn_title.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		title_requested.emit()
	)
	hud.add_child(btn_title)

	var btn_set := _make_sq_btn(_tex(RogueliteCatalog.ui_icon_res("icon_settings_gear", "ui/controls/icons/icon_settings_normal.png")), Vector2(1738, 10), Vector2(52, 52), "settings (esc)")
	btn_set.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		settings_requested.emit()
	)
	hud.add_child(btn_set)

	# Hover Hero Die & Passive Inspector Popover (hover any hero pill in top HUD to plan Forge vs Vault paths!)
	_hero_die_popup = Panel.new()
	_hero_die_popup.visible = false
	_hero_die_popup.position = Vector2(536, 104)
	_hero_die_popup.size = Vector2(848, 344)
	_hero_die_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_die_popup.z_index = 20
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.05, 0.09, 0.97)
	psb.border_color = Color(0.96, 0.80, 0.38, 0.98)
	psb.set_border_width_all(3)
	psb.set_corner_radius_all(10)
	psb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	psb.shadow_size = 24
	_hero_die_popup.add_theme_stylebox_override("panel", psb)
	add_child(_hero_die_popup)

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
	_asc_lbl.text = "asc %d" % int(_run_state.get("ascension", 0))

	# Party mini-pills (Hover any hero portrait to inspect their Passive & all 6 Die Faces!)
	if _hero_die_popup != null:
		_hero_die_popup.visible = false
	for c in _party_row.get_children():
		c.queue_free()
	for h in _run_state.get("squad", []):
		var pill_btn := Button.new()
		pill_btn.flat = true
		pill_btn.custom_minimum_size = Vector2(156, 44)
		pill_btn.mouse_default_cursor_shape = Control.CURSOR_HELP
		pill_btn.tooltip_text = "hover to inspect %s's passive & 6 die faces" % str(h["name"]).split(",")[0].to_lower()
		var cap_h: Dictionary = h
		pill_btn.mouse_entered.connect(func() -> void: _show_hero_die_popup(cap_h))
		pill_btn.mouse_exited.connect(func() -> void:
			if _hero_die_popup != null:
				_hero_die_popup.visible = false
		)
		var pill := HBoxContainer.new()
		pill.set_anchors_preset(Control.PRESET_FULL_RECT)
		pill.add_theme_constant_override("separation", 8)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill_btn.add_child(pill)
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.custom_minimum_size = Vector2(54, 44)
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), "calm"))
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(pt)
		var hl := _make_lbl("%d/%d" % [int(h["hp"]), int(h["hp_max"])], Vector2.ZERO, Vector2(86, 44), 22, RogueliteCatalog.hp_color(int(h["hp"]), int(h["hp_max"])))
		hl.custom_minimum_size = Vector2(86, 44)
		hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(hl)
		_party_row.add_child(pill_btn)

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

	var tinctures: Array = _run_state.get("tinctures", [])
	if not tinctures.is_empty():
		var tl := _make_lbl("tinctures:", Vector2.ZERO, Vector2(104, 48), 20, Color(0.66, 0.64, 0.60))
		tl.custom_minimum_size = Vector2(104, 48)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_relic_row.add_child(tl)
	for ti in range(mini(3, tinctures.size())):
		var tinc: Dictionary = tinctures[ti]
		var t_ico := TextureRect.new()
		t_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t_ico.custom_minimum_size = Vector2(44, 44)
		t_ico.texture = _tex(RogueliteCatalog.icon_res(str(tinc.get("icon", "ui/roguelite/tinc_hearth_elixir.png"))))
		t_ico.tooltip_text = "tincture: %s — %s" % [str(tinc.get("name", "")).to_lower(), str(tinc.get("desc", "")).to_lower()]
		_relic_row.add_child(t_ico)

	# Rebuild DAG Nodes
	_hovered_node_id = ""
	for c in _map_canvas.get_children():
		c.queue_free()
	_node_positions.clear()

	var cols: Array = act_map.get("columns", [])
	var reachable: Array = RunMapEngine.reachable_node_ids(_run_state)
	var last_id: String = str(_run_state.get("last_node_id", ""))
	if last_id.is_empty():
		var start_prompt := _make_lbl("choose your starting lane (top, middle, or bottom)", Vector2(0, 18), Vector2(1808, 36), 26, Color(0.98, 0.86, 0.48))
		start_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		start_prompt.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05))
		start_prompt.add_theme_constant_override("outline_size", 6)
		start_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_canvas.add_child(start_prompt)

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
			btn.tooltip_text = _node_tooltip(ntype, int(_run_state.get("act", 1)), node.get("enemies", []))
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
			if is_reach:
				btn.mouse_entered.connect(func() -> void:
					_hovered_node_id = cap_nid
					_map_canvas.queue_redraw()
				)
				btn.mouse_exited.connect(func() -> void:
					if _hovered_node_id == cap_nid:
						_hovered_node_id = ""
						_map_canvas.queue_redraw()
				)
			btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("map_step", 0.05)
				node_selected.emit(cap_nid)
			)
			_map_canvas.add_child(btn)

			var tag := _make_lbl(ntype, Vector2(cx - 72, cy + sz * 0.5 + 4), Vector2(144, 32), 24, Color(0.98, 0.90, 0.62) if is_reach else Color(0.86, 0.83, 0.76))
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05))
			tag.add_theme_constant_override("outline_size", 6)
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
				var is_hot: bool = false
				var width_px: float = 2.5
				var col: Color = Color(0.72, 0.62, 0.44, 0.48)
				if last_id.is_empty():
					if not _hovered_node_id.is_empty():
						is_hot = (from_id == _hovered_node_id)
						if is_hot:
							col = Color(0.98, 0.84, 0.36, 0.96)
							width_px = 4.5
					elif reachable.has(from_id):
						col = Color(0.94, 0.78, 0.36, 0.78)
						width_px = 3.5
				else:
					is_hot = (from_id == last_id and reachable.has(to_id))
					if is_hot:
						col = Color(0.98, 0.82, 0.36, 0.92)
						width_px = 4.5
				_map_canvas.draw_line(p1, p2, col, width_px, true)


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


func _make_text_sq_btn(txt: String, pos: Vector2, sz: Vector2, tip: String) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_xs_square_64x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_xs_square_64x64.png")
	b.position = pos
	b.size = sz
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := Label.new()
	l.text = txt
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color(0.96, 0.84, 0.46))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.96, 0.84, 0.46)))
	return b


func _show_hero_die_popup(h: Dictionary) -> void:
	if _hero_die_popup == null or h.is_empty():
		return
	for ch in _hero_die_popup.get_children():
		ch.queue_free()
	var hid: String = str(h.get("id", "mc_default"))
	var hcat: Dictionary = RogueliteCatalog.get_heroes().get(hid, {})
	var pas: Dictionary = hcat.get("passive", {})

	var pt := TextureRect.new()
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture = _tex(RogueliteCatalog.portrait_res(hid, "calm"))
	pt.position = Vector2(22, 20)
	pt.size = Vector2(142, 100)
	pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_die_popup.add_child(pt)
	var pfr := TextureRect.new()
	pfr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pfr.stretch_mode = TextureRect.STRETCH_SCALE
	pfr.texture = _tex("res://assets/ui/frames/frame_portrait.png")
	pfr.position = Vector2(18, 16)
	pfr.size = Vector2(150, 108)
	pfr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_die_popup.add_child(pfr)

	var t_n: int = int(h.get("tier", 1))
	var nm_txt: String = "%s  (%s%s)" % [str(h.get("name", hid)).split(",")[0], str(hcat.get("role", "")), (" - tier %d" % t_n) if t_n > 1 else ""]
	_hero_die_popup.add_child(_make_lbl(nm_txt, Vector2(184, 16), Vector2(510, 34), 28, Color(0.98, 0.84, 0.44)))

	var hp_ico := TextureRect.new()
	hp_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_ico.texture = _tex("res://assets/ui/rpg_systems/classes_stats/stat_con.png")
	hp_ico.position = Vector2(726, 18)
	hp_ico.size = Vector2(28, 28)
	hp_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_die_popup.add_child(hp_ico)
	var hp_lbl := _make_lbl("%d/%d" % [int(h.get("hp", 0)), int(h.get("hp_max", 0))], Vector2(758, 18), Vector2(72, 30), 23, RogueliteCatalog.hp_color(int(h.get("hp", 0)), int(h.get("hp_max", 0))))
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hero_die_popup.add_child(hp_lbl)

	var pas_lbl := _make_lbl("%s: %s" % [str(pas.get("name", "passive")), str(pas.get("desc", ""))], Vector2(184, 54), Vector2(640, 68), 21, Color(0.90, 0.90, 0.82))
	pas_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_die_popup.add_child(pas_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(20, 134)
	grid.size = Vector2(808, 190)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_die_popup.add_child(grid)

	for f in h.get("faces", hcat.get("faces", [])):
		var tile := Panel.new()
		tile.custom_minimum_size = Vector2(260, 86)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.10, 0.09, 0.13, 0.94)
		tsb.border_color = Color(0.46, 0.38, 0.26)
		tsb.set_border_width_all(1)
		tsb.set_corner_radius_all(6)
		tile.add_theme_stylebox_override("panel", tsb)

		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex(RogueliteCatalog.icon_res(str(f.get("icon", f.get("kind", "strike")))))
		ico.position = Vector2(12, 13)
		ico.size = Vector2(60, 60)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(ico)

		var fkind: String = str(f.get("kind", "blank"))
		var fv: int = int(f.get("value", 0))
		var v_txt: String = "-" if (fv <= 0 or fkind == "copy_die") else str(fv)
		tile.add_child(_make_lbl(v_txt, Vector2(84, 8), Vector2(80, 38), 34, Color(0.98, 0.86, 0.46)))
		var fl := _make_lbl(fkind.replace("_", " "), Vector2(84, 48), Vector2(166, 28), 19, Color(0.88, 0.86, 0.78))
		fl.clip_text = true
		tile.add_child(fl)
		var kw: String = str(f.get("keyword", ""))
		if kw in ["cantrip", "vampiric", "cleave"]:
			var kw_ic := TextureRect.new()
			kw_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			kw_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			kw_ic.texture = _tex("res://assets/ui/roguelite/icon_%s.png" % kw)
			kw_ic.position = Vector2(222, 8)
			kw_ic.size = Vector2(28, 28)
			kw_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(kw_ic)
		grid.add_child(tile)

	_hero_die_popup.visible = true


static func _node_tooltip(ntype: String, act_num: int, enemies: Array = []) -> String:
	match ntype:
		"skirmish": return "skirmish: fight enemies for gold and a die face upgrade or relic"
		"elite":    return "elite: tougher fight for bonus gold, 2 relic choices, and a die upgrade"
		"forge":    return "die-forge: replace 1 face on any hero's die with a stronger face"
		"vault":    return "relic merchant — spend gold on relics & alchemical tinctures"
		"tavern":   return "hearth tavern: heal all 3 heroes, promote a hero (+1 all dice & +4 max hp), or recruit"
		"curio":    return "mystery curio: encounter an event with risk-and-reward choices"
		"boss":
			var bname: String = "act %d boss" % act_num
			if act_num == 1:
				bname = "act 1 boss — defeat to unlock act 2 & a boss relic!"
			elif act_num == 2:
				bname = "act 2 boss — defeat to unlock act 3 & a boss relic!"
			elif act_num == 3:
				bname = "final act 3 boss — defeat to claim victory (or enter endless act 4+)!"
			if not enemies.is_empty():
				var eid: String = str(enemies[0].get("id", "")) if typeof(enemies[0]) == TYPE_DICTIONARY else str(enemies[0])
				var bmeta: Dictionary = RogueliteCatalog.get_enemies().get(eid, {})
				if not bmeta.is_empty():
					var b_nm: String = str(bmeta.get("name", "")).to_lower()
					var b_tr: Dictionary = bmeta.get("trait", {})
					if not b_tr.is_empty():
						bname += "\n%s — %s: %s" % [b_nm, str(b_tr.get("name", "")).to_lower(), str(b_tr.get("desc", "")).to_lower()]
					else:
						bname += "\n" + b_nm
			return bname
		_:          return ntype
