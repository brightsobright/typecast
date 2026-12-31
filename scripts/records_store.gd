class_name RecordsStore
extends RefCounted

## Persistent Top 10 local run records backed by user://records.json.
## Serializes large integers (total_score, seed, timestamp_unix) as decimal Strings
## to avoid IEEE-754 double precision loss above 2^53.
## Gracefully migrates legacy user://local_best.cfg if present when records.json is absent.

const RECORDS_PATH: String = "user://records.json"
const RECORDS_TMP_NAME: String = "records.json.tmp"
const RECORDS_FILE_NAME: String = "records.json"
const RECORDS_VERSION: int = 1
const MAX_RECORDS: int = 10

const LEGACY_BEST_PATH: String = "user://local_best.cfg"
const LEGACY_BEST_SECTION: String = "trial_arena"

var _runs: Array[Dictionary] = []


func load_records() -> void:
	_runs.clear()

	if FileAccess.file_exists(RECORDS_PATH):
		var file: FileAccess = FileAccess.open(RECORDS_PATH, FileAccess.READ)
		if file != null:
			var raw_text: String = file.get_as_text()
			file.close()
			var parsed: Variant = JSON.parse_string(raw_text)
			if parsed is Dictionary:
				var root: Dictionary = parsed as Dictionary
				var ver: int = RunState._parse_int_val(root.get("records_version"), -1)
				if ver == RECORDS_VERSION:
					var raw_runs: Variant = root.get("runs", [])
					if raw_runs is Array:
						var arr: Array = raw_runs as Array
						for item in arr:
							if item is Dictionary:
								var rec_dict: Dictionary = item as Dictionary
								_runs.append(_normalize_entry(rec_dict))
						_sort_and_trim()
						return

	# Graceful fallback/migration from Milestone 1 user://local_best.cfg if present.
	_try_migrate_legacy_best()


func save_records() -> bool:
	var serialized_runs: Array[Dictionary] = []
	for entry in _runs:
		serialized_runs.append(_serialize_entry(entry))

	var root: Dictionary = {
		"records_version": RECORDS_VERSION,
		"runs": serialized_runs,
	}
	var payload: String = JSON.stringify(root, "\t")
	var tmp_path: String = "user://" + RECORDS_TMP_NAME
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file != null:
		file.store_string(payload)
		file.close()
		var dir: DirAccess = DirAccess.open("user://")
		if dir != null:
			if dir.file_exists(RECORDS_FILE_NAME):
				dir.remove(RECORDS_FILE_NAME)
			if dir.rename(RECORDS_TMP_NAME, RECORDS_FILE_NAME) == OK:
				return true

	var direct: FileAccess = FileAccess.open(RECORDS_PATH, FileAccess.WRITE)
	if direct == null:
		return false
	direct.store_string(payload)
	direct.close()
	return true


func record_run(entry: Dictionary) -> Dictionary:
	var prev_best: int = get_best_score()
	var normalized: Dictionary = _normalize_entry(entry)
	var score_val: int = int(normalized.get("total_score", 0))
	var ts_val: int = int(normalized.get("timestamp_unix", 0))
	var seed_val: int = int(normalized.get("seed", 0))

	_runs.append(normalized)
	_sort_and_trim()
	save_records()

	var rank: int = 0
	for i in range(_runs.size()):
		var r: Dictionary = _runs[i]
		if (
			int(r.get("total_score", 0)) == score_val
			and int(r.get("timestamp_unix", 0)) == ts_val
			and int(r.get("seed", 0)) == seed_val
		):
			rank = i + 1
			break

	var is_new_best: bool = score_val > prev_best and score_val > 0
	return {
		"rank": rank,
		"is_new_best": is_new_best,
		"best_score": get_best_score(),
	}


func get_top_runs() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for entry in _runs:
		copy.append(entry.duplicate())
	return copy


func get_best_score() -> int:
	if _runs.is_empty():
		return 0
	var first: Dictionary = _runs[0]
	return maxi(0, int(first.get("total_score", 0)))


func _try_migrate_legacy_best() -> void:
	if not FileAccess.file_exists(LEGACY_BEST_PATH):
		return
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(LEGACY_BEST_PATH) != OK:
		return
	var raw_best: Variant = cfg.get_value(LEGACY_BEST_SECTION, "best_score", 0)
	var legacy_score: int = maxi(0, RunState._parse_int_val(raw_best, 0))
	if legacy_score <= 0:
		return
	var raw_input: Variant = cfg.get_value(LEGACY_BEST_SECTION, "best_input", "KB")
	var legacy_input: String = "TOUCH" if str(raw_input).to_upper() == "TOUCH" else "KB"
	var migrated: Dictionary = {
		"total_score": legacy_score,
		"round_reached": 1,
		"victory": false,
		"seed": 0,
		"elapsed_sec": 90.0,
		"keystrokes": 0,
		"correct_keys": 0,
		"error_keys": 0,
		"words_sealed": 0,
		"shatters": 0,
		"on_beat_count": 0,
		"peak_streak": 0,
		"peak_wpm": 0.0,
		"avg_wpm": 0.0,
		"accuracy_pct": 100,
		"input_type": legacy_input,
		"rules_ver": "v1.0-m1",
		"timestamp_unix": 0,
	}
	_runs.append(migrated)
	_sort_and_trim()


func _normalize_entry(src: Dictionary) -> Dictionary:
	var raw_input: String = str(src.get("input_type", "KB")).to_upper()
	var clean_input: String = "TOUCH" if raw_input == "TOUCH" else "KB"
	return {
		"total_score": maxi(0, RunState._parse_int_str(src.get("total_score"), 0)),
		"round_reached": clampi(RunState._parse_int_val(src.get("round_reached"), 1), 1, 4),
		"victory": bool(src.get("victory", false)),
		"seed": RunState._parse_int_str(src.get("seed"), 0),
		"elapsed_sec": maxf(0.0, RunState._parse_float_val(src.get("elapsed_sec"), 0.0)),
		"keystrokes": maxi(0, RunState._parse_int_val(src.get("keystrokes"), 0)),
		"correct_keys": maxi(0, RunState._parse_int_val(src.get("correct_keys"), 0)),
		"error_keys": maxi(0, RunState._parse_int_val(src.get("error_keys"), 0)),
		"words_sealed": maxi(0, RunState._parse_int_val(src.get("words_sealed"), 0)),
		"shatters": maxi(0, RunState._parse_int_val(src.get("shatters"), 0)),
		"on_beat_count": maxi(0, RunState._parse_int_val(src.get("on_beat_count"), 0)),
		"peak_streak": maxi(0, RunState._parse_int_val(src.get("peak_streak"), 0)),
		"peak_wpm": maxf(0.0, RunState._parse_float_val(src.get("peak_wpm"), 0.0)),
		"avg_wpm": maxf(0.0, RunState._parse_float_val(src.get("avg_wpm"), 0.0)),
		"accuracy_pct": clampi(RunState._parse_int_val(src.get("accuracy_pct"), 100), 0, 100),
		"input_type": clean_input,
		"rules_ver": str(src.get("rules_ver", RunState.RULES_VER)),
		"timestamp_unix": maxi(0, RunState._parse_int_str(src.get("timestamp_unix"), 0)),
	}


func _serialize_entry(entry: Dictionary) -> Dictionary:
	return {
		"total_score": str(maxi(0, int(entry.get("total_score", 0)))),
		"round_reached": clampi(int(entry.get("round_reached", 1)), 1, 4),
		"victory": bool(entry.get("victory", false)),
		"seed": str(int(entry.get("seed", 0))),
		"elapsed_sec": maxf(0.0, float(entry.get("elapsed_sec", 0.0))),
		"keystrokes": maxi(0, int(entry.get("keystrokes", 0))),
		"correct_keys": maxi(0, int(entry.get("correct_keys", 0))),
		"error_keys": maxi(0, int(entry.get("error_keys", 0))),
		"words_sealed": maxi(0, int(entry.get("words_sealed", 0))),
		"shatters": maxi(0, int(entry.get("shatters", 0))),
		"on_beat_count": maxi(0, int(entry.get("on_beat_count", 0))),
		"peak_streak": maxi(0, int(entry.get("peak_streak", 0))),
		"peak_wpm": maxf(0.0, float(entry.get("peak_wpm", 0.0))),
		"avg_wpm": maxf(0.0, float(entry.get("avg_wpm", 0.0))),
		"accuracy_pct": clampi(int(entry.get("accuracy_pct", 100)), 0, 100),
		"input_type": str(entry.get("input_type", "KB")),
		"rules_ver": str(entry.get("rules_ver", RunState.RULES_VER)),
		"timestamp_unix": str(maxi(0, int(entry.get("timestamp_unix", 0)))),
	}


func _sort_and_trim() -> void:
	_runs.sort_custom(_compare_runs)
	while _runs.size() > MAX_RECORDS:
		_runs.pop_back()


static func _compare_runs(a: Dictionary, b: Dictionary) -> bool:
	var score_a: int = int(a.get("total_score", 0))
	var score_b: int = int(b.get("total_score", 0))
	if score_a != score_b:
		return score_a > score_b
	var vic_a: bool = bool(a.get("victory", false))
	var vic_b: bool = bool(b.get("victory", false))
	if vic_a != vic_b:
		return vic_a
	var round_a: int = int(a.get("round_reached", 1))
	var round_b: int = int(b.get("round_reached", 1))
	if round_a != round_b:
		return round_a > round_b
	return int(a.get("timestamp_unix", 0)) > int(b.get("timestamp_unix", 0))
