class_name RewardDraftOverlay
extends Control

## Icon-First Modal for Post-Combat Rewards, Die-Forge 6-Face Editor, Relic Vaults,
## Hearth Tavern (Heal / Promote / Recruit Swap), Mystery Curios, and Victory / Endless / Defeat!

signal forge_selected(offer_idx: int, hero_idx: int, face_slot_idx: int)
signal relic_selected(relic_id: String)
signal skip_or_gold_requested()
signal tavern_requested(action: String, hero_idx: int, recruit_idx: int)
signal curio_requested(choice_id: String)
signal boss_advance_requested(continue_endless: bool)
signal return_title_requested()

var _font: Font
var _tex_loader: Callable
var _run_state: Dictionary = {}
var _forge_offer_idx: int = 0
var _forge_hero_idx: int = 0
var _tavern_slot_idx: int = 0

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

	_title_lbl = _make_lbl("spoils", Vector2(36, 22), Vector2(1060, 48), 40, Color(0.96, 0.82, 0.44))
	_frame.add_child(_title_lbl)

	_sub_rtl = _make_icon_rtl("", Vector2(1100, 28), Vector2(424, 40), 26, Color(1.0, 0.86, 0.36), 26, HORIZONTAL_ALIGNMENT_RIGHT)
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
		return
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
	var step1_lbl := _make_lbl("1. pick a new face", Vector2(0, 0), Vector2(620, 28), 22, Color(0.98, 0.84, 0.44))
	_content.add_child(step1_lbl)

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
		var hl := _make_lbl(h_txt, Vector2(126, 12), Vector2(342, 34), 25, Color(0.98, 0.86, 0.48) if is_sh else Color(0.92, 0.88, 0.80))
		hl.clip_text = true
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(hl)
		var hp_rtl := _make_icon_rtl("hp %d/%d" % [int(h["hp"]), int(h["hp_max"])], Vector2(126, 48), Vector2(200, 32), 20, Color(0.96, 0.56, 0.52), 22, HORIZONTAL_ALIGNMENT_LEFT)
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
	var alt_sep: int = 18 if r_cnt >= 2 else 24
	var alt_row := HBoxContainer.new()
	alt_row.position = Vector2(0, 708)
	alt_row.size = Vector2(1488, 98)
	alt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	alt_row.add_theme_constant_override("separation", alt_sep)
	_content.add_child(alt_row)

	# Adaptive widths guarantee zero overflow even on Elite Victory Drafts (2 relics + bonus gold = 520+520+320+36 = 1396 <= 1488px)!
	var relic_w: float = 520.0 if r_cnt >= 2 else 560.0
	var bonus_w: float = 320.0 if r_cnt >= 2 else 360.0
	for r in relic_offers:
		var rid: String = str(r["id"])
		var rb := Button.new()
		rb.custom_minimum_size = Vector2(relic_w, 94)
		rb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_card(rb, false)
		var rico := TextureRect.new()
		rico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rico.texture = _tex(RogueliteCatalog.icon_res(str(r["icon"])))
		rico.position = Vector2(14, 15)
		rico.size = Vector2(64, 64)
		rico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rb.add_child(rico)
		var rnm := _make_lbl(str(r["name"]), Vector2(88, 8), Vector2(relic_w - 100.0, 30), 23, Color(0.98, 0.84, 0.44))
		rnm.clip_text = true
		rnm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rb.add_child(rnm)
		var rdesc := _make_wrapped_lbl(str(r["desc"]), Vector2(88, 38), Vector2(relic_w - 100.0, 52), 18, Color(0.90, 0.88, 0.82))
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


func _build_vault() -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var offers: Array = pm.get("offers", [])
	_title_lbl.text = "relic vault - pick 1"
	var row := HBoxContainer.new()
	row.position = Vector2(0, 120)
	row.size = Vector2(1488, 430)
	row.add_theme_constant_override("separation", 24)
	_content.add_child(row)

	for r in offers:
		var rid: String = str(r["id"])
		var card := Button.new()
		card.custom_minimum_size = Vector2(480, 410)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_card(card, str(r.get("rarity", "")) == "legendary")
		var ico := TextureRect.new()
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = _tex(RogueliteCatalog.icon_res(str(r["icon"])))
		ico.position = Vector2(168, 36)
		ico.size = Vector2(140, 140)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(ico)
		var nm := _make_lbl(str(r["name"]), Vector2(24, 198), Vector2(428, 42), 28, Color(0.96, 0.82, 0.44))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)
		var dl := _make_wrapped_lbl(str(r["desc"]), Vector2(32, 250), Vector2(416, 140), 22, Color(0.90, 0.87, 0.80))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(dl)
		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("relic_pickup", 0.05)
			relic_selected.emit(rid)
		)
		row.add_child(card)

	var sb := _make_pill("skip", _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(280, 74), "leave vault")
	sb.position = Vector2(604, 640)
	sb.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		skip_or_gold_requested.emit()
	)
	_content.add_child(sb)


func _build_tavern() -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var squad: Array = _run_state.get("squad", [])
	var recruits: Array = pm.get("recruits", [])
	var gold: int = int(_run_state.get("gold", 0))
	_title_lbl.text = "hearth tavern"
	if _tavern_slot_idx >= squad.size():
		_tavern_slot_idx = 0

	# Top: Select which Squad Slot to Promote or Replace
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
		_style_card(b, is_sel)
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
		var nm := _make_lbl(("%s t%d" % [h_short_t, t_n]) if t_n > 1 else h_short_t, Vector2(194, 24), Vector2(276, 36), 25, Color(0.96, 0.84, 0.48))
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		var hp_l := _make_icon_rtl("hp %d/%d" % [int(h["hp"]), int(h["hp_max"])], Vector2(194, 70), Vector2(270, 38), 23, Color(0.96, 0.50, 0.48), 24, HORIZONTAL_ALIGNMENT_LEFT)
		hp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hp_l)
		var cap_hi: int = hi
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_tavern_slot_idx = cap_hi
			refresh(_run_state)
		)
		srow.add_child(b)

	# Mid: Heal 45% + Promote Selected Hero + Continue — exact 3x482 + 2x21 = 1488px flush grid!
	var heal_cost: int = int(pm.get("heal_cost", 20))
	var prom_cost: int = int(pm.get("promote_cost", 40))
	var can_heal: bool = (not bool(pm.get("used_heal", false)) and gold >= heal_cost)
	var can_prom: bool = (not bool(pm.get("used_promote", false)) and gold >= prom_cost and not squad.is_empty() and int(squad[_tavern_slot_idx].get("tier", 1)) < 3)

	var mid_row := HBoxContainer.new()
	mid_row.position = Vector2(0, 186)
	mid_row.size = Vector2(1488, 84)
	mid_row.add_theme_constant_override("separation", 21)
	_content.add_child(mid_row)

	var b_heal := _make_pill("rest +45%% (%dg)" % heal_cost, _tex(RogueliteCatalog.ui_icon_res("icon_heal_camp", "ui/rpg_systems/inventory_items/item_health_vial.png")), Vector2(482, 82), "heal all 3 heroes")
	b_heal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_heal.disabled = not can_heal
	b_heal.modulate = Color.WHITE if can_heal else Color(0.55, 0.55, 0.60, 0.65)
	b_heal.pressed.connect(func() -> void:
		AudioManager.play_sfx("tavern_heal", 0.04)
		AudioManager.play_sfx_delayed("heal", 0.14, 0.04)
		tavern_requested.emit("heal", _tavern_slot_idx, 0)
	)
	mid_row.add_child(b_heal)

	var b_prom := _make_pill("promote +1 (%dg)" % prom_cost, _tex(RogueliteCatalog.ui_icon_res("icon_promote", "ui/rpg_systems/map_factions/hud_xp_star.png")), Vector2(482, 82), "promote selected hero tier (+1 to all dice & +4 max hp)")
	b_prom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_prom.disabled = not can_prom
	b_prom.modulate = Color.WHITE if can_prom else Color(0.55, 0.55, 0.60, 0.65)
	b_prom.pressed.connect(func() -> void:
		AudioManager.play_sfx("promote", 0.04)
		tavern_requested.emit("promote", _tavern_slot_idx, 0)
	)
	mid_row.add_child(b_prom)

	var b_leave := _make_pill("continue", _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(482, 82), "return to map")
	b_leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_leave.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		tavern_requested.emit("leave", 0, 0)
	)
	mid_row.add_child(b_leave)

	# Crystal-clear 1-line captions directly beneath each Tavern action so players know Promote gives +1 ALL dice & +4 max HP!
	var sub_caps := ["heals all 3 heroes", "+1 to all 6 die faces & +4 max hp", "return to the map"]
	for ci in range(3):
		var cl := _make_lbl(sub_caps[ci], Vector2(ci * 503.0, 272), Vector2(482, 24), 18, Color(0.78, 0.82, 0.76))
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(cl)

	# Bottom: 3 Free Recruit Swaps (replace selected squad slot)
	var rlbl := _make_lbl("swap selected hero with a recruit:", Vector2(0, 304), Vector2(700, 32), 22, Color(0.86, 0.82, 0.72))
	_content.add_child(rlbl)

	var rrow := HBoxContainer.new()
	rrow.position = Vector2(0, 346)
	rrow.size = Vector2(1488, 430)
	rrow.add_theme_constant_override("separation", 20)
	_content.add_child(rrow)
	var used_rec: bool = bool(pm.get("used_recruit", false))
	for ri in range(recruits.size()):
		var rec: Dictionary = recruits[ri]
		var card := Button.new()
		card.custom_minimum_size = Vector2(482, 410)
		card.disabled = used_rec
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW if used_rec else Control.CURSOR_POINTING_HAND
		_style_card(card, false)
		card.modulate = Color(0.55, 0.55, 0.60, 0.65) if used_rec else Color.WHITE
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = _tex(RogueliteCatalog.portrait_res(str(rec["id"]), "smile"))
		pt.position = Vector2(116, 18)
		pt.size = Vector2(250, 178)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pt)
		var nm := _make_lbl("%s (%s)" % [str(rec["name"]).split(",")[0], str(rec["role"])], Vector2(20, 206), Vector2(442, 36), 25, Color(0.96, 0.84, 0.48))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(nm)
		var strip := HBoxContainer.new()
		strip.position = Vector2(42, 256)
		strip.size = Vector2(398, 56)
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
		var pas_l := _make_wrapped_lbl(str(rec["passive"]["desc"]), Vector2(24, 322), Vector2(434, 76), 19, Color(0.86, 0.88, 0.80))
		pas_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pas_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pas_l)
		var cap_ri: int = ri
		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("recruit", 0.04)
			AudioManager.play_hero_voice(str(rec["id"]), "select", true)
			tavern_requested.emit("recruit", _tavern_slot_idx, cap_ri)
		)
		rrow.add_child(card)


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
	box.position = Vector2(244, 468)
	box.size = Vector2(1000, 310)
	box.add_theme_constant_override("separation", 18)
	_content.add_child(box)
	var gold: int = int(_run_state.get("gold", 0))
	var squad: Array = _run_state.get("squad", [])
	for ch in curio.get("choices", []):
		var cid: String = str(ch["id"])
		var cop: String = str(ch.get("op", ""))
		var can_pick: bool = true
		if cop == "buy_relic_45" and gold < 45:
			can_pick = false
		elif cop == "promote_lead" and (gold < 30 or squad.is_empty() or int(squad[0].get("tier", 1)) >= 3):
			can_pick = false
		var b := _make_pill(str(ch["label"]), _tex(RogueliteCatalog.ui_icon_res("pin_curio", "ui/rpg_systems/map_factions/pin_location.png")), Vector2(1000, 82), "")
		b.disabled = not can_pick
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_pick else Control.CURSOR_ARROW
		b.modulate = Color.WHITE if can_pick else Color(0.55, 0.55, 0.60, 0.65)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("curio", 0.05)
			curio_requested.emit(cid)
		)
		box.add_child(b)


func _build_act_victory() -> void:
	var pm: Dictionary = _run_state.get("pending_modal", {})
	var is_act3: bool = (str(pm.get("kind", "")) == "act3_victory")
	_title_lbl.text = "act 3 boss vanquished!" if is_act3 else ("act %d cleared!" % int(_run_state.get("act", 1)))

	var relic_claimed: bool = bool(pm.get("relic_claimed", false))
	if not relic_claimed:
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

	if is_act3:
		var b_win := _make_pill("claim victory", _tex("res://assets/ui/rpg_systems/inventory_items/item_crimson_crown.png"), Vector2(440, 88), "finish descent & record score")
		b_win.pressed.connect(func() -> void:
			AudioManager.play_sfx("victory", 0.04)
			boss_advance_requested.emit(false)
		)
		brow.add_child(b_win)

		var b_end := _make_pill("endless act 4+", _tex(RogueliteCatalog.ui_icon_res("icon_ascension", "ui/rpg_systems/map_factions/pin_boss_danger.png")), Vector2(440, 88), "continue looping acts with scaling enemies")
		b_end.pressed.connect(func() -> void:
			AudioManager.play_sfx("dice", 0.05)
			boss_advance_requested.emit(true)
		)
		brow.add_child(b_end)
	else:
		var b_nxt := _make_pill("enter act %d" % (int(_run_state.get("act", 1)) + 1), _tex(RogueliteCatalog.ui_icon_res("icon_next_arrow", "ui/controls/icons/btn_next_normal.png")), Vector2(480, 88), "advance to next act")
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
	var vl := _make_lbl(v_s, Vector2(114, 14), Vector2(120, 52), 44, Color(0.98, 0.88, 0.48))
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
		var rlbl := _make_lbl(rarity, Vector2(sz.x - 132.0, sz.y - 30.0), Vector2(118, 22), 17, rcol)
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(rlbl)

	var sl := _make_lbl(fkind.replace("_", " "), Vector2(114, 70), Vector2(sz.x - 130.0, 46), 21, Color(0.86, 0.84, 0.78))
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
	var rtl := _make_icon_rtl(raw_text, Vector2(18, (sz.y - 34.0) * 0.5), Vector2(sz.x - 36.0, 38), 24, Color(0.95, 0.89, 0.77), 26, HORIZONTAL_ALIGNMENT_CENTER)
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
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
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
