class_name RewardDraftOverlay
extends Control

## Icon-First Modal for Post-Combat Rewards, Die-Forge 6-Face Editor, Relic Vaults,
## Hearth Tavern (Heal / Promote / Recruit Swap), Mystery Curios, and Victory / Endless / Defeat!

signal forge_selected(offer_idx: int, hero_idx: int, face_slot_idx: int)
signal relic_selected(relic_id: String)
signal tincture_selected(tincture_id: String)
signal skip_or_gold_requested()
signal tavern_requested(action: String, hero_idx: int, recruit_idx: int)
signal curio_requested(choice_id: String)
signal boss_advance_requested(continue_endless: bool)
signal reroll_offers_requested()
signal return_title_requested()

var _font: Font
var _tex_loader: Callable
var _run_state: Dictionary = {}
var _forge_offer_idx: int = 0
var _forge_hero_idx: int = 0
var _tavern_slot_idx: int = -1
var _last_modal_status: String = ""

var _frame: Panel
var _title_lbl: Label
var _sub_rtl: RichTextLabel
var _content: Control


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	_frame = Panel.new()
	_frame.position = Vector2(180, 78)
	_frame.size = Vector2(1560, 924)
	add_child(_frame)

	_title_lbl = _make_lbl("spoils", Vector2(36, 20), Vector2(1040, 48), 40, Color(0.96, 0.82, 0.44))
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_frame.add_child(_title_lbl)

	_sub_rtl = _make_icon_rtl("", Vector2(1080, 29), Vector2(444, 36), 26, Color(1.0, 0.86, 0.36), 26, HORIZONTAL_ALIGNMENT_RIGHT)
	_frame.add_child(_sub_rtl)

	_content = Control.new()
	_content.position = Vector2(36, 86)
	_content.size = Vector2(1488, 816)
	_frame.add_child(_content)


func refresh(run_state: Dictionary) -> void:
	_run_state = run_state if run_state != null else {}
	var st: String = str(_run_state.get("status", "map"))
	if not (st in ["reward", "forge", "vault", "tavern", "curio", "act_victory", "victory", "defeat"]):
		visible = false
		_last_modal_status = ""
		return
	if st != _last_modal_status:
		_last_modal_status = st
		if st == "tavern":
			_tavern_slot_idx = -1
	visible = true
	for c in _content.get_children():
		c.queue_free()

	RogueliteCatalog.populate_icon_richtext(
		_sub_rtl,
		"gold %d  |  score %d" % [int(_run_state.get("gold", 0)), int(_run_state.get("score", 0))],
		_tex_loader, _font, 26, Color(1.0, 0.86, 0.36), 26, HORIZONTAL_ALIGNMENT_RIGHT
	)
	match st:
		"reward", "forge":
			_build_forge_and_reward(st)
		"vault":
			_build_vault()
		"tavern":
			_build_tavern()
		"curio":
			_build_curio()
		"act_victory":
			_build_act_victory()
		"victory", "defeat":
			_build_run_end(st == "victory")


func _build_forge_and_reward(st: String) -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var offers: Array = pm.get("offers", pm.get("forge_offers", []))
	var relic_offers: Array = pm.get("relic_offers", [])
	_title_lbl.text = "die-forge" if st == "forge" else ("victory (+%d gold)" % int(pm.get("gold_gained", 0)))
	if _forge_offer_idx >= offers.size():
		_forge_offer_idx = 0
	var squad: Array = _run_state.get("squad", [])
	if _forge_hero_idx >= squad.size():
		_forge_hero_idx = 0

	# STEP 1: Pick a new face (ONLY the active pick gets a bright gold border; rarity is a small corner tag!)
	var step1_lbl := _make_lbl("1. pick a new face", Vector2(0, 0), Vector2(540, 28), 22, Color(0.98, 0.84, 0.44))
	_content.add_child(step1_lbl)

	var redeemed: Array = pm.get("redeemed_heroes", [])
	if not redeemed.is_empty():
		var red_names: Array[String] = []
		for rn in redeemed:
			red_names.append(str(rn).to_lower())
		var red_lbl := _make_lbl("redeemed: %s returned to the hearth tavern!" % ", ".join(red_names), Vector2(540, 0), Vector2(656, 28), 20, Color(1.0, 0.86, 0.40))
		red_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		red_lbl.clip_text = true
		_content.add_child(red_lbl)

	var reroll_cost: int = int(pm.get("reroll_cost", 15))
	var can_reroll: bool = int(_run_state.get("gold", 0)) >= reroll_cost
	var b_reroll := _make_pill("reroll (%dg)" % reroll_cost, null, Vector2(280, 34), "reroll face & relic offers")
	b_reroll.position = Vector2(1208, -6)
	b_reroll.disabled = not can_reroll
	b_reroll.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_reroll else Control.CURSOR_ARROW
	b_reroll.modulate = Color.WHITE if can_reroll else Color(0.55, 0.55, 0.60, 0.65)
	b_reroll.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.05)
		reroll_offers_requested.emit()
	)
	_content.add_child(b_reroll)

	var offer_row := HBoxContainer.new()
	offer_row.position = Vector2(0, 32)
	offer_row.size = Vector2(1488, 152)
	offer_row.add_theme_constant_override("separation", 20)
	_content.add_child(offer_row)

	for i in range(offers.size()):
		var f: Dictionary = offers[i]["face"]
		var rar: String = str(offers[i].get("rarity", "common"))
		var is_sel: bool = (i == _forge_offer_idx)
		var b := _make_face_btn(f, rar, is_sel, Vector2(482, 150), true)
		var cap_i: int = i
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_forge_offer_idx = cap_i
			refresh(_run_state)
		)
		offer_row.add_child(b)

	# STEP 2: Pick which Hero's die to upgrade
	var step2_lbl := _make_lbl("2. pick a hero", Vector2(0, 198), Vector2(620, 28), 22, Color(0.98, 0.84, 0.44))
	_content.add_child(step2_lbl)

	var hero_row := HBoxContainer.new()
	hero_row.position = Vector2(0, 230)
	hero_row.size = Vector2(1488, 94)
	hero_row.add_theme_constant_override("separation", 20)
	_content.add_child(hero_row)

	for hi in range(squad.size()):
		var h: Dictionary = squad[hi]
		var is_sh: bool = (hi == _forge_hero_idx)
		var hb := Button.new()
		hb.custom_minimum_size = Vector2(482, 92)
		hb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_card(hb, is_sh)
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), "smile" if is_sh else "calm"))
		pt.position = Vector2(10, 8)
		pt.size = Vector2(104, 76)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(pt)
		var h_short: String = str(h["name"]).split(",")[0]
		var tier_n: int = int(h.get("tier", 1))
		var h_txt: String = ("%s t%d" % [h_short, tier_n]) if tier_n > 1 else h_short
		var hl := _make_lbl(h_txt, Vector2(126, 14), Vector2(342, 32), 25, Color(0.98, 0.86, 0.48) if is_sh else Color(0.92, 0.88, 0.80))
		hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hl.clip_text = true
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(hl)
		var hp_rtl := _make_icon_rtl("hp %d/%d" % [int(h["hp"]), int(h["hp_max"])], Vector2(126, 50), Vector2(220, 30), 20, RogueliteCatalog.hp_color(int(h["hp"]), int(h["hp_max"])), 22, HORIZONTAL_ALIGNMENT_LEFT)
		hp_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(hp_rtl)
		var cap_hi: int = hi
		hb.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_forge_hero_idx = cap_hi
			refresh(_run_state)
		)
		hero_row.add_child(hb)

	# STEP 3: Click one of the selected hero's 6 faces to overwrite it with Step 1's pick!
	var sel_hero_nm: String = str(squad[_forge_hero_idx]["name"]).split(",")[0].to_lower() if _forge_hero_idx < squad.size() else "hero"
	var step3_lbl := _make_lbl("3. click one of %s's faces to replace it" % sel_hero_nm, Vector2(0, 336), Vector2(620, 28), 22, Color(0.98, 0.84, 0.44))
	_content.add_child(step3_lbl)

	if _forge_hero_idx < squad.size():
		var sh_id: String = str(squad[_forge_hero_idx].get("id", ""))
		var sh_pas: Dictionary = RogueliteCatalog.get_heroes().get(sh_id, {}).get("passive", {})
		var pas_txt: String = "passive: %s" % str(sh_pas.get("desc", "")).to_lower()
		var pas_hint := _make_lbl(pas_txt, Vector2(620, 338), Vector2(868, 26), 19, Color(0.76, 0.90, 0.84))
		pas_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pas_hint.clip_text = true
		_content.add_child(pas_hint)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(0, 368)
	grid.size = Vector2(1488, 276)
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 14)
	_content.add_child(grid)

	if _forge_hero_idx < squad.size():
		var cur_faces: Array = squad[_forge_hero_idx]["faces"]
		for si in range(6):
			var cf: Dictionary = cur_faces[si]
			var fb := _make_face_btn(cf, "common", false, Vector2(482, 130), false)
			var cap_si: int = si
			fb.pressed.connect(func() -> void:
				AudioManager.play_sfx("forge_anvil", 0.05)
				forge_selected.emit(_forge_offer_idx, _forge_hero_idx, cap_si)
			)
			grid.add_child(fb)

	# CLEARLY SEPARATED BOTTOM STRIP: "or take instead:" (Relic with live inline description OR Bonus Gold+HP / Skip)
	var sep := ColorRect.new()
	sep.color = Color(0.46, 0.38, 0.26, 0.55)
	sep.position = Vector2(40, 662)
	sep.size = Vector2(1408, 2)
	_content.add_child(sep)

	var bonus_g: int = int(pm.get("bonus_gold", 0))
	var alt_hdr_txt: String = "or skip forging and take:" if (not relic_offers.is_empty() or bonus_g > 0) else "or:"
	var alt_hdr := _make_lbl(alt_hdr_txt, Vector2(0, 672), Vector2(1488, 28), 21, Color(0.84, 0.80, 0.70))
	alt_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(alt_hdr)

	var r_cnt: int = relic_offers.size()
	var tdrop: Dictionary = pm.get("tincture_drop", {})
	var has_tdrop: bool = (not tdrop.is_empty()) and (not bool(tdrop.get("bought", false))) and ((_run_state.get("tinctures", []) as Array).size() < 3)
	var alt_sep: int = 18 if (r_cnt >= 2 or has_tdrop) else 24
	var alt_row := HBoxContainer.new()
	alt_row.position = Vector2(0, 708)
	alt_row.size = Vector2(1488, 98)
	alt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	alt_row.add_theme_constant_override("separation", alt_sep)
	_content.add_child(alt_row)

	# Adaptive widths guarantee zero overflow even on Elite Victory Drafts (2 relics + bonus gold + tincture = 420+420+260+280+54 = 1434 <= 1488px)!
	var relic_w: float = (400.0 if has_tdrop else 520.0) if r_cnt >= 2 else (480.0 if has_tdrop else 560.0)
	var bonus_w: float = (240.0 if has_tdrop else 320.0) if r_cnt >= 2 else (300.0 if has_tdrop else 360.0)
	for r in relic_offers:
		var rid: String = str(r["id"])
		var rb := Button.new()
		rb.custom_minimum_size = Vector2(relic_w, 98)
		rb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_card(rb, false)
		var rico := TextureRect.new()
		rico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rico.texture = _tex(RogueliteCatalog.icon_res(str(r["icon"])))
		rico.position = Vector2(14, 17)
		rico.size = Vector2(64, 64)
		rico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rb.add_child(rico)
		var rnm := _make_lbl(str(r["name"]), Vector2(90, 10), Vector2(relic_w - 104.0, 28), 23, Color(0.98, 0.84, 0.44))
		rnm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rnm.clip_text = true
		rnm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rb.add_child(rnm)
		var rdesc := _make_wrapped_lbl(str(r["desc"]), Vector2(90, 40), Vector2(relic_w - 104.0, 52), 18, Color(0.90, 0.88, 0.82))
		rdesc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rb.add_child(rdesc)
		rb.pressed.connect(func() -> void:
			AudioManager.play_sfx("relic_pickup", 0.05)
			relic_selected.emit(rid)
		)
		alt_row.add_child(rb)

	if bonus_g > 0:
		var sb := _make_icon_pill("+%d gold   +4 hp" % bonus_g, Vector2(bonus_w, 94 if r_cnt > 0 else 80), "skip forging for gold and healing")
		sb.pressed.connect(func() -> void:
			AudioManager.play_sfx("coin_pickup", 0.05)
			skip_or_gold_requested.emit()
		)
		alt_row.add_child(sb)
	else:
		var sb := _make_pill("skip forge", _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(320, 78), "leave without forging")
		sb.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			skip_or_gold_requested.emit()
		)
		alt_row.add_child(sb)

	if has_tdrop:
		var tid: String = str(tdrop.get("id", ""))
		var tb := _make_pill("+ %s" % str(tdrop.get("name", "tincture")), _tex(RogueliteCatalog.icon_res(str(tdrop.get("icon", "ui/roguelite/tinc_hearth_elixir.png")))), Vector2(340, 94 if r_cnt > 0 else 80), str(tdrop.get("desc", "")).to_lower())
		tb.pressed.connect(func() -> void:
			AudioManager.play_sfx("relic_pickup", 0.05)
			tincture_selected.emit(tid)
		)
		alt_row.add_child(tb)


func _build_vault() -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var offers: Array = pm.get("offers", [])
	var gold: int = int(_run_state.get("gold", 0))
	var reroll_cost: int = int(pm.get("reroll_cost", 15))
	var can_reroll: bool = (gold >= reroll_cost)
	_title_lbl.text = "relic merchant"
	var row := HBoxContainer.new()
	row.position = Vector2(0, 72)
	row.size = Vector2(1488, 396)
	row.add_theme_constant_override("separation", 24)
	_content.add_child(row)

	for r in offers:
		var rid: String = str(r["id"])
		var price: int = int(r.get("price", 0))
		var bought: bool = bool(r.get("bought", false))
		var can_buy: bool = (not bought) and (gold >= price)
		var card := Button.new()
		card.custom_minimum_size = Vector2(480, 396)
		card.disabled = not can_buy
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_buy else Control.CURSOR_ARROW
		card.modulate = Color.WHITE if can_buy else Color(0.55, 0.55, 0.60, 0.65)
		_style_card(card, str(r.get("rarity", "")) == "legendary")
		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex(RogueliteCatalog.icon_res(str(r["icon"])))
		ico.position = Vector2(168, 30)
		ico.size = Vector2(140, 140)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(ico)
		var nm := _make_lbl(str(r["name"]), Vector2(20, 180), Vector2(440, 44), 32, Color(0.96, 0.82, 0.44))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)
		var dl := _make_wrapped_lbl(str(r["desc"]), Vector2(28, 228), Vector2(424, 110), 25, Color(0.95, 0.92, 0.86))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(dl)
		var price_txt: String = "sold" if bought else ("%dg" % price)
		var price_col: Color = Color(0.58, 0.90, 0.62, 0.85) if bought else (Color(1.0, 0.86, 0.36) if can_buy else Color(0.96, 0.46, 0.44))
		var pl := _make_lbl(price_txt, Vector2(20, 346), Vector2(440, 36), 28, price_col)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pl)
		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("relic_pickup", 0.05)
			relic_selected.emit(rid)
		)
		row.add_child(card)

	var tinc_offers: Array = pm.get("tincture_offers", [])
	if not tinc_offers.is_empty():
		var belt_full: bool = ((_run_state.get("tinctures", []) as Array).size() >= 3)
		var trow := HBoxContainer.new()
		trow.position = Vector2(0, 504)
		trow.size = Vector2(1488, 66)
		trow.alignment = BoxContainer.ALIGNMENT_CENTER
		trow.add_theme_constant_override("separation", 24)
		_content.add_child(trow)
		for t_raw in tinc_offers:
			var t: Dictionary = t_raw
			var tid: String = str(t.get("id", ""))
			var tprice: int = int(t.get("price", 25))
			var tbought: bool = bool(t.get("bought", false))
			var t_can: bool = (not tbought) and (gold >= tprice) and (not belt_full)
			var t_lbl: String = "sold" if tbought else ("%s (%dg)" % [str(t.get("name", tid)).to_lower(), tprice])
			var t_tip: String = str(t.get("desc", "")).to_lower()
			if not tbought and belt_full:
				t_tip += "\n(tincture belt full — max 3)"
			var tb := _make_pill(t_lbl, _tex(RogueliteCatalog.icon_res(str(t.get("icon", "ui/roguelite/tinc_hearth_elixir.png")))), Vector2(420, 62), t_tip)
			tb.disabled = not t_can
			tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if t_can else Control.CURSOR_ARROW
			tb.modulate = Color.WHITE if t_can else Color(0.55, 0.55, 0.60, 0.65)
			tb.pressed.connect(func() -> void:
				AudioManager.play_sfx("relic_pickup", 0.05)
				tincture_selected.emit(tid)
			)
			trow.add_child(tb)

	var brow := HBoxContainer.new()
	brow.position = Vector2(344, 608)
	brow.size = Vector2(800, 80)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 24)
	_content.add_child(brow)

	var b_restock := _make_pill("restock (%dg)" % reroll_cost, null, Vector2(340, 74), "restock merchant offers")
	b_restock.disabled = not can_reroll
	b_restock.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_reroll else Control.CURSOR_ARROW
	b_restock.modulate = Color.WHITE if can_reroll else Color(0.55, 0.55, 0.60, 0.65)
	b_restock.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.05)
		reroll_offers_requested.emit()
	)
	brow.add_child(b_restock)

	var sb := _make_pill("leave merchant", _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(340, 74), "leave merchant")
	sb.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		skip_or_gold_requested.emit()
	)
	brow.add_child(sb)


func _build_tavern() -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var squad: Array = _run_state.get("squad", [])
	var recruits: Array = pm.get("recruits", [])
	var gold: int = int(_run_state.get("gold", 0))
	_title_lbl.text = "hearth tavern"
	if _tavern_slot_idx >= squad.size():
		_tavern_slot_idx = -1

	var squad_cards: Array[Button] = []
	var recruit_cards: Array[Button] = []

	# Top: Select which Squad Slot to Promote or Replace (none preselected!)
	var srow := HBoxContainer.new()
	srow.position = Vector2(0, 12)
	srow.size = Vector2(1488, 150)
	srow.add_theme_constant_override("separation", 20)
	_content.add_child(srow)
	for hi in range(squad.size()):
		var h: Dictionary = squad[hi]
		var is_sel: bool = (hi == _tavern_slot_idx)
		var b := Button.new()
		b.custom_minimum_size = Vector2(482, 144)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(h["id"]), "calm"))
		pt.position = Vector2(12, 12)
		pt.size = Vector2(168, 120)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pt)
		var h_short_t: String = str(h["name"]).split(",")[0]
		var t_n: int = int(h.get("tier", 1))
		var nm := _make_lbl(("%s t%d" % [h_short_t, t_n]) if t_n > 1 else h_short_t, Vector2(194, 24), Vector2(276, 36), 27, Color(0.96, 0.84, 0.48))
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		var hp_l := _make_icon_rtl("hp %d/%d" % [int(h["hp"]), int(h["hp_max"])], Vector2(194, 70), Vector2(270, 38), 24, RogueliteCatalog.hp_color(int(h["hp"]), int(h["hp_max"])), 24, HORIZONTAL_ALIGNMENT_LEFT)
		hp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hp_l)
		var cap_hi: int = hi
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_tavern_slot_idx = -1 if _tavern_slot_idx == cap_hi else cap_hi
			refresh(_run_state)
		)
		srow.add_child(b)
		squad_cards.append(b)

	# Mid: Mutually exclusive Heal 45% OR Promote Selected Hero + Continue — exact 3x482 + 2x21 = 1488px flush grid!
	var heal_cost: int = int(pm.get("heal_cost", 20))
	var prom_cost: int = int(pm.get("promote_cost", 40))
	var hearth_done: bool = bool(pm.get("used_heal", false)) or bool(pm.get("used_promote", false))
	var can_heal: bool = (not hearth_done and gold >= heal_cost)
	var max_tier: int = RogueliteEngine.max_hero_tier_for_act(int(_run_state.get("act", 1)))
	var can_prom: bool = (not hearth_done and _tavern_slot_idx >= 0 and _tavern_slot_idx < squad.size() and gold >= prom_cost and int(squad[_tavern_slot_idx].get("tier", 1)) < max_tier)

	var mid_row := HBoxContainer.new()
	mid_row.position = Vector2(0, 184)
	mid_row.size = Vector2(1488, 84)
	mid_row.add_theme_constant_override("separation", 21)
	_content.add_child(mid_row)

	var b_heal := _make_pill("rest: heal all +45%% (%dg)" % heal_cost, _tex(RogueliteCatalog.ui_icon_res("icon_heal_camp", "ui/rpg_systems/inventory_items/item_health_vial.png")), Vector2(482, 82), "heal all 3 heroes (choose rest OR promote)")
	b_heal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_heal.disabled = not can_heal
	b_heal.modulate = Color.WHITE if can_heal else Color(0.55, 0.55, 0.60, 0.65)
	b_heal.pressed.connect(func() -> void:
		AudioManager.play_sfx("tavern_heal", 0.04)
		AudioManager.play_sfx_delayed("heal", 0.14, 0.04)
		tavern_requested.emit("heal", maxi(0, _tavern_slot_idx), 0)
	)
	mid_row.add_child(b_heal)

	var b_prom := _make_pill("promote: +1 dice & +4 max hp (%dg)" % prom_cost, _tex(RogueliteCatalog.ui_icon_res("icon_promote", "ui/rpg_systems/map_factions/hud_xp_star.png")), Vector2(482, 82), "promote selected hero tier (+1 to all dice & +4 max hp; choose rest OR promote)")
	b_prom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_prom.disabled = not can_prom
	b_prom.modulate = Color.WHITE if can_prom else Color(0.55, 0.55, 0.60, 0.65)
	b_prom.pressed.connect(func() -> void:
		AudioManager.play_sfx("promote", 0.04)
		tavern_requested.emit("promote", _tavern_slot_idx, 0)
	)
	mid_row.add_child(b_prom)

	var b_leave := _make_pill("return to map", _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(482, 82), "return to map")
	b_leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_leave.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		tavern_requested.emit("leave", 0, 0)
	)
	mid_row.add_child(b_leave)

	# Bottom: Recruit Swaps (replace selected squad slot)
	var recruit_cost: int = int(pm.get("recruit_cost", 30))
	var rec_prompt: String = ("pick a hero above to promote or swap (%dg):" % recruit_cost) if _tavern_slot_idx < 0 else ("swap %s with a recruit (%dg):" % [str(squad[_tavern_slot_idx]["name"]).split(",")[0].to_lower(), recruit_cost])
	var rlbl := _make_lbl(rec_prompt, Vector2(0, 282), Vector2(1488, 34), 24, Color(0.94, 0.88, 0.74))
	_content.add_child(rlbl)

	var rrow := HBoxContainer.new()
	rrow.position = Vector2(0, 324)
	rrow.size = Vector2(1488, 430)
	rrow.add_theme_constant_override("separation", 20)
	_content.add_child(rrow)
	var used_rec: bool = bool(pm.get("used_recruit", false))
	var rec_disabled: bool = used_rec or (_tavern_slot_idx < 0) or (gold < recruit_cost)
	for ri in range(recruits.size()):
		var rec: Dictionary = recruits[ri]
		var card := Button.new()
		card.custom_minimum_size = Vector2(482, 410)
		card.disabled = rec_disabled
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW if rec_disabled else Control.CURSOR_POINTING_HAND
		if used_rec:
			card.tooltip_text = "already recruited at this tavern"
		elif _tavern_slot_idx < 0:
			card.tooltip_text = "select a hero above to replace"
		elif gold < recruit_cost:
			card.tooltip_text = "need %dg to recruit" % recruit_cost
		else:
			card.tooltip_text = "click to replace selected hero (%dg)" % recruit_cost
		card.modulate = Color(0.55, 0.55, 0.60, 0.65) if (used_rec or gold < recruit_cost) else (Color(0.84, 0.84, 0.88, 0.88) if _tavern_slot_idx < 0 else Color.WHITE)
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(rec["id"]), "smile"))
		pt.position = Vector2(116, 16)
		pt.size = Vector2(250, 174)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pt)
		var nm := _make_lbl("%s (%s)" % [str(rec["name"]).split(",")[0], str(rec["role"])], Vector2(16, 196), Vector2(450, 40), 28, Color(0.96, 0.84, 0.48))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)
		var strip := HBoxContainer.new()
		strip.position = Vector2(42, 246)
		strip.size = Vector2(398, 54)
		strip.alignment = BoxContainer.ALIGNMENT_CENTER
		strip.add_theme_constant_override("separation", 10)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(strip)
		for f in rec["faces"]:
			var fi := TextureRect.new()
			fi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fi.custom_minimum_size = Vector2(52, 52)
			fi.texture = _tex(RogueliteCatalog.icon_res(str(f["icon"])))
			fi.tooltip_text = str(f["label"]).to_lower()
			strip.add_child(fi)
		var pas_l := _make_wrapped_lbl(str(rec["passive"]["desc"]), Vector2(20, 308), Vector2(442, 92), 23, Color(0.94, 0.92, 0.86))
		pas_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pas_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pas_l)
		var cap_ri: int = ri
		card.mouse_entered.connect(func() -> void:
			_update_tavern_pair_glows(squad_cards, recruit_cards, squad, recruits, cap_ri)
		)
		card.mouse_exited.connect(func() -> void:
			_update_tavern_pair_glows(squad_cards, recruit_cards, squad, recruits, -1)
		)
		card.pressed.connect(func() -> void:
			if _tavern_slot_idx < 0:
				return
			AudioManager.play_sfx("recruit", 0.04)
			AudioManager.play_hero_voice(str(rec["id"]), "select", true)
			tavern_requested.emit("recruit", _tavern_slot_idx, cap_ri)
		)
		rrow.add_child(card)
		recruit_cards.append(card)

	_update_tavern_pair_glows(squad_cards, recruit_cards, squad, recruits, -1)


func _apply_tavern_card_style(b: Button, is_selected: bool, is_pair_glow: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.14, 0.08, 0.96) if is_selected else (Color(0.08, 0.13, 0.22, 0.96) if is_pair_glow else Color(0.08, 0.08, 0.11, 0.94))
	if is_pair_glow:
		sb.border_color = Color(0.32, 0.74, 1.0)
		sb.set_border_width_all(3)
		sb.shadow_color = Color(0.24, 0.66, 1.0, 0.85)
		sb.shadow_size = 16
	elif is_selected:
		sb.border_color = Color(0.98, 0.82, 0.36)
		sb.set_border_width_all(3)
	else:
		sb.border_color = Color(0.42, 0.35, 0.26)
		sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("disabled", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.10, 0.16, 0.28, 0.98) if is_pair_glow else Color(0.16, 0.13, 0.09, 0.96)
	sbh.border_color = Color(0.45, 0.85, 1.0) if is_pair_glow else Color(1.0, 0.90, 0.56)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)


func _update_tavern_pair_glows(squad_cards: Array[Button], recruit_cards: Array[Button], squad: Array, recruits: Array, hovered_rec_idx: int) -> void:
	var test_ids: Array = []
	for i in range(squad.size()):
		if _tavern_slot_idx < 0:
			test_ids.append(str(squad[i]["id"]))
		elif i != _tavern_slot_idx:
			test_ids.append(str(squad[i]["id"]))
		elif hovered_rec_idx >= 0 and hovered_rec_idx < recruits.size():
			test_ids.append(str(recruits[hovered_rec_idx]["id"]))

	var active_duos: Array = RogueliteCatalog.active_duos_for_squad(test_ids)
	var glow_ids: Dictionary = {}
	for d_raw in active_duos:
		var d: Dictionary = d_raw
		for h_id in d.get("pair", []):
			glow_ids[str(h_id)] = true

	for i in range(mini(squad_cards.size(), squad.size())):
		var hid: String = str(squad[i]["id"])
		var is_sel: bool = (i == _tavern_slot_idx)
		var kept_active: bool = (_tavern_slot_idx < 0) or (i != _tavern_slot_idx)
		var is_glow: bool = kept_active and glow_ids.has(hid)
		_apply_tavern_card_style(squad_cards[i], is_sel, is_glow)

	for ri in range(mini(recruit_cards.size(), recruits.size())):
		var rid: String = str(recruits[ri]["id"])
		var is_glow: bool = (_tavern_slot_idx >= 0) and (ri == hovered_rec_idx) and glow_ids.has(rid)
		_apply_tavern_card_style(recruit_cards[ri], false, is_glow)


func _build_curio() -> void:
	var curio: Dictionary = _run_state.get("pending_modal", {}).get("curio", {})
	_title_lbl.text = str(curio.get("title", "curio")).to_lower()
	var pt := TextureRect.new()
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture = _tex(RogueliteCatalog.portrait_res(str(curio.get("portrait", "empress")), "thoughtfulness"))
	pt.position = Vector2(484, 16)
	pt.size = Vector2(520, 320)
	_content.add_child(pt)

	var dl := _make_wrapped_lbl(str(curio.get("desc", "")), Vector2(140, 354), Vector2(1208, 86), 26, Color(0.92, 0.88, 0.78))
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(dl)

	var box := VBoxContainer.new()
	box.position = Vector2(374, 464)
	box.size = Vector2(740, 320)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	_content.add_child(box)
	var gold: int = int(_run_state.get("gold", 0))
	var squad: Array = _run_state.get("squad", [])
	var curio_ico: Texture2D = _tex(RogueliteCatalog.ui_icon_res("pin_curio", "ui/rpg_systems/map_factions/pin_location.png"))
	for ch in curio.get("choices", []):
		var cid: String = str(ch["id"])
		var cop: String = str(ch.get("op", ""))
		var can_pick: bool = true
		if cop == "buy_relic_45" and gold < 45:
			can_pick = false
		elif cop == "promote_lead" and (gold < 30 or squad.is_empty() or int(squad[0].get("tier", 1)) >= RogueliteEngine.max_hero_tier_for_act(int(_run_state.get("act", 1)))):
			can_pick = false
		var b := _make_curio_btn(str(ch["label"]), curio_ico, can_pick)
		b.pressed.connect(func() -> void:
			if not (cop in ["tarot_random", "blind_chest"]):
				AudioManager.play_sfx("curio", 0.05)
			curio_requested.emit(cid)
		)
		box.add_child(b)


func _make_curio_btn(txt: String, ico_tex: Texture2D, can_pick: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(740, 68)
	b.disabled = not can_pick
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_pick else Control.CURSOR_ARROW
	b.modulate = Color.WHITE if can_pick else Color(0.55, 0.55, 0.60, 0.65)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.12, 0.94)
	sb.border_color = Color(0.54, 0.44, 0.28, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("disabled", sb)

	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.16, 0.13, 0.09, 0.98)
	sbh.border_color = Color(0.98, 0.84, 0.44, 0.98)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 20
	hb.offset_right = -20
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)

	if ico_tex != null:
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = ico_tex
		ic.custom_minimum_size = Vector2(32, 32)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)

	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)

	b.mouse_entered.connect(func() -> void:
		if can_pick:
			l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.60))
	)
	b.mouse_exited.connect(func() -> void:
		l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	)
	return b


func _build_act_victory() -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var act: int = int(_run_state.get("act", 1))
	_title_lbl.text = ("act %d boss vanquished!" % act) if act >= 3 else ("act %d cleared!" % act)

	var relic_claimed: bool = bool(pm.get("relic_claimed", false))
	if bool(pm.get("endless_trophy", false)):
		var trophy_l := _make_lbl("all relics claimed — endless trophy: +100 gold & +4 max hp!", Vector2(0, 220), Vector2(1488, 48), 32, Color(0.98, 0.84, 0.44))
		trophy_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(trophy_l)
	elif not relic_claimed:
		var lbl := _make_lbl("claim 1 boss relic:", Vector2(0, 20), Vector2(500, 34), 24, Color(0.94, 0.86, 0.68))
		_content.add_child(lbl)
		var row := HBoxContainer.new()
		row.position = Vector2(0, 74)
		row.size = Vector2(1488, 390)
		row.add_theme_constant_override("separation", 24)
		_content.add_child(row)
		for r in pm.get("relic_offers", []):
			var rid: String = str(r["id"])
			var card := Button.new()
			card.custom_minimum_size = Vector2(476, 370)
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			_style_card(card, true)
			var ico := TextureRect.new()
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.texture = _tex(RogueliteCatalog.icon_res(str(r["icon"])))
			ico.position = Vector2(178, 30)
			ico.size = Vector2(120, 120)
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(ico)
			var nm := _make_lbl(str(r["name"]), Vector2(20, 174), Vector2(436, 38), 26, Color(0.96, 0.82, 0.44))
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(nm)
			var dl := _make_wrapped_lbl(str(r["desc"]), Vector2(30, 220), Vector2(416, 130), 22, Color(0.90, 0.87, 0.80))
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(dl)
			card.pressed.connect(func() -> void:
				AudioManager.play_sfx("relic_pickup", 0.05)
				relic_selected.emit(rid)
			)
			row.add_child(card)
	else:
		var done_l := _make_lbl("boss relic claimed - party healed for next descent!", Vector2(0, 220), Vector2(1488, 48), 32, Color(0.58, 0.94, 0.64))
		done_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(done_l)

	var brow := HBoxContainer.new()
	brow.position = Vector2(244, 580)
	brow.size = Vector2(1000, 96)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 36)
	_content.add_child(brow)

	if act >= 3:
		var b_win := _make_pill("claim victory", _tex("res://assets/ui/rpg_systems/inventory_items/item_crimson_crown.png"), Vector2(440, 88), "finish descent & record score")
		b_win.pressed.connect(func() -> void:
			AudioManager.play_sfx("victory", 0.04)
			boss_advance_requested.emit(false)
		)
		brow.add_child(b_win)

		var b_end := _make_pill("endless act %d" % (act + 1), _tex(RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png")), Vector2(440, 88), "continue looping acts with scaling enemies")
		b_end.pressed.connect(func() -> void:
			AudioManager.play_sfx("dice", 0.05)
			boss_advance_requested.emit(true)
		)
		brow.add_child(b_end)
	else:
		var b_nxt := _make_pill("enter act %d" % (act + 1), _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(480, 88), "advance to next act")
		b_nxt.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.05)
			boss_advance_requested.emit(true)
		)
		brow.add_child(b_nxt)


func _build_run_end(is_victory: bool) -> void:
	_title_lbl.text = "descent victorious" if is_victory else "squad fallen"
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = _tex("res://assets/endings/%s.png" % ("ending_dawn_over_valley" if is_victory else "ending_hollow_crown"))
	art.position = Vector2(244, 10)
	art.size = Vector2(1000, 480)
	_content.add_child(art)

	var stats := _make_lbl(
		"act %d  |  combats %d  |  bosses %d  |  relics %d  |  score %d" % [
			int(_run_state.get("act", 1)),
			int(_run_state.get("combats_won", 0)),
			int(_run_state.get("bosses_defeated", 0)),
			(_run_state.get("relics", []) as Array).size(),
			int(_run_state.get("score", 0)),
		],
		Vector2(40, 520), Vector2(1408, 48), 28, Color(0.96, 0.84, 0.48) if is_victory else Color(0.96, 0.50, 0.48)
	)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(stats)

	var b_home := _make_pill("main menu", _tex(RogueliteCatalog.ui_icon_res("icon_back_arrow", "ui/controls/icons/btn_back_normal.png")), Vector2(400, 86), "return to title")
	b_home.position = Vector2(544, 620)
	b_home.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		return_title_requested.emit()
	)
	_content.add_child(b_home)


func _make_face_btn(f: Dictionary, rarity: String, selected: bool, sz: Vector2, show_rarity_tag: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_card(b, selected)
	b.tooltip_text = "%s (%s)" % [str(f.get("label", "")).to_lower(), str(f.get("target", "")).replace("_", " ")]

	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _tex(RogueliteCatalog.icon_res(str(f.get("icon", f.get("kind", "strike")))))
	ico.position = Vector2(18, (sz.y - 80.0) * 0.5)
	ico.size = Vector2(80, 80)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)

	var fkind: String = str(f.get("kind", ""))
	var v_s: String = "-" if (int(f.get("value", 0)) <= 0 or fkind == "copy_die") else str(int(f.get("value", 0)))
	var text_top: float = (sz.y - 84.0) * 0.5
	var vl := _make_lbl(v_s, Vector2(114, text_top), Vector2(160, 48), 44, Color(0.98, 0.88, 0.48))
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vl)

	var kw: String = str(f.get("keyword", ""))
	if kw in ["cantrip", "vampiric", "cleave"]:
		var kw_ic := TextureRect.new()
		kw_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kw_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		kw_ic.texture = _tex("res://assets/ui/roguelite/icon_%s.png" % kw)
		kw_ic.position = Vector2(sz.x - 48.0, 12)
		kw_ic.size = Vector2(34, 34)
		kw_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(kw_ic)

	if show_rarity_tag and rarity in ["rare", "legendary"]:
		var rcol: Color = Color(0.98, 0.78, 0.30) if rarity == "legendary" else Color(0.56, 0.86, 1.0)
		var rlbl := _make_lbl(rarity, Vector2(sz.x - 134.0, sz.y - 30.0), Vector2(118, 22), 18, rcol)
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(rlbl)

	var sl := _make_lbl(fkind.replace("_", " "), Vector2(114, text_top + 48.0), Vector2(sz.x - 134.0, 36), 22, Color(0.86, 0.84, 0.78))
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sl)
	return b


func _style_card(b: Button, highlight: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.14, 0.08, 0.96) if highlight else Color(0.08, 0.08, 0.11, 0.94)
	sb.border_color = Color(0.98, 0.82, 0.36) if highlight else Color(0.42, 0.35, 0.26)
	sb.set_border_width_all(3 if highlight else 2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("disabled", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.16, 0.13, 0.09, 0.96)
	sbh.border_color = Color(1.0, 0.90, 0.56)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)


func _make_icon_rtl(raw_text: String, pos: Vector2, sz: Vector2, fsz: int, col: Color, icon_px: int = 24, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.position = pos
	rtl.size = sz
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	RogueliteCatalog.populate_icon_richtext(rtl, raw_text, _tex_loader, _font, fsz, col, icon_px, align)
	return rtl


func _make_icon_pill(raw_text: String, sz: Vector2, tip: String) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.custom_minimum_size = sz
	b.size = sz
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rtl := _make_icon_rtl(raw_text, Vector2(18, (sz.y - 32.0) * 0.5), Vector2(sz.x - 36.0, 34), 24, Color(0.95, 0.89, 0.77), 26, HORIZONTAL_ALIGNMENT_CENTER)
	b.add_child(rtl)
	b.mouse_entered.connect(func() -> void: rtl.add_theme_color_override("default_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void: rtl.add_theme_color_override("default_color", Color(0.95, 0.89, 0.77)))
	return b


func _make_pill(txt: String, ico_tex: Texture2D, sz: Vector2, tip: String) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.custom_minimum_size = sz
	b.size = sz
	b.clip_contents = true
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 14
	hb.offset_right = -14
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	if ico_tex != null:
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = ico_tex
		ic.custom_minimum_size = Vector2(36, 36)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)
	var avail_w: float = sz.x - 28.0 - (48.0 if ico_tex != null else 0.0)
	var low_txt: String = txt.to_lower()
	var fsz: int = 24
	while fsz > 16 and _font.get_string_size(low_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > avail_w:
		fsz -= 1
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = low_txt
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77)))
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


func _make_wrapped_lbl(txt: String, pos: Vector2, sz: Vector2, fsz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.position = pos
	l.custom_minimum_size = Vector2(0, 0)
	l.size = sz
	l.text = txt.to_lower()
	return l
