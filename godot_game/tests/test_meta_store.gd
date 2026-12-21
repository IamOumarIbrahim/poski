class_name TestMetaStore
extends RefCounted

## 1-to-1 V-Model test module for MetaStore.gd

static func run() -> String:
	var store := MetaStore.new("user://test_meta_store_vmodel")
	for existing in store.list_runs():
		store.delete_run(str(existing["run_id"]))
	store.save_profile({"max_ascension_unlocked": 0, "daily_records": {}, "seen_cutscenes": {}, "total_runs": 0, "total_wins": 0, "best_score": 0, "best_endless_act": 0, "fast_daily_mode": false})

	# Run CRUD: Save -> Load -> Duplicate -> List -> Delete
	var run := {
		"run_id": "test_r1", "act": 2, "current_col": 3, "ascension": 0, "is_daily": true,
		"daily_date": "2026-12-21", "daily_modifier": {"name": "Blood Moon"},
		"gold": 90, "score": 880, "status": "map",
		"squad": [{"id": "mc_default", "name": "Kaelia"}],
	}
	if not store.save_run(run):
		return "Failed to save run atomically"
	var loaded := store.load_run("test_r1")
	if int(loaded.get("score", 0)) != 880:
		return "Loaded run score mismatch"
	var dup := store.duplicate_run("test_r1")
	if dup.is_empty() or str(dup["run_id"]) == "test_r1":
		return "Duplicate run failed"
	if store.list_runs().size() != 2:
		return "Expected 2 listed runs after duplicate"

	# Outcome recording unlocks Ascension 1 and logs Daily Best
	var prof := store.record_run_outcome(run, true)
	if int(prof["max_ascension_unlocked"]) != 1:
		return "Victory at Asc 0 did not unlock Asc 1"
	if int(prof["daily_records"]["2026-12-21"]["score"]) != 880:
		return "Daily personal best record was not saved"

	# Regression: Endless Act 4+ update must update best_score & best_endless_act WITHOUT double-counting total_runs/total_wins!
	var endless_run := run.duplicate(true)
	endless_run["act"] = 5
	endless_run["score"] = 2150
	var prof_end := store.record_run_outcome(endless_run, true, true)
	if int(prof_end["total_runs"]) != 1 or int(prof_end["total_wins"]) != 1:
		return "Regression: Endless update double-counted total_runs/total_wins (%d/%d)" % [int(prof_end["total_runs"]), int(prof_end["total_wins"])]
	if int(prof_end["best_score"]) != 2150 or int(prof_end["best_endless_act"]) != 5:
		return "Regression: Endless update failed to update best_score or best_endless_act!"
	if int(prof_end["daily_records"]["2026-12-21"]["score"]) != 2150:
		return "Regression: Endless update failed to update daily personal best score!"

	# Fast Daily Mode & Cutscene Milestones persist
	store.set_fast_daily_mode(true)
	store.mark_cutscene_seen("act2")
	var prof2 := store.load_profile()
	if not bool(prof2["fast_daily_mode"]) or not bool(prof2["seen_cutscenes"].get("act2", false)):
		return "Meta flags did not persist cleanly"

	# Cleanup
	store.delete_run("test_r1")
	store.delete_run(str(dup["run_id"]))
	return ""
