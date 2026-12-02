extends Node

var sfx_enabled: bool = true
var haptics_enabled: bool = true
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _pool_idx: int = 0

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_build_procedural_sfx()

func _build_procedural_sfx() -> void:
	_streams["ui_click"] = _synth_tone(680.0, 0.045, "sine", 0.35)
	_streams["token_hop"] = _synth_tone(340.0, 0.065, "triangle", 0.45)
	_streams["dice_roll"] = _synth_dice_rattle()
	_streams["buy_chime"] = _synth_chord([523.25, 659.25, 783.99], 0.24)
	_streams["rent_pay"] = _synth_chord([392.0, 329.63], 0.20)
	_streams["build_pop"] = _synth_tone(510.0, 0.11, "triangle", 0.55)
	_streams["card_flip"] = _synth_noise(0.08, 0.25)
	_streams["jail_slam"] = _synth_tone(110.0, 0.28, "square", 0.40)
	_streams["auction_gavel"] = _synth_tone(220.0, 0.12, "square", 0.45)
	_streams["victory_fanfare"] = _synth_chord([523.25, 659.25, 783.99, 1046.5], 0.55)

func play(sfx_name: String, vibrate_ms: int = 0) -> void:
	if haptics_enabled and vibrate_ms > 0:
		Input.vibrate_handheld(vibrate_ms)
	if not sfx_enabled or not _streams.has(sfx_name):
		return
	var p := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.play()

func _make_wav(samples: PackedByteArray, rate: int = 22050) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = samples
	return wav

func _synth_tone(freq: float, dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * (6.0 / maxf(dur, 0.02)))
		var phase := t * freq * TAU
		var v := 0.0
		if wave == "sine":
			v = sin(phase)
		elif wave == "triangle":
			v = (2.0 / PI) * asin(sin(phase))
		else:
			v = 1.0 if sin(phase) >= 0.0 else -1.0
		var s := int(clampf(v * env * amp, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	return _make_wav(data, rate)

func _synth_chord(freqs: Array, dur: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * (4.2 / maxf(dur, 0.05)))
		var v := 0.0
		for f in freqs:
			v += sin(t * float(f) * TAU)
		v /= maxf(float(freqs.size()), 1.0)
		var s := int(clampf(v * env * 0.55, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	return _make_wav(data, rate)

func _synth_noise(dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * (10.0 / maxf(dur, 0.02)))
		var s := int(clampf(rng.randf_range(-1.0, 1.0) * env * amp, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	return _make_wav(data, rate)

func _synth_dice_rattle() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.34
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var hits := [0.02, 0.09, 0.16, 0.23, 0.29]
	for i in range(count):
		var t := float(i) / float(rate)
		var v := 0.0
		for h in hits:
			if t >= h and t < h + 0.035:
				var dt := t - h
				v += (sin(dt * 860.0 * TAU) * 0.5 + rng.randf_range(-0.5, 0.5)) * exp(-dt * 90.0)
		var s := int(clampf(v * 0.55, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	return _make_wav(data, rate)
