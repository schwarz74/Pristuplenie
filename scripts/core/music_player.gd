extends Node
## Autoload singleton ("MusicPlayer").
## Lazily synthesizes and smoothly crossfades unique, seamlessly looping
## PS2-era lo-fi Soviet background music & map ambient tracks:
##   - "menu":       Post-Soviet Coldwave / Kino-style Minor Synth & Bassline
##   - "courtyard":  Dvor — Autumn Wind, Urban Rumble & Distant Accordion/Minor Chords
##   - "apartments": Khrushchevka — 50Hz Hallway Fluorescent Hum, Pipe Drones & Radio Pulse
##   - "forest":     Les — Misty Taiga Wind Swells, Somber Russian String Drone & Wood Chimes
##   - "airport":    Aeroport — Vast Terminal HVAC Hum, Distant Jet Wash & Soviet PA Chimes
##   - "backrooms":  Zakulisye — 60Hz Buzzing Fluorescent Tubes, Hollow Liminal Drone & Ballast Flicker
##   - "red_square": Krasnaya Ploshchad — Cold Moscow Wind, Solemn Spasskaya Kremlin Chimes & Soviet Brass Drone
##   - "poolrooms":  Basseyn — Echoing Chlorinated Water Lap, Hollow Tile Drips & Eerie Liminal Cyan Pad
##   - "metro":      Metro — Deep Underground Tunnel Rumble, Distant Rail Clack & Cavernous Stalinist Drone

const SAMPLE_RATE: int = 12000 # Warm lo-fi PS2 tape texture + fast synthesis
const CROSSFADE_TIME: float = 1.25

var _cache: Dictionary = {} # track_id -> AudioStreamWAV
var _player_a: AudioStreamPlayer
var _player_b: AudioStreamPlayer
var _active_is_a: bool = true
var _current_track: String = ""
var _fade_progress: float = 1.0
var _volume_linear: float = 0.65


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_volume_linear = GameState.music_volume

	_player_a = AudioStreamPlayer.new()
	_player_a.name = "MusicDeckA"
	add_child(_player_a)

	_player_b = AudioStreamPlayer.new()
	_player_b.name = "MusicDeckB"
	add_child(_player_b)


func play_track(track_id: String) -> void:
	if track_id == _current_track and _get_active_player().playing:
		return
	_current_track = track_id

	var stream: AudioStreamWAV = _get_or_build_track(track_id)
	if stream == null:
		return

	_active_is_a = not _active_is_a
	var incoming := _get_active_player()
	incoming.stream = stream
	incoming.volume_db = -60.0
	incoming.play()
	_fade_progress = 0.0


func set_music_volume(linear_0_to_1: float) -> void:
	_volume_linear = clampf(linear_0_to_1, 0.0, 1.0)
	GameState.music_volume = _volume_linear
	_apply_volumes()


func stop_music() -> void:
	_current_track = ""
	_player_a.stop()
	_player_b.stop()


func _process(delta: float) -> void:
	if _fade_progress < 1.0:
		_fade_progress = minf(1.0, _fade_progress + delta / CROSSFADE_TIME)
		_apply_volumes()
		if _fade_progress >= 1.0:
			var outgoing := _get_inactive_player()
			if outgoing.playing:
				outgoing.stop()


func _apply_volumes() -> void:
	var active := _get_active_player()
	var inactive := _get_inactive_player()
	if active == null or inactive == null:
		return

	var in_lin := _volume_linear * _fade_progress
	var out_lin := _volume_linear * (1.0 - _fade_progress)

	active.volume_db = linear_to_db(maxf(0.0005, in_lin * 0.42)) if in_lin > 0.001 else -80.0
	inactive.volume_db = linear_to_db(maxf(0.0005, out_lin * 0.42)) if out_lin > 0.001 else -80.0


func _get_active_player() -> AudioStreamPlayer:
	return _player_a if _active_is_a else _player_b


func _get_inactive_player() -> AudioStreamPlayer:
	return _player_b if _active_is_a else _player_a


func _get_or_build_track(track_id: String) -> AudioStreamWAV:
	if _cache.has(track_id):
		return _cache[track_id]

	var wav: AudioStreamWAV
	match track_id:
		"menu":
			wav = _synth_menu_coldwave()
		"courtyard":
			wav = _synth_courtyard_ambient()
		"apartments":
			wav = _synth_apartments_ambient()
		"forest":
			wav = _synth_forest_ambient()
		"airport":
			wav = _synth_airport_ambient()
		"backrooms":
			wav = _synth_backrooms_ambient()
		"red_square":
			wav = _synth_red_square_ambient()
		"poolrooms":
			wav = _synth_poolrooms_ambient()
		"metro":
			wav = _synth_metro_ambient()
		"office":
			wav = _synth_office_ambient()
		_:
			wav = _synth_courtyard_ambient()

	_cache[track_id] = wav
	return wav


# ============================================================================
# TRACK 1: MAIN MENU — POST-SOVIET COLDWAVE / KINO-STYLE MINOR SYNTH (8.0s loop)
# ============================================================================

func _synth_menu_coldwave() -> AudioStreamWAV:
	# 120 BPM, 4 bars (16 beats) = 8.0 seconds exact seamless musical loop
	# Progression: Am -> F -> Dm -> E7 (iconic melancholic Russian post-punk)
	var duration := 8.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var bass_roots: Array[float] = [110.0, 87.31, 73.42, 82.41] # A2, F2, D2, E2
	var chord_triads: Array[Array] = [
		[220.0, 261.63, 329.63],  # Am
		[174.61, 220.0, 261.63],  # F
		[146.83, 220.0, 293.66],  # Dm
		[164.81, 207.65, 246.94], # E
	]
	# 16 eighth-note / quarter-note haunting Soviet lead notes
	var lead_notes: Array[float] = [
		440.0, 0.0, 523.25, 493.88,
		440.0, 0.0, 392.00, 349.23,
		329.63, 293.66, 329.63, 440.0,
		415.30, 0.0, 329.63, 246.94,
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 2002
	var lp_noise := 0.0

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var bar_idx := mini(3, int(t / 2.0))
		var beat_pos := fmod(t, 0.5) / 0.5       # 0..1 per quarter-note beat
		var eighth_pos := fmod(t, 0.25) / 0.25   # 0..1 per eighth-note
		var step16 := mini(15, int(t / 0.5))

		# 1. Driving post-punk bass (sawtooth-ish warm harmonic)
		var bf := bass_roots[bar_idx]
		var bass_env := exp(-eighth_pos * 3.2)
		var bass := (sin(TAU * bf * t) * 0.65 + sin(TAU * bf * 2.0 * t) * 0.28 + sin(TAU * bf * 3.0 * t) * 0.12) * bass_env * 0.34

		# 2. Detuned Polivoks Soviet synth pad
		var triad: Array = chord_triads[bar_idx]
		var pad := 0.0
		for n_v: Variant in triad:
			var nf := float(n_v)
			pad += sin(TAU * nf * t) * 0.55 + sin(TAU * (nf * 1.006) * t) * 0.45
		pad *= 0.085

		# 3. Melancholic lead synth melody
		var lf := lead_notes[step16]
		var lead := 0.0
		if lf > 1.0:
			var lead_env := exp(-beat_pos * 2.4) * minf(1.0, beat_pos * 18.0)
			var vib := sin(TAU * 5.2 * t) * 0.008
			lead = (sin(TAU * lf * (1.0 + vib) * t) * 0.65 + sin(TAU * lf * 2.0 * t) * 0.22) * lead_env * 0.18

		# 4. Lo-fi drum machine (kick on beats 1 & 3, crisp snare on beats 2 & 4)
		var beat_in_bar := int(fmod(t, 2.0) / 0.5)
		var raw_noise := rng.randf_range(-1.0, 1.0)
		lp_noise += 0.14 * (raw_noise - lp_noise)
		var drums := 0.0
		if beat_in_bar == 0 or beat_in_bar == 2:
			var kick_f := 115.0 * exp(-beat_pos * 12.0) + 42.0
			drums += sin(TAU * kick_f * beat_pos * 0.5) * exp(-beat_pos * 10.0) * 0.30
		else:
			drums += raw_noise * exp(-beat_pos * 16.0) * 0.13
		# Subtle vinyl tape hiss
		drums += lp_noise * 0.025

		buf[i] = clampf(bass + pad + lead + drums, -0.95, 0.95)

	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 2: DVOR (COURTYARD) — AUTUMN WIND, URBAN HUM & DISTANT ACCORDION (10s)
# ============================================================================

func _synth_courtyard_ambient() -> AudioStreamWAV:
	var duration := 10.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1989
	var wind_lp := 0.0
	var rumble_lp := 0.0

	# Distant melancholic bayan/accordion chords drifting from an upper flat (Dm -> Bb -> Gm -> A)
	var chords: Array[Array] = [
		[146.83, 174.61, 220.0],
		[116.54, 174.61, 233.08],
		[196.00, 233.08, 293.66],
		[110.00, 164.81, 220.00],
	]

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		# Autumn wind sweeping between tall Khrushchevka blocks
		var gust := 0.55 + 0.45 * sin(TAU * 0.2 * t + sin(TAU * 0.1 * t))
		wind_lp += (0.04 + 0.05 * gust) * (n - wind_lp)
		rumble_lp += 0.015 * (n - rumble_lp)

		var city_hum := sin(TAU * 54.0 * t) * 0.06 + sin(TAU * 81.0 * t) * 0.03 + rumble_lp * 0.28
		var wind := wind_lp * (0.20 + 0.16 * gust)

		# Faint distant minor accordion swells
		var c_idx := mini(3, int(t / 2.5))
		var c_local := fmod(t, 2.5) / 2.5
		var swell := sin(c_local * PI)
		var accordion := 0.0
		for f_v: Variant in chords[c_idx]:
			var f := float(f_v)
			accordion += sin(TAU * f * t) * 0.6 + sin(TAU * (f * 2.0) * t) * 0.25 + sin(TAU * (f * 1.004) * t) * 0.25
		accordion *= swell * 0.055

		buf[i] = clampf(city_hum + wind + accordion, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.6 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 3: KHRUSHCHEVKA (APARTMENTS) — 50Hz FLUORESCENT & EERIE PIPE DRONE (10s)
# ============================================================================

func _synth_apartments_ambient() -> AudioStreamWAV:
	var duration := 10.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1974
	var lp := 0.0

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		lp += 0.06 * (n - lp)

		# Authentic Russian 50Hz electrical mains & fluorescent ballast hum
		var flicker := 0.88 + 0.12 * sin(TAU * 7.0 * t) * sin(TAU * 0.5 * t)
		var elec := (sin(TAU * 50.0 * t) * 0.11 + sin(TAU * 100.0 * t) * 0.07 + sin(TAU * 150.0 * t) * 0.04) * flicker

		# Brooding C-minor concrete interior drone (C2 + Eb2 + G2 slow breathing)
		var breath := 0.6 + 0.4 * sin(TAU * 0.2 * t)
		var drone := (sin(TAU * 65.41 * t) * 0.14 + sin(TAU * 77.78 * t) * 0.08 + sin(TAU * 98.0 * t) * 0.06) * breath

		# Distant muffled Soviet shortwave radio / numbers-station pulse every 2.5s
		var p_local := fmod(t, 2.5)
		var radio := 0.0
		if p_local < 0.22:
			var env := sin((p_local / 0.22) * PI)
			radio = sin(TAU * 587.33 * t) * env * 0.045
		elif p_local > 0.35 and p_local < 0.55:
			var env := sin(((p_local - 0.35) / 0.20) * PI)
			radio = sin(TAU * 523.25 * t) * env * 0.038

		buf[i] = clampf(elec + drone + radio + lp * 0.09, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.6 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 4: LES (FOREST) — TAIGA WIND, MELANCHOLIC STRING DRONE & WOOD CHIMES (10s)
# ============================================================================

func _synth_forest_ambient() -> AudioStreamWAV:
	var duration := 10.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1991
	var wind1 := 0.0
	var wind2 := 0.0

	# Somber Russian woodland E-minor harmonic progression (Em -> C -> Am -> B)
	var roots: Array[float] = [82.41, 65.41, 55.00, 61.74]
	var fifths: Array[float] = [123.47, 98.00, 82.41, 92.50]
	var high_chimes: Array[float] = [659.25, 587.33, 523.25, 493.88] # E5, D5, C5, B4

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)

		# Layered pine-canopy wind gusts
		var swell_a := 0.5 + 0.5 * sin(TAU * 0.1 * t)
		var swell_b := 0.5 + 0.5 * sin(TAU * 0.3 * t + 1.2)
		wind1 += (0.05 + 0.08 * swell_a) * (n - wind1)
		wind2 += (0.14 + 0.10 * swell_b) * (n - wind2)
		var wind := wind1 * 0.26 + (wind2 - wind1) * 0.14

		# Deep melancholic bowed string drone
		var seg := mini(3, int(t / 2.5))
		var local := fmod(t, 2.5) / 2.5
		var env := sin(local * PI)
		var f0 := roots[seg]
		var f1 := fifths[seg]
		var strings := (
			sin(TAU * f0 * t) * 0.55
			+ sin(TAU * f0 * 2.0 * t) * 0.25
			+ sin(TAU * f1 * t) * 0.35
			+ sin(TAU * (f1 * 1.005) * t) * 0.25
		) * (0.09 + 0.06 * env)

		# Sparse haunting high folk-flute / wood-chime note echoing through mist
		var chime := 0.0
		if local > 0.15 and local < 0.85:
			var ct := (local - 0.15) / 0.70
			var c_env := exp(-ct * 4.2) * minf(1.0, ct * 14.0)
			chime = sin(TAU * high_chimes[seg] * t) * c_env * 0.055

		buf[i] = clampf(wind + strings + chime, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.7 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 5: AEROPORT (TERMINAL) — CAVERN HVAC, JET WASH & SOVIET PA CHIMES (12s)
# ============================================================================

func _synth_airport_ambient() -> AudioStreamWAV:
	var duration := 12.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1980
	var hvac_lp := 0.0
	var jet_lp := 0.0

	# Classic nostalgic 3-note Soviet airport PA chime (G4 -> B4 -> D5) at t = 1.5s
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)

		# Spacious terminal HVAC & distant jet turbine wash outside the North glass
		var jet_swell := 0.5 + 0.5 * sin(TAU * (1.0 / 12.0) * t - 1.0)
		hvac_lp += 0.03 * (n - hvac_lp)
		jet_lp += (0.05 + 0.07 * jet_swell) * (n - jet_lp)

		var terminal_bed := hvac_lp * 0.24 + jet_lp * (0.12 + 0.14 * jet_swell)
		var sub_hum := sin(TAU * 60.0 * t) * 0.08 + sin(TAU * 90.0 * t) * 0.05

		# Ethereal echoing F-minor cold terminal synth pad
		var pad_mod := 0.55 + 0.45 * sin(TAU * (1.0 / 6.0) * t)
		var pad := (
			sin(TAU * 174.61 * t) * 0.45
			+ sin(TAU * 207.65 * t) * 0.35
			+ sin(TAU * 261.63 * t) * 0.35
			+ sin(TAU * 311.13 * t) * 0.20
		) * pad_mod * 0.065

		# Soft distant Soviet terminal PA announcement chime (3 warm bell tones)
		var chime := 0.0
		if t >= 1.5 and t < 4.5:
			var ct := t - 1.5
			if ct < 0.8:
				chime += sin(TAU * 392.0 * t) * exp(-ct * 3.8) * 0.075
			if ct >= 0.45 and ct < 1.5:
				var dt := ct - 0.45
				chime += sin(TAU * 493.88 * t) * exp(-dt * 3.6) * 0.075
			if ct >= 0.90 and ct < 2.8:
				var dt2 := ct - 0.90
				chime += sin(TAU * 587.33 * t) * exp(-dt2 * 2.5) * 0.085

		buf[i] = clampf(terminal_bed + sub_hum + pad + chime, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.8 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 6: ZAKULISYE (BACKROOMS) — 60Hz FLUORESCENT BUZZ & LIMINAL HUM (10s)
# ============================================================================

func _synth_backrooms_ambient() -> AudioStreamWAV:
	var duration := 10.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2019
	var room_lp := 0.0
	var hiss_lp := 0.0

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		room_lp += 0.035 * (n - room_lp)
		hiss_lp += 0.22 * (n - hiss_lp)

		# Iconic Level 0 incessant fluorescent tube hum (60Hz + 120Hz + 180Hz + 240Hz harmonics)
		var ballast_wobble := 0.92 + 0.08 * sin(TAU * 0.4 * t) + 0.04 * sin(TAU * 13.0 * t)
		var buzz := (
			sin(TAU * 60.0 * t) * 0.14
			+ sin(TAU * 120.0 * t) * 0.16
			+ sin(TAU * 180.0 * t) * 0.07
			+ sin(TAU * 240.0 * t) * 0.045
		) * ballast_wobble

		# Occasional subtle fluorescent starter flicker burst
		var flick_t := fmod(t, 3.333)
		var flicker := 0.0
		if flick_t > 2.85 and flick_t < 3.05:
			flicker = (hiss_lp - room_lp) * 0.14 * (0.5 + 0.5 * sin(TAU * 32.0 * t))

		# Hollow liminal empty-room undertone (unsettling tritone-tinged low swell)
		var swell := 0.55 + 0.45 * sin(TAU * 0.1 * t)
		var liminal_drone := (
			sin(TAU * 55.0 * t) * 0.08
			+ sin(TAU * 77.78 * t) * 0.045
			+ sin(TAU * 110.0 * t) * 0.04
		) * swell

		buf[i] = clampf(buzz + flicker + liminal_drone + room_lp * 0.16, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.6 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 7: KRASNAYA PLOSHCHAD (RED SQUARE) — MOSCOW WIND & KREMLIN CHIMES (12s)
# ============================================================================

func _synth_red_square_ambient() -> AudioStreamWAV:
	var duration := 12.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1945
	var wind_lp := 0.0
	var sub_lp := 0.0

	# Solemn Kremlin Spasskaya Tower bell chime sequence (C4 -> G3 -> A3 -> E3)
	var chime_times: Array[float] = [1.0, 2.6, 4.2, 5.8]
	var chime_freqs: Array[float] = [261.63, 196.00, 220.00, 164.81]

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)

		# Cold autumn Moscow dusk breeze across vast Red Square cobblestones
		var gust := 0.55 + 0.45 * sin(TAU * (1.0 / 6.0) * t)
		wind_lp += (0.04 + 0.05 * gust) * (n - wind_lp)
		sub_lp += 0.015 * (n - sub_lp)
		var wind := wind_lp * (0.20 + 0.14 * gust) + sub_lp * 0.22

		# Solemn low Soviet minor brass / choral pad (C2 + G2 + Eb3)
		var breath := 0.55 + 0.45 * sin(TAU * (1.0 / 12.0) * t)
		var brass := (
			sin(TAU * 65.41 * t) * 0.50
			+ sin(TAU * 130.81 * t) * 0.30
			+ sin(TAU * 98.00 * t) * 0.28
			+ sin(TAU * 155.56 * t) * 0.16
		) * breath * 0.12

		# Distant echoing Spasskaya bronze bells
		var bells := 0.0
		for k in range(chime_times.size()):
			var dt := t - chime_times[k]
			if dt >= 0.0 and dt < 3.6:
				var f := chime_freqs[k]
				var env := exp(-dt * 1.45) * minf(1.0, dt * 30.0)
				bells += (sin(TAU * f * t) * 0.65 + sin(TAU * (f * 2.003) * t) * 0.25 + sin(TAU * (f * 2.99) * t) * 0.12) * env * 0.09

		buf[i] = clampf(wind + brass + bells, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.8 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 8: BASSEYN (SOVIET POOLROOMS) — ECHOING WATER, DRIPS & LIMINAL HUM (12s)
# ============================================================================

func _synth_poolrooms_ambient() -> AudioStreamWAV:
	var duration := 12.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1937
	var water_lp := 0.0
	var vent_lp := 0.0

	var drip_times: Array[float] = [1.4, 3.9, 6.2, 8.7, 10.6]
	var drip_freqs: Array[float] = [920.0, 1140.0, 840.0, 1050.0, 980.0]

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)

		# Gentle echoing indoor pool water lapping & humid Soviet pool dehumidifier hum
		var lap := 0.5 + 0.5 * sin(TAU * 0.25 * t + sin(TAU * 0.0833 * t))
		water_lp += (0.06 + 0.09 * lap) * (n - water_lp)
		vent_lp += 0.02 * (n - vent_lp)
		var pool_bed := water_lp * (0.14 + 0.12 * lap) + vent_lp * 0.18 + sin(TAU * 50.0 * t) * 0.055

		# Ethereal hollow liminal tiled-room reverb pad (Dmaj7 / F#m floating dreamy chords)
		var pad_mod := 0.60 + 0.40 * sin(TAU * (1.0 / 6.0) * t)
		var pad := (
			sin(TAU * 146.83 * t) * 0.42
			+ sin(TAU * 220.00 * t) * 0.34
			+ sin(TAU * 277.18 * t) * 0.26
			+ sin(TAU * 329.63 * t) * 0.20
			+ sin(TAU * 221.20 * t) * 0.18
		) * pad_mod * 0.075

		# Echoing ceramic-tile water droplets (fast upward pitch chirp + faint tile echo)
		var drips := 0.0
		for k in range(drip_times.size()):
			var dt := t - drip_times[k]
			if dt >= 0.0 and dt < 0.28:
				var f := drip_freqs[k] * (1.0 + dt * 2.4)
				drips += sin(TAU * f * dt) * exp(-dt * 24.0) * 0.14
			var echo_dt := dt - 0.34
			if echo_dt >= 0.0 and echo_dt < 0.28:
				var f2 := drip_freqs[k] * (1.0 + echo_dt * 2.0)
				drips += sin(TAU * f2 * echo_dt) * exp(-echo_dt * 22.0) * 0.055

		buf[i] = clampf(pool_bed + pad + drips, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.8 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 9: METRO (SOVIET STATION) — TUNNEL RUMBLE, RAIL CLACK & STONE DRONE (12s)
# ============================================================================

func _synth_metro_ambient() -> AudioStreamWAV:
	var duration := 12.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1935
	var rumble_lp := 0.0
	var draft_lp := 0.0

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)

		# Deep underground tunnel air draft & distant approaching/receding metro train swell
		var train_pass := exp(-pow((t - 6.0) / 2.6, 2.0))
		rumble_lp += 0.018 * (n - rumble_lp)
		draft_lp += (0.04 + 0.08 * train_pass) * (n - draft_lp)
		var tunnel_bed := rumble_lp * (0.30 + 0.24 * train_pass) + draft_lp * (0.14 + 0.16 * train_pass)

		# Distant Soviet metro traction motor whine + rhythmic rail-joint clack during train pass
		var motor := (sin(TAU * 50.0 * t) * 0.07 + sin(TAU * 100.0 * t) * 0.04) + sin(TAU * (180.0 + 45.0 * train_pass) * t) * train_pass * 0.045
		var clack_phase := fmod(t, 0.6)
		var clack := 0.0
		if clack_phase < 0.04 or (clack_phase > 0.14 and clack_phase < 0.18):
			clack = n * train_pass * 0.11

		# Brooding cavernous Soviet underground palace stone drone (A1 + E2 + C3)
		var swell := 0.65 + 0.35 * sin(TAU * (1.0 / 6.0) * t)
		var drone := (
			sin(TAU * 55.00 * t) * 0.45
			+ sin(TAU * 82.41 * t) * 0.30
			+ sin(TAU * 130.81 * t) * 0.18
		) * swell * 0.11

		buf[i] = clampf(tunnel_bed + motor + clack + drone, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.8 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# TRACK 10: MEGACORP (LIMINAL OFFICE) — 60Hz HVAC, FLUORESCENTS & ELEVATOR CHIME (12s)
# ============================================================================

func _synth_office_ambient() -> AudioStreamWAV:
	var duration := 12.0
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1998
	var hvac_lp := 0.0
	var air_lp := 0.0

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var n := rng.randf_range(-1.0, 1.0)

		# Vast empty corporate floor HVAC air-handler wash & ceiling vent hiss
		var duct_swell := 0.55 + 0.45 * sin(TAU * (1.0 / 12.0) * t)
		hvac_lp += 0.025 * (n - hvac_lp)
		air_lp += (0.09 + 0.04 * duct_swell) * (n - air_lp)
		var hvac := hvac_lp * 0.24 + (air_lp - hvac_lp) * 0.14

		# American 60Hz fluorescent lighting & server-room transformer drone
		var ballast := 0.94 + 0.06 * sin(TAU * 0.5 * t)
		var hum := (
			sin(TAU * 60.0 * t) * 0.11
			+ sin(TAU * 120.0 * t) * 0.095
			+ sin(TAU * 180.0 * t) * 0.04
		) * ballast

		# Unsettling sterile after-hours corporate synth pad (F#m9 hollow wash)
		var pad_mod := 0.58 + 0.42 * sin(TAU * (1.0 / 6.0) * t + 0.8)
		var pad := (
			sin(TAU * 92.50 * t) * 0.40
			+ sin(TAU * 138.59 * t) * 0.30
			+ sin(TAU * 164.81 * t) * 0.24
			+ sin(TAU * 207.65 * t) * 0.16
		) * pad_mod * 0.07

		# Distant echoing empty-lobby elevator arrival chime (E5 -> C5) around t = 4.2s
		var chime := 0.0
		if t >= 4.2 and t < 6.8:
			var dt := t - 4.2
			if dt < 1.2:
				chime += sin(TAU * 659.25 * t) * exp(-dt * 3.4) * 0.065
			if dt >= 0.42:
				var dt2 := dt - 0.42
				chime += sin(TAU * 523.25 * t) * exp(-dt2 * 2.4) * 0.070

		buf[i] = clampf(hvac + hum + pad + chime, -0.9, 0.9)

	_crossfade_loop_seam(buf, int(0.8 * SAMPLE_RATE))
	return _pack_loop_wav(buf)


# ============================================================================
# SEAMLESS LOOP CROSSFADE & 16-BIT WAV PACKING
# ============================================================================

func _crossfade_loop_seam(buf: PackedFloat32Array, fade_samples: int) -> void:
	var n := buf.size()
	var f := mini(fade_samples, int(float(n) * 0.25))
	for i in range(f):
		var w := float(i) / float(f)
		var tail_idx := n - f + i
		var blended := buf[i] * w + buf[tail_idx] * (1.0 - w)
		buf[i] = blended
		buf[tail_idx] = blended


func _pack_loop_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count := samples.size()
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var s := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = data
	return wav
