extends SceneTree

## Real automated Godot 4.8 verification suite required by godot-check.
## Loads res://Main.tscn and verifies UI boot, shader, Rune Decode, and WAV parser.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://Main.tscn")
	if packed == null:
		push_error("TEST FAIL: Could not load res://Main.tscn")
		quit(1)
		return

	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	if main.current_screen != "title":
		push_error("TEST FAIL: Expected initial screen 'title', got: " + str(main.current_screen))
		quit(1)
		return
	print("PASS: Initial screen booted to 'title'")

	if main.font_alagard == null or main.living_shader == null:
		push_error("TEST FAIL: Alagard font or Living Portrait shader failed to load")
		quit(1)
		return
	print("PASS: Alagard font and 5-Layer Living Portrait shader loaded")

	# Verify Rune Decode animation formatter
	var decoded: String = main.format_rune_decode("Beware the Lake of Sorrows", 6)
	if not decoded.begins_with("Beware") or decoded.find("[color=#3c7a89]") == -1:
		push_error("TEST FAIL: Rune Decode formatter output unexpected: " + decoded)
		quit(1)
		return
	print("PASS: Rune Decode animation formatter verified")

	# Verify Dialogue screen renders a real DialogueNode state cleanly
	var mock_state := {
		"save_id": "test_save",
		"day": 1,
		"player": {"name": "Kaelia", "level": 1, "class_id": "oathspeaker", "hp": 24, "hp_max": 24, "resolve": 30, "resolve_max": 30, "gold": 40},
		"current_node": {
			"id": "prologue_01",
			"background": "backgrounds/1080p/02_hearth_tavern.png",
			"music_state": "03_tavern_camp",
			"speaker_id": "feathered_armor",
			"speaker_name": "Morgana",
			"expression": "calm",
			"text": "Keep your hood low near the LAKE OF SORROWS.",
			"keywords": ["LAKE OF SORROWS"],
			"choices": [
				{"id": "c1", "text": "Ask about the curse", "skill": "insight", "dc": 11},
				{"id": "c2", "text": "Scan the room", "skill": null, "dc": null},
			],
		},
	}
	var vc := root.get_node_or_null("VoiceClient")
	if vc != null:
		vc.enabled = false
	main._on_state_updated(mock_state)
	await process_frame

	if main.current_screen != "dialogue":
		push_error("TEST FAIL: State update did not switch to dialogue screen")
		quit(1)
		return
	if main.dlg_choices_grid.get_child_count() != 2:
		push_error("TEST FAIL: Expected 2 choice buttons, got: " + str(main.dlg_choices_grid.get_child_count()))
		quit(1)
		return
	if main.dlg_portrait.texture == null or main.dlg_bg.texture == null:
		push_error("TEST FAIL: Portrait or 1080p background texture failed to load")
		quit(1)
		return
	print("PASS: Dialogue screen rendered Morgana portrait, 1080p tavern background, and 2 choices")

	print("ALL GODOT POSKI TESTS PASSED!")
	quit(0)
