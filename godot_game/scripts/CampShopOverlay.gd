class_name CampShopOverlay
extends Control

## Dark Gothic Hearth Tavern Quartermaster Shop & Inn Rest Overlay:
## Lets players spend Gold on potions/relics (with live Faction Discounts/Surcharges)
## or pay to Rest at the Hearth (+10 HP, +10 Resolve, refresh Class Signature Ability).

signal shop_requested(action: String, item_id: String)
signal close_requested()

var _font: Font
var _tex_loader: Callable
var _gold_lbl: Label
var _faction_lbl: Label
var _grid: GridContainer
var _rest_btn: TextureButton
var _rest_lbl: Label
var _state: Dictionary = {}
var _catalog: Dictionary = {}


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
	frame.position = Vector2(240, 100)
	frame.size = Vector2(1440, 880)
	add_child(frame)

	var title := Label.new()
	title.text = "hearth tavern - quartermaster & camp"
	title.position = Vector2(36, 24)
	title.size = Vector2(960, 48)
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.96, 0.80, 0.44))
	frame.add_child(title)

	_gold_lbl = Label.new()
	_gold_lbl.text = "gold: 40"
	_gold_lbl.position = Vector2(1020, 28)
	_gold_lbl.size = Vector2(280, 40)
	_gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gold_lbl.add_theme_font_override("font", _font)
	_gold_lbl.add_theme_font_size_override("font_size", 32)
	_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	frame.add_child(_gold_lbl)

	var btn_x := _make_btn("x", Vector2(1356, 20), Vector2(56, 56), 26)
	btn_x.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(btn_x)

	_faction_lbl = Label.new()
	_faction_lbl.text = "district faction pricing: standard rates"
	_faction_lbl.position = Vector2(36, 78)
	_faction_lbl.size = Vector2(1360, 32)
	_faction_lbl.add_theme_font_override("font", _font)
	_faction_lbl.add_theme_font_size_override("font_size", 22)
	_faction_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	frame.add_child(_faction_lbl)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.position = Vector2(36, 120)
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 12)
	frame.add_child(_grid)

	# Bottom Hearth Inn Rest Card
	var rest_card := Panel.new()
	rest_card.position = Vector2(36, 720)
	rest_card.size = Vector2(1368, 126)
	frame.add_child(rest_card)

	var rest_ico := TextureRect.new()
	rest_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rest_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rest_ico.texture = _tex("res://assets/ui/rpg_systems/map_factions/pin_tavern_safe.png")
	rest_ico.position = Vector2(20, 23)
	rest_ico.size = Vector2(80, 80)
	rest_card.add_child(rest_ico)

	var rt := Label.new()
	rt.text = "hearth tavern inn rest"
	rt.position = Vector2(120, 20)
	rt.size = Vector2(860, 36)
	rt.add_theme_font_override("font", _font)
	rt.add_theme_font_size_override("font_size", 30)
	rt.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48))
	rest_card.add_child(rt)

	_rest_lbl = Label.new()
	_rest_lbl.text = "restore +10 hp & +10 resolve and reroll fate dice (warning: ticks active threat clocks at midnight!)"
	_rest_lbl.position = Vector2(120, 62)
	_rest_lbl.size = Vector2(880, 44)
	_rest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rest_lbl.add_theme_font_override("font", _font)
	_rest_lbl.add_theme_font_size_override("font_size", 21)
	_rest_lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	rest_card.add_child(_rest_lbl)

	_rest_btn = _make_btn("rest (15g)", Vector2(1060, 30), Vector2(280, 64), 24)
	_rest_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("potion", 0.05)
		shop_requested.emit("rest", "")
	)
	rest_card.add_child(_rest_btn)


func open_with_state(state: Dictionary, catalog: Dictionary) -> void:
	_state = state if state != null else {}
	_catalog = catalog if catalog != null else {}
	_rebuild()
	visible = true


func refresh_if_open(state: Dictionary, catalog: Dictionary) -> void:
	if not visible:
		return
	_state = state if state != null else {}
	_catalog = catalog if catalog != null else {}
	_rebuild()


static func _as_dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func _as_array(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []


func _price_mult() -> float:
	return PoskiEngine.compute_shop_price_multiplier(_state)


func _rebuild() -> void:
	for c in _grid.get_children():
		c.queue_free()

	var player: Dictionary = _as_dict(_state.get("player"))
	var gold: int = int(player.get("gold", 0))
	var inv: Array = _as_array(_state.get("inventory"))
	var mult: float = _price_mult()
	var perks: Array = _as_array(player.get("perks"))
	var flags: Dictionary = _as_dict(_state.get("flags"))
	var boss: Dictionary = _as_dict(_state.get("active_boss"))
	var in_boss: bool = bool(boss.get("active", false))
	var rested: bool = bool(_state.get("rested_tonight", false))

	_gold_lbl.text = "gold: %d" % gold
	var pct_diff: int = int(roundf((mult - 1.0) * 100.0))
	var notes: Array[String] = []
	if bool(flags.get("shop_surcharge", false)):
		notes.append("inquisition raid +20%")
	if perks.has("perk_gilded_hands"):
		notes.append("gilded ledger -15%")
	var note_s: String = (" [%s]" % ", ".join(notes)) if not notes.is_empty() else ""
	if pct_diff < 0:
		_faction_lbl.text = "quartermaster discount (%d%%)%s" % [pct_diff, note_s]
		_faction_lbl.add_theme_color_override("font_color", Color(0.50, 0.94, 0.62))
	elif pct_diff > 0:
		_faction_lbl.text = "black-market surcharge (+%d%%)%s" % [pct_diff, note_s]
		_faction_lbl.add_theme_color_override("font_color", Color(0.96, 0.44, 0.42))
	else:
		_faction_lbl.text = "quartermaster pricing: standard rates (reach +3 faction standing for -25%%)%s" % note_s
		_faction_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))

	var rest_price: int = int(roundf(15.0 * mult))
	var can_rest: bool = (not in_boss and not rested and gold >= rest_price)
	var rest_lbl_node: Label = _rest_btn.get_meta("_lbl") if _rest_btn.has_meta("_lbl") else null
	if rest_lbl_node != null:
		if in_boss:
			rest_lbl_node.text = "in battle"
		elif rested:
			rest_lbl_node.text = "rested"
		else:
			rest_lbl_node.text = "rest (%dg)" % rest_price
	_rest_btn.disabled = not can_rest
	_rest_btn.modulate = Color(1, 1, 1, 1) if can_rest else Color(0.65, 0.58, 0.58, 0.8)

	var items_cat: Dictionary = _as_dict(_catalog.get("items"))
	var stock: Array = _as_array(_catalog.get("shop_stock"))
	if stock.is_empty():
		stock = [
			{"item_id": "item_health_vial",   "base_price": 20},
			{"item_id": "item_voss_syringe",  "base_price": 25},
			{"item_id": "item_dagger",        "base_price": 40},
			{"item_id": "item_skeleton_key",  "base_price": 45},
			{"item_id": "item_arcane_scroll", "base_price": 55},
			{"item_id": "item_signet_ring",   "base_price": 60},
		]

	for entry_raw in stock:
		if typeof(entry_raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_raw
		var iid: String = str(entry.get("item_id", ""))
		var price: int = int(roundf(float(entry.get("base_price", 20)) * mult))
		var meta: Dictionary = _as_dict(items_cat.get(iid))
		var is_consumable: bool = (str(meta.get("category", "")) == "consumable" or iid.find("vial") != -1 or iid.find("syringe") != -1)
		var owned: bool = (not is_consumable and inv.has(iid))
		var can_buy: bool = (not owned and gold >= price)

		var card := Panel.new()
		card.custom_minimum_size = Vector2(672, 134)
		_grid.add_child(card)

		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex("res://assets/ui/rpg_systems/inventory_items/%s.png" % iid)
		ico.position = Vector2(18, 27)
		ico.size = Vector2(80, 80)
		card.add_child(ico)

		var nm := Label.new()
		nm.text = str(meta.get("name", iid.replace("item_", "").replace("_", " "))).to_lower()
		nm.position = Vector2(114, 14)
		nm.size = Vector2(370, 32)
		nm.add_theme_font_override("font", _font)
		nm.add_theme_font_size_override("font_size", 24)
		nm.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
		card.add_child(nm)

		var desc := Label.new()
		desc.add_theme_font_override("font", _font)
		desc.add_theme_font_size_override("font_size", 18)
		desc.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.clip_text = true
		desc.text = str(meta.get("desc", "useful dark-gothic gear.")).to_lower()
		desc.position = Vector2(114, 48)
		desc.size = Vector2(372, 76)
		card.add_child(desc)

		var btxt: String = "owned" if owned else ("buy %dg" % price)
		var bbtn := _make_btn(btxt, Vector2(500, 39), Vector2(154, 56), 21)
		bbtn.disabled = not can_buy
		bbtn.modulate = Color(1, 1, 1, 1) if can_buy else Color(0.65, 0.58, 0.58, 0.8)
		bbtn.pressed.connect(func() -> void:
			AudioManager.play_sfx("coin", 0.05)
			shop_requested.emit("buy", iid)
		)
		card.add_child(bbtn)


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
		lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	)
	return btn
