class_name CombatArenaView
extends Control

## Centerpiece 1920x1080 Icon-First Portrait-Combat Arena (Slice & Dice x Darkest Dungeon):
## - Left: 3 Hero Living Portraits (12 live expressions, HP/Shield/Status icons, Incoming/Lethal warning, barks)
## - Right: 1-3 Enemy/Boss Living Portraits with visual Telegraphed Intent ([Icon] + Value -> [Mini Target Portrait])
## - Bottom: Custom Hero Ability Dice Tray (Lock Padlock, Big Ability Icon + Number, Reroll, Undo, End Turn)

signal toggle_lock_requested(hero_idx: int)
signal reroll_requested()
signal allocate_requested(hero_idx: int, target_side: String, target_idx: int)
signal undo_requested()
signal end_turn_requested()
signal use_tincture_requested(slot_idx: int)
signal settings_requested()
signal help_requested()

var _font: Font
var _tex_loader: Callable
var _living_shader: Shader
var _atmo_shader: Shader
var _living_enabled: bool = true

var _run_state: Dictionary = {}
var _selected_hero_idx: int = -1

var _bg_rect: TextureRect
var _atmo_rect: ColorRect
var _turn_lbl: Label
var _gold_lbl: Label
var _relic_row: HBoxContainer
var _duo_row: HBoxContainer
var _heroes_box: VBoxContainer
var _enemies_box: VBoxContainer
var _dice_row: HBoxContainer
var _btn_reroll: TextureButton
var _reroll_lbl: Label
var _btn_undo: TextureButton
var _btn_end: TextureButton
var _end_lbl: Label
var _end_confirm_pending: bool = false
var _hint_lbl: Label
var _hero_inspect_popup: Panel = null
var _portrait_mats: Array[ShaderMaterial] = []
var _prev_hp_map: Dictionary = {}
var _prev_combat_key: String = ""
var _hero_cards: Array[Control] = []
var _enemy_cards: Array[Control] = []
var _pulse_boxes: Array[Dictionary] = []
var _pulse_t: float = 0.0
var _drag_hero_idx: int = -1
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_active: bool = false
var _suppress_next_die_press: bool = false
var _drag_ghost: Panel = null
var _drag_ghost_ico: TextureRect = null
var _drag_ghost_lbl: Label = null
var _eclipse_panel: Panel = null
var _eclipse_pips: Array[Panel] = []
var _eclipse_lbl: Label = null
var _callout_box: VBoxContainer = null
var _tincture_row: HBoxContainer = null


func setup(font_alagard: Font, tex_loader: Callable, living_sh: Shader, atmo_sh: Shader) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	_living_shader = living_sh
	_atmo_shader = atmo_sh
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func set_living_portraits_enabled(on: bool) -> void:
	_living_enabled = on
	for m in _portrait_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("enabled", on)


func _build_ui() -> void:
	_bg_rect = TextureRect.new()
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg_rect)

	_atmo_rect = ColorRect.new()
	_atmo_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _atmo_shader != null:
		var am := ShaderMaterial.new()
		am.shader = _atmo_shader
		am.set_shader_parameter("vignette_strength", 0.36)
		am.set_shader_parameter("ember_color", Vector3(1.0, 0.52, 0.16))
		_atmo_rect.material = am
	else:
		_atmo_rect.color = Color(0, 0, 0, 0)
	add_child(_atmo_rect)

	# Top Compact Icon HUD (exact 48px outer margin, y=14..78)
	var hud := Panel.new()
	hud.position = Vector2(48, 14)
	hud.size = Vector2(1824, 64)
	add_child(hud)

	var t_ico := _make_ico(_tex(RogueliteCatalog.ui_icon_res("icon_turn_bolt", "ui/icons_extra/status_stats/stat_initiative.png")), Vector2(20, 14), Vector2(36, 36), "turn")
	hud.add_child(t_ico)
	_turn_lbl = _make_lbl("1", Vector2(66, 14), Vector2(54, 36), 26, Color(0.96, 0.82, 0.46))
	_turn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(_turn_lbl)

	var g_ico := _make_ico(_tex("res://assets/ui/rpg_systems/map_factions/hud_gold_coin.png"), Vector2(140, 14), Vector2(36, 36), "gold")
	hud.add_child(g_ico)
	_gold_lbl = _make_lbl("35", Vector2(186, 14), Vector2(76, 36), 26, Color(1.0, 0.86, 0.36))
	_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(_gold_lbl)

	_duo_row = HBoxContainer.new()
	_duo_row.position = Vector2(282, 12)
	_duo_row.size = Vector2(470, 40)
	_duo_row.add_theme_constant_override("separation", 12)
	hud.add_child(_duo_row)

	_relic_row = HBoxContainer.new()
	_relic_row.position = Vector2(780, 10)
	_relic_row.size = Vector2(900, 44)
	_relic_row.alignment = BoxContainer.ALIGNMENT_END
	_relic_row.add_theme_constant_override("separation", 8)
	hud.add_child(_relic_row)

	var btn_help := _make_text_sq_btn("?", Vector2(1700, 8), Vector2(48, 48), "how to play & icon guide")
	btn_help.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		help_requested.emit()
	)
	hud.add_child(btn_help)

	var btn_set := _make_sq_btn(_tex(RogueliteCatalog.ui_icon_res("icon_settings_gear", "ui/controls/icons/icon_settings_normal.png")), Vector2(1758, 8), Vector2(48, 48), "settings (esc)")
	btn_set.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		settings_requested.emit()
	)
	hud.add_child(btn_set)

	# Left Column: 3 Hero Portrait Cards (exact 48px outer margin, 640px wide, vertically centered!)
	_heroes_box = VBoxContainer.new()
	_heroes_box.position = Vector2(48, 94)
	_heroes_box.size = Vector2(640, 652)
	_heroes_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_heroes_box.add_theme_constant_override("separation", 14)
	add_child(_heroes_box)

	# Right Column: 1-3 Enemy/Boss Portrait Cards (symmetric 48px outer margin, vertically centered!)
	_enemies_box = VBoxContainer.new()
	_enemies_box.position = Vector2(1232, 94)
	_enemies_box.size = Vector2(640, 652)
	_enemies_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemies_box.add_theme_constant_override("separation", 14)
	add_child(_enemies_box)

	# Center Ashen Eclipse Pendulum Bar (☾ ☾ ✦ ☀ ☀ — between portrait columns, zero overlap!)
	_eclipse_panel = Panel.new()
	_eclipse_panel.position = Vector2(704, 88)
	_eclipse_panel.size = Vector2(512, 92)
	_eclipse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ep_sb := StyleBoxFlat.new()
	ep_sb.bg_color = Color(0.06, 0.05, 0.09, 0.88)
	ep_sb.border_color = Color(0.56, 0.46, 0.30, 0.90)
	ep_sb.set_border_width_all(2)
	ep_sb.set_corner_radius_all(8)
	_eclipse_panel.add_theme_stylebox_override("panel", ep_sb)
	add_child(_eclipse_panel)

	var pip_row := HBoxContainer.new()
	pip_row.position = Vector2(12, 10)
	pip_row.size = Vector2(488, 38)
	pip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pip_row.add_theme_constant_override("separation", 12)
	pip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclipse_panel.add_child(pip_row)

	var pip_syms := ["-2", "-1", "0", "+1", "+2"]
	var pip_tips := [
		"total umbra: all hero & enemy attacks deal +3 damage!",
		"umbra: play shield/heal to cross twilight (+2 next die)",
		"twilight balance: crossing center gives next die +2 power",
		"radiance: play attack/debuff to cross twilight (+2 next die)",
		"total radiance: +2 shield & heal for allies (enemies fortify too!)",
	]
	_eclipse_pips.clear()
	for pi in range(5):
		var pp := Panel.new()
		pp.custom_minimum_size = Vector2(88, 38)
		pp.tooltip_text = pip_tips[pi]
		var pl := _make_lbl(pip_syms[pi], Vector2.ZERO, Vector2(88, 38), 17, Color(0.86, 0.84, 0.78))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pp.set_meta("_lbl", pl)
		pp.add_child(pl)
		pip_row.add_child(pp)
		_eclipse_pips.append(pp)

	_eclipse_lbl = _make_lbl("twilight balance", Vector2(12, 56), Vector2(488, 28), 18, Color(0.96, 0.86, 0.52))
	_eclipse_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eclipse_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.92))
	_eclipse_lbl.add_theme_constant_override("outline_size", 2)
	_eclipse_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclipse_panel.add_child(_eclipse_lbl)

	# Center Floating Combat Callouts (Twilight Surge / Hollow Overclock / Duo & Relic procs)
	_callout_box = VBoxContainer.new()
	_callout_box.position = Vector2(704, 188)
	_callout_box.size = Vector2(512, 160)
	_callout_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_box.add_theme_constant_override("separation", 6)
	_callout_box.z_index = 4
	add_child(_callout_box)

	# 3-Slot Alchemical Tincture Belt (center lane, below callouts, above hint_bg)
	var tinc_panel := Panel.new()
	tinc_panel.position = Vector2(764, 634)
	tinc_panel.size = Vector2(392, 68)
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.06, 0.05, 0.09, 0.90)
	tsb.border_color = Color(0.56, 0.46, 0.30, 0.95)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(8)
	tinc_panel.add_theme_stylebox_override("panel", tsb)
	add_child(tinc_panel)

	_tincture_row = HBoxContainer.new()
	_tincture_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tincture_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tincture_row.add_theme_constant_override("separation", 18)
	tinc_panel.add_child(_tincture_row)

	# Center Floating Micro-Hint Pill (high-contrast backdrop over bright campfire/snow arenas!)
	var hint_bg := Panel.new()
	hint_bg.position = Vector2(710, 724)
	hint_bg.size = Vector2(500, 34)
	hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hpsb := StyleBoxFlat.new()
	hpsb.bg_color = Color(0.05, 0.04, 0.08, 0.90)
	hpsb.border_color = Color(0.56, 0.46, 0.28, 0.78)
	hpsb.set_border_width_all(1)
	hpsb.set_corner_radius_all(6)
	hint_bg.add_theme_stylebox_override("panel", hpsb)
	add_child(hint_bg)

	_hint_lbl = _make_lbl("", Vector2.ZERO, Vector2(500, 34), 20, Color(0.98, 0.90, 0.58))
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_bg.add_child(_hint_lbl)

	# Bottom Tactical Custom Ability Dice Tray (exact symmetric 196px margins, 3 equal die cards + flush 3-button stack!)
	var tray := Panel.new()
	tray.position = Vector2(196, 774)
	tray.size = Vector2(1528, 280)
	add_child(tray)

	_dice_row = HBoxContainer.new()
	_dice_row.position = Vector2(20, 18)
	_dice_row.size = Vector2(1132, 244)
	_dice_row.add_theme_constant_override("separation", 20)
	tray.add_child(_dice_row)

	# Right Control Column inside Tray (3x74 + 2x11 = 244px — pixel-flush with top & bottom of Die Cards!)
	var ctrl_x: float = 1176.0
	_btn_reroll = _make_action_btn(
		_tex(RogueliteCatalog.ui_icon_res("icon_reroll", "ui/controls/icons/icon_d20_die.png")),
		"reroll (1)", Vector2(ctrl_x, 18), Vector2(332, 74), "reroll all unlocked dice"
	)
	_reroll_lbl = _btn_reroll.get_meta("_lbl")
	_btn_reroll.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.06)
		_selected_hero_idx = -1
		_end_confirm_pending = false
		reroll_requested.emit()
	)
	tray.add_child(_btn_reroll)

	_btn_undo = _make_action_btn(
		_tex(RogueliteCatalog.ui_icon_res("icon_undo", "ui/controls/icons/btn_back_normal.png")),
		"undo", Vector2(ctrl_x, 103), Vector2(332, 74), "undo last die cast this turn (clears on reroll or tincture)"
	)
	_btn_undo.pressed.connect(func() -> void:
		AudioManager.play_sfx("undo", 0.04)
		_selected_hero_idx = -1
		_end_confirm_pending = false
		undo_requested.emit()
	)
	tray.add_child(_btn_undo)

	_btn_end = _make_action_btn(
		_tex(RogueliteCatalog.ui_icon_res("icon_end_turn", "ui/controls/icons/btn_next_normal.png")),
		"end", Vector2(ctrl_x, 188), Vector2(332, 74), "end turn — enemies act next, poison ticks, and shields reset next turn"
	)
	_end_lbl = _btn_end.get_meta("_lbl")
	_btn_end.pressed.connect(func() -> void:
		var unused_n: int = _count_usable_unspent_dice()
		if unused_n > 0 and not _end_confirm_pending:
			_end_confirm_pending = true
			AudioManager.play_sfx("click", 0.04)
			if _end_lbl != null:
				_end_lbl.text = "end? (%d left)" % unused_n
				_end_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
			if _hint_lbl != null:
				_hint_lbl.text = "%d usable die left - click end again to pass turn" % unused_n
			return
		_end_confirm_pending = false
		AudioManager.play_sfx("end_turn", 0.04)
		_selected_hero_idx = -1
		end_turn_requested.emit()
	)
	tray.add_child(_btn_end)

	# Stunning Hover Popover: Live Hero Passive + All 6 Die Faces (hover any hero portrait in tray!)
	_hero_inspect_popup = Panel.new()
	_hero_inspect_popup.visible = false
	_hero_inspect_popup.position = Vector2(536, 408)
	_hero_inspect_popup.size = Vector2(848, 344)
	_hero_inspect_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.z_index = 18
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.06, 0.05, 0.09, 0.97)
	isb.border_color = Color(0.96, 0.80, 0.38, 0.98)
	isb.set_border_width_all(3)
	isb.set_corner_radius_all(10)
	isb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	isb.shadow_size = 24
	_hero_inspect_popup.add_theme_stylebox_override("panel", isb)
	add_child(_hero_inspect_popup)

	# Floating Drag-and-Drop Ghost Cursor (for dragging Shield/Heal/Strike dice onto targets)
	_drag_ghost = Panel.new()
	_drag_ghost.visible = false
	_drag_ghost.size = Vector2(168, 62)
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.z_index = 12
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(0.10, 0.08, 0.14, 0.94)
	gsb.border_color = Color(0.98, 0.86, 0.42, 0.98)
	gsb.set_border_width_all(2)
	gsb.set_corner_radius_all(8)
	_drag_ghost.add_theme_stylebox_override("panel", gsb)
	_drag_ghost_ico = TextureRect.new()
	_drag_ghost_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drag_ghost_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_drag_ghost_ico.position = Vector2(10, 9)
	_drag_ghost_ico.size = Vector2(44, 44)
	_drag_ghost_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.add_child(_drag_ghost_ico)
	_drag_ghost_lbl = _make_lbl("", Vector2(60, 14), Vector2(100, 34), 20, Color(0.98, 0.92, 0.72))
	_drag_ghost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.add_child(_drag_ghost_lbl)
	add_child(_drag_ghost)


func _process(delta: float) -> void:
	if not visible:
		return
	if not _pulse_boxes.is_empty():
		_pulse_t += delta * 4.2
		var glow: float = 0.5 + 0.5 * sin(_pulse_t)
		for entry in _pulse_boxes:
			var sb: StyleBoxFlat = entry["sb"]
			var base_col: Color = entry["base"]
			var hi_col: Color = entry["hi"]
			if sb != null:
				sb.border_color = base_col.lerp(hi_col, glow)
	if _drag_hero_idx >= 0 and _drag_active and _drag_ghost != null:
		_drag_ghost.global_position = get_global_mouse_position() - Vector2(84, 31)


func _input(event: InputEvent) -> void:
	if not visible or _drag_hero_idx < 0:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if not _drag_active and mm.position.distance_to(_drag_start_pos) > 14.0:
			_drag_active = true
			if _selected_hero_idx != _drag_hero_idx:
				_selected_hero_idx = _drag_hero_idx
				refresh(_run_state)
			if _drag_ghost != null:
				_drag_ghost.visible = true
				_drag_ghost.global_position = mm.global_position - Vector2(84, 31)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var dragged_idx: int = _drag_hero_idx
			var was_dragging: bool = _drag_active
			_cancel_drag()
			if was_dragging:
				_suppress_next_die_press = true
				call_deferred("_clear_drag_suppress")
				_handle_drag_drop(dragged_idx, mb.global_position)


func _clear_drag_suppress() -> void:
	_suppress_next_die_press = false


func _cancel_drag() -> void:
	_drag_hero_idx = -1
	_drag_active = false
	if _drag_ghost != null:
		_drag_ghost.visible = false


func _handle_drag_drop(hero_idx: int, drop_pos: Vector2) -> void:
	var c: Dictionary = _run_state.get("combat", {})
	var heroes: Array = c.get("heroes", [])
	if hero_idx < 0 or hero_idx >= heroes.size():
		return
	var rf: Dictionary = heroes[hero_idx].get("rolled_face", {})
	var tgt: String = str(rf.get("target", "enemy"))
	var kind: String = str(rf.get("kind", "blank"))
	if tgt in ["ally", "all_allies", "self"]:
		for i in range(_hero_cards.size()):
			var card := _hero_cards[i]
			if is_instance_valid(card) and card.get_global_rect().has_point(drop_pos):
				if not bool(heroes[i].get("alive", false)):
					return
				if tgt == "ally":
					if kind == "copy_die":
						var tk: String = str(heroes[i].get("rolled_face", {}).get("kind", "blank"))
						if i == hero_idx or tk == "blank" or tk == "copy_die":
							return
					allocate_requested.emit(hero_idx, "ally", i)
				else:
					allocate_requested.emit(hero_idx, tgt, 0)
				return
	if tgt in ["enemy", "all_enemies"]:
		var enemies: Array = c.get("enemies", [])
		for i in range(_enemy_cards.size()):
			var card := _enemy_cards[i]
			if is_instance_valid(card) and card.get_global_rect().has_point(drop_pos):
				if i < enemies.size() and not bool(enemies[i].get("alive", false)):
					return
				if tgt == "enemy":
					allocate_requested.emit(hero_idx, "enemy", i)
				else:
					allocate_requested.emit(hero_idx, tgt, 0)
				return


func refresh(run_state: Dictionary) -> void:
	_run_state = run_state if run_state != null else {}
	var c: Dictionary = _run_state.get("combat", {})
	if c.is_empty():
		return

	_bg_rect.texture = _tex(RogueliteCatalog.bg_res(str(c.get("bg", "01_cathedral_street.png"))))
	_turn_lbl.text = str(int(c.get("turn", 1)))
	_gold_lbl.text = str(int(_run_state.get("gold", 0)))

	# Reset HP animation baselines cleanly when entering a new encounter
	var c_key: String = "%s_%s_%d" % [str(_run_state.get("run_id", "")), str(_run_state.get("last_node_id", "")), int(c.get("act", 1))]
	if c_key != _prev_combat_key:
		_prev_combat_key = c_key
		_prev_hp_map.clear()
		_cancel_drag()

	# Validate selected die
	var heroes: Array = c.get("heroes", [])
	if _selected_hero_idx >= 0 and _selected_hero_idx < heroes.size():
		var sh: Dictionary = heroes[_selected_hero_idx]
		if not bool(sh.get("alive", false)) or bool(sh.get("used", false)) or str(sh.get("rolled_face", {}).get("kind", "blank")) == "blank":
			_selected_hero_idx = -1
	else:
		_selected_hero_idx = -1

	# Auto-select first usable unspent die for fastest flow
	if _selected_hero_idx == -1:
		for hi in range(heroes.size()):
			var hh: Dictionary = heroes[hi]
			if bool(hh.get("alive", false)) and not bool(hh.get("used", false)) and str(hh.get("rolled_face", {}).get("kind", "blank")) != "blank":
				_selected_hero_idx = hi
				break

	var sel_target_mode: String = ""
	var sel_kind: String = ""
	var sel_icon: String = ""
	if _selected_hero_idx >= 0:
		var sel_f: Dictionary = heroes[_selected_hero_idx].get("rolled_face", {})
		sel_target_mode = str(sel_f.get("target", ""))
		sel_kind = str(sel_f.get("kind", ""))
		sel_icon = str(sel_f.get("icon", sel_kind))
		var action_verb: String = sel_kind.replace("_", " ")
		if sel_target_mode == "enemy":
			_hint_lbl.text = "click or drag onto enemy (%s)" % action_verb
		elif sel_kind == "copy_die":
			_hint_lbl.text = "click or drag onto ally to copy die"
		elif sel_target_mode == "ally":
			_hint_lbl.text = "click or drag onto ally (%s)" % action_verb
		elif sel_target_mode == "self":
			_hint_lbl.text = "click die to apply (%s)" % action_verb
		elif sel_target_mode in ["all_enemies", "all_allies"]:
			_hint_lbl.text = "click die to cast (%s)" % action_verb
		else:
			_hint_lbl.text = ""
	else:
		_hint_lbl.text = "reroll or end"

	# Rebuild Duos & Relics
	for ch in _duo_row.get_children():
		ch.queue_free()
	for d in c.get("active_duos", []):
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		hb.tooltip_text = "%s: %s" % [str(d["name"]).to_lower(), str(d["desc"]).to_lower()]
		var di := TextureRect.new()
		di.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		di.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		di.custom_minimum_size = Vector2(32, 32)
		di.texture = _tex(RogueliteCatalog.ui_icon_res("icon_duo_synergy", "ui/icons_extra/status_stats/status_inspired.png"))
		hb.add_child(di)
		var dl := _make_lbl(str(d["name"]), Vector2.ZERO, Vector2(150, 32), 17, Color(0.98, 0.86, 0.44))
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(dl)
		_duo_row.add_child(hb)

	for ch in _relic_row.get_children():
		ch.queue_free()
	for rid_raw in _run_state.get("relics", []):
		var rid: String = str(rid_raw)
		var rm: Dictionary = RogueliteCatalog.RELICS.get(rid, {})
		var ri := TextureRect.new()
		ri.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ri.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ri.custom_minimum_size = Vector2(40, 40)
		ri.texture = _tex(RogueliteCatalog.icon_res(str(rm.get("icon", "item_lantern"))))
		ri.tooltip_text = "%s: %s" % [str(rm.get("name", rid)).to_lower(), str(rm.get("desc", "")).to_lower()]
		_relic_row.add_child(ri)

	# Rebuild Portrait Cards & Dice Tray
	_end_confirm_pending = false
	if _end_lbl != null:
		_end_lbl.text = "end"
		_end_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72))
	if _hero_inspect_popup != null:
		_hero_inspect_popup.visible = false
	_portrait_mats.clear()
	_pulse_boxes.clear()
	_hero_cards.clear()
	_enemy_cards.clear()
	var preview_delta: int = CombatEngine.eclipse_delta_for_face(heroes[_selected_hero_idx].get("rolled_face", {})) if _selected_hero_idx >= 0 else 0
	_update_eclipse_bar(int(c.get("eclipse", 0)), int(c.get("counters", {}).get("next_die_bonus", 0)), preview_delta)
	_rebuild_heroes(c, sel_target_mode, sel_kind, sel_icon)
	_rebuild_enemies(c, sel_target_mode, sel_kind, sel_icon)
	_rebuild_dice_tray(c)
	_rebuild_tincture_belt()

	# Play tactile VFX (lunges, hit shakes, slash/shield/heal flashes, callouts) from last action!
	var fx_list: Array = c.get("fx_events", [])
	if not fx_list.is_empty():
		var fx_copy: Array = fx_list.duplicate(true)
		c["fx_events"] = []
		call_deferred("_play_fx_events", fx_copy)

	var r_left: int = int(c.get("rerolls_left", 0))
	var h_used: int = int(c.get("counters", {}).get("hollow_rerolls_turn", 0))
	var h_max: int = int(c.get("hollow_rerolls_max", 3))
	var has_rerollable: bool = false
	var has_hollow_eligible: bool = false
	for hh in heroes:
		if bool(hh.get("alive", false)) and not bool(hh.get("used", false)) and not bool(hh.get("locked", false)):
			has_rerollable = true
			if int(hh.get("hp", 0)) > 2:
				has_hollow_eligible = true
	var is_hollow_mode: bool = (r_left <= 0 and has_rerollable and has_hollow_eligible and h_used < h_max)
	var can_reroll: bool = (r_left > 0 and has_rerollable) or is_hollow_mode
	if is_hollow_mode:
		_reroll_lbl.text = "hollow +2"
		_btn_reroll.tooltip_text = "hollow overclock (%d left): reroll unlocked dice for +2 power, -2 hp & +1 hollowed" % (h_max - h_used)
		_btn_reroll.modulate = Color(1.22, 0.56, 0.56, 1.0)
	else:
		_reroll_lbl.text = "reroll (%d)" % r_left
		_btn_reroll.tooltip_text = "safe reroll unlocked dice (%d free left this turn)" % r_left
		_btn_reroll.modulate = Color.WHITE if can_reroll else Color(0.55, 0.55, 0.60, 0.65)
	_btn_reroll.disabled = not can_reroll

	var can_undo: bool = not (c.get("undo_stack", []) as Array).is_empty()
	var undo_blocked_tinc: bool = (not can_undo) and bool((c.get("counters", {}) as Dictionary).get("undo_blocked_tincture", false))
	var undo_lbl: Label = _btn_undo.get_meta("_lbl")
	if undo_lbl != null:
		undo_lbl.text = "undo (blocked)" if undo_blocked_tinc else "undo"
	_btn_undo.tooltip_text = "undo blocked after drinking a tincture" if undo_blocked_tinc else "undo last die cast this turn (clears on reroll or tincture)"
	_btn_undo.disabled = not can_undo
	_btn_undo.modulate = Color.WHITE if can_undo else Color(0.55, 0.55, 0.60, 0.65)


static func _enemy_targeted_hero_indices(c: Dictionary) -> Dictionary:
	var targeted := {}
	var heroes: Array = c.get("heroes", [])
	var enemies: Array = c.get("enemies", [])
	for en in enemies:
		if not bool(en.get("alive", false)):
			continue
		var it: Dictionary = en.get("intent", {})
		if it.is_empty():
			continue
		if CombatEngine.effective_enemy_intent_value(c, en) <= 0:
			continue
		var ikind: String = str(it.get("kind", ""))
		if ikind in ["attack_all", "poison_all"]:
			for hi in range(heroes.size()):
				if bool(heroes[hi].get("alive", false)):
					targeted[hi] = true
		elif ikind in ["attack", "shock", "hollow", "poison"]:
			var ti: int = int(it.get("target_hero_idx", 0))
			if ti < 0 or ti >= heroes.size() or not bool(heroes[ti].get("alive", false)):
				ti = -1
				for hi_fb in range(heroes.size()):
					if bool(heroes[hi_fb].get("alive", false)):
						ti = hi_fb
						break
			if ti >= 0:
				targeted[ti] = true
	return targeted


func _rebuild_heroes(c: Dictionary, sel_target_mode: String, sel_kind: String, sel_icon: String) -> void:
	for ch in _heroes_box.get_children():
		ch.queue_free()
	var heroes: Array = c.get("heroes", [])
	var previews: Array = c.get("preview", [])
	var targeted_heroes: Dictionary = _enemy_targeted_hero_indices(c)
	for i in range(heroes.size()):
		var h: Dictionary = heroes[i]
		var alive: bool = bool(h.get("alive", false))
		var is_targeted_by_enemy: bool = alive and bool(targeted_heroes.get(i, false))
		var is_valid_ally_target: bool = (alive and sel_target_mode == "ally" and _selected_hero_idx >= 0)
		var is_auto_ally_cast: bool = (alive and sel_target_mode in ["all_allies", "self"] and _selected_hero_idx >= 0 and (sel_target_mode == "all_allies" or i == _selected_hero_idx))
		if is_valid_ally_target and sel_kind == "copy_die":
			var tgt_kind: String = str(h.get("rolled_face", {}).get("kind", "blank"))
			if i == _selected_hero_idx or tgt_kind == "blank" or tgt_kind == "copy_die":
				is_valid_ally_target = false
		var is_clickable_ally: bool = is_valid_ally_target or is_auto_ally_cast
		var is_sel_hero: bool = (i == _selected_hero_idx)
		var prev: Dictionary = previews[i] if i < previews.size() else {}
		var inc_dmg: int = int(prev.get("after_shield", 0))
		var is_lethal: bool = bool(prev.get("lethal", false))

		var card := Button.new()
		card.custom_minimum_size = Vector2(640, 208)
		card.disabled = not is_clickable_ally
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_clickable_ally else Control.CURSOR_ARROW
		card.set_meta("enemy_targeted", is_targeted_by_enemy)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.06, 0.09, 0.90) if alive else Color(0.05, 0.04, 0.06, 0.58)
		# Context-driven glow: gold/emerald when selected die targets hero, red when targeted by enemy intent!
		var is_self_glow: bool = (is_auto_ally_cast and sel_target_mode == "self")
		if is_self_glow:
			sb.border_color = Color(0.98, 0.84, 0.36)
			sb.shadow_color = Color(0.98, 0.80, 0.28, 0.52)
			sb.shadow_size = 18
			_pulse_boxes.append({"sb": sb, "base": Color(0.86, 0.68, 0.24), "hi": Color(1.0, 0.94, 0.58)})
		elif is_clickable_ally:
			sb.border_color = Color(0.32, 0.94, 0.66)
			sb.shadow_color = Color(0.18, 0.86, 0.58, 0.50)
			sb.shadow_size = 18
			_pulse_boxes.append({"sb": sb, "base": Color(0.24, 0.78, 0.58), "hi": Color(0.66, 1.0, 0.86)})
		elif is_targeted_by_enemy:
			sb.border_color = Color(0.96, 0.24, 0.24)
			sb.shadow_color = Color(0.96, 0.14, 0.18, 0.78)
			sb.shadow_size = 22
			_pulse_boxes.append({"sb": sb, "base": Color(0.76, 0.16, 0.18), "hi": Color(1.0, 0.40, 0.36)})
		else:
			sb.border_color = Color(0.42, 0.36, 0.28)
			sb.shadow_color = Color(0, 0, 0, 0.65)
			sb.shadow_size = 12
		sb.set_border_width_all(3 if (is_clickable_ally or is_targeted_by_enemy) else 2)
		sb.set_corner_radius_all(8)
		sb.shadow_offset = Vector2(0, 0) if (is_self_glow or is_clickable_ally or is_targeted_by_enemy) else Vector2(0, 6)
		card.add_theme_stylebox_override("normal", sb)
		card.add_theme_stylebox_override("disabled", sb)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.border_color = Color(0.60, 1.0, 0.72)
		card.add_theme_stylebox_override("hover", sbh)
		card.add_theme_stylebox_override("pressed", sbh)

		if is_targeted_by_enemy:
			var pt_glow := Panel.new()
			pt_glow.position = Vector2(10, 10)
			pt_glow.size = Vector2(266, 188)
			pt_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var pgsb := StyleBoxFlat.new()
			pgsb.bg_color = Color(0.96, 0.14, 0.18, 0.10)
			pgsb.border_color = Color(0.96, 0.24, 0.24, 0.90)
			pgsb.set_border_width_all(2)
			pgsb.set_corner_radius_all(6)
			pgsb.shadow_color = Color(0.96, 0.14, 0.18, 0.55)
			pgsb.shadow_size = 10
			pgsb.shadow_offset = Vector2(0, 0)
			pt_glow.add_theme_stylebox_override("panel", pgsb)
			_pulse_boxes.append({"sb": pgsb, "base": Color(0.76, 0.16, 0.18, 0.88), "hi": Color(1.0, 0.40, 0.36, 0.98)})
			card.add_child(pt_glow)

		# Living Portrait
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), str(h.get("expression", "calm"))))
		pt.position = Vector2(12, 12)
		pt.size = Vector2(262, 184)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not alive:
			pt.modulate = Color(0.42, 0.40, 0.44, 0.70)
		elif _living_shader != null:
			var pm := ShaderMaterial.new()
			pm.shader = _living_shader
			pm.set_shader_parameter("enabled", _living_enabled)
			pm.set_shader_parameter("phase_offset", float(i) * 1.7)
			pt.material = pm
			_portrait_mats.append(pm)
		card.add_child(pt)

		# Right info block inside hero card
		var tier_n: int = int(h.get("tier", 1))
		var tier_tag: String = (" (t%d)" % tier_n) if tier_n > 1 else ""
		var nm := _make_lbl(str(h["name"]).split(",")[0] + tier_tag, Vector2(286, 12), Vector2(240, 32), 25, Color(0.96, 0.84, 0.50))
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)

		# Incoming / Lethal icon pill (top right of hero card)
		if alive and (is_lethal or inc_dmg > 0):
			var w_ico := _make_ico(
				_tex(RogueliteCatalog.ui_icon_res("icon_lethal_skull" if is_lethal else "icon_intent_attack", "ui/icons_extra/status_stats/status_wounded.png")),
				Vector2(534, 10), Vector2(36, 36), "lethal incoming!" if is_lethal else "unblocked incoming damage"
			)
			card.add_child(w_ico)
			var wl := _make_lbl("-%d" % inc_dmg, Vector2(574, 12), Vector2(58, 34), 24, Color(1.0, 0.28, 0.28) if is_lethal else Color(0.98, 0.66, 0.36))
			wl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(wl)

		# Animated HP Bar (smooth rising heal / trailing damage transition!) + Shield Icon
		var h_cur_hp: int = int(h["hp"])
		var h_max_hp: int = maxi(1, int(h["hp_max"]))
		var h_key: String = "h_%s" % str(h["id"])
		var h_prev_hp: int = int(_prev_hp_map.get(h_key, h_cur_hp))
		_prev_hp_map[h_key] = h_cur_hp
		_build_animated_hp_bar(card, Vector2(286, 52), Vector2(228, 26), h_prev_hp, h_cur_hp, h_max_hp, RogueliteCatalog.hp_color(h_cur_hp, h_max_hp))

		if int(h.get("shield", 0)) > 0:
			card.add_child(_make_ico(_tex("res://assets/ui/rpg_systems/classes_stats/class_vanguard.png"), Vector2(524, 48), Vector2(34, 34), "shield (%d): blocks incoming damage this turn (resets next turn unless iron wall duo is active)" % int(h["shield"])))
			var shl := _make_lbl(str(int(h["shield"])), Vector2(560, 48), Vector2(60, 32), 24, Color(0.56, 0.86, 1.0))
			shl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(shl)

		# Status Icon Row
		var st_row := HBoxContainer.new()
		st_row.position = Vector2(286, 88)
		st_row.size = Vector2(338, 36)
		st_row.add_theme_constant_override("separation", 8)
		st_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(st_row)
		_populate_statuses(st_row, h.get("statuses", {}))

		# Short 3-5 Word Floating Combat Bark (cleanly above target pill — zero overlap!)
		var bark_s: String = str(h.get("bark", "")).to_lower()
		if not bark_s.is_empty():
			var bl := _make_lbl("\"%s\"" % bark_s, Vector2(286, 124), Vector2(338, 34), 19, Color(0.94, 0.88, 0.74))
			bl.clip_text = true
			bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(bl)

		# Clear Visual Target Pill matching exact target color language (Gold=Self, Emerald=Ally)
		if is_clickable_ally and not sel_kind.is_empty():
			var pill_txt: String = ("click -> " + sel_kind.replace("_", " ")) if is_valid_ally_target else ("click -> self" if is_self_glow else "click -> all")
			var p_bg := Color(0.28, 0.22, 0.08, 0.95) if is_self_glow else Color(0.10, 0.30, 0.22, 0.95)
			var p_bd := Color(1.0, 0.88, 0.44) if is_self_glow else Color(0.46, 1.0, 0.74)
			_add_target_pill(card, Vector2(442, 160), Vector2(186, 36), _tex(RogueliteCatalog.icon_res(sel_icon)), pill_txt, p_bg, p_bd)

		var cap_i: int = i
		var cap_mode: String = sel_target_mode
		card.pressed.connect(func() -> void:
			if _selected_hero_idx >= 0:
				if cap_mode == "ally":
					allocate_requested.emit(_selected_hero_idx, "ally", cap_i)
				elif cap_mode in ["all_allies", "self"]:
					allocate_requested.emit(_selected_hero_idx, cap_mode, 0)
		)
		_heroes_box.add_child(card)
		_hero_cards.append(card)


func _rebuild_enemies(c: Dictionary, sel_target_mode: String, sel_kind: String, sel_icon: String) -> void:
	for ch in _enemies_box.get_children():
		ch.queue_free()
	var enemies: Array = c.get("enemies", [])
	var heroes: Array = c.get("heroes", [])
	for i in range(enemies.size()):
		var en: Dictionary = enemies[i]
		var alive: bool = bool(en.get("alive", false))
		var is_valid_target: bool = (alive and sel_target_mode in ["enemy", "all_enemies"] and _selected_hero_idx >= 0)

		var card := Button.new()
		card.custom_minimum_size = Vector2(640, 208)
		card.disabled = not is_valid_target
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_valid_target else Control.CURSOR_ARROW
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.05, 0.08, 0.90) if alive else Color(0.05, 0.04, 0.06, 0.45)
		sb.border_color = Color(0.32, 0.82, 1.0) if is_valid_target else (Color(0.86, 0.28, 0.30) if bool(en.get("is_boss", false)) else Color(0.46, 0.32, 0.32))
		sb.set_border_width_all(4 if is_valid_target else (3 if bool(en.get("is_boss", false)) else 2))
		sb.set_corner_radius_all(8)
		sb.shadow_color = Color(0.18, 0.74, 1.0, 0.88) if is_valid_target else Color(0, 0, 0, 0.65)
		sb.shadow_size = 26 if is_valid_target else 12
		sb.shadow_offset = Vector2(0, 0) if is_valid_target else Vector2(0, 6)
		if is_valid_target:
			_pulse_boxes.append({"sb": sb, "base": Color(0.24, 0.74, 1.0), "hi": Color(0.76, 0.96, 1.0)})
		card.add_theme_stylebox_override("normal", sb)
		card.add_theme_stylebox_override("disabled", sb)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.border_color = Color(0.82, 0.98, 1.0)
		sbh.shadow_color = Color(0.36, 0.88, 1.0, 0.98)
		sbh.shadow_size = 30
		card.add_theme_stylebox_override("hover", sbh)
		card.add_theme_stylebox_override("pressed", sbh)

		# Enemy Living Portrait on RIGHT edge of card
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(en["portrait_id"]), str(en.get("expression", "aggression"))))
		pt.position = Vector2(366, 12)
		pt.size = Vector2(262, 184)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not alive:
			pt.modulate = Color(0.38, 0.34, 0.38, 0.55)
		elif _living_shader != null:
			var pm := ShaderMaterial.new()
			pm.shader = _living_shader
			pm.set_shader_parameter("enabled", _living_enabled)
			pm.set_shader_parameter("phase_offset", float(i) * 2.3 + 4.0)
			pt.material = pm
			_portrait_mats.append(pm)
		card.add_child(pt)

		# Name + HP + Shield on LEFT side of enemy card
		var is_boss_en: bool = bool(en.get("is_boss", false))
		var nm := _make_lbl(str(en["name"]).split(",")[0], Vector2(16, 12), Vector2(306 if is_boss_en else 340, 32), 24, Color(0.98, 0.62, 0.56) if is_boss_en else Color(0.94, 0.86, 0.78))
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)

		if is_boss_en:
			var tr: Dictionary = en.get("trait", {})
			var p2: Dictionary = en.get("phase2", {})
			var p2_active: bool = int(en.get("phase", 1)) >= 2
			var tip_lines: Array[String] = []
			if not tr.is_empty():
				tip_lines.append("%s: %s" % [str(tr.get("name", "trait")).to_lower(), str(tr.get("desc", "")).to_lower()])
			if not p2.is_empty():
				tip_lines.append("phase ii (%s): %s" % [("active!" if p2_active else "50% hp"), str(p2.get("desc", "")).to_lower()])
			var p2_badge := TextureRect.new()
			p2_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			p2_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			p2_badge.texture = _tex(RogueliteCatalog.icon_res("boss_phase2"))
			p2_badge.position = Vector2(328, 14)
			p2_badge.size = Vector2(26, 26)
			p2_badge.mouse_filter = Control.MOUSE_FILTER_PASS
			p2_badge.tooltip_text = "\n".join(tip_lines)
			p2_badge.modulate = Color(1.3, 0.72, 0.42, 1.0) if p2_active else Color(0.96, 0.86, 0.56, 0.88)
			card.add_child(p2_badge)

		# Hoverable Enemy Intent-Pool Inspector on portrait & name header
		var cap_en: Dictionary = en
		for hit_rect in [Rect2(366, 12, 262, 184), Rect2(16, 12, 306 if is_boss_en else 340, 32)]:
			var en_insp := Control.new()
			en_insp.position = hit_rect.position
			en_insp.size = hit_rect.size
			en_insp.mouse_filter = Control.MOUSE_FILTER_PASS
			en_insp.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_valid_target else Control.CURSOR_HELP
			en_insp.mouse_entered.connect(func() -> void: _show_enemy_inspect_popup(cap_en))
			en_insp.mouse_exited.connect(func() -> void:
				if _hero_inspect_popup != null:
					_hero_inspect_popup.visible = false
			)
			card.add_child(en_insp)

		var e_cur_hp: int = int(en["hp"])
		var e_max_hp: int = maxi(1, int(en["hp_max"]))
		var e_key: String = "e_%s" % str(en["uid"])
		var e_prev_hp: int = int(_prev_hp_map.get(e_key, e_cur_hp))
		_prev_hp_map[e_key] = e_cur_hp
		_build_animated_hp_bar(card, Vector2(16, 52), Vector2(236, 26), e_prev_hp, e_cur_hp, e_max_hp, RogueliteCatalog.hp_color(e_cur_hp, e_max_hp), is_boss_en)

		if int(en.get("shield", 0)) > 0:
			card.add_child(_make_ico(_tex("res://assets/ui/rpg_systems/classes_stats/class_vanguard.png"), Vector2(262, 48), Vector2(34, 34), "enemy shield"))
			var shl := _make_lbl(str(int(en["shield"])), Vector2(298, 48), Vector2(56, 32), 24, Color(0.56, 0.86, 1.0))
			shl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(shl)

		# Enemy Status Icons
		var st_row := HBoxContainer.new()
		st_row.position = Vector2(16, 86)
		st_row.size = Vector2(340, 34)
		st_row.add_theme_constant_override("separation", 8)
		st_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(st_row)
		_populate_statuses(st_row, en.get("statuses", {}))

		# VISUAL TELEGRAPHED INTENT PILL: [Intent Icon] + [Value] -> [Mini Target Hero Portrait or ALL]
		var it: Dictionary = en.get("intent", {})
		if alive and not it.is_empty():
			var intent_bar := Panel.new()
			intent_bar.position = Vector2(16, 128)
			intent_bar.size = Vector2(336, 64)
			intent_bar.mouse_filter = Control.MOUSE_FILTER_PASS
			card.add_child(intent_bar)

			var ikind: String = str(it.get("kind", "attack"))
			var raw_val: int = int(it.get("value", 0))
			var ival: int = CombatEngine.effective_enemy_intent_value(c, en)
			intent_bar.tooltip_text = _intent_tip(ikind, ival, str(it.get("label", ikind)))
			var i_ico := _intent_icon_tex(ikind)
			intent_bar.add_child(_make_ico(i_ico, Vector2(12, 10), Vector2(44, 44), _intent_tip(ikind, ival, str(it.get("label", ikind)))))

			var iv_col := Color(0.58, 0.88, 1.0) if ival == 0 else (Color(1.0, 0.24, 0.24) if (ival > raw_val and ikind in ["attack", "attack_all", "shock", "hollow"]) else (Color(0.58, 0.88, 1.0) if (ival < raw_val and ikind in ["attack", "attack_all", "shock", "hollow"]) else (Color(1.0, 0.44, 0.40) if ikind in ["attack", "attack_all", "shock", "hollow"] else Color(0.62, 0.90, 1.0))))
			var ivl := _make_lbl(str(ival), Vector2(64, 12), Vector2(64, 40), 34, iv_col)
			ivl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			intent_bar.add_child(ivl)

			if ikind in ["attack_all", "poison_all"]:
				var all_l := _make_lbl("-> all", Vector2(138, 16), Vector2(180, 34), 24, Color(0.98, 0.72, 0.48))
				all_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
				intent_bar.add_child(all_l)
			elif ikind in ["shield", "heal_self"]:
				var self_l := _make_lbl("self", Vector2(138, 16), Vector2(180, 34), 24, Color(0.76, 0.88, 0.96))
				self_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
				intent_bar.add_child(self_l)
			else:
				var ti: int = int(it.get("target_hero_idx", 0))
				if ti < 0 or ti >= heroes.size() or not bool(heroes[ti].get("alive", false)):
					ti = -1
					for hi_fb in range(heroes.size()):
						if bool(heroes[hi_fb].get("alive", false)):
							ti = hi_fb
							break
				if ti >= 0 and ti < heroes.size():
					var arr := _make_lbl("->", Vector2(132, 16), Vector2(44, 34), 24, Color(0.92, 0.84, 0.70))
					arr.mouse_filter = Control.MOUSE_FILTER_IGNORE
					intent_bar.add_child(arr)
					var th_ico := TextureRect.new()
					th_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					th_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					th_ico.texture = _tex(RogueliteCatalog.portrait_res(str(heroes[ti]["id"]), "calm"))
					th_ico.position = Vector2(182, 6)
					th_ico.size = Vector2(74, 52)
					th_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
					intent_bar.add_child(th_ico)

		if is_valid_target and not sel_kind.is_empty():
			var prev_atk: Dictionary = CombatEngine.preview_attack_on_enemy(c, _selected_hero_idx, i)
			var e_pill: String = "click -> " + sel_kind.replace("_", " ")
			var pill_bg := Color(0.06, 0.18, 0.34, 0.95)
			var pill_bd := Color(0.45, 0.88, 1.0)
			if not prev_atk.is_empty():
				var hp_d: int = int(prev_atk.get("hp_dmg", 0))
				if bool(prev_atk.get("lethal", false)):
					e_pill = "kill! (-%d)" % hp_d
					pill_bg = Color(0.42, 0.08, 0.14, 0.96)
					pill_bd = Color(1.0, 0.84, 0.38)
				elif bool(prev_atk.get("execute_2x", false)):
					e_pill = "2x exec (-%d)" % hp_d
					pill_bg = Color(0.36, 0.20, 0.06, 0.96)
					pill_bd = Color(1.0, 0.82, 0.34)
				elif sel_kind == "poison":
					e_pill = "click -> +%d poison" % int(prev_atk.get("val", 0))
				elif sel_kind == "steal_shield":
					var st_n: int = int(prev_atk.get("stolen", 0))
					if st_n > 0:
						e_pill = "steal %d (+%d sh)" % [st_n, st_n * 2]
					else:
						e_pill = "no shield (0)"
						pill_bg = Color(0.14, 0.14, 0.18, 0.94)
						pill_bd = Color(0.55, 0.55, 0.60)
				elif hp_d > 0:
					e_pill = "click -> -%d%s" % [hp_d, " (pierce)" if (bool(prev_atk.get("pierce", false)) and int(en.get("shield", 0)) > 0) else ""]
				elif int(prev_atk.get("raw_dmg", 0)) > 0:
					e_pill = "blocked (-%d sh)" % int(prev_atk.get("raw_dmg", 0))
			_add_target_pill(card, Vector2(376, 160), Vector2(242, 34), _tex(RogueliteCatalog.icon_res(sel_icon)), e_pill, pill_bg, pill_bd)

		var cap_i: int = i
		var cap_emode: String = sel_target_mode
		card.pressed.connect(func() -> void:
			if _selected_hero_idx >= 0:
				if cap_emode == "enemy":
					allocate_requested.emit(_selected_hero_idx, "enemy", cap_i)
				elif cap_emode == "all_enemies":
					allocate_requested.emit(_selected_hero_idx, "all_enemies", 0)
		)
		_enemies_box.add_child(card)
		_enemy_cards.append(card)


func _rebuild_dice_tray(c: Dictionary) -> void:
	for ch in _dice_row.get_children():
		ch.queue_free()
	var heroes: Array = c.get("heroes", [])
	for i in range(heroes.size()):
		var h: Dictionary = heroes[i]
		var alive: bool = bool(h.get("alive", false))
		var used: bool = bool(h.get("used", false))
		var locked: bool = bool(h.get("locked", false))
		var rf: Dictionary = h.get("rolled_face", {})
		var kind: String = str(rf.get("kind", "blank"))
		var is_blank: bool = (kind == "blank")
		var is_sel: bool = (i == _selected_hero_idx and alive and not used and not is_blank)

		var holder := Panel.new()
		holder.custom_minimum_size = Vector2(364, 244)
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(0.16, 0.13, 0.08, 0.96) if is_sel else (Color(0.08, 0.08, 0.11, 0.94) if (alive and not used) else Color(0.05, 0.05, 0.07, 0.55))
		hsb.border_color = Color(0.98, 0.82, 0.36) if is_sel else (Color(0.56, 0.82, 0.98) if locked else Color(0.44, 0.36, 0.26))
		hsb.set_border_width_all(3 if (is_sel or locked) else 2)
		hsb.set_corner_radius_all(8)
		holder.add_theme_stylebox_override("panel", hsb)
		_dice_row.add_child(holder)

		# Hero mini portrait + name + Live 6-Face/Passive Inspector trigger + Lock Padlock
		var insp_hit := Button.new()
		insp_hit.flat = true
		insp_hit.position = Vector2(6, 4)
		insp_hit.size = Vector2(292, 46)
		insp_hit.mouse_default_cursor_shape = Control.CURSOR_HELP
		insp_hit.tooltip_text = "hover to inspect passive & all 6 die faces"
		var cap_h_insp: Dictionary = h
		insp_hit.mouse_entered.connect(func() -> void: _show_hero_inspect_popup(cap_h_insp))
		insp_hit.mouse_exited.connect(func() -> void:
			if _hero_inspect_popup != null:
				_hero_inspect_popup.visible = false
		)
		holder.add_child(insp_hit)

		var mini_p := TextureRect.new()
		mini_p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mini_p.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), "calm"))
		mini_p.position = Vector2(4, 4)
		mini_p.size = Vector2(56, 40)
		mini_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		insp_hit.add_child(mini_p)

		var hn := _make_lbl(str(h["name"]).split(",")[0], Vector2(66, 8), Vector2(196, 32), 21, Color(0.94, 0.86, 0.72))
		hn.clip_text = true
		hn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		insp_hit.add_child(hn)

		var i_badge := _make_lbl("i", Vector2(266, 10), Vector2(24, 28), 18, Color(0.76, 0.86, 0.96, 0.88))
		i_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		i_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		insp_hit.add_child(i_badge)

		var lock_btn := _make_sq_btn(_tex(RogueliteCatalog.ui_icon_res("icon_lock_padlock", "ui/icons_extra/utility/icon_locked_padlock.png")), Vector2(304, 6), Vector2(46, 46), "lock die against reroll")
		lock_btn.disabled = (not alive or used)
		lock_btn.modulate = Color(1.2, 1.1, 0.6, 1.0) if locked else Color(0.62, 0.62, 0.68, 0.70)
		var cap_i: int = i
		var cap_was_locked: bool = locked
		lock_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("unlock" if cap_was_locked else "lock", 0.04)
			toggle_lock_requested.emit(cap_i)
		)
		holder.add_child(lock_btn)

		# Clickable Main Die Face Button (Big Hi-Bit Ability Icon + Bold Value Number!)
		var die_btn := Button.new()
		die_btn.position = Vector2(12, 56)
		die_btn.size = Vector2(340, 176)
		die_btn.disabled = (not alive or used or is_blank)
		die_btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if die_btn.disabled else Control.CURSOR_POINTING_HAND
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color(0.11, 0.09, 0.13, 0.90)
		dsb.border_color = Color(0.50, 0.42, 0.30, 0.80)
		dsb.set_border_width_all(1)
		dsb.set_corner_radius_all(6)
		die_btn.add_theme_stylebox_override("normal", dsb)
		die_btn.add_theme_stylebox_override("disabled", dsb)
		var dsbh := dsb.duplicate() as StyleBoxFlat
		dsbh.bg_color = Color(0.20, 0.16, 0.10, 0.96)
		die_btn.add_theme_stylebox_override("hover", dsbh)
		die_btn.add_theme_stylebox_override("pressed", dsbh)
		var base_v: int = int(rf.get("value", 0))
		var eff_v: int = CombatEngine._effective_face_value(c, h, rf) if (alive and not is_blank) else 0
		var kw_tip_str: String = _keyword_tip(str(rf.get("keyword", "")))
		var val_delta_tip: String = ""
		if alive and not is_blank and kind != "copy_die" and eff_v != base_v:
			val_delta_tip = "\nvalue: %d (base %d, %+d)" % [eff_v, base_v, eff_v - base_v]
		die_btn.tooltip_text = "%s (%s)%s%s" % [
			str(rf.get("label", kind)).to_lower(),
			str(rf.get("target", "")).replace("_", " "),
			val_delta_tip,
			("\n" + kw_tip_str) if not kw_tip_str.is_empty() else "",
		]

		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex(RogueliteCatalog.icon_res(str(rf.get("icon", kind))))
		ico.position = Vector2(22, 34)
		ico.size = Vector2(110, 110)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if used or not alive:
			ico.modulate = Color(0.45, 0.45, 0.50, 0.45)
		die_btn.add_child(ico)

		var v_txt: String = "done" if used else ("-" if (is_blank or not alive or kind == "copy_die") else str(eff_v))
		var v_col: Color = Color(0.55, 0.55, 0.60) if (used or is_blank or not alive or kind == "copy_die") else (Color(0.56, 1.0, 0.56) if eff_v > base_v else (Color(1.0, 0.44, 0.42) if eff_v < base_v else Color(0.98, 0.88, 0.48)))
		var vl := _make_lbl(v_txt, Vector2(146, 28), Vector2(180, 68), 54 if not used else 32, v_col)
		vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		die_btn.add_child(vl)

		var kw: String = str(rf.get("keyword", ""))
		if kw in ["cantrip", "vampiric", "cleave"]:
			var kw_ico := _make_ico(_tex("res://assets/ui/roguelite/icon_%s.png" % kw), Vector2(292, 12), Vector2(36, 36), _keyword_tip(kw))
			kw_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			die_btn.add_child(kw_ico)
		var short_sub: String = kind.replace("_", " ")
		var sl := _make_lbl(short_sub, Vector2(146, 110), Vector2(184, 50), 21, Color(0.88, 0.85, 0.78))
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		die_btn.add_child(sl)

		var cap_target: String = str(rf.get("target", "enemy"))
		var cap_kind: String = kind
		var cap_icon: String = str(rf.get("icon", kind))
		if alive and not used and not is_blank:
			# Press-and-drag support on targeted dice
			die_btn.button_down.connect(func() -> void:
				_drag_hero_idx = cap_i
				_drag_start_pos = get_viewport().get_mouse_position()
				_drag_active = false
				if _drag_ghost_ico != null:
					_drag_ghost_ico.texture = _tex(RogueliteCatalog.icon_res(cap_icon))
				if _drag_ghost_lbl != null:
					_drag_ghost_lbl.text = cap_kind.replace("_", " ")
			)

		# 1-Click Auto-Apply for self / all_allies / all_enemies / single-valid-target actions!
		die_btn.pressed.connect(func() -> void:
			if _drag_active or _suppress_next_die_press:
				return
			_cancel_drag()
			if cap_target in ["all_enemies", "all_allies", "self"]:
				allocate_requested.emit(cap_i, cap_target, 0)
				return
			# Auto-apply if there is literally only 1 valid target (zero extra clicks!)
			var c_now: Dictionary = _run_state.get("combat", {})
			if cap_target == "ally":
				var valid_allies: Array[int] = []
				var hs: Array = c_now.get("heroes", [])
				for hi in range(hs.size()):
					if not bool(hs[hi].get("alive", false)):
						continue
					if cap_kind == "copy_die":
						var tk: String = str(hs[hi].get("rolled_face", {}).get("kind", "blank"))
						if hi == cap_i or tk == "blank" or tk == "copy_die":
							continue
					valid_allies.append(hi)
				if valid_allies.size() == 1:
					allocate_requested.emit(cap_i, "ally", valid_allies[0])
					return
			elif cap_target == "enemy":
				var valid_enemies: Array[int] = []
				var es: Array = c_now.get("enemies", [])
				for ei in range(es.size()):
					if bool(es[ei].get("alive", false)):
						valid_enemies.append(ei)
				if valid_enemies.size() == 1:
					allocate_requested.emit(cap_i, "enemy", valid_enemies[0])
					return
			AudioManager.play_sfx("click", 0.05)
			_selected_hero_idx = cap_i
			refresh(_run_state)
		)
		holder.add_child(die_btn)


func _build_animated_hp_bar(parent: Control, pos: Vector2, sz: Vector2, prev_hp: int, cur_hp: int, max_hp: int, fill_col: Color, show_phase_notch: bool = false) -> void:
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.14, 0.05, 0.07, 0.95)
	hp_bg.position = pos
	hp_bg.size = sz
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hp_bg)

	var inner_w: float = sz.x - 4.0
	var inner_h: float = sz.y - 4.0
	var prev_r: float = clampf(float(prev_hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	var cur_r: float = clampf(float(cur_hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)

	var hp_trail := ColorRect.new()
	hp_trail.position = Vector2(pos.x + 2.0, pos.y + 2.0)
	hp_trail.size = Vector2(inner_w * prev_r, inner_h)
	hp_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hp_trail)

	var hp_fill := ColorRect.new()
	hp_fill.color = fill_col
	hp_fill.position = Vector2(pos.x + 2.0, pos.y + 2.0)
	hp_fill.size = Vector2(inner_w * prev_r, inner_h)
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hp_fill)

	if cur_hp < prev_hp:
		# Damage transition: crisp fill drop + lingering gold-white ghost trail
		hp_trail.color = Color(1.0, 0.84, 0.44, 0.95)
		var tw_f := hp_fill.create_tween()
		tw_f.tween_property(hp_fill, "size:x", inner_w * cur_r, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var tw_t := hp_trail.create_tween()
		tw_t.tween_interval(0.10)
		tw_t.tween_property(hp_trail, "size:x", inner_w * cur_r, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_spawn_hp_delta(parent, Vector2(pos.x + sz.x - 18.0, pos.y - 26.0), "-%d" % (prev_hp - cur_hp), Color(1.0, 0.36, 0.32))
	elif cur_hp > prev_hp:
		# Heal transition: emerald target preview + smooth rising fill
		hp_trail.color = Color(0.32, 0.96, 0.58, 0.95)
		hp_trail.size.x = inner_w * cur_r
		var tw_h := hp_fill.create_tween()
		tw_h.tween_property(hp_fill, "size:x", inner_w * cur_r, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_spawn_hp_delta(parent, Vector2(pos.x + sz.x - 18.0, pos.y - 26.0), "+%d" % (cur_hp - prev_hp), Color(0.38, 1.0, 0.62))
	else:
		hp_trail.visible = false
		hp_fill.size.x = inner_w * cur_r

	if show_phase_notch:
		var notch := ColorRect.new()
		notch.color = Color(0.98, 0.82, 0.34, 0.90)
		notch.position = Vector2(pos.x + sz.x * 0.5 - 1.0, pos.y)
		notch.size = Vector2(2.0, sz.y)
		notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(notch)

	var hpl := _make_lbl("%d/%d" % [cur_hp, max_hp], pos, sz, 19, Color.WHITE)
	hpl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hpl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hpl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.96))
	hpl.add_theme_constant_override("outline_size", 4)
	hpl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	hpl.add_theme_constant_override("shadow_offset_x", 1)
	hpl.add_theme_constant_override("shadow_offset_y", 2)
	hpl.add_theme_constant_override("shadow_outline_size", 2)
	hpl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hpl)


func _spawn_hp_delta(parent: Control, pos: Vector2, txt: String, col: Color) -> void:
	var dl := _make_lbl(txt, Vector2(pos.x - 110.0, pos.y), Vector2(220, 30), 23, col)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.04))
	dl.add_theme_constant_override("outline_size", 5)
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dl.z_index = 3
	parent.add_child(dl)
	var tw := dl.create_tween().set_parallel(true)
	tw.tween_property(dl, "position:y", pos.y - 28.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(dl, "modulate:a", 0.0, 0.72).set_delay(0.18)
	tw.chain().tween_callback(dl.queue_free)


func _add_target_pill(parent: Control, pos: Vector2, sz: Vector2, icon_tex: Texture2D, txt: String, bg_col: Color, border_col: Color) -> void:
	var pill := Panel.new()
	pill.position = pos
	pill.size = sz
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = bg_col
	psb.border_color = border_col
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(6)
	pill.add_theme_stylebox_override("panel", psb)
	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = icon_tex
	ico.position = Vector2(6, 4)
	ico.size = Vector2(sz.y - 8.0, sz.y - 8.0)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(ico)
	var lbl := _make_lbl(txt, Vector2(sz.y + 4.0, 4), Vector2(sz.x - sz.y - 8.0, sz.y - 8.0), 16, Color(0.98, 0.96, 0.90))
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	parent.add_child(pill)


func _update_eclipse_bar(eclipse_val: int, next_bonus: int, preview_delta: int = 0) -> void:
	if _eclipse_pips.size() != 5 or _eclipse_lbl == null:
		return
	var active_idx: int = clampi(eclipse_val + 2, 0, 4)
	var dest_val: int = clampi(eclipse_val + preview_delta, -2, 2)
	var dest_idx: int = clampi(dest_val + 2, 0, 4)
	var show_dest: bool = (preview_delta != 0 and dest_idx != active_idx)
	var pip_labels := ["umbra", "dusk", "twilight", "dawn", "radiance"]
	var active_cols := [
		Color(0.76, 0.16, 0.28, 0.96),
		Color(0.46, 0.22, 0.56, 0.94),
		Color(0.86, 0.68, 0.22, 0.96),
		Color(0.28, 0.68, 0.84, 0.94),
		Color(0.38, 0.88, 0.96, 0.96),
	]
	for pi in range(5):
		var pp := _eclipse_pips[pi]
		var pl: Label = pp.get_meta("_lbl")
		var is_act: bool = (pi == active_idx)
		var is_dst: bool = (show_dest and pi == dest_idx)
		pl.text = pip_labels[pi]
		var psb := StyleBoxFlat.new()
		var dst_border := Color(1.0, 0.42, 0.42) if dest_val == -2 else (Color(0.44, 0.96, 1.0) if dest_val == 2 else Color(1.0, 0.86, 0.36))
		var dst_bg := Color(0.30, 0.10, 0.14, 0.94) if dest_val == -2 else (Color(0.10, 0.24, 0.30, 0.94) if dest_val == 2 else Color(0.26, 0.20, 0.08, 0.94))
		psb.bg_color = active_cols[pi] if is_act else (dst_bg if is_dst else Color(0.10, 0.09, 0.14, 0.85))
		psb.border_color = Color(1.0, 0.95, 0.78) if is_act else (dst_border if is_dst else Color(0.36, 0.30, 0.26, 0.70))
		psb.set_border_width_all(2 if (is_act or is_dst) else 1)
		psb.set_corner_radius_all(5)
		if is_dst:
			psb.shadow_color = Color(dst_border.r, dst_border.g, dst_border.b, 0.55)
			psb.shadow_size = 6
		pp.add_theme_stylebox_override("panel", psb)
		var act_text_col := Color(1.0, 0.97, 0.92) if pi <= 1 else Color(0.07, 0.05, 0.06)
		pl.add_theme_color_override("font_color", act_text_col if is_act else (dst_border if is_dst else Color(0.84, 0.82, 0.78)))

	var bonus_tag: String = ("  |  next +%d" % next_bonus) if next_bonus > 0 else ""
	var e_txt: String = "twilight balance" + bonus_tag
	var e_col: Color = Color(0.98, 0.86, 0.46)
	if show_dest and eclipse_val != 0 and dest_val == 0:
		e_txt = "cast -> twilight surge (+2 next die!)"
		e_col = Color(1.0, 0.88, 0.40)
	elif show_dest and dest_val == -2 and eclipse_val != -2:
		e_txt = "cast -> total umbra (all attacks +3!)"
		e_col = Color(1.0, 0.46, 0.44)
	elif show_dest and dest_val == 2 and eclipse_val != 2:
		e_txt = "cast -> total radiance (+2 shield & heal!)"
		e_col = Color(0.46, 0.98, 0.96)
	else:
		match eclipse_val:
			-2:
				e_txt = "total umbra: all attacks +3" + bonus_tag
				e_col = Color(1.0, 0.44, 0.44)
			-1:
				e_txt = "dusk: defend -> twilight +2" + bonus_tag
				e_col = Color(0.84, 0.66, 0.98)
			0:
				e_txt = "twilight balance" + bonus_tag
				e_col = Color(0.98, 0.86, 0.46)
			1:
				e_txt = "dawn: attack -> twilight +2" + bonus_tag
				e_col = Color(0.62, 0.90, 1.0)
			2:
				e_txt = "total radiance: +2 shield & heal" + bonus_tag
				e_col = Color(0.46, 0.98, 0.96)
	_eclipse_lbl.text = e_txt
	_eclipse_lbl.add_theme_color_override("font_color", e_col)


func _play_fx_events(fx_list: Array) -> void:
	for fx_raw in fx_list:
		if typeof(fx_raw) != TYPE_DICTIONARY:
			continue
		var fx: Dictionary = fx_raw
		var ftype: String = str(fx.get("type", ""))
		if ftype == "callout":
			_spawn_combat_callout(str(fx.get("text", "")), str(fx.get("color", "gold")))
			continue
		var side: String = str(fx.get("side", "hero"))
		var idx: int = int(fx.get("idx", 0))
		var arr: Array[Control] = _hero_cards if side == "hero" else _enemy_cards
		if idx < 0 or idx >= arr.size() or not is_instance_valid(arr[idx]):
			continue
		var card := arr[idx]
		if ftype == "lunge":
			var dir: float = 28.0 if side == "hero" else -28.0
			var tw := card.create_tween()
			tw.tween_property(card, "position:x", dir, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif ftype == "hit":
			var style: String = str(fx.get("style", "slash"))
			var fcol := Color(1.0, 0.24, 0.22, 0.52)
			match style:
				"shock":   fcol = Color(0.36, 0.92, 1.0, 0.58)
				"poison":  fcol = Color(0.32, 0.92, 0.42, 0.52)
				"curse":   fcol = Color(0.68, 0.28, 0.98, 0.56)
				"hollow":  fcol = Color(0.86, 0.16, 0.42, 0.58)
				"execute": fcol = Color(1.0, 0.88, 0.82, 0.72)
			_flash_card_overlay(card, fcol, 0.34)
			var tw := card.create_tween()
			tw.tween_property(card, "position:x", 14.0, 0.045)
			tw.tween_property(card, "position:x", -11.0, 0.045)
			tw.tween_property(card, "position:x", 7.0, 0.045)
			tw.tween_property(card, "position:x", -4.0, 0.045)
			tw.tween_property(card, "position:x", 0.0, 0.05)
		elif ftype == "buff":
			var bstyle: String = str(fx.get("style", "shield"))
			var bval: int = int(fx.get("val", 0))
			var bcol := Color(0.38, 0.86, 1.0, 0.45)
			var btxt: String = "+%d shield" % bval
			var tcol := Color(0.58, 0.90, 1.0)
			match bstyle:
				"heal":
					bcol = Color(0.32, 0.96, 0.56, 0.45)
					btxt = "+%d heal" % bval
					tcol = Color(0.46, 1.0, 0.66)
				"cleanse":
					bcol = Color(1.0, 0.92, 0.54, 0.50)
					btxt = "cleansed!"
					tcol = Color(1.0, 0.94, 0.62)
				"empower":
					bcol = Color(1.0, 0.78, 0.24, 0.50)
					btxt = "+%d power!" % bval
					tcol = Color(1.0, 0.86, 0.38)
				"copy":
					bcol = Color(0.76, 0.50, 1.0, 0.50)
					btxt = "mirrored!"
					tcol = Color(0.86, 0.68, 1.0)
				"revive":
					bcol = Color(1.0, 0.90, 0.46, 0.62)
					btxt = "revived!"
					tcol = Color(1.0, 0.94, 0.58)
			_flash_card_overlay(card, bcol, 0.42)
			var bx: float = 430.0 if side == "hero" else 145.0
			_spawn_hp_delta(card, Vector2(bx, 102.0), btxt, tcol)


func _flash_card_overlay(card: Control, col: Color, dur: float) -> void:
	var ov := ColorRect.new()
	ov.color = col
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.z_index = 2
	card.add_child(ov)
	var tw := ov.create_tween()
	tw.tween_property(ov, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ov.queue_free)


func clear_transient_fx() -> void:
	_cancel_drag()
	if _callout_box != null:
		for ch in _callout_box.get_children():
			ch.queue_free()


func _spawn_combat_callout(txt: String, col_key: String) -> void:
	if _callout_box == null or txt.is_empty():
		return
	var col := Color(1.0, 0.88, 0.42)
	match col_key:
		"crimson": col = Color(1.0, 0.42, 0.42)
		"cyan":    col = Color(0.48, 0.94, 1.0)
		"emerald": col = Color(0.44, 1.0, 0.64)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(512, 38)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.09, 0.90)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", sb)
	var l := _make_lbl(txt, Vector2.ZERO, Vector2(512, 38), 21, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	_callout_box.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(1.15)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


func _populate_statuses(row: HBoxContainer, statuses: Dictionary) -> void:
	for k in ["poison", "shock", "blessed", "empower", "ember_ward", "hollowed", "revenge"]:
		var v: int = int(statuses.get(k, 0))
		if v <= 0:
			continue
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		box.tooltip_text = _status_tip(k, v)
		var ico_path: String = ""
		if k == "shock":
			ico_path = RogueliteCatalog.ui_icon_res("icon_shocked", "ui/icons_extra/status_stats/status_shocked.png")
		elif k == "revenge":
			ico_path = RogueliteCatalog.icon_res("revenge")
		else:
			ico_path = "res://assets/ui/icons_extra/status_stats/status_%s.png" % ("inspired" if k == "empower" else ("poisoned" if k == "poison" else k))
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(30, 30)
		ic.texture = _tex(ico_path)
		box.add_child(ic)
		var l := _make_lbl(str(v), Vector2.ZERO, Vector2(24, 28), 18, Color(0.95, 0.90, 0.78))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(l)
		row.add_child(box)


func _intent_icon_tex(ikind: String) -> Texture2D:
	match ikind:
		"attack":     return _tex(RogueliteCatalog.ui_icon_res("icon_intent_attack", "ui/rpg_systems/inventory_items/item_dagger.png"))
		"attack_all": return _tex(RogueliteCatalog.ui_icon_res("icon_intent_aoe", "ui/roguelite/icon_cleave.png"))
		"shield":     return _tex("res://assets/ui/rpg_systems/classes_stats/class_vanguard.png")
		"heal_self":  return _tex("res://assets/ui/rpg_systems/inventory_items/item_health_vial.png")
		"poison", "poison_all": return _tex("res://assets/ui/icons_extra/status_stats/status_poisoned.png")
		"shock":      return _tex(RogueliteCatalog.ui_icon_res("icon_shocked", "ui/icons_extra/status_stats/status_shocked.png"))
		_:            return _tex("res://assets/ui/icons_extra/status_stats/status_hollowed.png")


func _make_ico(tex: Texture2D, pos: Vector2, sz: Vector2, tip: String) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture = tex
	r.position = pos
	r.size = sz
	r.tooltip_text = tip
	return r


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


func _make_action_btn(tex: Texture2D, txt: String, pos: Vector2, sz: Vector2, tip: String) -> TextureButton:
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
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = tex
	ico.custom_minimum_size = Vector2(38, 38)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ico)
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72))
	l.text = txt.to_lower()
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)
	b.set_meta("_lbl", l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72)))
	return b


func _count_usable_unspent_dice() -> int:
	var c: Dictionary = _run_state.get("combat", {})
	var cnt: int = 0
	for h in c.get("heroes", []):
		if bool(h.get("alive", false)) and not bool(h.get("used", false)) and str(h.get("rolled_face", {}).get("kind", "blank")) != "blank":
			cnt += 1
	return cnt


func _show_hero_inspect_popup(h: Dictionary) -> void:
	if _hero_inspect_popup == null or h.is_empty():
		return
	for ch in _hero_inspect_popup.get_children():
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
	_hero_inspect_popup.add_child(pt)
	var pfr := _make_ico(_tex("res://assets/ui/frames/frame_portrait.png"), Vector2(18, 16), Vector2(150, 108), "")
	pfr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(pfr)

	var t_n: int = int(h.get("tier", 1))
	var nm_txt: String = "%s  (%s%s)" % [str(h.get("name", hid)).split(",")[0], str(hcat.get("role", "")), (" - tier %d" % t_n) if t_n > 1 else ""]
	var nm := _make_lbl(nm_txt, Vector2(184, 16), Vector2(510, 34), 28, Color(0.98, 0.84, 0.44))
	_hero_inspect_popup.add_child(nm)

	var hp_ico := _make_ico(_tex("res://assets/ui/rpg_systems/classes_stats/stat_con.png"), Vector2(726, 18), Vector2(28, 28), "")
	hp_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(hp_ico)
	var hp_val := _make_lbl("%d/%d" % [int(h.get("hp", 0)), int(h.get("hp_max", 0))], Vector2(758, 18), Vector2(72, 30), 23, RogueliteCatalog.hp_color(int(h.get("hp", 0)), int(h.get("hp_max", 0))))
	hp_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hero_inspect_popup.add_child(hp_val)

	var pas_lbl := _make_lbl("%s: %s" % [str(pas.get("name", "passive")), str(pas.get("desc", ""))], Vector2(184, 54), Vector2(640, 68), 21, Color(0.90, 0.90, 0.82))
	pas_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_inspect_popup.add_child(pas_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(20, 134)
	grid.size = Vector2(808, 190)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(grid)

	var cur_rf: Dictionary = h.get("rolled_face", {})
	var cur_lbl: String = str(cur_rf.get("label", ""))
	var faces: Array = h.get("faces", hcat.get("faces", []))
	var matched_cur := false
	for f in faces:
		var is_cur: bool = (not matched_cur and str(f.get("label", "")) == cur_lbl)
		if is_cur:
			matched_cur = true
		var tile := Panel.new()
		tile.custom_minimum_size = Vector2(260, 86)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.18, 0.14, 0.08, 0.96) if is_cur else Color(0.10, 0.09, 0.13, 0.94)
		tsb.border_color = Color(0.98, 0.84, 0.40) if is_cur else Color(0.42, 0.36, 0.26)
		tsb.set_border_width_all(2 if is_cur else 1)
		tsb.set_corner_radius_all(6)
		tile.add_theme_stylebox_override("panel", tsb)

		var ico := _make_ico(_tex(RogueliteCatalog.icon_res(str(f.get("icon", f.get("kind", "strike"))))), Vector2(12, 13), Vector2(60, 60), "")
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(ico)

		var fkind: String = str(f.get("kind", "blank"))
		var fv: int = int(f.get("value", 0))
		var v_txt: String = "-" if (fv <= 0 or fkind == "copy_die") else str(fv)
		var vl := _make_lbl(v_txt, Vector2(84, 8), Vector2(80, 38), 34, Color(0.98, 0.86, 0.46))
		tile.add_child(vl)

		var fl := _make_lbl(fkind.replace("_", " "), Vector2(84, 48), Vector2(166, 28), 19, Color(0.88, 0.86, 0.78))
		fl.clip_text = true
		tile.add_child(fl)

		var kw: String = str(f.get("keyword", ""))
		if kw in ["cantrip", "vampiric", "cleave"]:
			var kw_ic := _make_ico(_tex("res://assets/ui/roguelite/icon_%s.png" % kw), Vector2(222, 8), Vector2(28, 28), "")
			kw_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(kw_ic)
		grid.add_child(tile)

	_hero_inspect_popup.visible = true


func _rebuild_tincture_belt() -> void:
	if _tincture_row == null:
		return
	for ch in _tincture_row.get_children():
		ch.queue_free()
	var tinctures: Array = _run_state.get("tinctures", [])
	for slot_idx in range(3):
		var b := Button.new()
		b.custom_minimum_size = Vector2(56, 56)
		var bsb := StyleBoxFlat.new()
		bsb.set_corner_radius_all(6)
		if slot_idx < tinctures.size():
			var tinc: Dictionary = tinctures[slot_idx]
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.tooltip_text = "%s: %s\n(click to drink — free action)" % [str(tinc.get("name", "")).to_lower(), str(tinc.get("desc", "")).to_lower()]
			bsb.bg_color = Color(0.12, 0.10, 0.16, 0.94)
			bsb.border_color = Color(0.84, 0.68, 0.34, 0.95)
			bsb.set_border_width_all(2)
			b.add_theme_stylebox_override("normal", bsb)
			var bsbh := bsb.duplicate() as StyleBoxFlat
			bsbh.bg_color = Color(0.20, 0.16, 0.10, 0.98)
			bsbh.border_color = Color(1.0, 0.90, 0.56)
			b.add_theme_stylebox_override("hover", bsbh)
			b.add_theme_stylebox_override("pressed", bsbh)
			var ico := TextureRect.new()
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.texture = _tex(RogueliteCatalog.icon_res(str(tinc.get("icon", "ui/roguelite/tinc_hearth_elixir.png"))))
			ico.set_anchors_preset(Control.PRESET_FULL_RECT)
			ico.offset_left = 6
			ico.offset_right = -6
			ico.offset_top = 6
			ico.offset_bottom = -6
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ico)
			var cap_slot: int = slot_idx
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("click", 0.05)
				use_tincture_requested.emit(cap_slot)
			)
		else:
			b.disabled = true
			b.tooltip_text = "empty tincture slot"
			bsb.bg_color = Color(0.04, 0.04, 0.06, 0.65)
			bsb.border_color = Color(0.28, 0.24, 0.20, 0.55)
			bsb.set_border_width_all(1)
			b.add_theme_stylebox_override("normal", bsb)
			b.add_theme_stylebox_override("disabled", bsb)
		_tincture_row.add_child(b)


func _show_enemy_inspect_popup(en: Dictionary) -> void:
	if _hero_inspect_popup == null or en.is_empty():
		return
	for ch in _hero_inspect_popup.get_children():
		ch.queue_free()
	var pid: String = str(en.get("portrait_id", "alchemist_boss"))
	var is_boss_en: bool = bool(en.get("is_boss", false))
	var is_rev: bool = bool(en.get("is_revenge_hero", false)) or int(en.get("statuses", {}).get("revenge", 0)) > 0

	var pt := TextureRect.new()
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture = _tex(RogueliteCatalog.portrait_res(pid, str(en.get("expression", "aggression"))))
	pt.position = Vector2(22, 20)
	pt.size = Vector2(142, 100)
	pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(pt)
	var pfr := _make_ico(_tex("res://assets/ui/frames/frame_portrait.png"), Vector2(18, 16), Vector2(150, 108), "")
	pfr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(pfr)

	var nm_col := Color(0.98, 0.62, 0.56) if is_boss_en else Color(0.98, 0.84, 0.44)
	var nm := _make_lbl(str(en.get("name", pid)), Vector2(184, 16), Vector2(510, 34), 28, nm_col)
	_hero_inspect_popup.add_child(nm)

	var hp_ico := _make_ico(_tex("res://assets/ui/rpg_systems/classes_stats/stat_con.png"), Vector2(726, 18), Vector2(28, 28), "")
	hp_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(hp_ico)
	var hp_val := _make_lbl("%d/%d" % [int(en.get("hp", 0)), int(en.get("hp_max", 0))], Vector2(758, 18), Vector2(72, 30), 23, RogueliteCatalog.hp_color(int(en.get("hp", 0)), int(en.get("hp_max", 0))))
	hp_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hero_inspect_popup.add_child(hp_val)

	var sub_lines: Array[String] = []
	if is_boss_en:
		var tr: Dictionary = en.get("trait", {})
		var p2: Dictionary = en.get("phase2", {})
		if not tr.is_empty():
			sub_lines.append("%s: %s" % [str(tr.get("name", "trait")).to_lower(), str(tr.get("desc", "")).to_lower()])
		if not p2.is_empty():
			var p2_state: String = "active!" if int(en.get("phase", 1)) >= 2 else "at 50% hp"
			sub_lines.append("phase ii (%s): %s" % [p2_state, str(p2.get("desc", "")).to_lower()])
	elif is_rev:
		sub_lines.append("revenge: spurned at the hearth — 50% chance each turn to act twice!")
	else:
		sub_lines.append("intent pool — possible actions each turn:")
	var sub_lbl := _make_lbl("\n".join(sub_lines), Vector2(184, 54), Vector2(640, 68), 20, Color(0.90, 0.90, 0.82))
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_inspect_popup.add_child(sub_lbl)

	var pool: Array = en.get("intents", [])
	if pool.is_empty():
		var ecat: Dictionary = RogueliteCatalog.get_enemies().get(str(en.get("id", "")), {})
		pool = ecat.get("intents", [])
	var grid := GridContainer.new()
	grid.columns = 2 if pool.size() <= 4 else 3
	grid.position = Vector2(20, 134)
	grid.size = Vector2(808, 190)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_inspect_popup.add_child(grid)

	var cur_lbl: String = str(en.get("intent", {}).get("label", ""))
	var tile_w: float = 396.0 if grid.columns == 2 else 260.0
	for it_raw in pool:
		if typeof(it_raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = it_raw
		var ikind: String = str(it.get("kind", "attack"))
		var ival: int = int(it.get("value", 0))
		var ilbl: String = str(it.get("label", ikind))
		var is_cur: bool = (not cur_lbl.is_empty() and ilbl == cur_lbl)
		var tile := Panel.new()
		tile.custom_minimum_size = Vector2(tile_w, 86)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.18, 0.14, 0.08, 0.96) if is_cur else Color(0.10, 0.09, 0.13, 0.94)
		tsb.border_color = Color(0.98, 0.84, 0.40) if is_cur else Color(0.42, 0.36, 0.26)
		tsb.set_border_width_all(2 if is_cur else 1)
		tsb.set_corner_radius_all(6)
		tile.add_theme_stylebox_override("panel", tsb)

		var ico := _make_ico(_intent_icon_tex(ikind), Vector2(12, 13), Vector2(56, 56), "")
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(ico)

		var vl := _make_lbl(str(ival), Vector2(78, 8), Vector2(64, 38), 32, Color(0.98, 0.86, 0.46))
		tile.add_child(vl)

		var fl := _make_lbl(ilbl, Vector2(78, 46), Vector2(tile_w - 88.0, 28), 19, Color(0.88, 0.86, 0.78))
		fl.clip_text = true
		tile.add_child(fl)
		grid.add_child(tile)

	_hero_inspect_popup.visible = true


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


static func _keyword_tip(kw: String) -> String:
	match kw:
		"cantrip":  return "cantrip: casts automatically left to right when rolled (spends the die)"
		"vampiric": return "vampiric: heals the caster for 50% (rounded up) of damage dealt to enemy hp"
		"cleave":   return "cleave: hits all living enemies at once"
		"ranged":   return "ranged: ignores enemy shield"
		"pain":     return "pain: deals 2 self-damage to caster when used (cannot go below 1 hp)"
		_:          return ""


static func _status_tip(k: String, v: int) -> String:
	match k:
		"poison":     return "poison (%d): deals %d damage at end of turn, then decreases by 1" % [v, v]
		"shock":      return "shock (%d): reduces attack damage by 1 per stack (2 with nyxara); decays by 1 per turn" % v
		"blessed":    return "blessed (%d): adds +%d to every rolled die (x2 with master tori)" % [v, v]
		"empower":    return "empower (+%d): adds +%d power to this hero's next die cast (unused Empower expires at end of turn, unless gained after their die was used)" % [v, v]
		"ember_ward": return "ember ward (%d): blocks the next negative status (poison, shock, or hollowed)" % v
		"hollowed":   return "hollowed (%d): turns this hero's next non-blank roll into a blank face" % v
		"revenge":    return "revenge: spurned at the hearth — 50% chance each turn to act twice on the same enemy turn!"
		_:            return "%s: %d" % [k.replace("_", " "), v]


static func _intent_tip(ikind: String, ival: int, raw_lbl: String) -> String:
	match ikind:
		"attack":     return "%s: deals %d damage to the shown hero" % [raw_lbl.to_lower(), ival]
		"attack_all": return "%s: deals %d damage to all living heroes" % [raw_lbl.to_lower(), ival]
		"shield":     return "%s: enemy gains +%d shield this turn" % [raw_lbl.to_lower(), ival]
		"heal_self":  return "%s: enemy restores +%d hp" % [raw_lbl.to_lower(), ival]
		"poison":     return "%s: inflicts %d poison on target hero (hurts every turn)" % [raw_lbl.to_lower(), ival]
		"poison_all": return "%s: inflicts %d poison on all heroes (hurts every turn)" % [raw_lbl.to_lower(), ival]
		"shock":      return "%s: deals %d damage and inflicts shock (-1 attack damage)" % [raw_lbl.to_lower(), ival]
		"hollow":     return "%s: deals %d damage and inflicts hollowed (next hero roll turns blank)" % [raw_lbl.to_lower(), ival]
		_:            return raw_lbl.to_lower()
