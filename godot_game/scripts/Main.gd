extends Control

## POSKI — Standalone Pure-Godot 4.8 Dark Gothic Pixel-Art Tactical Dice-Allocation RPG.
## Story-Led Hybrid (4 Acts, 16 Nights, 25 Characters, 48 Backgrounds, 14 Loading Screens,
## 4 Voiced Cutscenes, Character Themes + 25 Musical Entrance Stingers, Roll-First Fate Dice Pool).

const ALAGARD_PATH := "res://assets/fonts/alagard/alagard.ttf"
const LIVING_SHADER_PATH := "res://shaders/living_portrait.gdshader"
const ATMO_SHADER_PATH := "res://shaders/atmosphere_overlay.gdshader"
const WIPE_SHADER_PATH := "res://shaders/gothic_wipe.gdshader"

const CharacterCreatorOverlay := preload("res://scripts/CharacterCreatorOverlay.gd")
const SaveSlotsOverlay := preload("res://scripts/SaveSlotsOverlay.gd")
const DiceRollOverlay := preload("res://scripts/DiceRollOverlay.gd")
const RuneShimmerEffect := preload("res://scripts/RuneShimmerEffect.gd")
const WorldMapOverlay := preload("res://scripts/WorldMapOverlay.gd")
const RpgModalsOverlay := preload("res://scripts/RpgModalsOverlay.gd")
const SettingsOverlay := preload("res://scripts/SettingsOverlay.gd")
const CutscenePlayerOverlay := preload("res://scripts/CutscenePlayerOverlay.gd")
const CampShopOverlay := preload("res://scripts/CampShopOverlay.gd")
const DiceTrayBar := preload("res://scripts/DiceTrayBar.gd")

const PARTICLE_THEMES := {
	"amber":   Color(1.0, 0.75, 0.30),
	"emerald": Color(0.35, 1.0, 0.57),
	"ash":     Color(0.73, 0.80, 0.88),
	"crimson": Color(0.92, 0.27, 0.33),
	"cyan":    Color(0.37, 0.88, 1.0),
}

const LOADING_SCREENS := [
	{"file": "res://assets/poski_loading_screen.png",               "title": "the surgeon of the spire",     "tip": "\"they call me a butcher,\" whispered doctor voss, hands trembling over the green vial. \"let them. someone has to pull them back from the dark.\""},
	{"file": "res://assets/poski_loading_screen_2.png",             "title": "the oathbreaker's farewell",   "tip": "fiddlestik reached through the black frost with a shaking straw hand - begging the brother who was already flying away on crow wings."},
	{"file": "res://assets/poski_loading_screen_3.png",             "title": "ashes of the academy",         "tip": "once they shared the same lantern in master tori's study. now only shattered glass and emerald fire lie between python and fletch."},
	{"file": "res://assets/poski_loading_screen_4.png",             "title": "beneath the crimson court",    "tip": "she does not hate the living. empress camille simply refuses to let grief slip through her fingers - even if the whole valley must drown to hold it."},
	{"file": "res://assets/key_art/prologue_hearth_council.png",    "title": "the last warm lantern",        "tip": "\"every midnight i forget another face,\" morgana murmured by the hearthfire. \"promise me, kaelia... don't let me forget yours.\""},
	{"file": "res://assets/key_art/eclipse_awakening.png",          "title": "when the lake remembers",      "tip": "the water beneath ashenspire never reflects the moon. it reflects the oaths you broke - and the ones who waited for you anyway."},
	{"file": "res://assets/poski_loading_screen_5.png",             "title": "the vault of stolen names",    "tip": "eleven cold eyes open in the sunken dark. vorgath does not hunger for gold - only for the memories too painful for mortals to carry."},
	{"file": "res://assets/poski_loading_screen_6.png",             "title": "two halves of the eclipse",    "tip": "radiance burns what it cannot forgive, and shadow buries what it cannot bear. only a small, stubborn ember still stands between them."},
	{"file": "res://assets/key_art/loading_morgana_memory.png",     "title": "what the mist takes",          "tip": "morgana clung to the tarnished locket as the silver face inside dissolved into black water - until kaelia's lantern pushed the cold back one inch more."},
	{"file": "res://assets/key_art/loading_tori_regret.png",        "title": "a teacher's silence",          "tip": "long after the bells stopped ringing, master tori sat alone with a half-burned portrait of two smiling children he could no longer save."},
	{"file": "res://assets/key_art/loading_camille_solitude.png",   "title": "the weight of a dead bloom",   "tip": "even a sovereign of crows cannot command a single golden petal to stay alive beneath a blood moon."},
	{"file": "res://assets/key_art/loading_hearth_fellowship.png",  "title": "borrowed warmth",              "tip": "for one fragile hour beside the hearthfire, enemies and wanderers leaned over the same map and forgot they were supposed to be alone."},
	{"file": "res://assets/key_art/loading_spore_empress.png",      "title": "roots beneath the sorrow",     "tip": "\"nothing truly dies in my garden,\" empress vaelora breathed through emerald spores. \"it merely learns a quieter name.\""},
	{"file": "res://assets/key_art/loading_pale_inquisitor.png",    "title": "the silver confession",        "tip": "rain hissed against sister isolde's swinging censer as cassian stepped between her judgment and the last ember in the square."},
]

const LORE_GLOSSARY := {
	"LAKE OF SORROWS": "A cursed black-mirror lake beneath Ashenspire whose mist hollows the memory of anyone who drinks or breathes too deeply.",
	"HOLLOWING": "An alchemical affliction that drains oaths and memories, leaving victims as obedient husks of the Crimson Court.",
	"CRIMSON COURT": "Empress Camille's aristocratic coven of blood-wardens ruling the Obsidian Palace.",
	"ARCANE ACADEMY": "Master Tori's tower of sigil-scholars, fractured since Empress Python and Doctor Fletch's rivalry turned lethal.",
	"EMPRESS CAMILLE": "Sovereign of the Crimson Court who seeks to crown the Lake of Sorrows under a permanent Blood Eclipse.",
	"DOCTOR VOSS": "Brilliant and ruthless plague-alchemist whose lightning coils can either cure or weaponize the Hollowing.",
	"JINN": "The Oathbreaker - once a guardian of the Cornfield, bound by a broken vow to Fiddlestik.",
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
var camp_shop_overlay: CampShopOverlay
var dice_tray: DiceTrayBar

var _pending_chronicle_args: Array = []
var _pending_loading_cb: Callable = Callable()
var wipe_rect: ColorRect
var wipe_mat: ShaderMaterial
var _toast_box: VBoxContainer
var _prev_gold: int = -1
var _prev_hp: int = -1
var _prev_resolve: int = -1
var _prev_level: int = -1
var _prev_inventory: Array = []
var _prev_party: Array = []
var _prev_save_id: String = ""
var _seen_act_cutscenes: Dictionary = {}
var _pending_act_state: Dictionary = {}
var _loading_tween: Tween

# Loading UI
var loading_bg: TextureRect
var loading_fill_clip: Control
var loading_title_lbl: Label
var loading_tip_lbl: Label

# Dialogue & Tactical Board UI
var dlg_bg: TextureRect
var dlg_atmo: ColorRect
var dlg_atmo_mat: ShaderMaterial
var dlg_portrait_shadow: ColorRect
var dlg_portrait: TextureRect
var dlg_portrait_mat: ShaderMaterial
var dlg_box_holder: Control
var dlg_speaker_lbl: Label
var dlg_rule_lbl: Label
var dlg_voice_bars: Array[ColorRect] = []
var dlg_text_rtl: RichTextLabel
var dlg_choices_grid: GridContainer
var dlg_continue_icon: TextureRect
var dlg_hud_name_lbl: Label
var dlg_hud_lv_lbl: Label
var dlg_hud_hp_lbl: Label
var dlg_hud_res_lbl: Label
var dlg_hud_gold_lbl: Label
var dlg_hud_day_lbl: Label
var dlg_hud_day_ico: TextureRect
var dlg_twist_chip: HBoxContainer
var dlg_twist_ico: TextureRect
var dlg_twist_lbl: Label
var dlg_status_lbl: Label
var dlg_clock_lbl: Label
var dlg_roll_lbl: Label
var dlg_boss_bar: Control
var dlg_boss_name_lbl: Label
var dlg_boss_fill_clip: Control
var dlg_boss_truth_bar: Control
var dlg_boss_truth_lbl: Label
var dlg_boss_truth_clip: Control
var dlg_boss_intent_lbl: Label
var dlg_perk_modal: Control
var dlg_perk_cards_box: HBoxContainer
var dlg_interject_card: Panel
var dlg_interject_portrait: TextureRect
var dlg_interject_lbl: Label
var dlg_lore_popup: Panel
var dlg_lore_title: Label
var dlg_lore_body: Label

# Reveal & Choreography State
var _full_text: String = ""
var _keywords: Array = []
var _cur_speaker_id: String = ""
var _cur_expr: String = "calm"
var _reveal_progress: float = 0.0
var _reveal_pause: float = 0.0
var _last_shown: int = 0
var _reveal_done: bool = true
var _reveal_speed: float = 54.0
var _last_speaker_id: String = ""
var _last_expression: String = ""
var _last_node_id: String = ""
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
	screen_saves.duplicate_requested.connect(func(sid: String) -> void: GameClient.duplicate_save(sid))
	screen_saves.delete_requested.connect(func(sid: String) -> void: GameClient.delete_save(sid))
	add_child(screen_saves)

	dice_overlay = DiceRollOverlay.new()
	dice_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	dice_overlay.shake_requested.connect(_shake_dialogue)
	add_child(dice_overlay)

	map_overlay = WorldMapOverlay.new()
	map_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	map_overlay.travel_requested.connect(func(did: String, _mode_override: String) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			_show_loading_then(func() -> void: GameClient.travel(sid, did))
	)
	add_child(map_overlay)

	rpg_modals = RpgModalsOverlay.new()
	rpg_modals.setup(font_alagard, Callable(self, "_load_tex"))
	rpg_modals.use_item_requested.connect(func(iid: String) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.use_item(sid, iid)
	)
	rpg_modals.active_party_changed.connect(func(cids: Array) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.set_active_party(sid, cids)
	)
	add_child(rpg_modals)

	camp_shop_overlay = CampShopOverlay.new()
	camp_shop_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	camp_shop_overlay.shop_requested.connect(func(act: String, iid: String) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.shop_action(sid, act, iid)
	)
	add_child(camp_shop_overlay)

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

	_toast_box = VBoxContainer.new()
	_toast_box.position = Vector2(1500, 84)
	_toast_box.size = Vector2(390, 170)
	_toast_box.add_theme_constant_override("separation", 8)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_dialogue.add_child(_toast_box)
	screen_dialogue.move_child(_toast_box, dlg_perk_modal.get_index())

	wipe_rect = ColorRect.new()
	wipe_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wipe_mat = ShaderMaterial.new()
	wipe_mat.shader = load(WIPE_SHADER_PATH)
	wipe_mat.set_shader_parameter("progress", 0.0)
	wipe_rect.material = wipe_mat
	wipe_rect.visible = false
	add_child(wipe_rect)

	GameClient.state_updated.connect(_on_state_updated)
	GameClient.saves_loaded.connect(func(saves: Array) -> void: screen_saves.populate_saves(saves))
	GameClient.request_failed.connect(_on_request_failed)
	GameClient.power_feedback.connect(func(msg: String) -> void: _spawn_toast(msg, Color(0.96, 0.84, 0.44)))
	GameClient.fetch_catalog()

	show_screen("title")
	AudioManager.play_music("01_starting_screen", 1.2)


func _process(delta: float) -> void:
	if current_screen != "dialogue":
		return

	var vamp: float = VoiceClient.voice_amplitude
	dlg_portrait_mat.set_shader_parameter("voice_amp", vamp)
	var t_ms: float = float(Time.get_ticks_msec()) * 0.001
	for i in range(dlg_voice_bars.size()):
		var bar: ColorRect = dlg_voice_bars[i]
		if vamp > 0.02:
			bar.visible = true
			var h: float = roundf(clampf(4.0 + 18.0 * vamp * (0.65 + 0.35 * sin(t_ms * 14.0 + float(i) * 1.3)), 4.0, 22.0))
			bar.size.y = h
			bar.position.y = 29.0 - h * 0.5
			bar.modulate.a = 0.95
		else:
			bar.visible = false

	var mp: Vector2 = get_viewport().get_mouse_position()
	var nx: float = clampf((mp.x / 1920.0) - 0.5, -0.5, 0.5)
	var ny: float = clampf((mp.y / 1080.0) - 0.5, -0.5, 0.5)
	var drift := Vector2(sin(t_ms * 0.35) * 6.0, cos(t_ms * 0.27) * 4.0)
	var target_pos := Vector2(-nx * 18.0, -ny * 10.0) + drift
	dlg_bg.position = dlg_bg.position.lerp(target_pos, clampf(delta * 3.5, 0.0, 1.0))

	if dlg_continue_icon.visible:
		dlg_continue_icon.position.y = 180.0 + roundf(sin(t_ms * 5.0) * 4.0)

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
					_reveal_pause = 0.12
				elif ch == "," or ch == ":" or ch == ";":
					_reveal_pause = 0.055
				elif ch != " " and ch != "\n":
					VoiceClient.pulse_reveal_tick(_cur_speaker_id, _cur_expr, shown)
				_last_shown = shown
			dlg_text_rtl.text = format_rune_decode(_full_text, shown)


func _unhandled_input(event: InputEvent) -> void:
	# Instant-skip loading screens on Click or Space!
	if current_screen == "loading":
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)):
			_finish_loading_immediately()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		var kev_global := event as InputEventKey
		if kev_global.keycode == KEY_ESCAPE and current_screen == "title":
			settings_overlay.visible = not settings_overlay.visible
			return
	if current_screen != "dialogue":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE:
			if dlg_lore_popup.visible:
				dlg_lore_popup.visible = false
			elif camp_shop_overlay != null and camp_shop_overlay.visible:
				camp_shop_overlay.visible = false
			elif map_overlay.visible:
				map_overlay.visible = false
			elif rpg_modals.visible:
				rpg_modals.visible = false
			else:
				settings_overlay.visible = not settings_overlay.visible
			return
		if settings_overlay.visible:
			return
		if kev.keycode == KEY_C:
			if str(GameClient.current_state.get("status", "active")) == "active":
				camp_shop_overlay.visible = not camp_shop_overlay.visible
				if camp_shop_overlay.visible:
					map_overlay.visible = false
					rpg_modals.visible = false
					camp_shop_overlay.open_with_state(GameClient.current_state, GameClient.catalog)
			return
		if kev.keycode == KEY_M:
			if str(GameClient.current_state.get("status", "active")) == "active":
				map_overlay.visible = not map_overlay.visible
				if map_overlay.visible:
					rpg_modals.visible = false
					camp_shop_overlay.visible = false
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
		if map_overlay.visible or rpg_modals.visible or camp_shop_overlay.visible or dlg_perk_modal.visible:
			return
		if kev.keycode == KEY_SPACE:
			if not _reveal_done:
				_reveal_done = true
				dlg_text_rtl.text = _format_highlighted_text(_full_text, _keywords)
				dlg_continue_icon.visible = true
		elif kev.keycode == KEY_R:
			VoiceClient.replay_last()
		elif kev.keycode >= KEY_1 and kev.keycode <= KEY_6:
			dice_tray.select_die_by_index(int(kev.keycode) - int(KEY_1))
		elif kev.keycode == KEY_ENTER:
			var sid: String = str(GameClient.current_state.get("save_id", ""))
			if not sid.is_empty() and str(GameClient.current_state.get("status", "active")) == "active":
				GameClient.end_night(sid, dice_tray.get_selected_die_idx())


static func format_rune_decode(full_text: String, revealed_count: int) -> String:
	var n: int = clampi(revealed_count, 0, full_text.length())
	var out: String = full_text.substr(0, n).replace("[", "[lb]")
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
	var plain: String = raw.to_lower()
	var kws: Array[String] = []
	for kw in keywords:
		var s: String = str(kw).to_lower().strip_edges()
		if not s.is_empty() and not kws.has(s):
			kws.append(s)
	kws.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	if kws.is_empty():
		return plain.replace("[", "[lb]")
	var out: String = ""
	var pos: int = 0
	var n: int = plain.length()
	while pos < n:
		var matched: String = ""
		for s in kws:
			if pos + s.length() <= n and plain.substr(pos, s.length()) == s:
				matched = s
				break
		if not matched.is_empty():
			var esc: String = matched.replace("[", "[lb]")
			out += "[url=%s][rune][b]%s[/b][/rune][/url]" % [esc, esc]
			pos += matched.length()
		else:
			var ch: String = plain.substr(pos, 1)
			out += "[lb]" if ch == "[" else ch
			pos += 1
	return out


func _load_font(res_path: String) -> FontFile:
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	var f := FontFile.new()
	if FileAccess.file_exists(abs_p):
		f.load_dynamic_font(abs_p)
	return f


func _apply_gothic_theme() -> void:
	var th := Theme.new()
	th.default_font = font_alagard

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.067, 0.075, 0.106, 0.95)
	panel_sb.border_color = Color(0.71, 0.55, 0.27, 0.95)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(2)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	panel_sb.shadow_size = 0
	panel_sb.shadow_offset = Vector2(6, 6)
	th.set_stylebox("panel", "Panel", panel_sb)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.08, 0.09, 0.13, 0.96)
	btn_norm.border_color = Color(0.58, 0.44, 0.22, 0.92)
	btn_norm.set_border_width_all(2)
	btn_norm.set_corner_radius_all(2)
	btn_norm.set_content_margin_all(10)
	btn_norm.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	btn_norm.shadow_size = 0
	btn_norm.shadow_offset = Vector2(5, 5)

	var btn_hov := btn_norm.duplicate() as StyleBoxFlat
	btn_hov.bg_color = Color(0.14, 0.12, 0.15, 0.98)
	btn_hov.border_color = Color(0.95, 0.78, 0.42, 1.0)

	var btn_prs := btn_norm.duplicate() as StyleBoxFlat
	btn_prs.bg_color = Color(0.18, 0.14, 0.10, 1.0)
	btn_prs.border_color = Color(1.0, 0.85, 0.46, 1.0)

	var btn_dis := btn_norm.duplicate() as StyleBoxFlat
	btn_dis.bg_color = Color(0.055, 0.060, 0.085, 0.92)
	btn_dis.border_color = Color(0.36, 0.29, 0.18, 0.80)

	th.set_stylebox("normal", "Button", btn_norm)
	th.set_stylebox("hover", "Button", btn_hov)
	th.set_stylebox("pressed", "Button", btn_prs)
	th.set_stylebox("focus", "Button", btn_hov)
	th.set_stylebox("disabled", "Button", btn_dis)

	var le_sb := StyleBoxFlat.new()
	le_sb.bg_color = Color(0.05, 0.055, 0.08, 0.96)
	le_sb.border_color = Color(0.62, 0.48, 0.25, 0.92)
	le_sb.set_border_width_all(2)
	le_sb.set_corner_radius_all(2)
	le_sb.content_margin_left = 12
	le_sb.content_margin_right = 12
	th.set_stylebox("normal", "LineEdit", le_sb)
	th.set_stylebox("focus", "LineEdit", le_sb)
	th.set_color("font_color", "LineEdit", Color(0.95, 0.90, 0.78))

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

	var btn_quick := _make_pixel_button("quick ironman run", "res://assets/ui/buttons/btn_dark_lg_choice_420x68.png", "res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png", Vector2(420, 68), 30)
	btn_quick.pressed.connect(func() -> void: _start_with_loading("Kaelia", "Cinder", "oathspeaker", "ironman", {}))
	vbox.add_child(btn_quick)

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
	loading_bg.pivot_offset = Vector2(960, 540)
	loading_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_loading.add_child(loading_bg)

	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.04, 0.07, 0.80)
	scrim.position = Vector2(0, 826)
	scrim.size = Vector2(1920, 254)
	screen_loading.add_child(scrim)

	loading_title_lbl = Label.new()
	loading_title_lbl.position = Vector2(160, 836)
	loading_title_lbl.size = Vector2(1600, 38)
	loading_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_title_lbl.add_theme_font_override("font", font_alagard)
	loading_title_lbl.add_theme_font_size_override("font_size", 30)
	loading_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.44))
	screen_loading.add_child(loading_title_lbl)

	loading_tip_lbl = Label.new()
	loading_tip_lbl.position = Vector2(180, 876)
	loading_tip_lbl.size = Vector2(1560, 68)
	loading_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loading_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_tip_lbl.add_theme_font_override("font", font_alagard)
	loading_tip_lbl.add_theme_font_size_override("font_size", 28)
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

	var skip_hint := Label.new()
	skip_hint.text = "click or press space to skip"
	skip_hint.position = Vector2(1540, 1036)
	skip_hint.size = Vector2(350, 30)
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.add_theme_font_override("font", font_alagard)
	skip_hint.add_theme_font_size_override("font_size", 20)
	skip_hint.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64, 0.85))
	screen_loading.add_child(skip_hint)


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

	dlg_atmo = ColorRect.new()
	dlg_atmo.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_atmo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_atmo_mat = ShaderMaterial.new()
	dlg_atmo_mat.shader = atmo_shader
	dlg_atmo.material = dlg_atmo_mat
	screen_dialogue.add_child(dlg_atmo)

	# Top HUD bar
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
	hud_left.size = Vector2(1080, 44)
	hud_left.add_theme_constant_override("separation", 16)
	screen_dialogue.add_child(hud_left)

	dlg_hud_name_lbl = _make_hud_text("kaelia", Color(0.96, 0.84, 0.52), 26)
	hud_left.add_child(dlg_hud_name_lbl)

	dlg_hud_lv_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/map_factions/hud_xp_star.png", "1", Color(0.65, 0.86, 1.0), "level")
	dlg_hud_hp_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/classes_stats/stat_con.png", "24/24", Color(0.98, 0.48, 0.48), "hit points")
	dlg_hud_res_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/classes_stats/stat_wis.png", "30/30", Color(0.78, 0.64, 1.0), "resolve")
	dlg_hud_gold_lbl = _add_hud_stat_chip(hud_left, "res://assets/ui/rpg_systems/map_factions/hud_gold_coin.png", "45", Color(1.0, 0.86, 0.40), "gold")

	var day_chip := HBoxContainer.new()
	day_chip.add_theme_constant_override("separation", 6)
	day_chip.tooltip_text = "blood eclipse night (act boss on nights 4, 8, 12, 16)"
	hud_left.add_child(day_chip)
	dlg_hud_day_ico = TextureRect.new()
	dlg_hud_day_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_hud_day_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_hud_day_ico.texture = _load_tex("res://assets/ui/rpg_systems/map_factions/hud_night_moon.png")
	dlg_hud_day_ico.custom_minimum_size = Vector2(36, 36)
	day_chip.add_child(dlg_hud_day_ico)
	dlg_hud_day_lbl = _make_hud_text("n1/16", Color(0.95, 0.88, 0.72), 23)
	day_chip.add_child(dlg_hud_day_lbl)

	dlg_twist_chip = HBoxContainer.new()
	dlg_twist_chip.add_theme_constant_override("separation", 6)
	dlg_twist_chip.visible = false
	hud_left.add_child(dlg_twist_chip)
	dlg_twist_ico = TextureRect.new()
	dlg_twist_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_twist_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_twist_ico.custom_minimum_size = Vector2(34, 34)
	dlg_twist_chip.add_child(dlg_twist_ico)
	dlg_twist_lbl = _make_hud_text("", Color(0.92, 0.72, 1.0), 21)
	dlg_twist_chip.add_child(dlg_twist_lbl)

	dlg_status_lbl = _make_hud_text("hollowed", Color(0.98, 0.36, 0.40), 21)
	dlg_status_lbl.tooltip_text = "hollowed: -1 fate die at dusk - cure with doctor voss's serum"
	dlg_status_lbl.visible = false
	hud_left.add_child(dlg_status_lbl)

	dlg_clock_lbl = _make_hud_text("morgana 0/6", Color(0.88, 0.72, 0.56), 21)
	dlg_clock_lbl.tooltip_text = "morgana's forgetting clock: at 6/6 she vanishes and you permanently lose die preservation"
	hud_left.add_child(dlg_clock_lbl)

	# Right-Side Icon HUD Buttons
	var hud_right := HBoxContainer.new()
	hud_right.position = Vector2(1200, 9)
	hud_right.size = Vector2(696, 48)
	hud_right.alignment = BoxContainer.ALIGNMENT_END
	hud_right.add_theme_constant_override("separation", 10)
	screen_dialogue.add_child(hud_right)

	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/rpg_systems/inventory_items/item_gold_pouch.png", "camp & shop [c]", func() -> void:
		if str(GameClient.current_state.get("status", "active")) == "active":
			camp_shop_overlay.open_with_state(GameClient.current_state, GameClient.catalog)
	))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_world_map.png", "world map [m]", func() -> void:
		if str(GameClient.current_state.get("status", "active")) == "active":
			map_overlay.open_with_state(GameClient.current_state)
	))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/controls/icons/icon_inventory.png", "inventory [i]", func() -> void: rpg_modals.open_tab("inventory", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_party_camp.png", "party & dice powers [p]", func() -> void: rpg_modals.open_tab("party", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_quest_new.png", "clocks & quests [j]", func() -> void: rpg_modals.open_tab("quests", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/icons_extra/utility/icon_dialogue_log.png", "chronicle log [l]", func() -> void: rpg_modals.open_tab("log", GameClient.current_state, GameClient.catalog)))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/rpg_systems/inventory_items/item_clockwork_gear.png", "settings [esc]", func() -> void: settings_overlay.visible = not settings_overlay.visible))
	hud_right.add_child(_make_hud_icon_btn("res://assets/ui/rpg_systems/map_factions/pin_tavern_safe.png", "return to title", func() -> void:
		VoiceClient.stop()
		show_screen("title")
		AudioManager.play_music("01_starting_screen", 1.2)
	))

	# Dual-Track Boss Showdown Bars: Left = Crimson Break Track, Right = Gold Truth/Redemption Track
	dlg_boss_bar = Panel.new()
	dlg_boss_bar.position = Vector2(360, 70)
	dlg_boss_bar.size = Vector2(588, 34)
	dlg_boss_bar.visible = false
	screen_dialogue.add_child(dlg_boss_bar)

	dlg_boss_fill_clip = Control.new()
	dlg_boss_fill_clip.clip_contents = true
	dlg_boss_fill_clip.position = Vector2(4, 4)
	dlg_boss_fill_clip.size = Vector2(580, 26)
	dlg_boss_bar.add_child(dlg_boss_fill_clip)

	var bfill := TextureRect.new()
	bfill.texture = _load_tex("res://assets/ui/rpg_systems/d20_duel/boss_bar_fill_crimson.png")
	bfill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bfill.size = Vector2(580, 26)
	dlg_boss_fill_clip.add_child(bfill)

	dlg_boss_name_lbl = Label.new()
	dlg_boss_name_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_boss_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_boss_name_lbl.add_theme_font_override("font", font_alagard)
	dlg_boss_name_lbl.add_theme_font_size_override("font_size", 21)
	dlg_boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.85))
	dlg_boss_bar.add_child(dlg_boss_name_lbl)

	dlg_boss_truth_bar = Panel.new()
	dlg_boss_truth_bar.position = Vector2(972, 70)
	dlg_boss_truth_bar.size = Vector2(588, 34)
	dlg_boss_truth_bar.visible = false
	screen_dialogue.add_child(dlg_boss_truth_bar)

	dlg_boss_truth_clip = Control.new()
	dlg_boss_truth_clip.clip_contents = true
	dlg_boss_truth_clip.position = Vector2(4, 4)
	dlg_boss_truth_clip.size = Vector2(0, 26)
	dlg_boss_truth_bar.add_child(dlg_boss_truth_clip)

	var tfill := TextureRect.new()
	tfill.texture = _load_tex("res://assets/ui/rpg_systems/d20_duel/boss_bar_fill_gold.png")
	tfill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tfill.size = Vector2(580, 26)
	dlg_boss_truth_clip.add_child(tfill)

	dlg_boss_truth_lbl = Label.new()
	dlg_boss_truth_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_boss_truth_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_boss_truth_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_boss_truth_lbl.add_theme_font_override("font", font_alagard)
	dlg_boss_truth_lbl.add_theme_font_size_override("font_size", 21)
	dlg_boss_truth_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	dlg_boss_truth_bar.add_child(dlg_boss_truth_lbl)

	dlg_boss_intent_lbl = Label.new()
	dlg_boss_intent_lbl.position = Vector2(360, 108)
	dlg_boss_intent_lbl.size = Vector2(1200, 26)
	dlg_boss_intent_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_boss_intent_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_boss_intent_lbl.add_theme_font_override("font", font_alagard)
	dlg_boss_intent_lbl.add_theme_font_size_override("font_size", 19)
	dlg_boss_intent_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.56))
	var intent_sb := StyleBoxFlat.new()
	intent_sb.bg_color = Color(0.14, 0.04, 0.06, 0.90)
	intent_sb.border_color = Color(0.76, 0.24, 0.24, 0.90)
	intent_sb.set_border_width_all(1)
	intent_sb.set_corner_radius_all(3)
	dlg_boss_intent_lbl.add_theme_stylebox_override("normal", intent_sb)
	dlg_boss_intent_lbl.visible = false
	screen_dialogue.add_child(dlg_boss_intent_lbl)

	# Portrait + Shadow
	dlg_portrait_shadow = ColorRect.new()
	dlg_portrait_shadow.position = Vector2(690, 148)
	dlg_portrait_shadow.size = Vector2(520, 312)
	dlg_portrait_shadow.color = Color(0.0, 0.0, 0.0, 0.56)
	dlg_portrait_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_dialogue.add_child(dlg_portrait_shadow)

	dlg_portrait = TextureRect.new()
	dlg_portrait.position = Vector2(680, 138)
	dlg_portrait.size = Vector2(560, 316)
	dlg_portrait.pivot_offset = Vector2(280, 158)
	dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_portrait_mat = ShaderMaterial.new()
	dlg_portrait_mat.shader = living_shader
	dlg_portrait.material = dlg_portrait_mat
	screen_dialogue.add_child(dlg_portrait)

	# Companion Interjection Side Card
	dlg_interject_card = Panel.new()
	dlg_interject_card.position = Vector2(36, 200)
	dlg_interject_card.size = Vector2(400, 172)
	dlg_interject_card.visible = false
	screen_dialogue.add_child(dlg_interject_card)

	dlg_interject_portrait = TextureRect.new()
	dlg_interject_portrait.position = Vector2(14, 46)
	dlg_interject_portrait.size = Vector2(124, 80)
	dlg_interject_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_interject_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dlg_interject_card.add_child(dlg_interject_portrait)

	dlg_interject_lbl = Label.new()
	dlg_interject_lbl.position = Vector2(148, 14)
	dlg_interject_lbl.size = Vector2(238, 144)
	dlg_interject_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_interject_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_interject_lbl.clip_text = true
	dlg_interject_lbl.add_theme_font_override("font", font_alagard)
	dlg_interject_lbl.add_theme_font_size_override("font_size", 19)
	dlg_interject_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.74))
	dlg_interject_card.add_child(dlg_interject_lbl)

	# Outcome Pill between Portrait (y=454) and Dialogue Box (y=498)
	dlg_roll_lbl = Label.new()
	dlg_roll_lbl.position = Vector2(560, 460)
	dlg_roll_lbl.size = Vector2(800, 32)
	dlg_roll_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_roll_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_roll_lbl.add_theme_font_override("font", font_alagard)
	dlg_roll_lbl.add_theme_font_size_override("font_size", 20)
	dlg_roll_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	var roll_sb := StyleBoxFlat.new()
	roll_sb.bg_color = Color(0.06, 0.07, 0.10, 0.94)
	roll_sb.border_color = Color(0.62, 0.48, 0.25, 0.90)
	roll_sb.set_border_width_all(1)
	roll_sb.set_corner_radius_all(4)
	dlg_roll_lbl.add_theme_stylebox_override("normal", roll_sb)
	dlg_roll_lbl.visible = false
	screen_dialogue.add_child(dlg_roll_lbl)

	# Parchment Dialogue Box (y=498..724)
	var box_shadow := ColorRect.new()
	box_shadow.position = Vector2(368, 506)
	box_shadow.size = Vector2(1200, 224)
	box_shadow.color = Color(0.0, 0.0, 0.0, 0.58)
	box_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_dialogue.add_child(box_shadow)

	dlg_box_holder = Control.new()
	dlg_box_holder.position = Vector2(360, 498)
	dlg_box_holder.size = Vector2(1200, 226)
	screen_dialogue.add_child(dlg_box_holder)

	var box_tex := TextureRect.new()
	box_tex.texture = _load_tex("res://assets/ui/dialogue_box_parchment.png")
	box_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	box_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_box_holder.add_child(box_tex)

	dlg_speaker_lbl = Label.new()
	dlg_speaker_lbl.position = Vector2(88, 12)
	dlg_speaker_lbl.size = Vector2(340, 38)
	dlg_speaker_lbl.add_theme_font_override("font", font_alagard)
	dlg_speaker_lbl.add_theme_font_size_override("font_size", 26)
	dlg_speaker_lbl.add_theme_color_override("font_color", Color(0.16, 0.10, 0.06))
	dlg_box_holder.add_child(dlg_speaker_lbl)

	for i in range(5):
		var bar := ColorRect.new()
		bar.color = Color(0.62, 0.40, 0.14, 1.0)
		bar.position = Vector2(436 + i * 7, 22)
		bar.size = Vector2(4, 3)
		bar.visible = false
		dlg_box_holder.add_child(bar)
		dlg_voice_bars.append(bar)

	dlg_rule_lbl = Label.new()
	dlg_rule_lbl.position = Vector2(560, 6)
	dlg_rule_lbl.size = Vector2(610, 32)
	dlg_rule_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dlg_rule_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlg_rule_lbl.add_theme_font_override("font", font_alagard)
	dlg_rule_lbl.add_theme_font_size_override("font_size", 20)
	dlg_rule_lbl.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	dlg_rule_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.08))
	dlg_rule_lbl.add_theme_constant_override("outline_size", 5)
	dlg_box_holder.add_child(dlg_rule_lbl)

	dlg_text_rtl = RichTextLabel.new()
	dlg_text_rtl.bbcode_enabled = true
	dlg_text_rtl.install_effect(RuneShimmerEffect.new())
	dlg_text_rtl.meta_clicked.connect(_on_lore_keyword_clicked)
	dlg_text_rtl.position = Vector2(56, 64)
	dlg_text_rtl.size = Vector2(1088, 144)
	dlg_text_rtl.add_theme_font_override("normal_font", font_alagard)
	dlg_text_rtl.add_theme_font_override("bold_font", font_alagard)
	dlg_text_rtl.add_theme_font_size_override("normal_font_size", 26)
	dlg_text_rtl.add_theme_font_size_override("bold_font_size", 26)
	dlg_text_rtl.add_theme_color_override("default_color", Color(0.13, 0.09, 0.07))
	dlg_box_holder.add_child(dlg_text_rtl)

	dlg_continue_icon = TextureRect.new()
	dlg_continue_icon.texture = _load_tex("res://assets/ui/icon_continue_diamond.png")
	dlg_continue_icon.position = Vector2(1134, 180)
	dlg_continue_icon.size = Vector2(30, 30)
	dlg_continue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_box_holder.add_child(dlg_continue_icon)

	# NEW Roll-First Fate Dice Tray (y=732..808)
	dice_tray = DiceTrayBar.new()
	dice_tray.setup(font_alagard, Callable(self, "_load_tex"))
	dice_tray.die_selected.connect(func(_idx: int) -> void: _rebuild_action_cards(GameClient.current_state))
	dice_tray.push_resolve_requested.connect(func(idx: int) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.push_resolve(sid, idx)
	)
	dice_tray.class_power_requested.connect(func(idx: int) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.use_class_power(sid, idx)
	)
	dice_tray.companion_power_requested.connect(func(cid: String, idx: int) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.use_companion_power(sid, cid, idx)
	)
	dice_tray.end_night_requested.connect(func(p_idx: int) -> void:
		var sid: String = str(GameClient.current_state.get("save_id", ""))
		if not sid.is_empty():
			GameClient.end_night(sid, p_idx)
	)
	screen_dialogue.add_child(dice_tray)

	# 2x2 Slottable Tactical Action Cards (y=818..1054)
	dlg_choices_grid = GridContainer.new()
	dlg_choices_grid.columns = 2
	dlg_choices_grid.position = Vector2(360, 818)
	dlg_choices_grid.add_theme_constant_override("h_separation", 24)
	dlg_choices_grid.add_theme_constant_override("v_separation", 14)
	screen_dialogue.add_child(dlg_choices_grid)

	# Lore Popover
	dlg_lore_popup = Panel.new()
	dlg_lore_popup.position = Vector2(1380, 200)
	dlg_lore_popup.size = Vector2(490, 178)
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
	dlg_lore_body.size = Vector2(450, 108)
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

	# Level-Up 3-Card Shuffled Perk Draft Modal
	dlg_perk_modal = Control.new()
	dlg_perk_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_perk_modal.visible = false
	screen_dialogue.add_child(dlg_perk_modal)

	var pshade := ColorRect.new()
	pshade.color = Color(0.03, 0.03, 0.06, 0.86)
	pshade.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_perk_modal.add_child(pshade)

	var pframe := Panel.new()
	pframe.position = Vector2(310, 220)
	pframe.size = Vector2(1300, 560)
	dlg_perk_modal.add_child(pframe)

	var ptitle := Label.new()
	ptitle.text = "level up - draft a chronicle perk"
	ptitle.position = Vector2(0, 28)
	ptitle.size = Vector2(1300, 48)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_override("font", font_alagard)
	ptitle.add_theme_font_size_override("font_size", 40)
	ptitle.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
	pframe.add_child(ptitle)

	dlg_perk_cards_box = HBoxContainer.new()
	dlg_perk_cards_box.position = Vector2(44, 108)
	dlg_perk_cards_box.size = Vector2(1212, 404)
	dlg_perk_cards_box.add_theme_constant_override("separation", 28)
	pframe.add_child(dlg_perk_cards_box)


func show_screen(screen_name: String) -> void:
	if screen_name != "loading" and _loading_tween != null:
		_loading_tween.kill()
		_loading_tween = null
		_pending_loading_cb = Callable()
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
			cutscene_overlay.cancel()
		elif screen_name == "cutscene":
			cutscene_overlay.visible = true
	if screen_name != "dialogue":
		if map_overlay != null:
			map_overlay.visible = false
		if rpg_modals != null:
			rpg_modals.visible = false
		if camp_shop_overlay != null:
			camp_shop_overlay.visible = false
		if dice_overlay != null:
			dice_overlay.cancel()


func _on_creator_chronicle(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary) -> void:
	_pending_chronicle_args = [player_name, dragon_name, class_id, mode, abilities]
	show_screen("cutscene")
	cutscene_overlay.play_prologue()


func _on_prologue_cutscene_done() -> void:
	if _pending_chronicle_args.size() == 5:
		var args: Array = _pending_chronicle_args
		_pending_chronicle_args = []
		_start_with_loading(str(args[0]), str(args[1]), str(args[2]), str(args[3]), args[4])
	elif not _pending_act_state.is_empty():
		var st: Dictionary = _pending_act_state
		_pending_act_state = {}
		_show_loading_then(func() -> void: _on_state_updated(st))


func _start_with_loading(player_name: String, dragon_name: String, class_id: String, mode: String, abilities: Dictionary) -> void:
	_show_loading_then(func() -> void:
		GameClient.create_save(player_name, dragon_name, class_id, mode, abilities)
	)


func _show_loading_then(on_done: Callable) -> void:
	if _loading_tween != null:
		_loading_tween.kill()
		_loading_tween = null
	_pending_loading_cb = on_done
	var pick: Dictionary = LOADING_SCREENS[randi() % LOADING_SCREENS.size()]
	loading_bg.texture = _load_tex(str(pick["file"]))
	loading_bg.scale = Vector2.ONE
	loading_title_lbl.text = str(pick.get("title", "")).to_lower()
	loading_tip_lbl.text = str(pick["tip"]).to_lower()
	loading_fill_clip.size.x = 0.0
	show_screen("loading")
	AudioManager.play_music("02_loading_screen", 0.8)

	_loading_tween = create_tween().set_parallel(true)
	_loading_tween.tween_property(loading_bg, "scale", Vector2(1.045, 1.045), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_loading_tween.tween_property(loading_fill_clip, "size:x", 368.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_loading_tween.chain().tween_callback(_finish_loading_immediately)


func _finish_loading_immediately() -> void:
	if _loading_tween != null:
		_loading_tween.kill()
		_loading_tween = null
	var cb: Callable = _pending_loading_cb
	_pending_loading_cb = Callable()
	if cb.is_valid():
		cb.call()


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
		var off := Vector2(roundf(randf_range(-intensity, intensity) * decay), roundf(randf_range(-intensity * 0.65, intensity * 0.65) * decay))
		tw.tween_property(screen_dialogue, "position", off, duration / float(steps))
	tw.tween_property(screen_dialogue, "position", Vector2.ZERO, 0.03)


func _animate_portrait(spk_id: String, expr: String) -> void:
	var base_pos := Vector2(680, 138)
	if _portrait_tween != null and _portrait_tween.is_running():
		_portrait_tween.kill()
	dlg_portrait.scale = Vector2.ONE
	if spk_id != _last_speaker_id:
		dlg_portrait.position = base_pos + Vector2(32, 12)
		dlg_portrait.modulate.a = 0.0
		_portrait_tween = create_tween().set_parallel(true)
		_portrait_tween.tween_property(dlg_portrait, "position", base_pos, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_portrait_tween.tween_property(dlg_portrait, "modulate:a", 1.0, 0.18)
	elif expr != _last_expression:
		_portrait_tween = create_tween()
		_portrait_tween.tween_property(dlg_portrait, "scale", Vector2(1.03, 1.03), 0.07)
		_portrait_tween.tween_property(dlg_portrait, "scale", Vector2.ONE, 0.13)
	_last_speaker_id = spk_id
	_last_expression = expr


static func _as_dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func _as_array(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []


func _sync_portrait_shadow(tex: Texture2D) -> void:
	if tex == null:
		dlg_portrait_shadow.visible = false
		return
	dlg_portrait_shadow.visible = true
	var box_pos := Vector2(680, 138)
	var box_sz := Vector2(560, 316)
	var tsz := tex.get_size()
	if tsz.x <= 0.0 or tsz.y <= 0.0:
		dlg_portrait_shadow.position = box_pos + Vector2(10, 10)
		dlg_portrait_shadow.size = box_sz
		return
	var scale_f := minf(box_sz.x / tsz.x, box_sz.y / tsz.y)
	var rendered_sz := tsz * scale_f
	var rendered_pos := box_pos + (box_sz - rendered_sz) * 0.5
	dlg_portrait_shadow.position = rendered_pos + Vector2(10, 10)
	dlg_portrait_shadow.size = rendered_sz


func _on_state_updated(state: Dictionary) -> void:
	var node: Dictionary = _as_dict(state.get("current_node"))
	if node.is_empty():
		return

	# Trigger Act II-IV 28-frame Voiced Cutscenes cleanly on Act transition (opening night only)!
	var cur_act: int = int(state.get("current_act", node.get("act", 1)))
	var cur_day: int = int(state.get("day", 1))
	var act_start_day: int = (cur_act - 1) * 4 + 1
	var flags_d: Dictionary = _as_dict(state.get("flags"))
	var used_tonight: Array = _as_array(state.get("used_slots_tonight"))
	var st_sid: String = str(state.get("save_id", ""))
	if cur_act >= 2 and cur_act <= 4 and cur_day == act_start_day and used_tonight.is_empty() and str(state.get("status", "active")) == "active":
		var act_cid: String = "act%d" % cur_act
		var seen_key: String = "%s:%s" % [st_sid, act_cid]
		var flag_key: String = "seen_cutscene_%s" % act_cid
		if not _seen_act_cutscenes.has(seen_key) and not bool(flags_d.get(flag_key, false)):
			_seen_act_cutscenes[seen_key] = true
			flags_d[flag_key] = true
			state["flags"] = flags_d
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
	dlg_hud_day_lbl.text = "n%d/16" % int(state.get("day", 1))

	var tw_dict: Dictionary = _as_dict(node.get("twist"))
	if not tw_dict.is_empty():
		dlg_twist_chip.visible = true
		dlg_twist_lbl.text = str(tw_dict.get("name", "")).to_lower()
		dlg_twist_chip.tooltip_text = str(tw_dict.get("desc", "")).to_lower()
		var tw_ico_rel: String = str(tw_dict.get("icon", ""))
		if not tw_ico_rel.is_empty():
			dlg_twist_ico.texture = _load_tex("res://assets/" + tw_ico_rel)
	else:
		dlg_twist_chip.visible = false

	var statuses: Array = _as_array(player.get("statuses"))
	dlg_status_lbl.visible = statuses.has("status_hollowed")

	var clocks: Dictionary = _as_dict(state.get("clocks"))
	var m_clk: int = int(clocks.get("morgana_forgetting", 0))
	dlg_clock_lbl.text = "morgana lost" if bool(_as_dict(state.get("flags")).get("morgana_lost", false)) else ("morgana %d/6" % m_clk)
	dlg_clock_lbl.add_theme_color_override("font_color", Color(0.98, 0.36, 0.36) if m_clk >= 4 else (Color(0.96, 0.78, 0.44) if m_clk >= 2 else Color(0.84, 0.78, 0.68)))

	var is_active: bool = (str(state.get("status", "active")) == "active")
	# District Rule + Live Armor / Ward Header inside Dialogue Box (hidden on Victory/Defeat endings)
	var dist_id: String = str(state.get("current_district", "hearth_tavern"))
	var dist_meta: Dictionary = PoskiCatalog.DISTRICTS.get(dist_id, {})
	if is_active:
		var rule_parts: PackedStringArray = [str(dist_meta.get("rule_title", "")).to_lower()]
		var arm: int = int(state.get("temp_armor", 0))
		if arm > 0:
			rule_parts.append("armor +%d" % arm)
		if bool(state.get("temp_ward", false)):
			rule_parts.append("ward active")
		dlg_rule_lbl.text = "  |  ".join(rule_parts)
		dlg_rule_lbl.tooltip_text = str(dist_meta.get("rule_desc", "")).to_lower()
		dlg_rule_lbl.visible = true
	else:
		dlg_rule_lbl.visible = false
	dlg_choices_grid.position.y = 818.0 if is_active else 748.0

	# Background, Reverb, Character Theme Crossfade (Layer 1)
	var bg_rel: String = str(node.get("background", "backgrounds/1080p/02_hearth_tavern.png"))
	dlg_bg.texture = _load_tex("res://assets/" + bg_rel)
	AudioManager.set_reverb_zone(dist_id)
	var spk_id: String = str(node.get("speaker_id", "feathered_armor"))
	AudioManager.play_character_theme(spk_id, str(node.get("music_state", "04_gothic_exploration")), 1.6)

	# Dual-Track Boss Showdown HUD
	var boss_duel: Dictionary = _as_dict(node.get("boss_duel"))
	if not boss_duel.is_empty():
		var brk_cur: float = float(boss_duel.get("break_progress", 0))
		var brk_max: float = maxf(1.0, float(boss_duel.get("break_max", 7)))
		var tru_cur: float = float(boss_duel.get("truth_progress", 0))
		var tru_max: float = maxf(1.0, float(boss_duel.get("truth_max", 5)))
		dlg_boss_bar.visible = true
		dlg_boss_truth_bar.visible = true
		dlg_boss_name_lbl.text = "break: %d/%d  (r%d - %s)" % [int(brk_cur), int(brk_max), int(boss_duel.get("round_num", 1)), str(boss_duel.get("boss_name", "boss")).split(",")[0].to_lower()]
		dlg_boss_fill_clip.size.x = 580.0 * clampf(brk_cur / brk_max, 0.0, 1.0)
		dlg_boss_truth_lbl.text = "truth / redeem: %d/%d" % [int(tru_cur), int(tru_max)]
		dlg_boss_truth_clip.size.x = 580.0 * clampf(tru_cur / tru_max, 0.0, 1.0)
		dlg_boss_intent_lbl.text = ("intents: " + str(boss_duel.get("intent_desc", ""))).to_lower()
		dlg_boss_intent_lbl.visible = true
		dlg_atmo_mat.set_shader_parameter("tension", 0.65)
	else:
		dlg_boss_bar.visible = false
		dlg_boss_truth_bar.visible = false
		dlg_boss_intent_lbl.visible = false
		dlg_atmo_mat.set_shader_parameter("tension", 0.0)

	# Portrait + Particle Theme
	var expr: String = str(node.get("expression", "calm"))
	var portrait_tex: Texture2D = _load_tex("res://assets/portraits/%s/framed/%s.png" % [spk_id, expr])
	if portrait_tex == null:
		portrait_tex = _load_tex("res://assets/portraits/%s/framed/calm.png" % spk_id)
	dlg_portrait.texture = portrait_tex
	_sync_portrait_shadow(portrait_tex)
	var char_meta: Dictionary = PoskiCatalog.CHARACTERS.get(spk_id, {})
	var p_col: Color = PARTICLE_THEMES.get(str(char_meta.get("particle", "amber")), PARTICLE_THEMES["amber"])
	dlg_portrait_mat.set_shader_parameter("particle_color", p_col)
	dlg_atmo_mat.set_shader_parameter("ember_color", p_col)

	# Companion Interjection
	if _interject_tween != null:
		_interject_tween.kill()
		_interject_tween = null
	var ij: Dictionary = _as_dict(node.get("companion_interjection"))
	if not ij.is_empty():
		var c_id: String = str(ij.get("character_id", "feathered_armor"))
		var ij_tex: Texture2D = _load_tex("res://assets/portraits/%s/framed/calm.png" % c_id)
		dlg_interject_portrait.texture = ij_tex
		dlg_interject_lbl.text = ("%s:\n\"%s\"" % [str(ij.get("name", "ally")), str(ij.get("line", ""))]).to_lower()
		dlg_interject_card.visible = true
		dlg_interject_card.position.x = 36.0
	else:
		dlg_interject_card.visible = false

	# Last Outcome Pill + Subtle VFX Burst (hidden on Victory/Defeat endings!)
	var lo: Dictionary = _as_dict(state.get("last_outcome"))
	if is_active and not lo.is_empty():
		var tier_s: String = str(lo.get("tier", "partial"))
		var col: Color = Color(0.55, 0.96, 0.66) if tier_s == "breakthrough" else (Color(0.96, 0.44, 0.40) if tier_s == "complication" else Color(0.98, 0.84, 0.44))
		dlg_roll_lbl.add_theme_color_override("font_color", col)
		dlg_roll_lbl.text = ("die %d (eff %d) -> %s" % [int(lo.get("raw_die", 1)), int(lo.get("effective", 1)), str(lo.get("summary", ""))]).to_lower()
		dlg_roll_lbl.visible = true
		dice_overlay.play_outcome_burst(tier_s, int(lo.get("raw_die", 1)))
	else:
		dlg_roll_lbl.visible = false

	# Dialogue reveal + Layer 2 Character Musical Entrance Motif ONLY when node/speaker changes!
	var node_id: String = str(node.get("id", ""))
	if node_id != _last_node_id:
		_last_node_id = node_id
		_cur_speaker_id = spk_id
		_cur_expr = expr
		dlg_speaker_lbl.text = str(node.get("speaker_name", "morgana")).to_lower()
		_animate_portrait(spk_id, expr)
		var nar_s: String = str(node.get("narration", "") if node.get("narration") != null else "").strip_edges()
		var speech_s: String = str(node.get("text", "")).strip_edges()
		_full_text = (("%s\n\"%s\"" % [nar_s, speech_s]) if not nar_s.is_empty() else speech_s).to_lower()
		_keywords = _as_array(node.get("keywords"))
		_reveal_progress = 0.0
		_reveal_pause = 0.0
		_last_shown = 0
		_reveal_done = false
		dlg_continue_icon.visible = false
		VoiceClient.speak(spk_id, speech_s, expr)

	# Refresh Fate Dice Tray, Action Cards (with Deterministic Hover Preview), Perk Modal, and Open Modals
	dice_tray.refresh(state)
	_rebuild_action_cards(state)
	_refresh_perk_modal(state)

	if rpg_modals.visible:
		rpg_modals.refresh_if_open(state, GameClient.catalog)
	if camp_shop_overlay.visible:
		camp_shop_overlay.refresh_if_open(state, GameClient.catalog)


func _rebuild_action_cards(state: Dictionary) -> void:
	for child in dlg_choices_grid.get_children():
		child.queue_free()

	var node: Dictionary = _as_dict(state.get("current_node"))
	var choices: Array = _as_array(node.get("choices"))
	var pool: Array = _as_array(state.get("dice_pool"))
	var sel_idx: int = dice_tray.get_selected_die_idx()
	var sel_die: Dictionary = pool[sel_idx] if (sel_idx >= 0 and sel_idx < pool.size() and not bool(pool[sel_idx].get("spent", false))) else {}
	var sid: String = str(state.get("save_id", ""))

	for ch_raw in choices:
		if typeof(ch_raw) != TYPE_DICTIONARY:
			continue
		var ch: Dictionary = ch_raw
		var cid: String = str(ch.get("id", ""))
		var skind: String = str(ch.get("slot_kind", "standard"))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(588, 106)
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

		# Skill / Action Icon
		var sk: String = str(ch.get("skill", "") if ch.get("skill") != null else "")
		var ico_path: String = "res://assets/ui/icons_extra/utility/icon_dialogue_log.png"
		if not sk.is_empty():
			var try_p: String = "res://assets/ui/icons_extra/skills/skill_%s.png" % sk.to_lower()
			ico_path = try_p if _load_tex(try_p) != null else "res://assets/ui/rpg_systems/d20_duel/d20_normal.png"
		elif skind == "low_die":
			ico_path = "res://assets/ui/rpg_systems/d20_duel/d20_normal.png"
		var ico := TextureRect.new()
		ico.texture = _load_tex(ico_path)
		ico.custom_minimum_size = Vector2(46, 46)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)

		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vbox.add_theme_constant_override("separation", 3)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(vbox)

		var title_l := Label.new()
		title_l.text = str(ch.get("text", "")).to_lower()
		title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_l.add_theme_font_override("font", font_alagard)
		title_l.add_theme_font_size_override("font_size", 20)
		title_l.add_theme_color_override("font_color", Color(0.96, 0.90, 0.80))
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(title_l)

		# Live Deterministic Outcome Preview for Selected Die (NO % gambling!)
		var preview_l := Label.new()
		preview_l.add_theme_font_override("font", font_alagard)
		preview_l.add_theme_font_size_override("font_size", 16)
		preview_l.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if skind == "meta":
			preview_l.text = "chronicle action"
			preview_l.add_theme_color_override("font_color", Color(0.96, 0.82, 0.44))
			vbox.add_child(preview_l)
			btn.pressed.connect(func() -> void:
				if cid == "__RESTART_NEW__":
					VoiceClient.stop()
					show_screen("creator")
					AudioManager.play_music("01_starting_screen", 1.0)
				elif cid == "__RETURN_TITLE__":
					VoiceClient.stop()
					show_screen("title")
					AudioManager.play_music("01_starting_screen", 1.0)
			)
		else:
			var badge_txt: String = str(ch.get("badge", "")).to_lower()
			if bool(ch.get("used_tonight", false)):
				btn.disabled = true
				btn.modulate = Color(0.90, 0.94, 0.90, 0.96)
				title_l.add_theme_color_override("font_color", Color(0.66, 0.72, 0.66))
				preview_l.text = ("completed tonight  |  " + badge_txt) if not badge_txt.is_empty() else "completed tonight"
				preview_l.add_theme_color_override("font_color", Color(0.58, 0.88, 0.64))
			elif sel_die.is_empty():
				btn.disabled = true
				btn.modulate = Color(0.90, 0.90, 0.94, 0.96)
				title_l.add_theme_color_override("font_color", Color(0.70, 0.68, 0.64))
				preview_l.text = "no dice left - click end night  |  " + badge_txt
				preview_l.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
			else:
				var ev: Dictionary = DicePool.evaluate_slot(sel_die, ch, state)
				if not bool(ev.get("valid", false)):
					btn.disabled = true
					btn.modulate = Color(0.95, 0.88, 0.88, 0.96)
					title_l.add_theme_color_override("font_color", Color(0.74, 0.68, 0.64))
					preview_l.text = ("%s  |  %s" % [str(ev.get("reason", "blocked")), badge_txt]).to_lower()
					preview_l.add_theme_color_override("font_color", Color(0.96, 0.50, 0.46))
				else:
					var tier: String = str(ev["tier"])
					var tcol: Color = Color(0.48, 0.96, 0.62) if tier == "breakthrough" else (Color(0.98, 0.84, 0.40) if tier == "partial" else Color(0.96, 0.46, 0.40))
					var sk_b: int = int(ev.get("skill_bonus", 0))
					var mod_s: String = (" (%+d)" % sk_b) if sk_b != 0 else ""
					preview_l.text = ("die %d%s = %d -> %s" % [int(sel_die["value"]), mod_s, int(ev["effective_value"]), str(ev["summary"])]).to_lower()
					preview_l.add_theme_color_override("font_color", tcol)
					var cap_cid: String = cid
					var cap_sel: int = sel_idx
					btn.pressed.connect(func() -> void:
						AudioManager.play_sfx("dice", 0.06)
						GameClient.allocate_die(sid, cap_sel, cap_cid)
					)
			vbox.add_child(preview_l)

			if not badge_txt.is_empty():
				var badge_l := Label.new()
				badge_l.text = badge_txt
				badge_l.custom_minimum_size = Vector2(96, 0)
				badge_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				badge_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				badge_l.clip_text = true
				badge_l.add_theme_font_override("font", font_alagard)
				badge_l.add_theme_font_size_override("font_size", 17)
				badge_l.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
				badge_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
				hb.add_child(badge_l)

		dlg_choices_grid.add_child(btn)


func _refresh_perk_modal(state: Dictionary) -> void:
	var player: Dictionary = _as_dict(state.get("player"))
	var pending: Array = _as_array(player.get("pending_perk_choices"))
	if pending.is_empty() or str(state.get("status", "active")) != "active":
		dlg_perk_modal.visible = false
		return
	for c in dlg_perk_cards_box.get_children():
		c.queue_free()
	var sid: String = str(state.get("save_id", ""))
	for pid_raw in pending:
		var pid: String = str(pid_raw)
		var pmeta: Dictionary = PoskiCatalog.PERKS.get(pid, {})
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 22
		vb.offset_right = -22
		vb.offset_top = 28
		vb.offset_bottom = -28
		vb.add_theme_constant_override("separation", 18)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vb)

		var nm := Label.new()
		nm.text = str(pmeta.get("name", pid)).to_lower()
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_override("font", font_alagard)
		nm.add_theme_font_size_override("font_size", 30)
		nm.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nm)

		var desc := Label.new()
		desc.text = str(pmeta.get("desc", "")).to_lower()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_override("font", font_alagard)
		desc.add_theme_font_size_override("font_size", 23)
		desc.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(desc)

		var cta := Label.new()
		cta.text = "[ select perk ]"
		cta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cta.add_theme_font_override("font", font_alagard)
		cta.add_theme_font_size_override("font_size", 22)
		cta.add_theme_color_override("font_color", Color(0.55, 0.94, 0.66))
		cta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(cta)

		var cap_pid: String = pid
		card.pressed.connect(func() -> void:
			AudioManager.play_sfx("nat20", 0.04)
			dlg_perk_modal.visible = false
			GameClient.pick_perk(sid, cap_pid)
		)
		dlg_perk_cards_box.add_child(card)
	dlg_perk_modal.visible = true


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
	ico.custom_minimum_size = Vector2(36, 36)
	chip.add_child(ico)
	var val_lbl := _make_hud_text(init_val, col, 23)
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


func _on_request_failed(msg: String) -> void:
	_spawn_toast(msg, Color(0.96, 0.36, 0.36))


func _emit_delta_toasts(state: Dictionary) -> void:
	var sid: String = str(state.get("save_id", ""))
	var is_new_save: bool = (sid != _prev_save_id)
	if is_new_save:
		_prev_save_id = sid
		_prev_gold = -1
		_prev_hp = -1
		_prev_resolve = -1
		_prev_level = -1
		_prev_inventory.clear()
		_prev_party.clear()
		_last_node_id = ""
	var player: Dictionary = _as_dict(state.get("player"))
	var cur_hp: int = int(player.get("hp", 24))
	var cur_res: int = int(player.get("resolve", 30))
	var cur_lv: int = int(player.get("level", 1))
	var cur_gold: int = int(player.get("gold", 0))

	if _prev_level >= 0 and cur_lv > _prev_level:
		_spawn_toast("level up! lv %d" % cur_lv, Color(1.0, 0.86, 0.36))
	_prev_level = cur_lv
	if _prev_hp >= 0 and cur_hp != _prev_hp:
		var dhp: int = cur_hp - _prev_hp
		_spawn_toast("%+d hp" % dhp, Color(0.45, 0.96, 0.60) if dhp > 0 else Color(0.96, 0.34, 0.34))
	_prev_hp = cur_hp
	if _prev_resolve >= 0 and cur_res != _prev_resolve:
		var dres: int = cur_res - _prev_resolve
		_spawn_toast("%+d resolve" % dres, Color(0.68, 0.62, 0.98) if dres > 0 else Color(0.96, 0.42, 0.52))
	_prev_resolve = cur_res
	if _prev_gold >= 0 and cur_gold != _prev_gold:
		var dg: int = cur_gold - _prev_gold
		_spawn_toast("%+d gold" % dg, Color(1.0, 0.86, 0.36) if dg > 0 else Color(0.95, 0.42, 0.42))
	_prev_gold = cur_gold

	var inv: Array = _as_array(state.get("inventory"))
	if not is_new_save:
		for iid_raw in inv:
			var iid: String = str(iid_raw)
			if not _prev_inventory.has(iid):
				_spawn_toast("+ %s" % str(PoskiCatalog.ITEMS.get(iid, {}).get("name", iid)), Color(0.96, 0.82, 0.48))
	_prev_inventory = inv.duplicate()

	var party: Array = _as_array(state.get("party"))
	if not is_new_save:
		for cid_raw in party:
			var cid: String = str(cid_raw)
			if not _prev_party.has(cid):
				_spawn_toast("%s joined party!" % PoskiCatalog.get_character_name(cid), Color(0.50, 0.96, 0.65))
	_prev_party = party.duplicate()


func _spawn_toast(msg: String, col: Color) -> void:
	while _toast_box.get_child_count() >= 3:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()
	var pill := Panel.new()
	pill.custom_minimum_size = Vector2(360, 44)
	pill.modulate.a = 0.0
	var lbl := Label.new()
	lbl.text = msg.to_lower()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", font_alagard)
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", col)
	pill.add_child(lbl)
	_toast_box.add_child(pill)
	var tw := pill.create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.16)
	tw.tween_interval(1.3)
	tw.tween_property(pill, "modulate:a", 0.0, 0.30)
	tw.tween_callback(pill.queue_free)
