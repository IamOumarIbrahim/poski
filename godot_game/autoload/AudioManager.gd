extends Node

## Dual-deck adaptive crossfading music engine + SFX + Music Bus Ducking during voice lines.

const MUSIC_PATHS := {
	"01_starting_screen":    "res://assets/audio/music/01_starting_screen.mp3",
	"02_loading_screen":     "res://assets/audio/music/02_loading_screen.ogg",
	"03_tavern_camp":        "res://assets/audio/music/03_tavern_camp.mp3",
	"04_gothic_exploration": "res://assets/audio/music/04_gothic_exploration.mp3",
	"05_mystery_tension":    "res://assets/audio/music/05_mystery_tension.ogg",
	"06_boss_showdown":      "res://assets/audio/music/06_boss_showdown.mp3",
	"07_tragedy_betrayal":   "res://assets/audio/music/07_tragedy_betrayal.mp3",
}

const SFX_PATHS := {
	"click":    "res://assets/audio/sfx/poski_16bit/click.wav",
	"hover":    "res://assets/audio/sfx/poski_16bit/hover.wav",
	"page":     "res://assets/audio/sfx/poski_16bit/page.wav",
	"coin":     "res://assets/audio/sfx/poski_16bit/coin.wav",
	"dice":     "res://assets/audio/sfx/poski_16bit/dice.wav",
	"nat20":    "res://assets/audio/sfx/poski_16bit/nat20.wav",
	"nat1":     "res://assets/audio/sfx/poski_16bit/nat1.wav",
	"potion":   "res://assets/audio/sfx/poski_16bit/potion.wav",
}

var _deck_a: AudioStreamPlayer
var _deck_b: AudioStreamPlayer
var _active_is_a := true
var _current_track := ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx := 0
var _sfx_cache: Dictionary = {}
var _music_base_db := -12.0
var _music_tween: Tween
var _duck_tween: Tween
var _voice_reverb: AudioEffectReverb


func _ready() -> void:
	set_bus_volume_pct("Master", 40.0)
	set_bus_volume_pct("Music", 25.0)
	set_bus_volume_pct("Voice", 65.0)
	set_bus_volume_pct("SFX", 35.0)

	# District Reverb Zone effect on Voice bus (subtle room acoustics)
	var v_idx: int = AudioServer.get_bus_index("Voice")
	if v_idx >= 0:
		_voice_reverb = AudioEffectReverb.new()
		_voice_reverb.room_size = 0.35
		_voice_reverb.damping = 0.55
		_voice_reverb.wet = 0.10
		AudioServer.add_bus_effect(v_idx, _voice_reverb)

	_deck_a = AudioStreamPlayer.new()
	_deck_a.bus = &"Music"
	add_child(_deck_a)

	_deck_b = AudioStreamPlayer.new()
	_deck_b.bus = &"Music"
	add_child(_deck_b)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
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
	var channels := bytes.decode_u16(22)
	var sample_rate := bytes.decode_u32(24)
	var bits_per_sample := bytes.decode_u16(34)
	if channels == 0 or channels > 2 or sample_rate == 0:
		return null

	# Locate 'data' chunk robustly
	var pos := 12
	var data_offset := 44
	var data_size := bytes.size() - 44
	var found_data := false
	while pos + 8 <= bytes.size():
		var chunk_id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(pos + 4)
		if chunk_id == "data":
			data_offset = pos + 8
			data_size = mini(chunk_size, bytes.size() - data_offset)
			found_data = true
			break
		pos += 8 + chunk_size + (chunk_size & 1)
	if not found_data or data_size <= 0 or data_offset + data_size > bytes.size():
		return null

	var wav := AudioStreamWAV.new()
	wav.mix_rate = sample_rate
	wav.stereo = (channels == 2)
	if bits_per_sample == 16:
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = bytes.slice(data_offset, data_offset + data_size)
	elif bits_per_sample == 24:
		# Downconvert 24-bit signed PCM to 16-bit signed PCM cleanly (never interpret as 8-bit static!)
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


func play_music(state_id: String, crossfade_sec: float = 1.4) -> void:
	if state_id == _current_track:
		return
	var path: String = MUSIC_PATHS.get(state_id, MUSIC_PATHS["04_gothic_exploration"])
	var stream := _load_audio_stream(path)
	if stream == null:
		return
	_current_track = state_id

	var incoming := _deck_b if _active_is_a else _deck_a
	var outgoing := _deck_a if _active_is_a else _deck_b
	_active_is_a = not _active_is_a

	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null

	incoming.stream = stream
	incoming.volume_db = -36.0
	incoming.play()

	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", 0.0, crossfade_sec)
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -40.0, crossfade_sec)
		_music_tween.chain().tween_callback(outgoing.stop)


func play_sfx(sfx_name: String, pitch_jitter: float = 0.05) -> void:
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
	player.stream = _sfx_cache[sfx_name]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func set_bus_volume_pct(bus_name: String, pct: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(pct, 0.0, 100.0)
	if clamped <= 0.5:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		var db := linear_to_db(clamped / 100.0)
		AudioServer.set_bus_volume_db(idx, db)
		if bus_name == "Music":
			_music_base_db = db


func set_reverb_zone(district_id: String) -> void:
	if _voice_reverb == null:
		return
	match district_id:
		"cathedral_quarter", "lake_of_sorrows":
			_voice_reverb.room_size = 0.78
			_voice_reverb.wet = 0.24
		"arcane_academy":
			_voice_reverb.room_size = 0.60
			_voice_reverb.wet = 0.17
		"dead_cornfield":
			_voice_reverb.room_size = 0.45
			_voice_reverb.wet = 0.12
		_:
			_voice_reverb.room_size = 0.24
			_voice_reverb.wet = 0.08


func duck_music(ducked: bool) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx < 0 or AudioServer.is_bus_mute(idx):
		return
	if _duck_tween:
		_duck_tween.kill()
	var target_db := (_music_base_db - 9.0) if ducked else _music_base_db
	_duck_tween = create_tween()
	_duck_tween.tween_method(
		func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v),
		AudioServer.get_bus_volume_db(idx),
		target_db,
		0.35
	)
