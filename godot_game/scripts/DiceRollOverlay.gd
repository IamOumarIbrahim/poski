class_name DiceRollOverlay
extends Control

## 3-Phase Gothic d20 Roll Drama Overlay:
## Phase 1: Rapid d20 tumble + wooden dice SFX
## Phase 2: 220ms Hitstop + Nat 20 / Nat 1 / Normal face reveal + modifier stack
## Phase 3: BREAKTHROUGH / SUCCESS / COMPLICATION ribbon + camera shake callback

signal shake_requested(intensity: float, duration: float)
signal roll_revealed(roll_data: Dictionary)

var _font: Font
var _tex_loader: Callable
var _card: Panel
var _die_tex: TextureRect
var _vfx_rect: TextureRect
var _die_num_lbl: Label
var _skill_lbl: Label
var _math_lbl: Label
var _banner_lbl: Label
var _flash_rect: ColorRect
var _tw: Tween
var _die_strip_tw: Tween
var _vfx_strip_tw: Tween


func setup(font_alagard: Font, tex_loader: Callable) -> void:
	_font = font_alagard
	_tex_loader = tex_loader
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _tex(path: String) -> Texture2D:
	return _tex_loader.call(path)


func _build_ui() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.85, 0.35, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	_card = Panel.new()
	_card.position = Vector2(710, 120)
	_card.size = Vector2(500, 320)
	_card.pivot_offset = Vector2(250, 160)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

	_vfx_rect = TextureRect.new()
	_vfx_rect.position = Vector2(142, 22)
	_vfx_rect.size = Vector2(216, 216)
	_vfx_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vfx_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vfx_rect.modulate = Color(1.0, 1.0, 1.0, 0.72)
	_vfx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vfx_rect.visible = false
	_card.add_child(_vfx_rect)

	_skill_lbl = Label.new()
	_skill_lbl.position = Vector2(20, 16)
	_skill_lbl.size = Vector2(460, 38)
	_skill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_lbl.add_theme_font_override("font", _font)
	_skill_lbl.add_theme_font_size_override("font_size", 26)
	_skill_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.48))
	_skill_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06))
	_skill_lbl.add_theme_constant_override("outline_size", 5)
	_card.add_child(_skill_lbl)

	_die_tex = TextureRect.new()
	_die_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_die_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_die_tex.texture = _tex("res://assets/ui/rpg_systems/d20_duel/d20_normal.png")
	_die_tex.position = Vector2(182, 62)
	_die_tex.size = Vector2(136, 136)
	_die_tex.pivot_offset = Vector2(68, 68)
	_card.add_child(_die_tex)

	_die_num_lbl = Label.new()
	_die_num_lbl.position = Vector2(182, 106)
	_die_num_lbl.size = Vector2(136, 52)
	_die_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_die_num_lbl.add_theme_font_override("font", _font)
	_die_num_lbl.add_theme_font_size_override("font_size", 46)
	_die_num_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	_die_num_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06))
	_die_num_lbl.add_theme_constant_override("outline_size", 7)
	_card.add_child(_die_num_lbl)

	_math_lbl = Label.new()
	_math_lbl.position = Vector2(20, 206)
	_math_lbl.size = Vector2(460, 38)
	_math_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_math_lbl.add_theme_font_override("font", _font)
	_math_lbl.add_theme_font_size_override("font_size", 24)
	_math_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	_math_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06))
	_math_lbl.add_theme_constant_override("outline_size", 5)
	_card.add_child(_math_lbl)

	_banner_lbl = Label.new()
	_banner_lbl.position = Vector2(20, 254)
	_banner_lbl.size = Vector2(460, 48)
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_override("font", _font)
	_banner_lbl.add_theme_font_size_override("font_size", 32)
	_card.add_child(_banner_lbl)


func cancel() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
	if _die_strip_tw != null:
		_die_strip_tw.kill()
		_die_strip_tw = null
	if _vfx_strip_tw != null:
		_vfx_strip_tw.kill()
		_vfx_strip_tw = null
	_vfx_rect.visible = false
	visible = false


func play_outcome_burst(tier: String, die_val: int) -> void:
	## Fast non-blocking VFX burst for roll-first Fate Dice allocations!
	cancel()
	if tier != "breakthrough" and tier != "complication":
		return
	visible = true
	modulate = Color(1, 1, 1, 1)
	_card.visible = false
	if tier == "breakthrough":
		_flash_rect.color = Color(1.0, 0.85, 0.30, 0.16)
		AudioManager.play_sfx("nat20", 0.05)
		shake_requested.emit(5.0 if die_val >= 6 else 3.0, 0.16)
	else:
		_flash_rect.color = Color(0.85, 0.12, 0.15, 0.18)
		AudioManager.play_sfx("nat1", 0.06)
		shake_requested.emit(7.0, 0.20)
	_tw = create_tween()
	_tw.tween_property(_flash_rect, "color:a", 0.0, 0.32)
	_tw.tween_callback(func() -> void:
		_card.visible = true
		visible = false
	)


func play_roll(roll_data: Dictionary) -> void:
	cancel()
	_card.visible = true

	var skill_name: String = str(roll_data.get("skill", "CHECK")).to_upper()
	var dc_val: int = int(roll_data.get("dc", 12))
	var raw_die: int = int(roll_data.get("chosen_roll", 10))
	var computed_mod: int = int(roll_data.get("ability_mod", 0)) + int(roll_data.get("proficiency_bonus", 0)) + int(roll_data.get("item_bonus", 0))
	var modifier: int = int(roll_data.get("modifier", computed_mod))
	var total: int = int(roll_data.get("total", raw_die + modifier))
	var nat20: bool = bool(roll_data.get("nat20", false))
	var nat1: bool = bool(roll_data.get("nat1", false))
	var success: bool = bool(roll_data.get("success", false))

	visible = true
	modulate = Color(1, 1, 1, 1)
	_flash_rect.color = Color(1.0, 0.85, 0.35, 0.0)
	_vfx_rect.visible = false
	_card.scale = Vector2(0.85, 0.85)
	_die_tex.texture = _tex("res://assets/ui/rpg_systems/d20_duel/d20_normal.png")
	_die_tex.rotation_degrees = 0.0
	_skill_lbl.text = "%s check  (dc %d)" % [skill_name.to_lower(), dc_val]
	_math_lbl.text = "rolling..."
	_banner_lbl.text = ""

	AudioManager.play_sfx("dice", 0.08)

	_tw = create_tween()
	_tw.tween_property(_card, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Phase 1: True 8-frame 3D pixel-art d20 tumble strip (2 loops so it never freezes before Phase 2)
	_die_strip_tw = _play_strip_on_rect(_die_tex, "res://assets/vfx/d20_gothic_tumble_strip.png", 8, 16.0, 2, false)
	for step in range(6):
		_tw.tween_callback(func() -> void:
			_die_num_lbl.text = str(randi_range(1, 20))
		)
		_tw.tween_interval(0.08)

	# Phase 2: Impact + Hitstop + Face Swap
	_tw.tween_callback(func() -> void:
		if _die_strip_tw != null:
			_die_strip_tw.kill()
			_die_strip_tw = null
		_die_tex.rotation_degrees = 0.0
		_die_num_lbl.text = str(raw_die)
		var mod_op: String = "+" if modifier >= 0 else "-"
		_math_lbl.text = "%d %s %d = %d vs dc %d" % [raw_die, mod_op, absi(modifier), total, dc_val]
		roll_revealed.emit(roll_data)

		if nat20:
			_die_tex.texture = _tex("res://assets/ui/rpg_systems/d20_duel/d20_nat20.png")
			_vfx_strip_tw = _play_strip_on_rect(_vfx_rect, "res://assets/vfx/nat20_gold_burst_strip.png", 8, 14.0, 1, true)
			_banner_lbl.text = "nat 20 - critical breakthrough!"
			_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
			_flash_rect.color = Color(1.0, 0.85, 0.30, 0.28)
			AudioManager.play_sfx("nat20", 0.02)
			shake_requested.emit(10.0, 0.28)
		elif nat1:
			_die_tex.texture = _tex("res://assets/ui/rpg_systems/d20_duel/d20_nat1.png")
			_vfx_strip_tw = _play_strip_on_rect(_vfx_rect, "res://assets/vfx/nat1_crimson_shatter_strip.png", 8, 14.0, 1, true)
			_banner_lbl.text = "nat 1 - grave complication!"
			_banner_lbl.add_theme_color_override("font_color", Color(0.98, 0.30, 0.30))
			_flash_rect.color = Color(0.85, 0.12, 0.15, 0.30)
			AudioManager.play_sfx("nat1", 0.04)
			shake_requested.emit(12.0, 0.32)
		elif success:
			_die_tex.texture = _tex("res://assets/ui/rpg_systems/d20_duel/d20_normal.png")
			_banner_lbl.text = "success"
			_banner_lbl.add_theme_color_override("font_color", Color(0.50, 0.95, 0.62))
			AudioManager.play_sfx("nat20", 0.06)
			shake_requested.emit(4.0, 0.14)
		else:
			_die_tex.texture = _tex("res://assets/ui/rpg_systems/d20_duel/d20_normal.png")
			_banner_lbl.text = "fail-forward complication"
			_banner_lbl.add_theme_color_override("font_color", Color(0.96, 0.56, 0.36))
			AudioManager.play_sfx("nat1", 0.06)
			shake_requested.emit(6.0, 0.18)
	)
	_tw.tween_property(_flash_rect, "color:a", 0.0, 0.38)
	_tw.tween_interval(1.35)
	_tw.tween_property(self, "modulate:a", 0.0, 0.35)
	_tw.tween_callback(func() -> void:
		visible = false
	)


func _play_strip_on_rect(rect: TextureRect, strip_path: String, hframes: int = 8, fps: float = 14.0, loop_count: int = 1, hide_on_done: bool = true) -> Tween:
	var base_tex: Texture2D = _tex(strip_path)
	if base_tex == null:
		return null
	var fw: int = int(base_tex.get_width() / hframes)
	var fh: int = base_tex.get_height()
	var atlas := AtlasTexture.new()
	atlas.atlas = base_tex
	atlas.region = Rect2(0, 0, fw, fh)
	rect.texture = atlas
	rect.visible = true
	var total_frames: int = hframes * maxi(1, loop_count)
	var duration: float = float(total_frames) / maxf(1.0, fps)
	var stw := create_tween()
	stw.tween_method(
		func(step: float) -> void:
			var idx: int = mini(int(floor(step)), total_frames - 1) % hframes
			atlas.region = Rect2(idx * fw, 0, fw, fh),
		0.0, float(total_frames), duration
	)
	if hide_on_done:
		stw.tween_callback(func() -> void: rect.visible = false)
	return stw
