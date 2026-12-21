class_name RpgModalsOverlay
extends Control

## Unified Tabbed Dark Gothic RPG Modal:
## [I] 4x4 Rarity Inventory (+ Use Item)
## [P] Party Companions, Affinity Hearts & 4 Faction Standings
## [J] Quest Journal
## [L] Dialogue History Log

signal use_item_requested(item_id: String)
signal active_party_changed(companion_ids: Array)
signal close_requested()

const FACTIONS := [
	{"id": "academy",       "name": "Arcane Academy",  "icon": "res://assets/ui/icons_extra/factions_twists/faction_academy.png"},
	{"id": "crimson_court", "name": "Crimson Court",   "icon": "res://assets/ui/icons_extra/factions_twists/faction_crimson_court.png"},
	{"id": "emerald_empire","name": "Emerald Empire",  "icon": "res://assets/ui/icons_extra/factions_twists/faction_emerald_empire.png"},
	{"id": "resistance",    "name": "Resistance",      "icon": "res://assets/ui/icons_extra/factions_twists/faction_resistance.png"},
]

var _font: Font
var _tex_loader: Callable
var _active_tab: String = "inventory"
var _state: Dictionary = {}
var _catalog: Dictionary = {}
var _selected_item_id: String = ""
var _selected_slot_idx: int = -1

var _tab_inv: Control
var _tab_party: Control
var _tab_quests: Control
var _tab_log: Control
var _tab_btns: Dictionary = {}
var _inv_slot_btns: Dictionary = {}
var _inv_slot_rarity_tex: Dictionary = {}
var _inv_grid: GridContainer
var _inv_detail_title: Label
var _inv_detail_desc: Label
var _btn_use_item: TextureButton
var _party_box: VBoxContainer
var _faction_box: VBoxContainer
var _quest_box: VBoxContainer
var _log_box: VBoxContainer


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
	shade.color = Color(0.03, 0.03, 0.06, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var frame := Panel.new()
	frame.position = Vector2(210, 74)
	frame.size = Vector2(1500, 932)
	add_child(frame)

	# Evenly-spaced Tab Bar (lowercase Alagard)
	var tabs := [
		{"id": "inventory", "label": "inventory",       "x": 30},
		{"id": "party",     "label": "party & factions", "x": 330},
		{"id": "quests",    "label": "quests",           "x": 630},
		{"id": "log",       "label": "chronicle log",    "x": 930},
	]
	for t in tabs:
		var tid: String = str(t["id"])
		var b := _make_btn(str(t["label"]), Vector2(float(t["x"]), 22), Vector2(284, 56), 23)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.05)
			_switch_tab(tid)
		)
		frame.add_child(b)
		_tab_btns[tid] = b

	var btn_x := _make_btn("x", Vector2(1414, 22), Vector2(56, 56), 26)
	btn_x.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(btn_x)

	# --- TAB 1: 4x4 INVENTORY ---
	_tab_inv = Control.new()
	_tab_inv.position = Vector2(30, 102)
	_tab_inv.size = Vector2(1440, 800)
	frame.add_child(_tab_inv)

	_inv_grid = GridContainer.new()
	_inv_grid.columns = 4
	_inv_grid.position = Vector2(40, 30)
	_inv_grid.add_theme_constant_override("h_separation", 24)
	_inv_grid.add_theme_constant_override("v_separation", 24)
	_tab_inv.add_child(_inv_grid)

	var detail := Panel.new()
	detail.position = Vector2(760, 30)
	detail.size = Vector2(640, 680)
	_tab_inv.add_child(detail)

	_inv_detail_title = _add_lbl(detail, "select an item", Vector2(28, 28), 34, Color(0.96, 0.80, 0.44))
	_inv_detail_desc = Label.new()
	_inv_detail_desc.position = Vector2(28, 86)
	_inv_detail_desc.size = Vector2(584, 420)
	_inv_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inv_detail_desc.add_theme_font_override("font", _font)
	_inv_detail_desc.add_theme_font_size_override("font_size", 26)
	_inv_detail_desc.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
	detail.add_child(_inv_detail_desc)

	_btn_use_item = _make_btn("use item", Vector2(170, 570), Vector2(300, 68), 28)
	_btn_use_item.visible = false
	_btn_use_item.pressed.connect(func() -> void:
		if not _selected_item_id.is_empty():
			AudioManager.play_sfx("potion", 0.05)
			use_item_requested.emit(_selected_item_id)
	)
	detail.add_child(_btn_use_item)

	# --- TAB 2: PARTY & FACTIONS ---
	_tab_party = Control.new()
	_tab_party.position = Vector2(30, 102)
	_tab_party.size = Vector2(1440, 800)
	frame.add_child(_tab_party)

	_add_lbl(_tab_party, "recruited companions", Vector2(24, 14), 30, Color(0.96, 0.80, 0.44))
	var pscroll := ScrollContainer.new()
	pscroll.position = Vector2(24, 62)
	pscroll.size = Vector2(760, 710)
	_tab_party.add_child(pscroll)
	_party_box = VBoxContainer.new()
	_party_box.add_theme_constant_override("separation", 16)
	pscroll.add_child(_party_box)

	_add_lbl(_tab_party, "faction standings", Vector2(820, 14), 30, Color(0.96, 0.80, 0.44))
	_faction_box = VBoxContainer.new()
	_faction_box.position = Vector2(820, 62)
	_faction_box.size = Vector2(590, 710)
	_faction_box.add_theme_constant_override("separation", 22)
	_tab_party.add_child(_faction_box)

	# --- TAB 3: QUESTS ---
	_tab_quests = Control.new()
	_tab_quests.position = Vector2(30, 102)
	_tab_quests.size = Vector2(1440, 800)
	frame.add_child(_tab_quests)

	var qscroll := ScrollContainer.new()
	qscroll.position = Vector2(30, 24)
	qscroll.size = Vector2(1380, 740)
	_tab_quests.add_child(qscroll)
	_quest_box = VBoxContainer.new()
	_quest_box.add_theme_constant_override("separation", 18)
	qscroll.add_child(_quest_box)

	# --- TAB 4: DIALOGUE LOG ---
	_tab_log = Control.new()
	_tab_log.position = Vector2(30, 102)
	_tab_log.size = Vector2(1440, 800)
	frame.add_child(_tab_log)

	var lscroll := ScrollContainer.new()
	lscroll.position = Vector2(30, 24)
	lscroll.size = Vector2(1380, 740)
	_tab_log.add_child(lscroll)
	_log_box = VBoxContainer.new()
	_log_box.add_theme_constant_override("separation", 12)
	lscroll.add_child(_log_box)


func open_tab(tab_name: String, state: Dictionary, catalog: Dictionary) -> void:
	_state = state if state != null else {}
	_catalog = catalog if catalog != null else {}
	_rebuild_all()
	_switch_tab(tab_name)
	visible = true


func refresh_if_open(state: Dictionary, catalog: Dictionary) -> void:
	if not visible:
		return
	_state = state if state != null else {}
	_catalog = catalog if catalog != null else {}
	_rebuild_all()


static func _as_dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func _as_array(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	_tab_inv.visible = (tab_name == "inventory")
	_tab_party.visible = (tab_name == "party")
	_tab_quests.visible = (tab_name == "quests")
	_tab_log.visible = (tab_name == "log")
	for tid in _tab_btns.keys():
		var btn: TextureButton = _tab_btns[tid]
		var is_active: bool = (tid == tab_name)
		btn.set_meta("_is_active_tab", is_active)
		btn.texture_normal = _tex("res://assets/ui/buttons/%s.png" % ("btn_light_gold_md_menu_260x64" if is_active else "btn_dark_md_menu_260x64"))
		var lbl: Label = btn.get_meta("_lbl") if btn.has_meta("_lbl") else null
		if lbl != null:
			lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04) if is_active else Color(0.94, 0.88, 0.76))


func _rebuild_all() -> void:
	_rebuild_inventory()
	_rebuild_party_and_factions()
	_rebuild_quests()
	_rebuild_log()


func _rebuild_inventory() -> void:
	for c in _inv_grid.get_children():
		c.queue_free()
	_inv_slot_btns.clear()
	_inv_slot_rarity_tex.clear()
	var inv: Array = _as_array(_state.get("inventory"))
	var items_cat: Dictionary = _as_dict(_catalog.get("items"))
	if _selected_slot_idx >= inv.size() or (_selected_slot_idx >= 0 and str(inv[_selected_slot_idx]) != _selected_item_id):
		if not _selected_item_id.is_empty() and inv.has(_selected_item_id):
			_selected_slot_idx = inv.find(_selected_item_id)
		else:
			_selected_slot_idx = -1
			_selected_item_id = ""
			_inv_detail_title.text = "select an item"
			_inv_detail_desc.text = ""
			_btn_use_item.visible = false
	var valid_rarities := ["common", "uncommon", "rare", "legendary", "cursed"]
	var sel_tex: Texture2D = _tex("res://assets/ui/rpg_systems/inventory_items/slot_selected.png")
	for idx in range(16):
		var slot := TextureButton.new()
		slot.custom_minimum_size = Vector2(150, 150)
		slot.ignore_texture_size = true
		slot.stretch_mode = TextureButton.STRETCH_SCALE
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if idx < inv.size():
			var iid: String = str(inv[idx])
			var meta: Dictionary = _as_dict(items_cat.get(iid))
			var rarity: String = str(meta.get("rarity", "common")).to_lower()
			var r_key: String = rarity if valid_rarities.has(rarity) else "common"
			var base_tex: Texture2D = _tex("res://assets/ui/rpg_systems/inventory_items/slot_%s.png" % r_key)
			slot.texture_normal = sel_tex if (idx == _selected_slot_idx) else base_tex
			slot.texture_hover = _tex("res://assets/ui/rpg_systems/inventory_items/slot_hover.png")
			slot.texture_pressed = sel_tex
			_inv_slot_btns[idx] = slot
			_inv_slot_rarity_tex[idx] = base_tex

			var ico := TextureRect.new()
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.texture = _tex("res://assets/ui/rpg_systems/inventory_items/%s.png" % iid)
			ico.set_anchors_preset(Control.PRESET_FULL_RECT)
			ico.offset_left = 14
			ico.offset_right = -14
			ico.offset_top = 14
			ico.offset_bottom = -14
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(ico)

			var cap_idx: int = idx
			slot.pressed.connect(func() -> void:
				AudioManager.play_sfx("click", 0.06)
				_selected_slot_idx = cap_idx
				_selected_item_id = iid
				for k in _inv_slot_btns.keys():
					var sb: TextureButton = _inv_slot_btns[k]
					if is_instance_valid(sb):
						sb.texture_normal = sel_tex if (int(k) == _selected_slot_idx) else _inv_slot_rarity_tex[k]
				_inv_detail_title.text = str(meta.get("name", iid.replace("item_", "").replace("_", " "))).to_lower()
				_inv_detail_desc.text = str(meta.get("desc", "a relic carried through the mist of ashenspire.")).to_lower() + "\n\nrarity: " + rarity
				var eff: Dictionary = _as_dict(meta.get("effect"))
				var is_usable: bool = (
					bool(meta.get("usable", false))
					or str(meta.get("category", "")) == "consumable"
					or eff.has("hp")
					or eff.has("resolve")
					or eff.has("gold")
					or iid.find("vial") != -1
					or iid.find("syringe") != -1
					or iid == "item_gold_pouch"
				)
				var is_defeated: bool = (str(_state.get("status", "active")) == "defeated")
				_btn_use_item.visible = is_usable and not is_defeated
			)
		else:
			slot.texture_normal = _tex("res://assets/ui/rpg_systems/inventory_items/slot_empty.png")
			slot.disabled = true
			slot.mouse_default_cursor_shape = Control.CURSOR_ARROW
		_inv_grid.add_child(slot)


func _rebuild_party_and_factions() -> void:
	for c in _party_box.get_children():
		c.queue_free()
	var party: Array = _as_array(_state.get("party"))
	var active_party: Array = _as_array(_state.get("active_party"))
	var aff: Dictionary = _as_dict(_state.get("affinity"))
	var bonds: Dictionary = _as_dict(_state.get("bond_clocks"))
	var chars_cat: Dictionary = _as_dict(_catalog.get("characters"))
	if party.is_empty():
		_add_lbl(_party_box, "No companions recruited yet. Speak to Morgana at the Hearth Tavern.", Vector2.ZERO, 24, Color(0.75, 0.72, 0.68))
	for cid_raw in party:
		var cid: String = str(cid_raw)
		var score: int = int(aff.get(cid, 0))
		var bond_v: int = int(bonds.get(cid, 0))
		var is_active: bool = active_party.has(cid)
		var row := Panel.new()
		row.custom_minimum_size = Vector2(730, 124)
		_party_box.add_child(row)

		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex("res://assets/portraits/%s/framed/calm.png" % cid)
		pt.position = Vector2(14, 14)
		pt.size = Vector2(138, 92)
		row.add_child(pt)

		var cmeta: Dictionary = PoskiCatalog.CHARACTERS.get(cid, _as_dict(chars_cat.get(cid)))
		var cname: String = str(cmeta.get("name", cid.replace("_", " "))).to_lower()
		var pinfo: Dictionary = _as_dict(cmeta.get("power"))
		var ptxt: String = ("%s: %s" % [str(pinfo.get("name", "")), str(pinfo.get("desc", ""))]).to_lower() if not pinfo.is_empty() else "loyal companion"
		_add_lbl(row, "%s  (bond %d/3 | aff %+d)" % [cname, bond_v, score], Vector2(164, 14), 23, Color(0.96, 0.88, 0.74))
		var plbl := Label.new()
		plbl.add_theme_font_override("font", _font)
		plbl.add_theme_font_size_override("font_size", 17)
		plbl.add_theme_color_override("font_color", Color(0.78, 0.86, 0.80))
		plbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plbl.clip_text = true
		plbl.text = ptxt
		plbl.position = Vector2(164, 46)
		plbl.size = Vector2(404, 72)
		plbl.custom_minimum_size = Vector2(404, 72)
		row.add_child(plbl)

		var boss: Dictionary = _as_dict(_state.get("active_boss"))
		var in_boss: bool = bool(boss.get("active", false))
		var tog_txt: String = ("active" if is_active else "bench") if not in_boss else "locked"
		var tog := _make_btn(tog_txt, Vector2(592, 34), Vector2(124, 52), 20)
		tog.disabled = in_boss
		tog.modulate = Color(0.62, 0.58, 0.58, 0.75) if in_boss else (Color(0.78, 1.08, 0.84, 1.0) if is_active else Color(0.78, 0.78, 0.84, 0.90))
		var cap_cid: String = cid
		tog.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			var nxt: Array = active_party.duplicate()
			if nxt.has(cap_cid):
				nxt.erase(cap_cid)
			elif nxt.size() < 3:
				nxt.append(cap_cid)
			else:
				nxt.remove_at(0)
				nxt.append(cap_cid)
			active_party_changed.emit(nxt)
		)
		row.add_child(tog)

	for c in _faction_box.get_children():
		c.queue_free()
	var factions: Dictionary = _as_dict(_state.get("factions"))
	for f in FACTIONS:
		var fid: String = str(f["id"])
		var val: int = int(factions.get(fid, 0))
		var frow := Panel.new()
		frow.custom_minimum_size = Vector2(560, 108)
		_faction_box.add_child(frow)

		var fico := TextureRect.new()
		fico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fico.texture = _tex(str(f["icon"]))
		fico.position = Vector2(16, 16)
		fico.size = Vector2(76, 76)
		frow.add_child(fico)

		_add_lbl(frow, str(f["name"]), Vector2(114, 20), 26, Color(0.95, 0.88, 0.74))
		var st_col: Color = Color(0.50, 0.94, 0.60) if val > 0 else (Color(0.95, 0.42, 0.42) if val < 0 else Color(0.80, 0.78, 0.72))
		var st_str: String = ("Standing: %+d" % val) if val != 0 else "Standing: 0"
		_add_lbl(frow, st_str, Vector2(114, 58), 22, st_col)


func _rebuild_quests() -> void:
	for c in _quest_box.get_children():
		c.queue_free()
	var threats: Array = _as_array(_state.get("threat_clocks"))
	for th_raw in threats:
		if typeof(th_raw) != TYPE_DICTIONARY:
			continue
		var th: Dictionary = th_raw
		var trow := Panel.new()
		trow.custom_minimum_size = Vector2(1340, 102)
		_quest_box.add_child(trow)
		_add_lbl(trow, "threat: %s (%d/%d)%s" % [str(th.get("title", "crisis")), int(th.get("progress", 0)), int(th.get("segments", 3)), " [defused]" if bool(th.get("defused", false)) else ""], Vector2(24, 14), 25, Color(0.55, 0.92, 0.62) if bool(th.get("defused", false)) else Color(0.98, 0.44, 0.42))
		_add_lbl(trow, str(th.get("desc", "")), Vector2(24, 52), 20, Color(0.88, 0.85, 0.78))

	var quests: Array = _as_array(_state.get("quests"))
	if quests.is_empty():
		_add_lbl(_quest_box, "No quests recorded yet.", Vector2.ZERO, 26, Color(0.76, 0.72, 0.66))
		return
	for q_raw in quests:
		if typeof(q_raw) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_raw
		var done: bool = str(q.get("status", "active")) == "done"
		var row := Panel.new()
		row.custom_minimum_size = Vector2(1340, 114)
		_quest_box.add_child(row)

		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex("res://assets/ui/icons_extra/utility/%s.png" % ("icon_quest_done" if done else "icon_quest_new"))
		ico.position = Vector2(18, 26)
		ico.size = Vector2(60, 60)
		row.add_child(ico)

		_add_lbl(row, str(q.get("title", "Quest")), Vector2(96, 14), 26, Color(0.55, 0.92, 0.62) if done else Color(0.96, 0.80, 0.44))
		var dlbl := _add_lbl(row, str(q.get("desc", "")), Vector2(96, 48), 21, Color(0.88, 0.85, 0.78))
		dlbl.size = Vector2(1220, 56)
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.clip_text = true


func _rebuild_log() -> void:
	for c in _log_box.get_children():
		c.queue_free()
	var hist: Array = _as_array(_state.get("history"))
	if hist.is_empty():
		_add_lbl(_log_box, "Your chronicle has only just begun.", Vector2.ZERO, 24, Color(0.75, 0.72, 0.68))
		return
	for h_raw in hist:
		if typeof(h_raw) != TYPE_DICTIONARY:
			continue
		var h: Dictionary = h_raw
		var lbl := Label.new()
		lbl.text = ("%s: %s" % [str(h.get("speaker", "narrator")), str(h.get("text", ""))]).to_lower()
		lbl.custom_minimum_size = Vector2(1320, 0)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", _font)
		lbl.add_theme_font_size_override("font_size", 22)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.87, 0.76))
		_log_box.add_child(lbl)


func _add_lbl(parent: Node, t: String, pos: Vector2, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t.to_lower()
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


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
	btn.set_meta("_lbl", lbl)
	btn.mouse_entered.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04))
	)
	btn.mouse_exited.connect(func() -> void:
		var is_act: bool = bool(btn.get_meta("_is_active_tab")) if btn.has_meta("_is_active_tab") else false
		lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04) if is_act else Color(0.94, 0.88, 0.76))
	)
	return btn
