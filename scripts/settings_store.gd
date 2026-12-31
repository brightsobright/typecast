class_name SettingsStore
extends RefCounted

## Persistent user settings backed by user://settings.cfg (ConfigFile).
## Corrupt or missing files fall back gracefully to safe defaults.

const CONFIG_PATH: String = "user://settings.cfg"
const SECTION_SETTINGS: String = "settings"

const KEY_SFX_VOLUME: String = "sfx_volume"
const KEY_HAPTICS_ENABLED: String = "haptics_enabled"
const KEY_SCREEN_SHAKE_ENABLED: String = "screen_shake_enabled"
const KEY_BEAT_OFFSET_MS: String = "beat_offset_ms"

const DEFAULT_SFX_VOLUME: float = 0.85
const DEFAULT_HAPTICS_ENABLED: bool = true
const DEFAULT_SCREEN_SHAKE_ENABLED: bool = true
const DEFAULT_BEAT_OFFSET_MS: int = 0

const MIN_SFX_VOLUME: float = 0.0
const MAX_SFX_VOLUME: float = 1.0
const MIN_BEAT_OFFSET_MS: int = -150
const MAX_BEAT_OFFSET_MS: int = 150

var _sfx_volume: float = DEFAULT_SFX_VOLUME
var _haptics_enabled: bool = DEFAULT_HAPTICS_ENABLED
var _screen_shake_enabled: bool = DEFAULT_SCREEN_SHAKE_ENABLED
var _beat_offset_ms: int = DEFAULT_BEAT_OFFSET_MS


func get_sfx_volume() -> float:
	return _sfx_volume


func set_sfx_volume(value: float) -> void:
	_sfx_volume = clampf(value, MIN_SFX_VOLUME, MAX_SFX_VOLUME)


func is_haptics_enabled() -> bool:
	return _haptics_enabled


func set_haptics_enabled(enabled: bool) -> void:
	_haptics_enabled = enabled


func is_screen_shake_enabled() -> bool:
	return _screen_shake_enabled


func set_screen_shake_enabled(enabled: bool) -> void:
	_screen_shake_enabled = enabled


func get_beat_offset_ms() -> int:
	return _beat_offset_ms


func set_beat_offset_ms(offset_ms: int) -> void:
	_beat_offset_ms = clampi(offset_ms, MIN_BEAT_OFFSET_MS, MAX_BEAT_OFFSET_MS)


func reset_defaults() -> void:
	_sfx_volume = DEFAULT_SFX_VOLUME
	_haptics_enabled = DEFAULT_HAPTICS_ENABLED
	_screen_shake_enabled = DEFAULT_SCREEN_SHAKE_ENABLED
	_beat_offset_ms = DEFAULT_BEAT_OFFSET_MS


func load_settings() -> void:
	reset_defaults()
	if not FileAccess.file_exists(CONFIG_PATH):
		return

	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(CONFIG_PATH)
	if err != OK:
		return

	var raw_vol: Variant = cfg.get_value(SECTION_SETTINGS, KEY_SFX_VOLUME, DEFAULT_SFX_VOLUME)
	if raw_vol is float:
		var vol_f: float = raw_vol
		set_sfx_volume(vol_f)
	elif raw_vol is int:
		var vol_i: int = raw_vol
		set_sfx_volume(float(vol_i))

	var raw_haptics: Variant = cfg.get_value(SECTION_SETTINGS, KEY_HAPTICS_ENABLED, DEFAULT_HAPTICS_ENABLED)
	if raw_haptics is bool:
		var hap_b: bool = raw_haptics
		set_haptics_enabled(hap_b)

	var raw_shake: Variant = cfg.get_value(SECTION_SETTINGS, KEY_SCREEN_SHAKE_ENABLED, DEFAULT_SCREEN_SHAKE_ENABLED)
	if raw_shake is bool:
		var shake_b: bool = raw_shake
		set_screen_shake_enabled(shake_b)

	var raw_beat: Variant = cfg.get_value(SECTION_SETTINGS, KEY_BEAT_OFFSET_MS, DEFAULT_BEAT_OFFSET_MS)
	if raw_beat is int:
		var beat_i: int = raw_beat
		set_beat_offset_ms(beat_i)
	elif raw_beat is float:
		var beat_f: float = raw_beat
		set_beat_offset_ms(int(round(beat_f)))


func save_settings() -> Error:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(SECTION_SETTINGS, KEY_SFX_VOLUME, _sfx_volume)
	cfg.set_value(SECTION_SETTINGS, KEY_HAPTICS_ENABLED, _haptics_enabled)
	cfg.set_value(SECTION_SETTINGS, KEY_SCREEN_SHAKE_ENABLED, _screen_shake_enabled)
	cfg.set_value(SECTION_SETTINGS, KEY_BEAT_OFFSET_MS, _beat_offset_ms)
	return cfg.save(CONFIG_PATH)
