extends Node
## Autoload singleton ("AudioSynth").
## Procedurally synthesizes crisp PS2-era 22kHz 16-bit WAV sound effects at startup
## so every firearm, melee swing, pickup, cigarette puff, and vodka gulp has punchy audio.

const MIX_RATE: int = 22050
var _streams: Dictionary = {} # String -> AudioStreamWAV


func _ready() -> void:
	_build_all_sounds()


func play_2d(sound_key: String, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStreamWAV = _streams.get(sound_key, null)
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


func play_3d(sound_key: String, world_pos: Vector3, volume_db: float = 0.0, max_distance: float = 42.0) -> void:
	var stream: AudioStreamWAV = _streams.get(sound_key, null)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.max_distance = max_distance
	player.pitch_scale = randf_range(0.94, 1.06)
	if AudioServer.get_bus_index("FX") != -1:
		player.bus = &"FX"
	get_tree().current_scene.add_child(player)
	player.global_position = world_pos
	player.finished.connect(player.queue_free)
	player.play()


func _build_all_sounds() -> void:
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
	_streams["reload"] = _synth_beep(0.11, 340.0, 0.35)
	_streams["empty_click"] = _synth_beep(0.04, 820.0, 0.25)
	_streams["hurt"] = _synth_thud(0.16, 105.0, 0.65)
	_streams["cigarette"] = _synth_whoosh(0.45, 1600.0, 3200.0, 0.35)
	_streams["vodka"] = _synth_glug(0.70, 0.50)
	_streams["round_horn"] = _synth_chime(0.45, 220.0, 330.0, 0.55)


func _create_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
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
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 22.0)
		samples[i] = sin(TAU * (freq * exp(-t * 9.0)) * t) * env * gain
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
