extends Control

## POSKI — Native Godot 4.8 Dark Gothic Pixel-Art 3-Layer Infinite D&D Dialogue RPG.
## Built iteratively: Iteration 2 (Lean Bootable Core: Starting Screen -> HD Loading -> Living Portrait Dialogue + Rune Decode + Voice + Music).

const ALAGARD_PATH := "res://assets/fonts/alagard/alagard.ttf"
const LIVING_SHADER_PATH := "res://shaders/living_portrait.gdshader"

const PARTICLE_THEMES := {
	"amber":   Color(1.0, 0.75, 0.30),
	"emerald": Color(0.35, 1.0, 0.57),
	"ash":     Color(0.73, 0.80, 0.88),
	"crimson": Color(0.92, 0.27, 0.33),
	"cyan":    Color(0.37, 0.88, 1.0),
}

const LOADING_SCREENS := [
	{"file": "res://assets/poski_loading_screen.png",   "tip": "Dr. Voss's lightning coils stabilize Hollowed minds - listen before striking."},
	{"file": "res://assets/poski_loading_screen_2.png", "tip": "Jinn still wears a torn scrap of his old green scarecrow tunic."},
	{"file": "res://assets/poski_loading_screen_3.png", "tip": "Empress Python and Dr. Fletch were once Master Tori's top rival students."},
	{"file": "res://assets/poski_loading_screen_4.png", "tip": "Recruited allies grant Advantage during Empress Camille's final showdown."},
]

const RUNE_GLYPHS := "*+#~^%?!"

var font_alagard: FontFile
var living_shader: Shader
var _tex_cache: Dictionary = {}

# Screens
var screen_title: Control
var screen_loading: Control
var screen_dialogue: Control

# Loading UI
var loading_bg: TextureRect
var loading_fill_clip: Control
var loading_tip_lbl: Label

# Dialogue UI
var dlg_bg: TextureRect
var dlg_portrait: TextureRect
var dlg_portrait_mat: ShaderMaterial
var dlg_speaker_lbl: Label
var dlg_text_rtl: RichTextLabel
var dlg_choices_grid: GridContainer
var dlg_continue_icon: TextureRect
var dlg_hud_lbl: Label
var dlg_roll_lbl: Label

# Rune Decode State
var _full_text := ""
var _keywords: Array = []
var _reveal_progress := 0.0
var _reveal_done := true
var _reveal_speed := 36.0 # chars/sec

var current_screen := "title"


func _ready() -> void:
	font_alagard = _load_font(ALAGARD_PATH)
	living_shader = load(LIVING_SHADER_PATH)

	_build_title_screen()
	_build_loading_screen()
	_build_dialogue_screen()

	GameClient.state_updated.connect(_on_state_updated)
	GameClient.request_failed.connect(_on_request_failed)
	GameClient.fetch_catalog()

	show_screen("title")
	AudioManager.play_music("01_starting_screen", 1.2)


func _process(delta: float) -> void:
	if current_screen == "dialogue" and not _reveal_done:
		_reveal_progress += delta * _reveal_speed
		var shown := int(floor(_reveal_progress))
		if shown >= _full_text.length():
			_reveal_done = true
			dlg_text_rtl.text = _format_highlighted_text(_full_text, _keywords)
			dlg_continue_icon.visible = true
		else:
			dlg_text_rtl.text = format_rune_decode(_full_text, shown)


func _unhandled_input(event: InputEvent) -> void:
	if current_screen != "dialogue":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_SPACE:
			if not _reveal_done:
				_reveal_done = true
				dlg_text_rtl.text = _format_highlighted_text(_full_text, _keywords)
				dlg_continue_icon.visible = true
		elif kev.keycode >= KEY_1 and kev.keycode <= KEY_4:
			var idx: int = int(kev.keycode) - int(KEY_1)
			if idx < dlg_choices_grid.get_child_count():
				var btn := dlg_choices_grid.get_child(idx)
				if btn is BaseButton and not btn.disabled:
					btn.pressed.emit()


static func format_rune_decode(full_text: String, revealed_count: int) -> String:
	var n := clampi(revealed_count, 0, full_text.length())
	var out := full_text.substr(0, n)
	# Flash 2 arcane rune glyphs on the leading edge of the text!
	var edge := mini(2, full_text.length() - n)
	for i in range(edge):
		var ch := full_text.substr(n + i, 1)
		if ch == " " or ch == "\n":
			out += ch
		else:
			var g_idx := (n + i * 3 + int(Time.get_ticks_msec() / 55)) % RUNE_GLYPHS.length()
			out += "[color=#3c7a89]" + RUNE_GLYPHS.substr(g_idx, 1) + "[/color]"
	return out


func _format_highlighted_text(raw: String, keywords: Array) -> String:
	var res := raw
	for kw in keywords:
		var s := str(kw)
		if not s.is_empty() and res.find(s) != -1:
			res = res.replace(s, "[color=#9e1e20][b]" + s + "[/b][/color]")
	return res


func _load_font(res_path: String) -> FontFile:
	var abs_p := ProjectSettings.globalize_path(res_path)
	var f := FontFile.new()
	if FileAccess.file_exists(abs_p):
		f.load_dynamic_font(abs_p)
	return f


func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var abs_p := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_p):
		return null
	var img := Image.load_from_file(abs_p)
	if img == null:
		return null
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[res_path] = tex
	return tex


func _make_pixel_button(label_text: String, normal_tex_path: String, hover_tex_path: String, min_size: Vector2, font_size: int = 26) -> TextureButton:
	var btn := TextureButton.new()
	btn.custom_minimum_size = min_size
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_normal = _load_tex(normal_tex_path)
	btn.texture_hover = _load_tex(hover_tex_path)
	btn.texture_pressed = _load_tex(hover_tex_path)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_override("font", font_alagard)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)

	btn.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("hover", 0.06)
		lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.05))
	)
	btn.mouse_exited.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
	)
	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.04)
	)
	return btn


func _build_title_screen() -> void:
	screen_title = Control.new()
	screen_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen_title)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = _load_tex("res://assets/poski_starting_screen.png")
	screen_title.add_child(bg)

	var menu_box := VBoxContainer.new()
	menu_box.position = Vector2(820, 560)
	menu_box.add_theme_constant_override("separation", 18)
	screen_title.add_child(menu_box)

	var btn_camp := _make_pixel_button("NEW CAMPAIGN", "res://assets/ui/buttons/btn_dark_md_menu_260x64.png", "res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png", Vector2(320, 74), 28)
	btn_camp.pressed.connect(func() -> void: _start_with_loading("campaign"))
	menu_box.add_child(btn_camp)

	var btn_inf := _make_pixel_button("INFINITE MODE", "res://assets/ui/buttons/btn_dark_md_menu_260x64.png", "res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png", Vector2(320, 74), 28)
	btn_inf.pressed.connect(func() -> void: _start_with_loading("infinite"))
	menu_box.add_child(btn_inf)

	var btn_quit := _make_pixel_button("QUIT", "res://assets/ui/buttons/btn_dark_md_menu_260x64.png", "res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png", Vector2(320, 74), 28)
	btn_quit.pressed.connect(func() -> void: get_tree().quit())
	menu_box.add_child(btn_quit)


func _build_loading_screen() -> void:
	screen_loading = Control.new()
	screen_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen_loading)

	loading_bg = TextureRect.new()
	loading_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_loading.add_child(loading_bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.06, 0.09, 0.72)
	shade.position = Vector2(0, 910)
	shade.size = Vector2(1920, 170)
	screen_loading.add_child(shade)

	loading_tip_lbl = Label.new()
	loading_tip_lbl.position = Vector2(60, 960)
	loading_tip_lbl.size = Vector2(1260, 70)
	loading_tip_lbl.add_theme_font_override("font", font_alagard)
	loading_tip_lbl.add_theme_font_size_override("font_size", 28)
	loading_tip_lbl.add_theme_color_override("font_color", Color(0.92, 0.85, 0.70))
	screen_loading.add_child(loading_tip_lbl)

	var bar_holder := Control.new()
	bar_holder.position = Vector2(1420, 946)
	bar_holder.size = Vector2(440, 110)
	screen_loading.add_child(bar_holder)

	loading_fill_clip = Control.new()
	loading_fill_clip.clip_contents = true
	loading_fill_clip.position = Vector2(36, 30)
	loading_fill_clip.size = Vector2(0, 48)
	bar_holder.add_child(loading_fill_clip)

	var fill_tex := TextureRect.new()
	fill_tex.texture = _load_tex("res://assets/ui/loading_bar_fill.png")
	fill_tex.size = Vector2(368, 48)
	fill_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_fill_clip.add_child(fill_tex)

	var frame_tex := TextureRect.new()
	frame_tex.texture = _load_tex("res://assets/ui/loading_bar_frame.png")
	frame_tex.size = Vector2(440, 108)
	frame_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar_holder.add_child(frame_tex)


func _build_dialogue_screen() -> void:
	screen_dialogue = Control.new()
	screen_dialogue.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen_dialogue)

	dlg_bg = TextureRect.new()
	dlg_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_dialogue.add_child(dlg_bg)

	# Subtle bottom gothic vignette so UI pops cleanly
	var vig := ColorRect.new()
	vig.color = Color(0.05, 0.06, 0.09, 0.52)
	vig.position = Vector2(0, 520)
	vig.size = Vector2(1920, 560)
	screen_dialogue.add_child(vig)

	# Top HUD bar
	var hud_bg := ColorRect.new()
	hud_bg.color = Color(0.07, 0.08, 0.12, 0.86)
	hud_bg.size = Vector2(1920, 62)
	screen_dialogue.add_child(hud_bg)

	dlg_hud_lbl = Label.new()
	dlg_hud_lbl.position = Vector2(36, 14)
	dlg_hud_lbl.size = Vector2(1400, 40)
	dlg_hud_lbl.add_theme_font_override("font", font_alagard)
	dlg_hud_lbl.add_theme_font_size_override("font_size", 28)
	dlg_hud_lbl.add_theme_color_override("font_color", Color(0.91, 0.76, 0.45))
	screen_dialogue.add_child(dlg_hud_lbl)

	var btn_menu := _make_pixel_button("TITLE", "res://assets/ui/buttons/btn_dark_sm_pill_150x52.png", "res://assets/ui/buttons/btn_light_gold_sm_pill_150x52.png", Vector2(140, 44), 22)
	btn_menu.position = Vector2(1748, 9)
	btn_menu.pressed.connect(func() -> void:
		VoiceClient.stop()
		show_screen("title")
		AudioManager.play_music("01_starting_screen", 1.2)
	)
	screen_dialogue.add_child(btn_menu)

	# Center 5-Layer Living Portrait (GPU GLSL Shader!)
	dlg_portrait = TextureRect.new()
	dlg_portrait.position = Vector2(680, 110)
	dlg_portrait.size = Vector2(560, 364)
	dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_portrait_mat = ShaderMaterial.new()
	dlg_portrait_mat.shader = living_shader
	dlg_portrait.material = dlg_portrait_mat
	screen_dialogue.add_child(dlg_portrait)

	# Roll result banner
	dlg_roll_lbl = Label.new()
	dlg_roll_lbl.position = Vector2(460, 480)
	dlg_roll_lbl.size = Vector2(1000, 38)
	dlg_roll_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_roll_lbl.add_theme_font_override("font", font_alagard)
	dlg_roll_lbl.add_theme_font_size_override("font_size", 26)
	dlg_roll_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	screen_dialogue.add_child(dlg_roll_lbl)

	# Parchment Dialogue Box
	var box_holder := Control.new()
	box_holder.position = Vector2(360, 520)
	box_holder.size = Vector2(1200, 290)
	screen_dialogue.add_child(box_holder)

	var box_tex := TextureRect.new()
	box_tex.texture = _load_tex("res://assets/ui/dialogue_box_parchment.png")
	box_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	box_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box_holder.add_child(box_tex)

	dlg_speaker_lbl = Label.new()
	dlg_speaker_lbl.position = Vector2(46, 16)
	dlg_speaker_lbl.size = Vector2(380, 42)
	dlg_speaker_lbl.add_theme_font_override("font", font_alagard)
	dlg_speaker_lbl.add_theme_font_size_override("font_size", 30)
	dlg_speaker_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.06))
	box_holder.add_child(dlg_speaker_lbl)

	dlg_text_rtl = RichTextLabel.new()
	dlg_text_rtl.bbcode_enabled = true
	dlg_text_rtl.position = Vector2(56, 86)
	dlg_text_rtl.size = Vector2(1088, 168)
	dlg_text_rtl.add_theme_font_override("normal_font", font_alagard)
	dlg_text_rtl.add_theme_font_override("bold_font", font_alagard)
	dlg_text_rtl.add_theme_font_size_override("normal_font_size", 30)
	dlg_text_rtl.add_theme_font_size_override("bold_font_size", 30)
	dlg_text_rtl.add_theme_color_override("default_color", Color(0.13, 0.09, 0.07))
	box_holder.add_child(dlg_text_rtl)

	dlg_continue_icon = TextureRect.new()
	dlg_continue_icon.texture = _load_tex("res://assets/ui/icon_continue_diamond.png")
	dlg_continue_icon.position = Vector2(1134, 224)
	dlg_continue_icon.size = Vector2(34, 34)
	dlg_continue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box_holder.add_child(dlg_continue_icon)

	# 2x2 Choice Grid
	dlg_choices_grid = GridContainer.new()
	dlg_choices_grid.columns = 2
	dlg_choices_grid.position = Vector2(360, 826)
	dlg_choices_grid.add_theme_constant_override("h_separation", 24)
	dlg_choices_grid.add_theme_constant_override("v_separation", 16)
	screen_dialogue.add_child(dlg_choices_grid)


func show_screen(name: String) -> void:
	current_screen = name
	screen_title.visible = (name == "title")
	screen_loading.visible = (name == "loading")
	screen_dialogue.visible = (name == "dialogue")


func _start_with_loading(mode: String) -> void:
	var pick: Dictionary = LOADING_SCREENS[randi() % LOADING_SCREENS.size()]
	loading_bg.texture = _load_tex(pick["file"])
	loading_tip_lbl.text = pick["tip"]
	loading_fill_clip.size.x = 0
	show_screen("loading")

	var tw := create_tween()
	tw.tween_property(loading_fill_clip, "size:x", 368.0, 0.85)
	tw.tween_callback(func() -> void:
		GameClient.create_save("Kaelia", "Cinder", "oathspeaker", mode, {})
	)


func _on_state_updated(state: Dictionary) -> void:
	var node: Dictionary = state.get("current_node", {})
	if node.is_empty():
		return
	show_screen("dialogue")

	var player: Dictionary = state.get("player", {})
	dlg_hud_lbl.text = "%s (Lv.%d %s)  |  HP %d/%d  |  Resolve %d/%d  |  Gold %d  |  Day %d" % [
		str(player.get("name", "Kaelia")),
		int(player.get("level", 1)),
		str(player.get("class_id", "oathspeaker")).capitalize(),
		int(player.get("hp", 24)), int(player.get("hp_max", 24)),
		int(player.get("resolve", 30)), int(player.get("resolve_max", 30)),
		int(player.get("gold", 0)),
		int(state.get("day", 1)),
	]

	# Background & Music
	var bg_rel: String = str(node.get("background", "backgrounds/1080p/02_hearth_tavern.png"))
	dlg_bg.texture = _load_tex("res://assets/" + bg_rel)
	AudioManager.play_music(str(node.get("music_state", "03_tavern_camp")), 1.2)

	# Living Portrait + Particle Theme
	var spk_id: String = str(node.get("speaker_id", "feathered_armor"))
	var expr: String = str(node.get("expression", "calm"))
	dlg_portrait.texture = _load_tex("res://assets/portraits/%s/framed/%s.png" % [spk_id, expr])
	var char_meta: Dictionary = GameClient.catalog.get("characters", {}).get(spk_id, {})
	var p_theme: String = str(char_meta.get("particle", "amber"))
	dlg_portrait_mat.set_shader_parameter("particle_color", PARTICLE_THEMES.get(p_theme, PARTICLE_THEMES["amber"]))

	# Last d20 Roll Feedback
	var last_roll = state.get("last_roll")
	if typeof(last_roll) == TYPE_DICTIONARY and not last_roll.is_empty():
		var tag := "NAT 20! BREAKTHROUGH" if last_roll.get("nat20", false) else ("NAT 1! COMPLICATION" if last_roll.get("nat1", false) else ("SUCCESS" if last_roll.get("success", false) else "COMPLICATION"))
		dlg_roll_lbl.text = "[%s] Rolled %d (Total %d vs DC %d) - %s" % [
			str(last_roll.get("skill", "")).to_upper(),
			int(last_roll.get("chosen_roll", 10)),
			int(last_roll.get("total", 10)),
			int(last_roll.get("dc", 12)),
			tag,
		]
		AudioManager.play_sfx("nat20" if last_roll.get("success", false) else "nat1", 0.04)
	else:
		dlg_roll_lbl.text = ""

	# Speaker + Rune Decode Reveal + Live Unique Character Voice!
	dlg_speaker_lbl.text = str(node.get("speaker_name", "Morgana"))
	_full_text = str(node.get("text", ""))
	_keywords = node.get("keywords", [])
	_reveal_progress = 0.0
	_reveal_done = false
	dlg_continue_icon.visible = false
	VoiceClient.speak(spk_id, _full_text, expr)

	# Rebuild Choices
	for child in dlg_choices_grid.get_children():
		child.queue_free()

	var save_id: String = str(state.get("save_id", ""))
	var choices: Array = node.get("choices", [])
	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var label := "[%d] %s" % [i + 1, str(ch.get("text", ""))]
		if ch.get("skill") != null and ch.get("dc") != null:
			label += "  [%s DC %d]" % [str(ch["skill"]).to_upper(), int(ch["dc"])]
		var btn := _make_pixel_button(
			label,
			"res://assets/ui/buttons/btn_dark_xl_wide_600x72.png",
			"res://assets/ui/buttons/btn_light_gold_xl_wide_600x72.png",
			Vector2(588, 72),
			20
		)
		var cid := str(ch.get("id", ""))
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("dice" if ch.get("skill") != null else "click", 0.05)
			GameClient.make_choice(save_id, cid)
		)
		dlg_choices_grid.add_child(btn)


func _on_request_failed(msg: String) -> void:
	dlg_roll_lbl.text = "Sidecar offline: " + msg + " (start backend via ./play.sh)"
	show_screen("dialogue")
