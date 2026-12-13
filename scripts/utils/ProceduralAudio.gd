class_name ProceduralAudio
extends RefCounted

## Generator AudioStreamWAV prosedural ringan untuk mesin, angin, UI, dan SFX di Android.

const SAMPLE_RATE := 22050


static func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


static func create_propeller_loop() -> AudioStreamWAV:
	var duration := 1.0
	var count := int(SAMPLE_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		# Fundamental 56 Hz + harmonik baling-baling + noise ringan
		var blade := sin(TAU * 56.0 * t) * 0.45 + sin(TAU * 112.0 * t) * 0.25 + sin(TAU * 168.0 * t) * 0.12
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.15)
		samples[i] = clampf((blade + lp * 0.18) * 0.55, -0.95, 0.95)
	return _make_wav(samples, true)


static func create_jet_loop() -> AudioStreamWAV:
	var duration := 1.0
	var count := int(SAMPLE_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var turbine := sin(TAU * 180.0 * t) * 0.12 + sin(TAU * 360.0 * t) * 0.06
		var n := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, n, 0.22)
		lp2 = lerpf(lp2, lp1, 0.22)
		samples[i] = clampf((lp2 * 0.72 + turbine) * 0.65, -0.95, 0.95)
	return _make_wav(samples, true)


static func create_wind_loop() -> AudioStreamWAV:
	var duration := 1.5
	var count := int(SAMPLE_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9182
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var mod := 0.75 + 0.25 * sin(TAU * (2.0 / duration) * t)
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.08)
		samples[i] = clampf(lp * mod * 0.55, -0.95, 0.95)
	return _make_wav(samples, true)


static func create_ui_click() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.06)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 65.0)
		samples[i] = sin(TAU * 880.0 * t) * env * 0.45
	return _make_wav(samples, false)


static func create_warning_beep() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.22)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := 1.0 if t < 0.16 else maxf(0.0, 1.0 - (t - 0.16) / 0.06)
		samples[i] = (sin(TAU * 980.0 * t) * 0.6 + sin(TAU * 1470.0 * t) * 0.2) * env * 0.45
	return _make_wav(samples, false)


static func create_touchdown_sfx() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5511
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 16.0)
		var thud := sin(TAU * (95.0 - 45.0 * minf(t * 4.0, 1.0)) * t) * 0.6
		var chirp := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, chirp, 0.35)
		samples[i] = clampf((thud + lp * 0.45) * env * 0.75, -0.95, 0.95)
	return _make_wav(samples, false)


static func create_crash_sfx() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.75)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 4.8)
		var rumble := sin(TAU * 55.0 * t) * 0.5
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.18)
		samples[i] = clampf((lp * 0.8 + rumble) * env * 0.85, -0.95, 0.95)
	return _make_wav(samples, false)


static func create_mission_complete_sfx() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.65)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var notes := [523.25, 659.25, 783.99, 1046.50]
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var note_idx := mini(int(t / 0.14), notes.size() - 1)
		var local_t := t - float(note_idx) * 0.14
		var env := exp(-local_t * 7.5)
		var freq: float = notes[note_idx]
		samples[i] = (sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.0 * t) * 0.15) * env * 0.55
	return _make_wav(samples, false)


static func create_menu_music_loop() -> AudioStreamWAV:
	var duration := 8.0
	var count := int(SAMPLE_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	# Akor pad hangat Cmaj7 - Am7 - Fmaj7 - G6 (tiap 2 detik)
	var chords := [
		[261.63, 329.63, 392.00, 493.88],
		[220.00, 261.63, 329.63, 392.00],
		[174.61, 220.00, 261.63, 329.63],
		[196.00, 246.94, 293.66, 329.63]
	]
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var c_idx := mini(int(t / 2.0), 3)
		var local_t := fposmod(t, 2.0)
		var env := sin(PI * clampf(local_t / 2.0, 0.0, 1.0))
		var chord: Array = chords[c_idx]
		var s := 0.0
		for f in chord:
			s += sin(TAU * float(f) * t) * 0.18
		samples[i] = clampf(s * (0.35 + 0.65 * env) * 0.45, -0.9, 0.9)
	return _make_wav(samples, true)
