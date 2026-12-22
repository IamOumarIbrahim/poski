extends Control

## POSKI — Pure Tactical Portrait-Combat Dice-Allocation Roguelite (Standalone Native Godot 4.8).
## Clean Screen Router: Title -> 25-Hero Squad Select ->
## Skippable Painterly Act Cards -> 3x7 Parchment Node Map -> 1920x1080 Portrait-Combat Arena ->
## Die-Forge / Relic Vault / Hearth Tavern / Curio / Victory & Endless Loop + Cutscene Gallery!

const ALAGARD_PATH := "res://assets/fonts/alagard/alagard.ttf"
const LIVING_SHADER_PATH := "res://shaders/living_portrait.gdshader"
const ATMO_SHADER_PATH := "res://shaders/atmosphere_overlay.gdshader"
const CURSOR_ARROW_PATH := "res://assets/ui/cursor_poski_arrow.png"
const CURSOR_HAND_PATH := "res://assets/ui/cursor_poski_hand.png"
const CURSOR_HOTSPOT := Vector2(1, 1)

const SquadSelectOverlay := preload("res://scripts/SquadSelectOverlay.gd")
const NodeMapOverlay := preload("res://scripts/NodeMapOverlay.gd")
const CombatArenaView := preload("res://scripts/CombatArenaView.gd")
const RewardDraftOverlay := preload("res://scripts/RewardDraftOverlay.gd")
const SaveSlotsOverlay := preload("res://scripts/SaveSlotsOverlay.gd")
const SettingsOverlay := preload("res://scripts/SettingsOverlay.gd")
const TutorialOverlay := preload("res://scripts/TutorialOverlay.gd")

var font_alagard: Font
var living_shader: Shader
var atmo_shader: Shader
var _tex_cache: Dictionary = {}

var screen_title: Control
var screen_loading: Control
var loading_bg: TextureRect
var loading_title_lbl: Label
var loading_fill_clip: Control
var _loading_tween: Tween
var _pending_loading_cb: Callable = Callable()

var squad_overlay: SquadSelectOverlay
var map_overlay: NodeMapOverlay
var combat_view: CombatArenaView
var reward_overlay: RewardDraftOverlay
var saves_overlay: SaveSlotsOverlay
var settings_overlay: SettingsOverlay
var tutorial_overlay: TutorialOverlay
var _toast_box: VBoxContainer

var current_screen: String = "title"
var _last_loading_idx: int = -1
var _last_narrator_key: String = ""
var _pre_fullscreen_mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
var _fullscreen_enabled: bool = false
var _is_defeat_screen: bool = false


func _ready() -> void:
	font_alagard = _load_font(ALAGARD_PATH)
	living_shader = load(LIVING_SHADER_PATH)
	atmo_shader = load(ATMO_SHADER_PATH)
	_apply_gothic_theme()
	_apply_custom_cursors()

	_build_title_screen()
	_build_loading_screen()

	squad_overlay = SquadSelectOverlay.new()
	squad_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	squad_overlay.back_requested.connect(func() -> void: show_screen("title"))
	squad_overlay.help_requested.connect(func() -> void:
		tutorial_overlay.open_tutorial(0)
		_sync_music_muffle()
	)
	squad_overlay.start_run_requested.connect(_on_start_run_requested)
	add_child(squad_overlay)

	map_overlay = NodeMapOverlay.new()
	map_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	map_overlay.node_selected.connect(func(nid: String) -> void:
		var rid: String = str(GameClient.current_state.get("run_id", ""))
		if rid.is_empty():
			return
		var nd: Dictionary = RunMapEngine.find_node(GameClient.current_state.get("act_map", {}), nid)
		if str(nd.get("type", "")) == "boss":
			_run_with_loading(func() -> void: GameClient.enter_node(rid, nid))
		else:
			GameClient.enter_node(rid, nid)
	)
	map_overlay.settings_requested.connect(func() -> void:
		settings_overlay.visible = true
		_sync_music_muffle()
	)
	map_overlay.help_requested.connect(func() -> void:
		tutorial_overlay.open_tutorial(0)
		_sync_music_muffle()
	)
	map_overlay.title_requested.connect(func() -> void: show_screen("title"))
	add_child(map_overlay)

	combat_view = CombatArenaView.new()
	combat_view.setup(font_alagard, Callable(self, "_load_tex"), living_shader, atmo_shader)
	combat_view.toggle_lock_requested.connect(func(hi: int) -> void:
		GameClient.combat_toggle_lock(str(GameClient.current_state.get("run_id", "")), hi)
	)
	combat_view.reroll_requested.connect(func() -> void:
		GameClient.combat_reroll(str(GameClient.current_state.get("run_id", "")))
	)
	combat_view.allocate_requested.connect(func(hi: int, tside: String, tidx: int) -> void:
		GameClient.combat_allocate(str(GameClient.current_state.get("run_id", "")), hi, tside, tidx)
	)
	combat_view.undo_requested.connect(func() -> void:
		GameClient.combat_undo(str(GameClient.current_state.get("run_id", "")))
	)
	combat_view.end_turn_requested.connect(func() -> void:
		GameClient.combat_end_turn(str(GameClient.current_state.get("run_id", "")))
	)
	combat_view.use_tincture_requested.connect(func(slot_idx: int) -> void:
		GameClient.combat_use_tincture(str(GameClient.current_state.get("run_id", "")), slot_idx)
	)
	combat_view.settings_requested.connect(func() -> void:
		settings_overlay.visible = true
		_sync_music_muffle()
	)
	combat_view.help_requested.connect(func() -> void:
		tutorial_overlay.open_tutorial(0)
		_sync_music_muffle()
	)
	add_child(combat_view)

	reward_overlay = RewardDraftOverlay.new()
	reward_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	reward_overlay.forge_selected.connect(func(oi: int, hi: int, si: int) -> void:
		GameClient.claim_forge_face(str(GameClient.current_state.get("run_id", "")), oi, hi, si)
	)
	reward_overlay.relic_selected.connect(func(rel_id: String) -> void:
		GameClient.claim_relic(str(GameClient.current_state.get("run_id", "")), rel_id)
	)
	reward_overlay.tincture_selected.connect(func(tid: String) -> void:
		GameClient.buy_tincture(str(GameClient.current_state.get("run_id", "")), tid)
	)
	reward_overlay.skip_or_gold_requested.connect(func() -> void:
		GameClient.claim_bonus_gold_or_skip(str(GameClient.current_state.get("run_id", "")))
	)
	reward_overlay.tavern_requested.connect(func(act_s: String, hi: int, ri: int) -> void:
		GameClient.tavern_action(str(GameClient.current_state.get("run_id", "")), act_s, hi, ri)
	)
	reward_overlay.curio_requested.connect(func(cid: String) -> void:
		GameClient.resolve_curio(str(GameClient.current_state.get("run_id", "")), cid)
	)
	reward_overlay.boss_advance_requested.connect(func(endless: bool) -> void:
		var rid: String = str(GameClient.current_state.get("run_id", ""))
		if rid.is_empty():
			return
		if endless:
			_run_with_loading(func() -> void: GameClient.advance_after_boss(rid, endless))
		else:
			GameClient.advance_after_boss(rid, endless)
	)
	reward_overlay.reroll_offers_requested.connect(func() -> void:
		GameClient.reroll_draft_offers(str(GameClient.current_state.get("run_id", "")))
	)
	reward_overlay.return_title_requested.connect(func() -> void: show_screen("title"))
	add_child(reward_overlay)

	saves_overlay = SaveSlotsOverlay.new()
	saves_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	saves_overlay.back_requested.connect(func() -> void: show_screen("title"))
	saves_overlay.new_run_requested.connect(func() -> void:
		squad_overlay.open_picker(GameClient.profile)
		show_screen("squad")
	)
	saves_overlay.load_requested.connect(func(rid: String) -> void:
		_run_with_loading(func() -> void: GameClient.load_run(rid))
	)
	saves_overlay.duplicate_requested.connect(func(rid: String) -> void: GameClient.duplicate_run(rid))
	saves_overlay.delete_requested.connect(func(rid: String) -> void: GameClient.delete_run(rid))
	add_child(saves_overlay)

	settings_overlay = SettingsOverlay.new()
	settings_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	settings_overlay.load_audio_settings(GameClient.profile.get("audio", {}))
	settings_overlay.living_portraits_toggled.connect(func(on: bool) -> void: combat_view.set_living_portraits_enabled(on))
	settings_overlay.fullscreen_toggled.connect(func(on: bool) -> void: set_fullscreen(on, true))
	settings_overlay.audio_settings_changed.connect(func(cfg: Dictionary) -> void: GameClient.set_audio_settings(cfg))
	settings_overlay.close_requested.connect(func() -> void: _sync_music_muffle())
	set_fullscreen(bool(GameClient.profile.get("fullscreen", false)), false)
	add_child(settings_overlay)

	tutorial_overlay = TutorialOverlay.new()
	tutorial_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	tutorial_overlay.z_index = 80
	tutorial_overlay.close_requested.connect(func() -> void:
		tutorial_overlay.visible = false
		if current_screen == "tutorial":
			show_screen("title")
		_sync_music_muffle()
	)
	add_child(tutorial_overlay)

	_toast_box = VBoxContainer.new()
	_toast_box.position = Vector2(1388, 108)
	_toast_box.size = Vector2(460, 220)
	_toast_box.z_index = 40
	_toast_box.add_theme_constant_override("separation", 10)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)

	GameClient.run_updated.connect(_on_run_updated)
	GameClient.combat_events.connect(_on_combat_events)
	GameClient.saves_loaded.connect(func(runs: Array) -> void: saves_overlay.populate_runs(runs))
	GameClient.request_failed.connect(func(msg: String) -> void: _spawn_toast(msg, "negative"))
	GameClient.toast_feedback.connect(func(msg: String, tone: String) -> void: _spawn_toast(msg, tone))

	show_screen("title")
	AudioManager.play_music("01_starting_screen", 1.2)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_F11:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return _fullscreen_enabled
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func set_fullscreen(enabled: bool, persist: bool = true) -> bool:
	_fullscreen_enabled = enabled
	if DisplayServer.get_name() != "headless":
		var cur_mode := DisplayServer.window_get_mode()
		var currently_fs := (cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		if enabled and not currently_fs:
			_pre_fullscreen_mode = cur_mode if cur_mode == DisplayServer.WINDOW_MODE_MAXIMIZED else DisplayServer.WINDOW_MODE_WINDOWED
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not enabled and currently_fs:
			DisplayServer.window_set_mode(_pre_fullscreen_mode)
	if settings_overlay != null:
		settings_overlay.set_fullscreen(enabled)
	if persist:
		GameClient.set_fullscreen(enabled)
	return enabled


func toggle_fullscreen() -> bool:
	return set_fullscreen(not is_fullscreen(), true)


func _unhandled_input(event: InputEvent) -> void:
	if current_screen == "loading":
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)):
			get_viewport().set_input_as_handled()
			_finish_loading_immediately()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE:
			if tutorial_overlay.visible:
				tutorial_overlay.visible = false
				if current_screen == "tutorial":
					show_screen("title")
				_sync_music_muffle()
			elif settings_overlay.visible:
				settings_overlay.visible = false
				_sync_music_muffle()
			elif current_screen in ["title", "map", "combat"]:
				settings_overlay.visible = true
				_sync_music_muffle()


func _sync_music_muffle() -> void:
	var muffled: bool = (
		(settings_overlay != null and settings_overlay.visible)
		or (tutorial_overlay != null and tutorial_overlay.visible)
		or current_screen == "tutorial"
		or _is_defeat_screen
	)
	AudioManager.set_music_muffled(muffled)


func _build_title_screen() -> void:
	screen_title = Control.new()
	screen_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen_title)

	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = _load_tex("res://assets/poski_starting_screen.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_title.add_child(bg)

	var title_box := VBoxContainer.new()
	title_box.position = Vector2(1033, 444)
	title_box.size = Vector2(440, 486)
	title_box.add_theme_constant_override("separation", 12)
	screen_title.add_child(title_box)

	var b_new := _make_title_btn("new descent")
	b_new.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		squad_overlay.open_picker(GameClient.profile)
		show_screen("squad")
	)
	title_box.add_child(b_new)

	var b_load := _make_title_btn("saved runs")
	b_load.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		GameClient.fetch_runs()
		show_screen("saves")
	)
	title_box.add_child(b_load)

	var b_tut := _make_title_btn("how to play")
	b_tut.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		tutorial_overlay.open_tutorial(0)
		show_screen("tutorial")
	)
	title_box.add_child(b_tut)

	var b_set := _make_title_btn("settings")
	b_set.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		settings_overlay.visible = true
		_sync_music_muffle()
	)
	title_box.add_child(b_set)

	var b_quit := _make_title_btn("quit")
	b_quit.pressed.connect(func() -> void: get_tree().quit())
	title_box.add_child(b_quit)


func _build_loading_screen() -> void:
	screen_loading = Control.new()
	screen_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_loading.visible = false
	add_child(screen_loading)

	loading_bg = TextureRect.new()
	loading_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	loading_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_bg.pivot_offset = Vector2(960, 540)
	screen_loading.add_child(loading_bg)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.03, 0.03, 0.05, 0.84)
	bar_bg.position = Vector2(0, 910)
	bar_bg.size = Vector2(1920, 170)
	screen_loading.add_child(bar_bg)

	loading_title_lbl = Label.new()
	loading_title_lbl.add_theme_font_override("font", font_alagard)
	loading_title_lbl.add_theme_font_size_override("font_size", 36)
	loading_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	loading_title_lbl.position = Vector2(0, 926)
	loading_title_lbl.size = Vector2(1920, 44)
	loading_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen_loading.add_child(loading_title_lbl)

	var lframe := TextureRect.new()
	lframe.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lframe.stretch_mode = TextureRect.STRETCH_SCALE
	lframe.texture = _load_tex("res://assets/ui/loading_bar_frame.png")
	lframe.position = Vector2(760, 992)
	lframe.size = Vector2(400, 40)
	screen_loading.add_child(lframe)

	loading_fill_clip = Control.new()
	loading_fill_clip.clip_contents = true
	loading_fill_clip.position = Vector2(776, 1000)
	loading_fill_clip.size = Vector2(0, 24)
	screen_loading.add_child(loading_fill_clip)

	var lfill := TextureRect.new()
	lfill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lfill.stretch_mode = TextureRect.STRETCH_SCALE
	lfill.texture = _load_tex("res://assets/ui/loading_bar_fill.png")
	lfill.size = Vector2(368, 24)
	loading_fill_clip.add_child(lfill)


func show_screen(sname: String) -> void:
	if sname != "loading" and _loading_tween != null:
		_loading_tween.kill()
		_loading_tween = null
		_pending_loading_cb = Callable()
	current_screen = sname
	screen_title.visible = (sname == "title")
	screen_loading.visible = (sname == "loading")
	squad_overlay.visible = (sname == "squad")
	saves_overlay.visible = (sname == "saves")
	map_overlay.visible = (sname == "map")
	combat_view.visible = (sname == "combat")
	tutorial_overlay.visible = (sname == "tutorial")
	if sname != "map" and sname != "combat":
		reward_overlay.visible = false
	if sname == "title":
		_is_defeat_screen = false
		AudioManager.set_reverb_zone("default")
		AudioManager.play_ambience("menu_night", 1.8)
		AudioManager.play_music("01_starting_screen", 1.2)
	elif sname in ["squad", "saves", "tutorial"]:
		_is_defeat_screen = false
		if sname != "tutorial":
			AudioManager.set_reverb_zone("default")
		AudioManager.play_ambience("menu_night", 1.8)
		AudioManager.play_music("08_chill_menu", 1.4)
	_sync_music_muffle()


func _on_start_run_requested(hero_ids: Array, asc: int) -> void:
	_last_narrator_key = ""
	_run_with_loading(func() -> void:
		GameClient.create_run(hero_ids, asc)
	)


func _run_with_loading(on_done: Callable) -> void:
	_show_loading_then(on_done)


func _show_loading_then(on_done: Callable) -> void:
	if _loading_tween != null:
		_loading_tween.kill()
		_loading_tween = null
	_pending_loading_cb = on_done
	var pool: Array = RogueliteCatalog.LOADING_PAINTINGS
	var idx: int = randi() % pool.size()
	if pool.size() > 1 and idx == _last_loading_idx:
		idx = (idx + 1) % pool.size()
	_last_loading_idx = idx
	var pick: Dictionary = pool[idx]
	loading_bg.texture = _load_tex(str(pick["file"]))
	loading_bg.scale = Vector2.ONE
	loading_title_lbl.text = str(pick.get("title", "")).to_lower()
	loading_fill_clip.size.x = 0.0
	show_screen("loading")
	AudioManager.play_music("02_loading_screen", 0.7)

	_loading_tween = create_tween().set_parallel(true)
	_loading_tween.tween_property(loading_fill_clip, "size:x", 368.0, 3.0).set_trans(Tween.TRANS_SINE)
	_loading_tween.chain().tween_callback(_finish_loading_immediately)


func _finish_loading_immediately() -> void:
	if _loading_tween != null:
		_loading_tween.kill()
		_loading_tween = null
	var cb: Callable = _pending_loading_cb
	_pending_loading_cb = Callable()
	if cb.is_valid():
		cb.call()


func _on_run_updated(state: Dictionary) -> void:
	var st: String = str(state.get("status", "map"))
	var act: int = int(state.get("act", 1))

	if st == "combat":
		_is_defeat_screen = false
		show_screen("combat")
		reward_overlay.visible = false
		combat_view.refresh(state)
		var c: Dictionary = state.get("combat", {})
		var ntype: String = str(c.get("node_type", "skirmish"))
		var bg_f: String = str(c.get("bg_file", ""))
		AudioManager.set_reverb_for_context(act, st, ntype, bg_f)
		AudioManager.set_ambience_for_context(act, st, ntype, bg_f)
		var enemies_arr: Array = c.get("enemies", [])
		var has_revenge: bool = false
		for en_raw in enemies_arr:
			if typeof(en_raw) == TYPE_DICTIONARY and bool((en_raw as Dictionary).get("is_revenge_hero", false)):
				has_revenge = true
				break
		if ntype == "boss":
			AudioManager.play_music("06_boss_showdown", 1.2)
			var bkey: String = "boss_%s_%s_%d" % [str(state.get("run_id", "")), str(state.get("last_node_id", "")), act]
			if bkey != _last_narrator_key:
				_last_narrator_key = bkey
				var boss_pid: String = ""
				for en_raw in enemies_arr:
					if typeof(en_raw) == TYPE_DICTIONARY and bool((en_raw as Dictionary).get("is_boss", false)):
						boss_pid = str((en_raw as Dictionary).get("portrait_id", ""))
						break
				if boss_pid.is_empty() and not enemies_arr.is_empty() and typeof(enemies_arr[0]) == TYPE_DICTIONARY:
					boss_pid = str((enemies_arr[0] as Dictionary).get("portrait_id", ""))
				if not boss_pid.is_empty():
					AudioManager.play_character_motif(boss_pid)
		elif has_revenge:
			AudioManager.play_music("10_revenge_battle", 1.2)
		elif ntype == "elite":
			AudioManager.play_music("09_elite_battle", 1.2)
		else:
			var biome_act: int = ((act - 1) % 3) + 1
			AudioManager.play_music("04_gothic_exploration" if biome_act == 1 else ("05_mystery_tension" if biome_act == 2 else "07_tragedy_betrayal"), 1.2)
	elif st == "map":
		_is_defeat_screen = false
		show_screen("map")
		reward_overlay.visible = false
		map_overlay.refresh(state)
		AudioManager.set_reverb_for_context(act, "map")
		AudioManager.set_ambience_for_context(act, "map")
		AudioManager.play_music("08_chill_menu", 1.4)
	else:
		# reward | forge | vault | tavern | curio | act_victory | victory | defeat
		_is_defeat_screen = (st == "defeat")
		combat_view.clear_transient_fx()
		if current_screen != "combat" and current_screen != "map":
			show_screen("map")
		map_overlay.refresh(state)
		reward_overlay.refresh(state)
		AudioManager.set_reverb_for_context(act, st)
		AudioManager.set_ambience_for_context(act, st)
		_sync_music_muffle()
		var mkey: String = "%s_%s_%d_%s" % [str(state.get("run_id", "")), str(state.get("last_node_id", "")), act, st]
		if mkey != _last_narrator_key:
			_last_narrator_key = mkey
			match st:
				"reward", "victory", "act_victory":
					AudioManager.stop_voices()
					AudioManager.play_narrator("victory", true)
				"defeat":
					AudioManager.stop_voices()
					AudioManager.play_narrator("defeat", true)
		if st == "tavern":
			AudioManager.play_music("03_tavern_camp", 1.2)


func _pan_for_actor(actor_id: String) -> float:
	if actor_id.is_empty():
		return 0.0
	var combat: Dictionary = GameClient.current_state.get("combat", {})
	var heroes: Array = combat.get("heroes", [])
	for i in range(heroes.size()):
		if typeof(heroes[i]) == TYPE_DICTIONARY and str((heroes[i] as Dictionary).get("id", "")) == actor_id:
			return -0.78 + 0.14 * float(mini(i, 2))
	var enemies: Array = combat.get("enemies", [])
	for i in range(enemies.size()):
		if typeof(enemies[i]) == TYPE_DICTIONARY and str((enemies[i] as Dictionary).get("portrait_id", "")) == actor_id:
			return 0.50 + 0.14 * float(mini(i, 2))
	return 0.0


func _on_combat_events(events: Array) -> void:
	var action_delay: float = 0.0
	var combat_state: Dictionary = GameClient.current_state.get("combat", {})
	var is_boss_fight: bool = (str(combat_state.get("node_type", "")) == "boss")
	var combat_ended: bool = (str(combat_state.get("status", "active")) != "active")
	for ev_raw in events:
		if typeof(ev_raw) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = ev_raw
		var actor_id: String = str(ev.get("actor_id", ""))
		var pan: float = _pan_for_actor(actor_id)
		var is_death: bool = (str(ev.get("vocal", "")) == "death")
		var sfx: String = str(ev.get("sfx", ""))
		if not sfx.is_empty():
			var pitch_mult: float = 1.0
			var vol_db: float = 0.0
			var thud: float = 0.0
			if sfx in ["strike_heavy", "execute", "cleave"]:
				pitch_mult = 0.92
				vol_db = 1.5
				thud = 0.70
			if is_boss_fight and sfx in ["strike", "strike_heavy", "cleave", "execute", "ranged", "vampiric"]:
				pitch_mult = minf(pitch_mult, 0.93)
				vol_db = maxf(vol_db, 1.5)
				thud = maxf(thud, 0.75)
			AudioManager.play_sfx_delayed(sfx, action_delay, 0.05, pitch_mult, pan, vol_db)
			if thud > 0.0:
				AudioManager.play_sub_thud(thud, pan)
			action_delay = minf(0.42, action_delay + 0.07)
		if is_death:
			AudioManager.play_sub_thud(1.0, pan)

	if combat_ended:
		return

	# 1 spoken hero voiceline + 1 hit/death groan (on another actor) + combat effect SFX can play concurrently
	var speaker: Dictionary = AudioManager.pick_single_combat_speaker(events, null, AudioManager)
	var spoken_actor_id: String = ""
	if str(speaker.get("type", "")) == "hero":
		spoken_actor_id = str(speaker["actor_id"])
		AudioManager.play_hero_voice(spoken_actor_id, str(speaker["line"]), false, _pan_for_actor(spoken_actor_id))

	var vocal_pick: Dictionary = AudioManager.pick_combat_vocal_reaction(events, null, AudioManager, spoken_actor_id)
	if not vocal_pick.is_empty():
		var vaid: String = str(vocal_pick["actor_id"])
		AudioManager.play_vocal_reaction(vaid, str(vocal_pick["vocal"]), 0.09, false, _pan_for_actor(vaid))


func _spawn_toast(msg: String, tone: String = "positive") -> void:
	while _toast_box.get_child_count() >= 3:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()
	var border_col := Color(0.96, 0.80, 0.36, 0.98)
	var txt_col := Color(0.98, 0.90, 0.62)
	var ico_path := RogueliteCatalog.ui_icon_res("pin_curio", "ui/rpg_systems/map_factions/pin_location.png")
	if tone == "negative":
		border_col = Color(0.92, 0.28, 0.28, 0.98)
		txt_col = Color(1.0, 0.64, 0.60)
		ico_path = "res://assets/ui/icons_extra/status_stats/status_cursed.png"
	elif tone == "neutral":
		border_col = Color(0.62, 0.58, 0.50, 0.92)
		txt_col = Color(0.88, 0.85, 0.78)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(460, 56)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.09, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	sb.shadow_size = 12
	p.add_theme_stylebox_override("panel", sb)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 16)
	mg.add_theme_constant_override("margin_right", 16)
	mg.add_theme_constant_override("margin_top", 12)
	mg.add_theme_constant_override("margin_bottom", 12)
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(mg)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mg.add_child(hb)

	var ico := TextureRect.new()
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.custom_minimum_size = Vector2(28, 28)
	ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ico.texture = _load_tex(ico_path)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ico)

	var l := Label.new()
	l.add_theme_font_override("font", font_alagard)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", txt_col)
	l.text = msg.to_lower()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(l)

	_toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func _make_title_btn(txt: String) -> TextureButton:
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.texture_normal = _load_tex("res://assets/ui/buttons/btn_dark_lg_choice_420x68.png")
	b.texture_hover = _load_tex("res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png")
	b.texture_pressed = _load_tex("res://assets/ui/buttons/btn_light_gold_lg_choice_420x68.png")
	b.custom_minimum_size = Vector2(440, 58)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sh := ColorRect.new()
	sh.color = Color(0.0, 0.0, 0.0, 0.58)
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	sh.offset_left = 6
	sh.offset_top = 7
	sh.offset_right = 6
	sh.offset_bottom = 7
	sh.show_behind_parent = true
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sh)
	var l := Label.new()
	l.add_theme_font_override("font", font_alagard)
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77))
	l.text = txt.to_lower()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.mouse_entered.connect(func() -> void:
		AudioManager.play_sfx("hover", 0.05)
		l.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04))
	)
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", Color(0.95, 0.89, 0.77)))
	return b


func _apply_gothic_theme() -> void:
	var th := Theme.new()
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.05, 0.08, 0.94)
	panel_sb.border_color = Color(0.56, 0.45, 0.26, 0.90)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(6)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	panel_sb.shadow_size = 16
	panel_sb.shadow_offset = Vector2(0, 8)
	th.set_stylebox("panel", "Panel", panel_sb)
	if font_alagard != null:
		th.default_font = font_alagard
	theme = th


func _load_font(res_path: String) -> Font:
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var ff := FontFile.new()
		ff.load_dynamic_font(abs_p)
		return ff
	return ThemeDB.fallback_font


func _apply_custom_cursors() -> void:
	var arrow_tex := _load_tex(CURSOR_ARROW_PATH)
	var hand_tex := _load_tex(CURSOR_HAND_PATH)
	if DisplayServer.get_name() == "headless":
		return
	if arrow_tex != null:
		Input.set_custom_mouse_cursor(arrow_tex, Input.CURSOR_ARROW, CURSOR_HOTSPOT)
	if hand_tex != null:
		Input.set_custom_mouse_cursor(hand_tex, Input.CURSOR_POINTING_HAND, CURSOR_HOTSPOT)
		Input.set_custom_mouse_cursor(hand_tex, Input.CURSOR_HELP, CURSOR_HOTSPOT)


func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_tex_cache[res_path] = tex
			return tex
	return null
