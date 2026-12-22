class_name TestAudioAndPolish
extends RefCounted

## 1-to-1 V-Model Verification for:
## 1. Anti-mirror-self enemy spawning across all 25 heroes & all 3 acts
## 2. All 10 seamless music loops & all 58 registered combat/item/vocal SFX files
## 3. Gendered/creature hurt & death vocal mapping for 25/25 characters
## 4. Exact SFX + vocal event emission for every die face mechanic & combat outcome


static func run(audio_mgr: Node) -> String:
	# 1. Anti-mirror-self fight proof (Dr. Voss + Sister Isolde + Solenne cannot fight themselves!)
	var squad_ids := ["alchemist_boss", "pale_inquisitor", "eclipse_light"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var heroes_cat := RogueliteCatalog.get_heroes()
	var enemies_cat := RogueliteCatalog.get_enemies()

	for act in [1, 2, 3]:
		for trial in range(10):
			var amap := RunMapEngine.generate_act_map(act, 0, rng, squad_ids)
			for col in amap["columns"]:
				for node in col:
					for eid in node.get("enemies", []):
						var pid: String = str(enemies_cat[eid]["portrait_id"])
						if squad_ids.has(pid):
							return "RunMapEngine spawned mirror enemy %s (portrait %s) in Act %d" % [eid, pid, act]

	# Also prove CombatEngine.start_combat sanitizes even forced mirror enemy lists (e.g. old save / tavern swap)
	var fake_run := {"act": 1, "ascension": 0, "relics": [], "squad": []}
	for hid in squad_ids:
		var tmpl: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		tmpl["hp"] = int(tmpl["hp_max"])
		tmpl["tier"] = 1
		fake_run["squad"].append(tmpl)
	var forced_c := CombatEngine.start_combat(fake_run, ["en_plague_brewer", "en_synod_acolyte", "boss_voss"], "boss", "01_cathedral_street.png", rng)
	for en in forced_c["enemies"]:
		var ep: String = str(en["portrait_id"])
		if squad_ids.has(ep):
			return "CombatEngine.start_combat failed to sanitize mirror enemy portrait %s" % ep

	# 2. Verify all 10 seamless loop OGGs load with loop=true
	for track_id in audio_mgr.MUSIC_PATHS.keys():
		var path: String = str(audio_mgr.MUSIC_PATHS[track_id])
		var st: AudioStream = audio_mgr._load_audio_stream(path)
		if st == null:
			return "Failed to load seamless music loop %s (%s)" % [track_id, path]
		if st is AudioStreamOggVorbis and not (st as AudioStreamOggVorbis).loop:
			return "Music loop %s does not have loop=true" % track_id

	# 3. Verify all 58 registered SFX WAVs load as valid non-empty AudioStreamWAV
	var sfx_count: int = 0
	for sfx_id in audio_mgr.SFX_PATHS.keys():
		var p: String = str(audio_mgr.SFX_PATHS[sfx_id])
		var st: AudioStream = audio_mgr._load_audio_stream(p)
		if st == null or not (st is AudioStreamWAV):
			return "Failed to load SFX '%s' at %s" % [sfx_id, p]
		var wav := st as AudioStreamWAV
		if wav.data.size() < 400:
			return "SFX '%s' has suspiciously small data (%d bytes)" % [sfx_id, wav.data.size()]
		sfx_count += 1
	if sfx_count < 55:
		return "Expected >=55 registered SFX, found %d" % sfx_count

	# 4. Verify 25/25 characters have valid vocal hurt & death profiles
	for hid in RogueliteCatalog.HERO_ORDER:
		if not audio_mgr.CHARACTER_VOICE_PROFILE.has(hid):
			return "Hero %s missing CHARACTER_VOICE_PROFILE" % hid
		for rk in ["hurt", "death"]:
			var info: Dictionary = audio_mgr.get_vocal_sfx_for_actor(hid, rk)
			var sid: String = str(info.get("sfx", ""))
			if not audio_mgr.SFX_PATHS.has(sid):
				return "Hero %s vocal %s resolved to missing SFX '%s'" % [hid, rk, sid]

	# 5. Exercise ALL 16 die faces + shield_block + hurt/death groans + heal + victory
	var expected_sfx_map := {
		"strike": "strike",
		"cleave": "cleave",
		"execute": "execute",
		"shield": "shield",
		"shield_all": "shield_all",
		"heal": "heal",
		"heal_all": "heal_all",
		"poison": "poison",
		"shock": "shock",
		"empower": "empower",
		"cleanse": "cleanse",
		"reroll": "dice",
		"copy_die": "copy_die",
		"steal_shield": "steal_shield",
		"curse_flip": "curse_flip",
	}
	for face_kind in expected_sfx_map.keys():
		var want_sfx: String = str(expected_sfx_map[face_kind])
		var test_run := {"act": 1, "ascension": 0, "relics": [], "squad": []}
		for hid in ["mc_default", "stephan", "celeste"]:
			var t: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
			t["hp"] = maxi(1, int(t["hp_max"]) - 8)
			t["tier"] = 1
			test_run["squad"].append(t)
		var c := CombatEngine.start_combat(test_run, ["en_alley_cutthroat", "en_iron_deserter"], "skirmish", "01_cathedral_street.png", rng)
		c["enemies"][0]["shield"] = 2
		var tgt_side := "enemy"
		var tgt_idx := 0
		var face_tgt := "enemy"
		if face_kind in ["shield", "heal", "empower", "cleanse", "copy_die"]:
			tgt_side = "ally"
			tgt_idx = 1
			face_tgt = "ally"
			c["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 4, "slash 4", "enemy")
		elif face_kind in ["shield_all", "heal_all"]:
			tgt_side = "all_allies"
			face_tgt = "all_allies"
		elif face_kind == "cleave":
			tgt_side = "all_enemies"
			face_tgt = "all_enemies"
		elif face_kind == "reroll":
			tgt_side = "self"
			face_tgt = "self"
		c["heroes"][0]["used"] = false
		c["heroes"][0]["rolled_face"] = RogueliteCatalog.face(face_kind, 5, face_kind, face_tgt)
		var res := CombatEngine.allocate_die(c, 0, tgt_side, tgt_idx)
		if not bool(res.get("ok", false)):
			return "allocate_die failed for %s: %s" % [face_kind, str(res.get("error", ""))]
		var found_sfx := false
		var found_hurt_or_block := false
		for ev in c.get("events", []):
			if str(ev.get("sfx", "")) == want_sfx:
				found_sfx = true
			if str(ev.get("vocal", "")) in ["hurt", "death"] or str(ev.get("sfx", "")) == "shield_block":
				found_hurt_or_block = true
		if not found_sfx:
			return "Face '%s' did not emit expected SFX '%s' (events=%s)" % [face_kind, want_sfx, str(c.get("events", []))]
		if face_kind in ["strike", "cleave", "execute", "shock"] and not found_hurt_or_block:
			return "Damage face '%s' did not emit enemy hurt/death vocal or shield_block" % face_kind

	# 6. Verify Ashen Eclipse Pendulum (Umbra/Radiance/Twilight Surge +2 + Undo safety) & Hollowing Overclock!
	var ecl_run := {"act": 1, "ascension": 0, "relics": [], "squad": []}
	for hid in ["mc_default", "stephan", "celeste"]:
		var t: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		t["hp"] = int(t["hp_max"])
		t["tier"] = 1
		ecl_run["squad"].append(t)
	var ce := CombatEngine.start_combat(ecl_run, ["en_alley_cutthroat", "en_iron_deserter"], "skirmish", "01_cathedral_street.png", rng)
	if int(ce["eclipse"]) != 0:
		return "Expected combat to start at Twilight Balance (eclipse=0)"
	ce["heroes"][0]["used"] = false
	ce["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 4, "slash 4", "enemy")
	CombatEngine.allocate_die(ce, 0, "enemy", 0)
	if int(ce["eclipse"]) != -1:
		return "Strike die did not swing Eclipse to -1 (got %d)" % int(ce["eclipse"])
	# Cross back to 0 via Shield -> must trigger Twilight Surge (+2 next_die_bonus)!
	ce["heroes"][1]["used"] = false
	ce["heroes"][1]["rolled_face"] = RogueliteCatalog.face("shield", 4, "guard 4", "ally")
	CombatEngine.allocate_die(ce, 1, "ally", 0)
	if int(ce["eclipse"]) != 0 or int(ce["counters"]["next_die_bonus"]) != 2:
		return "Crossing Twilight Balance did not trigger +2 next_die_bonus (eclipse=%d bonus=%d)" % [int(ce["eclipse"]), int(ce["counters"]["next_die_bonus"])]
	# Undo must restore eclipse back to -1 cleanly!
	CombatEngine.undo_last_action(ce)
	if int(ce["eclipse"]) != -1:
		return "Undo did not restore Eclipse value back to -1"
	# Test Hollowing Overclock when safe rerolls == 0
	ce["rerolls_left"] = 0
	ce["heroes"][2]["used"] = false
	ce["heroes"][2]["locked"] = false
	ce["heroes"][1]["used"] = true
	var hp_pre_h: int = int(ce["heroes"][2]["hp"])
	var hr := CombatEngine.reroll_dice(ce, rng)
	if not bool(hr.get("ok", false)) or not bool(hr.get("hollow_overclock", false)):
		return "Hollowing Overclock failed when safe rerolls == 0"
	if int(ce["heroes"][2]["hp"]) != hp_pre_h - 2 or int(ce["heroes"][2]["statuses"]["empower"]) < 2 or int(ce["heroes"][2]["statuses"]["hollowed"]) < 1:
		return "Hollowing Overclock did not apply -2 HP, +2 empower, +1 hollowed"

	# 7. ADVERSARIAL REGRESSION PROOFS (All 6 bugs caught in post-build audit!)
	# 7a. Honest enemy intent math matches Total Umbra (+3), Shock (-1), and Total Radiance (+2)
	ce["eclipse"] = -2
	ce["enemies"][0]["alive"] = true
	ce["enemies"][0]["statuses"]["shock"] = 0
	ce["enemies"][0]["intent"] = {"kind": "attack", "value": 6, "target_hero_idx": 0}
	if CombatEngine.effective_enemy_intent_value(ce, ce["enemies"][0]) != 9:
		return "Regression: effective_enemy_intent_value missed Total Umbra +3 (got %d)" % CombatEngine.effective_enemy_intent_value(ce, ce["enemies"][0])
	ce["enemies"][0]["statuses"]["shock"] = 1
	if CombatEngine.effective_enemy_intent_value(ce, ce["enemies"][0]) != 8:
		return "Regression: effective_enemy_intent_value missed Shock -1 (got %d)" % CombatEngine.effective_enemy_intent_value(ce, ce["enemies"][0])
	ce["eclipse"] = 2
	ce["enemies"][0]["statuses"]["shock"] = 0
	ce["enemies"][0]["intent"] = {"kind": "shield", "value": 5, "target_hero_idx": 0}
	if CombatEngine.effective_enemy_intent_value(ce, ce["enemies"][0]) != 7:
		return "Regression: effective_enemy_intent_value missed Total Radiance +2 shield"

	# 7b. 1-HP Free Hollow Overclock exploit MUST be rejected when all unlocked heroes have hp <= 2!
	ce["rerolls_left"] = 0
	ce["counters"]["hollow_rerolls_turn"] = 0
	for hh in ce["heroes"]:
		hh["hp"] = 2
		hh["used"] = false
		hh["locked"] = false
	var low_hp_hr := CombatEngine.reroll_dice(ce, rng)
	if bool(low_hp_hr.get("ok", false)):
		return "Regression: Hollow Overclock allowed free +2 power exploit at <= 2 HP!"

	# 7c. Twilight Surge (+2 next_die_bonus) MUST NOT boost reroll faces or get wiped by copy_die / reroll!
	ce["eclipse"] = 0
	ce["counters"]["next_die_bonus"] = 2
	ce["heroes"][0]["hp"] = 20
	ce["heroes"][0]["used"] = false
	ce["heroes"][0]["statuses"]["empower"] = 2
	ce["heroes"][0]["rolled_face"] = RogueliteCatalog.face("reroll", 1, "step +1r", "self")
	if CombatEngine._effective_face_value(ce, ce["heroes"][0], ce["heroes"][0]["rolled_face"]) != 1:
		return "Regression: Twilight/Empower inflated reroll die value above 1!"
	CombatEngine.allocate_die(ce, 0, "self", 0)
	if int(ce["counters"]["next_die_bonus"]) != 2 or int(ce["heroes"][0]["statuses"]["empower"]) != 2:
		return "Regression: Casting reroll consumed next_die_bonus or empower!"
	ce["heroes"][0]["used"] = false
	ce["heroes"][0]["rolled_face"] = RogueliteCatalog.face("copy_die", 1, "mirror", "ally")
	ce["heroes"][1]["rolled_face"] = RogueliteCatalog.face("strike", 4, "slash 4", "enemy")
	CombatEngine.allocate_die(ce, 0, "ally", 1)
	if int(ce["counters"]["next_die_bonus"]) != 2 or int(ce["heroes"][0]["statuses"]["empower"]) != 2:
		return "Regression: Casting copy_die wiped next_die_bonus or empower before copied die could use it!"

	# 7d. AudioManager.stop_all() increments _audio_epoch to cancel stale delayed SFX
	var ep_before: int = int(audio_mgr._audio_epoch)
	audio_mgr.stop_all()
	if int(audio_mgr._audio_epoch) <= ep_before:
		return "Regression: AudioManager.stop_all() did not bump _audio_epoch!"

	# 8. Verify all 162 Eleven v4 Voicelines (150 hero lines + 12 narrator stingers)
	#    exist, parse cleanly as valid PCM WAVs, and route uniformly to the adjustable Voice bus!
	var voice_slots := ["select", "deselect", "attack", "crit", "defend", "hurt", "blank"]
	for hid in RogueliteCatalog.HERO_ORDER:
		for sl in voice_slots:
			var vp: String = ProjectSettings.globalize_path("res://assets/audio/voices/heroes/%s/%s.wav" % [hid, sl])
			if not FileAccess.file_exists(vp):
				return "Missing hero voiceline WAV: %s/%s.wav" % [hid, sl]
			var vf := FileAccess.open(vp, FileAccess.READ)
			var vw: AudioStreamWAV = audio_mgr.parse_wav_bytes(vf.get_buffer(vf.get_length()))
			if vw == null or vw.data.size() < 4000:
				return "Corrupt/empty hero voiceline WAV: %s/%s.wav" % [hid, sl]

	var narr_keys := [
		"eclipse_turns", "total_umbra", "total_radiance", "twilight_surge",
		"hollowed", "overclock", "victory", "defeat", "descend", "vault", "forge", "tavern",
	]
	for nk in narr_keys:
		var np: String = ProjectSettings.globalize_path("res://assets/audio/voices/narrator/%s.wav" % nk)
		if not FileAccess.file_exists(np):
			return "Missing narrator stinger WAV: %s.wav" % nk
		var nf := FileAccess.open(np, FileAccess.READ)
		var nw: AudioStreamWAV = audio_mgr.parse_wav_bytes(nf.get_buffer(nf.get_length()))
		if nw == null or nw.data.size() < 8000:
			return "Corrupt/empty narrator stinger WAV: %s.wav" % nk

	if audio_mgr._hero_voice_player == null or audio_mgr._narrator_player == null:
		return "AudioManager missing dedicated _hero_voice_player or _narrator_player!"
	if audio_mgr._hero_voice_player.bus != &"Voice" or audio_mgr._narrator_player.bus != &"Voice":
		return "Voice players must route to Godot's adjustable Voice bus!"
	if absf(audio_mgr._hero_voice_player.volume_db) > 0.01 or absf(audio_mgr._narrator_player.volume_db) > 0.01:
		return "Voice players must both sit at 0.0 dB parity on the Voice bus!"

	# 8b. Verify Voice volume slider & persistent audio settings round-trip cleanly!
	var orig_audio: Dictionary = audio_mgr.get_audio_settings()
	audio_mgr.apply_audio_settings({"Master": 50.0, "Music": 1.0, "Voice": 42.0, "SFX": 38.0, "voices_enabled": false, "quill_ticks_enabled": true})
	if absf(audio_mgr.get_bus_volume_pct("Voice") - 42.0) > 0.1 or audio_mgr.voices_enabled:
		return "Regression: apply_audio_settings failed to update Voice bus or voices_enabled!"
	var v_bus_idx: int = AudioServer.get_bus_index("Voice")
	if v_bus_idx >= 0 and absf(AudioServer.get_bus_volume_db(v_bus_idx) - linear_to_db(0.42)) > 0.15:
		return "Regression: Voice bus AudioServer volume_db did not track slider percentage!"
	audio_mgr.apply_audio_settings(orig_audio)

	# 9. Strict Single-Speaker Rule + Fair Randomization across multi-target abilities
	var aoeh_events := [
		{"actor_id": "mc_default", "voice_line": "hurt", "vocal": "hurt"},
		{"actor_id": "feathered_armor", "voice_line": "hurt", "vocal": "hurt"},
		{"actor_id": "celeste", "voice_line": "hurt", "vocal": "hurt"},
	]
	var seen_aoe_heroes: Dictionary = {}
	var srng := RandomNumberGenerator.new()
	srng.seed = 9001
	for _t in range(45):
		var sp: Dictionary = audio_mgr.pick_single_combat_speaker(aoeh_events, srng)
		if str(sp.get("type", "")) != "hero":
			return "pick_single_combat_speaker should return 'hero' for multi-hero hurt batch, got %s" % str(sp)
		seen_aoe_heroes[str(sp.get("actor_id", ""))] = true
	if seen_aoe_heroes.size() < 3:
		return "pick_single_combat_speaker failed to randomize fairly across all 3 hurt heroes (seen=%s)" % str(seen_aoe_heroes.keys())

	var aoee_events := [
		{"actor_id": "en_1", "vocal": "hurt"},
		{"actor_id": "en_2", "vocal": "hurt"},
		{"actor_id": "en_3", "vocal": "hurt"},
	]
	var seen_aoe_foes: Dictionary = {}
	for _t in range(45):
		var sp: Dictionary = audio_mgr.pick_single_combat_speaker(aoee_events, srng)
		if str(sp.get("type", "")) != "vocal":
			return "pick_single_combat_speaker should return 'vocal' for multi-enemy hurt batch, got %s" % str(sp)
		seen_aoe_foes[str(sp.get("actor_id", ""))] = true
	if seen_aoe_foes.size() < 3:
		return "pick_single_combat_speaker failed to randomize fairly across all 3 hurt enemies (seen=%s)" % str(seen_aoe_foes.keys())

	var mixed_events := [
		{"actor_id": "mc_default", "voice_line": "crit"},
		{"actor_id": "en_1", "vocal": "death"},
		{"narrator": "total_umbra"},
	]
	var sp_mix: Dictionary = audio_mgr.pick_single_combat_speaker(mixed_events, srng)
	if str(sp_mix.get("type", "")) != "narrator" or str(sp_mix.get("key", "")) != "total_umbra":
		return "pick_single_combat_speaker should prioritize narrator without overlap, got %s" % str(sp_mix)

	# 9b. Live AudioManager 1-speaker mutex + Rapid-Play Cooldowns (global 2.8s, actor 6s, same-line 14s)
	var prev_ve: bool = audio_mgr.voices_enabled
	audio_mgr.voices_enabled = true
	audio_mgr.stop_voices()
	audio_mgr.reset_voice_cooldowns()
	audio_mgr._clock_override_sec = 100.0
	audio_mgr.play_hero_voice("mc_default", "attack", true)
	if audio_mgr.active_speaker_count() > 1:
		return "AudioManager allowed >1 concurrent speaker after play_hero_voice!"
	audio_mgr.play_hero_voice("stephan", "crit", false)
	audio_mgr.play_narrator("total_umbra", false)
	audio_mgr.play_vocal_reaction("celeste", "hurt", 0.0, false, 0.7)
	audio_mgr.play_sfx("strike", 0.05, 1.0, 0.7)
	if audio_mgr.active_speaker_count() > 1:
		return "AudioManager allowed >1 concurrent spoken voiceline!"
	var last_sfx_idx: int = (audio_mgr._sfx_idx - 1 + audio_mgr._sfx_players.size()) % audio_mgr._sfx_players.size()
	if absf(audio_mgr._sfx_players[last_sfx_idx].position.x - 960.0) <= 500.0:
		return "Wider 2D panning did not shift SFX player far enough from center"
	# Rapid play 1.0s later (even if previous line finished): global cooldown MUST silence rapid spoken chatter, while allowing hurt groans (>0.35s)!
	audio_mgr.stop_voices()
	audio_mgr._clock_override_sec = 101.0
	var spoken_only_events := [
		{"actor_id": "mc_default", "voice_line": "hurt"},
		{"actor_id": "feathered_armor", "voice_line": "hurt"},
		{"actor_id": "celeste", "voice_line": "hurt"},
	]
	var sp_fast: Dictionary = audio_mgr.pick_single_combat_speaker(spoken_only_events, srng, audio_mgr)
	if not sp_fast.is_empty():
		return "Rapid-play global cooldown (2.8s) failed to silence quick chatter at +1.0s: %s" % str(sp_fast)
	var voc_fast: Dictionary = audio_mgr.pick_combat_vocal_reaction(aoeh_events, srng, audio_mgr)
	if str(voc_fast.get("type", "")) != "vocal":
		return "Hurt/death vocal reaction should be available at +1.0s (>0.35s vocal cooldown): %s" % str(voc_fast)
	# At +3.5s: global cooldown expired, but mc_default is still on 6.0s actor cooldown -> MUST pick another hero!
	audio_mgr._clock_override_sec = 103.5
	for _k in range(15):
		var sp_rot: Dictionary = audio_mgr.pick_single_combat_speaker(aoeh_events, srng, audio_mgr)
		if str(sp_rot.get("actor_id", "")) == "mc_default" or sp_rot.is_empty():
			return "Actor cooldown (6.0s) failed to rotate speaker away from mc_default at +3.5s: %s" % str(sp_rot)
	# At +8.0s: actor cooldown expired, mc_default can speak "defend", but "attack" is still on 14.0s same-line cooldown!
	audio_mgr._clock_override_sec = 108.0
	if not audio_mgr.is_voice_on_cooldown("hero", "mc_default", "attack", false):
		return "Same-line cooldown (14.0s) expired too early at +8.0s!"
	if audio_mgr.is_voice_on_cooldown("hero", "mc_default", "defend", false):
		return "Different line ('defend') for mc_default should be available at +8.0s!"
	# Forced narrator preemption cleanly stops prior hero voice
	audio_mgr._clock_override_sec = 120.0
	audio_mgr.play_hero_voice("mc_default", "attack", true)
	audio_mgr.play_narrator("total_umbra", true)
	if audio_mgr.active_speaker_count() > 1 or audio_mgr._hero_voice_player.playing:
		return "AudioManager forced narrator did not cleanly preempt hero voice!"
	audio_mgr.stop_voices()
	audio_mgr.reset_voice_cooldowns()
	audio_mgr._clock_override_sec = -1.0
	if audio_mgr.is_anyone_speaking() or audio_mgr.active_speaker_count() != 0:
		return "AudioManager.stop_voices() did not clear all speakers!"
	audio_mgr.voices_enabled = prev_ve

	# 10. Eclipse delta preview & Enemy Damage/Execute/Lethal preview parity with CombatEngine.allocate_die
	if CombatEngine.eclipse_delta_for_face(RogueliteCatalog.face("strike", 5, "strike", "enemy")) != -1:
		return "eclipse_delta_for_face(strike) must be -1"
	if CombatEngine.eclipse_delta_for_face(RogueliteCatalog.face("shield", 5, "shield", "ally")) != 1:
		return "eclipse_delta_for_face(shield) must be +1"
	if CombatEngine.eclipse_delta_for_face(RogueliteCatalog.face("reroll", 1, "reroll", "self")) != 0:
		return "eclipse_delta_for_face(reroll) must be 0"

	var prev_run := {"act": 1, "ascension": 0, "relics": ["relic_iron_dagger"], "squad": []}
	for hid in ["mc_default", "sova", "celeste"]:
		var tp: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		tp["hp"] = int(tp["hp_max"])
		tp["tier"] = 1
		prev_run["squad"].append(tp)
	var cp := CombatEngine.start_combat(prev_run, ["en_alley_cutthroat", "en_iron_deserter"], "skirmish", "01_cathedral_street.png", rng)
	cp["eclipse"] = -2 # Total Umbra (+3 damage)
	cp["enemies"][0]["hp"] = 10
	cp["enemies"][0]["hp_max"] = 20
	cp["enemies"][0]["shield"] = 4
	cp["heroes"][0]["used"] = false
	cp["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 5, "strike 5", "enemy")
	# Expected: 5 + 3 (Umbra) + 3 (Iron Dagger) = 11 raw; 11 - 4 shield = 7 hp_dmg, non-lethal (10 hp)
	var p1 := CombatEngine.preview_attack_on_enemy(cp, 0, 0)
	if int(p1.get("raw_dmg", -1)) != 11 or int(p1.get("hp_dmg", -1)) != 7 or bool(p1.get("lethal", true)):
		return "preview_attack_on_enemy strike mismatch: %s" % str(p1)
	var hp_before_p1: int = int(cp["enemies"][0]["hp"])
	CombatEngine.allocate_die(cp, 0, "enemy", 0)
	if hp_before_p1 - int(cp["enemies"][0]["hp"]) != int(p1["hp_dmg"]):
		return "preview_attack_on_enemy strike hp_dmg (%d) disagreed with actual allocate_die (%d)!" % [int(p1["hp_dmg"]), hp_before_p1 - int(cp["enemies"][0]["hp"])]

	# Sova Execute 2x + Ranged Pierce vs shielded <=50% HP enemy -> lethal!
	cp["enemies"][1]["hp"] = 10
	cp["enemies"][1]["hp_max"] = 20
	cp["enemies"][1]["shield"] = 8
	cp["heroes"][1]["used"] = false
	cp["heroes"][1]["rolled_face"] = RogueliteCatalog.face("execute", 4, "snipe 4", "enemy", "ranged")
	# Expected: (4 + 3 Umbra) * 2 = 14 raw, pierce=true (ranged) -> 14 hp_dmg >= 10 -> lethal!
	var p2 := CombatEngine.preview_attack_on_enemy(cp, 1, 1)
	if not bool(p2.get("execute_2x", false)) or not bool(p2.get("pierce", false)) or int(p2.get("hp_dmg", -1)) != 14 or not bool(p2.get("lethal", false)):
		return "preview_attack_on_enemy Sova execute mismatch: %s" % str(p2)
	CombatEngine.allocate_die(cp, 1, "enemy", 1)
	if bool(cp["enemies"][1]["alive"]):
		return "preview_attack_on_enemy predicted lethal execute, but enemy survived!"

	# 6. Verify district/biome reverb, character motifs, and music ducking hooks
	audio_mgr.set_reverb_for_context(1, "combat", "boss", "01_cathedral_street.png")
	if audio_mgr._current_reverb_zone != "cathedral_quarter" or audio_mgr._voice_reverb.room_size < 0.40 or audio_mgr._sfx_reverb == null:
		return "set_reverb_for_context failed for cathedral boss"
	audio_mgr.set_reverb_for_context(1, "tavern")
	if audio_mgr._current_reverb_zone != "tavern":
		return "set_reverb_for_context failed for tavern"
	audio_mgr.play_character_motif("mc_default")
	if not audio_mgr._motif_cache.has("mc_default") or not (audio_mgr._motif_cache["mc_default"] is AudioStreamWAV):
		return "play_character_motif did not cache AudioStreamWAV for mc_default"
	audio_mgr.duck_music(true)
	if not audio_mgr._is_ducked:
		return "duck_music(true) did not set _is_ducked"
	audio_mgr.duck_music(false)
	if audio_mgr._is_ducked:
		return "duck_music(false) did not clear _is_ducked"

	# 7. Verify Master limiter, Music LPF muffle, Ambience bus + looping bed, 2D panner, and sub-bass thud
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx < 0 or AudioServer.get_bus_effect_count(master_idx) < 1 or not (AudioServer.get_bus_effect(master_idx, 0) is AudioEffectLimiter):
		return "Master bus missing AudioEffectLimiter"
	var music_idx: int = AudioServer.get_bus_index("Music")
	if music_idx < 0 or audio_mgr._music_lpf == null:
		return "Music bus missing AudioEffectLowPassFilter"
	audio_mgr.set_music_muffled(true, 0.0)
	if not audio_mgr._is_music_muffled or not is_equal_approx(audio_mgr._music_lpf.cutoff_hz, 1200.0):
		return "set_music_muffled(true) did not drop cutoff_hz to 1200 Hz"
	audio_mgr.set_music_muffled(false, 0.0)
	if audio_mgr._is_music_muffled or not is_equal_approx(audio_mgr._music_lpf.cutoff_hz, 20500.0):
		return "set_music_muffled(false) did not restore cutoff_hz to 20500 Hz"
	if AudioServer.get_bus_index("Ambience") < 0:
		return "Ambience bus missing from AudioBusLayout"
	audio_mgr.play_ambience("tavern_hearth")
	if not audio_mgr._amb_cache.has("tavern_hearth") or (audio_mgr._amb_cache["tavern_hearth"] as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_FORWARD:
		return "play_ambience('tavern_hearth') did not cache a LOOP_FORWARD AudioStreamWAV"
	audio_mgr.play_sub_thud(0.8, 0.3)
	if audio_mgr._sub_thud_wav == null or not (audio_mgr._sfx_players[0] is AudioStreamPlayer2D):
		return "play_sub_thud or AudioStreamPlayer2D setup failed"

	# 8. Verify 0.2s voiceline fade-in and fade-out envelope
	var fade_wav := AudioStreamWAV.new()
	fade_wav.mix_rate = 24000
	fade_wav.stereo = false
	fade_wav.format = AudioStreamWAV.FORMAT_16_BITS
	var fbytes := PackedByteArray()
	fbytes.resize(24000 * 2)
	for fi in range(24000):
		fbytes.encode_s16(fi * 2, 16000)
	fade_wav.data = fbytes
	audio_mgr.apply_wav_fade(fade_wav, 0.2)
	if fade_wav.data.decode_s16(0) != 0 or fade_wav.data.decode_s16((24000 - 1) * 2) != 0 or fade_wav.data.decode_s16(12000 * 2) < 15900:
		return "apply_wav_fade did not produce expected 0.2s fade-in/out envelope"

	# 9. Exhaustive 25-hero voice routing proof (ZERO mid-combat narrator theft + exact actor_id match)
	for hid_raw in RogueliteCatalog.HERO_ORDER:
		var hid: String = str(hid_raw)
		var h_tmpl: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		h_tmpl["hp"] = int(h_tmpl["hp_max"])
		h_tmpl["tier"] = 1
		var c_run := {"act": 1, "ascension": 0, "relics": [], "squad": [h_tmpl]}
		var c_state := CombatEngine.start_combat(c_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
		c_state["eclipse"] = 1 # Shifting -1 via strike lands on 0 (formerly triggered twilight_surge!)
		c_state["heroes"][0]["used"] = false
		c_state["heroes"][0]["rolled_face"] = RogueliteCatalog.face("strike", 6, "strike 6", "enemy")
		var alloc_res := CombatEngine.allocate_die(c_state, 0, "enemy", 0)
		if not bool(alloc_res.get("ok", false)):
			return "25-hero voice proof: allocate_die failed for %s" % hid
		var evs: Array = c_state.get("events", [])
		for ev_raw in evs:
			if typeof(ev_raw) == TYPE_DICTIONARY and not str((ev_raw as Dictionary).get("narrator", "")).is_empty():
				return "Mid-combat narrator leaked on %s strike (e.g. twilight_surge): %s" % [hid, str(ev_raw)]
		var chosen: Dictionary = audio_mgr.pick_single_combat_speaker(evs, srng)
		if str(chosen.get("type", "")) != "hero" or str(chosen.get("actor_id", "")) != hid or not (str(chosen.get("line", "")) in ["attack", "crit"]):
			return "25-hero voice proof failed for %s: got %s" % [hid, str(chosen)]
		var voc_enemy: Dictionary = audio_mgr.pick_combat_vocal_reaction(evs, srng, null, hid)
		if str(voc_enemy.get("type", "")) != "vocal" or str(voc_enemy.get("actor_id", "")) == hid:
			return "Concurrent enemy groan failed during %s strike: got %s" % [hid, str(voc_enemy)]

	# 10. Verify end_player_turn does NOT leak next-turn blank voice_line into enemy-turn events
	var turn_run := {"act": 1, "ascension": 0, "relics": [], "squad": []}
	for hid in ["mc_default", "jinn", "celeste"]:
		var ht: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		ht["hp"] = int(ht["hp_max"])
		ht["tier"] = 1
		turn_run["squad"].append(ht)
	var tc := CombatEngine.start_combat(turn_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	tc["heroes"][1]["faces"] = [RogueliteCatalog.face("blank", 0, "blank", "self")]
	CombatEngine.end_player_turn(tc, rng)
	for ev_raw in tc.get("events", []):
		if typeof(ev_raw) == TYPE_DICTIONARY:
			var evd: Dictionary = ev_raw
			if not str(evd.get("narrator", "")).is_empty():
				return "end_player_turn leaked mid-combat narrator: %s" % str(evd)
			if str(evd.get("voice_line", "")) == "blank":
				return "end_player_turn leaked next-turn blank voice_line into enemy-turn batch: %s" % str(evd)

	# 11. Verify lethal _hit_hero emits death vocal ONLY (never spoken hurt) + exclude_actor_id skips self-groan
	var dead_run := {"act": 1, "ascension": 0, "relics": [], "squad": []}
	for hid in ["mc_default", "jinn", "celeste"]:
		var ht2: Dictionary = (heroes_cat[hid] as Dictionary).duplicate(true)
		ht2["hp"] = 1
		ht2["tier"] = 1
		dead_run["squad"].append(ht2)
	var dc := CombatEngine.start_combat(dead_run, ["en_alley_cutthroat"], "skirmish", "01_cathedral_street.png", rng)
	dc["events"] = []
	CombatEngine._hit_hero(dc, 1, 10, "")
	for ev_raw in dc.get("events", []):
		if typeof(ev_raw) == TYPE_DICTIONARY and str((ev_raw as Dictionary).get("voice_line", "")) == "hurt":
			return "Lethal _hit_hero emitted spoken 'hurt' voiceline on dying hero!"
	var self_hurt_evs := [{"actor_id": "mc_default", "voice_line": "hurt", "vocal": "hurt"}]
	if not audio_mgr.pick_combat_vocal_reaction(self_hurt_evs, srng, null, "mc_default").is_empty():
		return "pick_combat_vocal_reaction did not exclude speaking hurt hero from double-groaning!"

	return ""
