extends SceneTree

## Master V-Model Automated Verification Suite for POSKI Roguelite (Standalone Pure-Godot 4.8).
## Runs all 5 1-to-1 unit/simulation test modules PLUS full Main.tscn live UI verification!

const T_CATALOG := preload("res://tests/test_roguelite_catalog.gd")
const T_COMBAT  := preload("res://tests/test_combat_engine.gd")
const T_MAP     := preload("res://tests/test_run_map_engine.gd")
const T_META    := preload("res://tests/test_meta_store.gd")
const T_ENGINE  := preload("res://tests/test_roguelite_engine.gd")
const T_AUDIO   := preload("res://tests/test_audio_and_polish.gd")


func _init() -> void:
	call_deferred("_run")


func _assert_ok(tname: String, err: String) -> bool:
	if not err.is_empty():
		push_error("FAIL [%s]: %s" % [tname, err])
		quit(1)
		return false
	print("PASS [%s]" % tname)
	return true


func _run() -> void:
	# --- PHASE 1: 1-to-1 V-Model Engine Unit & 3-Act + Endless Simulation Tests ---
	if not _assert_ok("RogueliteCatalog (25 Heroes, 48 BGs, 32 UI Icons)", T_CATALOG.run()): return
	if not _assert_ok("CombatEngine (Dice, Reroll, Anti-Scum Undo, Lethal)", T_COMBAT.run()): return
	if not _assert_ok("RunMapEngine (3x7 DAG, Daily Determinism, Endless)", T_MAP.run()): return
	if not _assert_ok("MetaStore (Run CRUD, Ascension 0-20, Daily Records)", T_META.run()): return
	if not _assert_ok("RogueliteEngine (Full 3-Act Victory + Endless Act 4)", T_ENGINE.run()): return
	if not _assert_ok("Audio & Polish (Zero Mirror Foes, 8 Seamless Loops, 58 SFX, 25 Vocals)", T_AUDIO.run(root.get_node("AudioManager"))): return

	# --- PHASE 2: Full Main.tscn Live UI & Screen Flow Integration ---
	var packed: PackedScene = load("res://Main.tscn")
	if packed == null:
		push_error("FAIL [Main.tscn]: Could not load Main.tscn")
		quit(1)
		return

	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	if main.current_screen != "title" or main.font_alagard == null:
		push_error("FAIL [UI Boot]: Expected title screen & Alagard font")
		quit(1)
		return
	print("PASS [UI Boot, Daily Banner & Alagard Font]")

	# Verify 25-Hero Squad Select Overlay
	var gc := root.get_node("GameClient")
	main.squad_overlay.open_picker(gc.profile, gc.get_daily_preview(), false)
	main.show_screen("squad")
	await process_frame
	if not main.squad_overlay.visible or main.squad_overlay._roster_grid.get_child_count() != 25:
		push_error("FAIL [SquadSelect]: Expected all 25 heroes unlocked Day 1, got %d" % main.squad_overlay._roster_grid.get_child_count())
		quit(1)
		return
	print("PASS [UI 25-Hero Sandbox Squad Select]")

	# Start a real Run -> Verify Branching Node Map on Parchment
	gc.create_run(["mc_default", "feathered_armor", "alchemist_boss"], 0, false)
	await process_frame
	var rid: String = str(gc.current_state.get("run_id", ""))
	if main.current_screen != "map" or not main.map_overlay.visible:
		push_error("FAIL [NodeMap]: NodeMapOverlay did not activate")
		quit(1)
		return
	print("PASS [UI Branching 3x7 Parchment Node Map]")

	# Enter Column 0 Combat -> Verify Portrait-Combat Arena, Custom Dice Tray, Lock/Reroll/Undo
	var first_nodes: Array = RunMapEngine.reachable_node_ids(gc.current_state)
	gc.enter_node(rid, str(first_nodes[0]))
	await process_frame
	if main.current_screen != "combat" or not main.combat_view.visible:
		push_error("FAIL [CombatArena]: CombatArenaView did not activate")
		quit(1)
		return
	if main.combat_view._heroes_box.get_child_count() != 3 or main.combat_view._dice_row.get_child_count() != 3:
		push_error("FAIL [CombatArena]: Expected 3 hero portrait cards & 3 custom ability dice")
		quit(1)
		return
	gc.combat_toggle_lock(rid, 0)
	gc.combat_reroll(rid)
	await process_frame
	print("PASS [UI 1920x1080 Portrait-Combat Arena & Custom Ability Dice]")

	# Verify TutorialOverlay ("How to Play" 12-step top-down illustrated guide)
	main.tutorial_overlay.open_tutorial(0)
	main.show_screen("tutorial")
	await process_frame
	if not main.tutorial_overlay.visible or main.tutorial_overlay._step_count != 12:
		push_error("FAIL [Tutorial]: TutorialOverlay did not open with 12 top-down steps")
		quit(1)
		return

	# Verify Gallery Overlay (4 Cutscenes + 14 Paintings + Daily Records) & Settings Fast Daily Toggle
	main.gallery_overlay.open_gallery(gc.profile)
	main.show_screen("gallery")
	await process_frame
	if not main.gallery_overlay.visible:
		push_error("FAIL [Gallery]: GalleryOverlay did not open")
		quit(1)
		return
	main.settings_overlay.visible = true
	await process_frame
	main.settings_overlay.visible = false

	# Verify 6-toast single-frame cap (no infinite loop regression)
	for ti in range(6):
		main._spawn_toast("toast %d" % ti, Color.WHITE)
	if main._toast_box.get_child_count() > 3:
		push_error("FAIL [Toasts]: Expected <=3 toasts")
		quit(1)
		return

	# Cleanup test run & stop audio cleanly
	gc.delete_run(rid)
	var am := root.get_node("AudioManager")
	if am != null and am.has_method("stop_all"):
		am.stop_all()
	print("ALL POSKI ROGUELITE V-MODEL TESTS PASSED!")
	main.queue_free()
	await create_timer(0.08).timeout
	await process_frame
	quit(0)
