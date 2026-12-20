extends Control

## POSKI — Native Godot 4.8 Dark Gothic Pixel-Art 3-Layer Infinite D&D Dialogue RPG.
## Iteration 3: Character Creator, Save Slots CRUD, 3-Phase d20 Roll + Screen Shake,
## Boss Resolve Duel Bar, Companion Interjections, Lore Keyword Popovers, Pre-click % Odds,
## Voice-Synced Living Portrait + 5-Bar Equalizer, Atmospheric Embers, Free-Text AI DM Bar.

const ALAGARD_PATH := "res://assets/fonts/alagard/alagard.ttf"
const LIVING_SHADER_PATH := "res://shaders/living_portrait.gdshader"
const ATMO_SHADER_PATH := "res://shaders/atmosphere_overlay.gdshader"

const CharacterCreatorOverlay := preload("res://scripts/CharacterCreatorOverlay.gd")
const SaveSlotsOverlay := preload("res://scripts/SaveSlotsOverlay.gd")
const DiceRollOverlay := preload("res://scripts/DiceRollOverlay.gd")
const RuneShimmerEffect := preload("res://scripts/RuneShimmerEffect.gd")
const WorldMapOverlay := preload("res://scripts/WorldMapOverlay.gd")
const RpgModalsOverlay := preload("res://scripts/RpgModalsOverlay.gd")
const SettingsOverlay := preload("res://scripts/SettingsOverlay.gd")
const CutscenePlayerOverlay := preload("res://scripts/CutscenePlayerOverlay.gd")
const WIPE_SHADER_PATH := "res://shaders/gothic_wipe.gdshader"

const PARTICLE_THEMES := {
	"amber":   Color(1.0, 0.75, 0.30),
	"emerald": Color(0.35, 1.0, 0.57),
	"ash":     Color(0.73, 0.80, 0.88),
	"crimson": Color(0.92, 0.27, 0.33),
	"cyan":    Color(0.37, 0.88, 1.0),
}

const LOADING_SCREENS := [
	{"file": "res://assets/poski_loading_screen.png",   "tip": "Tavern folk swear Dr. Voss's spire screams at midnight - yet no body has left her street in a year."},
	{"file": "res://assets/poski_loading_screen_2.png", "tip": "Jinn still wears a torn scrap of his old green scarecrow tunic."},
	{"file": "res://assets/poski_loading_screen_3.png", "tip": "Empress Python and Dr. Fletch were once Master Tori's top rival students."},
	{"file": "res://assets/poski_loading_screen_4.png",       "tip": "Recruited allies grant Advantage during Empress Camille's final showdown."},
	{"file": "res://assets/key_art/prologue_hearth_council.png", "tip": "Every night in Ashenspire brings a new twist across the five districts."},
	{"file": "res://assets/key_art/eclipse_awakening.png",       "tip": "Beneath the black mirror of the Lake of Sorrows, forgotten oaths wait to wake."},
	{"file": "res://assets/poski_loading_screen_5.png",          "tip": "In the Sunken Vault beneath the Lake, Vorgath hoards every memory the Hollowing ever stole."},
	{"file": "res://assets/poski_loading_screen_6.png",          "tip": "Neither radiance nor shadow can hold the Ashen Eclipse alone - only an unbroken ember anchors both."},
]

const LORE_GLOSSARY := {
	"LAKE OF SORROWS": "A cursed black-mirror lake beneath Ashenspire whose mist hollows the memory of anyone who drinks or breathes too deeply.",
	"HOLLOWING": "An alchemical affliction that drains oaths and memories, leaving victims as obedient husks of the Crimson Court.",
	"CRIMSON COURT": "Empress Camille's aristocratic coven of blood-wardens ruling the Obsidian Palace.",
	"ARCANE ACADEMY": "Master Tori's tower of sigil-scholars, fractured since Empress Python and Dr. Fletch's rivalry turned lethal.",
	"EMPRESS CAMILLE": "Sovereign of the Crimson Court who seeks to crown the Lake of Sorrows under a permanent Blood Eclipse.",
	"DR. VOSS": "Brilliant and ruthless plague-alchemist whose lightning coils can either cure or weaponize the Hollowing.",
	"DOCTOR VOSS": "Brilliant and ruthless plague-alchemist whose lightning coils can either cure or weaponize the Hollowing.",
	"JINN": "The Oathbreaker - once a guardian of the Cornfield, bound by a broken vow to Fiddlestik.",
}

const SKILL_TO_ABILITY := {
	"persuasion": "CHA", "deception": "CHA", "intimidation": "STR",
	"arcana": "INT", "investigation": "INT",
	"insight": "WIS", "perception": "WIS", "survival": "WIS",
	"stealth": "DEX", "sleight_of_hand": "DEX",
	"athletics": "STR",
}

const RUNE_GLYPHS := "*+#~^%?!"

var font_alagard: FontFile
var living_shader: Shader
var atmo_shader: Shader
var _tex_cache: Dictionary = {}

# Screens & Overlays
var screen_title: Control
var screen_loading: Control
var screen_dialogue: Control
var screen_creator: CharacterCreatorOverlay
var screen_saves: SaveSlotsOverlay
var dice_overlay: DiceRollOverlay
var map_overlay: WorldMapOverlay
var rpg_modals: RpgModalsOverlay
var settings_overlay: SettingsOverlay
var cutscene_overlay: CutscenePlayerOverlay
var _pending_chronicle_args: Array = []
var wipe_rect: ColorRect
var wipe_mat: ShaderMaterial
var _toast_box: VBoxContainer
var _prev_affinity: Dictionary = {}
var _prev_factions: Dictionary = {}
var _prev_gold: int = -1
var _seen_act_cutscenes: Dictionary = {}
var _pending_act_state: Dictionary = {}

# Loading UI
var loading_bg: TextureRect
var loading_fill_clip: Control
var loading_tip_lbl: Label

# Dialogue UI
var dlg_bg: TextureRect
var dlg_atmo: ColorRect
var dlg_atmo_mat: ShaderMaterial
var dlg_portrait: TextureRect
var dlg_portrait_mat: ShaderMaterial
var dlg_box_holder: Control
var dlg_speaker_lbl: Label
var dlg_voice_bars: Array[ColorRect] = []
var dlg_text_rtl: RichTextLabel
var dlg_choices_grid: GridContainer
var dlg_continue_icon: TextureRect
var dlg_hud_lbl: Label
var dlg_hud_name_lbl: Label
var dlg_hud_lv_lbl: Label
var dlg_hud_hp_lbl: Label
var dlg_hud_res_lbl: Label
var dlg_hud_gold_lbl: Label
var dlg_hud_day_lbl: Label
var dlg_hud_day_ico: TextureRect
var dlg_roll_lbl: Label
var dlg_boss_bar: Control
var dlg_boss_name_lbl: Label
var dlg_boss_fill_clip: Control
var dlg_interject_card: Panel
var dlg_interject_portrait: TextureRect
var dlg_interject_lbl: Label
var dlg_lore_popup: Panel
var dlg_lore_title: Label
var dlg_lore_body: Label
var dlg_custom_input: LineEdit

# Rune Decode & Choreography State
var _full_text: String = ""
var _keywords: Array = []
var _pending_char_id: String = ""
var _pending_char_name: String = ""
var _pending_char_expr: String = "calm"
var _pending_char_text: String = ""
var _in_narration_beat: bool = false
var _reveal_progress: float = 0.0
var _reveal_pause: float = 0.0
var _last_shown: int = 0
var _reveal_done: bool = true
var _reveal_speed: float = 40.0
var _last_speaker_id: String = ""
var _last_expression: String = ""
var _portrait_tween: Tween
var _interject_tween: Tween

var current_screen: String = "title"


func _ready() -> void:
	font_alagard = _load_font(ALAGARD_PATH)
	living_shader = load(LIVING_SHADER_PATH)
	atmo_shader = load(ATMO_SHADER_PATH)
	_apply_gothic_theme()

	_build_title_screen()
	_build_loading_screen()
	_build_dialogue_screen()

	screen_creator = CharacterCreatorOverlay.new()
	screen_creator.setup(font_alagard, Callable(self, "_load_tex"))
	screen_creator.back_requested.connect(func() -> void: show_screen("title"))
	screen_creator.chronicle_requested.connect(_on_creator_chronicle)
	add_child(screen_creator)

	screen_saves = SaveSlotsOverlay.new()
	screen_saves.setup(font_alagard, Callable(self, "_load_tex"))
	screen_saves.back_requested.connect(func() -> void: show_screen("title"))
	screen_saves.new_chronicle_requested.connect(func() -> void: show_screen("creator"))
	screen_saves.load_requested.connect(func(sid: String) -> void:
		_show_loading_then(func() -> void: GameClient.load_save(sid))
	)
	screen_saves.delete_requested.connect(func(sid: String) -> void: GameClient.delete_save(sid))
	add_child(screen_saves)

	dice_overlay = DiceRollOverlay.new()
	dice_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	dice_overlay.shake_requested.connect(_shake_dialogue)
	add_child(dice_overlay)

	map_overlay = WorldMapOverlay.new()
	map_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	map_overlay.travel_requested.connect(func(did: String, mode_override: String) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			_show_loading_then(func() -> void: GameClient.travel(sid, did, mode_override))
	)
	add_child(map_overlay)

	rpg_modals = RpgModalsOverlay.new()
	rpg_modals.setup(font_alagard, Callable(self, "_load_tex"))
	rpg_modals.use_item_requested.connect(func(iid: String) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.use_item(sid, iid)
	)
	add_child(rpg_modals)

	settings_overlay = SettingsOverlay.new()
	settings_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	settings_overlay.living_portraits_toggled.connect(func(on: bool) -> void:
		dlg_portrait_mat.set_shader_parameter("enabled", on)
	)
	add_child(settings_overlay)

	cutscene_overlay = CutscenePlayerOverlay.new()
	cutscene_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	cutscene_overlay.cutscene_finished.connect(_on_prologue_cutscene_done)
	add_child(cutscene_overlay)

	# Staggered Floating Affinity / Faction / Gold Toasts
	_toast_box = VBoxContainer.new()
	_toast_box.position = Vector2(1500, 84)
	_toast_box.size = Vector2(390, 320)
	_toast_box.add_theme_constant_override("separation", 10)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)

	# Bayer-Dithered Ink-Bleed Scene Transition Wipe
	wipe_rect = ColorRect.new()
	wipe_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wipe_mat = ShaderMaterial.new()
	wipe_mat.shader = load(WIPE_SHADER_PATH)
	wipe_mat.set_shader_parameter("progress", 0.0)
	wipe_rect.material = wipe_mat
	add_child(wipe_rect)

	GameClient.state_updated.connect(_on_state_updated)
	GameClient.saves_loaded.connect(func(saves: Array) -> void: screen_saves.populate_saves(saves))
	GameClient.request_failed.connect(_on_request_failed)
	VoiceClient.voice_finished.connect(_on_voice_finished)
	GameClient.fetch_catalog()

	show_screen("title")
	AudioManager.play_music("01_starting_screen", 1.2)


func _process(delta: float) -> void:
	if current_screen != "dialogue":
		return

	# Live Voice-Synced Living Portrait + 5-Bar Equalizer
	var vamp: float = VoiceClient.voice_amplitude
	dlg_portrait_mat.set_shader_parameter("voice_amp", vamp)
	var t_ms: float = float(Time.get_ticks_msec()) * 0.001
	for i in range(dlg_voice_bars.size()):
		var bar: ColorRect = dlg_voice_bars[i]
		if vamp > 0.02:
			var h: float = roundf(clampf(4.0 + 18.0 * vamp * (0.65 + 0.35 * sin(t_ms * 14.0 + float(i) * 1.3)), 4.0, 22.0))
			bar.size.y = h
			bar.position.y = 33.0 - h * 0.5
			bar.modulate.a = 0.95
		else:
			bar.size.y = 3.0
			bar.position.y = 31.5
			bar.modulate.a = 0.22

	# Subtle Background Mouse Parallax + Ken Burns Drift
	var mp: Vector2 = get_viewport().get_mouse_position()
	var nx: float = clampf((mp.x / 1920.0) - 0.5, -0.5, 0.5)
	var ny: float = clampf((mp.y / 1080.0) - 0.5, -0.5, 0.5)
	var drift := Vector2(sin(t_ms * 0.35) * 6.0, cos(t_ms * 0.27) * 4.0)
	var target_pos := Vector2(-nx * 18.0, -ny * 10.0) + drift
	dlg_bg.position = dlg_bg.position.lerp(target_pos, clampf(delta * 3.5, 0.0, 1.0))

	# Pixel-Quantized Continue Diamond Bob
	if dlg_continue_icon.visible:
		dlg_continue_icon.position.y = 224.0 + roundf(sin(t_ms * 5.0) * 4.0)

	# Punctuation-Aware Rune Decode Reveal
	if not _reveal_done:
		if _reveal_pause > 0.0:
			_reveal_pause -= delta
			return
		_reveal_progress += delta * _reveal_speed
		var shown: int = int(floor(_reveal_progress))
		if shown >= _full_text.length():
			_reveal_done = true
			dlg_text_rtl.text = _format_highlighted_text(_full_text, _keywords)
			dlg_continue_icon.visible = true
		else:
			if shown > _last_shown and shown <= _full_text.length():
				var ch: String = _full_text.substr(shown - 1, 1)
				if ch == "." or ch == "!" or ch == "?":
					_reveal_pause = 0.14
				elif ch == "," or ch == ":" or ch == ";":
					_reveal_pause = 0.065
				_last_shown = shown
			dlg_text_rtl.text = format_rune_decode(_full_text, shown)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev_global := event as InputEventKey
		if kev_global.keycode == KEY_ESCAPE and current_screen == "title":
			settings_overlay.visible = not settings_overlay.visible
			return
	if current_screen != "dialogue":
		return
	if dlg_custom_input != null and dlg_custom_input.has_focus():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE:
			if dlg_lore_popup.visible:
				dlg_lore_popup.visible = false
			elif map_overlay.visible:
				map_overlay.visible = false
			elif rpg_modals.visible:
				rpg_modals.visible = false
			else:
				settings_overlay.visible = not settings_overlay.visible
			return
		if settings_overlay.visible:
			return
		if kev.keycode == KEY_M:
			if map_overlay.visible:
				map_overlay.visible = false
			else:
				rpg_modals.visible = false
				map_overlay.open_with_state(GameClient.current_state)
			return
		if kev.keycode == KEY_I:
			map_overlay.visible = false
			rpg_modals.open_tab("inventory", GameClient.current_state, GameClient.catalog)
			return
		if kev.keycode == KEY_P:
			map_overlay.visible = false
			rpg_modals.open_tab("party", GameClient.current_state, GameClient.catalog)
			return
		if kev.keycode == KEY_J:
			map_overlay.visible = false
			rpg_modals.open_tab("quests", GameClient.current_state, GameClient.catalog)
			return
		if kev.keycode == KEY_L:
			map_overlay.visible = false
			rpg_modals.open_tab("log", GameClient.current_state, GameClient.catalog)
			return
		if map_overlay.visible or rpg_modals.visible:
			return
		if kev.keycode == KEY_SPACE:
			if _in_narration_beat:
				_begin_character_speech_beat()
			elif not _reveal_done:
				_reveal_done = true
				dlg_text_rtl.text = _format_highlighted_text(_full_text, _keywords)
				dlg_continue_icon.visible = true
		elif kev.keycode == KEY_R:
			VoiceClient.replay_last()
		elif kev.keycode >= KEY_1 and kev.keycode <= KEY_4:
			var idx: int = int(kev.keycode) - int(KEY_1)
			if idx < dlg_choices_grid.get_child_count():
				var btn := dlg_choices_grid.get_child(idx)
				if btn is BaseButton and not btn.disabled:
					btn.pressed.emit()


static func format_rune_decode(full_text: String, revealed_count: int) -> String:
	var n: int = clampi(revealed_count, 0, full_text.length())
	var out: String = full_text.substr(0, n)
	var edge: int = mini(2, full_text.length() - n)
	for i in range(edge):
		var ch: String = full_text.substr(n + i, 1)
		if ch == " " or ch == "\n":
			out += ch
		else:
			var g_idx: int = (n + i * 3 + int(Time.get_ticks_msec() / 55)) % RUNE_GLYPHS.length()
			out += "[color=#3c7a89]" + RUNE_GLYPHS.substr(g_idx, 1) + "[/color]"
	return out


func _format_highlighted_text(raw: String, keywords: Array) -> String:
	var res: String = raw.to_lower()
	for kw in keywords:
		var s: String = str(kw).to_lower()
		if not s.is_empty() and res.find(s) != -1:
			res = res.replace(s, "[url=%s][rune][b]%s[/b][/rune][/url]" % [s, s])
	return res


static func compute_skill_odds_pct(player: Dictionary, skill_name: String, dc_val: int) -> int:
	var abil_key: String = str(SKILL_TO_ABILITY.get(skill_name.to_lower(), "CHA"))
	var abilities: Dictionary = player.get("abilities", {})
	var score: int = int(abilities.get(abil_key, 12))
	var abil_mod: int = int(floor(float(score - 10) / 2.0))
	var prof: int = 2
	var needed: int = dc_val - (abil_mod + prof)
	var wins: int = clampi(21 - needed, 1, 19) # Nat 20 always succeeds, Nat 1 fails
	return int(roundf(float(wins) / 20.0 * 100.0))


func _load_font(res_path: String) -> FontFile:
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	var f := FontFile.new()
	if FileAccess.file_exists(abs_p):
		f.load_dynamic_font(abs_p)
	return f


func _apply_gothic_theme() -> void:
	var th := Theme.new()
	th.default_font = font_alagard

	# Sharp semi-transparent pixel-art drop shadow on Panels & Buttons (zero blurry halo!)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.067, 0.075, 0.106, 0.95)
	panel_sb.border_color = Color(0.71, 0.55, 0.27, 0.95)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(2)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	panel_sb.shadow_size = 0
	panel_sb.shadow_offset = Vector2(7, 7)
	th.set_stylebox("panel", "Panel", panel_sb)

	# Class Cards / Choice Buttons with crisp hard-edged 6px drop shadow
	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.08, 0.09, 0.13, 0.96)
	btn_norm.border_color = Color(0.58, 0.44, 0.22, 0.92)
	btn_norm.set_border_width_all(2)
	btn_norm.set_corner_radius_all(2)
	btn_norm.set_content_margin_all(12)
	btn_norm.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	btn_norm.shadow_size = 0
	btn_norm.shadow_offset = Vector2(6, 6)

	var btn_hov := btn_norm.duplicate() as StyleBoxFlat
	btn_hov.bg_color = Color(0.14, 0.12, 0.15, 0.98)
	btn_hov.border_color = Color(0.95, 0.78, 0.42, 1.0)

	var btn_prs := btn_norm.duplicate() as StyleBoxFlat
	btn_prs.bg_color = Color(0.18, 0.14, 0.10, 1.0)
	btn_prs.border_color = Color(1.0, 0.85, 0.46, 1.0)

	th.set_stylebox("normal", "Button", btn_norm)
	th.set_stylebox("hover", "Button", btn_hov)
	th.set_stylebox("pressed", "Button", btn_prs)
	th.set_stylebox("focus", "Button", btn_hov)

	# Dark Obsidian LineEdit Inputs
	var le_sb := StyleBoxFlat.new()
	le_sb.bg_color = Color(0.05, 0.055, 0.08, 0.96)
	le_sb.border_color = Color(0.62, 0.48, 0.25, 0.92)
	le_sb.set_border_width_all(2)
	le_sb.set_corner_radius_all(2)
	le_sb.content_margin_left = 12
	le_sb.content_margin_right = 12

	var le_focus := le_sb.duplicate() as StyleBoxFlat
	le_focus.border_color = Color(0.96, 0.80, 0.44, 1.0)

	th.set_stylebox("normal", "LineEdit", le_sb)
	th.set_stylebox("focus", "LineEdit", le_focus)
	th.set_color("font_color", "LineEdit", Color(0.95, 0.90, 0.78))
	th.set_color("font_placeholder_color", "LineEdit", Color(0.56, 0.53, 0.48))

	theme = th


func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var abs_p: String = ProjectSettings.globalize_path(res_path)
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
	btn.pivot_offset = min_size * 0.5
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_normal = _load_tex(normal_tex_path)
	btn.texture_hover = _load_tex(hover_tex_path)
	btn.texture_pressed = _load_tex(hover_tex_path)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var lbl := Label.new()
	lbl.text = label_text.to_lower()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 22
	lbl.offset_right = -22
	lbl.offset_top = 4
	lbl.offset_bottom = -4
	lbl.add_theme_font_override("font", font_alagard)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)

	btn.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("hover", 0.06)
		lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.05))
		var tw := btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "modulate", Color(1.08, 1.04, 0.96), 0.09)
	)
	btn.mouse_exited.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
		var tw := btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "modulate", Color.WHITE, 0.11)
	)
	btn.button_down.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.97, 0.95), 0.045)
	)
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
	)
	return btn


func _build_title_screen() -> void:
	screen_title = Control.new()
	screen_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen_title)

	var bg := TextureRect.new()
	bg.texture = _load_tex("res://assets/poski_starting_screen.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_title.add_child(bg)

	var title_atmo := ColorRect.new()
	title_atmo.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_atmo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tam := ShaderMaterial.new()
	tam.shader = atmo_shader
	tam.set_shader_parameter("vignette_strength", 0.42)
	title_atmo.material = tam
	screen_title.add_child(title_atmo)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(750, 520)
	vbox.size = Vector2(420, 460)
	vbox.add_theme_constant_override("separation", 16)
	screen_title.add_child(vbox)

	var btn_new := _make_pixel_button("new chronicle", "res://assets/ui/buttons/btn_dark_lg_choice_420x68.png", "res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png", Vector2(420, 68), 32)
	btn_new.pressed.connect(func() -> void: show_screen("creator"))
	vbox.add_child(btn_new)

	var btn_cont := _make_pixel_button("continue chronicle", "res://assets/ui/buttons/btn_dark_lg_choice_420x68.png", "res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png", Vector2(420, 68), 30)
	btn_cont.pressed.connect(func() -> void:
		show_screen("saves")
		GameClient.fetch_saves()
	)
	vbox.add_child(btn_cont)

	var btn_inf := _make_pixel_button("infinite sandbox", "res://assets/ui/buttons/btn_dark_lg_choice_420x68.png", "res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png", Vector2(420, 68), 30)
	btn_inf.pressed.connect(func() -> void: _start_with_loading("Kaelia", "Cinder", "oathspeaker", "infinite", {}))
	vbox.add_child(btn_inf)

	var btn_settings := _make_pixel_button("settings", "res://assets/ui/buttons/btn_dark_lg_choice_420x68.png", "res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png", Vector2(420, 68), 30)
	btn_settings.pressed.connect(func() -> void: settings_overlay.visible = true)
	vbox.add_child(btn_settings)

	var btn_quit := _make_pixel_button("quit", "res://assets/ui/buttons/btn_dark_lg_choice_420x68.png", "res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png", Vector2(420, 68), 30)
	btn_quit.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(btn_quit)


func _build_loading_screen() -> void:
	screen_loading = Control.new()
	screen_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen_loading)

	loading_bg = TextureRect.new()
	loading_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_loading.add_child(loading_bg)

	var scrim := ColorRect.new()
	scrim.color = Color(0.05, 0.05, 0.08, 0.72)
	scrim.position = Vector2(0, 860)
	scrim.size = Vector2(1920, 220)
	screen_loading.add_child(scrim)

	loading_tip_lbl = Label.new()
	loading_tip_lbl.position = Vector2(160, 882)
	loading_tip_lbl.size = Vector2(1600, 50)
	loading_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_tip_lbl.add_theme_font_override("font", font_alagard)
	loading_tip_lbl.add_theme_font_size_override("font_size", 30)
	loading_tip_lbl.add_theme_color_override("font_color", Color(0.95, 0.89, 0.75))
	screen_loading.add_child(loading_tip_lbl)

	var bar_holder := Control.new()
	bar_holder.position = Vector2(740, 944)
	bar_holder.size = Vector2(440, 108)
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
	dlg_bg.pivot_offset = Vector2(960, 540)
	dlg_bg.scale = Vector2(1.035, 1.035)
	dlg_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_dialogue.add_child(dlg_bg)

	# Atmospheric Pixel Embers + Breathing Gothic Vignette Shader
	dlg_atmo = ColorRect.new()
	dlg_atmo.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_atmo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_atmo_mat = ShaderMaterial.new()
	dlg_atmo_mat.shader = atmo_shader
	dlg_atmo.material = dlg_atmo_mat
	screen_dialogue.add_child(dlg_atmo)

	# Top HUD bar (Icon-Driven Dark Gothic Status Bar)
	var hud_bg := ColorRect.new()
	hud_bg.color = Color(0.06, 0.07, 0.10, 0.92)
	hud_bg.size = Vector2(1920, 66)
	screen_dialogue.add_child(hud_bg)

	var hud_line := ColorRect.new()
	hud_line.color = Color(0.71, 0.55, 0.27, 0.85)
	hud_line.position = Vector2(0, 64)
	hud_line.size = Vector2(1920, 2)
	screen_dialogue.add_child(hud_line)

	var hud_left := HBoxContainer.new()
	hud_left.position = Vector2(24, 11)
	hud_left.size = Vector2(960, 44)
	hud_left.add_theme_constant_override("separation", 18)
	screen_dialogue.add_child(hud_left)

	dlg_hud_name_lbl = _make_hud_text("Kaelia", Color(0.96, 0.84, 0.52), 28)
	hud_left.add_child(dlg_hud_name_lbl)
	dlg_hud_lbl = dlg_hud_name_lbl # backwards-compatible alias

	dlg_hud_lv_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/map_factions/hud_xp_star.png", "1", Color(0.65, 0.86, 1.0), "Level")
	dlg_hud_hp_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/classes_stats/stat_con.png", "24/24", Color(0.98, 0.48, 0.48), "Hit Points")
	dlg_hud_res_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/classes_stats/stat_wis.png", "30/30", Color(0.78, 0.64, 1.0), "Resolve")
	dlg_hud_gold_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/map_factions/hud_gold_coin.png", "40", Color(1.0, 0.86, 0.40), "Gold")

	var day_chip := HBoxContainer.new()
	day_chip.add_theme_constant_override("separation", 6)
	day_chip.tooltip_text = "current day"
	hud_left.add_child(day_chip)
	dlg_hud_day_ico = TextureRect.new()
	dlg_hud_day_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_hud_day_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_hud_day_ico.texture = _load_tex("res://assets/ui/rpg_systems/map_factions/hud_day_sun.png")
	dlg_hud_day_ico.custom_minimum_size = Vector2(38, 38)
	day_chip.add_child(dlg_hud_day_ico)
	dlg_hud_day_lbl = _make_hud_text("1", Color(0.95, 0.88, 0.72), 24)
	day_chip.add_child(dlg_hud_day_lbl)

	# Right-Side Icon-First HUD Buttons
	var hud_right := HBoxContainer.new()
	hud_right.position = Vector2(1150, 9)
	hud_right.size = Vector2(746, 48)
	hud_right.alignment = BoxContainer.ALIGNMENT_END
	hud_right.add_theme_constant_override("separation", 10)
	screen_dialogue.add_child(hud_right)

	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_world_map.png", "world map", func() -> void: map_overlay.open_with_state(GameClient.current_state)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/controls/icons/icon_inventory.png", "inventory", func() -> void: rpg_modals.open_tab("inventory", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_party_camp.png", "party & factions", func() -> void: rpg_modals.open_tab("party", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_quest_new.png", "quests", func() -> void: rpg_modals.open_tab("quests", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_dialogue_log.png", "chronicle log", func() -> void: rpg_modals.open_tab("log", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/skills/skill_persuasion.png", "replay voice", func() -> void: VoiceClient.replay_last()))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/rpg_systems/inventory_items/item_clockwork_gear.png", "settings", func() -> void: settings_overlay.visible = not settings_overlay.visible))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/rpg_systems/map_factions/pin_tavern_safe.png", "return to title", func() -> void:
		VoiceClient.stop()
		show_screen("title")
		AudioManager.play_music("01_starting_screen", 1.2)
	))

	# Clean Obsidian & Gold Boss Resolve Bar (sits cleanly above portrait with breathing room)
	dlg_boss_bar = Panel.new()
	dlg_boss_bar.position = Vector2(680, 74)
	dlg_boss_bar.size = Vector2(560, 42)
	dlg_boss_bar.visible = false
	screen_dialogue.add_child(dlg_boss_bar)

	dlg_boss_fill_clip = Control.new()
	dlg_boss_fill_clip.clip_contents = true
	dlg_boss_fill_clip.position = Vector2(4, 4)
	dlg_boss_fill_clip.size = Vector2(552, 34)
	dlg_boss_bar.add_child(dlg_boss_fill_clip)

	var bfill := ColorRect.new()
	bfill.color = Color(0.62, 0.12, 0.16, 0.92)
	bfill.size = Vector2(552, 34)
	dlg_boss_fill_clip.add_child(bfill)

	dlg_boss_name_lbl = Label.new()
	dlg_boss_name_lbl.position = Vector2(0, 4)
	dlg_boss_name_lbl.size = Vector2(560, 34)
	dlg_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_boss_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_boss_name_lbl.add_theme_font_override("font", font_alagard)
	dlg_boss_name_lbl.add_theme_font_size_override("font_size", 24)
	dlg_boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.85))
	dlg_boss_bar.add_child(dlg_boss_name_lbl)

	# Sharp Semi-Transparent Drop Shadow behind Living Portrait
	var portrait_shadow := ColorRect.new()
	portrait_shadow.position = Vector2(690, 142)
	portrait_shadow.size = Vector2(560, 352)
	portrait_shadow.color = Color(0.0, 0.0, 0.0, 0.56)
	portrait_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_dialogue.add_child(portrait_shadow)

	# Center 5-Layer Voice-Synced Living Portrait (clear 16px gap below boss bar)
	dlg_portrait = TextureRect.new()
	dlg_portrait.position = Vector2(680, 132)
	dlg_portrait.size = Vector2(560, 352)
	dlg_portrait.pivot_offset = Vector2(280, 178)
	dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_portrait_mat = ShaderMaterial.new()
	dlg_portrait_mat.shader = living_shader
	dlg_portrait.material = dlg_portrait_mat
	screen_dialogue.add_child(dlg_portrait)

	# Companion Interjection Side Card (Disco Elysium style)
	dlg_interject_card = Panel.new()
	dlg_interject_card.position = Vector2(36, 212)
	dlg_interject_card.size = Vector2(400, 176)
	dlg_interject_card.visible = false
	screen_dialogue.add_child(dlg_interject_card)

	dlg_interject_portrait = TextureRect.new()
	dlg_interject_portrait.position = Vector2(14, 32)
	dlg_interject_portrait.size = Vector2(108, 108)
	dlg_interject_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_interject_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_interject_card.add_child(dlg_interject_portrait)

	dlg_interject_lbl = Label.new()
	dlg_interject_lbl.position = Vector2(134, 16)
	dlg_interject_lbl.size = Vector2(252, 144)
	dlg_interject_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_interject_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_interject_lbl.clip_text = true
	dlg_interject_lbl.add_theme_font_override("font", font_alagard)
	dlg_interject_lbl.add_theme_font_size_override("font_size", 20)
	dlg_interject_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.74))
	dlg_interject_card.add_child(dlg_interject_lbl)

	# Roll result summary banner (clear gap above parchment dialogue box at y=520)
	dlg_roll_lbl = Label.new()
	dlg_roll_lbl.position = Vector2(460, 486)
	dlg_roll_lbl.size = Vector2(1000, 30)
	dlg_roll_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_roll_lbl.add_theme_font_override("font", font_alagard)
	dlg_roll_lbl.add_theme_font_size_override("font_size", 24)
	dlg_roll_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	screen_dialogue.add_child(dlg_roll_lbl)

	# Sharp Semi-Transparent Drop Shadow under Parchment Dialogue Box
	var box_shadow := ColorRect.new()
	box_shadow.position = Vector2(370, 532)
	box_shadow.size = Vector2(1200, 276)
	box_shadow.color = Color(0.0, 0.0, 0.0, 0.58)
	box_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_dialogue.add_child(box_shadow)

	# Parchment Dialogue Box
	dlg_box_holder = Control.new()
	dlg_box_holder.position = Vector2(360, 520)
	dlg_box_holder.size = Vector2(1200, 280)
	screen_dialogue.add_child(dlg_box_holder)

	var box_tex := TextureRect.new()
	box_tex.texture = _load_tex("res://assets/ui/dialogue_box_parchment.png")
	box_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	box_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_box_holder.add_child(box_tex)

	dlg_speaker_lbl = Label.new()
	dlg_speaker_lbl.position = Vector2(78, 11)
	dlg_speaker_lbl.size = Vector2(340, 42)
	dlg_speaker_lbl.add_theme_font_override("font", font_alagard)
	dlg_speaker_lbl.add_theme_font_size_override("font_size", 28)
	dlg_speaker_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.06))
	dlg_box_holder.add_child(dlg_speaker_lbl)

	# 5-Bar Pixel Voice Equalizer beside Speaker Name
	for i in range(5):
		var bar := ColorRect.new()
		bar.color = Color(0.62, 0.40, 0.14, 1.0)
		bar.position = Vector2(442 + i * 7, 26)
		bar.size = Vector2(4, 3)
		dlg_box_holder.add_child(bar)
		dlg_voice_bars.append(bar)

	dlg_text_rtl = RichTextLabel.new()
	dlg_text_rtl.bbcode_enabled = true
	dlg_text_rtl.install_effect(RuneShimmerEffect.new())
	dlg_text_rtl.meta_clicked.connect(_on_lore_keyword_clicked)
	dlg_text_rtl.position = Vector2(56, 84)
	dlg_text_rtl.size = Vector2(1088, 162)
	dlg_text_rtl.add_theme_font_override("normal_font", font_alagard)
	dlg_text_rtl.add_theme_font_override("bold_font", font_alagard)
	dlg_text_rtl.add_theme_font_size_override("normal_font_size", 29)
	dlg_text_rtl.add_theme_font_size_override("bold_font_size", 29)
	dlg_text_rtl.add_theme_color_override("default_color", Color(0.13, 0.09, 0.07))
	dlg_box_holder.add_child(dlg_text_rtl)

	dlg_continue_icon = TextureRect.new()
	dlg_continue_icon.texture = _load_tex("res://assets/ui/icon_continue_diamond.png")
	dlg_continue_icon.position = Vector2(1134, 224)
	dlg_continue_icon.size = Vector2(34, 34)
	dlg_continue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_box_holder.add_child(dlg_continue_icon)

	# 2x2 Choice Grid
	dlg_choices_grid = GridContainer.new()
	dlg_choices_grid.columns = 2
	dlg_choices_grid.position = Vector2(360, 814)
	dlg_choices_grid.add_theme_constant_override("h_separation", 24)
	dlg_choices_grid.add_theme_constant_override("v_separation", 14)
	screen_dialogue.add_child(dlg_choices_grid)

	# Free-Text AI Dungeon Master Action Bar (Bottom)
	var custom_row := HBoxContainer.new()
	custom_row.position = Vector2(360, 996)
	custom_row.size = Vector2(1200, 52)
	custom_row.add_theme_constant_override("separation", 14)
	screen_dialogue.add_child(custom_row)

	dlg_custom_input = LineEdit.new()
	dlg_custom_input.placeholder_text = "type any custom action for the ai dungeon master..."
	dlg_custom_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_custom_input.add_theme_font_override("font", font_alagard)
	dlg_custom_input.add_theme_font_size_override("font_size", 23)
	dlg_custom_input.text_submitted.connect(func(_t: String) -> void: _submit_custom_action())
	custom_row.add_child(dlg_custom_input)

	var btn_act := _make_pixel_button("act", "res://assets/ui/buttons/btn_dark_sm_pill_150x52.png", "res://assets/ui/buttons/btn_light_gold_sm_pill_150x52.png", Vector2(140, 52), 24)
	btn_act.pressed.connect(_submit_custom_action)
	custom_row.add_child(btn_act)

	# Clickable Crimson Lore Popover Tooltip
	dlg_lore_popup = Panel.new()
	dlg_lore_popup.position = Vector2(1380, 220)
	dlg_lore_popup.size = Vector2(490, 220)
	dlg_lore_popup.visible = false
	screen_dialogue.add_child(dlg_lore_popup)

	dlg_lore_title = Label.new()
	dlg_lore_title.position = Vector2(20, 14)
	dlg_lore_title.size = Vector2(410, 36)
	dlg_lore_title.add_theme_font_override("font", font_alagard)
	dlg_lore_title.add_theme_font_size_override("font_size", 26)
	dlg_lore_title.add_theme_color_override("font_color", Color(0.96, 0.78, 0.42))
	dlg_lore_popup.add_child(dlg_lore_title)

	dlg_lore_body = Label.new()
	dlg_lore_body.position = Vector2(20, 56)
	dlg_lore_body.size = Vector2(450, 148)
	dlg_lore_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_lore_body.add_theme_font_override("font", font_alagard)
	dlg_lore_body.add_theme_font_size_override("font_size", 22)
	dlg_lore_body.add_theme_color_override("font_color", Color(0.93, 0.89, 0.80))
	dlg_lore_popup.add_child(dlg_lore_body)

	var btn_lore_x := TextureButton.new()
	btn_lore_x.texture_normal = _load_tex("res://assets/ui/controls/icons/btn_close_x_normal.png")
	btn_lore_x.texture_hover = _load_tex("res://assets/ui/controls/icons/btn_close_x_hover.png")
	btn_lore_x.position = Vector2(442, 12)
	btn_lore_x.size = Vector2(36, 36)
	btn_lore_x.ignore_texture_size = true
	btn_lore_x.stretch_mode = TextureButton.STRETCH_SCALE
	btn_lore_x.pressed.connect(func() -> void: dlg_lore_popup.visible = false)
	dlg_lore_popup.add_child(btn_lore_x)


func show_screen(screen_name: String) -> void:
	current_screen = screen_name
	screen_title.visible = (screen_name == "title")
	screen_loading.visible = (screen_name == "loading")
	screen_dialogue.visible = (screen_name == "dialogue")
	if screen_creator != null:
		screen_creator.visible = (screen_name == "creator")
	if screen_saves != null:
		screen_saves.visible = (screen_name == "saves")
	if cutscene_overlay != null:
		if screen_name != "cutscene" and cutscene_overlay.visible:
			cutscene_overlay.visible = false
		elif screen_name == "cutscene":
			cutscene_overlay.visible = true
	if screen_name != "dialogue":
		if map_overlay != null:
			map_overlay.visible = false
		if rpg_modals != null:
			rpg_modals.visible = false
		if dice_overlay != null:
			dice_overlay.visible = false


func _on_creator_chronicle(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary) -> void:
	_pending_chronicle_args = [player_name, dragon_name, class_id, mode, abilities]
	if mode == "campaign":
		show_screen("cutscene")
		cutscene_overlay.play_prologue()
	else:
		_start_with_loading(player_name, dragon_name, class_id, mode, abilities)


func _on_prologue_cutscene_done() -> void:
	if _pending_chronicle_args.size() == 5:
		var args: Array = _pending_chronicle_args
		_pending_chronicle_args = []
		_start_with_loading(
			str(args[0]),
			str(args[1]),
			str(args[2]),
			str(args[3]),
			args[4]
		)
	elif not _pending_act_state.is_empty():
		var st: Dictionary = _pending_act_state
		_pending_act_state = {}
		_on_state_updated(st)


func _start_with_loading(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary) -> void:
	_show_loading_then(func() -> void:
		GameClient.create_save(player_name, dragon_name, class_id, mode, abilities)
	)


func _show_loading_then(on_done: Callable) -> void:
	var pick: Dictionary = LOADING_SCREENS[randi() % LOADING_SCREENS.size()]
	loading_bg.texture = _load_tex(str(pick["file"]))
	loading_tip_lbl.text = str(pick["tip"]).to_lower()
	loading_fill_clip.size.x = 0.0
	show_screen("loading")
	AudioManager.play_music("02_loading_screen", 0.8)

	var tw := create_tween()
	tw.tween_property(loading_fill_clip, "size:x", 368.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(on_done)


func _submit_custom_action() -> void:
	var txt: String = dlg_custom_input.text.strip_edges()
	if txt.is_empty():
		return
	var sid: String = str(GameClient.current_state.get("save_id", ""))
	if sid.is_empty():
		return
	dlg_custom_input.text = ""
	dlg_custom_input.release_focus()
	AudioManager.play_sfx("dice", 0.06)
	GameClient.make_choice(sid, "custom", txt)


func _on_lore_keyword_clicked(meta: Variant) -> void:
	var key: String = str(meta).to_upper()
	AudioManager.play_sfx("page", 0.06)
	dlg_lore_title.text = key.to_lower()
	dlg_lore_body.text = str(LORE_GLOSSARY.get(key, "a whispered name in the chronicles of ashenspire.")).to_lower()
	dlg_lore_popup.visible = true


func _shake_dialogue(intensity: float, duration: float) -> void:
	var steps: int = maxi(4, int(duration / 0.032))
	var tw := create_tween()
	for i in range(steps):
		var decay: float = 1.0 - (float(i) / float(steps))
		var off := Vector2(
			roundf(randf_range(-intensity, intensity) * decay),
			roundf(randf_range(-intensity * 0.65, intensity * 0.65) * decay)
		)
		tw.tween_property(screen_dialogue, "position", off, duration / float(steps))
	tw.tween_property(screen_dialogue, "position", Vector2.ZERO, 0.03)


func _animate_portrait(spk_id: String, expr: String) -> void:
	var base_pos := Vector2(680, 132)
	if _portrait_tween != null and _portrait_tween.is_running():
		_portrait_tween.kill()
	dlg_portrait.scale = Vector2.ONE
	dlg_portrait.rotation = 0.0

	if spk_id != _last_speaker_id:
		dlg_portrait.position = base_pos + Vector2(36, 14)
		dlg_portrait.modulate.a = 0.0
		_portrait_tween = create_tween().set_parallel(true)
		_portrait_tween.tween_property(dlg_portrait, "position", base_pos, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_portrait_tween.tween_property(dlg_portrait, "modulate:a", 1.0, 0.18)
	elif expr != _last_expression:
		_portrait_tween = create_tween()
		if expr == "aggression" or expr == "angry" or expr == "hostile":
			_flash_portrait(Color(0.95, 0.25, 0.22), 0.22)
			for dx in [-10.0, 9.0, -6.0, 4.0, 0.0]:
				_portrait_tween.tween_property(dlg_portrait, "position:x", base_pos.x + dx, 0.038)
		else:
			_portrait_tween.tween_property(dlg_portrait, "scale", Vector2(1.03, 1.03), 0.07)
			_portrait_tween.tween_property(dlg_portrait, "scale", Vector2.ONE, 0.14)
	_last_speaker_id = spk_id
	_last_expression = expr


func _flash_portrait(col: Color, duration: float = 0.22) -> void:
	dlg_portrait_mat.set_shader_parameter("flash_color", col)
	dlg_portrait_mat.set_shader_parameter("hit_flash", 1.0)
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void: dlg_portrait_mat.set_shader_parameter("hit_flash", v),
		1.0, 0.0, duration
	)


static func _as_dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func _as_array(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []


func _on_state_updated(state: Dictionary) -> void:
	var node: Dictionary = _as_dict(state.get("current_node"))
	if node.is_empty():
		return
	var cur_act: int = int(state.get("act", 1))
	if cur_act >= 2 and cur_act <= 4:
		var act_cid: String = "act%d" % cur_act
		if not _seen_act_cutscenes.has(act_cid):
			_seen_act_cutscenes[act_cid] = true
			_pending_act_state = state
			show_screen("cutscene")
			cutscene_overlay.play_cutscene(act_cid)
			return
	show_screen("dialogue")
	dlg_lore_popup.visible = false

	var player: Dictionary = _as_dict(state.get("player"))
	_emit_delta_toasts(state)
	dlg_hud_name_lbl.text = str(player.get("name", "kaelia")).to_lower()
	dlg_hud_lv_lbl.text = str(int(player.get("level", 1)))
	dlg_hud_hp_lbl.text = "%d/%d" % [int(player.get("hp", 24)), int(player.get("hp_max", 24))]
	dlg_hud_res_lbl.text = "%d/%d" % [int(player.get("resolve", 30)), int(player.get("resolve_max", 30))]
	dlg_hud_gold_lbl.text = str(int(player.get("gold", 0)))
	dlg_hud_day_lbl.text = str(int(state.get("day", 1)))
	var is_night: bool = bool(state.get("is_night", false))
	dlg_hud_day_ico.texture = _load_tex("res://assets/ui/rpg_systems/map_factions/%s.png" % ("hud_night_moon" if is_night else "hud_day_sun"))

	# Background, District Reverb Zone & Music
	var bg_rel: String = str(node.get("background", "backgrounds/1080p/02_hearth_tavern.png"))
	dlg_bg.texture = _load_tex("res://assets/" + bg_rel)
	AudioManager.set_reverb_zone(str(state.get("current_district", "hearth_tavern")))
	AudioManager.play_music(str(node.get("music_state", "03_tavern_camp")), 1.2)

	# Boss Dialogue Duel Resolve Bar
	var boss_duel: Dictionary = _as_dict(node.get("boss_duel"))
	if not boss_duel.is_empty():
		var cur_r: float = float(boss_duel.get("resolve", 3))
		var max_r: float = maxf(1.0, float(boss_duel.get("resolve_max", 4)))
		dlg_boss_bar.visible = true
		dlg_boss_name_lbl.text = "%s - resolve %d/%d" % [str(boss_duel.get("boss_name", "boss")).to_lower(), int(cur_r), int(max_r)]
		dlg_boss_fill_clip.size.x = 552.0 * clampf(cur_r / max_r, 0.0, 1.0)
		dlg_atmo_mat.set_shader_parameter("tension", 0.65)
	else:
		dlg_boss_bar.visible = false
		dlg_atmo_mat.set_shader_parameter("tension", 0.0)

	# Living Portrait + Particle Theme + Choreography
	var spk_id: String = str(node.get("speaker_id", "feathered_armor"))
	var expr: String = str(node.get("expression", "calm"))
	var portrait_tex: Texture2D = _load_tex("res://assets/portraits/%s/framed/%s.png" % [spk_id, expr])
	if portrait_tex == null:
		portrait_tex = _load_tex("res://assets/portraits/%s/framed/calm.png" % spk_id)
	dlg_portrait.texture = portrait_tex
	var chars_cat: Dictionary = _as_dict(GameClient.catalog.get("characters"))
	var char_meta: Dictionary = _as_dict(chars_cat.get(spk_id))
	var p_theme: String = str(char_meta.get("particle", "amber"))
	var p_col: Color = PARTICLE_THEMES.get(p_theme, PARTICLE_THEMES["amber"])
	dlg_portrait_mat.set_shader_parameter("particle_color", p_col)
	dlg_atmo_mat.set_shader_parameter("ember_color", p_col)
	_animate_portrait(spk_id, expr)

	# Companion Interjection Side Card
	if _interject_tween != null:
		_interject_tween.kill()
		_interject_tween = null
	var ij: Dictionary = _as_dict(node.get("companion_interjection"))
	if not ij.is_empty():
		var c_id: String = str(ij.get("character_id", "mc_default"))
		var ij_name: String = str(ij.get("name", ij.get("speaker", "ally")))
		var ij_line: String = str(ij.get("line", ij.get("text", "")))
		var ij_tex: Texture2D = _load_tex("res://assets/portraits/%s/framed/calm.png" % c_id)
		if ij_tex == null:
			ij_tex = _load_tex("res://assets/portraits/mc_default/framed/calm.png")
		dlg_interject_portrait.texture = ij_tex
		dlg_interject_lbl.text = ("%s:\n\"%s\"" % [ij_name, ij_line]).to_lower()
		dlg_interject_card.visible = true
		dlg_interject_card.position.x = -400.0
		_interject_tween = create_tween()
		_interject_tween.tween_interval(0.30)
		_interject_tween.tween_property(dlg_interject_card, "position:x", 36.0, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		dlg_interject_card.visible = false

	# 3-Phase d20 Roll Drama Overlay
	var lr: Dictionary = _as_dict(state.get("last_roll"))
	if not lr.is_empty():
		var tag: String = "nat 20! breakthrough" if lr.get("nat20", false) else ("nat 1! complication" if lr.get("nat1", false) else ("success" if lr.get("success", false) else "complication"))
		dlg_roll_lbl.text = "[%s] rolled %d (total %d vs dc %d) - %s" % [
			str(lr.get("skill", "")).to_lower(),
			int(lr.get("chosen_roll", 10)),
			int(lr.get("total", 10)),
			int(lr.get("dc", 12)),
			tag,
		]
		dice_overlay.play_roll(lr)
	else:
		dlg_roll_lbl.text = ""

	# 2-Beat Narrator -> 1st-Person Character Speech!
	var raw_narration: String = str(node.get("narration", "") if node.get("narration") != null else "").strip_edges()
	var raw_speech: String = str(node.get("text", ""))
	_pending_char_id = spk_id
	_pending_char_name = str(node.get("speaker_name", "morgana")).to_lower()
	_pending_char_expr = expr
	_pending_char_text = raw_speech
	_keywords = _as_array(node.get("keywords"))

	if not raw_narration.is_empty():
		_in_narration_beat = true
		dlg_speaker_lbl.text = "narrator"
		var nar_tex: Texture2D = _load_tex("res://assets/portraits/narrator/framed/calm.png")
		if nar_tex != null:
			dlg_portrait.texture = nar_tex
		dlg_portrait.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_full_text = raw_narration.to_lower()
		_reveal_progress = 0.0
		_reveal_pause = 0.0
		_last_shown = 0
		_reveal_done = false
		dlg_continue_icon.visible = false
		if VoiceClient.enabled:
			VoiceClient.speak("narrator", raw_narration, "calm")
		else:
			_begin_character_speech_beat()
	else:
		_begin_character_speech_beat()

	# Rebuild Choices with Staggered Entrance & Pre-Click Exact % Odds
	for child in dlg_choices_grid.get_children():
		child.queue_free()

	var save_id: String = str(state.get("save_id", ""))
	var choices: Array = _as_array(node.get("choices"))
	for i in range(choices.size()):
		if typeof(choices[i]) != TYPE_DICTIONARY:
			continue
		var ch: Dictionary = choices[i]
		var btn := _make_choice_card(i + 1, ch, player)
		btn.modulate.a = 0.0
		var ctw := btn.create_tween()
		ctw.tween_interval(float(i) * 0.045)
		ctw.tween_property(btn, "modulate:a", 1.0, 0.18)

		var cid: String = str(ch.get("id", ""))
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("dice" if ch.get("skill") != null else "click", 0.05)
			GameClient.make_choice(save_id, cid)
		)
		dlg_choices_grid.add_child(btn)

	if rpg_modals != null and rpg_modals.visible:
		rpg_modals.refresh_if_open(state, GameClient.catalog)


func _make_choice_card(num: int, ch: Dictionary, player: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(588, 78)
	btn.pivot_offset = Vector2(294, 39)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 14
	hb.offset_right = -14
	hb.offset_top = 6
	hb.offset_bottom = -6
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	# Real Hi-Bit 64px Skill or Dialogue Icon (zero shortcut clutter!)
	var has_skill: bool = (ch.get("skill") != null and ch.get("dc") != null)
	var ico_path: String = "res://assets/ui/icons_extra/utility/icon_dialogue_log.png"
	if has_skill:
		var sk_key: String = str(ch["skill"]).to_lower()
		var try_path: String = "res://assets/ui/icons_extra/skills/skill_%s.png" % sk_key
		if _load_tex(try_path) != null:
			ico_path = try_path
		else:
			ico_path = "res://assets/ui/rpg_systems/d20_duel/d20_normal.png"

	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _load_tex(ico_path)
	ico.custom_minimum_size = Vector2(46, 46)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ico)

	# Clean, larger 23pt choice text (100% lowercase!)
	var txt_lbl := Label.new()
	txt_lbl.text = str(ch.get("text", "")).to_lower()
	txt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	txt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_lbl.add_theme_font_override("font", font_alagard)
	txt_lbl.add_theme_font_size_override("font_size", 23)
	txt_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	txt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(txt_lbl)

	# Visual Odds Indicator Badge for Skill Checks
	if has_skill:
		var sk: String = str(ch["skill"])
		var dc_v: int = int(ch["dc"])
		var odds: int = compute_skill_odds_pct(player, sk, dc_v)
		btn.tooltip_text = "%s check (dc %d - %d%% chance)" % [sk.to_lower(), dc_v, odds]
		var odds_col: Color = Color(0.45, 0.95, 0.58) if odds >= 70 else (Color(1.0, 0.84, 0.36) if odds >= 45 else Color(0.96, 0.42, 0.40))
		var odds_lbl := _make_hud_text("%d%%" % odds, odds_col, 24)
		odds_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(odds_lbl)

	btn.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("hover", 0.06)
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.02, 1.02), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.09)
	)
	return btn


func _make_hud_text(txt: String, col: Color, sz: int) -> Label:
	var l := Label.new()
	l.text = txt.to_lower()
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font_alagard)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _add_hud_stat_chip(parent: HBoxContainer, icon_path: String, init_val: String, col: Color, tip: String) -> Label:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 6)
	chip.tooltip_text = tip.to_lower()
	parent.add_child(chip)
	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _load_tex(icon_path)
	ico.custom_minimum_size = Vector2(38, 38)
	chip.add_child(ico)
	var val_lbl := _make_hud_text(init_val, col, 24)
	chip.add_child(val_lbl)
	return val_lbl


func _make_hud_icon_btn(icon_path: String, tip: String, on_click: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(52, 46)
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _load_tex(icon_path)
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 6
	ico.offset_right = -6
	ico.offset_top = 4
	ico.offset_bottom = -4
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)
	b.mouse_entered.connect(func() -> void: AudioManager.play_sfx("hover", 0.06))
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		on_click.call()
	)
	return b


func _begin_character_speech_beat() -> void:
	_in_narration_beat = false
	dlg_speaker_lbl.text = _pending_char_name
	var char_tex: Texture2D = _load_tex("res://assets/portraits/%s/framed/%s.png" % [_pending_char_id, _pending_char_expr])
	if char_tex == null:
		char_tex = _load_tex("res://assets/portraits/%s/framed/calm.png" % _pending_char_id)
	if char_tex != null:
		dlg_portrait.texture = char_tex
	dlg_portrait.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_animate_portrait(_pending_char_id, _pending_char_expr)
	_full_text = _pending_char_text.to_lower()
	_reveal_progress = 0.0
	_reveal_pause = 0.0
	_last_shown = 0
	_reveal_done = false
	dlg_continue_icon.visible = false
	VoiceClient.speak(_pending_char_id, _pending_char_text, _pending_char_expr)


func _on_voice_finished(char_id: String) -> void:
	if _in_narration_beat and char_id == "narrator":
		_begin_character_speech_beat()


func _on_request_failed(msg: String) -> void:
	dlg_roll_lbl.text = ("sidecar offline: " + msg + " (start backend via ./play.sh)").to_lower()


func _play_gothic_wipe(mid_action: Callable) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: wipe_mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.28)
	tw.tween_callback(mid_action)
	tw.tween_method(func(v: float) -> void: wipe_mat.set_shader_parameter("progress", v), 1.0, 0.0, 0.32)


func _emit_delta_toasts(state: Dictionary) -> void:
	var player: Dictionary = _as_dict(state.get("player"))
	var cur_gold: int = int(player.get("gold", 0))
	if _prev_gold >= 0 and cur_gold != _prev_gold:
		var dg: int = cur_gold - _prev_gold
		_spawn_toast("%+d Gold" % dg, Color(1.0, 0.86, 0.36) if dg > 0 else Color(0.95, 0.42, 0.42))
	_prev_gold = cur_gold

	var aff: Dictionary = _as_dict(state.get("affinity"))
	for k in aff.keys():
		var nv: int = int(aff[k])
		var ov: int = int(_prev_affinity.get(k, nv))
		if nv != ov:
			var d: int = nv - ov
			_spawn_toast("%+d %s Affinity" % [d, str(k).capitalize()], Color(0.45, 0.96, 0.60) if d > 0 else Color(0.95, 0.34, 0.34))
	_prev_affinity = aff.duplicate()

	var fac: Dictionary = _as_dict(state.get("factions"))
	for k in fac.keys():
		var nv: int = int(fac[k])
		var ov: int = int(_prev_factions.get(k, nv))
		if nv != ov:
			var d: int = nv - ov
			_spawn_toast("%+d %s" % [d, str(k).replace("_", " ").capitalize()], Color(0.55, 0.88, 1.0) if d > 0 else Color(0.95, 0.34, 0.34))
	_prev_factions = fac.duplicate()


func _spawn_toast(msg: String, col: Color) -> void:
	var pill := Panel.new()
	pill.custom_minimum_size = Vector2(360, 44)
	pill.modulate.a = 0.0
	var lbl := Label.new()
	lbl.text = msg.to_lower()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", font_alagard)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", col)
	pill.add_child(lbl)
	_toast_box.add_child(pill)
	var tw := pill.create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.18)
	tw.tween_interval(1.4)
	tw.tween_property(pill, "modulate:a", 0.0, 0.35)
	tw.tween_callback(pill.queue_free)
