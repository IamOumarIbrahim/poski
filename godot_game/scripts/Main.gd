extends Control

## POSKI — Pure Tactical Portrait-Combat Dice-Allocation Roguelite (Standalone Native Godot 4.8).
## Clean Screen Router: Title (+ Daily Eclipse Quick-Start) -> 25-Hero Squad Select ->
## Skippable Painterly Act Cards -> 3x7 Parchment Node Map -> 1920x1080 Portrait-Combat Arena ->
## Die-Forge / Relic Vault / Hearth Tavern / Curio / Victory & Endless Loop + Cutscene Gallery!

const ALAGARD_PATH := "res://assets/fonts/alagard/alagard.ttf"
const LIVING_SHADER_PATH := "res://shaders/living_portrait.gdshader"
const ATMO_SHADER_PATH := "res://shaders/atmosphere_overlay.gdshader"

const SquadSelectOverlay := preload("res://scripts/SquadSelectOverlay.gd")
const NodeMapOverlay := preload("res://scripts/NodeMapOverlay.gd")
const CombatArenaView := preload("res://scripts/CombatArenaView.gd")
const RewardDraftOverlay := preload("res://scripts/RewardDraftOverlay.gd")
const GalleryOverlay := preload("res://scripts/GalleryOverlay.gd")
const SaveSlotsOverlay := preload("res://scripts/SaveSlotsOverlay.gd")
const SettingsOverlay := preload("res://scripts/SettingsOverlay.gd")
const TutorialOverlay := preload("res://scripts/TutorialOverlay.gd")
const CutscenePlayerOverlay := preload("res://scripts/CutscenePlayerOverlay.gd")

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
var gallery_overlay: GalleryOverlay
var saves_overlay: SaveSlotsOverlay
var settings_overlay: SettingsOverlay
var tutorial_overlay: TutorialOverlay
var cutscene_overlay: CutscenePlayerOverlay
var _toast_box: VBoxContainer

var current_screen: String = "title"
var _last_act_seen: int = 0
var _last_loading_idx: int = -1
var _last_narrator_key: String = ""
var _cutscene_return_screen: String = "title"


func _ready() -> void:
	font_alagard = _load_font(ALAGARD_PATH)
	living_shader = load(LIVING_SHADER_PATH)
	atmo_shader = load(ATMO_SHADER_PATH)
	_apply_gothic_theme()

	_build_title_screen()
	_build_loading_screen()

	squad_overlay = SquadSelectOverlay.new()
	squad_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	squad_overlay.back_requested.connect(func() -> void: show_screen("title"))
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
	map_overlay.settings_requested.connect(func() -> void: settings_overlay.visible = true)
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
	combat_view.settings_requested.connect(func() -> void: settings_overlay.visible = true)
	add_child(combat_view)

	reward_overlay = RewardDraftOverlay.new()
	reward_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	reward_overlay.forge_selected.connect(func(oi: int, hi: int, si: int) -> void:
		GameClient.claim_forge_face(str(GameClient.current_state.get("run_id", "")), oi, hi, si)
	)
	reward_overlay.relic_selected.connect(func(rel_id: String) -> void:
		GameClient.claim_relic(str(GameClient.current_state.get("run_id", "")), rel_id)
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
		var next_act: int = int(GameClient.current_state.get("act", 1)) + 1
		var seen: Dictionary = GameClient.profile.get("seen_cutscenes", {})
		var will_play_cutscene: bool = (next_act >= 2 and next_act <= 4 and not bool(seen.get("act%d" % next_act, false)))
		if endless and not will_play_cutscene:
			_run_with_loading(func() -> void: GameClient.advance_after_boss(rid, endless))
		else:
			GameClient.advance_after_boss(rid, endless)
	)
	reward_overlay.return_title_requested.connect(func() -> void: show_screen("title"))
	add_child(reward_overlay)

	saves_overlay = SaveSlotsOverlay.new()
	saves_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	saves_overlay.back_requested.connect(func() -> void: show_screen("title"))
	saves_overlay.new_run_requested.connect(func() -> void:
		squad_overlay.open_picker(GameClient.profile, GameClient.get_daily_preview(), false)
		show_screen("squad")
	)
	saves_overlay.load_requested.connect(func(rid: String) -> void:
		var peek: Dictionary = GameClient.engine.store.load_run(rid)
		if not peek.is_empty():
			_last_act_seen = int(peek.get("act", 1))
		_run_with_loading(func() -> void: GameClient.load_run(rid))
	)
	saves_overlay.duplicate_requested.connect(func(rid: String) -> void: GameClient.duplicate_run(rid))
	saves_overlay.delete_requested.connect(func(rid: String) -> void: GameClient.delete_run(rid))
	add_child(saves_overlay)

	gallery_overlay = GalleryOverlay.new()
	gallery_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	gallery_overlay.close_requested.connect(func() -> void: show_screen("title"))
	gallery_overlay.play_cutscene_requested.connect(func(cid: String) -> void:
		_cutscene_return_screen = "gallery"
		show_screen("cutscene")
		cutscene_overlay.play_cutscene(cid)
	)
	add_child(gallery_overlay)

	settings_overlay = SettingsOverlay.new()
	settings_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	settings_overlay.set_fast_daily(bool(GameClient.profile.get("fast_daily_mode", false)))
	settings_overlay.load_audio_settings(GameClient.profile.get("audio", {}))
	settings_overlay.living_portraits_toggled.connect(func(on: bool) -> void: combat_view.set_living_portraits_enabled(on))
	settings_overlay.fast_daily_toggled.connect(func(on: bool) -> void: GameClient.set_fast_daily_mode(on))
	settings_overlay.audio_settings_changed.connect(func(cfg: Dictionary) -> void: GameClient.set_audio_settings(cfg))
	add_child(settings_overlay)

	tutorial_overlay = TutorialOverlay.new()
	tutorial_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	tutorial_overlay.close_requested.connect(func() -> void: show_screen("title"))
	add_child(tutorial_overlay)

	cutscene_overlay = CutscenePlayerOverlay.new()
	cutscene_overlay.setup(font_alagard, Callable(self, "_load_tex"))
	cutscene_overlay.cutscene_finished.connect(func() -> void:
		if _cutscene_return_screen == "gallery":
			gallery_overlay.open_gallery(GameClient.profile)
			show_screen("gallery")
		elif _cutscene_return_screen == "map":
			show_screen("map")
		else:
			show_screen("title")
	)
	add_child(cutscene_overlay)

	_toast_box = VBoxContainer.new()
	_toast_box.position = Vector2(1460, 86)
	_toast_box.size = Vector2(416, 180)
	_toast_box.add_theme_constant_override("separation", 8)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)

	GameClient.run_updated.connect(_on_run_updated)
	GameClient.combat_events.connect(_on_combat_events)
	GameClient.saves_loaded.connect(func(runs: Array) -> void: saves_overlay.populate_runs(runs))
	GameClient.request_failed.connect(func(msg: String) -> void: _spawn_toast(msg, Color(0.98, 0.44, 0.42)))
	GameClient.toast_feedback.connect(func(msg: String) -> void: _spawn_toast(msg, Color(0.96, 0.84, 0.44)))

	show_screen("title")
	AudioManager.play_music("01_starting_screen", 1.2)


func _unhandled_input(event: InputEvent) -> void:
	if current_screen == "loading":
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)):
			_finish_loading_immediately()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE:
			if settings_overlay.visible:
				settings_overlay.visible = false
			elif current_screen == "tutorial":
				show_screen("title")
			elif current_screen in ["title", "map", "combat"]:
				settings_overlay.visible = true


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
		squad_overlay.open_picker(GameClient.profile, GameClient.get_daily_preview(), false)
		show_screen("squad")
	)
	title_box.add_child(b_new)

	var b_daily := _make_title_btn("daily eclipse")
	b_daily.pressed.connect(func() -> void:
		AudioManager.play_sfx("dice", 0.05)
		squad_overlay.open_picker(GameClient.profile, GameClient.get_daily_preview(), true)
		show_screen("squad")
	)
	title_box.add_child(b_daily)

	var b_load := _make_title_btn("saved runs")
	b_load.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		GameClient.fetch_runs()
		show_screen("saves")
	)
	title_box.add_child(b_load)

	var b_gal := _make_title_btn("gallery")
	b_gal.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		GameClient.refresh_meta()
		gallery_overlay.open_gallery(GameClient.profile)
		show_screen("gallery")
	)
	title_box.add_child(b_gal)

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
	gallery_overlay.visible = (sname == "gallery")
	tutorial_overlay.visible = (sname == "tutorial")
	if sname != "map" and sname != "combat":
		reward_overlay.visible = false
	if cutscene_overlay != null:
		if sname != "cutscene" and cutscene_overlay.visible:
			cutscene_overlay.cancel()
		elif sname == "cutscene":
			cutscene_overlay.visible = true
	if sname == "title":
		AudioManager.play_music("01_starting_screen", 1.2)
	elif sname in ["squad", "saves", "gallery", "tutorial"]:
		AudioManager.play_music("08_chill_menu", 1.4)


func _on_start_run_requested(hero_ids: Array, asc: int, is_daily: bool) -> void:
	_last_act_seen = 0
	_last_narrator_key = ""
	AudioManager.play_narrator("descend", true)
	_run_with_loading(func() -> void:
		GameClient.create_run(hero_ids, asc, is_daily)
	)


func _run_with_loading(on_done: Callable) -> void:
	if bool(GameClient.profile.get("fast_daily_mode", false)):
		on_done.call()
	else:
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
	_loading_tween.tween_property(loading_bg, "scale", Vector2(1.04, 1.04), 1.2).set_trans(Tween.TRANS_SINE)
	_loading_tween.tween_property(loading_fill_clip, "size:x", 368.0, 1.2).set_trans(Tween.TRANS_SINE)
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

	# First-clear Act II/III/IV voiced cutscene milestone (plays once ever, then lives in Gallery!)
	if st == "map" and act >= 2 and act <= 4 and act != _last_act_seen:
		var cid: String = "act%d" % act
		var seen: Dictionary = GameClient.profile.get("seen_cutscenes", {})
		_last_act_seen = act
		if not bool(seen.get(cid, false)) and not bool(GameClient.profile.get("fast_daily_mode", false)):
			GameClient.mark_cutscene_seen(cid)
			map_overlay.refresh(state)
			_cutscene_return_screen = "map"
			show_screen("cutscene")
			cutscene_overlay.play_cutscene(cid)
			return
	_last_act_seen = act

	if st == "combat":
		show_screen("combat")
		reward_overlay.visible = false
		combat_view.refresh(state)
		var c: Dictionary = state.get("combat", {})
		var ntype: String = str(c.get("node_type", "skirmish"))
		if ntype == "boss":
			AudioManager.play_music("06_boss_showdown", 1.2)
			var bkey: String = "boss_%s_%s_%d" % [str(state.get("run_id", "")), str(state.get("last_node_id", "")), act]
			if bkey != _last_narrator_key:
				_last_narrator_key = bkey
				AudioManager.play_narrator("eclipse_turns")
		else:
			AudioManager.play_music("04_gothic_exploration" if act == 1 else ("05_mystery_tension" if act == 2 else "07_tragedy_betrayal"), 1.2)
	elif st == "map":
		show_screen("map")
		reward_overlay.visible = false
		map_overlay.refresh(state)
		AudioManager.play_music("08_chill_menu", 1.4)
	else:
		# reward | forge | vault | tavern | curio | act_victory | victory | defeat
		combat_view.clear_transient_fx()
		if current_screen != "combat" and current_screen != "map":
			show_screen("map")
		map_overlay.refresh(state)
		reward_overlay.refresh(state)
		var mkey: String = "%s_%s_%d_%s" % [str(state.get("run_id", "")), str(state.get("last_node_id", "")), act, st]
		if mkey != _last_narrator_key:
			_last_narrator_key = mkey
			match st:
				"vault":
					AudioManager.play_narrator("vault", true)
				"forge":
					AudioManager.play_narrator("forge", true)
				"tavern":
					AudioManager.play_narrator("tavern", true)
				"reward", "victory", "act_victory":
					AudioManager.play_narrator("victory", true)
				"defeat":
					AudioManager.play_narrator("defeat", true)
		if st == "tavern":
			AudioManager.play_music("03_tavern_camp", 1.2)


func _on_combat_events(events: Array) -> void:
	var action_delay: float = 0.0
	var vocal_delay: float = 0.09
	var spoke_narrator: bool = false
	var spoke_hero: bool = false
	var voiced_hurt_actor: String = ""
	for ev_raw in events:
		if typeof(ev_raw) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = ev_raw
		var sfx: String = str(ev.get("sfx", ""))
		if not sfx.is_empty():
			AudioManager.play_sfx_delayed(sfx, action_delay, 0.05)
			action_delay = minf(0.42, action_delay + 0.07)
		var narr: String = str(ev.get("narrator", ""))
		if not narr.is_empty() and not spoke_narrator:
			AudioManager.play_narrator(narr)
			spoke_narrator = true
		var actor_id: String = str(ev.get("actor_id", ""))
		var vline: String = str(ev.get("voice_line", ""))
		if not vline.is_empty() and not actor_id.is_empty() and not spoke_hero and not spoke_narrator:
			AudioManager.play_hero_voice(actor_id, vline)
			spoke_hero = true
			if vline == "hurt":
				voiced_hurt_actor = actor_id
		var vocal: String = str(ev.get("vocal", ""))
		if not vocal.is_empty() and not actor_id.is_empty():
			# Skip redundant generic hurt groan when this exact hero just spoke their full voiced hurt line!
			if vocal == "hurt" and actor_id == voiced_hurt_actor:
				continue
			AudioManager.play_vocal_reaction(actor_id, vocal, vocal_delay)
			vocal_delay = minf(0.55, vocal_delay + 0.11)
		elif bool(ev.get("motif", false)) and not actor_id.is_empty():
			AudioManager.play_character_motif(actor_id)
		elif not actor_id.is_empty() and not str(ev.get("bark", "")).is_empty():
			AudioManager.play_quill_tick(actor_id)


func _spawn_toast(msg: String, col: Color) -> void:
	while _toast_box.get_child_count() >= 3:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()
	var p := Panel.new()
	p.custom_minimum_size = Vector2(400, 44)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.add_theme_font_override("font", font_alagard)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", col)
	l.text = msg.to_lower()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	_toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(2.4)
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
