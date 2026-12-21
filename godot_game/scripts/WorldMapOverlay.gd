class_name WorldMapOverlay
extends Control

## Screen #4: Dark Gothic World Map using res://assets/maps/world_map_parchment.png
## Interactive 5-District Pins + Travel Arc + Campaign Checkpoint Resume.

signal travel_requested(district_id: String, mode: String)
signal close_requested()

const DISTRICT_PINS := [
	{"id": "arcane_academy",    "name": "Arcane Academy",    "pos": Vector2(460, 290),  "pin": "res://assets/ui/rpg_systems/map_factions/pin_location.png",     "desc": "Master Tori's fractured tower of sigils, where Empress Python and Dr. Fletch vie for control."},
	{"id": "hearth_tavern",     "name": "The Hearth Tavern", "pos": Vector2(545, 610),  "pin": "res://assets/ui/rpg_systems/map_factions/pin_tavern_safe.png",  "desc": "Warm lantern-lit refuge across the stone bridge. Rumors, companions, and rest."},
	{"id": "cathedral_quarter", "name": "Cathedral Quarter", "pos": Vector2(960, 480),  "pin": "res://assets/ui/rpg_systems/map_factions/pin_quest_active.png", "desc": "Walled gothic heart of Ashenspire and Dr. Voss's lightning-crowned plague spire."},
	{"id": "dead_cornfield",    "name": "Dead Cornfield",    "pos": Vector2(1430, 310), "pin": "res://assets/ui/rpg_systems/map_factions/pin_location.png",     "desc": "Whispering frost-bitten fields haunted by Fiddlestik and Jinn the Oathbreaker."},
	{"id": "lake_of_sorrows",   "name": "Lake of Sorrows",   "pos": Vector2(1440, 720), "pin": "res://assets/ui/rpg_systems/map_factions/pin_boss_danger.png",  "desc": "Black-mirror lake beneath the Obsidian Palace - seat of Empress Camille and the Hollowing."},
]

var _font: Font
var _tex_loader: Callable
var _current_district: String = "hearth_tavern"
var _has_campaign_ckpt: bool = false
var _free_travel: bool = false
var _in_boss: bool = false
var _pin_btns: Dictionary = {}
var _info_title: Label
var _info_desc: Label
var _btn_resume_camp: TextureButton


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.05, 1.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var map_tex := TextureRect.new()
	map_tex.texture = _tex("res://assets/maps/world_map_parchment.png")
	map_tex.position = Vector2(96, 62)
	map_tex.size = Vector2(1728, 848)
	map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(map_tex)

	var title := Label.new()
	title.text = "realm of ashenspire - world map"
	title.position = Vector2(0, 14)
	title.size = Vector2(1920, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.46))
	add_child(title)

	for d in DISTRICT_PINS:
		var did: String = str(d["id"])
		var dname: String = str(d["name"])
		var ddesc: String = str(d["desc"])
		var dpos: Vector2 = d["pos"]

		var holder := Control.new()
		holder.position = dpos - Vector2(44, 44)
		holder.size = Vector2(260, 130)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(holder)

		var btn := TextureButton.new()
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.texture_normal = _tex(str(d["pin"]))
		btn.position = Vector2(0, 0)
		btn.size = Vector2(88, 88)
		btn.pivot_offset = Vector2(44, 44)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.mouse_entered.connect(func() -> void:
			AudioManager.play_sfx("hover", 0.06)
			var dmeta: Dictionary = PoskiCatalog.DISTRICTS.get(did, {})
			var rtitle: String = str(dmeta.get("rule_title", ""))
			var rdesc: String = str(dmeta.get("rule_desc", ""))
			_info_title.text = ("%s  -  rule: %s" % [dname, rtitle]).to_lower() if not rtitle.is_empty() else dname.to_lower()
			_info_desc.text = ("%s | %s" % [rdesc, ddesc]).to_lower() if not rdesc.is_empty() else ddesc.to_lower()
			if btn.has_meta("_hover_tw"):
				var old_tw: Tween = btn.get_meta("_hover_tw")
				if old_tw != null:
					old_tw.kill()
			var tw := btn.create_tween()
			btn.set_meta("_hover_tw", tw)
			tw.tween_property(btn, "scale", Vector2(1.18, 1.18), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func() -> void:
			if btn.has_meta("_hover_tw"):
				var old_tw: Tween = btn.get_meta("_hover_tw")
				if old_tw != null:
					old_tw.kill()
			var tw := btn.create_tween()
			btn.set_meta("_hover_tw", tw)
			tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
		)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("page", 0.06)
			if did == _current_district:
				visible = false
				close_requested.emit()
				return
			visible = false
			travel_requested.emit(did, "")
		)
		holder.add_child(btn)
		_pin_btns[did] = btn

		var lbl := Label.new()
		lbl.text = dname.to_lower()
		lbl.position = Vector2(-56, 96)
		lbl.size = Vector2(200, 32)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", _font)
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.76))
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06))
		lbl.add_theme_constant_override("outline_size", 6)
		holder.add_child(lbl)

	# Bottom Info Banner (sits cleanly below the parchment map so compass rose & borders are unobstructed)
	var info_panel := Panel.new()
	info_panel.position = Vector2(140, 924)
	info_panel.size = Vector2(1200, 126)
	add_child(info_panel)

	_info_title = Label.new()
	_info_title.text = "select a district to travel"
	_info_title.position = Vector2(24, 14)
	_info_title.size = Vector2(1152, 34)
	_info_title.add_theme_font_override("font", _font)
	_info_title.add_theme_font_size_override("font_size", 28)
	_info_title.add_theme_color_override("font_color", Color(0.96, 0.80, 0.44))
	info_panel.add_child(_info_title)

	_info_desc = Label.new()
	_info_desc.text = "click any district pin on the parchment map to travel."
	_info_desc.position = Vector2(24, 54)
	_info_desc.size = Vector2(1152, 60)
	_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_desc.add_theme_font_override("font", _font)
	_info_desc.add_theme_font_size_override("font_size", 22)
	_info_desc.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	info_panel.add_child(_info_desc)

	_btn_resume_camp = _make_btn("resume main quest", Vector2(1370, 924), Vector2(360, 56), 24)
	_btn_resume_camp.visible = false
	_btn_resume_camp.pressed.connect(func() -> void:
		AudioManager.play_sfx("page", 0.05)
		visible = false
		travel_requested.emit(_current_district, "campaign")
	)
	add_child(_btn_resume_camp)

	var btn_close := _make_btn("close", Vector2(1370, 992), Vector2(360, 58), 26)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		visible = false
		close_requested.emit()
	)
	add_child(btn_close)


func open_with_state(state: Dictionary) -> void:
	_current_district = str(state.get("current_district", "hearth_tavern"))
	var flags_raw = state.get("flags")
	var flags: Dictionary = flags_raw if typeof(flags_raw) == TYPE_DICTIONARY else {}
	var inv_raw = state.get("inventory")
	var inv: Array = inv_raw if typeof(inv_raw) == TYPE_ARRAY else []
	var ap_raw = state.get("active_party")
	var ap: Array = ap_raw if typeof(ap_raw) == TYPE_ARRAY else []
	var boss_raw = state.get("active_boss")
	var boss: Dictionary = boss_raw if typeof(boss_raw) == TYPE_DICTIONARY else {}
	_free_travel = inv.has("item_ancient_map") or ap.has("sova")
	_in_boss = bool(boss.get("active", false))
	_has_campaign_ckpt = not str(flags.get("campaign_checkpoint", "")).is_empty()
	_btn_resume_camp.visible = _has_campaign_ckpt

	var cost_note: String = "boss showdown active - travel locked." if _in_boss else ("free travel active (ancient map / sova)." if _free_travel else "traveling costs your lowest unspent fate die.")
	_info_title.text = "select a district to travel"
	_info_desc.text = cost_note
	for d in DISTRICT_PINS:
		var did: String = str(d["id"])
		var btn: TextureButton = _pin_btns[did]
		if did == _current_district:
			btn.texture_normal = _tex("res://assets/ui/rpg_systems/map_factions/pin_player_here.png")
			var dmeta: Dictionary = PoskiCatalog.DISTRICTS.get(did, {})
			var rt: String = str(dmeta.get("rule_title", ""))
			var rd: String = str(dmeta.get("rule_desc", ""))
			_info_title.text = ("%s (current)  -  rule: %s" % [str(d["name"]), rt]).to_lower()
			_info_desc.text = ("%s | %s" % [cost_note, rd]).to_lower()
		else:
			btn.texture_normal = _tex(str(d["pin"]))
	visible = true


func _make_btn(label_text: String, pos: Vector2, sz: Vector2, font_sz: int) -> TextureButton:
	var btn := TextureButton.new()
	btn.position = pos
	btn.size = sz
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.texture_normal = _tex("res://assets/ui/buttons/btn_dark_md_menu_260x64.png")
	btn.texture_hover = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn.texture_pressed = _tex("res://assets/ui/buttons/btn_light_gold_md_menu_260x64.png")
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lbl := Label.new()
	lbl.text = label_text.to_lower()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)
	btn.mouse_entered.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04))
	)
	btn.mouse_exited.connect(func() -> void:
		lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.76))
	)
	return btn
