extends Node
## Autoload singleton ("AudioSynth").
## Procedurally synthesizes crisp PS2-era WAV sound effects:
##   - Firearms, melee swings, hitmarkers, pickups, cigarettes, vodka
##   - Multi-stage mechanical weapon reloads (M9, AK-47, Sawed-Off, Mosin) & Mosin bolt cycle
##   - Visceral PS2-era vocal death groans + body-collapse thud
##   - Faction-specific shouted Russian phrases (Gopniks vs Russian Cops / Militsiya)

const MIX_RATE: int = 22050
const VOICE_RATE: int = 12000

const GOPNIK_SHOUTS: Array[Dictionary] = [
	{"key": "gopnik_shout_0", "text": "CHEEKI BREEKI!"},
	{"key": "gopnik_shout_1", "text": "OPA, DAVAI!"},
	{"key": "gopnik_shout_2", "text": "SUDA IDI!"},
	{"key": "gopnik_shout_3", "text": "A NU, CHIKI-BRIKI!"},
]

const COP_SHOUTS: Array[Dictionary] = [
	{"key": "cop_shout_0", "text": "STOY! MILITSIYA!"},
	{"key": "cop_shout_1", "text": "RUKI VVERKH!"},
	{"key": "cop_shout_2", "text": "BROSAY ORUZHIYE!"},
	{"key": "cop_shout_3", "text": "RABOTAYEM!"},
]

var _streams: Dictionary = {} # String -> AudioStreamWAV


func _ready() -> void:
	_build_core_sounds()


func get_reload_sound_key(weapon_id: GameConfig.WeaponId) -> String:
	match weapon_id:
		GameConfig.WeaponId.M9_BERETTA:
			return "reload_pistol"
		GameConfig.WeaponId.AK47:
			return "reload_ak47"
		GameConfig.WeaponId.SAWED_OFF:
			return "reload_shotgun"
		GameConfig.WeaponId.MOSIN:
			return "reload_mosin"
		_:
			return "reload_pistol"


func get_random_faction_shout(team: GameConfig.Team) -> Dictionary:
	var list: Array[Dictionary] = COP_SHOUTS if team == GameConfig.Team.COPS else GOPNIK_SHOUTS
	return list[randi() % list.size()]


func get_random_death_sound_key() -> String:
	return "death_%d" % (randi() % 3)


func play_2d(sound_key: String, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream := _get_or_build_stream(sound_key)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	if AudioServer.get_bus_index("FX") != -1:
		player.bus = &"FX"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func play_3d(sound_key: String, world_pos: Vector3, volume_db: float = 0.0, max_distance: float = 42.0, pitch_jitter: float = 0.06) -> void:
	var stream := _get_or_build_stream(sound_key)
	if stream == null:
		return
	var scene_root := get_tree().current_scene if get_tree() != null else null
	if scene_root == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.max_distance = max_distance
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	if AudioServer.get_bus_index("FX") != -1:
		player.bus = &"FX"
	scene_root.add_child(player)
	player.global_position = world_pos
	player.finished.connect(player.queue_free)
	player.play()


func _build_core_sounds() -> void:
	_streams["m9_shot"] = _synth_gunshot(0.18, 220.0, 0.72, 16.0)
	_streams["ak47_shot"] = _synth_gunshot(0.24, 145.0, 0.90, 11.0)
	_streams["shotgun_shot"] = _synth_gunshot(0.36, 85.0, 1.0, 7.0)
	_streams["mosin_shot"] = _synth_gunshot(0.42, 110.0, 1.0, 6.0)
	_streams["knife_swing"] = _synth_whoosh(0.14, 900.0, 2400.0, 0.45)
	_streams["baton_swing"] = _synth_whoosh(0.20, 260.0, 620.0, 0.55)
	_streams["melee_hit"] = _synth_thud(0.14, 130.0, 0.85)
	_streams["hitmarker"] = _synth_beep(0.05, 1350.0, 0.35)
	_streams["headshot"] = _synth_beep(0.09, 1980.0, 0.55)
	_streams["pickup"] = _synth_chime(0.20, 520.0, 780.0, 0.45)
	_streams["empty_click"] = _synth_metal_click(0.05, 1150.0, 0.35)
	_streams["hurt"] = _synth_thud(0.16, 105.0, 0.65)
	_streams["cigarette"] = _synth_whoosh(0.45, 1600.0, 3200.0, 0.35)
	_streams["vodka"] = _synth_glug(0.70, 0.50)
	_streams["round_horn"] = _synth_chime(0.45, 220.0, 330.0, 0.55)
	_streams["body_fall"] = _synth_thud(0.26, 72.0, 0.72)

	# Mechanical bolt & multi-stage reloads
	_streams["mosin_bolt"] = _synth_mosin_bolt_cycle()
	_streams["reload_pistol"] = _synth_reload_pistol()
	_streams["reload"] = _streams["reload_pistol"]
	_streams["reload_ak47"] = _synth_reload_ak47()
	_streams["reload_shotgun"] = _synth_reload_shotgun()
	_streams["reload_mosin"] = _synth_reload_mosin()


func _get_or_build_stream(sound_key: String) -> AudioStreamWAV:
	if _streams.has(sound_key):
		return _streams[sound_key]

	var wav: AudioStreamWAV = null
	match sound_key:
		"death_0":
			wav = _synth_death_groan(158.0, 74.0, 0.58, 620.0, 1150.0, 101)
		"death_1":
			wav = _synth_death_groan(134.0, 62.0, 0.70, 520.0, 980.0, 202)
		"death_2":
			wav = _synth_death_groan(178.0, 86.0, 0.50, 700.0, 1320.0, 303)
		"gopnik_shout_0":
			# "CHEE-KI BREE-KI!"
			wav = _synth_voice_phrase([
				{"cons": "ch", "dur": 0.14, "f1": 310.0, "f2": 2250.0, "pitch": 1.12},
				{"cons": "k",  "dur": 0.12, "f1": 320.0, "f2": 2180.0, "pitch": 1.02},
				{"cons": "",   "dur": 0.05, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
				{"cons": "b",  "dur": 0.16, "f1": 310.0, "f2": 2280.0, "pitch": 1.18},
				{"cons": "k",  "dur": 0.15, "f1": 300.0, "f2": 2120.0, "pitch": 0.94},
			], 132.0, false, 701)
		"gopnik_shout_1":
			# "O-PA, DA-VAI!"
			wav = _synth_voice_phrase([
				{"cons": "",   "dur": 0.13, "f1": 560.0, "f2": 860.0,  "pitch": 1.16},
				{"cons": "p",  "dur": 0.13, "f1": 740.0, "f2": 1120.0, "pitch": 1.05},
				{"cons": "",   "dur": 0.06, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
				{"cons": "d",  "dur": 0.12, "f1": 730.0, "f2": 1100.0, "pitch": 1.08},
				{"cons": "v",  "dur": 0.21, "f1": 680.0, "f2": 1520.0, "pitch": 1.20},
			], 124.0, false, 702)
		"gopnik_shout_2":
			# "SU-DA I-DI!"
			wav = _synth_voice_phrase([
				{"cons": "s",  "dur": 0.14, "f1": 330.0, "f2": 880.0,  "pitch": 1.05},
				{"cons": "d",  "dur": 0.16, "f1": 740.0, "f2": 1120.0, "pitch": 1.18},
				{"cons": "",   "dur": 0.05, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
				{"cons": "",   "dur": 0.10, "f1": 310.0, "f2": 2200.0, "pitch": 1.06},
				{"cons": "d",  "dur": 0.18, "f1": 300.0, "f2": 2280.0, "pitch": 1.15},
			], 128.0, false, 703)
		"gopnik_shout_3":
			# "A NU, CHI-KI BRI-KI!"
			wav = _synth_voice_phrase([
				{"cons": "",   "dur": 0.10, "f1": 730.0, "f2": 1100.0, "pitch": 1.08},
				{"cons": "n",  "dur": 0.14, "f1": 320.0, "f2": 860.0,  "pitch": 1.16},
				{"cons": "ch", "dur": 0.12, "f1": 310.0, "f2": 2240.0, "pitch": 1.12},
				{"cons": "k",  "dur": 0.11, "f1": 310.0, "f2": 2160.0, "pitch": 1.04},
				{"cons": "b",  "dur": 0.14, "f1": 300.0, "f2": 2260.0, "pitch": 1.18},
				{"cons": "k",  "dur": 0.14, "f1": 300.0, "f2": 2100.0, "pitch": 0.92},
			], 130.0, false, 704)
		"cop_shout_0":
			# "STOY! MI-LI-TSI-YA!" (radio-filtered Militsiya command)
			wav = _synth_voice_phrase([
				{"cons": "s",  "dur": 0.20, "f1": 560.0, "f2": 920.0,  "pitch": 1.18},
				{"cons": "",   "dur": 0.08, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
				{"cons": "m",  "dur": 0.11, "f1": 310.0, "f2": 2200.0, "pitch": 1.04},
				{"cons": "l",  "dur": 0.13, "f1": 300.0, "f2": 2260.0, "pitch": 1.16},
				{"cons": "s",  "dur": 0.12, "f1": 320.0, "f2": 2100.0, "pitch": 1.08},
				{"cons": "",   "dur": 0.16, "f1": 740.0, "f2": 1180.0, "pitch": 0.94},
			], 116.0, true, 801)
		"cop_shout_1":
			# "RU-KI VVERKH!"
			wav = _synth_voice_phrase([
				{"cons": "r",  "dur": 0.15, "f1": 320.0, "f2": 860.0,  "pitch": 1.14},
				{"cons": "k",  "dur": 0.13, "f1": 300.0, "f2": 2220.0, "pitch": 1.06},
				{"cons": "",   "dur": 0.06, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
				{"cons": "v",  "dur": 0.22, "f1": 540.0, "f2": 1780.0, "pitch": 1.22},
				{"cons": "ch", "dur": 0.10, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
			], 112.0, true, 802)
		"cop_shout_2":
			# "BRO-SAY O-RU-ZHI-YE!"
			wav = _synth_voice_phrase([
				{"cons": "b",  "dur": 0.14, "f1": 570.0, "f2": 860.0,  "pitch": 1.12},
				{"cons": "s",  "dur": 0.16, "f1": 720.0, "f2": 1350.0, "pitch": 1.18},
				{"cons": "",   "dur": 0.06, "f1": 0.0,   "f2": 0.0,    "pitch": 1.0},
				{"cons": "",   "dur": 0.10, "f1": 560.0, "f2": 880.0,  "pitch": 1.04},
				{"cons": "r",  "dur": 0.14, "f1": 320.0, "f2": 880.0,  "pitch": 1.16},
				{"cons": "ch", "dur": 0.15, "f1": 510.0, "f2": 1820.0, "pitch": 0.96},
			], 114.0, true, 803)
		"cop_shout_3":
			# "RA-BO-TA-YEM!"
			wav = _synth_voice_phrase([
				{"cons": "r",  "dur": 0.13, "f1": 730.0, "f2": 1100.0, "pitch": 1.06},
				{"cons": "b",  "dur": 0.16, "f1": 570.0, "f2": 860.0,  "pitch": 1.18},
				{"cons": "t",  "dur": 0.13, "f1": 720.0, "f2": 1140.0, "pitch": 1.10},
				{"cons": "",   "dur": 0.18, "f1": 520.0, "f2": 1840.0, "pitch": 0.95},
			], 118.0, true, 804)

	if wav != null:
		_streams[sound_key] = wav
	return wav


# ============================================================================
# MECHANICAL RELOAD & MOSIN BOLT FOLEY SYNTHESIS
# ============================================================================

func _stamp_clack(buf: PackedFloat32Array, time_s: float, dur: float, freq: float, gain: float, noise_mix: float, rng: RandomNumberGenerator) -> void:
	var start_i := int(time_s * MIX_RATE)
	var count := int(dur * MIX_RATE)
	for j in range(count):
		var idx := start_i + j
		if idx < 0 or idx >= buf.size():
			continue
		var t := float(j) / float(MIX_RATE)
		var env := exp(-t * (28.0 / maxf(0.04, dur * 2.4)))
		var metal := sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 1.73 * t) * 0.30 + sin(TAU * freq * 2.81 * t) * 0.15
		var n := rng.randf_range(-1.0, 1.0)
		buf[idx] = clampf(buf[idx] + (metal * (1.0 - noise_mix) + n * noise_mix) * env * gain, -1.0, 1.0)


func _stamp_slide_scrape(buf: PackedFloat32Array, time_s: float, dur: float, f_start: float, f_end: float, gain: float, rng: RandomNumberGenerator) -> void:
	var start_i := int(time_s * MIX_RATE)
	var count := int(dur * MIX_RATE)
	var lp := 0.0
	for j in range(count):
		var idx := start_i + j
		if idx < 0 or idx >= buf.size():
			continue
		var p := float(j) / float(maxi(1, count))
		var env := sin(p * PI)
		var f := lerpf(f_start, f_end, p)
		var n := rng.randf_range(-1.0, 1.0)
		lp += clampf(f / float(MIX_RATE) * 2.5, 0.04, 0.85) * (n - lp)
		var ring := sin(TAU * f * (float(j) / float(MIX_RATE))) * 0.32
		buf[idx] = clampf(buf[idx] + (lp * 0.72 + ring) * env * gain, -1.0, 1.0)


func _synth_metal_click(dur: float, freq: float, gain: float) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(dur * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq)
	_stamp_clack(buf, 0.0, dur, freq, gain, 0.45, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_mosin_bolt_cycle() -> AudioStreamWAV:
	# 4-part mechanical Mosin bolt cycle: Lift -> Pull Back -> Push Forward -> Lock Down
	var buf := PackedFloat32Array()
	buf.resize(int(0.74 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1891
	_stamp_clack(buf, 0.01, 0.06, 1480.0, 0.65, 0.38, rng)                     # Unlock lift click
	_stamp_slide_scrape(buf, 0.14, 0.14, 1800.0, 950.0, 0.55, rng)             # Pull bolt back
	_stamp_clack(buf, 0.27, 0.07, 920.0, 0.72, 0.42, rng)                      # Rear stop + casing pop
	_stamp_slide_scrape(buf, 0.36, 0.14, 1050.0, 1950.0, 0.58, rng)            # Push bolt forward
	_stamp_clack(buf, 0.50, 0.08, 760.0, 0.82, 0.40, rng)                      # Chamber slam
	_stamp_clack(buf, 0.60, 0.07, 1320.0, 0.70, 0.35, rng)                     # Lock handle down
	return _create_wav(buf, MIX_RATE)


func _synth_reload_pistol() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.28 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	_stamp_clack(buf, 0.08, 0.05, 1650.0, 0.55, 0.35, rng)                     # Mag release button
	_stamp_slide_scrape(buf, 0.16, 0.16, 1500.0, 750.0, 0.45, rng)             # Mag drop out
	_stamp_slide_scrape(buf, 0.58, 0.14, 900.0, 1600.0, 0.50, rng)             # Mag slide in
	_stamp_clack(buf, 0.72, 0.08, 620.0, 0.82, 0.42, rng)                      # Mag lock slap
	_stamp_slide_scrape(buf, 0.96, 0.10, 1400.0, 2200.0, 0.58, rng)            # Slide pull
	_stamp_clack(buf, 1.08, 0.09, 1180.0, 0.85, 0.40, rng)                     # Slide snap forward
	return _create_wav(buf, MIX_RATE)


func _synth_reload_ak47() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.90 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	_stamp_clack(buf, 0.12, 0.07, 1120.0, 0.72, 0.40, rng)                     # Paddle latch hit
	_stamp_slide_scrape(buf, 0.24, 0.18, 1200.0, 580.0, 0.50, rng)             # Curved mag rock out
	_stamp_clack(buf, 0.98, 0.09, 540.0, 0.78, 0.45, rng)                      # Fresh mag catch
	_stamp_clack(buf, 1.14, 0.10, 820.0, 0.88, 0.38, rng)                      # Heavy rock-and-lock clunk
	_stamp_slide_scrape(buf, 1.44, 0.14, 1100.0, 1850.0, 0.65, rng)            # AK bolt carrier pull
	_stamp_clack(buf, 1.62, 0.12, 740.0, 0.95, 0.44, rng)                      # Iconic metallic AK bolt slam!
	return _create_wav(buf, MIX_RATE)


func _synth_reload_shotgun() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.68 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	_stamp_clack(buf, 0.10, 0.07, 1280.0, 0.72, 0.38, rng)                     # Top lever unlock
	_stamp_clack(buf, 0.22, 0.10, 480.0, 0.76, 0.48, rng)                      # Break barrels open
	_stamp_slide_scrape(buf, 0.34, 0.12, 1600.0, 1100.0, 0.45, rng)            # Spent shells eject
	_stamp_clack(buf, 0.72, 0.09, 390.0, 0.72, 0.35, rng)                      # Shell #1 push in
	_stamp_clack(buf, 1.02, 0.09, 410.0, 0.72, 0.35, rng)                      # Shell #2 push in
	_stamp_clack(buf, 1.38, 0.14, 520.0, 0.92, 0.46, rng)                      # Heavy break-action snap shut!
	return _create_wav(buf, MIX_RATE)


func _synth_reload_mosin() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(2.10 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1930
	_stamp_clack(buf, 0.08, 0.06, 1480.0, 0.68, 0.38, rng)                     # Bolt lift
	_stamp_slide_scrape(buf, 0.18, 0.14, 1750.0, 920.0, 0.56, rng)             # Bolt pull open
	_stamp_clack(buf, 0.62, 0.07, 1680.0, 0.58, 0.32, rng)                     # Stripper clip round 1
	_stamp_clack(buf, 0.92, 0.07, 1760.0, 0.62, 0.32, rng)                     # Stripper clip round 2
	_stamp_clack(buf, 1.22, 0.07, 1840.0, 0.64, 0.32, rng)                     # Stripper clip round 3
	_stamp_slide_scrape(buf, 1.56, 0.16, 1050.0, 1980.0, 0.62, rng)            # Bolt push forward
	_stamp_clack(buf, 1.76, 0.10, 740.0, 0.88, 0.42, rng)                      # Chamber slam
	_stamp_clack(buf, 1.88, 0.08, 1340.0, 0.74, 0.36, rng)                     # Lock bolt down
	return _create_wav(buf, MIX_RATE)


# ============================================================================
# PS2 FORMANT VOCAL SYNTHESIS: DEATH GROANS & FACTION SHOUT PHRASES
# ============================================================================

func _synth_death_groan(f0_start: float, f0_end: float, dur: float, f1: float, f2: float, seed_val: int) -> AudioStreamWAV:
	var count := int(dur * VOICE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var phase := 0.0
	var p1 := 0.0
	var p2 := 0.0
	var y1a := 0.0; var y1b := 0.0
	var y2a := 0.0; var y2b := 0.0

	# Resonant bandpass coefficients for two vocal formants
	var r1 := 0.94
	var c1 := 2.0 * r1 * cos(TAU * f1 / float(VOICE_RATE))
	var r2 := 0.92
	var c2 := 2.0 * r2 * cos(TAU * f2 / float(VOICE_RATE))

	for i in range(count):
		var p := float(i) / float(maxi(1, count))
		var f0 := lerpf(f0_start, f0_end, pow(p, 0.72)) + sin(p * 24.0) * 3.5
		phase = fmod(phase + f0 / float(VOICE_RATE), 1.0)
		# Raspy glottal sawtooth + breathy gasp noise
		var glottal := (1.0 - 2.0 * phase) * 0.75 + rng.randf_range(-0.35, 0.35)
		var env := minf(1.0, p * 16.0) * exp(-p * 3.2)

		var out1 := glottal * 0.14 + c1 * y1a - (r1 * r1) * y1b
		y1b = y1a; y1a = clampf(out1, -2.5, 2.5)

		var out2 := glottal * 0.09 + c2 * y2a - (r2 * r2) * y2b
		y2b = y2a; y2a = clampf(out2, -2.5, 2.5)

		# Subtle falling body thud layered near the end
		var thud := 0.0
		if p > 0.58:
			var tp := (p - 0.58) / 0.42
			thud = sin(TAU * 68.0 * tp * 0.35) * exp(-tp * 9.0) * 0.42

		p1 = p1 * 0.3 + (y1a * 0.7 + y2a * 0.5) * env * 0.72
		p2 = clampf(tanh(p1 * 1.5) * 0.78 + thud, -0.95, 0.95)
		buf[i] = p2

	return _create_wav(buf, VOICE_RATE)


func _synth_voice_phrase(syllables: Array[Dictionary], base_pitch: float, radio_fx: bool, seed_val: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var total_dur := 0.08 if radio_fx else 0.02
	for syl: Dictionary in syllables:
		total_dur += float(syl["dur"])
	if radio_fx:
		total_dur += 0.09

	var count := int(total_dur * VOICE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var cursor := int((0.05 if radio_fx else 0.01) * VOICE_RATE)

	# Cop walkie-talkie squelch chirp at start
	if radio_fx:
		_stamp_radio_chirp(buf, 0.005, 0.045, 1650.0, 2100.0, 0.24, rng)

	var glottal_phase := 0.0
	for syl: Dictionary in syllables:
		var dur := float(syl["dur"])
		var f1 := float(syl["f1"])
		var f2 := float(syl["f2"])
		var pitch_m := float(syl["pitch"])
		var cons: String = str(syl["cons"])
		var n_samp := int(dur * VOICE_RATE)

		if f1 <= 1.0 and cons.is_empty():
			cursor += n_samp
			continue

		var cons_len := mini(n_samp / 2, int(0.045 * VOICE_RATE)) if not cons.is_empty() else 0
		var r1 := 0.935
		var c1 := 2.0 * r1 * cos(TAU * maxf(180.0, f1) / float(VOICE_RATE))
		var r2 := 0.915
		var c2 := 2.0 * r2 * cos(TAU * maxf(400.0, f2) / float(VOICE_RATE))
		var y1a := 0.0; var y1b := 0.0
		var y2a := 0.0; var y2b := 0.0
		var hp_prev := 0.0

		for j in range(n_samp):
			var idx := cursor + j
			if idx >= count:
				break
			var p := float(j) / float(maxi(1, n_samp))
			var sample := 0.0

			# Consonant attack burst (fricative hiss or plosive pop)
			if j < cons_len:
				var cp := float(j) / float(maxi(1, cons_len))
				var n := rng.randf_range(-1.0, 1.0)
				var hp := n - hp_prev * 0.85
				hp_prev = n
				if cons == "s" or cons == "ch" or cons == "v":
					sample += hp * sin(cp * PI) * 0.55
				elif cons == "k" or cons == "t" or cons == "p" or cons == "b" or cons == "d":
					sample += (n * 0.65 + sin(TAU * 220.0 * cp * 0.04) * 0.5) * exp(-cp * 5.0) * 0.62
				elif cons == "r":
					var trill := 0.5 + 0.5 * sin(TAU * 28.0 * (float(j) / float(VOICE_RATE)))
					sample += n * trill * 0.32

			# Voiced shouted vowel through dual formant resonators
			if f1 > 1.0:
				var f0 := base_pitch * pitch_m * (1.06 - 0.14 * p)
				glottal_phase = fmod(glottal_phase + f0 / float(VOICE_RATE), 1.0)
				# Aggressive shouted glottal pulse + slight grit
				var src := (1.0 - 2.0 * glottal_phase) * 0.80 + (1.0 if glottal_phase < 0.18 else -0.2) * 0.35 + rng.randf_range(-0.18, 0.18)
				var v_env := minf(1.0, p * 12.0) * minf(1.0, (1.0 - p) * 7.0)

				var o1 := src * 0.14 + c1 * y1a - (r1 * r1) * y1b
				y1b = y1a; y1a = clampf(o1, -2.5, 2.5)
				var o2 := src * 0.11 + c2 * y2a - (r2 * r2) * y2b
				y2b = y2a; y2a = clampf(o2, -2.5, 2.5)

				sample += (y1a * 0.68 + y2a * 0.56) * v_env

			# PS2 megaphone / radio saturation & crispness
			if radio_fx:
				sample = tanh(sample * 2.2) * 0.70 + rng.randf_range(-0.025, 0.025)
			else:
				sample = tanh(sample * 1.75) * 0.78

			buf[idx] = clampf(buf[idx] + sample, -0.95, 0.95)

		cursor += n_samp

	# Cop walkie-talkie end squelch
	if radio_fx:
		_stamp_radio_chirp(buf, total_dur - 0.065, 0.055, 1300.0, 950.0, 0.22, rng)

	return _create_wav(buf, VOICE_RATE)


func _stamp_radio_chirp(buf: PackedFloat32Array, time_s: float, dur: float, f_start: float, f_end: float, gain: float, rng: RandomNumberGenerator) -> void:
	var start_i := int(time_s * VOICE_RATE)
	var count := int(dur * VOICE_RATE)
	for j in range(count):
		var idx := start_i + j
		if idx < 0 or idx >= buf.size():
			continue
		var p := float(j) / float(maxi(1, count))
		var t := float(j) / float(VOICE_RATE)
		var f := lerpf(f_start, f_end, p)
		var tone := sin(TAU * f * t) * 0.5 + rng.randf_range(-0.5, 0.5)
		buf[idx] = clampf(buf[idx] + tone * sin(p * PI) * gain, -0.95, 0.95)


# ============================================================================
# CORE SOUND SYNTHESIS PRIMITIVES
# ============================================================================

func _create_wav(samples: PackedFloat32Array, rate: int = MIX_RATE) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _synth_gunshot(duration: float, bass_freq: float, gain: float, decay: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(bass_freq * 100)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * decay)
		var noise := rng.randf_range(-1.0, 1.0)
		var punch := sin(TAU * (bass_freq * exp(-t * 8.0)) * t)
		samples[i] = (noise * 0.72 + punch * 0.55) * env * gain
	return _create_wav(samples)


func _synth_whoosh(duration: float, f_start: float, f_end: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f_start)
	var lp := 0.0
	for i in range(count):
		var p := float(i) / float(count)
		var env := sin(p * PI)
		var cutoff := lerpf(f_start, f_end, p) / float(MIX_RATE)
		lp += clampf(cutoff * 3.0, 0.02, 0.9) * (rng.randf_range(-1.0, 1.0) - lp)
		samples[i] = lp * env * gain
	return _create_wav(samples)


func _synth_thud(duration: float, freq: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 10)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 20.0)
		samples[i] = (sin(TAU * (freq * exp(-t * 9.0)) * t) * 0.85 + rng.randf_range(-0.25, 0.25)) * env * gain
	return _create_wav(samples)


func _synth_beep(duration: float, freq: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := 1.0 - (float(i) / float(count))
		samples[i] = sin(TAU * freq * t) * env * gain
	return _create_wav(samples)


@warning_ignore("integer_division")
func _synth_chime(duration: float, f1: float, f2: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var freq := f1 if i < count / 2 else f2
		var env := exp(-t * 4.5)
		samples[i] = (sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 1.5 * t) * 0.3) * env * gain
	return _create_wav(samples)


func _synth_glug(duration: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var pulse := pow(maxf(0.0, sin(TAU * 4.5 * t)), 2.0)
		var freq := 210.0 + 180.0 * sin(TAU * 4.5 * t)
		samples[i] = sin(TAU * freq * t) * pulse * gain
	return _create_wav(samples)
