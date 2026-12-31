class_name SoundForge
extends Node

## Pre-baked procedural medieval wood/iron/harp SFX synthesizer & voice pool.
## Synthesizes all 16-bit signed mono PCM AudioStreamWAV assets ONCE at _ready()
## so zero per-tap DSP occurs during rapid typing on mobile devices.

const MIX_RATE: int = 22050
const POOL_SIZE: int = 12
const WORD_SCALE_RATIOS: Array[float] = [1.0, 1.045, 1.095, 1.15, 1.21, 1.28, 1.35]
const CASCADE_RATIOS: Array[float] = [1.0, 1.122, 1.26, 1.498, 1.68]

var _stream_click_type: AudioStreamWAV = null
var _stream_space_thock: AudioStreamWAV = null
var _stream_seal_chord: AudioStreamWAV = null
var _stream_backspace_tick: AudioStreamWAV = null
var _stream_dull_tink: AudioStreamWAV = null
var _stream_ui_confirm: AudioStreamWAV = null
var _stream_ice_clink: AudioStreamWAV = null
var _stream_ice_crack: AudioStreamWAV = null
var _stream_ice_shatter: AudioStreamWAV = null
var _stream_beat_tick: AudioStreamWAV = null
var _stream_beat_streak_layer: AudioStreamWAV = null
var _stream_cascade_ping: AudioStreamWAV = null
var _stream_typo_scrape: AudioStreamWAV = null
var _stream_round_end: AudioStreamWAV = null
var _stream_spell_cast: AudioStreamWAV = null
var _stream_babel_horn: AudioStreamWAV = null
var _stream_thorn_sting: AudioStreamWAV = null
var _stream_enemy_hit: AudioStreamWAV = null
var _stream_forge_anvil: AudioStreamWAV = null
var _stream_victory_chord: AudioStreamWAV = null
var _stream_defeat_toll: AudioStreamWAV = null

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


func play_ice_clink() -> void:
	var organic_jitter: float = _pitch_rng.randf_range(0.97, 1.03)
	_play_stream(_stream_ice_clink, organic_jitter, 0.78)


func play_ice_crack(remaining_layers: int = 1) -> void:
	var base_pitch: float = 1.0 if remaining_layers >= 2 else 1.12
	var organic_jitter: float = _pitch_rng.randf_range(0.97, 1.03)
	_play_stream(_stream_ice_crack, base_pitch * organic_jitter, 0.90)


func play_ice_shatter() -> void:
	var organic_jitter: float = _pitch_rng.randf_range(0.98, 1.02)
	_play_stream(_stream_ice_shatter, organic_jitter, 1.0)


func play_beat_tick(accented: bool = false) -> void:
	if accented:
		_play_stream(_stream_beat_tick, 1.05, 0.34)
	else:
		_play_stream(_stream_beat_tick, 0.96, 0.22)


func play_beat_tick_streak(streak: int) -> void:
	if streak >= 10:
		_play_stream(_stream_beat_tick, 1.05, 0.34)
		var ring_pitch: float = 1.25 if streak >= 25 else 1.0
		var ring_gain: float = 0.28 if streak >= 25 else 0.16
		_play_stream(_stream_beat_streak_layer, ring_pitch, ring_gain)
	else:
		_play_stream(_stream_beat_tick, 0.96, 0.22)


func play_cascade_ping(step_index: int = 0) -> void:
	var clamped_idx: int = clampi(step_index, 0, CASCADE_RATIOS.size() - 1)
	var ratio: float = CASCADE_RATIOS[clamped_idx]
	_play_stream(_stream_cascade_ping, ratio, 0.68)


func play_typo_scrape() -> void:
	var organic_jitter: float = _pitch_rng.randf_range(0.96, 1.04)
	_play_stream(_stream_typo_scrape, organic_jitter, 0.82)


func play_round_end() -> void:
	_play_stream(_stream_round_end, 1.0, 0.88)


func play_spell_cast() -> void:
	_play_stream(_stream_spell_cast, 1.0, 0.92)


func play_babel_horn() -> void:
	_play_stream(_stream_babel_horn, 1.0, 0.85)


func play_thorn_sting() -> void:
	var organic_jitter: float = _pitch_rng.randf_range(0.96, 1.04)
	_play_stream(_stream_thorn_sting, organic_jitter, 0.92)


func play_enemy_hit() -> void:
	_play_stream(_stream_enemy_hit, 1.0, 1.0)


func play_forge_anvil() -> void:
	_play_stream(_stream_forge_anvil, 1.0, 0.92)


func play_victory_chord() -> void:
	_play_stream(_stream_victory_chord, 1.0, 0.95)


func play_defeat_toll() -> void:
	_play_stream(_stream_defeat_toll, 1.0, 0.92)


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
	_stream_ice_clink = _bake_ice_clink(bake_rng)
	_stream_ice_crack = _bake_ice_crack(bake_rng)
	_stream_ice_shatter = _bake_ice_shatter(bake_rng)
	_stream_beat_tick = _bake_beat_tick(bake_rng)
	_stream_beat_streak_layer = _bake_beat_streak_layer(bake_rng)
	_stream_cascade_ping = _bake_cascade_ping(bake_rng)
	_stream_typo_scrape = _bake_typo_scrape(bake_rng)
	_stream_round_end = _bake_round_end()
	_stream_spell_cast = _bake_spell_cast()
	_stream_babel_horn = _bake_babel_horn(bake_rng)
	_stream_thorn_sting = _bake_thorn_sting(bake_rng)
	_stream_enemy_hit = _bake_enemy_hit(bake_rng)
	_stream_forge_anvil = _bake_forge_anvil(bake_rng)
	_stream_victory_chord = _bake_victory_chord()
	_stream_defeat_toll = _bake_defeat_toll()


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


func _bake_ice_clink(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~65 ms muffled dull crystalline tap when tapping a frozen key directly.
	var duration_sec: float = 0.065
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var lp_sig: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_tone: float = exp(-t * 72.0)
		var env_tap: float = exp(-t * 280.0)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var raw: float = (
			sin(TAU * 1820.0 * t) * env_tone * 0.24
			+ sin(TAU * 2680.0 * t) * env_tone * 0.16
			+ sin(TAU * 3340.0 * t) * env_tone * 0.10
			+ sin(TAU * 420.0 * t) * env_tap * 0.34
			+ noise * env_tap * 0.30
		)
		# Gentle single-pole muffling so direct taps sound iced-over rather than broken.
		lp_sig = lerpf(lp_sig, raw, 0.42)
		samples[i] = _soft_clip(lp_sig * 1.15)

	_apply_edge_fades(samples, 10, 110)
	return _pack_pcm16(samples)


func _bake_ice_crack(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~85 ms sharp brittle fracture snap (double crackle impulse + glassy ring).
	var duration_sec: float = 0.085
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var prev_noise: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var hp_noise: float = raw_noise - prev_noise * 0.78
		prev_noise = raw_noise

		var snap_a: float = exp(-t * 360.0)
		var snap_b: float = 0.0
		if t >= 0.014:
			var tb: float = t - 0.014
			snap_b = exp(-tb * 280.0) * 0.85

		var env_glass: float = exp(-t * 58.0)
		var env_body: float = exp(-t * 90.0)
		var sig: float = (
			hp_noise * (snap_a + snap_b) * 0.70
			+ sin(TAU * 2420.0 * t) * env_glass * 0.28
			+ sin(TAU * 3690.0 * t) * env_glass * 0.20
			+ sin(TAU * 680.0 * t) * env_body * 0.22
		)
		samples[i] = _soft_clip(sig * 1.18)

	_apply_edge_fades(samples, 6, 130)
	return _pack_pcm16(samples)


func _bake_ice_shatter(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~240 ms crisp splinter burst + staggered crystalline/metallic ring decay.
	var duration_sec: float = 0.240
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var shard_freqs: Array[float] = [1760.0, 2349.32, 3135.96, 4186.01]
	var shard_delays: Array[float] = [0.0, 0.010, 0.022, 0.036]
	var shard_weights: Array[float] = [0.24, 0.22, 0.18, 0.14]
	var prev_noise: float = 0.0
	var phase_sub: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var hp_noise: float = raw_noise - prev_noise * 0.75
		prev_noise = raw_noise

		var freq_sub: float = lerpf(190.0, 74.0, clampf(t / 0.075, 0.0, 1.0))
		phase_sub += (TAU * freq_sub) / float(MIX_RATE)

		var burst_env: float = exp(-t * 48.0)
		var crackle_gate: float = 1.0 if ((i % 73) < 28 or t < 0.028) else 0.35
		var sig: float = hp_noise * burst_env * crackle_gate * 0.62 + sin(phase_sub) * exp(-t * 34.0) * 0.34

		for n in range(shard_freqs.size()):
			var dt: float = t - shard_delays[n]
			if dt >= 0.0:
				var f: float = shard_freqs[n]
				var s_env: float = clampf(dt / 0.002, 0.0, 1.0) * exp(-dt * (16.0 + float(n) * 3.5))
				sig += sin(TAU * f * dt) * s_env * shard_weights[n]

		samples[i] = _soft_clip(sig * 1.15)

	_apply_edge_fades(samples, 6, 360)
	return _pack_pcm16(samples)


func _bake_beat_tick(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~75 ms subtle low wooden/bodhran frame-drum pulse for 100 BPM soft-sync.
	var duration_sec: float = 0.075
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var phase_skin: float = 0.0
	var lp_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var freq_skin: float = lerpf(115.0, 68.0, clampf(t / 0.050, 0.0, 1.0))
		phase_skin += (TAU * freq_skin) / float(MIX_RATE)

		var attack: float = clampf(t / 0.003, 0.0, 1.0)
		var env_skin: float = attack * exp(-t * 48.0)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.16)
		var env_brush: float = attack * exp(-t * 140.0)

		var sig: float = sin(phase_skin) * env_skin * 0.72 + lp_noise * env_brush * 0.36
		samples[i] = _soft_clip(sig * 1.0)

	_apply_edge_fades(samples, 10, 140)
	return _pack_pcm16(samples)


func _bake_cascade_ping(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~135 ms crisp plucked harp/anvil ping pitched up across score cascade ticks.
	var duration_sec: float = 0.135
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = clampf(t / 0.002, 0.0, 1.0)
		var env1: float = attack * exp(-t * 22.0)
		var env2: float = attack * exp(-t * 36.0)
		var env3: float = attack * exp(-t * 52.0)
		var env_clk: float = exp(-t * 480.0)
		var click: float = rng.randf_range(-1.0, 1.0) if t < 0.003 else 0.0

		var base_f: float = 587.33
		var sig: float = (
			sin(TAU * base_f * t) * env1 * 0.56
			+ sin(TAU * base_f * 2.0 * t) * env2 * 0.24
			+ sin(TAU * base_f * 3.0 * t) * env3 * 0.12
			+ click * env_clk * 0.26
		)
		samples[i] = _soft_clip(sig * 1.05)

	_apply_edge_fades(samples, 8, 220)
	return _pack_pcm16(samples)


func _bake_typo_scrape(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~75 ms short flat dull wood/stone thud & gritty scrape for missed letters.
	var duration_sec: float = 0.075
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var prev_noise: float = 0.0
	var lp_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_thud: float = exp(-t * 62.0)
		var env_scrape: float = sin(clampf(t / 0.055, 0.0, 1.0) * PI) * exp(-t * 24.0)

		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var bp_noise: float = raw_noise - prev_noise * 0.45
		prev_noise = raw_noise
		lp_noise = lerpf(lp_noise, bp_noise, 0.35)

		var sig: float = (
			sin(TAU * 165.0 * t) * env_thud * 0.44
			+ sin(TAU * 233.0 * t) * env_thud * 0.26
			+ lp_noise * env_scrape * 0.52
		)
		samples[i] = _soft_clip(sig * 1.08)

	_apply_edge_fades(samples, 10, 140)
	return _pack_pcm16(samples)


func _bake_round_end() -> AudioStreamWAV:
	# ~580 ms solemn medieval abbey chord / bell toll at 00:00.
	var duration_sec: float = 0.580
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var freqs: Array[float] = [146.83, 220.0, 293.66, 349.23]
	var delays: Array[float] = [0.0, 0.015, 0.030, 0.055]
	var weights: Array[float] = [0.42, 0.28, 0.22, 0.18]
	var decays: Array[float] = [4.2, 4.8, 5.6, 6.2]

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var sig: float = 0.0
		for n in range(freqs.size()):
			var dt: float = t - delays[n]
			if dt < 0.0:
				continue
			var f: float = freqs[n]
			var attack: float = clampf(dt / 0.008, 0.0, 1.0)
			var env: float = attack * exp(-dt * decays[n])
			var env_h2: float = attack * exp(-dt * (decays[n] * 1.6))
			sig += (sin(TAU * f * dt) * env + sin(TAU * f * 2.0 * dt) * env_h2 * 0.22) * weights[n]

		samples[i] = _soft_clip(sig * 1.0)

	_apply_edge_fades(samples, 16, 1200)
	return _pack_pcm16(samples)


func _bake_beat_streak_layer(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~85 ms crisp medieval frame-drum rim / steel ring overtone for streaks >= 10 / >= 25.
	var duration_sec: float = 0.085
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var prev_noise: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var env_ring: float = exp(-t * 42.0)
		var env_snap: float = exp(-t * 280.0)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var hp_noise: float = raw_noise - prev_noise * 0.80
		prev_noise = raw_noise
		var sig: float = (
			sin(TAU * 1174.66 * t) * env_ring * 0.34
			+ sin(TAU * 1760.0 * t) * env_ring * 0.22
			+ hp_noise * env_snap * 0.45
		)
		samples[i] = _soft_clip(sig * 1.05)

	_apply_edge_fades(samples, 6, 140)
	return _pack_pcm16(samples)


func _bake_spell_cast() -> AudioStreamWAV:
	# ~320 ms rising arcane harp/bell arpeggio (D4 -> F4 -> A4 -> D5).
	var duration_sec: float = 0.320
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var freqs: Array[float] = [293.66, 349.23, 440.0, 587.33]
	var delays: Array[float] = [0.0, 0.045, 0.090, 0.135]
	var weights: Array[float] = [0.34, 0.32, 0.30, 0.36]

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var sig: float = 0.0
		for n in range(freqs.size()):
			var dt: float = t - delays[n]
			if dt < 0.0:
				continue
			var f: float = freqs[n]
			var attack: float = clampf(dt / 0.004, 0.0, 1.0)
			var env: float = attack * exp(-dt * 11.5)
			var env_h2: float = attack * exp(-dt * 18.0)
			sig += (sin(TAU * f * dt) * env + sin(TAU * f * 2.0 * dt) * env_h2 * 0.28) * weights[n]
		samples[i] = _soft_clip(sig * 1.05)

	_apply_edge_fades(samples, 10, 420)
	return _pack_pcm16(samples)


func _bake_babel_horn(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~340 ms dissonant low medieval brass/reed warning blast.
	var duration_sec: float = 0.340
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var phase_a: float = 0.0
	var phase_b: float = 0.0
	var lp_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = clampf(t / 0.018, 0.0, 1.0)
		var env: float = attack * exp(-t * 4.8)
		var freq_a: float = lerpf(130.81, 123.47, clampf(t / 0.30, 0.0, 1.0))
		var freq_b: float = lerpf(185.0, 174.61, clampf(t / 0.30, 0.0, 1.0))
		phase_a += (TAU * freq_a) / float(MIX_RATE)
		phase_b += (TAU * freq_b) / float(MIX_RATE)

		var reed_a: float = sin(phase_a) * 0.65 + sin(phase_a * 2.0) * 0.28 + sin(phase_a * 3.0) * 0.16
		var reed_b: float = sin(phase_b) * 0.50 + sin(phase_b * 2.0) * 0.20
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.18)
		var sig: float = (reed_a + reed_b + lp_noise * 0.22) * env * 0.52
		samples[i] = _soft_clip(sig * 1.15)

	_apply_edge_fades(samples, 20, 480)
	return _pack_pcm16(samples)


func _bake_thorn_sting(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~110 ms sharp metallic prick + low thud when tapping a thorned key.
	var duration_sec: float = 0.110
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var prev_noise: float = 0.0
	var phase_thud: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var f_thud: float = lerpf(220.0, 72.0, clampf(t / 0.065, 0.0, 1.0))
		phase_thud += (TAU * f_thud) / float(MIX_RATE)
		var env_prick: float = exp(-t * 180.0)
		var env_ring: float = exp(-t * 68.0)
		var env_thud: float = exp(-t * 36.0)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		var hp_noise: float = raw_noise - prev_noise * 0.85
		prev_noise = raw_noise
		var sig: float = (
			hp_noise * env_prick * 0.72
			+ sin(TAU * 2840.0 * t) * env_ring * 0.26
			+ sin(phase_thud) * env_thud * 0.58
		)
		samples[i] = _soft_clip(sig * 1.2)

	_apply_edge_fades(samples, 6, 150)
	return _pack_pcm16(samples)


func _bake_enemy_hit(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~200 ms heavy muffled war-drum strike when enemy fuse deals HP damage.
	var duration_sec: float = 0.200
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var phase_sub: float = 0.0
	var lp_noise: float = 0.0

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var freq_sub: float = lerpf(118.0, 42.0, clampf(t / 0.14, 0.0, 1.0))
		phase_sub += (TAU * freq_sub) / float(MIX_RATE)
		var env_sub: float = exp(-t * 15.0)
		var env_slap: float = exp(-t * 95.0)
		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.24)
		var sig: float = (
			sin(phase_sub) * env_sub * 0.82
			+ sin(TAU * 175.0 * t) * exp(-t * 28.0) * 0.24
			+ lp_noise * env_slap * 0.50
		)
		samples[i] = _soft_clip(sig * 1.3)

	_apply_edge_fades(samples, 10, 300)
	return _pack_pcm16(samples)


func _bake_forge_anvil(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# ~310 ms ringing hammer-on-anvil chime on picking a Forge upgrade.
	var duration_sec: float = 0.310
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = clampf(t / 0.002, 0.0, 1.0)
		var env_ring: float = attack * exp(-t * 9.0)
		var env_high: float = attack * exp(-t * 15.0)
		var env_hit: float = exp(-t * 320.0)
		var click: float = rng.randf_range(-1.0, 1.0)
		var sig: float = (
			sin(TAU * 932.33 * t) * env_ring * 0.42
			+ sin(TAU * 1864.66 * t) * env_high * 0.28
			+ sin(TAU * 2793.83 * t) * env_high * 0.16
			+ sin(TAU * 1400.0 * t) * env_ring * 0.14
			+ click * env_hit * 0.40
		)
		samples[i] = _soft_clip(sig * 1.1)

	_apply_edge_fades(samples, 6, 420)
	return _pack_pcm16(samples)


func _bake_victory_chord() -> AudioStreamWAV:
	# ~600 ms triumphant medieval D-major/fifth fanfare chord.
	var duration_sec: float = 0.600
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var freqs: Array[float] = [293.66, 440.0, 587.33, 880.0]
	var delays: Array[float] = [0.0, 0.055, 0.110, 0.165]
	var weights: Array[float] = [0.36, 0.30, 0.28, 0.24]

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var sig: float = 0.0
		for n in range(freqs.size()):
			var dt: float = t - delays[n]
			if dt < 0.0:
				continue
			var f: float = freqs[n]
			var attack: float = clampf(dt / 0.008, 0.0, 1.0)
			var env: float = attack * exp(-dt * 4.4)
			var env_h2: float = attack * exp(-dt * 7.5)
			sig += (sin(TAU * f * dt) * env + sin(TAU * f * 2.0 * dt) * env_h2 * 0.26) * weights[n]
		samples[i] = _soft_clip(sig * 1.02)

	_apply_edge_fades(samples, 16, 1200)
	return _pack_pcm16(samples)


func _bake_defeat_toll() -> AudioStreamWAV:
	# ~640 ms solemn low abbey funeral bell toll.
	var duration_sec: float = 0.640
	var sample_count: int = int(round(duration_sec * float(MIX_RATE)))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(sample_count)

	var partials: Array[float] = [110.0, 164.81, 220.0, 261.63]
	var weights: Array[float] = [0.50, 0.24, 0.22, 0.16]
	var decays: Array[float] = [3.2, 4.5, 5.2, 6.8]

	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = clampf(t / 0.006, 0.0, 1.0)
		var sig: float = 0.0
		for n in range(partials.size()):
			sig += sin(TAU * partials[n] * t) * attack * exp(-t * decays[n]) * weights[n]
		samples[i] = _soft_clip(sig * 1.08)

	_apply_edge_fades(samples, 14, 1400)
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
