extends Node
## Autoload singleton ("AudioSynth").
## Procedurally synthesizes realistic PS2-era WAV sound effects at 22,050 Hz:
##   - Realistic Rosenberg-glottal 4-formant Russian voices with coarticulation,
##     vocal grit, jitter/shimmer, consonant bursts, and rolled alveolar 'R'
##   - Distinct faction acoustics: Soviet Militsiya VHF walkie-talkie radio chain
##     (PTT clicks, bandpass, squelch, officer whistle) vs. raw outdoor Gopnik
##     street shouts with concrete courtyard slapback
##   - Faction-specific hurt grunts (kevlar vest vs. tracksuit impact + vocal pain),
##     death groans + body/gear collapse (with Cop radio flatline squelch),
##     balisong vs. PR-73 baton melee foley, and boot vs. sneaker footsteps
##   - Firearms, hitmarkers, pickups, cigarettes, vodka, and multi-stage reloads

const MIX_RATE: int = 22050
const VOICE_RATE: int = 22050

const GOPNIK_SHOUTS: Array[Dictionary] = [
	{"key": "gopnik_shout_0", "text": "CHEEKI BREEKI!"},
	{"key": "gopnik_shout_1", "text": "OPA, DAVAI!"},
	{"key": "gopnik_shout_2", "text": "SUDA IDI!"},
	{"key": "gopnik_shout_3", "text": "A NU, CHIKI-BRIKI!"},
	{"key": "gopnik_shout_4", "text": "BLIN, DAVAI!"},
]

const COP_SHOUTS: Array[Dictionary] = [
	{"key": "cop_shout_0", "text": "STOY! MILITSIYA!"},
	{"key": "cop_shout_1", "text": "RUKI VVERKH!"},
	{"key": "cop_shout_2", "text": "BROSAY ORUZHIYE!"},
	{"key": "cop_shout_3", "text": "RABOTAYEM!"},
	{"key": "cop_shout_4", "text": "NA ZEMLYU!"},
]

var _streams: Dictionary = {} # String -> AudioStreamWAV


func _ready() -> void:
	_build_core_sounds()


func get_reload_sound_key(weapon_id: GameConfig.WeaponId) -> String:
	match weapon_id:
		GameConfig.WeaponId.M9_BERETTA:
			return "reload_pistol"
		GameConfig.WeaponId.MP38:
			return "reload_mp38"
		GameConfig.WeaponId.AK47:
			return "reload_ak47"
		GameConfig.WeaponId.SAWED_OFF:
			return "reload_shotgun"
		GameConfig.WeaponId.MOSIN:
			return "reload_mosin"
		_:
			return "reload_pistol"


func get_melee_hit_sound_key(weapon_id: GameConfig.WeaponId) -> String:
	if weapon_id == GameConfig.WeaponId.POLICE_BATON:
		return "baton_hit"
	if weapon_id == GameConfig.WeaponId.BUTTERFLY_KNIFE:
		return "knife_hit"
	return "melee_hit"


func get_random_faction_shout(team: GameConfig.Team) -> Dictionary:
	var list: Array[Dictionary] = COP_SHOUTS if team == GameConfig.Team.COPS else GOPNIK_SHOUTS
	return list[randi() % list.size()]


func get_random_hurt_sound_key(team: GameConfig.Team = GameConfig.Team.GOPNIKS) -> String:
	var prefix := "cop_hurt_" if team == GameConfig.Team.COPS else "gopnik_hurt_"
	return "%s%d" % [prefix, randi() % 3]


func get_random_death_sound_key(team: GameConfig.Team = GameConfig.Team.GOPNIKS) -> String:
	var prefix := "cop_death_" if team == GameConfig.Team.COPS else "gopnik_death_"
	return "%s%d" % [prefix, randi() % 3]


func get_random_footstep_sound_key(team: GameConfig.Team) -> String:
	var prefix := "cop_step_" if team == GameConfig.Team.COPS else "gopnik_step_"
	return "%s%d" % [prefix, randi() % 2]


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
	_streams["mp38_shot"] = _synth_mp38_shot()
	_streams["ak47_shot"] = _synth_gunshot(0.24, 145.0, 0.90, 11.0)
	_streams["shotgun_shot"] = _synth_gunshot(0.36, 85.0, 1.0, 7.0)
	_streams["mosin_shot"] = _synth_gunshot(0.42, 110.0, 1.0, 6.0)

	# Realistic faction melee foley (Gopnik balisong vs. Cop PR-73 rubber baton)
	_streams["knife_swing"] = _synth_balisong_swing()
	_streams["baton_swing"] = _synth_baton_swing()
	_streams["knife_hit"] = _synth_knife_hit()
	_streams["baton_hit"] = _synth_baton_hit()
	_streams["melee_hit"] = _streams["knife_hit"]

	_streams["hitmarker"] = _synth_beep(0.05, 1350.0, 0.35)
	_streams["headshot"] = _synth_beep(0.09, 1980.0, 0.55)
	_streams["pickup"] = _synth_chime(0.20, 520.0, 780.0, 0.45)
	_streams["empty_click"] = _synth_metal_click(0.05, 1150.0, 0.35)
	_streams["cigarette"] = _synth_whoosh(0.45, 1600.0, 3200.0, 0.35)
	_streams["vodka"] = _synth_glug(0.70, 0.50)
	_streams["round_horn"] = _synth_chime(0.45, 220.0, 330.0, 0.55)
	_streams["body_fall"] = _synth_body_collapse(false, 505)

	# Faction footsteps (Cop leather patrol boots + belt vs. Gopnik rubber sneakers + tracksuit)
	_streams["cop_step_0"] = _synth_footstep(true, 1101)
	_streams["cop_step_1"] = _synth_footstep(true, 1102)
	_streams["gopnik_step_0"] = _synth_footstep(false, 1201)
	_streams["gopnik_step_1"] = _synth_footstep(false, 1202)

	# Generic fallback hurt sound
	_streams["hurt"] = _synth_hurt_grunt(false, 140.0, 580.0, 1220.0, 401)

	# Mechanical bolt & multi-stage reloads
	_streams["mosin_bolt"] = _synth_mosin_bolt_cycle()
	_streams["reload_pistol"] = _synth_reload_pistol()
	_streams["reload"] = _streams["reload_pistol"]
	_streams["reload_mp38"] = _synth_reload_mp38()
	_streams["reload_ak47"] = _synth_reload_ak47()
	_streams["reload_shotgun"] = _synth_reload_shotgun()
	_streams["reload_mosin"] = _synth_reload_mosin()


func _get_or_build_stream(sound_key: String) -> AudioStreamWAV:
	if _streams.has(sound_key):
		return _streams[sound_key]

	var wav: AudioStreamWAV = null
	match sound_key:
		# ---- Faction Hurt Grunts ----
		"gopnik_hurt_0":
			wav = _synth_hurt_grunt(false, 148.0, 680.0, 1180.0, 411)
		"gopnik_hurt_1":
			wav = _synth_hurt_grunt(false, 134.0, 540.0, 1080.0, 412)
		"gopnik_hurt_2":
			wav = _synth_hurt_grunt(false, 162.0, 740.0, 1320.0, 413)
		"cop_hurt_0":
			wav = _synth_hurt_grunt(true, 114.0, 500.0, 1020.0, 421)
		"cop_hurt_1":
			wav = _synth_hurt_grunt(true, 106.0, 580.0, 1120.0, 422)
		"cop_hurt_2":
			wav = _synth_hurt_grunt(true, 122.0, 470.0, 960.0, 423)

		# ---- Faction Death Groans + Gear/Body Collapse ----
		"gopnik_death_0", "death_0":
			wav = _synth_death_groan(false, 154.0, 68.0, 0.72, 660.0, 1180.0, 101)
		"gopnik_death_1", "death_1":
			wav = _synth_death_groan(false, 138.0, 60.0, 0.82, 540.0, 1040.0, 202)
		"gopnik_death_2", "death_2":
			wav = _synth_death_groan(false, 170.0, 78.0, 0.64, 720.0, 1320.0, 303)
		"cop_death_0":
			wav = _synth_death_groan(true, 122.0, 56.0, 0.88, 520.0, 1020.0, 111)
		"cop_death_1":
			wav = _synth_death_groan(true, 112.0, 52.0, 0.94, 480.0, 960.0, 212)
		"cop_death_2":
			wav = _synth_death_groan(true, 130.0, 62.0, 0.80, 580.0, 1080.0, 313)

		# ---- Gopnik Shouts (Raw outdoor street voice + courtyard slapback) ----
		"gopnik_shout_0":
			# "CHEE-KI BREE-KI!"
			wav = _synth_voice_phrase([
				{"cons": "ch", "dur": 0.14, "f1": 290.0, "f1e": 280.0, "f2": 2220.0, "f2e": 2300.0, "p0": 1.12, "p1": 1.18},
				{"cons": "k",  "dur": 0.11, "f1": 310.0, "f1e": 300.0, "f2": 2120.0, "f2e": 2180.0, "p0": 1.04, "p1": 0.96},
				{"cons": "",   "dur": 0.04, "f1": 0.0,   "f2": 0.0},
				{"cons": "b",  "dur": 0.07, "f1": 420.0, "f1e": 320.0, "f2": 1350.0, "f2e": 1950.0, "p0": 1.14, "p1": 1.22, "trill": true},
				{"cons": "",   "dur": 0.11, "f1": 290.0, "f1e": 280.0, "f2": 2250.0, "f2e": 2320.0, "p0": 1.22, "p1": 1.12},
				{"cons": "k",  "dur": 0.14, "f1": 305.0, "f1e": 330.0, "f2": 2140.0, "f2e": 1980.0, "p0": 1.02, "p1": 0.86},
			], 130.0, false, false, 701)
		"gopnik_shout_1":
			# "O-PA, DA-VAI!"
			wav = _synth_voice_phrase([
				{"cons": "",   "dur": 0.13, "f1": 540.0, "f1e": 500.0, "f2": 880.0,  "f2e": 820.0,  "p0": 1.12, "p1": 1.22},
				{"cons": "p",  "dur": 0.13, "f1": 740.0, "f1e": 700.0, "f2": 1150.0, "f2e": 1100.0, "p0": 1.06, "p1": 0.94},
				{"cons": "",   "dur": 0.06, "f1": 0.0,   "f2": 0.0},
				{"cons": "d",  "dur": 0.11, "f1": 720.0, "f1e": 740.0, "f2": 1140.0, "f2e": 1180.0, "p0": 1.04, "p1": 1.12},
				{"cons": "v",  "dur": 0.22, "f1": 740.0, "f1e": 340.0, "f2": 1160.0, "f2e": 2180.0, "p0": 1.18, "p1": 0.92},
			], 124.0, false, false, 702)
		"gopnik_shout_2":
			# "SU-DA I-DI!"
			wav = _synth_voice_phrase([
				{"cons": "s",  "dur": 0.14, "f1": 320.0, "f1e": 350.0, "f2": 860.0,  "f2e": 940.0,  "p0": 1.04, "p1": 1.08},
				{"cons": "d",  "dur": 0.16, "f1": 750.0, "f1e": 700.0, "f2": 1180.0, "f2e": 1120.0, "p0": 1.18, "p1": 1.04},
				{"cons": "",   "dur": 0.05, "f1": 0.0,   "f2": 0.0},
				{"cons": "",   "dur": 0.09, "f1": 300.0, "f1e": 290.0, "f2": 2160.0, "f2e": 2240.0, "p0": 1.04, "p1": 1.10},
				{"cons": "d",  "dur": 0.19, "f1": 290.0, "f1e": 310.0, "f2": 2280.0, "f2e": 2140.0, "p0": 1.20, "p1": 0.92},
			], 128.0, false, false, 703)
		"gopnik_shout_3":
			# "A NU, CHI-KI BRI-KI!"
			wav = _synth_voice_phrase([
				{"cons": "",   "dur": 0.09, "f1": 730.0, "f1e": 700.0, "f2": 1140.0, "f2e": 1120.0, "p0": 1.06, "p1": 1.10},
				{"cons": "n",  "dur": 0.13, "f1": 330.0, "f1e": 310.0, "f2": 860.0,  "f2e": 820.0,  "p0": 1.16, "p1": 1.06},
				{"cons": "",   "dur": 0.04, "f1": 0.0,   "f2": 0.0},
				{"cons": "ch", "dur": 0.12, "f1": 295.0, "f1e": 285.0, "f2": 2200.0, "f2e": 2260.0, "p0": 1.12, "p1": 1.16},
				{"cons": "k",  "dur": 0.10, "f1": 305.0, "f1e": 300.0, "f2": 2120.0, "f2e": 2160.0, "p0": 1.04, "p1": 0.98},
				{"cons": "b",  "dur": 0.14, "f1": 320.0, "f1e": 285.0, "f2": 1900.0, "f2e": 2280.0, "p0": 1.20, "p1": 1.10, "trill": true},
				{"cons": "k",  "dur": 0.14, "f1": 300.0, "f1e": 325.0, "f2": 2140.0, "f2e": 1960.0, "p0": 1.00, "p1": 0.85},
			], 132.0, false, false, 704)
		"gopnik_shout_4":
			# "BLIN, DA-VAI!"
			wav = _synth_voice_phrase([
				{"cons": "b",  "dur": 0.15, "f1": 360.0, "f1e": 295.0, "f2": 1480.0, "f2e": 2180.0, "p0": 1.16, "p1": 1.02},
				{"cons": "n",  "dur": 0.06, "f1": 280.0, "f1e": 280.0, "f2": 1520.0, "f2e": 1420.0, "p0": 0.98, "p1": 0.94},
				{"cons": "",   "dur": 0.05, "f1": 0.0,   "f2": 0.0},
				{"cons": "d",  "dur": 0.11, "f1": 720.0, "f1e": 740.0, "f2": 1150.0, "f2e": 1200.0, "p0": 1.08, "p1": 1.14},
				{"cons": "v",  "dur": 0.22, "f1": 730.0, "f1e": 340.0, "f2": 1180.0, "f2e": 2200.0, "p0": 1.22, "p1": 0.92},
			], 126.0, false, false, 705)

		# ---- Cop / Militsiya Shouts (Authoritative baritone + VHF radio chain) ----
		"cop_shout_0":
			# [Militsiya whistle] + "STOY! MI-LI-TSI-YA!"
			wav = _synth_voice_phrase([
				{"cons": "s",  "dur": 0.08, "f1": 0.0,   "f2": 0.0},
				{"cons": "t",  "dur": 0.20, "f1": 560.0, "f1e": 350.0, "f2": 900.0,  "f2e": 2050.0, "p0": 1.20, "p1": 0.96},
				{"cons": "",   "dur": 0.08, "f1": 0.0,   "f2": 0.0},
				{"cons": "m",  "dur": 0.10, "f1": 300.0, "f1e": 290.0, "f2": 2120.0, "f2e": 2200.0, "p0": 1.02, "p1": 1.06},
				{"cons": "l",  "dur": 0.13, "f1": 295.0, "f1e": 285.0, "f2": 2180.0, "f2e": 2260.0, "p0": 1.16, "p1": 1.10},
				{"cons": "s",  "dur": 0.11, "f1": 330.0, "f1e": 360.0, "f2": 1950.0, "f2e": 1820.0, "p0": 1.06, "p1": 0.98},
				{"cons": "",   "dur": 0.16, "f1": 520.0, "f1e": 740.0, "f2": 1750.0, "f2e": 1180.0, "p0": 0.98, "p1": 0.84},
			], 108.0, true, true, 801)
		"cop_shout_1":
			# "RU-KI VVERKH!"
			wav = _synth_voice_phrase([
				{"cons": "r",  "dur": 0.14, "f1": 325.0, "f1e": 310.0, "f2": 860.0,  "f2e": 820.0,  "p0": 1.12, "p1": 1.18, "trill": true},
				{"cons": "k",  "dur": 0.12, "f1": 295.0, "f1e": 305.0, "f2": 2180.0, "f2e": 2100.0, "p0": 1.06, "p1": 0.96},
				{"cons": "",   "dur": 0.05, "f1": 0.0,   "f2": 0.0},
				{"cons": "v",  "dur": 0.19, "f1": 520.0, "f1e": 490.0, "f2": 1760.0, "f2e": 1480.0, "p0": 1.22, "p1": 0.96, "trill": true},
				{"cons": "kh", "dur": 0.11, "f1": 0.0,   "f2": 0.0},
			], 106.0, true, false, 802)
		"cop_shout_2":
			# "BRO-SAY O-RU-ZHI-YE!"
			wav = _synth_voice_phrase([
				{"cons": "b",  "dur": 0.13, "f1": 550.0, "f1e": 520.0, "f2": 880.0,  "f2e": 860.0,  "p0": 1.08, "p1": 1.14, "trill": true},
				{"cons": "s",  "dur": 0.16, "f1": 730.0, "f1e": 350.0, "f2": 1180.0, "f2e": 2120.0, "p0": 1.18, "p1": 0.98},
				{"cons": "",   "dur": 0.05, "f1": 0.0,   "f2": 0.0},
				{"cons": "",   "dur": 0.09, "f1": 560.0, "f1e": 520.0, "f2": 920.0,  "f2e": 880.0,  "p0": 1.02, "p1": 1.06},
				{"cons": "r",  "dur": 0.14, "f1": 330.0, "f1e": 315.0, "f2": 870.0,  "f2e": 840.0,  "p0": 1.18, "p1": 1.10, "trill": true},
				{"cons": "sh", "dur": 0.10, "f1": 360.0, "f1e": 380.0, "f2": 1780.0, "f2e": 1840.0, "p0": 1.04, "p1": 0.98},
				{"cons": "",   "dur": 0.14, "f1": 460.0, "f1e": 520.0, "f2": 1950.0, "f2e": 1740.0, "p0": 0.96, "p1": 0.84},
			], 110.0, true, false, 803)
		"cop_shout_3":
			# "RA-BO-TA-YEM!"
			wav = _synth_voice_phrase([
				{"cons": "r",  "dur": 0.12, "f1": 710.0, "f1e": 720.0, "f2": 1160.0, "f2e": 1140.0, "p0": 1.04, "p1": 1.08, "trill": true},
				{"cons": "b",  "dur": 0.16, "f1": 550.0, "f1e": 510.0, "f2": 880.0,  "f2e": 840.0,  "p0": 1.20, "p1": 1.10},
				{"cons": "t",  "dur": 0.12, "f1": 720.0, "f1e": 640.0, "f2": 1160.0, "f2e": 1340.0, "p0": 1.08, "p1": 1.02},
				{"cons": "",   "dur": 0.15, "f1": 460.0, "f1e": 520.0, "f2": 1920.0, "f2e": 1680.0, "p0": 1.00, "p1": 0.86},
				{"cons": "m",  "dur": 0.08, "f1": 270.0, "f1e": 260.0, "f2": 1100.0, "f2e": 1000.0, "p0": 0.86, "p1": 0.80},
			], 112.0, true, false, 804)
		"cop_shout_4":
			# "NA ZEM-LYU!"
			wav = _synth_voice_phrase([
				{"cons": "n",  "dur": 0.11, "f1": 720.0, "f1e": 700.0, "f2": 1160.0, "f2e": 1180.0, "p0": 1.08, "p1": 1.14},
				{"cons": "",   "dur": 0.03, "f1": 0.0,   "f2": 0.0},
				{"cons": "s",  "dur": 0.16, "f1": 510.0, "f1e": 480.0, "f2": 1820.0, "f2e": 1760.0, "p0": 1.20, "p1": 1.08},
				{"cons": "m",  "dur": 0.07, "f1": 280.0, "f1e": 280.0, "f2": 1150.0, "f2e": 1120.0, "p0": 1.04, "p1": 1.00},
				{"cons": "l",  "dur": 0.19, "f1": 340.0, "f1e": 320.0, "f2": 1680.0, "f2e": 900.0,  "p0": 1.12, "p1": 0.85},
			], 108.0, true, false, 805)

	if wav != null:
		_streams[sound_key] = wav
	return wav


# ============================================================================
# REALISTIC FACTION FOLEY: MELEE, FOOTSTEPS & BODY COLLAPSE
# ============================================================================

func _synth_balisong_swing() -> AudioStreamWAV:
	## Butterfly knife: crisp metallic handle-latch flip clicks + razor blade air slice.
	var dur := 0.22
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2301

	# Fast metallic balisong tang/handle flick clicks before slash
	_stamp_clack(buf, 0.005, 0.035, 3650.0, 0.42, 0.25, rng)
	_stamp_clack(buf, 0.042, 0.040, 4850.0, 0.48, 0.22, rng)

	# High-velocity thin steel blade slice (bandpass-swept air turbulence)
	var lp := 0.0
	var hp_prev := 0.0
	var start_i := int(0.045 * MIX_RATE)
	var slash_len := count - start_i
	for j in range(slash_len):
		var p := float(j) / float(maxi(1, slash_len))
		var env := pow(sin(p * PI), 1.35)
		var f := lerpf(1800.0, 5200.0, p)
		var n := rng.randf_range(-1.0, 1.0)
		var hp := n - hp_prev * 0.88
		hp_prev = n
		lp += clampf(f / float(MIX_RATE) * 2.2, 0.05, 0.85) * (hp - lp)
		# Subtle cold steel shimmer harmonic
		var steel := sin(TAU * lerpf(2800.0, 3900.0, p) * (float(j) / float(MIX_RATE))) * 0.08
		buf[start_i + j] = clampf(buf[start_i + j] + (lp * 0.72 + steel) * env * 0.62, -1.0, 1.0)

	_normalize_buffer(buf, 0.72)
	return _create_wav(buf, MIX_RATE)


func _synth_baton_swing() -> AudioStreamWAV:
	## Russian PR-73 rubber police baton: heavy dense air-whip + subtle leather wrist-strap snap.
	var dur := 0.26
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2302

	var bp_a := 0.0
	var bp_b := 0.0
	for i in range(count):
		var p := float(i) / float(maxi(1, count))
		var env := pow(sin(p * PI), 1.25)
		var f := lerpf(210.0, 740.0, sin(p * PI * 0.85))
		var r := 0.86
		var c := 2.0 * r * cos(TAU * f / float(MIX_RATE))
		var n := rng.randf_range(-1.0, 1.0)
		var out := n * (1.0 - r) + c * bp_a - (r * r) * bp_b
		bp_b = bp_a
		bp_a = clampf(out, -2.5, 2.5)
		var sub := sin(TAU * lerpf(120.0, 210.0, p) * (float(i) / float(MIX_RATE))) * 0.16
		buf[i] = clampf((bp_a * 0.85 + sub) * env * 0.78, -1.0, 1.0)

	# Crisp wrist-strap tug at peak acceleration
	_stamp_clack(buf, 0.09, 0.04, 620.0, 0.26, 0.72, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_knife_hit() -> AudioStreamWAV:
	## Visceral sharp blade slash + damp flesh impact.
	var dur := 0.19
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2303

	var hp_prev := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		var hp := n - hp_prev * 0.82
		hp_prev = n
		lp += 0.34 * (hp - lp)
		var slice := lp * exp(-t * 24.0) * 0.85
		var impact := sin(TAU * (155.0 * exp(-t * 14.0)) * t) * exp(-t * 22.0) * 0.65
		var wet_snap := n * exp(-t * 58.0) * 0.55
		buf[i] = clampf(tanh((slice + impact + wet_snap) * 1.35) * 0.88, -1.0, 1.0)

	return _create_wav(buf, MIX_RATE)


func _synth_baton_hit() -> AudioStreamWAV:
	## Dense PR-73 rubber baton meaty thwack (heavy low punch + rubber slap transient).
	var dur := 0.21
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2304

	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		lp += 0.24 * (n - lp)
		var thump := sin(TAU * (135.0 * exp(-t * 11.0)) * t) * exp(-t * 16.0) * 0.95
		var rubber_mid := sin(TAU * (310.0 * exp(-t * 18.0)) * t) * exp(-t * 28.0) * 0.42
		var slap := lp * exp(-t * 36.0) * 0.72
		buf[i] = clampf(tanh((thump + rubber_mid + slap) * 1.45) * 0.92, -1.0, 1.0)

	return _create_wav(buf, MIX_RATE)


func _synth_footstep(is_cop: bool, seed_val: int) -> AudioStreamWAV:
	## Cops: heavy leather patrol boot heel-toe stomp + faint duty-belt gear rustle.
	## Gopniks: lighter rubber athletic sneaker tap + subtle nylon tracksuit swish.
	var dur := 0.16 if is_cop else 0.13
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var lp := 0.0
	var hp_prev := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		var hp := n - hp_prev * 0.85
		hp_prev = n

		if is_cop:
			# Firm leather heel strike (t=0) + heavy sole plant (t=0.032)
			lp += 0.18 * (n - lp)
			var heel := sin(TAU * (105.0 * exp(-t * 16.0)) * t) * exp(-t * 34.0) * 0.65
			var grit := lp * exp(-t * 40.0) * 0.55
			var toe := 0.0
			if t > 0.028:
				var tt := t - 0.028
				toe = (sin(TAU * 78.0 * tt) * 0.45 + lp * 0.40) * exp(-tt * 38.0)
			# Subtle leather belt / metal buckle micro-tick
			var gear := hp * exp(-absf(t - 0.045) * 85.0) * 0.14
			buf[i] = clampf((heel + grit + toe + gear) * 0.72, -1.0, 1.0)
		else:
			# Snappy rubber trainer tap + soft nylon tracksuit swish
			lp += 0.28 * (n - lp)
			var tap := sin(TAU * (145.0 * exp(-t * 24.0)) * t) * exp(-t * 48.0) * 0.44
			var scuff := lp * exp(-t * 44.0) * 0.46
			var swish := hp * sin(minf(1.0, t / dur) * PI) * 0.12
			buf[i] = clampf((tap + scuff + swish) * 0.68, -1.0, 1.0)

	return _create_wav(buf, MIX_RATE)


func _synth_body_collapse(is_cop: bool, seed_val: int) -> AudioStreamWAV:
	var dur := 0.36
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	_stamp_body_collapse(buf, 0.01, is_cop, rng)
	return _create_wav(buf, MIX_RATE)


func _stamp_body_collapse(buf: PackedFloat32Array, time_s: float, is_cop: bool, rng: RandomNumberGenerator) -> void:
	## Multi-stage realistic body fall: knee/hip drop -> heavy torso thud -> gear/cloth settle.
	var start_i := int(time_s * VOICE_RATE)
	var dur := 0.34
	var count := int(dur * VOICE_RATE)
	var lp := 0.0
	for j in range(count):
		var idx := start_i + j
		if idx < 0 or idx >= buf.size():
			continue
		var t := float(j) / float(VOICE_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		lp += 0.14 * (n - lp)

		# Primary heavy torso drop
		var thud1 := (sin(TAU * (64.0 * exp(-t * 10.0)) * t) * 0.75 + lp * 0.65) * exp(-t * 16.0)
		# Secondary limb/head settle thump ~110ms later
		var thud2 := 0.0
		if t > 0.105:
			var t2 := t - 0.105
			thud2 = (sin(TAU * (82.0 * exp(-t2 * 14.0)) * t2) * 0.42 + lp * 0.45) * exp(-t2 * 22.0)

		var gain := 0.68 if is_cop else 0.56
		buf[idx] = clampf(buf[idx] + (thud1 + thud2) * gain, -0.96, 0.96)

	# Cop tactical gear / holster / belt metallic rattle on ground impact
	if is_cop:
		_stamp_clack(buf, time_s + 0.02, 0.06, 1380.0, 0.24, 0.52, rng)
		_stamp_clack(buf, time_s + 0.11, 0.05, 1920.0, 0.18, 0.48, rng)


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
	var buf := PackedFloat32Array()
	buf.resize(int(0.74 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1891
	_stamp_clack(buf, 0.01, 0.06, 1480.0, 0.65, 0.38, rng)
	_stamp_slide_scrape(buf, 0.14, 0.14, 1800.0, 950.0, 0.55, rng)
	_stamp_clack(buf, 0.27, 0.07, 920.0, 0.72, 0.42, rng)
	_stamp_slide_scrape(buf, 0.36, 0.14, 1050.0, 1950.0, 0.58, rng)
	_stamp_clack(buf, 0.50, 0.08, 760.0, 0.82, 0.40, rng)
	_stamp_clack(buf, 0.60, 0.07, 1320.0, 0.70, 0.35, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_reload_pistol() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.28 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	_stamp_clack(buf, 0.08, 0.05, 1650.0, 0.55, 0.35, rng)
	_stamp_slide_scrape(buf, 0.16, 0.16, 1500.0, 750.0, 0.45, rng)
	_stamp_slide_scrape(buf, 0.58, 0.14, 900.0, 1600.0, 0.50, rng)
	_stamp_clack(buf, 0.72, 0.08, 620.0, 0.82, 0.42, rng)
	_stamp_slide_scrape(buf, 0.96, 0.10, 1400.0, 2200.0, 0.58, rng)
	_stamp_clack(buf, 1.08, 0.09, 1180.0, 0.85, 0.40, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_mp38_shot() -> AudioStreamWAV:
	## Iconic slow-cycling open-bolt 9mm MP-38 chug: damped tubular bolt thump + crisp 9mm snap.
	var dur := 0.21
	var count := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1938
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		lp += 0.36 * (n - lp)
		var env := exp(-t * 15.5)
		var punch := sin(TAU * (175.0 * exp(-t * 9.5)) * t) * 0.58
		var snap := (n * 0.45 + lp * 0.55) * 0.70
		# Subtle metallic open-bolt spring return thud ~45ms after ignition
		var bolt := 0.0
		if t > 0.038:
			var bt := t - 0.038
			bolt = sin(TAU * 420.0 * bt) * exp(-bt * 42.0) * 0.20
		buf[i] = clampf(((snap + punch) * env + bolt) * 0.84, -1.0, 1.0)
	return _create_wav(buf, MIX_RATE)


func _synth_reload_mp38() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.78 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1939
	# Mag catch button click + straight stick mag pull out
	_stamp_clack(buf, 0.10, 0.05, 1520.0, 0.62, 0.36, rng)
	_stamp_slide_scrape(buf, 0.20, 0.18, 1620.0, 820.0, 0.48, rng)
	# Insert fresh 32-round stick mag upward into vertical magwell + lock click
	_stamp_slide_scrape(buf, 0.86, 0.16, 860.0, 1680.0, 0.52, rng)
	_stamp_clack(buf, 1.04, 0.09, 680.0, 0.86, 0.40, rng)
	# Pull left-side bolt cocking handle back against telescoping recoil spring
	_stamp_slide_scrape(buf, 1.32, 0.16, 1180.0, 2050.0, 0.60, rng)
	_stamp_clack(buf, 1.50, 0.10, 920.0, 0.88, 0.38, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_reload_ak47() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.90 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	_stamp_clack(buf, 0.12, 0.07, 1120.0, 0.72, 0.40, rng)
	_stamp_slide_scrape(buf, 0.24, 0.18, 1200.0, 580.0, 0.50, rng)
	_stamp_clack(buf, 0.98, 0.09, 540.0, 0.78, 0.45, rng)
	_stamp_clack(buf, 1.14, 0.10, 820.0, 0.88, 0.38, rng)
	_stamp_slide_scrape(buf, 1.44, 0.14, 1100.0, 1850.0, 0.65, rng)
	_stamp_clack(buf, 1.62, 0.12, 740.0, 0.95, 0.44, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_reload_shotgun() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(1.68 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	_stamp_clack(buf, 0.10, 0.07, 1280.0, 0.72, 0.38, rng)
	_stamp_clack(buf, 0.22, 0.10, 480.0, 0.76, 0.48, rng)
	_stamp_slide_scrape(buf, 0.34, 0.12, 1600.0, 1100.0, 0.45, rng)
	_stamp_clack(buf, 0.72, 0.09, 390.0, 0.72, 0.35, rng)
	_stamp_clack(buf, 1.02, 0.09, 410.0, 0.72, 0.35, rng)
	_stamp_clack(buf, 1.38, 0.14, 520.0, 0.92, 0.46, rng)
	return _create_wav(buf, MIX_RATE)


func _synth_reload_mosin() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(2.10 * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1930
	_stamp_clack(buf, 0.08, 0.06, 1480.0, 0.68, 0.38, rng)
	_stamp_slide_scrape(buf, 0.18, 0.14, 1750.0, 920.0, 0.56, rng)
	_stamp_clack(buf, 0.62, 0.07, 1680.0, 0.58, 0.32, rng)
	_stamp_clack(buf, 0.92, 0.07, 1760.0, 0.62, 0.32, rng)
	_stamp_clack(buf, 1.22, 0.07, 1840.0, 0.64, 0.32, rng)
	_stamp_slide_scrape(buf, 1.56, 0.16, 1050.0, 1980.0, 0.62, rng)
	_stamp_clack(buf, 1.76, 0.10, 740.0, 0.88, 0.42, rng)
	_stamp_clack(buf, 1.88, 0.08, 1340.0, 0.74, 0.36, rng)
	return _create_wav(buf, MIX_RATE)


# ============================================================================
# REALISTIC ROSENBERG-GLOTTAL 4-FORMANT VOCAL SYNTHESIS (COPS & GOPNIKS)
# ============================================================================

func _rosenberg_pulse(phase: float, open_q: float = 0.58) -> float:
	## Smooth natural glottal flow waveform (steep closing slope -> rich chest harmonics).
	var open_peak := open_q * 0.72
	if phase < open_peak:
		return 0.5 * (1.0 - cos(PI * phase / open_peak))
	elif phase < open_q:
		return cos(PI * 0.5 * (phase - open_peak) / maxf(0.01, open_q - open_peak))
	return 0.0


func _synth_hurt_grunt(is_cop: bool, f0_base: float, f1: float, f2: float, seed_val: int) -> AudioStreamWAV:
	## Layered realistic hit impact (ballistic vest vs. fabric/flesh) + short human pain grunt.
	var dur := 0.28
	var count := int(dur * VOICE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var f3 := 2480.0 if is_cop else 2680.0
	var r1 := exp(-PI * 95.0 / float(VOICE_RATE))
	var r2 := exp(-PI * 135.0 / float(VOICE_RATE))
	var r3 := exp(-PI * 190.0 / float(VOICE_RATE))
	var c1 := 2.0 * r1 * cos(TAU * f1 / float(VOICE_RATE))
	var c2 := 2.0 * r2 * cos(TAU * f2 / float(VOICE_RATE))
	var c3 := 2.0 * r3 * cos(TAU * f3 / float(VOICE_RATE))

	var y1a := 0.0; var y1b := 0.0
	var y2a := 0.0; var y2b := 0.0
	var y3a := 0.0; var y3b := 0.0
	var phase := 0.0
	var prev_g := 0.0
	var cycle_jitter := 1.0
	var lp_n := 0.0

	for i in range(count):
		var t := float(i) / float(VOICE_RATE)
		var p := float(i) / float(maxi(1, count))
		var n := rng.randf_range(-1.0, 1.0)
		lp_n += (0.16 if is_cop else 0.30) * (n - lp_n)

		# 1. Immediate physical bullet/hit impact
		var impact := 0.0
		if is_cop:
			# Dull kevlar vest punch + fabric/gear snap
			impact = (sin(TAU * (92.0 * exp(-t * 14.0)) * t) * 0.70 + lp_n * 0.55) * exp(-t * 28.0)
		else:
			# Sharper flesh/tracksuit impact thump
			impact = (sin(TAU * (128.0 * exp(-t * 16.0)) * t) * 0.62 + lp_n * 0.65) * exp(-t * 32.0)

		# 2. Short involuntary vocal pain grunt starting ~18ms after hit
		var vocal := 0.0
		if t >= 0.018:
			var vt := (t - 0.018) / (dur - 0.018)
			var f0 := f0_base * lerpf(1.12, 0.72, pow(vt, 0.65)) * cycle_jitter
			var next_phase := phase + f0 / float(VOICE_RATE)
			if next_phase >= 1.0:
				next_phase -= 1.0
				cycle_jitter = 1.0 + rng.randf_range(-0.018, 0.018)
			phase = next_phase

			var g := _rosenberg_pulse(phase, 0.62)
			var dg := (g - prev_g) * 6.5
			prev_g = g
			# Strained breath aspiration during grunt
			var src := dg * 0.85 + n * (0.28 + 0.32 * vt)
			var v_env := minf(1.0, vt * 14.0) * exp(-vt * 4.4)

			var o1 := src * (1.0 - r1) + c1 * y1a - (r1 * r1) * y1b
			y1b = y1a; y1a = clampf(o1, -3.0, 3.0)
			var o2 := src * (1.0 - r2) + c2 * y2a - (r2 * r2) * y2b
			y2b = y2a; y2a = clampf(o2, -3.0, 3.0)
			var o3 := src * (1.0 - r3) + c3 * y3a - (r3 * r3) * y3b
			y3b = y3a; y3a = clampf(o3, -3.0, 3.0)

			vocal = (y1a * 0.68 + y2a * 0.42 + y3a * 0.22) * v_env * 1.45

		buf[i] = clampf(tanh((impact * 0.62 + vocal * 0.82) * 1.25) * 0.86, -0.96, 0.96)

	_normalize_buffer(buf, 0.76)
	return _create_wav(buf, VOICE_RATE)


func _synth_death_groan(is_cop: bool, f0_start: float, f0_end: float, dur: float, f1_start: float, f2_start: float, seed_val: int) -> AudioStreamWAV:
	## Realistic ragged dying groan/exhale + heavy body collapse (+ Cop radio static cut-out).
	var count := int(dur * VOICE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var f3 := 2420.0 if is_cop else 2640.0
	var f4 := 3380.0 if is_cop else 3560.0
	var r1 := exp(-PI * 88.0 / float(VOICE_RATE))
	var r2 := exp(-PI * 130.0 / float(VOICE_RATE))
	var r3 := exp(-PI * 180.0 / float(VOICE_RATE))
	var r4 := exp(-PI * 240.0 / float(VOICE_RATE))
	var c3 := 2.0 * r3 * cos(TAU * f3 / float(VOICE_RATE))
	var c4 := 2.0 * r4 * cos(TAU * f4 / float(VOICE_RATE))

	var y1a := 0.0; var y1b := 0.0
	var y2a := 0.0; var y2b := 0.0
	var y3a := 0.0; var y3b := 0.0
	var y4a := 0.0; var y4b := 0.0

	var phase := 0.0
	var prev_g := 0.0
	var cycle_jitter := 1.0
	var cycle_shimmer := 1.0
	var cycle_idx := 0

	for i in range(count):
		var p := float(i) / float(maxi(1, count))
		# Natural falling dying pitch with subtle trembling vibrato
		var f0 := lerpf(f0_start, f0_end, pow(p, 0.68)) * cycle_jitter + sin(p * 26.0) * 2.2
		var next_phase := phase + maxf(35.0, f0) / float(VOICE_RATE)
		if next_phase >= 1.0:
			next_phase -= 1.0
			cycle_idx += 1
			# Increasing vocal-cord irregularity as breath fades
			cycle_jitter = 1.0 + rng.randf_range(-0.022, 0.022) * (1.0 + p * 1.4)
			cycle_shimmer = (0.86 if cycle_idx % 2 == 0 else 1.08) + rng.randf_range(-0.06, 0.06)
		phase = next_phase

		# Formants relax downward toward neutral schwa as jaw slackens
		var f1 := lerpf(f1_start, 460.0, p)
		var f2 := lerpf(f2_start, 1020.0, p)
		var c1 := 2.0 * r1 * cos(TAU * f1 / float(VOICE_RATE))
		var c2 := 2.0 * r2 * cos(TAU * f2 / float(VOICE_RATE))

		var g := _rosenberg_pulse(phase, lerpf(0.58, 0.74, p))
		var dg := (g - prev_g) * 6.0 * cycle_shimmer
		prev_g = g

		# Breathy exhale grows louder relative to voicing near the end
		var breath := rng.randf_range(-1.0, 1.0) * (0.24 + 0.55 * p)
		var src := dg * (1.0 - 0.55 * p) + breath
		var env := minf(1.0, p * 18.0) * exp(-p * 2.8)

		var o1 := src * (1.0 - r1) + c1 * y1a - (r1 * r1) * y1b
		y1b = y1a; y1a = clampf(o1, -3.0, 3.0)
		var o2 := src * (1.0 - r2) + c2 * y2a - (r2 * r2) * y2b
		y2b = y2a; y2a = clampf(o2, -3.0, 3.0)
		var o3 := src * (1.0 - r3) + c3 * y3a - (r3 * r3) * y3b
		y3b = y3a; y3a = clampf(o3, -3.0, 3.0)
		var o4 := src * (1.0 - r4) + c4 * y4a - (r4 * r4) * y4b
		y4b = y4a; y4a = clampf(o4, -3.0, 3.0)

		var v := (y1a * 0.65 + y2a * 0.44 + y3a * 0.22 + y4a * 0.10) * env * 1.35
		buf[i] = clampf(tanh(v * 1.25) * 0.80, -0.95, 0.95)

	# Heavy realistic body collapse layered around ~45% into the death sound
	_stamp_body_collapse(buf, dur * 0.44, is_cop, rng)

	# Iconic tactical Militsiya radio squelch drop / static hiss on officer down!
	if is_cop:
		_stamp_radio_squelch(buf, dur * 0.56, 0.24, 0.24, true, rng)

	_normalize_buffer(buf, 0.82)
	return _create_wav(buf, VOICE_RATE)


func _synth_voice_phrase(
	syllables: Array[Dictionary],
	base_pitch: float,
	radio_fx: bool,
	with_whistle: bool,
	seed_val: int
) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var lead_in := 0.02
	if radio_fx:
		lead_in = 0.085
	if with_whistle:
		lead_in += 0.22

	var total_dur := lead_in
	for syl: Dictionary in syllables:
		total_dur += float(syl["dur"])
	total_dur += (0.14 if radio_fx else 0.11)

	var count := int(total_dur * VOICE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	var voice_buf := PackedFloat32Array()
	voice_buf.resize(count)

	var cursor := int(lead_in * VOICE_RATE)

	# Formant 3 & 4 tuned by faction vocal tract length (Cops slightly deeper chest)
	var f3_base := 2460.0 if radio_fx else 2680.0
	var f4_base := 3380.0 if radio_fx else 3620.0
	var r1 := exp(-PI * 82.0 / float(VOICE_RATE))
	var r2 := exp(-PI * 118.0 / float(VOICE_RATE))
	var r3 := exp(-PI * 165.0 / float(VOICE_RATE))
	var r4 := exp(-PI * 230.0 / float(VOICE_RATE))
	var c3 := 2.0 * r3 * cos(TAU * f3_base / float(VOICE_RATE))
	var c4 := 2.0 * r4 * cos(TAU * f4_base / float(VOICE_RATE))

	# Persistent resonator states across syllables for natural acoustic continuity
	var y1a := 0.0; var y1b := 0.0
	var y2a := 0.0; var y2b := 0.0
	var y3a := 0.0; var y3b := 0.0
	var y4a := 0.0; var y4b := 0.0

	var glottal_phase := 0.0
	var prev_g := 0.0
	var cycle_jitter := 1.0
	var cycle_shimmer := 1.0
	var cycle_idx := 0

	# Dedicated consonant bandpass filter state
	var cb_a := 0.0; var cb_b := 0.0

	for syl: Dictionary in syllables:
		var dur := float(syl["dur"])
		var f1_s := float(syl["f1"])
		var f2_s := float(syl["f2"])
		var f1_e := float(syl.get("f1e", f1_s))
		var f2_e := float(syl.get("f2e", f2_s))
		var p0 := float(syl.get("p0", syl.get("pitch", 1.06)))
		var p1 := float(syl.get("p1", p0 * 0.90))
		var cons: String = str(syl.get("cons", ""))
		var has_trill := bool(syl.get("trill", false))
		var n_samp := int(dur * VOICE_RATE)

		if f1_s <= 1.0 and cons.is_empty():
			# Natural pause: let resonators decay smoothly
			for j in range(n_samp):
				var idx := cursor + j
				if idx >= count:
					break
				y1a *= 0.94; y1b *= 0.94
				y2a *= 0.94; y2b *= 0.94
				y3a *= 0.92; y3b *= 0.92
				y4a *= 0.92; y4b *= 0.92
			cursor += n_samp
			continue

		# Determine consonant duration & spectral center
		var cons_dur := 0.0
		var cons_freq := 2600.0
		var cons_bw := 900.0
		var is_plosive := false
		var is_voiced_cons := false
		match cons:
			"s":
				cons_dur = 0.068; cons_freq = 5400.0; cons_bw = 1800.0
			"sh":
				cons_dur = 0.068; cons_freq = 2750.0; cons_bw = 1100.0
			"ch":
				cons_dur = 0.058; cons_freq = 3350.0; cons_bw = 1200.0; is_plosive = true
			"kh":
				cons_dur = 0.085; cons_freq = 1850.0; cons_bw = 850.0
			"v":
				cons_dur = 0.045; cons_freq = 2100.0; cons_bw = 1200.0; is_voiced_cons = true
			"p":
				cons_dur = 0.036; cons_freq = 950.0; cons_bw = 650.0; is_plosive = true
			"t":
				cons_dur = 0.036; cons_freq = 3400.0; cons_bw = 1200.0; is_plosive = true
			"k":
				cons_dur = 0.040; cons_freq = 1850.0; cons_bw = 900.0; is_plosive = true
			"b":
				cons_dur = 0.032; cons_freq = 750.0; cons_bw = 520.0; is_plosive = true; is_voiced_cons = true
			"d":
				cons_dur = 0.032; cons_freq = 2400.0; cons_bw = 900.0; is_plosive = true; is_voiced_cons = true
			"r":
				cons_dur = 0.048; cons_freq = 1500.0; cons_bw = 700.0; is_voiced_cons = true; has_trill = true
			"m", "n", "l":
				cons_dur = 0.040; cons_freq = 950.0; cons_bw = 480.0; is_voiced_cons = true

		var cons_len := mini(n_samp, int(cons_dur * VOICE_RATE)) if not cons.is_empty() else 0
		if f1_s <= 1.0:
			cons_len = n_samp

		var rc := exp(-PI * cons_bw / float(VOICE_RATE))
		var cc := 2.0 * rc * cos(TAU * cons_freq / float(VOICE_RATE))
		var vowel_start := int(float(cons_len) * (0.45 if is_voiced_cons else 0.78))

		for j in range(n_samp):
			var idx := cursor + j
			if idx >= count:
				break
			var sample := 0.0
			var n := rng.randf_range(-1.0, 1.0)

			# --- Consonant Synthesis ---
			if j < cons_len:
				var cp := float(j) / float(maxi(1, cons_len))
				var co := n * (1.0 - rc) + cc * cb_a - (rc * rc) * cb_b
				cb_b = cb_a; cb_a = clampf(co, -3.0, 3.0)

				if is_plosive:
					# Brief oral closure silence -> sharp burst transient -> VOT aspiration
					if cp < 0.28:
						if is_voiced_cons:
							sample += sin(TAU * base_pitch * (float(j) / float(VOICE_RATE))) * 0.14
					else:
						var bp := (cp - 0.28) / 0.72
						var burst := exp(-bp * 6.5) * 1.15
						sample += cb_a * burst * 0.72
				elif cons == "m" or cons == "n" or cons == "l":
					sample += cb_a * sin(cp * PI) * 0.18
				else:
					# Fricatives (s, sh, kh, v)
					var f_env := sin(cp * PI)
					sample += cb_a * f_env * (0.58 if not is_voiced_cons else 0.34)

			# --- Voiced Vowel Synthesis (Rosenberg Pulse + 4 Formants + Coarticulation) ---
			if f1_s > 1.0 and j >= vowel_start:
				var vj := j - vowel_start
				var vlen := maxi(1, n_samp - vowel_start)
				var vp := float(vj) / float(vlen)

				# Expressive prosodic pitch curve (subtle rise on attack, natural inflection)
				var f0 := base_pitch * lerpf(p0, p1, vp) * cycle_jitter
				var next_ph := glottal_phase + f0 / float(VOICE_RATE)
				if next_ph >= 1.0:
					next_ph -= 1.0
					cycle_idx += 1
					cycle_jitter = 1.0 + rng.randf_range(-0.011, 0.011)
					# Grit/rasp shimmer stronger for Gopnik street shouts
					var rasp := 0.11 if not radio_fx else 0.06
					cycle_shimmer = (1.0 - rasp if cycle_idx % 2 == 0 else 1.0 + rasp) + rng.randf_range(-0.03, 0.03)
				glottal_phase = next_ph

				var g := _rosenberg_pulse(glottal_phase, 0.56)
				var dg := (g - prev_g) * 6.2 * cycle_shimmer
				prev_g = g

				# Glottal-modulated breath noise (sounds much more human than constant noise!)
				var breath := n * (0.14 + 0.16 * g)
				var src := dg * 0.92 + breath

				# Authentic rolled Russian alveolar 'R' tongue-tip modulation at syllable onset
				if has_trill and vp < 0.42:
					var trill_mod := 0.55 + 0.45 * cos(TAU * 28.0 * (float(vj) / float(VOICE_RATE)))
					src *= trill_mod

				var f1 := lerpf(f1_s, f1_e, vp)
				var f2 := lerpf(f2_s, f2_e, vp)
				var c1 := 2.0 * r1 * cos(TAU * f1 / float(VOICE_RATE))
				var c2 := 2.0 * r2 * cos(TAU * f2 / float(VOICE_RATE))

				var o1 := src * (1.0 - r1) + c1 * y1a - (r1 * r1) * y1b
				y1b = y1a; y1a = clampf(o1, -3.0, 3.0)
				var o2 := src * (1.0 - r2) + c2 * y2a - (r2 * r2) * y2b
				y2b = y2a; y2a = clampf(o2, -3.0, 3.0)
				var o3 := src * (1.0 - r3) + c3 * y3a - (r3 * r3) * y3b
				y3b = y3a; y3a = clampf(o3, -3.0, 3.0)
				var o4 := src * (1.0 - r4) + c4 * y4a - (r4 * r4) * y4b
				y4b = y4a; y4a = clampf(o4, -3.0, 3.0)

				var v_env := minf(1.0, vp * 10.0) * minf(1.0, (1.0 - vp) * 6.5)
				var voiced := (y1a * 0.66 + y2a * 0.46 + y3a * 0.25 + y4a * 0.11) * v_env * 1.48
				sample += voiced

			voice_buf[idx] = clampf(voice_buf[idx] + sample, -1.5, 1.5)

		cursor += n_samp

	# Apply faction-specific acoustic post-processing!
	if radio_fx:
		_apply_cop_radio_chain(voice_buf, buf, rng)
		# Crisp mechanical PTT click + VHF squelch burst at start & end
		_stamp_radio_squelch(buf, 0.004, 0.068, 0.28, false, rng)
		_stamp_radio_squelch(buf, total_dur - 0.115, 0.095, 0.24, true, rng)
		# Iconic Russian Militsiya officer trilled pea-whistle before "STOY! MILITSIYA!"
		if with_whistle:
			_stamp_militsiya_whistle(buf, 0.065, 0.19, 0.34, rng)
	else:
		_apply_outdoor_slapback(voice_buf, buf)

	_normalize_buffer(buf, 0.86)
	return _create_wav(buf, VOICE_RATE)


func _normalize_buffer(buf: PackedFloat32Array, target_peak: float) -> void:
	var peak := 0.0
	for i in range(buf.size()):
		var a := absf(buf[i])
		if a > peak:
			peak = a
	if peak < 0.0001:
		return
	var gain := minf(target_peak / peak, 3.2)
	for i in range(buf.size()):
		buf[i] = clampf(buf[i] * gain, -0.98, 0.98)


func _apply_cop_radio_chain(src: PackedFloat32Array, dst: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	## Authentic Soviet VHF walkie-talkie processing:
	##   340 Hz HPF -> 2850 Hz LPF -> 1450 Hz speaker presence peak -> AGC saturation + carrier hiss.
	var hp_y := 0.0
	var hp_x := 0.0
	var lp_y := 0.0
	var pk_a := 0.0
	var pk_b := 0.0
	var r_pk := exp(-PI * 520.0 / float(VOICE_RATE))
	var c_pk := 2.0 * r_pk * cos(TAU * 1450.0 / float(VOICE_RATE))

	var hp_a := 0.905 # ~340 Hz 1st-order high-pass at 22050 Hz
	var lp_a := 0.56  # ~2850 Hz 1st-order low-pass at 22050 Hz
	var hiss_lp := 0.0

	for i in range(src.size()):
		var x := src[i]
		hp_y = hp_a * (hp_y + x - hp_x)
		hp_x = x
		lp_y += lp_a * (hp_y - lp_y)

		# Small horn/handset speaker resonance around 1.45 kHz
		var pk := lp_y * (1.0 - r_pk) + c_pk * pk_a - (r_pk * r_pk) * pk_b
		pk_b = pk_a; pk_a = clampf(pk, -2.5, 2.5)

		var radio_sig := lp_y * 0.72 + pk_a * 0.55
		# Radio compander / soft clipping + subtle band-limited VHF static bed
		var comp := tanh(radio_sig * 2.15) * 0.78
		hiss_lp += 0.35 * (rng.randf_range(-1.0, 1.0) - hiss_lp)
		dst[i] = clampf(comp + hiss_lp * 0.022, -0.95, 0.95)


func _apply_outdoor_slapback(src: PackedFloat32Array, dst: PackedFloat32Array) -> void:
	## Raw outdoor Gopnik voice with subtle concrete-courtyard early reflections (26ms & 58ms).
	var d1 := int(0.026 * VOICE_RATE)
	var d2 := int(0.058 * VOICE_RATE)
	var refl_lp := 0.0
	for i in range(src.size()):
		var dry := tanh(src[i] * 1.42) * 0.84
		var tap := 0.0
		if i >= d1:
			tap += src[i - d1] * 0.16
		if i >= d2:
			tap += src[i - d2] * 0.09
		refl_lp += 0.28 * (tap - refl_lp)
		dst[i] = clampf(dry + refl_lp, -0.95, 0.95)


func _stamp_radio_squelch(buf: PackedFloat32Array, time_s: float, dur: float, gain: float, is_tail: bool, rng: RandomNumberGenerator) -> void:
	## Realistic VHF walkie-talkie PTT mechanical switch click + band-limited static squelch burst.
	var start_i := int(time_s * VOICE_RATE)
	var count := int(dur * VOICE_RATE)
	var bp_a := 0.0
	var bp_b := 0.0
	var r := exp(-PI * 1200.0 / float(VOICE_RATE))
	var c := 2.0 * r * cos(TAU * 1850.0 / float(VOICE_RATE))

	for j in range(count):
		var idx := start_i + j
		if idx < 0 or idx >= buf.size():
			continue
		var p := float(j) / float(maxi(1, count))
		var t := float(j) / float(VOICE_RATE)
		var n := rng.randf_range(-1.0, 1.0)
		var o := n * (1.0 - r) + c * bp_a - (r * r) * bp_b
		bp_b = bp_a; bp_a = clampf(o, -2.5, 2.5)

		var env := exp(-p * 3.8) if is_tail else sin(p * PI)
		var click := 0.0
		if (not is_tail and t < 0.004) or (is_tail and p > 0.82):
			click = sin(TAU * 2400.0 * t) * 0.55 * (1.0 if not is_tail else exp(-(p - 0.82) * 35.0))
		buf[idx] = clampf(buf[idx] + (bp_a * 0.85 * env + click * 0.45) * gain, -0.95, 0.95)


func _stamp_militsiya_whistle(buf: PackedFloat32Array, time_s: float, dur: float, gain: float, rng: RandomNumberGenerator) -> void:
	## Iconic Russian Militsiya metal pea-whistle (2900 Hz carrier + 34 Hz pea trill + breath hiss).
	var start_i := int(time_s * VOICE_RATE)
	var count := int(dur * VOICE_RATE)
	var phase := 0.0
	var hp_prev := 0.0
	for j in range(count):
		var idx := start_i + j
		if idx < 0 or idx >= buf.size():
			continue
		var p := float(j) / float(maxi(1, count))
		var t := float(j) / float(VOICE_RATE)
		var env := minf(1.0, p * 12.0) * minf(1.0, (1.0 - p) * 10.0)
		var pea := sin(TAU * 34.0 * t)
		var freq := 2880.0 + pea * 145.0
		phase += TAU * freq / float(VOICE_RATE)
		var tone := sin(phase) * (0.78 + 0.22 * pea) + sin(phase * 2.0) * 0.14
		var n := rng.randf_range(-1.0, 1.0)
		var air := (n - hp_prev * 0.88) * 0.16
		hp_prev = n
		buf[idx] = clampf(buf[idx] + (tone + air) * env * gain, -0.95, 0.95)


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
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq)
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
