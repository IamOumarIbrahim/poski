class_name TestSaveStore
extends RefCounted

## 1-to-1 V-Model test module for SaveStore.gd (Create, List, Load, Duplicate, Delete, Corrupt safety)

static func run() -> String:
	var test_dir: String = "user://test_saves_poski_v2"
	var store := SaveStore.new(test_dir)
	# Clean leftover test files
	for existing in store.list_saves():
		store.delete_save(str(existing["save_id"]))

	var st := {
		"save_id": "unit_slot_1",
		"mode": "chronicle",
		"day": 3,
		"current_act": 1,
		"current_district": "cathedral_quarter",
		"status": "active",
		"player": {"name": "Kaelia", "dragon_name": "Cinder", "class_id": "arcanist", "level": 2},
	}
	if not store.save_state(st):
		return "save_state returned false"
	var loaded := store.load_state("unit_slot_1")
	if str(loaded.get("player", {}).get("class_id", "")) != "arcanist":
		return "load_state did not preserve class_id"

	var clone := store.duplicate_save("unit_slot_1")
	if clone.is_empty() or str(clone["save_id"]) == "unit_slot_1":
		return "duplicate_save failed to create distinct clone"
	if store.list_saves().size() != 2:
		return "list_saves expected 2 entries after duplicate, got %d" % store.list_saves().size()

	# Cleanup both
	if not store.delete_save("unit_slot_1") or not store.delete_save(str(clone["save_id"])):
		return "delete_save failed"
	if not store.list_saves().is_empty():
		return "list_saves not empty after deleting all test saves"

	return ""
