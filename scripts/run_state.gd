class_name RunState
extends RefCounted

## Deterministic run state, 3 isolated RNG streams (word, curse, forge),
## and atomic JSON save/load at user://save_run.json.
## All 64-bit integers (run_seed, RNG states, total_score, enemy_hp_remaining)
## are serialized as decimal Strings to preserve full precision across JSON doubles.

const SAVE_PATH: String = "user://save_run.json"
const SAVE_TMP_NAME: String = "save_run.json.tmp"
const SAVE_FILE_NAME: String = "save_run.json"
const SAVE_VERSION: int = 1
const RULES_VER: String = "v1.0-m2"
const MAX_HP: int = 100
const MIN_ROUND: int = 1
const MAX_ROUND: int = 4

const SALT_WORD: int = 0xA11CE
const SALT_CURSE: int = 0xB4BE1
const SALT_FORGE: int = 0xF026E

var save_version: int = SAVE_VERSION
var rules_ver: String = RULES_VER
var run_seed: int = 1

var word_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var curse_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var forge_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var current_round: int = 1
var phase: String = "ROUND"

var player_hp: int = MAX_HP
var total_score: int = 0
var current_streak: int = 0
var peak_streak: int = 0
var words_sealed: int = 0
var shatters: int = 0
var on_beat_count: int = 0
var correct_keys: int = 0
var error_keys: int = 0
var elapsed_sec: float = 0.0
var peak_wpm: float = 0.0
var input_type: String = "KB"

var owned_upgrades: Array[String] = []
var key_brands: Dictionary = {}
var tether_pairs: Dictionary = {}
var oath_mults_x100: Dictionary = {}

var spell_charges: Dictionary = {
	"THAW": 0,
	"MEND": 0,
	"GILD": 0,
}
var spell_charge_progress: int = 0
var gild_words_left: int = 0

var babel_active: bool = false
var babel_words_left: int = 0
var babel_map: Dictionary = {}

var forge_offers: Array[Dictionary] = []

var round_time_remaining: float = -1.0
var enemy_hp_remaining: int = -1
var round_word_number: int = 0
var round_overkill: bool = false
var last_forge_healed: int = 0


func init_new_run(custom_seed: int = -1, start_input_type: String = "KB") -> void:
	save_version = SAVE_VERSION
	rules_ver = RULES_VER

	if custom_seed > 0:
		run_seed = custom_seed
	else:
		var time_part: int = int(floor(Time.get_unix_time_from_system())) & 0x7FFFFFFF
		var tick_part: int = int(Time.get_ticks_usec()) & 0x7FFFFFFF
		var mixed: int = (time_part ^ (tick_part * 1103515245)) & 0x7FFFFFFF
		run_seed = mixed if mixed > 0 else 1

	word_rng = RandomNumberGenerator.new()
	curse_rng = RandomNumberGenerator.new()
	forge_rng = RandomNumberGenerator.new()
	word_rng.seed = run_seed ^ SALT_WORD
	curse_rng.seed = run_seed ^ SALT_CURSE
	forge_rng.seed = run_seed ^ SALT_FORGE

	current_round = 1
	phase = "ROUND"
	player_hp = MAX_HP
	total_score = 0
	current_streak = 0
	peak_streak = 0
	words_sealed = 0
	shatters = 0
	on_beat_count = 0
	correct_keys = 0
	error_keys = 0
	elapsed_sec = 0.0
	peak_wpm = 0.0
	input_type = "TOUCH" if start_input_type == "TOUCH" else "KB"

	owned_upgrades.clear()
	key_brands.clear()
	tether_pairs.clear()
	oath_mults_x100.clear()

	spell_charges = {
		"THAW": 0,
		"MEND": 0,
		"GILD": 0,
	}
	spell_charge_progress = 0
	gild_words_left = 0

	babel_active = false
	babel_words_left = 0
	babel_map.clear()
	forge_offers.clear()

	reset_mid_round_fields()
	last_forge_healed = 0


func reset_mid_round_fields() -> void:
	round_time_remaining = -1.0
	enemy_hp_remaining = -1
	round_word_number = 0
	round_overkill = false


func has_upgrade(upgrade_id: String) -> bool:
	return owned_upgrades.has(upgrade_id)


func get_brand_for_letter(letter: String) -> String:
	var upper: String = letter.to_upper()
	if not key_brands.has(upper):
		return ""
	return str(key_brands[upper])


func get_oath_bonus_x100(letter: String) -> int:
	var upper: String = letter.to_upper()
	if not oath_mults_x100.has(upper):
		return 0
	return maxi(0, int(oath_mults_x100[upper]))


func add_oath_bonus_x100(letter: String, delta_x100: int) -> void:
	var upper: String = letter.to_upper()
	if not oath_mults_x100.has(upper):
		return
	var next_val: int = clampi(int(oath_mults_x100[upper]) + delta_x100, 0, 5000)
	oath_mults_x100[upper] = next_val


func get_spell_charges(spell_id: String) -> int:
	var upper: String = spell_id.to_upper()
	if not spell_charges.has(upper):
		return 0
	return maxi(0, int(spell_charges[upper]))


func set_spell_charges(spell_id: String, amount: int) -> void:
	var upper: String = spell_id.to_upper()
	if not spell_charges.has(upper):
		return
	spell_charges[upper] = clampi(amount, 0, 9)


func to_save_dict() -> Dictionary:
	var upgrades_copy: Array[String] = []
	for uid in owned_upgrades:
		upgrades_copy.append(uid)

	var brands_copy: Dictionary = {}
	for b_key in key_brands.keys():
		brands_copy[str(b_key)] = str(key_brands[b_key])

	var tether_copy: Dictionary = {}
	for t_key in tether_pairs.keys():
		tether_copy[str(t_key)] = str(tether_pairs[t_key])

	var oath_copy: Dictionary = {}
	for o_key in oath_mults_x100.keys():
		oath_copy[str(o_key)] = int(oath_mults_x100[o_key])

	var spells_copy: Dictionary = {
		"THAW": get_spell_charges("THAW"),
		"MEND": get_spell_charges("MEND"),
		"GILD": get_spell_charges("GILD"),
	}

	var babel_copy: Dictionary = {}
	for slot_key in babel_map.keys():
		babel_copy[str(slot_key)] = str(babel_map[slot_key])

	var offers_copy: Array[Dictionary] = []
	for offer in forge_offers:
		var clean_offer: Dictionary = {
			"id": str(offer.get("id", "")),
			"title": str(offer.get("title", "")),
			"kind": str(offer.get("kind", "")),
			"desc": str(offer.get("desc", "")),
			"bind_letter": str(offer.get("bind_letter", "")),
			"twin_rune": str(offer.get("twin_rune", "")),
		}
		offers_copy.append(clean_offer)

	return {
		"save_version": SAVE_VERSION,
		"rules_ver": rules_ver,
		"run_seed": str(run_seed),
		"word_rng_state": str(word_rng.state),
		"curse_rng_state": str(curse_rng.state),
		"forge_rng_state": str(forge_rng.state),
		"current_round": current_round,
		"phase": phase,
		"player_hp": player_hp,
		"total_score": str(maxi(0, total_score)),
		"current_streak": maxi(0, current_streak),
		"peak_streak": maxi(0, peak_streak),
		"words_sealed": maxi(0, words_sealed),
		"shatters": maxi(0, shatters),
		"on_beat_count": maxi(0, on_beat_count),
		"correct_keys": maxi(0, correct_keys),
		"error_keys": maxi(0, error_keys),
		"elapsed_sec": maxf(0.0, elapsed_sec),
		"peak_wpm": maxf(0.0, peak_wpm),
		"input_type": input_type,
		"owned_upgrades": upgrades_copy,
		"key_brands": brands_copy,
		"tether_pairs": tether_copy,
		"oath_mults_x100": oath_copy,
		"spell_charges": spells_copy,
		"spell_charge_progress": maxi(0, spell_charge_progress),
		"gild_words_left": maxi(0, gild_words_left),
		"babel_active": babel_active,
		"babel_words_left": maxi(0, babel_words_left),
		"babel_map": babel_copy,
		"forge_offers": offers_copy,
		"round_time_remaining": round_time_remaining,
		"enemy_hp_remaining": str(enemy_hp_remaining),
		"round_word_number": maxi(0, round_word_number),
		"round_overkill": round_overkill,
		"last_forge_healed": maxi(0, last_forge_healed),
	}


func from_save_dict(d: Dictionary) -> bool:
	if not d.has("save_version") or not d.has("run_seed") or not d.has("current_round") or not d.has("phase"):
		return false

	var parsed_ver: int = _parse_int_val(d.get("save_version"), -1)
	if parsed_ver != SAVE_VERSION:
		return false

	var parsed_round: int = _parse_int_val(d.get("current_round"), -1)
	if parsed_round < MIN_ROUND or parsed_round > MAX_ROUND:
		return false

	var parsed_phase: String = str(d.get("phase", "")).to_upper()
	if parsed_phase != "ROUND" and parsed_phase != "FORGE":
		return false

	var parsed_seed: int = _parse_int_str(d.get("run_seed"), -1)
	if parsed_seed <= 0:
		return false

	save_version = SAVE_VERSION
	rules_ver = str(d.get("rules_ver", RULES_VER))
	run_seed = parsed_seed

	word_rng = RandomNumberGenerator.new()
	curse_rng = RandomNumberGenerator.new()
	forge_rng = RandomNumberGenerator.new()
	word_rng.seed = run_seed ^ SALT_WORD
	curse_rng.seed = run_seed ^ SALT_CURSE
	forge_rng.seed = run_seed ^ SALT_FORGE

	if d.has("word_rng_state") and _is_valid_int_str(d.get("word_rng_state")):
		word_rng.state = _parse_int_str(d.get("word_rng_state"), word_rng.state)
	if d.has("curse_rng_state") and _is_valid_int_str(d.get("curse_rng_state")):
		curse_rng.state = _parse_int_str(d.get("curse_rng_state"), curse_rng.state)
	if d.has("forge_rng_state") and _is_valid_int_str(d.get("forge_rng_state")):
		forge_rng.state = _parse_int_str(d.get("forge_rng_state"), forge_rng.state)

	current_round = parsed_round
	phase = parsed_phase
	player_hp = clampi(_parse_int_val(d.get("player_hp"), MAX_HP), 1, MAX_HP)
	total_score = maxi(0, _parse_int_str(d.get("total_score"), 0))
	current_streak = maxi(0, _parse_int_val(d.get("current_streak"), 0))
	peak_streak = maxi(0, _parse_int_val(d.get("peak_streak"), 0))
	words_sealed = maxi(0, _parse_int_val(d.get("words_sealed"), 0))
	shatters = maxi(0, _parse_int_val(d.get("shatters"), 0))
	on_beat_count = maxi(0, _parse_int_val(d.get("on_beat_count"), 0))
	correct_keys = maxi(0, _parse_int_val(d.get("correct_keys"), 0))
	error_keys = maxi(0, _parse_int_val(d.get("error_keys"), 0))
	elapsed_sec = maxf(0.0, _parse_float_val(d.get("elapsed_sec"), 0.0))
	peak_wpm = maxf(0.0, _parse_float_val(d.get("peak_wpm"), 0.0))
	var raw_input: String = str(d.get("input_type", "KB")).to_upper()
	input_type = "TOUCH" if raw_input == "TOUCH" else "KB"

	owned_upgrades.clear()
	var raw_upgrades: Variant = d.get("owned_upgrades", [])
	if raw_upgrades is Array:
		var upg_arr: Array = raw_upgrades as Array
		for item in upg_arr:
			if item is String:
				var upg_id: String = str(item)
				if upg_id != "" and not owned_upgrades.has(upg_id):
					owned_upgrades.append(upg_id)

	key_brands.clear()
	var raw_brands: Variant = d.get("key_brands", {})
	if raw_brands is Dictionary:
		var brands_dict: Dictionary = raw_brands as Dictionary
		for b_key in brands_dict.keys():
			var letter_key: String = str(b_key).to_upper()
			if letter_key.length() == 1:
				key_brands[letter_key] = str(brands_dict[b_key])

	tether_pairs.clear()
	var raw_tethers: Variant = d.get("tether_pairs", {})
	if raw_tethers is Dictionary:
		var tether_dict: Dictionary = raw_tethers as Dictionary
		for t_key in tether_dict.keys():
			var vowel_key: String = str(t_key).to_upper()
			var rune_val: String = str(tether_dict[t_key]).to_upper()
			if vowel_key.length() == 1 and rune_val.length() == 1:
				tether_pairs[vowel_key] = rune_val

	oath_mults_x100.clear()
	var raw_oaths: Variant = d.get("oath_mults_x100", {})
	if raw_oaths is Dictionary:
		var oath_dict: Dictionary = raw_oaths as Dictionary
		for o_key in oath_dict.keys():
			var o_letter: String = str(o_key).to_upper()
			if o_letter.length() == 1:
				oath_mults_x100[o_letter] = maxi(0, _parse_int_val(oath_dict[o_key], 0))

	spell_charges = {
		"THAW": 0,
		"MEND": 0,
		"GILD": 0,
	}
	var raw_spells: Variant = d.get("spell_charges", {})
	if raw_spells is Dictionary:
		var spells_dict: Dictionary = raw_spells as Dictionary
		set_spell_charges("THAW", _parse_int_val(spells_dict.get("THAW"), 0))
		set_spell_charges("MEND", _parse_int_val(spells_dict.get("MEND"), 0))
		set_spell_charges("GILD", _parse_int_val(spells_dict.get("GILD"), 0))

	spell_charge_progress = maxi(0, _parse_int_val(d.get("spell_charge_progress"), 0))
	gild_words_left = maxi(0, _parse_int_val(d.get("gild_words_left"), 0))

	babel_active = bool(d.get("babel_active", false))
	babel_words_left = maxi(0, _parse_int_val(d.get("babel_words_left"), 0))
	babel_map.clear()
	var raw_babel: Variant = d.get("babel_map", {})
	if raw_babel is Dictionary:
		var babel_dict: Dictionary = raw_babel as Dictionary
		for s_key in babel_dict.keys():
			var sk: String = str(s_key).to_upper()
			var lv: String = str(babel_dict[s_key]).to_upper()
			if sk.length() == 1 and lv.length() == 1:
				babel_map[sk] = lv
	if babel_active and babel_map.size() != 26:
		babel_active = false
		babel_words_left = 0
		babel_map.clear()

	forge_offers.clear()
	var raw_offers: Variant = d.get("forge_offers", [])
	if raw_offers is Array:
		var off_arr: Array = raw_offers as Array
		for item in off_arr:
			if item is Dictionary:
				var od: Dictionary = item as Dictionary
				var off_id: String = str(od.get("id", ""))
				if off_id != "":
					var clean_off: Dictionary = {
						"id": off_id,
						"title": str(od.get("title", "")),
						"kind": str(od.get("kind", "")),
						"desc": str(od.get("desc", "")),
						"bind_letter": str(od.get("bind_letter", "")),
						"twin_rune": str(od.get("twin_rune", "")),
					}
					forge_offers.append(clean_off)

	round_time_remaining = _parse_float_val(d.get("round_time_remaining"), -1.0)
	enemy_hp_remaining = _parse_int_str(d.get("enemy_hp_remaining"), -1)
	round_word_number = maxi(0, _parse_int_val(d.get("round_word_number"), 0))
	round_overkill = bool(d.get("round_overkill", false))
	last_forge_healed = maxi(0, _parse_int_val(d.get("last_forge_healed"), 0))

	return true


func save_to_disk() -> bool:
	var payload: String = JSON.stringify(to_save_dict(), "\t")
	var tmp_path: String = "user://" + SAVE_TMP_NAME
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file != null:
		file.store_string(payload)
		file.close()
		var dir: DirAccess = DirAccess.open("user://")
		if dir != null:
			if dir.file_exists(SAVE_FILE_NAME):
				dir.remove(SAVE_FILE_NAME)
			var rename_err: Error = dir.rename(SAVE_TMP_NAME, SAVE_FILE_NAME)
			if rename_err == OK:
				return true

	# Fallback direct write if atomic rename is unavailable on target FS.
	var direct: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if direct == null:
		return false
	direct.store_string(payload)
	direct.close()
	return true


func load_from_disk() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var raw_text: String = file.get_as_text()
	file.close()
	if raw_text.strip_edges().is_empty():
		return false
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return false
	var dict_val: Dictionary = parsed as Dictionary
	return from_save_dict(dict_val)


static func has_valid_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var probe: RunState = RunState.new()
	return probe.load_from_disk()


static func delete_save() -> void:
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		return
	if dir.file_exists(SAVE_FILE_NAME):
		dir.remove(SAVE_FILE_NAME)
	if dir.file_exists(SAVE_TMP_NAME):
		dir.remove(SAVE_TMP_NAME)


static func _is_valid_int_str(raw: Variant) -> bool:
	if raw is int:
		return true
	if raw is String:
		var s: String = (raw as String).strip_edges()
		if s.is_empty():
			return false
		var start_idx: int = 1 if s.begins_with("-") else 0
		if start_idx >= s.length():
			return false
		for i in range(start_idx, s.length()):
			var code: int = s.unicode_at(i)
			if code < 48 or code > 57:
				return false
		return true
	return false


static func _parse_int_str(raw: Variant, fallback: int) -> int:
	if raw is int:
		var iv: int = raw
		return iv
	if raw is String:
		var s: String = (raw as String).strip_edges()
		if _is_valid_int_str(s):
			return s.to_int()
		return fallback
	if raw is float:
		var fv: float = raw
		if is_nan(fv) or is_inf(fv):
			return fallback
		return int(round(fv))
	return fallback


static func _parse_int_val(raw: Variant, fallback: int) -> int:
	if raw is int:
		var iv: int = raw
		return iv
	if raw is float:
		var fv: float = raw
		if is_nan(fv) or is_inf(fv):
			return fallback
		return int(round(fv))
	if raw is String:
		return _parse_int_str(raw, fallback)
	return fallback


static func _parse_float_val(raw: Variant, fallback: float) -> float:
	if raw is float:
		var fv: float = raw
		if is_nan(fv) or is_inf(fv):
			return fallback
		return fv
	if raw is int:
		var iv: int = raw
		return float(iv)
	if raw is String:
		var s: String = (raw as String).strip_edges()
		if s.is_valid_float():
			return s.to_float()
	return fallback
