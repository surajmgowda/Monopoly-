extends Node

var sfx_players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var sounds: Dictionary = {}
var sfx_volume: float = 0.85
var music_volume: float = 0.65
var vibration_enabled: bool = true

func _ready() -> void:
	for i in range(6):
		var p = AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	sounds["click"] = _make_tone(640.0, 0.055, 0.25, "sine")
	sounds["dice"] = _make_dice_rattle()
	sounds["hop"] = _make_tone(420.0, 0.065, 0.28, "triangle")
	sounds["buy"] = _make_chord([523.25, 659.25, 783.99], 0.26, 0.32)
	sounds["cash"] = _make_chord([880.0, 1174.66], 0.18, 0.28)
	sounds["rent"] = _make_chord([330.0, 261.63], 0.28, 0.3)
	sounds["card"] = _make_tone(540.0, 0.12, 0.22, "triangle")
	sounds["jail"] = _make_chord([196.0, 185.0, 146.83], 0.42, 0.36)
	sounds["gavel"] = _make_gavel()
	sounds["build"] = _make_chord([440.0, 554.37, 659.25], 0.20, 0.30)
	sounds["fanfare"] = _make_fanfare()
	music_player.stream = _make_jazz_loop()
	apply_settings()
	music_player.play()

func apply_settings() -> void:
	vibration_enabled = bool(ProfileStore.data.get("vibration", true))
	music_volume = float(ProfileStore.data.get("music_vol", 0.65))
	sfx_volume = float(ProfileStore.data.get("sfx_vol", 0.85))
	if music_player != null:
		music_player.volume_db = linear_to_db(maxf(0.001, music_volume * 0.35))
		music_player.stream_paused = (music_volume <= 0.01)

func play_sfx(name: String, vibrate_ms: int = 0) -> void:
	if sfx_volume > 0.01 and sounds.has(name):
		for p in sfx_players:
			if not p.playing:
				p.stream = sounds[name]
				p.volume_db = linear_to_db(maxf(0.001, sfx_volume))
				p.play()
				break
	if vibrate_ms > 0 and vibration_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(vibrate_ms)

func _pack_wav(samples: PackedFloat32Array, rate: int = 22050, looping: bool = false) -> AudioStreamWAV:
	var bytes = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

func _make_tone(freq: float, dur: float, amp: float, wave: String) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * dur)
	var arr = PackedFloat32Array()
	arr.resize(n)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var env: float = exp(-t * 14.0) * minf(1.0, t * 180.0)
		var ph: float = TAU * freq * t
		var s: float = sin(ph) if wave == "sine" else (2.0 / PI) * asin(sin(ph))
		arr[i] = s * env * amp
	return _pack_wav(arr, rate, false)

func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * dur)
	var arr = PackedFloat32Array()
	arr.resize(n)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var env: float = exp(-t * 6.5) * minf(1.0, t * 120.0)
		var s: float = 0.0
		for idx in range(freqs.size()):
			var f: float = float(freqs[idx])
			var delay: float = float(idx) * 0.035
			if t >= delay:
				s += sin(TAU * f * (t - delay))
		arr[i] = (s / maxf(1.0, float(freqs.size()))) * env * amp
	return _pack_wav(arr, rate, false)

func _make_dice_rattle() -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * 0.42)
	var arr = PackedFloat32Array()
	arr.resize(n)
	var hits: Array[float] = [0.02, 0.09, 0.16, 0.24, 0.31, 0.37]
	for i in range(n):
		var t: float = float(i) / float(rate)
		var s: float = 0.0
		for h in hits:
			var dt: float = t - float(h)
			if dt >= 0.0 and dt < 0.035:
				var e: float = exp(-dt * 120.0)
				s += (sin(TAU * 920.0 * dt) + 0.5 * sin(TAU * 1580.0 * dt)) * e
		arr[i] = clampf(s * 0.26, -0.9, 0.9)
	return _pack_wav(arr, rate, false)

func _make_gavel() -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * 0.24)
	var arr = PackedFloat32Array()
	arr.resize(n)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var e: float = exp(-t * 28.0)
		arr[i] = (sin(TAU * 185.0 * t) * 0.7 + sin(TAU * 420.0 * t) * 0.3) * e * 0.65
	return _pack_wav(arr, rate, false)

func _make_fanfare() -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * 0.9)
	var arr = PackedFloat32Array()
	arr.resize(n)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i in range(n):
		var t: float = float(i) / float(rate)
		var s: float = 0.0
		for idx in range(notes.size()):
			var dt: float = t - float(idx) * 0.14
			if dt >= 0.0:
				var e: float = exp(-dt * 4.0) * minf(1.0, dt * 80.0)
				s += (sin(TAU * notes[idx] * dt) + 0.35 * sin(TAU * notes[idx] * 2.0 * dt)) * e
		arr[i] = clampf(s * 0.22, -0.9, 0.9)
	return _pack_wav(arr, rate, false)

func _make_jazz_loop() -> AudioStreamWAV:
	# Upbeat playful Monopoly-style Rhodes + walking bass loop (4 bars @ 112 BPM = 8.57s)
	var rate: int = 22050
	var beat: float = 60.0 / 112.0
	var total_beats: int = 16
	var dur: float = beat * float(total_beats)
	var n: int = int(rate * dur)
	var arr = PackedFloat32Array()
	arr.resize(n)
	var bass_notes: Array[float] = [
		130.81, 164.81, 196.00, 220.00,
		146.83, 174.61, 220.00, 196.00,
		196.00, 246.94, 293.66, 246.94,
		130.81, 196.00, 164.81, 146.83
	]
	var chords: Array = [
		[261.63, 329.63, 392.00, 493.88],
		[293.66, 349.23, 440.00, 523.25],
		[246.94, 293.66, 349.23, 440.00],
		[261.63, 329.63, 392.00, 440.00]
	]
	for i in range(n):
		var t: float = float(i) / float(rate)
		var b_idx: int = mini(total_beats - 1, int(t / beat))
		var bt: float = fmod(t, beat)
		var bar: int = b_idx / 4
		var b_freq: float = bass_notes[b_idx]
		var b_env: float = exp(-bt * 4.8) * minf(1.0, bt * 90.0)
		var bass: float = (sin(TAU * b_freq * bt) + 0.25 * sin(TAU * b_freq * 2.0 * bt)) * b_env * 0.24
		var chord_val: float = 0.0
		var c_step: float = fmod(t, beat * 2.0)
		var c_env: float = exp(-c_step * 3.2) * minf(1.0, c_step * 60.0)
		var ch: Array = chords[bar % chords.size()]
		for f in ch:
			chord_val += sin(TAU * float(f) * t)
		chord_val = (chord_val / 4.0) * c_env * 0.14
		arr[i] = clampf(bass + chord_val, -0.85, 0.85)
	return _pack_wav(arr, rate, true)
