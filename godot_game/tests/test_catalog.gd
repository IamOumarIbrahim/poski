class_name TestCatalog
extends RefCounted

## 1-to-1 V-Model test module for PoskiCatalog.gd

static func run() -> String:
	if PoskiCatalog.CHARACTERS.size() != 25:
		return "Expected 25 characters, got %d" % PoskiCatalog.CHARACTERS.size()
	if PoskiCatalog.CLASSES.size() != 6:
		return "Expected 6 classes, got %d" % PoskiCatalog.CLASSES.size()
	if PoskiCatalog.ITEMS.size() != 16:
		return "Expected 16 items, got %d" % PoskiCatalog.ITEMS.size()
	if PoskiCatalog.PERKS.size() != 12:
		return "Expected 12 perks, got %d" % PoskiCatalog.PERKS.size()
	if PoskiCatalog.DISTRICTS.size() != 5:
		return "Expected 5 districts, got %d" % PoskiCatalog.DISTRICTS.size()
	if PoskiCatalog.ALL_BACKGROUNDS.size() != 48:
		return "Expected 48 backgrounds, got %d" % PoskiCatalog.ALL_BACKGROUNDS.size()

	# Verify zero invalid skills on any class or class power (catches old 'athletics' bug!)
	for cid in PoskiCatalog.CLASSES.keys():
		var c: Dictionary = PoskiCatalog.CLASSES[cid]
		for sk in c["proficiencies"]:
			if not PoskiCatalog.SKILLS.has(sk):
				return "Class %s has invalid proficiency skill: %s" % [cid, sk]
		for sk in c["power"]["skills"]:
			if not PoskiCatalog.SKILLS.has(sk):
				return "Class %s power has invalid skill: %s" % [cid, sk]

	# Verify every item has a real mechanical effect (fixes old dead item_crimson_crown!)
	for iid in PoskiCatalog.ITEMS.keys():
		var eff: Dictionary = PoskiCatalog.ITEMS[iid]["effect"]
		if eff.is_empty():
			return "Item %s has empty effect dict!" % iid

	# Verify all 25 character portraits exist on disk & have musical motifs
	for ch_id in PoskiCatalog.CHARACTERS.keys():
		var cm: Dictionary = PoskiCatalog.CHARACTERS[ch_id]
		if not cm.has("motif") or not cm.has("theme"):
			return "Character %s missing motif or theme" % ch_id
		var p_abs: String = ProjectSettings.globalize_path("res://assets/portraits/%s/framed/calm.png" % ch_id)
		if not FileAccess.file_exists(p_abs):
			return "Missing portrait on disk for %s: %s" % [ch_id, p_abs]

	# Verify all 48 backgrounds are assigned across the 5 districts
	var mapped_bgs: Dictionary = {}
	for did in PoskiCatalog.DISTRICTS.keys():
		for bg in PoskiCatalog.DISTRICTS[did]["backgrounds"]:
			mapped_bgs[bg] = true
	if mapped_bgs.size() != 48:
		return "Expected all 48 backgrounds mapped to districts, got %d" % mapped_bgs.size()

	return ""
