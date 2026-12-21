class_name TutorialOverlay
extends Control

## Top-Down, Step-by-Step Illustrated "How to Play" Guide:
## Scroll straight down — every step is short plain text (with inline icons)
## followed immediately by ONE clean, up-to-date cropped gameplay screenshot.

signal close_requested()

var _font: Font
var _tex_loader: Callable
var _scroll: ScrollContainer
var _step_count: int = 0


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func open_tutorial(_start_page: int = 0) -> void:
	if _scroll != null:
		_scroll.scroll_vertical = 0
	visible = true


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.90)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var frame := Panel.new()
	frame.position = Vector2(140, 52)
	frame.size = Vector2(1640, 976)
	add_child(frame)

	# Clean Header Bar: Title + Subtle Scroll Hint + Close X
	var title := _make_lbl("how to play", Vector2(44, 22), Vector2(480, 48), 40, Color(0.98, 0.84, 0.44))
	frame.add_child(title)

	var sub := _make_lbl("scroll down step by step", Vector2(540, 32), Vector2(560, 32), 22, Color(0.76, 0.74, 0.68))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(sub)

	var bx := _make_btn("x", Vector2(1544, 20), Vector2(58, 56), 24)
	bx.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(bx)

	# Subtle divider under header
	var sep := ColorRect.new()
	sep.color = Color(0.46, 0.38, 0.26, 0.55)
	sep.position = Vector2(36, 86)
	sep.size = Vector2(1568, 2)
	frame.add_child(sep)

	# Top-Down Scrollable Reading Column
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(36, 98)
	_scroll.size = Vector2(1568, 782)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_scroll)

	var center_wrap := CenterContainer.new()
	center_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center_wrap)

	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(1180, 0)
	col.add_theme_constant_override("separation", 34)
	center_wrap.add_child(col)

	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 4)
	col.add_child(top_pad)

	# 11 Linear Top-Down Steps (1 Concept Per Step): Text First -> Followed Directly by ONE Clean Image
	var steps := [
		{
			"title": "1. pick 3 heroes & match duo pairs",
			"desc": "pick any 3 heroes to start your run. heroes glowing in blue pair with your squad to unlock a free duo bonus!",
			"img": "res://assets/ui/tutorial/tut_step1_pick.png",
			"img_h": 540.0,
		},
		{
			"title": "2. check each hero's 6-sided die",
			"desc": "every hero has a unique passive and their own 6-sided die. hover any hero to inspect all 6 faces.",
			"img": "res://assets/ui/tutorial/tut_step2_die.png",
			"img_h": 520.0,
		},
		{
			"title": "3. attack glowing blue enemies",
			"desc": "click an attack die, then click or drag onto any enemy glowing blue to deal damage or apply debuffs.",
			"img": "res://assets/ui/tutorial/tut_step3_targets.png",
			"img_h": 590.0,
		},
		{
			"title": "4. protect glowing green allies & read enemy intents",
			"desc": "shield and heal dice light up allies in green. self and team dice cast in 1 click! watch enemy arrows on the right - a red skull means that hero will die unless you shield, heal, or kill the attacker.",
			"img": "res://assets/ui/tutorial/tut_step4_ally.png",
			"img_h": 590.0,
		},
		{
			"title": "5. lock good dice, reroll & undo",
			"desc": "click the padlock on a hero's die to keep it, then click reroll to roll unlocked dice again. misclicked? hit undo freely before rerolling or clicking end.",
			"img": "res://assets/ui/tutorial/tut_step5_lock_reroll.png",
			"img_h": 240.0,
		},
		{
			"title": "6. the ashen eclipse: umbra, twilight & radiance",
			"desc": "the top-center bar swings every time you cast a die. attacks pull left to umbra; shields and heals pull right to radiance.\n- total umbra (far left): ALL hero and enemy attacks deal +3 damage!\n- total radiance (far right): +2 shield & heal for your team (and enemies fortify +2 too).\n- twilight surge (middle): crossing twilight gives your very next die +2 power!",
			"img": "res://assets/ui/tutorial/tut_step6_eclipse.png",
			"img_h": 150.0,
		},
		{
			"title": "7. hollow overclock (push your luck)",
			"desc": "out of free rerolls? click the red hollow +2 button (up to 3x per turn) to force an extra reroll. a random unlocked hero loses 2 hp and gets hollowed (turning a future roll blank), but gains +2 empower this turn!",
			"img": "res://assets/ui/tutorial/tut_step7_hollow.png",
			"img_h": 240.0,
		},
		{
			"title": "8. choose your path on the map",
			"desc": "click glowing pins from left to right: fights, elites (bonus relics), vaults, die-forges, taverns, and mystery curios. beat 3 act bosses to win - or continue into endless act 4+!",
			"img": "res://assets/ui/tutorial/tut_step6_map.png",
			"img_h": 550.0,
		},
		{
			"title": "9. upgrade your dice in 3 simple steps",
			"desc": "after battles or at a die-forge: 1. pick a new face, 2. pick a hero, 3. click one of their faces to replace it - or skip forging to claim a passive relic or gold + hp.",
			"img": "res://assets/ui/tutorial/tut_step7_forge.png",
			"img_h": 640.0,
		},
		{
			"title": "10. heal, promote & recruit at the hearth tavern",
			"desc": "spend gold at taverns to heal all 3 heroes (+45% hp), promote a hero (+1 to EVERY die face and +4 max hp, up to tier 3), or swap in a fresh hero for free.",
			"img": "res://assets/ui/tutorial/tut_step10_tavern.png",
			"img_h": 640.0,
		},
		{
			"title": "11. daily eclipse & ascension 0-20",
			"desc": "daily eclipse gives everyone the same daily seed plus a special twist modifier. winning standard runs unlocks harder ascension levels (0 to 20) with tougher bosses and tighter economy.",
			"img": "res://assets/ui/tutorial/tut_step10_daily_asc.png",
			"img_h": 320.0,
		},
	]

	_step_count = steps.size() + 1
	for s in steps:
		_add_step_block(col, str(s["title"]), str(s["desc"]), str(s["img"]), float(s["img_h"]))

	# Step 12: Clean Visual Icon Cheat Sheet at the Bottom
	_add_icon_cheatsheet(col)

	var bot_pad := Control.new()
	bot_pad.custom_minimum_size = Vector2(0, 18)
	col.add_child(bot_pad)

	# Bottom Footer: Single Clean "got it!" Button
	var btn_ok := _make_btn("got it!", Vector2(690, 898), Vector2(260, 58), 26)
	btn_ok.pressed.connect(func() -> void:
		AudioManager.play_sfx("nat20", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(btn_ok)


func _add_step_block(parent: VBoxContainer, step_title: String, step_desc: String, img_res: String, img_h: float) -> void:
	var block := VBoxContainer.new()
	block.custom_minimum_size = Vector2(1180, 0)
	block.add_theme_constant_override("separation", 12)
	parent.add_child(block)

	# Step Heading
	var tl := Label.new()
	tl.text = step_title.to_lower()
	tl.add_theme_font_override("font", _font)
	tl.add_theme_font_size_override("font_size", 32)
	tl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	block.add_child(tl)

	# Short Plain-English Description (with inline pixel icons!)
	var rtl := RichTextLabel.new()
	rtl.custom_minimum_size = Vector2(1180, 0)
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	RogueliteCatalog.populate_icon_richtext(rtl, step_desc, _tex_loader, _font, 24, Color(0.92, 0.90, 0.84), 24, HORIZONTAL_ALIGNMENT_LEFT)
	rtl.fit_content = true
	block.add_child(rtl)

	# Directly Underneath: ONE Clean Framed Screenshot
	var frame_box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.09, 0.98)
	sb.border_color = Color(0.54, 0.44, 0.28, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	frame_box.add_theme_stylebox_override("panel", sb)
	block.add_child(frame_box)

	var shot := TextureRect.new()
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shot.custom_minimum_size = Vector2(1152, img_h)
	shot.texture = _tex(img_res)
	frame_box.add_child(shot)


func _add_icon_cheatsheet(parent: VBoxContainer) -> void:
	var block := VBoxContainer.new()
	block.custom_minimum_size = Vector2(1180, 0)
	block.add_theme_constant_override("separation", 14)
	parent.add_child(block)

	var tl := Label.new()
	tl.text = "12. icon cheat sheet"
	tl.add_theme_font_override("font", _font)
	tl.add_theme_font_size_override("font_size", 32)
	tl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	block.add_child(tl)

	var sub := Label.new()
	sub.text = "every battle icon at a glance:"
	sub.add_theme_font_override("font", _font)
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Color(0.90, 0.88, 0.80))
	block.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	block.add_child(grid)

	var items := [
		["res://assets/ui/roguelite/icon_intent_attack.png", "strike",   "hit 1 enemy."],
		["res://assets/ui/roguelite/icon_cleave.png",        "cleave",   "hit all enemies."],
		["res://assets/ui/rpg_systems/classes_stats/class_vanguard.png", "shield", "block hits this turn."],
		["res://assets/ui/rpg_systems/inventory_items/item_health_vial.png", "heal", "restore lost hp."],

		["res://assets/ui/roguelite/icon_cantrip.png",       "cantrip",  "fires free on roll!"],
		["res://assets/ui/roguelite/icon_vampiric.png",      "vampiric", "heals half damage."],
		["res://assets/ui/roguelite/icon_execute.png",       "execute",  "2x vs hurt foes!"],
		["res://assets/ui/roguelite/icon_copy_mirror.png",   "copy die", "copy an ally's die."],

		["res://assets/ui/icons_extra/status_stats/status_poisoned.png",   "poison",  "hurts every turn."],
		["res://assets/ui/roguelite/icon_shocked.png",                     "shock",   "foe hits softer."],
		["res://assets/ui/icons_extra/status_stats/status_ember_ward.png", "ward",    "blocks 1 debuff."],
		["res://assets/ui/icons_extra/status_stats/status_inspired.png",   "empower", "boosts next die."],

		["res://assets/ui/roguelite/icon_lock_padlock.png",  "lock",    "keep die on reroll."],
		["res://assets/ui/roguelite/icon_undo.png",          "undo",    "undo last move."],
		["res://assets/ui/roguelite/icon_lethal_skull.png",  "danger!", "hit will ko hero!"],
		["res://assets/ui/icons_extra/status_stats/status_hollowed.png", "blank", "miss! reroll or forge."],
	]
	for it in items:
		var card := Panel.new()
		card.custom_minimum_size = Vector2(283, 118)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.07, 0.11, 0.96)
		sb.border_color = Color(0.46, 0.38, 0.24, 0.90)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", sb)

		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tex(str(it[0]))
		ic.position = Vector2(14, 27)
		ic.size = Vector2(64, 64)
		card.add_child(ic)

		var nm := _make_lbl(str(it[1]), Vector2(90, 18), Vector2(184, 30), 23, Color(0.98, 0.84, 0.44))
		card.add_child(nm)
		var dl := _make_lbl(str(it[2]), Vector2(90, 52), Vector2(184, 54), 19, Color(0.90, 0.88, 0.80))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(dl)
		grid.add_child(card)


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
