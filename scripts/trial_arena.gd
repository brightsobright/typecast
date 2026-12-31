class_name TrialArena
extends Control

## Playable 90-second Trial Arena (Milestone 1 — PR #3).
## Implements the composing-stick typing loop, 100 BPM soft-sync SPACE beat
## window, Balatro-style non-blocking score cascade, Frostbite ice shattering,
## pause interrupt safety, and instant-retry local PB summary card.

signal exit_to_title_requested
signal shake_requested(strength_px: float, duration_sec: float)

const COLOR_ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)      # #0A0D0C
const COLOR_SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)       # #191F1D
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76
const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0

const ROUND_DURATION_SEC: float = 90.0
const BEAT_INTERVAL_SEC: float = 0.6
const BEAT_WINDOW_SEC: float = 0.14
const SUMMARY_GRACE_SEC: float = 0.45
const HITSTOP_SEC: float = 0.03
const SLOT_SIZE: Vector2 = Vector2(40.0, 44.0)
const SLOT_FONT_SIZE: int = 16
const WORDS_PATH: String = "res://data/words.json"
const LOCAL_BEST_PATH: String = "user://local_best.cfg"
const LOCAL_BEST_SECTION: String = "trial_arena"

const FALLBACK_SHORT: Array[String] = ["ASH", "IRON", "SEAL", "BONE", "WARD", "INK", "RUNE", "GRIM", "BELL", "OATH"]
const FALLBACK_MID: Array[String] = ["EMBER", "QUILL", "FORGE", "CRYPT", "VIGIL", "SIGIL", "STONE", "FROST"]
const FALLBACK_LONG: Array[String] = ["LANTERN", "CHALICE", "HAMMER", "SHATTER", "TURRET", "SHRINE"]
const FALLBACK_RARE: Array[String] = ["AXE", "HEX", "ONYX", "CRUX", "FLUX", "KNELL", "JOUST", "QUART"]

enum ArenaPhase {
	IDLE,
	ACTIVE,
	PAUSED,
	SUMMARY,
}

@onready var exit_btn: Button = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/HeaderRow/ExitBtn
@onready var timer_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/HeaderRow/TimerLabel
@onready var imp_portrait: TextureRect = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/ImpFrame/ImpMargin/ImpStage/ImpPortrait
@onready var score_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/ScoreRow/ScoreLabel
@onready var streak_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/ScoreRow/StreakLabel
@onready var stats_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/SubMetricsRow/StatsLabel
@onready var beat_tag_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/SubMetricsRow/BeatTagLabel
@onready var beat_pulse_bar: BeatPulseBar = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BeatPulseBar

@onready var word_index_label: Label = $ArenaVBox/StickZone/StickMargin/StickVBox/WordIndexLabel
@onready var word_block_row: HBoxContainer = $ArenaVBox/StickZone/StickMargin/StickVBox/ComposingTrough/TroughMargin/WordBlockRow
@onready var hint_label: Label = $ArenaVBox/StickZone/StickMargin/StickVBox/HintLabel
@onready var cascade_formula_label: Label = $ArenaVBox/StickZone/StickMargin/StickVBox/CascadeBox/CascadeFormulaLabel
@onready var cascade_tags_label: Label = $ArenaVBox/StickZone/StickMargin/StickVBox/CascadeBox/CascadeTagsLabel
@onready var cascade_detail_label: Label = $ArenaVBox/StickZone/StickMargin/StickVBox/CascadeBox/CascadeDetailLabel

@onready var pause_card: PanelContainer = $PauseCard
@onready var pause_typed_label: Label = $PauseCard/PauseMargin/PauseVBox/PauseTypedLabel
@onready var resume_btn: Button = $PauseCard/PauseMargin/PauseVBox/PauseBtnRow/ResumeBtn
@onready var pause_exit_btn: Button = $PauseCard/PauseMargin/PauseVBox/PauseBtnRow/PauseExitBtn

@onready var summary_card: PanelContainer = $SummaryCard
@onready var summary_score_label: Label = $SummaryCard/SummaryMargin/SummaryVBox/SummaryScoreLabel
@onready var summary_record_label: Label = $SummaryCard/SummaryMargin/SummaryVBox/SummaryRecordLabel
@onready var sum_words_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/WordsRow/WordsValue
@onready var sum_shatters_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/ShattersRow/ShattersValue
@onready var sum_on_beat_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/OnBeatRow/OnBeatValue
@onready var sum_streak_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/StreakRow/StreakValue
@onready var sum_wpm_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/WpmRow/WpmValue
@onready var sum_acc_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/AccRow/AccValue
@onready var sum_input_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/InputRow/InputValue
@onready var sum_best_val: Label = $SummaryCard/SummaryMargin/SummaryVBox/StatsGrid/BestRow/BestValue
@onready var summary_typed_label: Label = $SummaryCard/SummaryMargin/SummaryVBox/SummaryTypedLabel
@onready var retry_btn: Button = $SummaryCard/SummaryMargin/SummaryVBox/SummaryBtnRow/RetryBtn
@onready var title_btn: Button = $SummaryCard/SummaryMargin/SummaryVBox/SummaryBtnRow/TitleBtn

var _keyboard_deck: KeyboardDeck = null
var _sound_forge: SoundForge = null
var _settings_store: SettingsStore = null

var _bucket_short: Array[String] = []
var _bucket_mid: Array[String] = []
var _bucket_long: Array[String] = []
var _bucket_rare: Array[String] = []

var _imp_tex_normal: ImageTexture = null
var _imp_tex_inverted: ImageTexture = null
var _slot_style: StyleBoxEmpty = null

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var run_seed: int = 0

var _phase: int = ArenaPhase.IDLE
var _time_remaining: float = ROUND_DURATION_SEC
var _elapsed_sec: float = 0.0
var _beat_clock_sec: float = 0.0
var _last_beat_tick_idx: int = 0
var _imp_bob_time: float = 0.0
var _pulse_time: float = 0.0

var _current_word: String = ""
var _last_word: String = ""
var _cursor_index: int = 0
var _word_number: int = 0
var _word_shattered_count: int = 0
var _word_on_beat_cracks: int = 0
var _word_on_beat_shatters: int = 0

var _slot_blocks: Array[CarvedBlock] = []
var _slot_labels: Array[Label] = []
var _slot_cursors: Array[ColorRect] = []
var _slot_tweens: Array[Tween] = []

var _total_score: int = 0
var _streak: int = 0
var _peak_streak: int = 0
var _words_sealed: int = 0
var _shatters: int = 0
var _on_beat_hits: int = 0
var _correct_keys: int = 0
var _error_keys: int = 0

var _summary_grace_remaining: float = 0.0
var _summary_ready: bool = false
var _overlay_typed: String = ""
var _hitstop_active: bool = false
var _hitstop_token: int = 0

var _imp_tween: Tween = null
var _imp_flash_tween: Tween = null
var _score_tween: Tween = null
var _cascade_tween: Tween = null
var _beat_tag_tween: Tween = null


func _ready() -> void:
	_slot_style = StyleBoxEmpty.new()
	_slot_style.content_margin_bottom = 4.0

	_imp_tex_normal = WoodcutArt.create_rime_imp_bust(48, 40, false)
	_imp_tex_inverted = WoodcutArt.create_rime_imp_bust(48, 40, true)
	imp_portrait.texture = _imp_tex_normal
	imp_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_load_word_pool()

	exit_btn.pressed.connect(_on_exit_pressed)
	resume_btn.pressed.connect(_on_resume_pressed)
	pause_exit_btn.pressed.connect(_on_exit_pressed)
	retry_btn.pressed.connect(_on_retry_pressed)
	title_btn.pressed.connect(_on_exit_pressed)

	set_process(false)


func setup(deck: KeyboardDeck, forge: SoundForge, store: SettingsStore) -> void:
	_keyboard_deck = deck
	_sound_forge = forge
	_settings_store = store


func start_run(custom_seed: int = -1) -> void:
	if _keyboard_deck == null or _sound_forge == null or _settings_store == null:
		return

	_kill_all_tweens()
	_keyboard_deck.clear_all_frozen_keys()
	_keyboard_deck.set_highlighted_keys([])
	_keyboard_deck.set_input_enabled(true)
	_sound_forge.reset_word_pitch()

	if custom_seed >= 0:
		run_seed = custom_seed
	else:
		run_seed = int(floor(Time.get_unix_time_from_system()))
	_rng.seed = run_seed

	_phase = ArenaPhase.ACTIVE
	_time_remaining = ROUND_DURATION_SEC
	_elapsed_sec = 0.0
	_beat_clock_sec = 0.0
	_last_beat_tick_idx = 0
	_imp_bob_time = 0.0
	_pulse_time = 0.0

	_total_score = 0
	_streak = 0
	_peak_streak = 0
	_words_sealed = 0
	_shatters = 0
	_on_beat_hits = 0
	_correct_keys = 0
	_error_keys = 0
	_word_number = 0
	_last_word = ""
	_overlay_typed = ""
	_summary_ready = false
	_summary_grace_remaining = 0.0
	_hitstop_active = false

	pause_card.visible = false
	summary_card.visible = false
	imp_portrait.texture = _imp_tex_normal
	imp_portrait.position = Vector2(0.0, 1.0)
	score_label.scale = Vector2.ONE
	beat_tag_label.text = "100 BPM"
	beat_tag_label.add_theme_color_override("font_color", COLOR_BEVEL)

	_clear_cascade_readout()
	_refresh_hud()
	_load_next_word()
	set_process(true)


func stop_run() -> void:
	_phase = ArenaPhase.IDLE
	_hitstop_active = false
	_kill_all_tweens()
	pause_card.visible = false
	summary_card.visible = false
	_clear_word_slots()
	if _keyboard_deck != null:
		_keyboard_deck.clear_all_frozen_keys()
		_keyboard_deck.set_highlighted_keys([])
		_keyboard_deck.release_all_keys()
	beat_pulse_bar.set_beat_phase(0.0, false)
	set_process(false)


func pause_run() -> void:
	if _phase != ArenaPhase.ACTIVE:
		return
	_phase = ArenaPhase.PAUSED
	_overlay_typed = ""
	pause_typed_label.text = ""
	pause_card.visible = true
	if _keyboard_deck != null:
		_keyboard_deck.release_all_keys()
		_keyboard_deck.pulse_space_hint(false)
		_keyboard_deck.set_highlighted_keys(["G", "B"])
	beat_pulse_bar.set_beat_phase(_get_beat_phase_01(), false)


func resume_run() -> void:
	if _phase != ArenaPhase.PAUSED:
		return
	_phase = ArenaPhase.ACTIVE
	_overlay_typed = ""
	pause_card.visible = false
	if _sound_forge != null:
		_sound_forge.play_ui_confirm(1.08)
	_update_deck_cues()
	_refresh_hint_line()


func is_active() -> bool:
	return _phase == ArenaPhase.ACTIVE


func is_paused() -> bool:
	return _phase == ArenaPhase.PAUSED


func is_summary() -> bool:
	return _phase == ArenaPhase.SUMMARY


func is_summary_ready() -> bool:
	return _phase == ArenaPhase.SUMMARY and _summary_ready


func _process(delta: float) -> void:
	if _phase == ArenaPhase.IDLE:
		set_process(false)
		return

	if _phase == ArenaPhase.SUMMARY:
		if not _summary_ready:
			_summary_grace_remaining = maxf(0.0, _summary_grace_remaining - delta)
			if _summary_grace_remaining <= 0.0:
				_summary_ready = true
				retry_btn.disabled = false
				title_btn.disabled = false
				_update_summary_cues()
		return

	if _phase != ArenaPhase.ACTIVE:
		return

	_time_remaining = maxf(0.0, _time_remaining - delta)
	_elapsed_sec += delta
	_beat_clock_sec += delta
	_imp_bob_time += delta
	_pulse_time += delta

	# Gentle idle woodcut bob on the Rime Imp portrait when not recoiling.
	if not _hitstop_active and (_imp_tween == null or not _imp_tween.is_valid()):
		var bob_y: float = 1.0 + round(sin(_imp_bob_time * 3.1))
		imp_portrait.position = Vector2(0.0, bob_y)

	# Pulse active target composing-stick block & cursor bar.
	var pulse_wave: float = 0.5 + 0.5 * sin(_pulse_time * 6.0)
	if _cursor_index >= 0 and _cursor_index < _slot_blocks.size():
		var target_block: CarvedBlock = _slot_blocks[_cursor_index]
		if is_instance_valid(target_block):
			target_block.pulse_glow = pulse_wave
		var target_cursor: ColorRect = _slot_cursors[_cursor_index]
		if is_instance_valid(target_cursor):
			target_cursor.modulate = Color(1.0, 1.0, 1.0, 0.35 + 0.65 * pulse_wave)

	# Update 100 BPM beat clock & subtle frame-drum audio tick.
	var offset_sec: float = _get_beat_offset_sec()
	var adjusted_clock: float = _beat_clock_sec - offset_sec
	var phase_01: float = fposmod(adjusted_clock, BEAT_INTERVAL_SEC) / BEAT_INTERVAL_SEC
	beat_pulse_bar.set_beat_phase(phase_01, true)

	if adjusted_clock >= 0.0:
		var beat_idx: int = int(floor(adjusted_clock / BEAT_INTERVAL_SEC))
		if beat_idx > _last_beat_tick_idx:
			_last_beat_tick_idx = beat_idx
			if _sound_forge != null:
				_sound_forge.play_beat_tick(_streak >= 10)

	_update_timer_label()
	if _time_remaining <= 0.0:
		_finish_run()


func handle_key_pressed(key_id: String) -> void:
	if _keyboard_deck == null or _sound_forge == null:
		return

	if _phase == ArenaPhase.PAUSED:
		_handle_pause_key(key_id)
		return
	if _phase == ArenaPhase.SUMMARY:
		_handle_summary_key(key_id)
		return
	if _phase != ArenaPhase.ACTIVE:
		return

	if key_id == "BACK":
		_handle_active_backspace()
	elif key_id == "SPACE":
		_handle_active_space()
	elif key_id.length() == 1:
		_handle_active_letter(key_id)


func _handle_active_letter(letter: String) -> void:
	# Reject frozen key presses fairly without advancing or breaking streak.
	if _keyboard_deck.get_frozen_layers(letter) > 0:
		_sound_forge.play_ice_clink()
		_keyboard_deck.play_frozen_reject(letter)
		_keyboard_deck.pulse_space_hint(true)
		_shake_target_slot_if_matches(letter)
		_refresh_hint_line()
		return

	if _cursor_index >= _current_word.length():
		_sound_forge.play_dull_tink()
		_refresh_hint_line()
		return

	var target_ch: String = _current_word.substr(_cursor_index, 1)
	if letter == target_ch:
		var matched_idx: int = _cursor_index
		_cursor_index += 1
		_correct_keys += 1
		_sound_forge.play_type_click(matched_idx)
		_slam_slot(matched_idx)
		_refresh_word_slots()
		_refresh_hud()
		_update_deck_cues()
		_refresh_hint_line()
	else:
		_error_keys += 1
		_streak = 0
		_sound_forge.play_typo_scrape()
		_shake_slot(_cursor_index, 3.0)
		shake_requested.emit(1.8, 0.08)
		_refresh_hud()
		_refresh_hint_line()


func _handle_active_backspace() -> void:
	if _cursor_index <= 0:
		_sound_forge.play_dull_tink()
		return
	_cursor_index -= 1
	_sound_forge.play_backspace_tick()
	_sound_forge.reset_word_pitch()
	_refresh_word_slots()
	_update_deck_cues()
	_refresh_hint_line()


func _handle_active_space() -> void:
	# Priority 1: crack the first remaining frozen key in the current word.
	var frozen_key: String = _find_first_remaining_frozen_key()
	if frozen_key != "":
		var cur_layers: int = _keyboard_deck.get_frozen_layers(frozen_key)
		var next_layers: int = maxi(0, cur_layers - 1)
		var is_shatter: bool = (next_layers <= 0)
		var on_beat: bool = _is_in_beat_window()

		_keyboard_deck.play_frost_crack(frozen_key, next_layers, is_shatter)
		beat_pulse_bar.trigger_hit_flash(on_beat)

		if on_beat:
			_word_on_beat_cracks += 1
			_on_beat_hits += 1
			_flash_beat_tag("ON BEAT", COLOR_BONE)

		if is_shatter:
			_shatters += 1
			_word_shattered_count += 1
			if on_beat:
				_word_on_beat_shatters += 1
			_sound_forge.play_ice_shatter()
			_run_micro_hitstop(HITSTOP_SEC)
			shake_requested.emit(4.2, 0.14)
			_trigger_imp_recoil(true)
			_flash_shatter_preview(on_beat)
		else:
			_sound_forge.play_ice_crack(next_layers)
			shake_requested.emit(2.4, 0.09)
			_trigger_imp_recoil(false)

		_refresh_word_slots()
		_update_deck_cues()
		_refresh_hint_line()
		return

	# Priority 2: seal the completed word.
	if _cursor_index >= _current_word.length():
		_seal_current_word()
		return

	# Priority 3: forgiving mid-word SPACE press with no ice blocking.
	_sound_forge.play_dull_tink()


func _seal_current_word() -> void:
	var on_beat: bool = _is_in_beat_window()
	_streak += 1
	if _streak > _peak_streak:
		_peak_streak = _streak
	_words_sealed += 1
	if on_beat:
		_on_beat_hits += 1

	var payout: ScoreEngine.WordPayout = ScoreEngine.evaluate_word(
		_current_word,
		_streak,
		on_beat,
		_word_shattered_count,
		_word_on_beat_cracks,
		_word_on_beat_shatters
	)
	_total_score += payout.final_score

	_sound_forge.play_space_thock()
	beat_pulse_bar.trigger_hit_flash(on_beat)
	if on_beat:
		_sound_forge.play_seal_chord()
		_run_micro_hitstop(HITSTOP_SEC)
		_flash_beat_tag("ON BEAT", COLOR_BONE)
		shake_requested.emit(clampf(4.2 + float(payout.mult - 1) * 1.6, 4.2, 6.5), 0.16)
	else:
		shake_requested.emit(clampf(2.4 + float(payout.mult - 1) * 0.8, 2.4, 4.0), 0.10)

	_trigger_imp_recoil(true)
	_refresh_hud()
	_pulse_score_label()
	_start_cascade_playback(payout)

	# Immediately advance to next word so fast typists never wait on cascades.
	_load_next_word()


func _handle_pause_key(key_id: String) -> void:
	if key_id == "BACK":
		if not _overlay_typed.is_empty():
			_overlay_typed = _overlay_typed.substr(0, _overlay_typed.length() - 1)
			_sound_forge.play_backspace_tick()
		else:
			_sound_forge.play_dull_tink()
		pause_typed_label.text = _overlay_typed
		return

	if key_id == "SPACE":
		if _overlay_typed == "BACK":
			_sound_forge.play_space_thock()
			_sound_forge.play_seal_chord()
			exit_to_title_requested.emit()
		else:
			_sound_forge.play_dull_tink()
			_overlay_typed = ""
			pause_typed_label.text = ""
		return

	if key_id.length() == 1 and _overlay_typed.length() < 5:
		_overlay_typed += key_id
		_sound_forge.play_type_click(_overlay_typed.length() - 1)
		pause_typed_label.text = _overlay_typed
		if _overlay_typed == "GO":
			resume_run()
			return
		var next_hints: Array[String] = []
		if "BACK".begins_with(_overlay_typed):
			if _overlay_typed == "BACK":
				next_hints.append("SPACE")
			else:
				next_hints.append("BACK".substr(_overlay_typed.length(), 1))
		if "GO".begins_with(_overlay_typed):
			next_hints.append("GO".substr(_overlay_typed.length(), 1))
		_keyboard_deck.set_highlighted_keys(next_hints)


func _handle_summary_key(key_id: String) -> void:
	if not _summary_ready:
		return

	if key_id == "BACK":
		if not _overlay_typed.is_empty():
			_overlay_typed = _overlay_typed.substr(0, _overlay_typed.length() - 1)
			_sound_forge.play_backspace_tick()
		else:
			_sound_forge.play_dull_tink()
		summary_typed_label.text = _overlay_typed
		_update_summary_cues()
		return

	if key_id == "SPACE":
		if _overlay_typed == "PLAY":
			_sound_forge.play_space_thock()
			_sound_forge.play_seal_chord()
			start_run()
		elif _overlay_typed == "BACK":
			_sound_forge.play_space_thock()
			_sound_forge.play_seal_chord()
			exit_to_title_requested.emit()
		else:
			_sound_forge.play_dull_tink()
			_overlay_typed = ""
			summary_typed_label.text = ""
			_update_summary_cues()
		return

	if key_id.length() == 1 and _overlay_typed.length() < 5:
		_overlay_typed += key_id
		_sound_forge.play_type_click(_overlay_typed.length() - 1)
		summary_typed_label.text = _overlay_typed
		_update_summary_cues()


func _update_summary_cues() -> void:
	if _keyboard_deck == null:
		return
	var cues: Array[String] = []
	if _overlay_typed.is_empty():
		cues.append("P")
		cues.append("B")
	elif _overlay_typed == "PLAY" or _overlay_typed == "BACK":
		cues.append("SPACE")
	else:
		if "PLAY".begins_with(_overlay_typed):
			cues.append("PLAY".substr(_overlay_typed.length(), 1))
		if "BACK".begins_with(_overlay_typed):
			cues.append("BACK".substr(_overlay_typed.length(), 1))
	_keyboard_deck.set_highlighted_keys(cues)


func _finish_run() -> void:
	_phase = ArenaPhase.SUMMARY
	_time_remaining = 0.0
	_summary_ready = false
	_summary_grace_remaining = SUMMARY_GRACE_SEC
	_overlay_typed = ""
	summary_typed_label.text = ""
	retry_btn.disabled = true
	title_btn.disabled = true

	_update_timer_label()
	beat_pulse_bar.set_beat_phase(0.0, false)
	if _keyboard_deck != null:
		_keyboard_deck.clear_all_frozen_keys()
		_keyboard_deck.set_highlighted_keys([])
		_keyboard_deck.release_all_keys()
	if _sound_forge != null:
		_sound_forge.play_round_end()

	var input_tag: String = _keyboard_deck.get_last_input_type() if _keyboard_deck != null else "KB"
	var prev_best: int = _load_local_best_score()
	var is_new_record: bool = _total_score > prev_best
	var best_score: int = _total_score if is_new_record else prev_best
	if is_new_record:
		_save_local_best(best_score, input_tag)

	var wpm: int = int(round((float(_correct_keys) / 5.0) / 1.5))
	var acc: int = _compute_accuracy_pct()

	summary_score_label.text = ScoreEngine.format_commas(_total_score)
	if is_new_record:
		summary_record_label.text = "NEW RECORD!"
		summary_record_label.add_theme_color_override("font_color", COLOR_BONE)
	else:
		summary_record_label.text = "FINAL SCORE"
		summary_record_label.add_theme_color_override("font_color", COLOR_BEVEL)

	sum_words_val.text = str(_words_sealed)
	sum_shatters_val.text = str(_shatters)
	sum_on_beat_val.text = str(_on_beat_hits)
	sum_streak_val.text = str(_peak_streak)
	sum_wpm_val.text = str(wpm)
	sum_acc_val.text = "%d%%" % acc
	sum_input_val.text = input_tag
	sum_best_val.text = ScoreEngine.format_commas(best_score)

	summary_card.visible = true


func _load_next_word() -> void:
	_word_number += 1
	_cursor_index = 0
	_word_shattered_count = 0
	_word_on_beat_cracks = 0
	_word_on_beat_shatters = 0

	if _keyboard_deck != null:
		_keyboard_deck.clear_all_frozen_keys()
	if _sound_forge != null:
		_sound_forge.reset_word_pitch()

	_current_word = _pick_next_word()
	_last_word = _current_word
	word_index_label.text = "WORD %02d" % _word_number

	# Frostbite spawn schedule: clean warm-up on Words 1-2, guaranteed ice on Word 3,
	# then ~55% chance of 1 frozen distinct letter (2 layers early, occasional 3 late).
	var should_freeze: bool = false
	var layers: int = 2
	if _word_number == 3:
		should_freeze = true
		layers = 2
	elif _word_number >= 4:
		if _rng.randf() < 0.55:
			should_freeze = true
			if _elapsed_sec >= 45.0 and _rng.randf() < 0.35:
				layers = 3
			else:
				layers = 2

	if should_freeze and _current_word.length() >= 1 and _keyboard_deck != null:
		var pick_idx: int = 0
		if _word_number == 3 and _current_word.length() > 1:
			pick_idx = _rng.randi_range(1, _current_word.length() - 1)
		else:
			pick_idx = _rng.randi_range(0, _current_word.length() - 1)
		var freeze_ch: String = _current_word.substr(pick_idx, 1)
		_keyboard_deck.set_frozen_key(freeze_ch, layers)

	_rebuild_word_slots()
	_refresh_word_slots()
	_update_deck_cues()
	_refresh_hint_line()


func _pick_next_word() -> String:
	var pool: Array[String] = _bucket_short
	if _word_number <= 2:
		pool = _bucket_short
	elif _word_number == 3:
		pool = _bucket_short if _rng.randf() < 0.55 else _bucket_mid
	else:
		var roll: float = _rng.randf()
		if _elapsed_sec < 45.0:
			if roll < 0.50:
				pool = _bucket_short
			elif roll < 0.80:
				pool = _bucket_mid
			elif roll < 0.90:
				pool = _bucket_long
			else:
				pool = _bucket_rare
		else:
			if roll < 0.25:
				pool = _bucket_short
			elif roll < 0.60:
				pool = _bucket_mid
			elif roll < 0.80:
				pool = _bucket_long
			else:
				pool = _bucket_rare

	if pool.is_empty():
		pool = FALLBACK_SHORT

	var candidate: String = pool[_rng.randi_range(0, pool.size() - 1)]
	var tries: int = 0
	while candidate == _last_word and pool.size() > 1 and tries < 6:
		candidate = pool[_rng.randi_range(0, pool.size() - 1)]
		tries += 1
	return candidate.to_upper()


func _rebuild_word_slots() -> void:
	_clear_word_slots()
	for i in range(_current_word.length()):
		var ch: String = _current_word.substr(i, 1)

		var slot_col: VBoxContainer = VBoxContainer.new()
		slot_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_col.add_theme_constant_override("separation", 2)
		slot_col.alignment = BoxContainer.ALIGNMENT_CENTER

		var block: CarvedBlock = CarvedBlock.new()
		block.custom_minimum_size = SLOT_SIZE
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.rim_width = 2
		block.bottom_lip_height = 4
		block.pivot_offset = SLOT_SIZE * 0.5
		block.add_theme_stylebox_override("panel", _slot_style)

		var lbl: Label = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = ch
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", SLOT_FONT_SIZE)
		block.add_child(lbl)

		var cursor_bar: ColorRect = ColorRect.new()
		cursor_bar.custom_minimum_size = Vector2(28.0, 3.0)
		cursor_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cursor_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cursor_bar.color = COLOR_BONE
		cursor_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)

		slot_col.add_child(block)
		slot_col.add_child(cursor_bar)
		word_block_row.add_child(slot_col)

		_slot_blocks.append(block)
		_slot_labels.append(lbl)
		_slot_cursors.append(cursor_bar)


func _clear_word_slots() -> void:
	for tw in _slot_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_slot_tweens.clear()
	_slot_blocks.clear()
	_slot_labels.clear()
	_slot_cursors.clear()
	for child in word_block_row.get_children():
		child.queue_free()


func _refresh_word_slots() -> void:
	var word_len: int = _current_word.length()
	for i in range(mini(word_len, _slot_blocks.size())):
		var ch: String = _current_word.substr(i, 1)
		var block: CarvedBlock = _slot_blocks[i]
		var lbl: Label = _slot_labels[i]
		var cursor_bar: ColorRect = _slot_cursors[i]
		if not is_instance_valid(block):
			continue

		if i < _cursor_index:
			# Already typed solid slab.
			block.hollow_frame = false
			block.frost_layers = 0
			block.accent_highlight = false
			block.block_bg_color = COLOR_ABYSS
			block.rim_width = 2
			block.rim_color = COLOR_BONE
			block.lip_color = COLOR_BEVEL
			block.pulse_glow = 0.0
			lbl.add_theme_color_override("font_color", COLOR_BONE)
			cursor_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)
		else:
			var f_layers: int = _keyboard_deck.get_frozen_layers(ch) if _keyboard_deck != null else 0
			var is_current: bool = (i == _cursor_index)
			if f_layers > 0:
				block.hollow_frame = false
				block.frost_layers = f_layers
				block.accent_highlight = is_current
				lbl.add_theme_color_override("font_color", COLOR_BONE)
			else:
				block.hollow_frame = true
				block.frost_layers = 0
				block.accent_highlight = is_current
				block.rim_width = 2 if is_current else 1
				lbl.add_theme_color_override("font_color", COLOR_BONE if is_current else COLOR_BEVEL)
			if not is_current:
				block.pulse_glow = 0.0
				cursor_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)
		block.queue_redraw()


func _slam_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _slot_blocks.size():
		return
	var block: CarvedBlock = _slot_blocks[slot_idx]
	if not is_instance_valid(block):
		return
	block.pivot_offset = SLOT_SIZE * 0.5
	block.scale = Vector2(1.3, 1.3)
	block.rim_flash = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(block, "scale", Vector2.ONE, 0.095).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(block, "rim_flash", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_track_slot_tween(tw)


func _shake_slot(slot_idx: int, amp: float) -> void:
	if slot_idx < 0 or slot_idx >= _slot_blocks.size():
		return
	var block: CarvedBlock = _slot_blocks[slot_idx]
	if not is_instance_valid(block):
		return
	block.rim_flash = 0.55
	var tw: Tween = create_tween()
	tw.tween_property(block, "jitter_x_px", -amp, 0.024)
	tw.tween_property(block, "jitter_x_px", amp, 0.026)
	tw.tween_property(block, "jitter_x_px", -amp * 0.5, 0.024)
	tw.tween_property(block, "jitter_x_px", 0.0, 0.026)
	tw.parallel().tween_property(block, "rim_flash", 0.0, 0.13)
	_track_slot_tween(tw)


func _shake_target_slot_if_matches(letter: String) -> void:
	for i in range(_cursor_index, mini(_current_word.length(), _slot_blocks.size())):
		if _current_word.substr(i, 1) == letter:
			_shake_slot(i, 2.5)
			return


func _track_slot_tween(tw: Tween) -> void:
	var kept: Array[Tween] = []
	for old_tw in _slot_tweens:
		if old_tw != null and old_tw.is_valid():
			kept.append(old_tw)
	kept.append(tw)
	_slot_tweens = kept


func _find_first_remaining_frozen_key() -> String:
	if _keyboard_deck == null:
		return ""
	for i in range(_cursor_index, _current_word.length()):
		var ch: String = _current_word.substr(i, 1)
		if _keyboard_deck.get_frozen_layers(ch) > 0:
			return ch
	return ""


func _update_deck_cues() -> void:
	if _keyboard_deck == null or _phase != ArenaPhase.ACTIVE:
		return
	var frozen_key: String = _find_first_remaining_frozen_key()
	var cues: Array[String] = []
	if frozen_key != "":
		_keyboard_deck.pulse_space_hint(true)
	else:
		_keyboard_deck.pulse_space_hint(false)
		if _cursor_index >= _current_word.length():
			cues.append("SPACE")
	_keyboard_deck.set_highlighted_keys(cues)


func _refresh_hint_line() -> void:
	var frozen_key: String = _find_first_remaining_frozen_key()
	if frozen_key != "" and _keyboard_deck != null:
		var layers: int = _keyboard_deck.get_frozen_layers(frozen_key)
		hint_label.text = "SHATTER: SPACE (%d)" % layers
		hint_label.add_theme_color_override("font_color", COLOR_BONE)
	elif _cursor_index >= _current_word.length() and not _current_word.is_empty():
		hint_label.text = "SEAL: SPACE"
		hint_label.add_theme_color_override("font_color", COLOR_BONE)
	elif _streak >= 2:
		hint_label.text = "STREAK x%d" % _streak
		hint_label.add_theme_color_override("font_color", COLOR_BEVEL)
	else:
		hint_label.text = ""


func _refresh_hud() -> void:
	_update_timer_label()
	score_label.text = ScoreEngine.format_commas(_total_score)
	streak_label.text = "x%d" % _streak
	streak_label.add_theme_color_override("font_color", COLOR_BONE if _streak > 0 else COLOR_BEVEL)

	var elapsed_min: float = maxf(0.05, _elapsed_sec / 60.0)
	var wpm: int = int(round((float(_correct_keys) / 5.0) / elapsed_min)) if _elapsed_sec > 0.25 else 0
	var acc: int = _compute_accuracy_pct()
	stats_label.text = "%d WPM  %d%% ACC" % [wpm, acc]


func _update_timer_label() -> void:
	var secs_total: int = maxi(0, int(ceil(_time_remaining)))
	var mins: int = int(secs_total / 60)
	var secs: int = secs_total % 60
	timer_label.text = "%02d:%02d" % [mins, secs]


func _compute_accuracy_pct() -> int:
	var total_typed: int = _correct_keys + _error_keys
	if total_typed <= 0:
		return 100
	return int(round((float(_correct_keys) / float(total_typed)) * 100.0))


func _get_beat_offset_sec() -> float:
	if _settings_store == null:
		return 0.0
	return float(_settings_store.get_beat_offset_ms()) / 1000.0


func _get_beat_phase_01() -> float:
	var adjusted: float = _beat_clock_sec - _get_beat_offset_sec()
	return fposmod(adjusted, BEAT_INTERVAL_SEC) / BEAT_INTERVAL_SEC


func _is_in_beat_window() -> bool:
	var adjusted: float = _beat_clock_sec - _get_beat_offset_sec()
	var phase_sec: float = fposmod(adjusted, BEAT_INTERVAL_SEC)
	var dist_to_beat: float = minf(phase_sec, BEAT_INTERVAL_SEC - phase_sec)
	return dist_to_beat <= BEAT_WINDOW_SEC


func _flash_beat_tag(msg: String, col: Color) -> void:
	if _beat_tag_tween != null and _beat_tag_tween.is_valid():
		_beat_tag_tween.kill()
	beat_tag_label.text = msg
	beat_tag_label.add_theme_color_override("font_color", col)
	_beat_tag_tween = create_tween()
	_beat_tag_tween.tween_interval(0.55)
	_beat_tag_tween.tween_callback(_reset_beat_tag)


func _reset_beat_tag() -> void:
	beat_tag_label.text = "100 BPM"
	beat_tag_label.add_theme_color_override("font_color", COLOR_BEVEL)


func _pulse_score_label() -> void:
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	score_label.pivot_offset = Vector2(0.0, score_label.size.y * 0.5)
	score_label.scale = Vector2(1.22, 1.22)
	_score_tween = create_tween()
	_score_tween.tween_property(score_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _trigger_imp_recoil(heavy: bool) -> void:
	if _imp_tween != null and _imp_tween.is_valid():
		_imp_tween.kill()
	if _imp_flash_tween != null and _imp_flash_tween.is_valid():
		_imp_flash_tween.kill()

	var dx: float = 4.0 if heavy else 2.0
	var dy: float = -2.0 if heavy else -1.0
	imp_portrait.position = Vector2(dx, 1.0 + dy)
	_imp_tween = create_tween()
	_imp_tween.tween_property(imp_portrait, "position", Vector2(-dx * 0.5, 2.0), 0.04)
	_imp_tween.tween_property(imp_portrait, "position", Vector2(0.0, 1.0), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if heavy and _imp_tex_inverted != null:
		imp_portrait.texture = _imp_tex_inverted
		_imp_flash_tween = create_tween()
		_imp_flash_tween.tween_interval(0.075)
		_imp_flash_tween.tween_callback(_restore_imp_texture)


func _restore_imp_texture() -> void:
	if _imp_tex_normal != null:
		imp_portrait.texture = _imp_tex_normal


func _flash_shatter_preview(on_beat: bool) -> void:
	if _cascade_tween != null and _cascade_tween.is_valid():
		_cascade_tween.kill()
	var bonus: int = ScoreEngine.SHATTER_FLAT_INK + (ScoreEngine.SHATTER_ON_BEAT_BONUS_INK if on_beat else 0)
	cascade_formula_label.text = "SHATTER! +%d" % bonus
	cascade_tags_label.text = "ON BEAT" if on_beat else ""
	cascade_detail_label.text = "FLAT INK BANKED"
	_cascade_tween = create_tween()
	_cascade_tween.tween_interval(0.95)
	_cascade_tween.tween_callback(_clear_cascade_readout)


func _start_cascade_playback(payout: ScoreEngine.WordPayout) -> void:
	if _cascade_tween != null and _cascade_tween.is_valid():
		_cascade_tween.kill()

	var tag_line: String = "  |  ".join(payout.tags)
	var detail_parts: Array[String] = []
	detail_parts.append("INK %d" % payout.letter_ink)
	if payout.flat_ink > 0:
		detail_parts.append("ICE +%d" % payout.flat_ink)
	var combo_str: String = "COMBO %d" % payout.combo
	if payout.cadence > 0:
		combo_str += "+%d" % payout.cadence
	detail_parts.append(combo_str)
	if payout.mult > 1:
		detail_parts.append("x%d" % payout.mult)
	var detail_line: String = "  ".join(detail_parts)

	var base_formula: String = "%d x %d" % [payout.total_ink, payout.total_combo]
	if payout.mult > 1:
		base_formula += " x %d" % payout.mult
	var final_formula: String = "%s = %s" % [base_formula, ScoreEngine.format_compact(payout.final_score)]

	var leap_targets: Array[String] = []
	for hk in payout.high_rune_keys:
		leap_targets.append(hk)
	if leap_targets.is_empty() and payout.shattered_count > 0 and not payout.word.is_empty():
		leap_targets.append(payout.word.substr(payout.word.length() - 1, 1))

	cascade_formula_label.text = "INK %d" % payout.total_ink
	cascade_tags_label.text = ""
	cascade_detail_label.text = payout.word
	_sound_forge.play_cascade_ping(0)

	_cascade_tween = create_tween()
	_cascade_tween.tween_interval(0.085)
	_cascade_tween.tween_callback(_cascade_step_combo.bind(base_formula, detail_line, 1))
	_cascade_tween.tween_interval(0.085)
	if payout.mult > 1 or payout.shattered_count > 0:
		_cascade_tween.tween_callback(_cascade_step_bonus.bind(base_formula, tag_line, leap_targets, 2))
		_cascade_tween.tween_interval(0.090)
	_cascade_tween.tween_callback(_cascade_step_final.bind(final_formula, tag_line, detail_line, 3 if (payout.mult > 1 or payout.shattered_count > 0) else 2))
	_cascade_tween.tween_interval(1.25)
	_cascade_tween.tween_callback(_clear_cascade_readout)


func _cascade_step_combo(formula: String, detail: String, ping_step: int) -> void:
	cascade_formula_label.text = formula
	cascade_detail_label.text = detail
	if _sound_forge != null:
		_sound_forge.play_cascade_ping(ping_step)


func _cascade_step_bonus(formula: String, tags: String, leap_keys: Array[String], ping_step: int) -> void:
	cascade_formula_label.text = formula
	cascade_tags_label.text = tags
	if _sound_forge != null:
		_sound_forge.play_cascade_ping(ping_step)
	if _keyboard_deck != null:
		for key_ch in leap_keys:
			_keyboard_deck.play_key_leap(key_ch)


func _cascade_step_final(final_text: String, tags: String, detail: String, ping_step: int) -> void:
	cascade_formula_label.text = final_text
	cascade_tags_label.text = tags
	cascade_detail_label.text = detail
	if _sound_forge != null:
		_sound_forge.play_cascade_ping(ping_step)


func _clear_cascade_readout() -> void:
	cascade_formula_label.text = ""
	cascade_tags_label.text = ""
	cascade_detail_label.text = ""


func _run_micro_hitstop(duration_sec: float) -> void:
	_hitstop_token += 1
	var my_token: int = _hitstop_token
	_hitstop_active = true
	if _imp_tween != null and _imp_tween.is_valid():
		_imp_tween.pause()
	if _cascade_tween != null and _cascade_tween.is_valid():
		_cascade_tween.pause()
	await get_tree().create_timer(duration_sec).timeout
	if my_token != _hitstop_token:
		return
	_hitstop_active = false
	if _imp_tween != null and _imp_tween.is_valid():
		_imp_tween.play()
	if _cascade_tween != null and _cascade_tween.is_valid():
		_cascade_tween.play()


func _kill_all_tweens() -> void:
	if _imp_tween != null and _imp_tween.is_valid():
		_imp_tween.kill()
	if _imp_flash_tween != null and _imp_flash_tween.is_valid():
		_imp_flash_tween.kill()
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	if _cascade_tween != null and _cascade_tween.is_valid():
		_cascade_tween.kill()
	if _beat_tag_tween != null and _beat_tag_tween.is_valid():
		_beat_tag_tween.kill()
	for tw in _slot_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_slot_tweens.clear()


func _load_word_pool() -> void:
	_bucket_short.clear()
	_bucket_mid.clear()
	_bucket_long.clear()
	_bucket_rare.clear()

	var loaded_ok: bool = false
	if FileAccess.file_exists(WORDS_PATH):
		var file: FileAccess = FileAccess.open(WORDS_PATH, FileAccess.READ)
		if file != null:
			var raw_text: String = file.get_as_text()
			file.close()
			var parsed: Variant = JSON.parse_string(raw_text)
			if parsed is Dictionary:
				var data: Dictionary = parsed as Dictionary
				_copy_word_bucket(data, "short_3_4", _bucket_short)
				_copy_word_bucket(data, "mid_5", _bucket_mid)
				_copy_word_bucket(data, "long_6_7", _bucket_long)
				_copy_word_bucket(data, "rare_rune", _bucket_rare)
				if not _bucket_short.is_empty() and not _bucket_mid.is_empty():
					loaded_ok = true

	if not loaded_ok:
		_bucket_short = FALLBACK_SHORT.duplicate()
		_bucket_mid = FALLBACK_MID.duplicate()
		_bucket_long = FALLBACK_LONG.duplicate()
		_bucket_rare = FALLBACK_RARE.duplicate()
	else:
		if _bucket_long.is_empty():
			_bucket_long = FALLBACK_LONG.duplicate()
		if _bucket_rare.is_empty():
			_bucket_rare = FALLBACK_RARE.duplicate()


func _copy_word_bucket(data: Dictionary, key: String, target: Array[String]) -> void:
	if not data.has(key):
		return
	var raw_bucket: Variant = data.get(key)
	if not (raw_bucket is Array):
		return
	var arr: Array = raw_bucket as Array
	for item in arr:
		if item is String:
			var word_str: String = (item as String).strip_edges().to_upper()
			if word_str.length() >= 3 and word_str.length() <= 7:
				target.append(word_str)


func _load_local_best_score() -> int:
	if not FileAccess.file_exists(LOCAL_BEST_PATH):
		return 0
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(LOCAL_BEST_PATH) != OK:
		return 0
	var raw_best: Variant = cfg.get_value(LOCAL_BEST_SECTION, "best_score", 0)
	if raw_best is int:
		var best_i: int = raw_best
		return maxi(0, best_i)
	if raw_best is float:
		var best_f: float = raw_best
		return maxi(0, int(round(best_f)))
	return 0


func _save_local_best(best_score: int, best_input: String) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(LOCAL_BEST_SECTION, "best_score", maxi(0, best_score))
	cfg.set_value(LOCAL_BEST_SECTION, "best_input", best_input)
	cfg.save(LOCAL_BEST_PATH)


func _on_exit_pressed() -> void:
	if _sound_forge != null:
		_sound_forge.play_ui_confirm(0.92)
	exit_to_title_requested.emit()


func _on_resume_pressed() -> void:
	resume_run()


func _on_retry_pressed() -> void:
	if not _summary_ready:
		return
	if _sound_forge != null:
		_sound_forge.play_ui_confirm(1.08)
	start_run()
