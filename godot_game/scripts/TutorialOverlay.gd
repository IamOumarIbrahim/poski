class_name TutorialOverlay
extends Control

## Sleek 4-Tab "How to Play" Field Guide (1120x660 Gothic Panel):
## 1. Combat & Dice | 2. Map & Economy | 3. Bosses & Endless | 4. Glossary

signal close_requested()

const TAB_TITLES := [
	"1. combat & dice",
	"2. map & economy",
	"3. bosses & endless",
	"4. glossary",
]

var _font: Font
var _tex_loader: Callable
var _active_tab: int = 0

var _tab_btns: Array[Button] = []
var _scroll: ScrollContainer
var _content_col: VBoxContainer


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func open_tutorial(start_tab: int = 0) -> void:
	_select_tab(clampi(start_tab, 0, TAB_TITLES.size() - 1), false)
	visible = true


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.06, 0.90)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var frame := Panel.new()
	frame.position = Vector2(400, 210)
	frame.size = Vector2(1120, 660)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.06, 0.05, 0.09, 0.97)
	fsb.border_color = Color(0.58, 0.46, 0.28, 0.95)
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(10)
	fsb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	fsb.shadow_size = 24
	frame.add_theme_stylebox_override("panel", fsb)
	add_child(frame)

	# Header
	var title := _make_lbl("how to play", Vector2(28, 16), Vector2(640, 40), 32, Color(0.98, 0.84, 0.44))
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(title)

	var bx := _make_close_btn("x", Vector2(1046, 14), Vector2(48, 44))
	bx.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(bx)

	# 4-Tab Bar
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(28, 66)
	tab_row.size = Vector2(1064, 44)
	tab_row.add_theme_constant_override("separation", 10)
	frame.add_child(tab_row)

	_tab_btns.clear()
	for i in range(TAB_TITLES.size()):
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(258, 44)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.text = TAB_TITLES[i]
		tb.add_theme_font_override("font", _font)
		tb.add_theme_font_size_override("font_size", 20)
		var cap_i: int = i
		tb.pressed.connect(func() -> void:
			_select_tab(cap_i, true)
		)
		tab_row.add_child(tb)
		_tab_btns.append(tb)

	var sep := ColorRect.new()
	sep.color = Color(0.46, 0.38, 0.26, 0.55)
	sep.position = Vector2(28, 118)
	sep.size = Vector2(1064, 2)
	frame.add_child(sep)

	# Scrollable Content Body
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(28, 128)
	_scroll.size = Vector2(1064, 456)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_scroll)

	_content_col = VBoxContainer.new()
	_content_col.custom_minimum_size = Vector2(1044, 0)
	_content_col.add_theme_constant_override("separation", 12)
	_scroll.add_child(_content_col)

	# Footer "got it!" button
	var btn_ok := _make_footer_btn("got it!", Vector2(440, 598), Vector2(240, 46))
	btn_ok.pressed.connect(func() -> void:
		AudioManager.play_sfx("nat20", 0.05)
		visible = false
		close_requested.emit()
	)
	frame.add_child(btn_ok)

	_select_tab(0, false)


func _select_tab(tab_idx: int, play_sfx: bool) -> void:
	_active_tab = tab_idx
	if play_sfx:
		AudioManager.play_sfx("page", 0.05)
	for i in range(_tab_btns.size()):
		var b: Button = _tab_btns[i]
		var is_act: bool = (i == _active_tab)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.18, 0.14, 0.08, 0.98) if is_act else Color(0.09, 0.08, 0.13, 0.92)
		sb.border_color = Color(0.98, 0.82, 0.36, 0.98) if is_act else Color(0.42, 0.35, 0.26, 0.85)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", sb)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.bg_color = Color(0.22, 0.17, 0.10, 0.98)
		sbh.border_color = Color(1.0, 0.90, 0.56, 0.98)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("pressed", sbh)
		b.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48) if is_act else Color(0.86, 0.82, 0.74))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.62))

	if _scroll != null:
		_scroll.scroll_vertical = 0
	_rebuild_tab_content()


func _rebuild_tab_content() -> void:
	if _content_col == null:
		return
	for ch in _content_col.get_children():
		ch.queue_free()

	match _active_tab:
		0:
			_build_tab_combat()
		1:
			_build_tab_map_economy()
		2:
			_build_tab_bosses_endless()
		_:
			_build_tab_glossary()


func _build_tab_combat() -> void:
	_add_callout(
		"3-hero squad & dice tray",
		"each hero rolls one face from their bespoke 6-sided die every turn. hover any hero portrait or die header to inspect their passive and all 6 faces."
	)
	var cards := [
		{
			"icon": RogueliteCatalog.icon_res("reroll"),
			"title": "roll, lock & undo",
			"desc": "click the padlock on any die to keep it, then hit reroll (r) to re-cast unlocked dice. misclicked? press undo (z) freely before rerolling or ending turn.",
		},
		{
			"icon": RogueliteCatalog.icon_res("strike"),
			"title": "click or drag onto targets",
			"desc": "drag a die directly onto a glowing blue enemy or green ally, or click the die then click a target. self and team dice cast in 1 click!",
		},
		{
			"icon": RogueliteCatalog.icon_res("wounded"),
			"title": "targeting & enemy intents",
			"desc": "enemy cards telegraph their next move and target arrow. a red lethal skull warns that an incoming hit will ko your hero unless you shield, heal, or kill the foe.",
		},
		{
			"icon": RogueliteCatalog.icon_res("empower"),
			"title": "umbra -> radiance track",
			"desc": "attacks pull left toward umbra (+3 attack dmg for all at far left); shields & heals pull right toward radiance (+2 shield & heal at far right). crossing twilight (0) empowers your next die +2!",
		},
	]
	_add_icon_cards_grid(cards, 2)


func _build_tab_map_economy() -> void:
	_add_callout(
		"chart your descent across 3 acts",
		"follow connected pins from left to right. every node type shapes your squad's strength before the act boss."
	)
	var cards := [
		{
			"icon": RogueliteCatalog.icon_res("strike"),
			"title": "battle & elite nodes",
			"desc": "skirmishes award gold and a die-forge draft. elites are tougher foes that drop bonus passive relics and rare alchemical tinctures.",
		},
		{
			"icon": RogueliteCatalog.icon_res("heal"),
			"title": "hearth tavern & campfire",
			"desc": "spend gold at taverns to heal all heroes (up to 45% hp), promote a hero (+1 to all dice & +4 max hp), or swap in a fresh hero for your squad.",
		},
		{
			"icon": RogueliteCatalog.icon_res("gold"),
			"title": "vault / merchant & relics",
			"desc": "buy relics with gold at the vault. your tincture belt holds up to 3 elite-drop tinctures — drink them mid-combat without spending a die!",
		},
		{
			"icon": RogueliteCatalog.icon_res("copy_die"),
			"title": "die-forge & mystery curios",
			"desc": "at a die-forge, pick a new face, choose a hero, and overwrite any of their 6 slots. curio (?) nodes offer high-stakes bargains and blind tarots.",
		},
	]
	_add_icon_cards_grid(cards, 2)


func _build_tab_bosses_endless() -> void:
	_add_callout(
		"act bosses, eclipse phase ii & endless descent",
		"defeat the act 3 boss to claim standard victory — or descend into endless act 4+ where enemies, bosses, and hero tier caps continue scaling."
	)
	var cards := [
		{
			"icon": RogueliteCatalog.icon_res("boss_phase2"),
			"title": "boss traits & 50% hp phase ii",
			"desc": "every act boss carries a signature passive trait. dropping a boss to the 50% hp notch triggers eclipse phase ii with new shields, buffs, or twists.",
		},
		{
			"icon": RogueliteCatalog.icon_res("execute"),
			"title": "act 3 victory vs endless act 4+",
			"desc": "clearing act 3 unlocks victory and endless mode. in act 4+, enemy hp and intent values scale each act while heroes can promote beyond tier 3.",
		},
		{
			"icon": RogueliteCatalog.icon_res("revenge"),
			"title": "spurned heroes & redemption",
			"desc": "heroes passed over at a tavern may ambush you later as vengeful foes. defeat them in battle to earn bonus gold and redeem them back to the tavern pool!",
		},
		{
			"icon": RogueliteCatalog.icon_res("cursed"),
			"title": "ascensions (0 to 20)",
			"desc": "winning runs unlocks higher ascension tiers on squad select, adding cumulative rules: tougher elites, tighter gold, boss wards, and lethal apex challenges.",
		},
	]
	_add_icon_cards_grid(cards, 2)


func _build_tab_glossary() -> void:
	_add_callout(
		"hotkeys: [r] reroll   |   [space] end turn   |   [z] undo   |   [esc] settings / close",
		""
	)
	var entries := [
		{"icon": RogueliteCatalog.icon_res("poison"),     "title": "poison",   "desc": "deals damage equal to stacks at end of turn, then ticks down."},
		{"icon": RogueliteCatalog.icon_res("shield"),     "title": "shield",   "desc": "absorbs incoming hp damage until the start of your next turn."},
		{"icon": RogueliteCatalog.icon_res("shock"),      "title": "shock",    "desc": "reduces the target's outgoing attack damage by its stack count."},
		{"icon": RogueliteCatalog.icon_res("empower"),    "title": "empower",  "desc": "adds bonus power to the hero's next cast die. unused empower expires at end of turn unless gained after their die was used."},
		{"icon": RogueliteCatalog.icon_res("cleanse"),    "title": "cleanse",  "desc": "strips negative debuffs (poison, shock, hollowed, cursed), grants +1 ward, and heals."},
		{"icon": RogueliteCatalog.icon_res("vampiric"),   "title": "vampiric", "desc": "heals the caster for half of the unblocked damage dealt."},
		{"icon": RogueliteCatalog.icon_res("execute"),    "title": "execute",  "desc": "deals 2x damage at or below 50% hp, or 0.75x above 50% hp."},
		{"icon": RogueliteCatalog.icon_res("revenge"),    "title": "revenge",  "desc": "spurned tavern heroes invade combat; defeat them to redeem them."},
		{"icon": RogueliteCatalog.icon_res("blank"),      "title": "hollowed", "desc": "corrupts a future roll into a blank miss; cleanse to remove."},
	]
	_add_icon_cards_grid(entries, 3)


func _add_callout(heading: String, body: String) -> void:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.09, 0.14, 0.94)
	sb.border_color = Color(0.56, 0.45, 0.28, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	box.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	box.add_child(vb)

	var hl := Label.new()
	hl.text = heading.to_lower()
	hl.add_theme_font_override("font", _font)
	hl.add_theme_font_size_override("font_size", 21)
	hl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	vb.add_child(hl)

	if not body.is_empty():
		var bl := Label.new()
		bl.text = body.to_lower()
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.add_theme_font_override("font", _font)
		bl.add_theme_font_size_override("font_size", 18)
		bl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82))
		vb.add_child(bl)

	_content_col.add_child(box)


func _add_icon_cards_grid(items: Array, cols: int) -> void:
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_col.add_child(grid)

	var card_w: float = 500.0 if cols == 2 else 330.0
	var card_h: float = 138.0 if cols == 2 else 118.0
	var ico_sz: float = 52.0 if cols == 2 else 42.0

	for raw_it in items:
		var it: Dictionary = raw_it
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(card_w, card_h)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.07, 0.11, 0.96)
		sb.border_color = Color(0.46, 0.38, 0.24, 0.90)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(12)
		card.add_theme_stylebox_override("panel", sb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _tex(str(it.get("icon", "")))
		ic.custom_minimum_size = Vector2(ico_sz, ico_sz)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(ic)

		var tvb := VBoxContainer.new()
		tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvb.add_theme_constant_override("separation", 4)
		hb.add_child(tvb)

		var nm := Label.new()
		nm.text = str(it.get("title", "")).to_lower()
		nm.add_theme_font_override("font", _font)
		nm.add_theme_font_size_override("font_size", 20 if cols == 2 else 18)
		nm.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvb.add_child(nm)

		var dl := Label.new()
		dl.text = str(it.get("desc", "")).to_lower()
		dl.add_theme_font_override("font", _font)
		dl.add_theme_font_size_override("font_size", 16 if cols == 2 else 15)
		dl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.80))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvb.add_child(dl)

		grid.add_child(card)


func _make_close_btn(txt: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = sz
	b.text = txt.to_lower()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.14, 0.94)
	sb.border_color = Color(0.54, 0.44, 0.28, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.20, 0.15, 0.10, 0.98)
	sbh.border_color = Color(0.98, 0.84, 0.44, 0.98)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	return b


func _make_footer_btn(txt: String, pos: Vector2, sz: Vector2) -> Button:
	var b := _make_close_btn(txt, pos, sz)
	b.add_theme_font_size_override("font_size", 24)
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
