extends SceneTree

## Master V-Model Automated Verification Suite for POSKI (Standalone Pure-Godot 4.8).
## Runs all 7 1-to-1 unit/integration test modules PLUS full Main.tscn live UI verification!

const T_CATALOG := preload("res://tests/test_catalog.gd")
const T_DICE := preload("res://tests/test_dice_pool.gd")
const T_CLOCKS := preload("res://tests/test_clocks.gd")
const T_BOSS := preload("res://tests/test_boss_duels.gd")
const T_CONTENT := preload("res://tests/test_chronicle_content.gd")
const T_SAVES := preload("res://tests/test_save_store.gd")
const T_ENGINE := preload("res://tests/test_poski_engine.gd")


func _init() -> void:
	call_deferred("_run")


func _assert_ok(name: String, err: String) -> bool:
	if not err.is_empty():
		push_error("FAIL [%s]: %s" % [name, err])
		quit(1)
		return false
	print("PASS [%s]" % name)
	return true


func _run() -> void:
	# --- PHASE 1: 1-to-1 V-Model Engine Unit & 16-Night Simulation Tests ---
	if not _assert_ok("PoskiCatalog", T_CATALOG.run()): return
	if not _assert_ok("DicePool", T_DICE.run()): return
	if not _assert_ok("ClockSystem", T_CLOCKS.run()): return
	if not _assert_ok("BossDuelEngine", T_BOSS.run()): return
	if not _assert_ok("ChronicleContent", T_CONTENT.run()): return
	if not _assert_ok("SaveStore CRUD", T_SAVES.run()): return
	if not _assert_ok("PoskiEngine 16-Night Sim", T_ENGINE.run()): return

	# --- PHASE 2: Full Main.tscn UI & Standalone Scene Integration ---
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
		push_error("FAIL [Boot]: Expected title screen & Alagard font")
		quit(1)
		return
	print("PASS [UI Boot & Alagard Font]")

	# Verify Character Creator + Save Slots CRUD UI
	main.show_screen("creator")
	await process_frame
	if not main.screen_creator.visible:
		push_error("FAIL [Creator]: CharacterCreatorOverlay did not open")
		quit(1)
		return
	main.show_screen("saves")
	main.screen_saves.populate_saves([{"save_id": "ui_s1", "player_name": "Kaelia", "level": 2, "class_id": "arcanist", "day": 3, "district": "arcane_academy", "mode": "chronicle"}])
	await process_frame
	if not main.screen_saves.visible:
		push_error("FAIL [SaveSlots]: SaveSlotsOverlay did not open")
		quit(1)
		return
	print("PASS [UI Creator & Save Slots CRUD]")

	# Verify Real In-Process Standalone Run Creation + Fate Dice Tray + Action Cards
	var gc := root.get_node("GameClient")
	var vc := root.get_node("VoiceClient")
	vc.enabled = true
	gc.create_save("Kaelia", "Cinder", "oathspeaker", "chronicle", {})
	await process_frame
	await process_frame

	var sid: String = str(gc.current_state.get("save_id", ""))
	if main.current_screen != "dialogue" or not main.dice_tray.visible:
		push_error("FAIL [Gameplay UI]: Dialogue screen or DiceTrayBar did not activate")
		quit(1)
		return
	if main.dlg_choices_grid.get_child_count() != 4:
		push_error("FAIL [Action Cards]: Expected 4 tactical action cards, got %d" % main.dlg_choices_grid.get_child_count())
		quit(1)
		return
	if main.dlg_portrait.texture == null or main.dlg_bg.texture == null:
		push_error("FAIL [Textures]: Portrait or 1080p background texture missing")
		quit(1)
		return

	# Allocate a real die through GameClient and verify live UI update!
	var first_slot_id: String = str(gc.current_state["current_node"]["choices"][0]["id"])
	gc.allocate_die(sid, 0, first_slot_id)
	await process_frame
	if not main.dlg_roll_lbl.visible:
		push_error("FAIL [Die Allocation]: Outcome pill did not display after allocating die")
		quit(1)
		return
	print("PASS [UI Roll-First Fate Dice Tray & Deterministic Allocation]")

	# Verify Dual-Track Boss Showdown UI
	var boss_st: Dictionary = gc.current_state.duplicate(true)
	var b := BossDuelEngine.start_boss_duel("empress", boss_st)
	boss_st["active_boss"] = b
	boss_st["current_node"] = BossDuelEngine.build_boss_node(b, boss_st)
	main._on_state_updated(boss_st)
	await process_frame
	if not main.dlg_boss_bar.visible or not main.dlg_boss_truth_bar.visible or not main.dlg_boss_intent_lbl.visible:
		push_error("FAIL [Boss UI]: Dual-track Break/Truth bars or Intent banner did not activate")
		quit(1)
		return
	print("PASS [UI Dual-Track Boss Showdown & Twin Intents]")

	# Verify World Map, Camp Shop, RPG Modals (Inventory/Party/Quests/Log), Settings, Cutscene, Loading Skip
	main.map_overlay.open_with_state(gc.current_state)
	await process_frame
	if not main.map_overlay.visible:
		push_error("FAIL [WorldMap]: Did not open")
		quit(1)
		return
	main.map_overlay.visible = false

	main.camp_shop_overlay.open_with_state(gc.current_state, gc.catalog)
	await process_frame
	main.camp_shop_overlay.visible = false

	main.rpg_modals.open_tab("party", gc.current_state, gc.catalog)
	await process_frame
	main.rpg_modals.open_tab("quests", gc.current_state, gc.catalog)
	await process_frame
	main.rpg_modals.visible = false

	main.settings_overlay.visible = true
	await process_frame
	main.settings_overlay.visible = false

	main.show_screen("cutscene")
	main.cutscene_overlay.play_prologue()
	await process_frame
	main.cutscene_overlay.stop_and_finish()
	await process_frame

	# Regression: Duplicate consumables highlight exact clicked slot index (not last duplicate!)
	var dup_st: Dictionary = gc.current_state.duplicate(true)
	dup_st["inventory"] = ["item_health_vial", "item_health_vial"]
	main.rpg_modals.open_tab("inventory", dup_st, gc.catalog)
	await process_frame
	var slot0: TextureButton = main.rpg_modals._inv_slot_btns.get(0, null)
	var slot1: TextureButton = main.rpg_modals._inv_slot_btns.get(1, null)
	if slot0 == null or slot1 == null:
		push_error("FAIL [Inventory Dupes]: Expected distinct slot buttons for indices 0 and 1")
		quit(1)
		return
	slot0.pressed.emit()
	await process_frame
	if main.rpg_modals._selected_slot_idx != 0 or slot0.texture_normal == slot1.texture_normal:
		push_error("FAIL [Inventory Dupes]: Clicking duplicate slot 0 did not highlight slot 0 uniquely")
		quit(1)
		return
	main.rpg_modals.visible = false

	# Regression: Loading a mid-Act save (Act 2 Night 6) MUST NOT replay Act 2 cutscene!
	var mid_act_st: Dictionary = gc.current_state.duplicate(true)
	mid_act_st["current_act"] = 2
	mid_act_st["day"] = 6
	main._on_state_updated(mid_act_st)
	await process_frame
	if main.current_screen == "cutscene":
		push_error("FAIL [Cutscene Replay]: Loading mid-Act save (Act 2 Night 6) replayed Act 2 cutscene")
		quit(1)
		return

	# Regression: Spawning 6 toasts in one frame caps at 3 without hanging!
	for ti in range(6):
		main._spawn_toast("toast %d" % ti, Color.WHITE)
	if main._toast_box.get_child_count() > 3:
		push_error("FAIL [Toasts]: Expected <=3 toasts, got %d" % main._toast_box.get_child_count())
		quit(1)
		return

	# Clean up test save & stop active audio streams cleanly before headless exit
	gc.delete_save(sid)
	var am := root.get_node("AudioManager")
	if am != null and am.has_method("stop_all"):
		am.stop_all()
	print("ALL POSKI V-MODEL STANDALONE TESTS PASSED!")
	main.queue_free()
	await process_frame
	await process_frame
	quit(0)
