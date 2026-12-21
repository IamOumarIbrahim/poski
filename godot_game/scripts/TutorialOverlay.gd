class_name TutorialOverlay
extends Control

## Ultra-Visual, 5th-Grader-Clear "How to Play" Guide:
## 4 illustrated pages combining cropped real gameplay screenshots, cohesive Hi-Bit icons,
## and tiny plain-English captions so anyone grasps the entire roguelite loop in 20 seconds.

signal close_requested()

const PAGE_TITLES := ["1. pick 3", "2. combat", "3. icons", "4. map & forge"]

var _font: Font
var _tex_loader: Callable
var _page_idx: int = 0
var _tab_btns: Array[TextureButton] = []
var _pages: Array[Control] = []
var _btn_prev: TextureButton
var _btn_next: TextureButton
var _btn_next_lbl: Label
var _page_lbl: Label


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func open_tutorial(start_page: int = 0) -> void:
	_show_page(clampi(start_page, 0, PAGE_TITLES.size() - 1))
	visible = true


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.90)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var frame := Panel.new()
	frame.position = Vector2(140, 56)
	frame.size = Vector2(1640, 968)
	add_child(frame)

	# Top 4 Tab Buttons + Close X (exact symmetric 36px inner margin)
	for i in range(PAGE_TITLES.size()):
		var tb := _make_btn(PAGE_TITLES[i], Vector2(36 + i * 366, 22), Vector2(348, 58), 23)
		var cap_i: int = i
		tb.pressed.connect(func() -> void:
			AudioManager.play_sfx("click", 0.05)
			_show_page(cap_i)
		)
		frame.add_child(tb)
		_tab_btns.append(tb)

	var bx := _make_btn("x", Vector2(1546, 22), Vector2(58, 58), 24)
	bx.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(bx)

	# Content Container (1568 x 756)
	var holder := Control.new()
	holder.position = Vector2(36, 102)
	holder.size = Vector2(1568, 756)
	frame.add_child(holder)

	_pages.append(_build_page_pick3(holder))
	_pages.append(_build_page_combat(holder))
	_pages.append(_build_page_icons(holder))
	_pages.append(_build_page_map_forge(holder))

	# Bottom Nav Strip (Prev / Page X of 4 / Next or Got It!)
	_btn_prev = _make_btn("back", Vector2(36, 886), Vector2(220, 58), 24)
	_btn_prev.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		_show_page(maxi(0, _page_idx - 1))
	)
	frame.add_child(_btn_prev)

	_page_lbl = _make_lbl("1 / 4", Vector2(680, 896), Vector2(280, 38), 24, Color(0.86, 0.82, 0.72))
	_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(_page_lbl)

	_btn_next = _make_btn("next", Vector2(1384, 886), Vector2(220, 58), 24)
	_btn_next_lbl = _btn_next.get_child(0) as Label
	_btn_next.pressed.connect(func() -> void:
		if _page_idx < _pages.size() - 1:
			AudioManager.play_sfx("page", 0.05)
			_show_page(_page_idx + 1)
		else:
			AudioManager.play_sfx("nat20", 0.05)
			visible = false
			close_requested.emit()
	)
	frame.add_child(_btn_next)


func _build_page_pick3(parent: Control) -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(p)

	# Left: Real cropped Squad + 6-Face Die Inspector screenshot
	var shot_box := _make_card(Vector2(0, 4), Vector2(820, 744))
	p.add_child(shot_box)
	var shot := TextureRect.new()
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shot.texture = _tex("res://assets/ui/tutorial/tut_squad_die.png")
	shot.position = Vector2(12, 12)
	shot.size = Vector2(796, 676)
	shot_box.add_child(shot)
	var cap := _make_lbl("your 3 heroes & their 6-sided dice", Vector2(12, 698), Vector2(796, 36), 22, Color(0.96, 0.84, 0.48))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shot_box.add_child(cap)

	# Right: 3 Big Simple Step Cards (3x234 + 2x21 = 744px flush!)
	var steps := [
		{
			"ico": RogueliteCatalog.portrait_res("mc_default", "smile"),
			"title": "1. pick any 3 heroes",
			"desc": "all 25 heroes are unlocked! every hero has their own custom 6-sided die.",
			"is_portrait": true,
		},
		{
			"ico": "res://assets/ui/roguelite/icon_duo_synergy.png",
			"title": "2. match hero pairs",
			"desc": "certain hero pairs unlock a free duo bonus that helps your whole team.",
			"is_portrait": false,
		},
		{
			"ico": "res://assets/ui/roguelite/icon_play_emblem.png",
			"title": "3. beat 3 bosses to win",
			"desc": "win fights, upgrade your dice, and beat 3 act bosses - or try daily mode!",
			"is_portrait": false,
		},
	]
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var card := _make_card(Vector2(844, 4 + i * 255), Vector2(724, 234))
		p.add_child(card)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tex(str(s["ico"]))
		if bool(s["is_portrait"]):
			ic.position = Vector2(22, 54)
			ic.size = Vector2(154, 124)
		else:
			ic.position = Vector2(40, 66)
			ic.size = Vector2(104, 104)
		card.add_child(ic)

		var tl := _make_lbl(str(s["title"]), Vector2(198, 38), Vector2(490, 42), 29, Color(0.98, 0.84, 0.44))
		card.add_child(tl)
		var dl := _make_lbl(str(s["desc"]), Vector2(198, 92), Vector2(490, 120), 23, Color(0.90, 0.88, 0.80))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(dl)

	return p


func _build_page_combat(parent: Control) -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(p)

	# Top Left: Zoomed Hero Red-Skull Danger + Boss Intent Arrow (2x772 + 24 = 1568px!)
	var left_box := _make_card(Vector2(0, 4), Vector2(772, 488))
	p.add_child(left_box)
	var lshot := TextureRect.new()
	lshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lshot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lshot.texture = _tex("res://assets/ui/tutorial/tut_combat_intents.png")
	lshot.position = Vector2(18, 16)
	lshot.size = Vector2(736, 412)
	left_box.add_child(lshot)
	var lcap := _make_lbl("red skull = danger!  boss arrow shows target.", Vector2(16, 438), Vector2(740, 38), 22, Color(0.96, 0.84, 0.48))
	lcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_box.add_child(lcap)

	# Top Right: Zoomed Custom Ability Dice Tray (Lock, Reroll, Undo, End)
	var right_box := _make_card(Vector2(796, 4), Vector2(772, 488))
	p.add_child(right_box)
	var rshot := TextureRect.new()
	rshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rshot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rshot.texture = _tex("res://assets/ui/tutorial/tut_combat_tray.png")
	rshot.position = Vector2(16, 92)
	rshot.size = Vector2(740, 260)
	right_box.add_child(rshot)
	var rcap := _make_lbl("your 3 hero dice + lock, reroll, undo & end.", Vector2(16, 438), Vector2(740, 38), 22, Color(0.96, 0.84, 0.48))
	rcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_box.add_child(rcap)

	# Bottom: 4 Flush Step Cards (4x377 + 3x20 = 1568px exact!)
	var steps := [
		{"ico": "res://assets/ui/roguelite/icon_intent_attack.png", "title": "1. check right", "desc": "enemies show who they will hit and how hard."},
		{"ico": "res://assets/ui/roguelite/icon_reroll.png",        "title": "2. lock & roll", "desc": "lock dice you like. reroll bad dice up to 2x."},
		{"ico": "res://assets/ui/roguelite/icon_cleave.png",        "title": "3. click to cast", "desc": "click a hero's die, then click a glowing target."},
		{"ico": "res://assets/ui/roguelite/icon_lethal_skull.png",  "title": "4. stop skulls", "desc": "red skull = hero dies! shield or heal, then hit end."},
	]
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var card := _make_card(Vector2(i * 397, 512), Vector2(377, 236))
		p.add_child(card)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tex(str(s["ico"]))
		ic.position = Vector2(150, 18)
		ic.size = Vector2(76, 76)
		card.add_child(ic)

		var tl := _make_lbl(str(s["title"]), Vector2(14, 102), Vector2(349, 36), 25, Color(0.98, 0.84, 0.44))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(tl)
		var dl := _make_lbl(str(s["desc"]), Vector2(18, 144), Vector2(341, 80), 20, Color(0.90, 0.88, 0.80))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(dl)

	return p


func _build_page_icons(parent: Control) -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(p)

	# 4x4 Flush Grid of 16 Core Icons (4x377 + 3x20 = 1568px, 4x172 + 3x18 = 742px!)
	var items := [
		["res://assets/ui/roguelite/icon_intent_attack.png", "strike",   "hit 1 enemy."],
		["res://assets/ui/roguelite/icon_cleave.png",        "cleave",   "hit all enemies."],
		["res://assets/ui/rpg_systems/classes_stats/class_vanguard.png", "shield", "block hits this turn."],
		["res://assets/ui/rpg_systems/inventory_items/item_health_vial.png", "heal", "get back lost hp."],

		["res://assets/ui/roguelite/icon_cantrip.png",       "cantrip",  "triggers free on roll!"],
		["res://assets/ui/roguelite/icon_vampiric.png",      "vampiric", "heals half damage dealt."],
		["res://assets/ui/roguelite/icon_execute.png",       "execute",  "2x hit on hurt foes!"],
		["res://assets/ui/roguelite/icon_copy_mirror.png",   "copy die", "copy an ally's die."],

		["res://assets/ui/icons_extra/status_stats/status_poisoned.png",   "poison",  "hurts every turn."],
		["res://assets/ui/roguelite/icon_shocked.png",                     "shock",   "enemy hits softer."],
		["res://assets/ui/icons_extra/status_stats/status_ember_ward.png", "ward",    "blocks 1 bad status."],
		["res://assets/ui/icons_extra/status_stats/status_inspired.png",   "empower", "boosts your next die."],

		["res://assets/ui/roguelite/icon_lock_padlock.png",  "lock",    "keep die when rolling."],
		["res://assets/ui/roguelite/icon_undo.png",          "undo",    "take back last move."],
		["res://assets/ui/roguelite/icon_lethal_skull.png",  "danger!", "this hit will ko hero!"],
		["res://assets/ui/icons_extra/status_stats/status_hollowed.png", "blank", "miss! reroll or forge it."],
	]
	for i in range(items.size()):
		var col: int = i % 4
		var row: int = int(i / 4)
		var it: Array = items[i]
		var card := _make_card(Vector2(col * 397, 4 + row * 190), Vector2(377, 172))
		p.add_child(card)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tex(str(it[0]))
		ic.position = Vector2(20, 44)
		ic.size = Vector2(84, 84)
		card.add_child(ic)

		var tl := _make_lbl(str(it[1]), Vector2(122, 34), Vector2(240, 36), 26, Color(0.98, 0.84, 0.44))
		card.add_child(tl)
		var dl := _make_lbl(str(it[2]), Vector2(122, 78), Vector2(240, 74), 21, Color(0.90, 0.88, 0.80))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(dl)

	return p


func _build_page_map_forge(parent: Control) -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(p)

	# Top Left: Map Screenshot + Simple Caption (2x772 + 24 = 1568px!)
	var mbox := _make_card(Vector2(0, 4), Vector2(772, 470))
	p.add_child(mbox)
	var mshot := TextureRect.new()
	mshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mshot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mshot.texture = _tex("res://assets/ui/tutorial/tut_map.png")
	mshot.position = Vector2(12, 12)
	mshot.size = Vector2(748, 396)
	mbox.add_child(mshot)
	var mcap := _make_lbl("click any glowing gold pin left to right to reach the boss.", Vector2(14, 418), Vector2(744, 40), 21, Color(0.96, 0.84, 0.48))
	mcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mbox.add_child(mcap)

	# Top Right: Die-Forge Screenshot + Simple Caption
	var fbox := _make_card(Vector2(796, 4), Vector2(772, 470))
	p.add_child(fbox)
	var fshot := TextureRect.new()
	fshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fshot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fshot.texture = _tex("res://assets/ui/tutorial/tut_forge.png")
	fshot.position = Vector2(12, 12)
	fshot.size = Vector2(748, 396)
	fbox.add_child(fshot)
	var fcap := _make_lbl("after fights or at a forge, swap weak die faces for strong ones!", Vector2(14, 418), Vector2(744, 40), 21, Color(0.96, 0.84, 0.48))
	fcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fbox.add_child(fcap)

	# Bottom: 7 Flush Map Pin Cards (7x212 + 6x14 = 1568px exact!)
	var pins := [
		["res://assets/ui/roguelite/pin_skirmish.png",               "fight",      "gold & new die"],
		["res://assets/ui/roguelite/pin_elite.png",                  "hard fight", "relic & gold"],
		["res://assets/ui/roguelite/pin_forge.png",                  "die-forge",  "upgrade a die"],
		["res://assets/ui/roguelite/pin_vault.png",                  "vault",      "free relic"],
		["res://assets/ui/rpg_systems/map_factions/pin_tavern_safe.png", "tavern", "heal or swap"],
		["res://assets/ui/roguelite/pin_curio.png",                  "mystery",    "pick a deal"],
		["res://assets/ui/rpg_systems/map_factions/pin_boss_danger.png", "act boss", "win the act!"],
	]
	for i in range(pins.size()):
		var pi: Array = pins[i]
		var card := _make_card(Vector2(i * 226, 496), Vector2(212, 252))
		p.add_child(card)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tex(str(pi[0]))
		ic.position = Vector2(60, 24)
		ic.size = Vector2(92, 92)
		card.add_child(ic)

		var tl := _make_lbl(str(pi[1]), Vector2(10, 132), Vector2(192, 34), 24, Color(0.98, 0.84, 0.44))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(tl)
		var dl := _make_lbl(str(pi[2]), Vector2(10, 174), Vector2(192, 58), 20, Color(0.88, 0.86, 0.78))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(dl)

	return p


func _show_page(idx: int) -> void:
	_page_idx = clampi(idx, 0, _pages.size() - 1)
	for i in range(_pages.size()):
		_pages[i].visible = (i == _page_idx)
	for i in range(_tab_btns.size()):
		var b: TextureButton = _tab_btns[i]
		var is_act: bool = (i == _page_idx)
		b.set_meta("_is_act", is_act)
		b.texture_normal = _tex("res://assets/ui/buttons/%s.png" % ("btn_light_gold_md_menu_260x64" if is_act else "btn_dark_md_menu_260x64"))
		var lbl: Label = b.get_child(0) as Label
		if lbl != null:
			lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04) if is_act else Color(0.95, 0.89, 0.77))
	_btn_prev.visible = (_page_idx > 0)
	_page_lbl.text = "%d / %d" % [_page_idx + 1, _pages.size()]
	if _btn_next_lbl != null:
		_btn_next_lbl.text = "got it!" if _page_idx == _pages.size() - 1 else "next"


func _make_card(pos: Vector2, sz: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.11, 0.96)
	sb.border_color = Color(0.50, 0.40, 0.24, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_btn(txt: String, pos: Vector2, sz: Vector2, fsz: int) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	b.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	b.position = pos
	b.size = sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsz)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04)))
	b.mouse_exited.connect(func() -> void:
		var is_act: bool = bool(b.get_meta("_is_act")) if b.has_meta("_is_act") else false
		l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04) if is_act else Color(0.95, 0.89, 0.77))
	)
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
