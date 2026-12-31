class_name SoundForge
extends Node

## Pre-baked procedural medieval wood/iron/harp SFX synthesizer & voice pool.
## Synthesizes all 16-bit signed mono PCM AudioStreamWAV assets ONCE at _ready()
## so zero per-tap DSP occurs during rapid typing on mobile devices.

const MIX_RATE: int = 22050
const POOL_SIZE: int = 8
const WORD_SCALE_RATIOS: Array[float] = [1.0, 1.045, 1.095, 1.15, 1.21, 1.28, 1.35]

var _stream_click_type: AudioStreamWAV = null
var _stream_space_thock: AudioStreamWAV = null
var _stream_seal_chord: AudioStreamWAV = null
var _stream_backspace_tick: AudioStreamWAV = null
var _stream_dull_tink: AudioStreamWAV = null
var _stream_ui_confirm: AudioStreamWAV = null

var _players: Array[AudioStreamPlayer] = []
var _next_voice_idx: int = 0
var _sfx_volume: float = 0.85
var _word_step_index: int = 0
var _pitch_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_pitch_rng.randomize()
	_bake_all_streams()
	_init_voice_pool()


func set_sfx_volume(vol: float) -> void:
	_sfx_volume = clampf(vol, 0.0, 1.0)


func get_sfx_volume() -> float:
	return _sfx_volume


func reset_word_pitch() -> void:
	_word_step_index = 0


func play_type_click(letter_index: int = -1) -> void:
	var step_idx: int = letter_index
	if step_idx < 0:
		step_idx = _word_step_index
		_word_step_index = mini(_word_step_index + 1, WORD_SCALE_RATIOS.size() - 1)
	else:
		_word_step_index = clampi(step_idx + 1, 0, WORD_SCALE_RATIOS.size() - 1)

	var clamped_idx: int = clampi(step_idx, 0, WORD_SCALE_RATIOS.size() - 1)
	var base_ratio: float = WORD_SCALE_RATIOS[clamped_idx]
	var organic_jitter: float = _pitch_rng.randf_range(0.96, 1.04)
	_play_stream(_stream_click_type, base_ratio * organic_jitter, 0.90)


func play_space_thock() -> void:
	_word_step_index = 0
	var organic_jitter: float = _pitch_rng.randf_range(0.98, 1.02)
	_play_stream(_stream_space_thock, organic_jitter, 1.0)


func play_seal_chord() -> void:
	_play_stream(_stream_seal_chord, 1.0, 0.72)


func play_backspace_tick() -> void:
	_word_step_index = 0
	var organic_jitter: float = _pitch_rng.randf_range(0.97, 1.03)
	_play_stream(_stream_backspace_tick, organic_jitter, 0.75)


func play_dull_tink() -> void:
	var organic_jitter: float = _pitch_rng.randf_range(0.98, 1.02)
	_play_stream(_stream_dull_tink, organic_jitter, 0.80)


func play_ui_confirm(pitch_scale: float = 1.0) -> void:
	_play_stream(_stream_ui_confirm, pitch_scale, 0.65)


func _init_voice_pool() -> void:
	_players.clear()
	for i in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Voice_%d" % i
		add_child(player)
		_players.append(player)


func _play_stream(stream: AudioStreamWAV, pitch: float, gain: float) -> void:
	if stream == null or _sfx_volume <= 0.001 or gain <= 0.0 or _players.is_empty():
		return

	var chosen_idx: int = -1
	var count: int = _players.size()
	for offset in range(count):
		var idx: int = (_next_voice_idx + offset) % count
		var candidate: AudioStreamPlayer = _players[idx]
		if not candidate.playing:
			chosen_idx = idx
			break

	if chosen_idx < 0:
		chosen_idx = _next_voice_idx

	_next_voice_idx = (chosen_idx + 1) % count
	var voice: AudioStreamPlayer = _players[chosen_idx]
	voice.stop()
	voice.stream = stream
	voice.pitch_scale = clampf(pitch, 0.5, 2.0)
	var linear_gain: float = clampf(_sfx_volume * gain, 0.0001, 1.5)
	voice.volume_db = linear_to_db(linear_gain)
	voice.play()


func _bake_all_streams() -> void:
	var bake_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	bake_rng.seed = 0x54595045

	_stream_click_type = _bake_click_type(bake_rng)
	_stream_space_thock = _bake_space_thock(bake_rng)
	_stream_seal_chord = _bake_seal_chord()
	_stream_backspace_tick = _bake_backspace_tick(bake_rng)
	_stream_dull_tink = _bake_dull_tink(bake_rng)
	_stream_ui_confirm = _bake_ui_confirm(bake_rng)


func _bake_click_type(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~55 ms wooden/lead-type mechanical clack + subtle metallic ping.
	var duration_sec: float = 0.055
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var phase_body: float = 0.0
	var phase_ping: float = 0.0
	var prev_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_body: float = exp(-t * 95.0)
		var env_click: float = exp(-t * 420.0)
		var env_ping: float = exp(-t * 140.0)

		var freq_body: float = lerpf(520.0, 230.0, clampf(t / 0.025, 0.0, 1.0))
		phase_body += (TAU * freq_body) / float(MIX_RATE)
		phase_ping += (TAU * 1680.0) / float(MIX_RATE)

		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var band_noise: float = raw_noise - prev_noise * 0.55
		prev_noise = raw_noise

		var impulse: float = 1.0 if t < 0.004 else 0.0
		var sig: float = (
			sin(phase_body) * env_body * 0.58
			+ sin(phase_ping) * env_ping * 0.14
			+ band_noise * env_click * 0.55
			+ impulse * (1.0 - t / 0.004) * 0.25
		)
		samples[i] = _soft_clip(sig * 1.1)

	_apply_edge_fades(samples, 10, 88)
	return _pack_pcm16(samples)


func _bake_space_thock(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~165 ms heavy wax-seal stamp thud + wooden desk body + muted iron ring.
	var duration_sec: float = 0.165
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var phase_sub: float = 0.0
	var phase_wood1: float = 0.0
	var phase_wood2: float = 0.0
	var phase_anvil: float = 0.0
	var lp_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_sub: float = exp(-t * 22.0)
		var env_wood: float = exp(-t * 32.0)
		var env_slap: float = exp(-t * 160.0)
		var env_anvil: float = exp(-t * 55.0)

		var freq_sub: float = lerpf(145.0, 52.0, clampf(t / 0.085, 0.0, 1.0))
		phase_sub += (TAU * freq_sub) / float(MIX_RATE)
		phase_wood1 += (TAU * 210.0) / float(MIX_RATE)
		phase_wood2 += (TAU * 315.0) / float(MIX_RATE)
		phase_anvil += (TAU * 780.0) / float(MIX_RATE)

		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.35)

		var sig: float = (
			sin(phase_sub) * env_sub * 0.72
			+ sin(phase_wood1) * env_wood * 0.28
			+ sin(phase_wood2) * env_wood * 0.16
			+ sin(phase_anvil) * env_anvil * 0.12
			+ lp_noise * env_slap * 0.55
		)
		samples[i] = _soft_clip(sig * 1.25)

	_apply_edge_fades(samples, 12, 220)
	return _pack_pcm16(samples)


func _bake_seal_chord() -> AudioStreamWAV:
	# ~320 ms warm medieval fifth/octave harp/lute pluck (D4, A4, D5 staggered).
	var duration_sec: float = 0.320
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var freqs: Array[float] = [293.66, 440.0, 587.33]
	var delays: Array[float] = [0.0, 0.012, 0.024]
	var weights: Array[float] = [0.46, 0.34, 0.26]

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var sig: float = 0.0
		for n in range(freqs.size()):
			var dt: float = t - delays[n]
			if dt < 0.0:
				continue
			var f: float = freqs[n]
			var attack: float = clampf(dt / 0.004, 0.0, 1.0)
			var env: float = attack * exp(-dt * 9.5)
			var env_h2: float = attack * exp(-dt * 15.0)
			var env_h3: float = attack * exp(-dt * 21.0)
			var tone: float = (
				sin(TAU * f * dt) * env
				+ sin(TAU * f * 2.0 * dt) * env_h2 * 0.30
				+ sin(TAU * f * 3.0 * dt) * env_h3 * 0.12
			)
			sig += tone * weights[n]

		samples[i] = _soft_clip(sig * 0.95)

	_apply_edge_fades(samples, 16, 440)
	return _pack_pcm16(samples)


func _bake_backspace_tick(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~42 ms dry shorter scraping/reverse click.
	var duration_sec: float = 0.042
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var phase_wood: float = 0.0
	var prev_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_wood: float = exp(-t * 115.0)
		var env_scrape: float = 0.0
		if t < 0.014:
			var u: float = t / 0.014
			env_scrape = sin(u * PI)

		var freq_wood: float = lerpf(340.0, 190.0, clampf(t / 0.022, 0.0, 1.0))
		phase_wood += (TAU * freq_wood) / float(MIX_RATE)

		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var hp_noise: float = raw_noise - prev_noise * 0.72
		prev_noise = raw_noise

		var sig: float = (
			sin(phase_wood) * env_wood * 0.42
			+ hp_noise * env_scrape * 0.42
		)
		samples[i] = _soft_clip(sig * 1.1)

	_apply_edge_fades(samples, 8, 88)
	return _pack_pcm16(samples)


func _bake_dull_tink(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~95 ms muted flat metallic tap (invalid stamp / empty LOAD).
	var duration_sec: float = 0.095
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 38.0)
		var env_tap: float = exp(-t * 260.0)
		var noise: float = rng.randf_range(-1.0, 1.0)

		var sig: float = (
			sin(TAU * 415.0 * t) * env * 0.36
			+ sin(TAU * 612.0 * t) * env * 0.24
			+ sin(TAU * 890.0 * t) * env * 0.14
			+ noise * env_tap * 0.28
		)
		samples[i] = _soft_clip(sig * 0.95)

	_apply_edge_fades(samples, 10, 160)
	return _pack_pcm16(samples)


func _bake_ui_confirm(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~65 ms tiny crisp medieval bell tick for DIAL controls and back arrow.
	var duration_sec: float = 0.065
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_bell: float = exp(-t * 52.0)
		var env_click: float = exp(-t * 520.0)
		var click: float = rng.randf_range(-1.0, 1.0) if t < 0.002 else 0.0

		var sig: float = (
			sin(TAU * 880.0 * t) * env_bell * 0.45
			+ sin(TAU * 1760.0 * t) * env_bell * 0.16
			+ click * env_click * 0.30
		)
		samples[i] = _soft_clip(sig * 0.95)

	_apply_edge_fades(samples, 8, 120)
	return _pack_pcm16(samples)


func _soft_clip(x: float) -> float:
	var ex: float = exp(clampf(x * 2.0, -20.0, 20.0))
	return (ex - 1.0) / (ex + 1.0)


func _apply_edge_fades(samples: PackedFloat32Array, fade_in_n: int, fade_out_n: int) -> void:
	var total: int = samples.size()
	if total <= 0:
		return
	var fi: int = mini(fade_in_n, total)
	for i in range(fi):
		samples[i] = samples[i] * (float(i) / float(maxi(1, fi)))
	var fo: int = mini(fade_out_n, total)
	for i in range(fo):
		var idx: int = total - 1 - i
		samples[idx] = samples[idx] * (float(i) / float(maxi(1, fo)))


func _pack_pcm16(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)

	for i in range(count):
		var clamped: float = clampf(samples[i], -1.0, 1.0)
		var pcm: int = clampi(int(round(clamped * 32767.0)), -32768, 32767)
		var u16: int = pcm & 0xFFFF
		var byte_idx: int = i * 2
		bytes[byte_idx] = u16 & 0xFF
		bytes[byte_idx + 1] = (u16 >> 8) & 0xFF

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = bytes
	return stream
