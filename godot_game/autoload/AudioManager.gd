extends Node

## Dual-deck adaptive crossfading music engine + Layer 1 Character Themes +
## Layer 2 25-Character Musical Entrance Stingers (music-box, clockwork harpsichord,
## iron cathedral bell, abyssal brass, gothic chord swell) + subtle Quill Ticks + 16-bit SFX.
## 100% native Godot, zero external TTS or sidecar required.

const MUSIC_PATHS := {
	"01_starting_screen":    "res://assets/audio/music/loops/01_starting_screen_loop.ogg",
	"02_loading_screen":     "res://assets/audio/music/loops/02_loading_screen_loop.ogg",
	"03_tavern_camp":        "res://assets/audio/music/loops/03_tavern_camp_loop.ogg",
	"04_gothic_exploration": "res://assets/audio/music/loops/04_gothic_exploration_loop.ogg",
	"05_mystery_tension":    "res://assets/audio/music/loops/05_mystery_tension_loop.ogg",
	"06_boss_showdown":      "res://assets/audio/music/loops/06_boss_showdown_loop.ogg",
	"07_tragedy_betrayal":   "res://assets/audio/music/loops/07_tragedy_betrayal_loop.ogg",
	"08_chill_menu":         "res://assets/audio/music/loops/08_chill_menu_loop.ogg",
	"09_elite_battle":       "res://assets/audio/music/loops/09_elite_battle_loop.ogg",
	"10_revenge_battle":     "res://assets/audio/music/loops/10_revenge_battle_loop.ogg",
}

const MUSIC_FALLBACK_PATHS := {
	"01_starting_screen":    "res://assets/audio/music/01_starting_screen.mp3",
	"02_loading_screen":     "res://assets/audio/music/02_loading_screen.ogg",
	"03_tavern_camp":        "res://assets/audio/music/03_tavern_camp.mp3",
	"04_gothic_exploration": "res://assets/audio/music/04_gothic_exploration.mp3",
	"05_mystery_tension":    "res://assets/audio/music/05_mystery_tension.ogg",
	"06_boss_showdown":      "res://assets/audio/music/06_boss_showdown.mp3",
	"07_tragedy_betrayal":   "res://assets/audio/music/07_tragedy_betrayal.mp3",
	"08_chill_menu":         "res://assets/audio/music/08_chill_menu.ogg",
	"09_elite_battle":       "res://assets/audio/music/09_elite_battle.mp3",
	"10_revenge_battle":     "res://assets/audio/music/10_revenge_battle.mp3",
}

const MUSIC_TRACK_TRIM_DB := {
	"08_chill_menu": -12.0,
}

const SFX_PATHS := {
	# Classic UI & Dice SFX
	"click":          "res://assets/audio/sfx/poski_16bit/click.wav",
	"hover":          "res://assets/audio/sfx/poski_16bit/hover.wav",
	"page":           "res://assets/audio/sfx/poski_16bit/page.wav",
	"coin":           "res://assets/audio/sfx/poski_16bit/coin.wav",
	"dice":           "res://assets/audio/sfx/poski_16bit/dice.wav",
	"nat20":          "res://assets/audio/sfx/poski_16bit/nat20.wav",
	"nat1":           "res://assets/audio/sfx/poski_16bit/nat1.wav",
	"potion":         "res://assets/audio/sfx/poski_16bit/potion.wav",
	# Combat Die Faces & Mechanics
	"strike":         "res://assets/audio/sfx/combat/strike.wav",
	"strike_heavy":   "res://assets/audio/sfx/combat/strike_heavy.wav",
	"cleave":         "res://assets/audio/sfx/combat/cleave.wav",
	"execute":        "res://assets/audio/sfx/combat/execute.wav",
	"ranged":         "res://assets/audio/sfx/combat/ranged.wav",
	"vampiric":       "res://assets/audio/sfx/combat/vampiric.wav",
	"shield":         "res://assets/audio/sfx/combat/shield.wav",
	"shield_all":     "res://assets/audio/sfx/combat/shield_all.wav",
	"shield_block":   "res://assets/audio/sfx/combat/shield_block.wav",
	"heal":           "res://assets/audio/sfx/combat/heal.wav",
	"heal_all":       "res://assets/audio/sfx/combat/heal_all.wav",
	"poison":         "res://assets/audio/sfx/combat/poison.wav",
	"poison_tick":    "res://assets/audio/sfx/combat/poison_tick.wav",
	"shock":          "res://assets/audio/sfx/combat/shock.wav",
	"empower":        "res://assets/audio/sfx/combat/empower.wav",
	"cleanse":        "res://assets/audio/sfx/combat/cleanse.wav",
	"copy_die":       "res://assets/audio/sfx/combat/copy_die.wav",
	"steal_shield":   "res://assets/audio/sfx/combat/steal_shield.wav",
	"curse_flip":     "res://assets/audio/sfx/combat/curse_flip.wav",
	"hollowed":       "res://assets/audio/sfx/combat/hollowed.wav",
	"blank":          "res://assets/audio/sfx/combat/blank.wav",
	"ward_block":     "res://assets/audio/sfx/combat/ward_block.wav",
	# Gendered & Creature Hurt / Death Vocals
	"hurt_female_1":  "res://assets/audio/sfx/combat/hurt_female_1.wav",
	"hurt_female_2":  "res://assets/audio/sfx/combat/hurt_female_2.wav",
	"hurt_female_3":  "res://assets/audio/sfx/combat/hurt_female_3.wav",
	"death_female":   "res://assets/audio/sfx/combat/death_female.wav",
	"hurt_male_1":    "res://assets/audio/sfx/combat/hurt_male_1.wav",
	"hurt_male_2":    "res://assets/audio/sfx/combat/hurt_male_2.wav",
	"hurt_male_3":    "res://assets/audio/sfx/combat/hurt_male_3.wav",
	"death_male":     "res://assets/audio/sfx/combat/death_male.wav",
	"hurt_creature_1":"res://assets/audio/sfx/combat/hurt_creature_1.wav",
	"hurt_creature_2":"res://assets/audio/sfx/combat/hurt_creature_2.wav",
	"death_creature": "res://assets/audio/sfx/combat/death_creature.wav",
	"hurt_ethereal":  "res://assets/audio/sfx/combat/hurt_ethereal.wav",
	"death_ethereal": "res://assets/audio/sfx/combat/death_ethereal.wav",
	# Items, Relics, Nodes & Tactical Controls
	"lock":           "res://assets/audio/sfx/combat/lock.wav",
	"unlock":         "res://assets/audio/sfx/combat/unlock.wav",
	"undo":           "res://assets/audio/sfx/combat/undo.wav",
	"end_turn":       "res://assets/audio/sfx/combat/end_turn.wav",
	"forge_anvil":    "res://assets/audio/sfx/combat/forge_anvil.wav",
	"relic_pickup":   "res://assets/audio/sfx/combat/relic_pickup.wav",
	"tavern_heal":    "res://assets/audio/sfx/combat/tavern_heal.wav",
	"promote":        "res://assets/audio/sfx/combat/promote.wav",
	"recruit":        "res://assets/audio/sfx/combat/recruit.wav",
	"curio":          "res://assets/audio/sfx/combat/curio.wav",
	"revive":         "res://assets/audio/sfx/combat/revive.wav",
	"victory":        "res://assets/audio/sfx/combat/victory.wav",
	"defeat":         "res://assets/audio/sfx/combat/defeat.wav",
	"coin_pickup":    "res://assets/audio/sfx/combat/coin_pickup.wav",
	"map_step":       "res://assets/audio/sfx/combat/map_step.wav",
}

const CHARACTER_VOICE_PROFILE := {
	"mc_default":        {"kind": "female",   "pitch": 1.05},
	"feathered_armor":   {"kind": "female",   "pitch": 0.94},
	"alchemist_boss":    {"kind": "female",   "pitch": 0.96},
	"gnome_tinkerer":    {"kind": "male",     "pitch": 1.14},
	"elder_arcanist":    {"kind": "male",     "pitch": 0.90},
	"fiddlestik":        {"kind": "creature", "pitch": 1.06},
	"jinn":              {"kind": "creature", "pitch": 0.94},
	"emerald_sorceress": {"kind": "female",   "pitch": 0.92},
	"empress":           {"kind": "female",   "pitch": 0.90},
	"lumi":              {"kind": "ethereal", "pitch": 1.10},
	"baski":             {"kind": "female",   "pitch": 1.04},
	"rouge":             {"kind": "female",   "pitch": 1.04},
	"stephan":           {"kind": "male",     "pitch": 0.96},
	"sova":              {"kind": "male",     "pitch": 0.98},
	"celeste":           {"kind": "female",   "pitch": 1.06},
	"vex":               {"kind": "creature", "pitch": 1.18},
	"brynn":             {"kind": "male",     "pitch": 0.85},
	"kora":              {"kind": "female",   "pitch": 1.08},
	"brigette":          {"kind": "female",   "pitch": 0.93},
	"eclipse_light":     {"kind": "female",   "pitch": 1.08},
	"eclipse_shadow":    {"kind": "female",   "pitch": 0.88},
	"pale_inquisitor":   {"kind": "female",   "pitch": 0.91},
	"eye_tyrant":        {"kind": "creature", "pitch": 0.78},
	"spore_empress":     {"kind": "female",   "pitch": 0.89},
	"shadow_duelist":    {"kind": "male",     "pitch": 0.95},
}

const SYNTH_SR := 24000
const VOICE_FADE_SEC := 0.2
const VOICE_GLOBAL_COOLDOWN_SEC := 2.8
const VOICE_ACTOR_COOLDOWN_SEC := 6.0
const VOICE_LINE_COOLDOWN_SEC := 14.0
const VOICE_VOCAL_COOLDOWN_SEC := 0.35

var _deck_a: AudioStreamPlayer
var _deck_b: AudioStreamPlayer
var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _motif_player: AudioStreamPlayer
var _hero_voice_player: AudioStreamPlayer2D
var _narrator_player: AudioStreamPlayer
var _vocal_sfx_player: AudioStreamPlayer2D
var _blip_player: AudioStreamPlayer
var _active_is_a := true
var _amb_active_is_a := true
var _current_track := ""
var _current_ambience := ""
var _sfx_players: Array[AudioStreamPlayer2D] = []
var _sfx_idx := 0
var _sfx_cache: Dictionary = {}
var _motif_cache: Dictionary = {}
var _quill_cache: Dictionary = {}
var _voice_cache: Dictionary = {}
var _amb_cache: Dictionary = {}
var _sub_thud_wav: AudioStreamWAV
var _music_base_db := -12.0
var _is_ducked := false
var _music_tween: Tween
var _duck_tween: Tween
var _amb_tween: Tween
var _lpf_tween: Tween
var _voice_reverb: AudioEffectReverb
var _sfx_reverb: AudioEffectReverb
var _music_lpf: AudioEffectLowPassFilter
var _is_music_muffled := false
var _current_reverb_zone: String = "default"
var _manual_ducked := false
var _voice_ducked := false
var _current_duck_db := 0.0
var _audio_epoch: int = 0
var _pending_sfx: Array[Dictionary] = []
var _pending_vocal: Dictionary = {}
var _last_any_voice_sec: float = -999.0
var _last_vocal_sec: float = -999.0
var _voice_actor_cd: Dictionary = {}
var _voice_line_cd: Dictionary = {}
var _clock_override_sec: float = -1.0
var motifs_enabled := true
var voices_enabled := true
var quill_ticks_enabled := true
var _bus_pcts := {"Master": 45.0, "Music": 15.0, "Voice": 65.0, "SFX": 38.0}


func _exit_tree() -> void:
	stop_all()
	_voice_reverb = null
	_sfx_reverb = null
	_music_lpf = null


func stop_all() -> void:
	_audio_epoch += 1
	_manual_ducked = false
	_voice_ducked = false
	_is_ducked = false
	_is_music_muffled = false
	_current_duck_db = 0.0
	_pending_sfx.clear()
	_pending_vocal.clear()
	reset_voice_cooldowns()
	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null
	if _duck_tween != null:
		_duck_tween.kill()
		_duck_tween = null
	if _amb_tween != null:
		_amb_tween.kill()
		_amb_tween = null
	if _lpf_tween != null:
		_lpf_tween.kill()
		_lpf_tween = null
	if _music_lpf != null:
		_music_lpf.cutoff_hz = 20500.0
	for p in [_deck_a, _deck_b, _amb_a, _amb_b, _motif_player, _narrator_player, _blip_player]:
		if p != null:
			p.stop()
			p.stream = null
	for p2 in [_hero_voice_player, _vocal_sfx_player]:
		if p2 != null:
			p2.stop()
			p2.stream = null
	for sp in _sfx_players:
		if sp != null:
			sp.stop()
			sp.stream = null
	_current_track = ""
	_current_ambience = ""
	_sfx_cache.clear()
	_motif_cache.clear()
	_quill_cache.clear()
	_voice_cache.clear()
	_amb_cache.clear()
	_sub_thud_wav = null


func _ready() -> void:
	set_bus_volume_pct("Master", 45.0)
	set_bus_volume_pct("Music", 15.0)
	set_bus_volume_pct("Voice", 65.0)
	set_bus_volume_pct("SFX", 38.0)

	var v_idx: int = AudioServer.get_bus_index("Voice")
	if v_idx >= 0:
		_voice_reverb = AudioEffectReverb.new()
		_voice_reverb.room_size = 0.28
		_voice_reverb.damping = 0.55
		_voice_reverb.wet = 0.07
		AudioServer.add_bus_effect(v_idx, _voice_reverb)

	var s_idx: int = AudioServer.get_bus_index("SFX")
	if s_idx >= 0:
		_sfx_reverb = AudioEffectReverb.new()
		_sfx_reverb.room_size = 0.24
		_sfx_reverb.damping = 0.62
		_sfx_reverb.wet = 0.04
		AudioServer.add_bus_effect(s_idx, _sfx_reverb)

	var m_idx: int = AudioServer.get_bus_index("Music")
	if m_idx >= 0:
		for ei in range(AudioServer.get_bus_effect_count(m_idx)):
			var eff := AudioServer.get_bus_effect(m_idx, ei)
			if eff is AudioEffectLowPassFilter:
				_music_lpf = eff as AudioEffectLowPassFilter
				break
		if _music_lpf == null:
			_music_lpf = AudioEffectLowPassFilter.new()
			_music_lpf.cutoff_hz = 20500.0
			_music_lpf.resonance = 0.5
			AudioServer.add_bus_effect(m_idx, _music_lpf)

	_deck_a = AudioStreamPlayer.new()
	_deck_a.bus = &"Music"
	add_child(_deck_a)

	_deck_b = AudioStreamPlayer.new()
	_deck_b.bus = &"Music"
	add_child(_deck_b)

	_amb_a = AudioStreamPlayer.new()
	_amb_a.bus = &"Ambience"
	_amb_a.volume_db = -42.0
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.bus = &"Ambience"
	_amb_b.volume_db = -42.0
	add_child(_amb_b)

	_motif_player = AudioStreamPlayer.new()
	_motif_player.bus = &"Voice"
	_motif_player.volume_db = -7.0
	add_child(_motif_player)

	# All 166 voicelines (150 hero + 12 narrator + 4 cutscenes) are normalized to -16.0 dBFS active speech RMS,
	# so every player runs at exact 0.0 dB on Godot's adjustable "Voice" bus!
	_hero_voice_player = AudioStreamPlayer2D.new()
	_hero_voice_player.bus = &"Voice"
	_hero_voice_player.volume_db = 0.0
	_hero_voice_player.max_distance = 4000.0
	_hero_voice_player.attenuation = 0.0001
	_hero_voice_player.panning_strength = 1.5
	_hero_voice_player.position = Vector2(960.0, 540.0)
	add_child(_hero_voice_player)

	_narrator_player = AudioStreamPlayer.new()
	_narrator_player.bus = &"Voice"
	_narrator_player.volume_db = 0.0
	add_child(_narrator_player)

	# Single dedicated vocal-reaction channel (for enemy/death groans) governed by its own 1-groan cooldown!
	_vocal_sfx_player = AudioStreamPlayer2D.new()
	_vocal_sfx_player.bus = &"Voice"
	_vocal_sfx_player.volume_db = -2.0
	_vocal_sfx_player.max_distance = 4000.0
	_vocal_sfx_player.attenuation = 0.0001
	_vocal_sfx_player.panning_strength = 1.5
	_vocal_sfx_player.position = Vector2(960.0, 540.0)
	add_child(_vocal_sfx_player)

	_blip_player = AudioStreamPlayer.new()
	_blip_player.bus = &"Voice"
	_blip_player.volume_db = -9.0
	add_child(_blip_player)

	for i in range(12):
		var p := AudioStreamPlayer2D.new()
		p.bus = &"SFX"
		p.max_distance = 4000.0
		p.attenuation = 0.0001
		p.panning_strength = 1.5
		p.position = Vector2(960.0, 540.0)
		add_child(p)
		_sfx_players.append(p)


func _load_audio_stream(res_path: String) -> AudioStream:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var ext := abs_path.get_extension().to_lower()
	if ext == "mp3":
		var f := FileAccess.open(abs_path, FileAccess.READ)
		if f == null:
			return null
		var s := AudioStreamMP3.new()
		s.data = f.get_buffer(f.get_length())
		s.loop = true
		return s
	elif ext == "ogg":
		var s := AudioStreamOggVorbis.load_from_file(abs_path)
		if s:
			s.loop = true
		return s
	elif ext == "wav":
		return _load_wav_file(abs_path)
	return null


func _load_wav_file(abs_path: String) -> AudioStreamWAV:
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return null
	var bytes := f.get_buffer(f.get_length())
	return parse_wav_bytes(bytes)


static func parse_wav_bytes(bytes: PackedByteArray) -> AudioStreamWAV:
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null

	var pos := 12
	var channels := 0
	var sample_rate := 0
	var bits_per_sample := 0
	var found_fmt := false
	var data_offset := 44
	var data_size := 0
	var found_data := false
	while pos + 8 <= bytes.size():
		var chunk_id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(pos + 4)
		var payload_pos := pos + 8
		if chunk_id == "fmt " and chunk_size >= 16 and payload_pos + 16 <= bytes.size():
			channels = bytes.decode_u16(payload_pos + 2)
			sample_rate = bytes.decode_u32(payload_pos + 4)
			bits_per_sample = bytes.decode_u16(payload_pos + 14)
			found_fmt = true
		elif chunk_id == "data":
			data_offset = payload_pos
			data_size = mini(chunk_size, bytes.size() - data_offset)
			found_data = true
		if found_fmt and found_data:
			break
		pos += 8 + chunk_size + (chunk_size & 1)
	if not found_fmt or not found_data or channels == 0 or channels > 2 or sample_rate == 0:
		return null
	if data_size <= 0 or data_offset + data_size > bytes.size():
		return null

	var wav := AudioStreamWAV.new()
	wav.mix_rate = sample_rate
	wav.stereo = (channels == 2)
	if bits_per_sample == 16:
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = bytes.slice(data_offset, data_offset + data_size)
	elif bits_per_sample == 24:
		var samples: int = int(data_size / 3)
		var out := PackedByteArray()
		out.resize(samples * 2)
		for i in range(samples):
			out[i * 2] = bytes[data_offset + i * 3 + 1]
			out[i * 2 + 1] = bytes[data_offset + i * 3 + 2]
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = out
	elif bits_per_sample == 8:
		wav.format = AudioStreamWAV.FORMAT_8_BITS
		wav.data = bytes.slice(data_offset, data_offset + data_size)
	else:
		return null
	return wav


func play_character_theme(character_id: String, fallback_state: String, crossfade_sec: float = 1.6) -> void:
	## Layer 1: Checks for a custom drop-in track `res://assets/audio/music/themes/<character_id>.ogg`
	## first, otherwise crossfades smoothly into the character's mapped gothic theme.
	var custom_ogg: String = "res://assets/audio/music/themes/%s.ogg" % character_id
	if FileAccess.file_exists(ProjectSettings.globalize_path(custom_ogg)):
		var key: String = "char_theme_" + character_id
		if key == _current_track:
			return
		var st := _load_audio_stream(custom_ogg)
		if st != null:
			_crossfade_stream(key, st, crossfade_sec)
			return
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var cmeta: Dictionary = heroes_cat.get(character_id, {})
	var track_id: String = str(cmeta.get("theme", fallback_state))
	if not MUSIC_PATHS.has(track_id):
		track_id = fallback_state
	play_music(track_id, crossfade_sec)


func play_music(state_id: String, crossfade_sec: float = 1.4) -> void:
	if state_id == _current_track:
		return
	var path: String = MUSIC_PATHS.get(state_id, MUSIC_PATHS["04_gothic_exploration"])
	var stream := _load_audio_stream(path)
	if stream == null:
		var fb_path: String = MUSIC_FALLBACK_PATHS.get(state_id, MUSIC_FALLBACK_PATHS["04_gothic_exploration"])
		stream = _load_audio_stream(fb_path)
	if stream == null:
		return
	_crossfade_stream(state_id, stream, crossfade_sec)


func _crossfade_stream(track_key: String, stream: AudioStream, crossfade_sec: float) -> void:
	_current_track = track_key
	var incoming := _deck_b if _active_is_a else _deck_a
	var outgoing := _deck_a if _active_is_a else _deck_b
	_active_is_a = not _active_is_a

	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null

	var target_db: float = float(MUSIC_TRACK_TRIM_DB.get(track_key, 0.0))
	incoming.stop()
	incoming.stream = stream
	incoming.volume_db = -42.0
	incoming.play()

	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", target_db, crossfade_sec)
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -40.0, crossfade_sec)
		_music_tween.chain().tween_callback(outgoing.stop)


func stop_motif() -> void:
	if _motif_player != null:
		_motif_player.stop()


func play_character_motif(character_id: String) -> void:
	## Layer 2: Synthesizes (and caches) a lush 1.5-2.5s musical entrance motif unique to
	## each of Poski's 25 characters (musicbox, harpsichord pluck, iron bell, abyssal brass, gothic chord).
	if not motifs_enabled or _motif_player == null:
		return
	if not _motif_cache.has(character_id):
		_motif_cache[character_id] = _synth_character_motif(character_id)
	var wav: AudioStreamWAV = _motif_cache[character_id]
	if wav == null:
		return
	_motif_player.stop()
	_motif_player.stream = wav
	_motif_player.play()


func play_quill_tick(character_id: String, expression: String = "calm") -> void:
	## Optional subtle gothic quill/parchment tick pitched gently per character.
	if not quill_ticks_enabled or _blip_player == null:
		return
	if not _quill_cache.has(character_id):
		var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
		var cmeta: Dictionary = heroes_cat.get(character_id, {})
		var motif: Dictionary = cmeta.get("motif", {})
		var hz: float = float(motif.get("blip_hz", 230.0))
		_quill_cache[character_id] = _synth_quill_tick(hz)
	var wav: AudioStreamWAV = _quill_cache[character_id]
	if wav == null:
		return
	var expr_pitch: float = 1.06 if expression == "aggression" else (0.93 if expression == "sadness" else 1.0)
	_blip_player.stream = wav
	_blip_player.pitch_scale = expr_pitch * randf_range(0.95, 1.05)
	_blip_player.play()


func _synth_character_motif(character_id: String) -> AudioStreamWAV:
	var heroes_cat: Dictionary = RogueliteCatalog.get_heroes()
	var cmeta: Dictionary = heroes_cat.get(character_id, heroes_cat["feathered_armor"])
	var motif: Dictionary = cmeta.get("motif", {"instrument": "musicbox", "notes": [440.0, 523.25, 659.25], "step": 0.18})
	var inst: String = str(motif.get("instrument", "musicbox"))
	var notes: Array = motif.get("notes", [440.0, 523.25])
	var step_s: float = float(motif.get("step", 0.18))

	var total_sec: float = 2.0 if inst == "chord" or inst == "abyss" else (float(notes.size()) * step_s + 1.25)
	var total_n: int = int(SYNTH_SR * clampf(total_sec, 1.2, 2.8))
	var buf := PackedFloat32Array()
	buf.resize(total_n)

	if inst == "chord":
		var n_len: int = mini(total_n, int(SYNTH_SR * 1.9))
		var inv_cnt: float = 1.0 / maxf(1.0, float(notes.size()))
		for i in range(n_len):
			var t: float = float(i) / float(SYNTH_SR)
			var env: float = minf(1.0, t / 0.22) * exp(-maxf(0.0, t - 0.45) / 0.72)
			var s: float = 0.0
			for f_raw in notes:
				var f: float = float(f_raw)
				s += sin(TAU * f * t) + 0.38 * sin(TAU * f * 2.0 * t) + 0.16 * sin(TAU * f * 3.0 * t)
			buf[i] += s * inv_cnt * env * 0.26
	else:
		for ni in range(notes.size()):
			var f: float = float(notes[ni])
			var start_i: int = int(float(ni) * step_s * float(SYNTH_SR))
			var note_dur: float = 1.25 if inst == "bell" or inst == "abyss" else 0.95
			var n_len: int = mini(total_n - start_i, int(SYNTH_SR * note_dur))
			if n_len <= 0:
				continue
			if inst == "pluck":
				var period: int = maxi(2, int(float(SYNTH_SR) / maxf(60.0, f)))
				var ring := PackedFloat32Array()
				ring.resize(period)
				var rng := RandomNumberGenerator.new()
				rng.seed = int(f * 100.0) + ni
				for k in range(period):
					ring[k] = rng.randf_range(-1.0, 1.0)
				var r_idx: int = 0
				for i in range(n_len):
					var nxt: int = (r_idx + 1) % period
					var v: float = 0.990 * 0.5 * (ring[r_idx] + ring[nxt])
					ring[r_idx] = v
					r_idx = nxt
					var env: float = exp(-(float(i) / float(SYNTH_SR)) / 0.38)
					buf[start_i + i] += v * env * 0.34
			elif inst == "bell":
				for i in range(n_len):
					var t: float = float(i) / float(SYNTH_SR)
					var atk: float = minf(1.0, t / 0.005)
					var s: float = (0.35 * sin(TAU * f * 0.5 * t) * exp(-t / 1.0)
						+ 0.65 * sin(TAU * f * t) * exp(-t / 0.85)
						+ 0.40 * sin(TAU * f * 1.183 * t) * exp(-t / 0.65)
						+ 0.30 * sin(TAU * f * 2.0 * t) * exp(-t / 0.42))
					buf[start_i + i] += s * atk * 0.20
			elif inst == "abyss":
				for i in range(n_len):
					var t: float = float(i) / float(SYNTH_SR)
					var env: float = minf(1.0, t / 0.18) * exp(-maxf(0.0, t - 0.35) / 0.65)
					var s: float = sin(TAU * f * t) + 0.50 * sin(TAU * f * 1.5 * t) + 0.25 * sin(TAU * f * 2.01 * t)
					buf[start_i + i] += tanh(s * 0.85) * env * 0.28
			else: # musicbox
				for i in range(n_len):
					var t: float = float(i) / float(SYNTH_SR)
					var atk: float = minf(1.0, t / 0.004)
					var env: float = atk * exp(-t / 0.48)
					var s: float = sin(TAU * f * t) + 0.32 * sin(TAU * f * 2.0 * t) * exp(-t / 0.22) + 0.15 * sin(TAU * f * 3.98 * t) * exp(-t / 0.08)
					buf[start_i + i] += s * env * 0.26

	return _floats_to_wav(buf, SYNTH_SR)


func _synth_quill_tick(freq: float) -> AudioStreamWAV:
	var dur: float = 0.040
	var n: int = int(SYNTH_SR * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 17.0)
	var lp: float = 0.0
	var alpha: float = clampf(freq / 2200.0, 0.08, 0.65)
	for i in range(n):
		var t: float = float(i) / float(SYNTH_SR)
		var env: float = exp(-t / (dur * 0.28)) * minf(1.0, float(i) / (float(SYNTH_SR) * 0.003))
		var body: float = sin(TAU * (freq * (1.0 - 0.18 * t / dur)) * t)
		lp += alpha * (rng.randf_range(-1.0, 1.0) - lp)
		buf[i] = (body * 0.65 + lp * 0.35) * env * 0.28
	return _floats_to_wav(buf, SYNTH_SR)


static func _floats_to_wav(samples: PackedFloat32Array, sr: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = int(clampf(samples[i], -0.98, 0.98) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.mix_rate = sr
	wav.stereo = false
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = data
	return wav


func _apply_pan(player: AudioStreamPlayer2D, pan: float) -> void:
	if player != null:
		player.position = Vector2(960.0 + clampf(pan, -0.85, 0.85) * 960.0, 540.0)


func play_sfx(sfx_name: String, pitch_jitter: float = 0.05, pitch_mult: float = 1.0, pan: float = 0.0, vol_db: float = 0.0) -> void:
	if not _sfx_cache.has(sfx_name):
		var p: String = SFX_PATHS.get(sfx_name, "")
		if p.is_empty():
			return
		var st := _load_audio_stream(p)
		if st == null:
			return
		_sfx_cache[sfx_name] = st
	var player := _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	_apply_pan(player, pan)
	player.stream = _sfx_cache[sfx_name]
	player.volume_db = vol_db
	player.pitch_scale = clampf(pitch_mult * randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter), 0.65, 1.45)
	player.play()


func play_sub_thud(strength: float = 0.7, pan: float = 0.0) -> void:
	if _sfx_players.is_empty():
		return
	if _sub_thud_wav == null:
		var dur: float = 0.14
		var n: int = int(SYNTH_SR * dur)
		var buf := PackedFloat32Array()
		buf.resize(n)
		var phase: float = 0.0
		for i in range(n):
			var t: float = float(i) / float(SYNTH_SR)
			var freq: float = 38.0 + (95.0 - 38.0) * exp(-t / 0.035)
			phase += TAU * freq / float(SYNTH_SR)
			var env: float = minf(1.0, t / 0.004) * exp(-t / 0.045)
			buf[i] = sin(phase) * env * 0.65
		_sub_thud_wav = _floats_to_wav(buf, SYNTH_SR)
	var player := _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	_apply_pan(player, pan)
	player.stream = _sub_thud_wav
	player.pitch_scale = 1.0
	player.volume_db = -10.0 + clampf(strength, 0.0, 1.0) * 4.5
	player.play()


func _process(delta: float) -> void:
	var speaking: bool = is_anyone_speaking()
	if speaking != _voice_ducked:
		_voice_ducked = speaking
		_apply_music_duck()
	if not _pending_vocal.is_empty():
		_pending_vocal["t"] = float(_pending_vocal["t"]) - delta
		if float(_pending_vocal["t"]) <= 0.0:
			var pv: Dictionary = _pending_vocal.duplicate()
			_pending_vocal.clear()
			_play_vocal_now(str(pv.get("sfx", "")), float(pv.get("pitch", 1.0)), bool(pv.get("force", false)), str(pv.get("actor_id", "")), str(pv.get("kind", "hurt")), float(pv.get("pan", 0.0)))
	if _pending_sfx.is_empty():
		return
	var i: int = _pending_sfx.size() - 1
	while i >= 0:
		var item: Dictionary = _pending_sfx[i]
		item["t"] = float(item["t"]) - delta
		if float(item["t"]) <= 0.0:
			_pending_sfx.remove_at(i)
			play_sfx(str(item["sfx"]), float(item["jitter"]), float(item["pitch"]), float(item.get("pan", 0.0)), float(item.get("vol_db", 0.0)))
		i -= 1


func play_sfx_delayed(sfx_name: String, delay_sec: float, pitch_jitter: float = 0.05, pitch_mult: float = 1.0, pan: float = 0.0, vol_db: float = 0.0) -> void:
	if delay_sec <= 0.005 or not is_inside_tree():
		play_sfx(sfx_name, pitch_jitter, pitch_mult, pan, vol_db)
		return
	_pending_sfx.append({"sfx": sfx_name, "t": delay_sec, "jitter": pitch_jitter, "pitch": pitch_mult, "pan": pan, "vol_db": vol_db})


func get_vocal_sfx_for_actor(actor_id: String, reaction_kind: String) -> Dictionary:
	var prof: Dictionary = CHARACTER_VOICE_PROFILE.get(actor_id, {"kind": "male", "pitch": 1.0})
	var vkind: String = str(prof.get("kind", "male"))
	var pitch: float = float(prof.get("pitch", 1.0))
	var sfx_id: String = ""
	if reaction_kind == "death":
		match vkind:
			"female":   sfx_id = "death_female"
			"creature": sfx_id = "death_creature"
			"ethereal": sfx_id = "death_ethereal"
			_:          sfx_id = "death_male"
	else:
		match vkind:
			"female":   sfx_id = "hurt_female_%d" % randi_range(1, 3)
			"creature": sfx_id = "hurt_creature_%d" % randi_range(1, 2)
			"ethereal": sfx_id = "hurt_ethereal"
			_:          sfx_id = "hurt_male_%d" % randi_range(1, 3)
	return {"sfx": sfx_id, "pitch": pitch, "kind": vkind}


func _now_sec() -> float:
	if _clock_override_sec >= 0.0:
		return _clock_override_sec
	return float(Time.get_ticks_msec()) * 0.001


func reset_voice_cooldowns() -> void:
	_last_any_voice_sec = -999.0
	_last_vocal_sec = -999.0
	_voice_actor_cd.clear()
	_voice_line_cd.clear()


func is_voice_on_cooldown(vtype: String, actor_id: String, key: String, force: bool = false) -> bool:
	var now: float = _now_sec()
	if vtype == "vocal":
		if force:
			return false
		if (now - _last_vocal_sec) < VOICE_VOCAL_COOLDOWN_SEC:
			return true
		var vkey: String = "vocal:%s:%s" % [actor_id, key]
		return (now - float(_voice_line_cd.get(vkey, -999.0))) < VOICE_VOCAL_COOLDOWN_SEC
	if force:
		if vtype == "hero" and key == "select":
			var skey: String = "hero:%s:%s" % [actor_id, key]
			return (now - float(_voice_line_cd.get(skey, -999.0))) < 0.65
		return false
	if (now - _last_any_voice_sec) < VOICE_GLOBAL_COOLDOWN_SEC:
		return true
	if vtype == "narrator":
		var nkey: String = "narr:%s" % key
		return (now - float(_voice_line_cd.get(nkey, -999.0))) < VOICE_LINE_COOLDOWN_SEC
	if vtype == "hero":
		var lkey: String = "hero:%s:%s" % [actor_id, key]
		if (now - float(_voice_line_cd.get(lkey, -999.0))) < VOICE_LINE_COOLDOWN_SEC:
			return true
		if (now - float(_voice_actor_cd.get(actor_id, -999.0))) < VOICE_ACTOR_COOLDOWN_SEC:
			return true
		return false
	return false


func _mark_voice_played(vtype: String, actor_id: String, key: String) -> void:
	var now: float = _now_sec()
	if vtype == "vocal":
		_last_vocal_sec = now
		_voice_line_cd["vocal:%s:%s" % [actor_id, key]] = now
		return
	_last_any_voice_sec = now
	if vtype == "narrator":
		_voice_line_cd["narr:%s" % key] = now
	elif vtype == "hero":
		_voice_actor_cd[actor_id] = now
		_voice_line_cd["hero:%s:%s" % [actor_id, key]] = now


func is_anyone_speaking() -> bool:
	return ((_hero_voice_player != null and _hero_voice_player.playing)
		or (_narrator_player != null and _narrator_player.playing))


func active_speaker_count() -> int:
	var n: int = 0
	if _hero_voice_player != null and _hero_voice_player.playing:
		n += 1
	if _narrator_player != null and _narrator_player.playing:
		n += 1
	return n


static func apply_wav_fade(wav: AudioStreamWAV, fade_sec: float = VOICE_FADE_SEC) -> AudioStreamWAV:
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS or wav.mix_rate <= 0 or fade_sec <= 0.0:
		return wav
	var channels: int = 2 if wav.stereo else 1
	var frame_count: int = wav.data.size() / (2 * channels)
	var fade_frames: int = mini(int(float(wav.mix_rate) * fade_sec), frame_count / 2)
	if fade_frames <= 1:
		return wav
	var data: PackedByteArray = wav.data.duplicate()
	for i in range(fade_frames):
		var g_in: float = 0.5 * (1.0 - cos(PI * float(i) / float(fade_frames)))
		for ch in range(channels):
			var off_in: int = (i * channels + ch) * 2
			data.encode_s16(off_in, int(round(float(data.decode_s16(off_in)) * g_in)))
		var j: int = frame_count - 1 - i
		var g_out: float = 0.5 * (1.0 - cos(PI * float(i) / float(fade_frames)))
		for ch in range(channels):
			var off_out: int = (j * channels + ch) * 2
			data.encode_s16(off_out, int(round(float(data.decode_s16(off_out)) * g_out)))
	wav.data = data
	return wav


func play_hero_voice(hero_id: String, line_key: String, force: bool = false, pan: float = 0.0) -> void:
	if not voices_enabled or _hero_voice_player == null or hero_id.is_empty() or line_key.is_empty():
		return
	if is_voice_on_cooldown("hero", hero_id, line_key, force):
		return
	if not force and is_anyone_speaking():
		return
	var ckey: String = "hero:%s:%s" % [hero_id, line_key]
	if not _voice_cache.has(ckey):
		var res_p: String = "res://assets/audio/voices/heroes/%s/%s.wav" % [hero_id, line_key]
		var st := _load_audio_stream(res_p)
		if st == null:
			return
		if st is AudioStreamWAV:
			st = apply_wav_fade(st as AudioStreamWAV, VOICE_FADE_SEC)
		_voice_cache[ckey] = st
	if force:
		_stop_spoken_voices()
	_mark_voice_played("hero", hero_id, line_key)
	_apply_pan(_hero_voice_player, pan)
	_hero_voice_player.stream = _voice_cache[ckey]
	_hero_voice_player.play()


func play_narrator(stinger_key: String, force: bool = false) -> void:
	if not voices_enabled or _narrator_player == null or stinger_key.is_empty():
		return
	if is_voice_on_cooldown("narrator", "", stinger_key, force):
		return
	if not force and is_anyone_speaking():
		return
	var ckey: String = "narr:%s" % stinger_key
	if not _voice_cache.has(ckey):
		var res_p: String = "res://assets/audio/voices/narrator/%s.wav" % stinger_key
		var st := _load_audio_stream(res_p)
		if st == null:
			return
		if st is AudioStreamWAV:
			st = apply_wav_fade(st as AudioStreamWAV, VOICE_FADE_SEC)
		_voice_cache[ckey] = st
	if force:
		_stop_spoken_voices()
	_mark_voice_played("narrator", "", stinger_key)
	_narrator_player.stream = _voice_cache[ckey]
	_narrator_player.play()


func _stop_spoken_voices() -> void:
	if _hero_voice_player != null:
		_hero_voice_player.stop()
	if _narrator_player != null:
		_narrator_player.stop()
	stop_motif()


func stop_voices() -> void:
	_pending_vocal.clear()
	_stop_spoken_voices()
	if _vocal_sfx_player != null:
		_vocal_sfx_player.stop()


func _play_vocal_now(sfx_id: String, pitch: float, force: bool = false, actor_id: String = "", reaction_kind: String = "hurt", pan: float = 0.0) -> void:
	if not voices_enabled or _vocal_sfx_player == null or sfx_id.is_empty():
		return
	if not force and _vocal_sfx_player.playing:
		return
	if not _sfx_cache.has(sfx_id):
		var p: String = SFX_PATHS.get(sfx_id, "")
		if p.is_empty():
			return
		var st := _load_audio_stream(p)
		if st == null:
			return
		_sfx_cache[sfx_id] = st
	if force:
		_vocal_sfx_player.stop()
	_mark_voice_played("vocal", actor_id, reaction_kind)
	_apply_pan(_vocal_sfx_player, pan)
	_vocal_sfx_player.stream = _sfx_cache[sfx_id]
	_vocal_sfx_player.pitch_scale = clampf(pitch * randf_range(0.96, 1.04), 0.65, 1.45)
	_vocal_sfx_player.play()


func play_vocal_reaction(actor_id: String, reaction_kind: String = "hurt", delay_sec: float = 0.08, force: bool = false, pan: float = 0.0) -> void:
	if not voices_enabled:
		return
	if is_voice_on_cooldown("vocal", actor_id, reaction_kind, force):
		return
	if not force and ((_vocal_sfx_player != null and _vocal_sfx_player.playing) or not _pending_vocal.is_empty()):
		return
	var info := get_vocal_sfx_for_actor(actor_id, reaction_kind)
	var sfx_id: String = str(info.get("sfx", ""))
	if sfx_id.is_empty():
		return
	if delay_sec <= 0.005 or not is_inside_tree():
		_play_vocal_now(sfx_id, float(info.get("pitch", 1.0)), force, actor_id, reaction_kind, pan)
		return
	_pending_vocal = {"sfx": sfx_id, "pitch": float(info.get("pitch", 1.0)), "t": delay_sec, "force": force, "actor_id": actor_id, "kind": reaction_kind, "pan": pan}


static func pick_combat_vocal_reaction(events: Array, rng: RandomNumberGenerator = null, audio_mgr: Node = null, exclude_actor_id: String = "") -> Dictionary:
	var death_vocals: Array[Dictionary] = []
	var hurt_vocals: Array[Dictionary] = []
	var seen_vocal: Dictionary = {}
	for ev_raw in events:
		if typeof(ev_raw) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = ev_raw
		var aid: String = str(ev.get("actor_id", ""))
		var voc: String = str(ev.get("vocal", ""))
		if not aid.is_empty() and not voc.is_empty():
			if not exclude_actor_id.is_empty() and aid == exclude_actor_id and voc != "death":
				continue
			var vkey: String = "%s:%s" % [aid, voc]
			if not seen_vocal.has(vkey):
				seen_vocal[vkey] = true
				if audio_mgr == null or not audio_mgr.is_voice_on_cooldown("vocal", aid, voc, false):
					if voc == "death":
						death_vocals.append({"actor_id": aid, "vocal": voc})
					else:
						hurt_vocals.append({"actor_id": aid, "vocal": voc})
	if not death_vocals.is_empty():
		var idx: int = rng.randi_range(0, death_vocals.size() - 1) if rng != null else (randi() % death_vocals.size())
		var pick: Dictionary = death_vocals[idx]
		return {"type": "vocal", "actor_id": str(pick["actor_id"]), "vocal": str(pick["vocal"])}
	if not hurt_vocals.is_empty():
		var idx: int = rng.randi_range(0, hurt_vocals.size() - 1) if rng != null else (randi() % hurt_vocals.size())
		var pick: Dictionary = hurt_vocals[idx]
		return {"type": "vocal", "actor_id": str(pick["actor_id"]), "vocal": str(pick["vocal"])}
	return {}


static func pick_single_combat_speaker(events: Array, rng: RandomNumberGenerator = null, audio_mgr: Node = null) -> Dictionary:
	## Strict Single-Speaker Selector for any combat event batch:
	## Picks AT MOST ONE speaker per ability/turn batch, skips speakers currently on cooldown
	## during rapid play, and randomizes fairly when multiple heroes or enemies are affected.
	var narrators: Array[String] = []
	var hero_lines: Array[Dictionary] = []
	var seen_hero: Dictionary = {}
	var death_vocals: Array[Dictionary] = []
	var hurt_vocals: Array[Dictionary] = []
	var seen_vocal: Dictionary = {}

	for ev_raw in events:
		if typeof(ev_raw) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = ev_raw
		var narr: String = str(ev.get("narrator", ""))
		if not narr.is_empty() and not narrators.has(narr):
			if audio_mgr == null or not audio_mgr.is_voice_on_cooldown("narrator", "", narr, false):
				narrators.append(narr)
		var aid: String = str(ev.get("actor_id", ""))
		var vl: String = str(ev.get("voice_line", ""))
		if not aid.is_empty() and not vl.is_empty():
			var hkey: String = "%s:%s" % [aid, vl]
			if not seen_hero.has(hkey):
				seen_hero[hkey] = true
				if audio_mgr == null or not audio_mgr.is_voice_on_cooldown("hero", aid, vl, false):
					hero_lines.append({"actor_id": aid, "line": vl})
		var voc: String = str(ev.get("vocal", ""))
		if not aid.is_empty() and not voc.is_empty():
			var vkey: String = "%s:%s" % [aid, voc]
			if not seen_vocal.has(vkey):
				seen_vocal[vkey] = true
				if audio_mgr == null or not audio_mgr.is_voice_on_cooldown("vocal", aid, voc, false):
					if voc == "death":
						death_vocals.append({"actor_id": aid, "vocal": voc})
					else:
						hurt_vocals.append({"actor_id": aid, "vocal": voc})

	if not narrators.is_empty():
		var idx: int = rng.randi_range(0, narrators.size() - 1) if rng != null else (randi() % narrators.size())
		return {"type": "narrator", "key": narrators[idx]}
	if not hero_lines.is_empty():
		var idx: int = rng.randi_range(0, hero_lines.size() - 1) if rng != null else (randi() % hero_lines.size())
		var pick: Dictionary = hero_lines[idx]
		return {"type": "hero", "actor_id": str(pick["actor_id"]), "line": str(pick["line"])}
	if not death_vocals.is_empty():
		var idx: int = rng.randi_range(0, death_vocals.size() - 1) if rng != null else (randi() % death_vocals.size())
		var pick: Dictionary = death_vocals[idx]
		return {"type": "vocal", "actor_id": str(pick["actor_id"]), "vocal": str(pick["vocal"])}
	if not hurt_vocals.is_empty():
		var idx: int = rng.randi_range(0, hurt_vocals.size() - 1) if rng != null else (randi() % hurt_vocals.size())
		var pick: Dictionary = hurt_vocals[idx]
		return {"type": "vocal", "actor_id": str(pick["actor_id"]), "vocal": str(pick["vocal"])}
	return {}


func set_bus_volume_pct(bus_name: String, pct: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(pct, 0.0, 100.0)
	_bus_pcts[bus_name] = clamped
	if bus_name == "Music" and _duck_tween != null:
		_duck_tween.kill()
		_duck_tween = null
	if clamped <= 0.5:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		var db := linear_to_db(clamped / 100.0)
		if bus_name == "Music":
			_music_base_db = db
			AudioServer.set_bus_volume_db(idx, db - _current_duck_db)
		else:
			AudioServer.set_bus_volume_db(idx, db)


func get_bus_volume_pct(bus_name: String) -> float:
	return float(_bus_pcts.get(bus_name, 50.0))


func get_audio_settings() -> Dictionary:
	return {
		"Master": get_bus_volume_pct("Master"),
		"Music": get_bus_volume_pct("Music"),
		"Voice": get_bus_volume_pct("Voice"),
		"SFX": get_bus_volume_pct("SFX"),
		"voices_enabled": voices_enabled,
		"quill_ticks_enabled": quill_ticks_enabled,
	}


func apply_audio_settings(cfg: Dictionary) -> void:
	if cfg == null or cfg.is_empty():
		return
	for b in ["Master", "Music", "Voice", "SFX"]:
		if cfg.has(b):
			set_bus_volume_pct(b, float(cfg[b]))
	if cfg.has("voices_enabled"):
		voices_enabled = bool(cfg["voices_enabled"])
		motifs_enabled = voices_enabled
	if cfg.has("quill_ticks_enabled"):
		quill_ticks_enabled = bool(cfg["quill_ticks_enabled"])


func set_reverb_zone(district_id: String) -> void:
	_current_reverb_zone = district_id
	var rsize: float = 0.24
	var v_wet: float = 0.05
	match district_id:
		"cathedral_quarter", "lake_of_sorrows":
			rsize = 0.42
			v_wet = 0.11
		"arcane_academy":
			rsize = 0.34
			v_wet = 0.09
		"dead_cornfield":
			rsize = 0.28
			v_wet = 0.07
		"tavern":
			rsize = 0.22
			v_wet = 0.05
		_:
			rsize = 0.24
			v_wet = 0.05
	if _voice_reverb != null:
		_voice_reverb.room_size = rsize
		_voice_reverb.wet = v_wet
	if _sfx_reverb != null:
		_sfx_reverb.room_size = rsize
		_sfx_reverb.wet = v_wet * 0.6


func set_reverb_for_context(act: int, status: String, node_type: String = "", bg_file: String = "") -> void:
	var bg_l: String = bg_file.to_lower()
	if status == "tavern":
		set_reverb_zone("tavern")
	elif node_type == "boss" or status == "vault" or bg_l.contains("cathedral") or bg_l.contains("chapel") or bg_l.contains("throne") or bg_l.contains("vault") or bg_l.contains("crypt") or bg_l.contains("sanctum") or bg_l.contains("monastery"):
		set_reverb_zone("cathedral_quarter")
	elif bg_l.contains("lake") or bg_l.contains("bridge") or bg_l.contains("marsh") or bg_l.contains("river"):
		set_reverb_zone("lake_of_sorrows")
	elif bg_l.contains("academy") or bg_l.contains("library") or bg_l.contains("lab") or bg_l.contains("spire") or bg_l.contains("tower") or act == 2:
		set_reverb_zone("arcane_academy")
	elif bg_l.contains("corn") or bg_l.contains("field") or bg_l.contains("forest") or bg_l.contains("graveyard") or bg_l.contains("harvest") or act == 3:
		set_reverb_zone("dead_cornfield")
	elif act == 1:
		set_reverb_zone("cathedral_quarter")
	else:
		set_reverb_zone("default")


func duck_music(ducked: bool) -> void:
	_manual_ducked = ducked
	_apply_music_duck()


func _apply_music_duck() -> void:
	var target_duck_db: float = 7.0 if _manual_ducked else (4.0 if _voice_ducked else 0.0)
	_is_ducked = (_manual_ducked or _voice_ducked)
	if is_equal_approx(target_duck_db, _current_duck_db):
		return
	_current_duck_db = target_duck_db
	var idx := AudioServer.get_bus_index("Music")
	if idx < 0 or AudioServer.is_bus_mute(idx):
		return
	if _duck_tween != null:
		_duck_tween.kill()
		_duck_tween = null
	var target_db := _music_base_db - _current_duck_db
	_duck_tween = create_tween()
	_duck_tween.tween_method(
		func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v),
		AudioServer.get_bus_volume_db(idx),
		target_db,
		0.28
	)


func set_music_muffled(muffled: bool, duration: float = 0.35) -> void:
	if _music_lpf == null or muffled == _is_music_muffled:
		return
	_is_music_muffled = muffled
	if _lpf_tween != null:
		_lpf_tween.kill()
		_lpf_tween = null
	var target_hz: float = 1200.0 if muffled else 20500.0
	if not is_inside_tree() or duration <= 0.01:
		_music_lpf.cutoff_hz = target_hz
		return
	_lpf_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_lpf_tween.tween_property(_music_lpf, "cutoff_hz", target_hz, duration)


func play_ambience(bed_id: String, crossfade_sec: float = 1.8) -> void:
	if bed_id.is_empty() or bed_id == _current_ambience:
		return
	_current_ambience = bed_id
	if not _amb_cache.has(bed_id):
		_amb_cache[bed_id] = _synth_ambience_bed(bed_id)
	var wav: AudioStreamWAV = _amb_cache[bed_id]
	if wav == null or _amb_a == null or _amb_b == null:
		return
	var incoming: AudioStreamPlayer = _amb_b if _amb_active_is_a else _amb_a
	var outgoing: AudioStreamPlayer = _amb_a if _amb_active_is_a else _amb_b
	_amb_active_is_a = not _amb_active_is_a
	if _amb_tween != null:
		_amb_tween.kill()
		_amb_tween = null
	incoming.stop()
	incoming.stream = wav
	incoming.volume_db = -42.0
	incoming.play()
	_amb_tween = create_tween().set_parallel(true)
	_amb_tween.tween_property(incoming, "volume_db", 0.0, crossfade_sec)
	if outgoing.playing:
		_amb_tween.tween_property(outgoing, "volume_db", -42.0, crossfade_sec)
		_amb_tween.chain().tween_callback(outgoing.stop)


func set_ambience_for_context(act: int, status: String, node_type: String = "", bg_file: String = "") -> void:
	var bg_l: String = bg_file.to_lower()
	if status == "tavern":
		play_ambience("tavern_hearth")
	elif node_type == "boss":
		play_ambience("boss_drone")
	elif status == "combat":
		if act == 2 or bg_l.contains("academy") or bg_l.contains("library") or bg_l.contains("spire"):
			play_ambience("arcane_hum")
		elif act >= 3 or bg_l.contains("corn") or bg_l.contains("field") or bg_l.contains("harvest"):
			play_ambience("field_wind")
		else:
			play_ambience("cathedral_wind")
	else:
		if act == 2:
			play_ambience("arcane_hum")
		elif act >= 3:
			play_ambience("field_wind")
		else:
			play_ambience("cathedral_wind")


func _synth_ambience_bed(bed_id: String) -> AudioStreamWAV:
	var dur: float = 3.0
	var n: int = int(SYNTH_SR * dur)
	var xfade: int = int(SYNTH_SR * 0.25)
	var buf := PackedFloat32Array()
	buf.resize(n + xfade)
	var rng := RandomNumberGenerator.new()
	rng.seed = bed_id.hash()
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n + xfade):
		var t: float = float(i) / float(SYNTH_SR)
		var wn: float = rng.randf_range(-1.0, 1.0)
		var s: float = 0.0
		match bed_id:
			"tavern_hearth":
				lp1 += 0.035 * (wn - lp1)
				var crackle: float = 0.18 * rng.randf_range(-1.0, 1.0) if rng.randf() < 0.0025 else 0.0
				s = lp1 * 0.42 + crackle
			"boss_drone":
				var mod: float = 0.75 + 0.25 * sin(TAU * 0.3333 * t)
				lp1 += 0.018 * (wn - lp1)
				s = (0.35 * sin(TAU * 55.0 * t) + 0.22 * sin(TAU * 82.4 * t)) * mod + lp1 * 0.18
			"arcane_hum":
				var lfo: float = 0.70 + 0.30 * sin(TAU * 0.3333 * t)
				lp1 += 0.025 * (wn - lp1)
				s = (0.20 * sin(TAU * 110.0 * t) + 0.14 * sin(TAU * 165.0 * t)) * lfo + lp1 * 0.15
			"field_wind":
				var swell: float = 0.65 + 0.35 * sin(TAU * 0.3333 * t)
				lp1 += 0.022 * (wn - lp1)
				lp2 += 0.015 * (lp1 - lp2)
				s = lp2 * 0.48 * swell
			"cathedral_wind":
				lp1 += 0.020 * (wn - lp1)
				var bell: float = 0.06 * sin(TAU * 220.0 * t) * (0.5 + 0.5 * sin(TAU * 0.3333 * t))
				s = lp1 * 0.34 + bell
			_:
				lp1 += 0.015 * (wn - lp1)
				s = lp1 * 0.22
		buf[i] = s
	# Seamless 0.25 s wrap-around crossfade at loop boundary
	var loop_buf := PackedFloat32Array()
	loop_buf.resize(n)
	for i in range(n):
		loop_buf[i] = buf[i]
	for k in range(xfade):
		var a: float = float(k) / float(xfade)
		loop_buf[k] = buf[k] * a + buf[n + k] * (1.0 - a)
	var wav := _floats_to_wav(loop_buf, SYNTH_SR)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
