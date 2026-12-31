class_name TrialArena
extends Control

## Playable 4-round Trial Arena (Milestone 2 — Full Offline v1.0 Loop).
## Implements dual pressure (Enemy HP quota + Attack Fuse + 100 HP Vitality),
## Overkill Time, 100 BPM soft-sync SPACE beat window, 3 spells with Smart Branching,
## 3 curses under readability caps (Frostbite, positional Babel, Forbidden Thorn),
## all 8 locked v1.0 upgrades, palette evolution, auto-save/resume, and RecordsStore telemetry.

signal exit_to_title_requested
signal shake_requested(strength_px: float, duration_sec: float)
signal forge_requested
signal round_palette_changed(round_index: int)

const BEAT_INTERVAL_SEC: float = 0.6
const BEAT_WINDOW_SEC: float = 0.14
const SUMMARY_GRACE_SEC: float = 0.45
const HITSTOP_SEC: float = 0.03
const THORN_DAMAGE: int = 6
const FORGE_HEAL_AMOUNT: int = 20
const BABEL_WORD_DURATION: int = 3
const SLOT_FONT_SIZE: int = 16
const WORDS_PATH: String = "res://data/words.json"

const ALPHABET: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

const ROUND_CONFIGS: Array[Dictionary] = [
	{
		"name": "RIME IMP",
		"duration": 90.0,
		"enemy_hp": 2200,
		"fuse": 9.5,
		"damage": 8,
		"max_len": 5,
	},
	{
		"name": "BAFFLE JESTER",
		"duration": 90.0,
		"enemy_hp": 6500,
		"fuse": 8.5,
		"damage": 10,
		"max_len": 6,
	},
	{
		"name": "WARDEN OF WAX",
		"duration": 90.0,
		"enemy_hp": 15000,
		"fuse": 7.5,
		"damage": 12,
		"max_len": 7,
	},
	{
		"name": "ARCH-LECTOR",
		"duration": 120.0,
		"enemy_hp": 32000,
		"fuse": 6.5,
		"damage": 15,
		"max_len": 9,
	},
]

const FALLBACK_SHORT: Array[String] = ["ASH", "IRON", "SEAL", "BONE", "WARD", "INK", "RUNE", "BELL", "OATH", "COLD"]
const FALLBACK_MID: Array[String] = ["EMBER", "QUILL", "FORGE", "CRYPT", "VIGIL", "SIGIL", "STONE", "FROST"]
const FALLBACK_LONG: Array[String] = ["LANTERN", "CHALICE", "HAMMER", "SHATTER", "SHRINE", "BASTION"]
const FALLBACK_RARE: Array[String] = ["AXE", "HEX", "ONYX", "CRUX", "FLUX", "KNELL", "JOUST", "QUART"]
const FALLBACK_BOSS: Array[String] = ["PARCHMENT", "SCRIPTOR", "BELLTOWER", "SENTINEL", "WOODBLOCK", "CHRONICLE"]

enum ArenaPhase {
	IDLE,
	ACTIVE,
	PAUSED,
	SUMMARY,
}

@onready var status_plaque: WoodcutPanel = $ArenaVBox/StatusPlaque
@onready var exit_btn: Button = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/HeaderRow/ExitBtn
@onready var header_title: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/HeaderRow/HeaderTitle
@onready var next_round_btn: Button = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/HeaderRow/NextRoundBtn
@onready var timer_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/HeaderRow/TimerLabel
@onready var imp_portrait: TextureRect = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/ImpFrame/ImpMargin/ImpStage/ImpPortrait
@onready var score_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/ScoreRow/ScoreLabel
@onready var streak_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/ScoreRow/StreakLabel
@onready var enemy_hp_bar: WoodcutMeter = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/EnemyHpRow/EnemyHpBar
@onready var enemy_hp_value: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/EnemyHpRow/EnemyHpValue
@onready var attack_fuse_bar: WoodcutMeter = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/FuseRow/AttackFuseBar
@onready var beat_tag_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/FuseRow/BeatTagLabel
@onready var player_hp_bar: WoodcutMeter = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/VitalsRow/PlayerHpBar
@onready var player_hp_value: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/VitalsRow/PlayerHpValue
@onready var stats_label: Label = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BodyRow/MetricsVBox/VitalsRow/StatsLabel
@onready var beat_pulse_bar: BeatPulseBar = $ArenaVBox/StatusPlaque/StatusMargin/StatusVBox/BeatPulseBar

@onready var spell_thaw: CarvedBlock = $ArenaVBox/SpellRow/SpellThaw
@onready var spell_mend: CarvedBlock = $ArenaVBox/SpellRow/SpellMend
@onready var spell_gild: CarvedBlock = $ArenaVBox/SpellRow/SpellGild

@onready var stick_zone: WoodcutPanel = $ArenaVBox/StickZone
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
@onready var summary_title: Label = $SummaryCard/SummaryMargin/SummaryVBox/SummaryTitle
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
var _records_store: RecordsStore = null
var _run_state: RunState = null
var _spell_system: SpellSystem = SpellSystem.new()
var _spell_chips: Dictionary = {}

var _bucket_short: Array[String] = []
var _bucket_mid: Array[String] = []
var _bucket_long: Array[String] = []
var _bucket_rare: Array[String] = []
var _bucket_boss: Array[String] = []

var _enemy_tex_normal: ImageTexture = null
var _enemy_tex_inverted: ImageTexture = null
var _slot_style: StyleBoxEmpty = null

var _phase: int = ArenaPhase.IDLE
var _current_round: int = 1
var _enemy_max_hp: int = 2200
var _enemy_hp: int = 2200
var _fuse_duration: float = 9.5
var _fuse_elapsed: float = 0.0
var _enemy_damage: int = 8
var _overkill: bool = false
var _time_remaining: float = 90.0
var _beat_clock_sec: float = 0.0
var _last_beat_tick_idx: int = 0
var _imp_bob_time: float = 0.0
var _pulse_time: float = 0.0
var _round_transitioning: bool = false

var _current_word: String = ""
var _last_word: String = ""
var _cursor_index: int = 0
var _word_number: int = 0
var _slot_size: Vector2 = Vector2(40.0, 44.0)

# Per-word scoring & upgrade tracking.
var _word_shattered_count: int = 0
var _word_crack_count: int = 0
var _word_on_beat_cracks: int = 0
var _word_on_beat_shatters: int = 0
var _word_domino_used: bool = false
var _word_domino_bonus_ink: int = 0
var _word_blot_used: bool = false
var _blotted_slot_idx: int = -1
var _next_letter_doubled: bool = false
var _word_blot_bonus_ink: int = 0
var _word_typo_forgiven: bool = false
var _word_thorn_cleared: bool = false
var _spread_origin_keys: Dictionary = {}

var _slot_blocks: Array[CarvedBlock] = []
var _slot_labels: Array[Label] = []
var _slot_cursors: Array[ColorRect] = []
var _slot_tweens: Array[Tween] = []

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

	_spell_chips = {
		"THAW": spell_thaw,
		"MEND": spell_mend,
		"GILD": spell_gild,
	}

	_load_word_pool()

	exit_btn.pressed.connect(_on_exit_pressed)
	next_round_btn.pressed.connect(_on_next_round_pressed)
	resume_btn.pressed.connect(_on_resume_pressed)
	pause_exit_btn.pressed.connect(_on_exit_pressed)
	retry_btn.pressed.connect(_on_retry_pressed)
	title_btn.pressed.connect(_on_exit_pressed)

	spell_thaw.gui_input.connect(_on_spell_chip_gui_input.bind("THAW"))
	spell_mend.gui_input.connect(_on_spell_chip_gui_input.bind("MEND"))
	spell_gild.gui_input.connect(_on_spell_chip_gui_input.bind("GILD"))

	set_process(false)


func setup(
	deck: KeyboardDeck,
	forge: SoundForge,
	store: SettingsStore,
	records: RecordsStore
) -> void:
	_keyboard_deck = deck
	_sound_forge = forge
	_settings_store = store
	_records_store = records


func start_run(custom_seed: int = -1) -> void:
	var fresh: RunState = RunState.new()
	var input_tag: String = _keyboard_deck.get_last_input_type() if _keyboard_deck != null else "KB"
	fresh.init_new_run(custom_seed, input_tag)
	start_round(fresh, false)


func start_round(state: RunState, resuming: bool = false) -> void:
	if _keyboard_deck == null or _sound_forge == null or _settings_store == null or state == null:
		return

	_run_state = state
	_kill_all_tweens()
	_spell_system.reset_branch()
	_keyboard_deck.clear_all_frozen_keys()
	_keyboard_deck.clear_all_thorns()
	_keyboard_deck.set_highlighted_keys([])
	_keyboard_deck.pulse_space_hint(false)
	_keyboard_deck.set_input_enabled(true)
	_sound_forge.reset_word_pitch()

	_current_round = clampi(_run_state.current_round, 1, 4)
	_run_state.current_round = _current_round
	_run_state.phase = "ROUND"

	var cfg: Dictionary = _get_round_config(_current_round)
	var base_duration: float = float(cfg.get("duration", 90.0))
	_enemy_max_hp = int(cfg.get("enemy_hp", 2200))
	_fuse_duration = float(cfg.get("fuse", 9.5))
	_enemy_damage = int(cfg.get("damage", 8))

	if resuming and _run_state.round_time_remaining > 0.0:
		_time_remaining = minf(base_duration, _run_state.round_time_remaining)
		if _run_state.enemy_hp_remaining >= 0:
			_enemy_hp = clampi(_run_state.enemy_hp_remaining, 0, _enemy_max_hp)
		else:
			_enemy_hp = _enemy_max_hp
		_overkill = _run_state.round_overkill or (_enemy_hp <= 0)
		_word_number = maxi(0, _run_state.round_word_number)
	else:
		_time_remaining = base_duration
		_enemy_hp = _enemy_max_hp
		_overkill = false
		_word_number = 0
		_run_state.round_time_remaining = _time_remaining
		_run_state.enemy_hp_remaining = _enemy_hp
		_run_state.round_overkill = false
		_run_state.round_word_number = 0

	_fuse_elapsed = 0.0
	_beat_clock_sec = 0.0
	_last_beat_tick_idx = 0
	_imp_bob_time = 0.0
	_pulse_time = 0.0
	_last_word = ""
	_overlay_typed = ""
	_summary_ready = false
	_summary_grace_remaining = 0.0
	_hitstop_active = false
	_round_transitioning = false
	_phase = ArenaPhase.ACTIVE

	pause_card.visible = false
	summary_card.visible = false
	next_round_btn.visible = _overkill

	_apply_round_palette_and_bust()
	_keyboard_deck.set_branded_keys(_run_state.key_brands)
	if _run_state.babel_active and _run_state.babel_map.size() == 26:
		_keyboard_deck.apply_babel_scramble(_run_state.babel_map, false)
	else:
		_run_state.babel_active = false
		_run_state.babel_words_left = 0
		_run_state.babel_map.clear()
		_keyboard_deck.clear_babel(false)

	score_label.scale = Vector2.ONE
	beat_tag_label.text = "100 BPM"
	beat_tag_label.add_theme_color_override("font_color", PaletteManager.BEVEL)

	_clear_cascade_readout()
	_refresh_hud()
	_refresh_spell_chips()
	_load_next_word()
	sync_state_for_save()
	set_process(true)


func stop_run() -> void:
	_phase = ArenaPhase.IDLE
	_hitstop_active = false
	_round_transitioning = false
	_spell_system.reset_branch()
	_kill_all_tweens()
	pause_card.visible = false
	summary_card.visible = false
	next_round_btn.visible = false
	_clear_word_slots()
	if _keyboard_deck != null:
		_keyboard_deck.reset_all_visuals()
	beat_pulse_bar.set_beat_phase(0.0, false)
	set_process(false)


func sync_state_for_save() -> void:
	if _run_state == null or (_phase != ArenaPhase.ACTIVE and _phase != ArenaPhase.PAUSED):
		return
	_run_state.current_round = _current_round
	_run_state.phase = "ROUND"
	_run_state.round_time_remaining = maxf(0.0, _time_remaining)
	_run_state.enemy_hp_remaining = maxi(0, _enemy_hp)
	_run_state.round_overkill = _overkill
	_run_state.round_word_number = maxi(0, _word_number)
	if _keyboard_deck != null:
		_run_state.input_type = _keyboard_deck.get_last_input_type()
	_run_state.save_to_disk()


func pause_run() -> void:
	if _phase != ArenaPhase.ACTIVE:
		return
	_phase = ArenaPhase.PAUSED
	_overlay_typed = ""
	pause_typed_label.text = ""
	pause_card.visible = true
	sync_state_for_save()
	if _keyboard_deck != null:
		_keyboard_deck.release_all_keys()
		_keyboard_deck.pulse_space_hint(false)
		# Temporarily restore QWERTY on Pause so GO and BACK type cleanly.
		if _keyboard_deck.is_babel_active():
			_keyboard_deck.clear_babel(false)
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
	if _keyboard_deck != null and _run_state != null and _run_state.babel_active and _run_state.babel_map.size() == 26:
		_keyboard_deck.apply_babel_scramble(_run_state.babel_map, false)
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


func get_run_state() -> RunState:
	return _run_state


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

	if _phase != ArenaPhase.ACTIVE or _run_state == null or _round_transitioning:
		return

	_time_remaining = maxf(0.0, _time_remaining - delta)
	_run_state.elapsed_sec += delta
	_beat_clock_sec += delta
	_imp_bob_time += delta
	_pulse_time += delta

	# Gentle idle woodcut bob on enemy portrait when not recoiling.
	if not _hitstop_active and (_imp_tween == null or not _imp_tween.is_valid()):
		var bob_y: float = round(sin(_imp_bob_time * 3.1))
		imp_portrait.position = Vector2(0.0, bob_y)

	# Pulse active composing-stick block & cursor bar.
	var pulse_wave: float = 0.5 + 0.5 * sin(_pulse_time * 6.0)
	if not _spell_system.is_branching() and _cursor_index >= 0 and _cursor_index < _slot_blocks.size():
		var target_block: CarvedBlock = _slot_blocks[_cursor_index]
		if is_instance_valid(target_block):
			target_block.pulse_glow = pulse_wave
		var target_cursor: ColorRect = _slot_cursors[_cursor_index]
		if is_instance_valid(target_cursor):
			target_cursor.modulate = Color(1.0, 1.0, 1.0, 0.35 + 0.65 * pulse_wave)

	# Update 100 BPM beat clock & streak-layered percussion tick.
	var offset_sec: float = _get_beat_offset_sec()
	var adjusted_clock: float = _beat_clock_sec - offset_sec
	var phase_01: float = fposmod(adjusted_clock, BEAT_INTERVAL_SEC) / BEAT_INTERVAL_SEC
	beat_pulse_bar.set_beat_phase(phase_01, true)

	if adjusted_clock >= 0.0:
		var beat_idx: int = int(floor(adjusted_clock / BEAT_INTERVAL_SEC))
		if beat_idx > _last_beat_tick_idx:
			_last_beat_tick_idx = beat_idx
			if _sound_forge != null:
				_sound_forge.play_beat_tick_streak(_run_state.current_streak)

	# Dual pressure: enemy attack fuse ticks only while Enemy HP > 0.
	if not _overkill:
		_fuse_elapsed += delta
		if _fuse_elapsed >= _fuse_duration:
			_fuse_elapsed = 0.0
			_apply_player_damage(_enemy_damage, "ENEMY STRIKE")
			if _phase != ArenaPhase.ACTIVE:
				return
		_refresh_meters()

	_update_timer_label()
	if _time_remaining <= 0.0:
		_on_sandglass_expired()


func handle_key_pressed(key_id: String) -> void:
	if _keyboard_deck == null or _sound_forge == null:
		return

	if _phase == ArenaPhase.PAUSED:
		_handle_pause_key(key_id)
		return
	if _phase == ArenaPhase.SUMMARY:
		_handle_summary_key(key_id)
		return
	if _phase != ArenaPhase.ACTIVE or _run_state == null or _round_transitioning:
		return

	_run_state.input_type = _keyboard_deck.get_last_input_type()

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

	# Forbidden Thorn hazard: tapping a thorned key damages Vitality HP and never advances cursor.
	if _keyboard_deck.is_thorn_key(letter):
		_sound_forge.play_thorn_sting()
		_keyboard_deck.play_thorn_sting(letter)
		_apply_player_damage(THORN_DAMAGE, "THORN STING")
		return

	# Word-Boundary Smart Branching: continue active spell preview if started.
	if _spell_system.is_branching():
		var branch_res: String = _spell_system.advance_branch(letter)
		if branch_res == "MATCH" or branch_res == "COMPLETE":
			_sound_forge.play_type_click(_spell_system.typed_prefix.length() - 1)
			_refresh_word_slots()
			_update_deck_cues()
			_refresh_hint_line()
			return
		# Cancelled by non-matching key: restore normal word slots and process key against word start.
		_rebuild_word_slots()
		_refresh_word_slots()
		_update_deck_cues()

	# Start Smart Branching only right after SPACE (_cursor_index == 0).
	if _cursor_index == 0 and _spell_system.try_start_branch(letter, _run_state):
		_sound_forge.play_type_click(0)
		_refresh_word_slots()
		_update_deck_cues()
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
		_run_state.correct_keys += 1
		_sound_forge.play_type_click(matched_idx)

		# Blotting Stone bonus doubles the next typed letter's Ink value.
		if _next_letter_doubled:
			_word_blot_bonus_ink += ScoreEngine.letter_ink_value(letter)
			_next_letter_doubled = false

		# Domino Stamp triggers left & right physical QWERTY neighbor Ink ripple once per word.
		if (
			not _word_domino_used
			and _run_state.has_upgrade("domino_stamp")
			and _run_state.get_brand_for_letter(letter) == "domino_stamp"
		):
			_word_domino_used = true
			var nbs: Array[String] = _keyboard_deck.get_row_neighbor_letters(letter)
			var nb_ink: int = 0
			for nb_ch in nbs:
				nb_ink += ScoreEngine.letter_ink_value(nb_ch)
			_word_domino_bonus_ink += nb_ink
			_keyboard_deck.play_ripple_neighbors(letter)

		# Tethered Twin: instant visual leap on the linked rare rune keycap when vowel is typed.
		if _run_state.has_upgrade("tethered_twin") and _run_state.tether_pairs.has(letter):
			_keyboard_deck.play_key_leap(str(_run_state.tether_pairs[letter]))

		_slam_slot(matched_idx)
		_refresh_word_slots()
		_refresh_hud()
		_update_deck_cues()
		_refresh_hint_line()
	else:
		_run_state.error_keys += 1
		# Spill the Ink: first typo per word becomes a Splatter (keeps streak + cleans nearby curse).
		if _run_state.has_upgrade("spill_the_ink") and not _word_typo_forgiven:
			_word_typo_forgiven = true
			var cleaned_desc: String = _clean_nearest_curse()
			_sound_forge.play_ui_confirm(1.22)
			_shake_slot(_cursor_index, 2.2)
			shake_requested.emit(1.6, 0.08)
			_flash_beat_tag(cleaned_desc, PaletteManager.relic_color(_current_round))
			_refresh_word_slots()
			_update_deck_cues()
			_refresh_hud()
			_refresh_hint_line()
		else:
			_run_state.current_streak = 0
			_sound_forge.play_typo_scrape()
			_shake_slot(_cursor_index, 3.0)
			shake_requested.emit(1.8, 0.08)
			_refresh_hud()
			_refresh_hint_line()


func _handle_active_backspace() -> void:
	if _spell_system.is_branching():
		_spell_system.backspace_branch()
		_sound_forge.play_backspace_tick()
		_sound_forge.reset_word_pitch()
		if not _spell_system.is_branching():
			_rebuild_word_slots()
		_refresh_word_slots()
		_update_deck_cues()
		_refresh_hint_line()
		return

	if _cursor_index <= 0:
		_sound_forge.play_dull_tink()
		return

	# Blotting Stone: sacrifices last typed letter once per word to double the next letter's Ink.
	if (
		_run_state.has_upgrade("blotting_stone")
		and not _word_blot_used
		and _cursor_index < _current_word.length()
		and _blotted_slot_idx != (_cursor_index - 1)
	):
		_word_blot_used = true
		_blotted_slot_idx = _cursor_index - 1
		_next_letter_doubled = true
		_sound_forge.play_backspace_tick()
		_shake_slot(_blotted_slot_idx, 2.5)
		_flash_beat_tag("BLOT x2", PaletteManager.relic_color(_current_round))
		_refresh_word_slots()
		_refresh_hint_line()
		return

	_cursor_index -= 1
	_sound_forge.play_backspace_tick()
	_sound_forge.reset_word_pitch()
	_refresh_word_slots()
	_update_deck_cues()
	_refresh_hint_line()


func _handle_active_space() -> void:
	# Priority 0: cast completed Smart Branching spell.
	if _spell_system.can_cast_branch():
		var cast_name: String = _spell_system.active_spell
		_spell_system.reset_branch()
		_cast_spell(cast_name)
		return

	if _spell_system.is_branching():
		_spell_system.reset_branch()
		_sound_forge.play_dull_tink()
		_rebuild_word_slots()
		_refresh_word_slots()
		_update_deck_cues()
		_refresh_hint_line()
		return

	# Priority 1: crack the first remaining frozen key in the word (or leftover spread ice at word end).
	var frozen_key: String = _find_first_crackable_frozen_key()
	if frozen_key != "":
		var cur_layers: int = _keyboard_deck.get_frozen_layers(frozen_key)
		var next_layers: int = maxi(0, cur_layers - 1)
		var is_shatter: bool = (next_layers <= 0)
		var on_beat: bool = _is_in_beat_window()

		_word_crack_count += 1
		_keyboard_deck.play_frost_crack(frozen_key, next_layers, is_shatter)
		beat_pulse_bar.trigger_hit_flash(on_beat)

		if on_beat:
			_word_on_beat_cracks += 1
			_run_state.on_beat_count += 1
			_flash_beat_tag("ON BEAT", PaletteManager.relic_color(_current_round))

		if is_shatter:
			_run_state.shatters += 1
			_word_shattered_count += 1
			if on_beat:
				_word_on_beat_shatters += 1
			_sound_forge.play_ice_shatter()
			_run_micro_hitstop(HITSTOP_SEC)
			shake_requested.emit(4.2, 0.14)
			_trigger_imp_recoil(true)
			_flash_shatter_preview(on_beat)
			# Hoarfrost Spill spreads 1-layer Frostbite to up to 2 unfrozen neighbors (non-recursive).
			if _run_state.has_upgrade("hoarfrost_spill") and not _spread_origin_keys.has(frozen_key):
				_spread_origin_keys[frozen_key] = true
				_spread_hoarfrost_from(frozen_key)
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
	_run_state.current_streak += 1
	if _run_state.current_streak > _run_state.peak_streak:
		_run_state.peak_streak = _run_state.current_streak
	_run_state.words_sealed += 1
	if on_beat:
		_run_state.on_beat_count += 1

	# Oath Key: sealing an on-beat word containing the branded letter adds +0.1x permanently.
	if on_beat and _run_state.has_upgrade("oath_key"):
		var seen_oath: Dictionary = {}
		for i in range(_current_word.length()):
			var ch: String = _current_word.substr(i, 1)
			if not seen_oath.has(ch) and _run_state.oath_mults_x100.has(ch):
				seen_oath[ch] = true
				_run_state.add_oath_bonus_x100(ch, 10)

	var gild_on: bool = _run_state.gild_words_left > 0
	var eval_inp: ScoreEngine.WordEvalInput = ScoreEngine.WordEvalInput.new()
	eval_inp.word = _current_word
	eval_inp.next_streak = _run_state.current_streak
	eval_inp.sealed_on_beat = on_beat
	eval_inp.shattered_count = _word_shattered_count
	eval_inp.crack_count = _word_crack_count
	eval_inp.on_beat_cracks = _word_on_beat_cracks
	eval_inp.on_beat_shatters = _word_on_beat_shatters
	eval_inp.domino_bonus_ink = _word_domino_bonus_ink
	eval_inp.blot_bonus_ink = _word_blot_bonus_ink
	eval_inp.thorn_cleared = _word_thorn_cleared
	eval_inp.babel_active = _run_state.babel_active
	eval_inp.gild_active = gild_on
	eval_inp.owned_upgrades = _run_state.owned_upgrades
	eval_inp.key_brands = _run_state.key_brands
	eval_inp.tether_pairs = _run_state.tether_pairs
	eval_inp.oath_mults_x100 = _run_state.oath_mults_x100

	var payout: ScoreEngine.WordPayout = ScoreEngine.apply_upgrades_to_word(eval_inp)
	_run_state.total_score = clampi(_run_state.total_score + payout.final_score, 0, ScoreEngine.MAX_SCORE)

	# Update rolling peak WPM once past initial 5s warmup.
	if _run_state.elapsed_sec >= 5.0:
		var cur_wpm: float = (float(_run_state.correct_keys) / 5.0) / (_run_state.elapsed_sec / 60.0)
		if cur_wpm > _run_state.peak_wpm:
			_run_state.peak_wpm = cur_wpm

	# Damage Enemy HP quota & knock back attack fuse.
	var entered_overkill: bool = false
	if not _overkill:
		_enemy_hp = maxi(0, _enemy_hp - payout.final_score)
		_fuse_elapsed = maxf(0.0, _fuse_elapsed - _fuse_duration * 0.45)
		if _enemy_hp <= 0:
			_overkill = true
			_fuse_elapsed = 0.0
			entered_overkill = true
			next_round_btn.visible = true

	# Spell charge progression & GILD / Babel counters.
	if gild_on:
		_run_state.gild_words_left = maxi(0, _run_state.gild_words_left - 1)
	var gained_spell: String = SpellSystem.add_clean_word_charge(_run_state)

	if _run_state.babel_active:
		_run_state.babel_words_left = maxi(0, _run_state.babel_words_left - 1)
		if _run_state.babel_words_left <= 0:
			_run_state.babel_active = false
			_run_state.babel_map.clear()
			_keyboard_deck.clear_babel(true)

	_sound_forge.play_space_thock()
	beat_pulse_bar.trigger_hit_flash(on_beat)
	if entered_overkill:
		_sound_forge.play_seal_chord()
		_flash_beat_tag("OVERKILL!", PaletteManager.relic_color(_current_round))
	elif gained_spell != "":
		_flash_beat_tag("+%s" % gained_spell, PaletteManager.relic_color(_current_round))
	elif on_beat:
		_sound_forge.play_seal_chord()
		_run_micro_hitstop(HITSTOP_SEC)
		_flash_beat_tag("ON BEAT", PaletteManager.relic_color(_current_round))

	var mult_boost: float = float(maxi(0, payout.mult_x100 - 100)) / 100.0
	if on_beat:
		shake_requested.emit(clampf(4.2 + mult_boost * 1.1, 4.2, 6.8), 0.16)
	else:
		shake_requested.emit(clampf(2.4 + mult_boost * 0.6, 2.4, 4.4), 0.10)

	_trigger_imp_recoil(true)
	_refresh_hud()
	_refresh_spell_chips()
	_pulse_score_label()
	_start_cascade_playback(payout)

	_load_next_word()
	sync_state_for_save()


func _cast_spell(spell_id: String) -> void:
	if _run_state == null or _keyboard_deck == null or _phase != ArenaPhase.ACTIVE:
		return
	var upper: String = spell_id.to_upper()
	var charges: int = _run_state.get_spell_charges(upper)
	if charges <= 0:
		_sound_forge.play_dull_tink()
		return

	_run_state.set_spell_charges(upper, charges - 1)
	_sound_forge.play_spell_cast()
	shake_requested.emit(3.6, 0.14)

	if upper == "THAW":
		var frozen_list: Array[String] = _keyboard_deck.get_all_frozen_letters()
		var on_beat: bool = _is_in_beat_window()
		if not frozen_list.is_empty():
			_sound_forge.play_ice_shatter()
		for lk in frozen_list:
			_keyboard_deck.play_frost_crack(lk, 0, true)
			_run_state.shatters += 1
			_word_shattered_count += 1
			if on_beat:
				_word_on_beat_shatters += 1
		_keyboard_deck.pulse_space_hint(false)
		_flash_beat_tag("THAW!", PaletteManager.BONE)
	elif upper == "MEND":
		_run_state.babel_active = false
		_run_state.babel_words_left = 0
		_run_state.babel_map.clear()
		_keyboard_deck.clear_babel(true)
		_keyboard_deck.clear_all_thorns()
		_run_state.player_hp = mini(RunState.MAX_HP, _run_state.player_hp + SpellSystem.MEND_HEAL_AMOUNT)
		_flash_beat_tag("MEND +%d" % SpellSystem.MEND_HEAL_AMOUNT, PaletteManager.relic_color(_current_round))
	elif upper == "GILD":
		_run_state.gild_words_left = SpellSystem.GILD_WORD_COUNT
		_flash_beat_tag("GILD x3!", PaletteManager.relic_color(_current_round))

	_rebuild_word_slots()
	_refresh_word_slots()
	_refresh_hud()
	_refresh_spell_chips()
	_update_deck_cues()
	_refresh_hint_line()
	sync_state_for_save()


func _apply_player_damage(dmg: int, reason_tag: String) -> void:
	if _run_state == null or _phase != ArenaPhase.ACTIVE:
		return
	_run_state.player_hp = maxi(0, _run_state.player_hp - maxi(1, dmg))
	if reason_tag == "ENEMY STRIKE":
		_sound_forge.play_enemy_hit()
	shake_requested.emit(5.2, 0.18)
	_flash_beat_tag("%s -%d" % [reason_tag, dmg], PaletteManager.danger_color(_current_round))
	_refresh_hud()
	sync_state_for_save()

	if _run_state.player_hp <= 0:
		_finish_run(false, "TRIAL FALLEN")


func _on_sandglass_expired() -> void:
	if _round_transitioning:
		return
	if _enemy_hp > 0:
		_finish_run(false, "TIME EXPIRED")
	else:
		_complete_cleared_round()


func _on_next_round_pressed() -> void:
	if _phase != ArenaPhase.ACTIVE or not _overkill or _round_transitioning:
		return
	if _sound_forge != null:
		_sound_forge.play_space_thock()
		_sound_forge.play_seal_chord()
	_complete_cleared_round()


func _complete_cleared_round() -> void:
	if _round_transitioning or _run_state == null:
		return
	_round_transitioning = true

	if _current_round >= 4:
		_finish_run(true, "VICTORY!")
		return

	# Rounds 1-3 cleared: heal +20 HP (cap 100), clear active curses, save at FORGE.
	var prev_hp: int = _run_state.player_hp
	_run_state.player_hp = mini(RunState.MAX_HP, _run_state.player_hp + FORGE_HEAL_AMOUNT)
	_run_state.last_forge_healed = _run_state.player_hp - prev_hp
	_run_state.babel_active = false
	_run_state.babel_words_left = 0
	_run_state.babel_map.clear()
	_run_state.current_round = _current_round + 1
	_run_state.phase = "FORGE"
	_run_state.forge_offers.clear()
	_run_state.reset_mid_round_fields()
	_run_state.save_to_disk()

	if _keyboard_deck != null:
		_keyboard_deck.clear_all_frozen_keys()
		_keyboard_deck.clear_all_thorns()
		_keyboard_deck.clear_babel(false)
		_keyboard_deck.set_highlighted_keys([])
		_keyboard_deck.pulse_space_hint(false)
	if _sound_forge != null:
		_sound_forge.play_round_end()
	set_process(false)
	forge_requested.emit()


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


func _finish_run(victory: bool, title_text: String) -> void:
	_phase = ArenaPhase.SUMMARY
	_round_transitioning = false
	_summary_ready = false
	_summary_grace_remaining = SUMMARY_GRACE_SEC
	_overlay_typed = ""
	summary_typed_label.text = ""
	retry_btn.disabled = true
	title_btn.disabled = true
	next_round_btn.visible = false
	_spell_system.reset_branch()

	_update_timer_label()
	beat_pulse_bar.set_beat_phase(0.0, false)
	if _keyboard_deck != null:
		_keyboard_deck.clear_all_frozen_keys()
		_keyboard_deck.clear_all_thorns()
		_keyboard_deck.clear_babel(false)
		_keyboard_deck.set_highlighted_keys([])
		_keyboard_deck.release_all_keys()
	if _sound_forge != null:
		if victory:
			_sound_forge.play_victory_chord()
		else:
			_sound_forge.play_defeat_toll()

	# Clear active mid-run save on run end so LOAD dims cleanly.
	RunState.delete_save()

	var total_score: int = _run_state.total_score if _run_state != null else 0
	var correct_k: int = _run_state.correct_keys if _run_state != null else 0
	var error_k: int = _run_state.error_keys if _run_state != null else 0
	var elapsed_val: float = maxf(0.1, _run_state.elapsed_sec if _run_state != null else 0.1)
	var avg_wpm: float = (float(correct_k) / 5.0) / (elapsed_val / 60.0)
	var peak_wpm_val: float = maxf(avg_wpm, _run_state.peak_wpm if _run_state != null else 0.0)
	var acc_pct: int = _compute_accuracy_pct()
	var input_tag: String = _run_state.input_type if _run_state != null else (_keyboard_deck.get_last_input_type() if _keyboard_deck != null else "KB")

	var best_score: int = total_score
	var is_new_record: bool = false
	var rank_val: int = 0
	if _records_store != null:
		var rec_entry: Dictionary = {
			"total_score": total_score,
			"round_reached": _current_round,
			"victory": victory,
			"seed": _run_state.run_seed if _run_state != null else 0,
			"elapsed_sec": elapsed_val,
			"keystrokes": correct_k + error_k,
			"correct_keys": correct_k,
			"error_keys": error_k,
			"words_sealed": _run_state.words_sealed if _run_state != null else 0,
			"shatters": _run_state.shatters if _run_state != null else 0,
			"on_beat_count": _run_state.on_beat_count if _run_state != null else 0,
			"peak_streak": _run_state.peak_streak if _run_state != null else 0,
			"peak_wpm": peak_wpm_val,
			"avg_wpm": avg_wpm,
			"accuracy_pct": acc_pct,
			"input_type": input_tag,
			"rules_ver": RunState.RULES_VER,
			"timestamp_unix": int(floor(Time.get_unix_time_from_system())),
		}
		var outcome: Dictionary = _records_store.record_run(rec_entry)
		is_new_record = bool(outcome.get("is_new_best", false))
		best_score = int(outcome.get("best_score", total_score))
		rank_val = int(outcome.get("rank", 0))

	summary_title.text = title_text
	summary_title.add_theme_color_override(
		"font_color",
		PaletteManager.relic_color(_current_round) if victory else (PaletteManager.danger_color(_current_round) if not victory and _current_round >= 2 else PaletteManager.BONE)
	)
	summary_score_label.text = ScoreEngine.format_commas(total_score)

	if is_new_record:
		summary_record_label.text = "NEW RECORD! (#1)"
		summary_record_label.add_theme_color_override("font_color", PaletteManager.relic_color(3 if victory else _current_round))
	elif rank_val > 0:
		summary_record_label.text = "ROUND %d · RANK #%d" % [_current_round, rank_val]
		summary_record_label.add_theme_color_override("font_color", PaletteManager.BEVEL)
	else:
		summary_record_label.text = "ROUND %d · FINAL SCORE" % _current_round
		summary_record_label.add_theme_color_override("font_color", PaletteManager.BEVEL)

	sum_words_val.text = str(_run_state.words_sealed if _run_state != null else 0)
	sum_shatters_val.text = str(_run_state.shatters if _run_state != null else 0)
	sum_on_beat_val.text = str(_run_state.on_beat_count if _run_state != null else 0)
	sum_streak_val.text = str(_run_state.peak_streak if _run_state != null else 0)
	sum_wpm_val.text = "%d" % int(round(avg_wpm))
	sum_acc_val.text = "%d%%" % acc_pct
	sum_input_val.text = input_tag
	sum_best_val.text = ScoreEngine.format_commas(best_score)

	summary_card.visible = true


func _load_next_word() -> void:
	_word_number += 1
	_cursor_index = 0
	_word_shattered_count = 0
	_word_crack_count = 0
	_word_on_beat_cracks = 0
	_word_on_beat_shatters = 0
	_word_domino_used = false
	_word_domino_bonus_ink = 0
	_word_blot_used = false
	_blotted_slot_idx = -1
	_next_letter_doubled = false
	_word_blot_bonus_ink = 0
	_word_typo_forgiven = false
	_word_thorn_cleared = false
	_spread_origin_keys.clear()
	_spell_system.reset_branch()

	if _keyboard_deck != null:
		_keyboard_deck.clear_all_frozen_keys()
		_keyboard_deck.clear_all_thorns()
	if _sound_forge != null:
		_sound_forge.reset_word_pitch()

	_current_word = _pick_next_word()
	_last_word = _current_word
	_refresh_word_index_label()

	_spawn_round_curses()
	_rebuild_word_slots()
	_refresh_word_slots()
	_update_deck_cues()
	_refresh_hint_line()


func _spawn_round_curses() -> void:
	if _run_state == null or _keyboard_deck == null:
		return

	var curse_rng: RandomNumberGenerator = _run_state.curse_rng

	# 1. Babel curse (Round 2+, periodic full 26-key derangement, max 2 global curses).
	if _current_round >= 2 and not _run_state.babel_active and _word_number >= 4 and (_word_number % 4 == 0):
		var trigger_chance: float = 0.55 if _current_round == 2 else (0.70 if _current_round == 3 else 0.85)
		if curse_rng.randf() < trigger_chance:
			# Respect cap of 2 global curses cleanly by clearing temp hazards before firing Babel.
			_keyboard_deck.clear_all_frozen_keys()
			_keyboard_deck.clear_all_thorns()
			var b_map: Dictionary = _generate_babel_derangement(curse_rng)
			_run_state.babel_active = true
			_run_state.babel_words_left = BABEL_WORD_DURATION
			_run_state.babel_map = b_map
			_keyboard_deck.apply_babel_scramble(b_map, true)
			_sound_forge.play_babel_horn()
			_flash_beat_tag("BABEL!", PaletteManager.danger_color(_current_round))

	# 2. Frostbite curse (Round 1 Word 3 guaranteed 2-layer; all rounds under global cap).
	var should_freeze: bool = false
	var layers: int = 2
	if _current_round == 1 and _word_number == 3:
		should_freeze = true
		layers = 2
	elif _word_number >= 4 or _current_round >= 2:
		var freeze_chance: float = 0.55 if _current_round == 1 else (0.50 if _current_round == 2 else 0.65)
		if curse_rng.randf() < freeze_chance:
			should_freeze = true
			if (_current_round >= 3 or _time_remaining < 45.0) and curse_rng.randf() < 0.38:
				layers = 3
			else:
				layers = 2

	if should_freeze and _active_global_curse_count() < 2 and _current_word.length() >= 1:
		var pick_idx: int = 0
		if _current_round == 1 and _word_number == 3 and _current_word.length() > 1:
			pick_idx = curse_rng.randi_range(1, _current_word.length() - 1)
		else:
			pick_idx = curse_rng.randi_range(0, _current_word.length() - 1)
		var freeze_ch: String = _current_word.substr(pick_idx, 1)
		_keyboard_deck.set_frozen_key(freeze_ch, layers)

	# 3. Forbidden Thorn curse (Round 2+, strictly NOT in _current_word, NOT frozen, cap 2 global).
	if _current_round >= 2 and _active_global_curse_count() < 2:
		var thorn_chance: float = 0.50 if _current_round == 2 else (0.65 if _current_round == 3 else 0.78)
		if curse_rng.randf() < thorn_chance:
			var thorn_count: int = 1 if _current_round == 2 else curse_rng.randi_range(1, 2)
			_place_forbidden_thorns(curse_rng, thorn_count)


func _place_forbidden_thorns(rng: RandomNumberGenerator, count: int) -> void:
	var word_set: Dictionary = {}
	for i in range(_current_word.length()):
		word_set[_current_word.substr(i, 1)] = true

	var preferred: Array[String] = []
	var fallback: Array[String] = []
	var seen: Dictionary = {}

	# Prefer physical row neighbors of letters in the current word so hazards feel tense yet fair.
	for i in range(_current_word.length()):
		var ch: String = _current_word.substr(i, 1)
		var nbs: Array[String] = _keyboard_deck.get_row_neighbor_letters(ch)
		for nb in nbs:
			if not seen.has(nb) and not word_set.has(nb) and not _keyboard_deck.has_any_curse(nb):
				seen[nb] = true
				preferred.append(nb)

	for i in range(ALPHABET.length()):
		var ch: String = ALPHABET.substr(i, 1)
		if not seen.has(ch) and not word_set.has(ch) and not _keyboard_deck.has_any_curse(ch):
			fallback.append(ch)

	var placed: int = 0
	while placed < count:
		var pick_ch: String = ""
		if not preferred.is_empty():
			var idx: int = rng.randi_range(0, preferred.size() - 1)
			pick_ch = preferred[idx]
			preferred.remove_at(idx)
		elif not fallback.is_empty():
			var idx2: int = rng.randi_range(0, fallback.size() - 1)
			pick_ch = fallback[idx2]
			fallback.remove_at(idx2)
		else:
			break
		_keyboard_deck.set_thorn_key(pick_ch, true)
		placed += 1


func _spread_hoarfrost_from(source_letter: String) -> void:
	if _keyboard_deck == null:
		return
	var nbs: Array[String] = _keyboard_deck.get_row_neighbor_letters(source_letter)
	var spread_count: int = 0
	for nb in nbs:
		if spread_count >= 2:
			break
		if not _keyboard_deck.has_any_curse(nb):
			# Adding frost only increases global count if no frost is currently active.
			if not _keyboard_deck.has_any_frozen_key() and _active_global_curse_count() >= 2:
				break
			_keyboard_deck.set_frozen_key(nb, 1)
			_spread_origin_keys[nb] = true
			spread_count += 1


func _clean_nearest_curse() -> String:
	if _keyboard_deck == null:
		return "SPLATTER!"
	var thorns: Array[String] = _keyboard_deck.get_all_thorn_letters()
	if not thorns.is_empty():
		var target_thorn: String = thorns[0]
		_keyboard_deck.set_thorn_key(target_thorn, false)
		_word_thorn_cleared = true
		return "THORN CLEAR"
	var frozens: Array[String] = _keyboard_deck.get_all_frozen_letters()
	if not frozens.is_empty():
		var target_ice: String = frozens[0]
		var rem: int = maxi(0, _keyboard_deck.get_frozen_layers(target_ice) - 1)
		_keyboard_deck.play_frost_crack(target_ice, rem, rem == 0)
		return "ICE CRACKED"
	return "SPLATTER!"


func _active_global_curse_count() -> int:
	var count: int = 0
	if _keyboard_deck != null and _keyboard_deck.has_any_frozen_key():
		count += 1
	if _run_state != null and _run_state.babel_active:
		count += 1
	if _keyboard_deck != null and _keyboard_deck.has_any_thorn_key():
		count += 1
	return count


func _generate_babel_derangement(rng: RandomNumberGenerator) -> Dictionary:
	# Sattolo's algorithm: guaranteed full 26-key derangement (zero fixed points).
	var letters: Array[String] = []
	for i in range(ALPHABET.length()):
		letters.append(ALPHABET.substr(i, 1))
	for i in range(letters.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i - 1)
		var tmp: String = letters[i]
		letters[i] = letters[j]
		letters[j] = tmp
	var mapping: Dictionary = {}
	for i in range(ALPHABET.length()):
		mapping[ALPHABET.substr(i, 1)] = letters[i]
	return mapping


func _pick_next_word() -> String:
	var rng: RandomNumberGenerator = _run_state.word_rng if _run_state != null else RandomNumberGenerator.new()
	var forbidden_starts: Array[String] = SpellSystem.get_charged_opening_letters(_run_state)

	var pool: Array[String] = _bucket_short
	var roll: float = rng.randf()
	if _current_round == 1:
		if _word_number <= 2:
			pool = _bucket_short
		elif roll < 0.55:
			pool = _bucket_short
		else:
			pool = _bucket_mid
	elif _current_round == 2:
		if roll < 0.35:
			pool = _bucket_short
		elif roll < 0.72:
			pool = _bucket_mid
		elif roll < 0.88:
			pool = _bucket_long
		else:
			pool = _bucket_rare
	elif _current_round == 3:
		if roll < 0.18:
			pool = _bucket_short
		elif roll < 0.52:
			pool = _bucket_mid
		elif roll < 0.82:
			pool = _bucket_long
		else:
			pool = _bucket_rare
	else:
		# Round 4 Boss: pulls from mid, long, rare, and boss_8_9!
		if roll < 0.24:
			pool = _bucket_mid
		elif roll < 0.50:
			pool = _bucket_long
		elif roll < 0.66:
			pool = _bucket_rare
		else:
			pool = _bucket_boss

	if pool.is_empty():
		pool = FALLBACK_SHORT

	var candidate: String = pool[rng.randi_range(0, pool.size() - 1)]
	for _attempt in range(16):
		var starts_blocked: bool = (not candidate.is_empty()) and forbidden_starts.has(candidate.substr(0, 1))
		if candidate != _last_word and not starts_blocked:
			break
		candidate = pool[rng.randi_range(0, pool.size() - 1)]
	return candidate.to_upper()


func _rebuild_word_slots() -> void:
	_clear_word_slots()
	var display_str: String = _spell_system.active_spell if _spell_system.is_branching() else _current_word
	var word_len: int = display_str.length()
	if word_len >= 9:
		_slot_size = Vector2(31.0, 44.0)
		word_block_row.add_theme_constant_override("separation", 3)
	elif word_len == 8:
		_slot_size = Vector2(35.0, 44.0)
		word_block_row.add_theme_constant_override("separation", 3)
	else:
		_slot_size = Vector2(40.0, 44.0)
		word_block_row.add_theme_constant_override("separation", 4)

	var gild_on: bool = _run_state != null and _run_state.gild_words_left > 0
	for i in range(word_len):
		var ch: String = display_str.substr(i, 1)

		var slot_col: VBoxContainer = VBoxContainer.new()
		slot_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_col.add_theme_constant_override("separation", 2)
		slot_col.alignment = BoxContainer.ALIGNMENT_CENTER

		var block: CarvedBlock = CarvedBlock.new()
		block.custom_minimum_size = _slot_size
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.palette_round = _current_round
		block.gild_active = gild_on
		block.rim_width = 2
		block.bottom_lip_height = 4
		block.pivot_offset = _slot_size * 0.5
		block.add_theme_stylebox_override("panel", _slot_style)

		var lbl: Label = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = ch
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", SLOT_FONT_SIZE)
		block.add_child(lbl)

		var cursor_bar: ColorRect = ColorRect.new()
		cursor_bar.custom_minimum_size = Vector2(maxf(20.0, _slot_size.x - 12.0), 3.0)
		cursor_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cursor_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cursor_bar.color = PaletteManager.relic_color(_current_round) if gild_on else PaletteManager.BONE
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
	if _spell_system.is_branching():
		var target_len: int = _spell_system.active_spell.length()
		if _slot_blocks.size() != target_len:
			_rebuild_word_slots()
		var typed_len: int = _spell_system.typed_prefix.length()
		for i in range(mini(target_len, _slot_blocks.size())):
			var block: CarvedBlock = _slot_blocks[i]
			var lbl: Label = _slot_labels[i]
			var cursor_bar: ColorRect = _slot_cursors[i]
			if not is_instance_valid(block):
				continue
			block.palette_round = _current_round
			block.blotted_mode = false
			block.frost_layers = 0
			block.spell_ghost_mode = (i >= typed_len)
			block.gild_active = (i < typed_len)
			block.hollow_frame = false
			block.accent_highlight = (i == typed_len)
			lbl.add_theme_color_override(
				"font_color",
				PaletteManager.relic_color(_current_round) if i < typed_len else PaletteManager.BEVEL
			)
			cursor_bar.modulate = Color(1.0, 1.0, 1.0, 1.0 if i == typed_len else 0.0)
			block.queue_redraw()
		return

	var gild_on: bool = _run_state != null and _run_state.gild_words_left > 0
	var word_len: int = _current_word.length()
	if _slot_blocks.size() != word_len:
		_rebuild_word_slots()
	for i in range(mini(word_len, _slot_blocks.size())):
		var ch: String = _current_word.substr(i, 1)
		var block: CarvedBlock = _slot_blocks[i]
		var lbl: Label = _slot_labels[i]
		var cursor_bar: ColorRect = _slot_cursors[i]
		if not is_instance_valid(block):
			continue

		block.palette_round = _current_round
		block.spell_ghost_mode = false
		block.gild_active = gild_on
		block.blotted_mode = (i == _blotted_slot_idx)

		if i < _cursor_index:
			block.hollow_frame = false
			block.frost_layers = 0
			block.accent_highlight = false
			block.block_bg_color = PaletteManager.ABYSS
			block.rim_width = 2
			block.rim_color = PaletteManager.relic_color(_current_round) if gild_on else PaletteManager.BONE
			block.lip_color = PaletteManager.BEVEL
			block.pulse_glow = 0.0
			lbl.add_theme_color_override("font_color", PaletteManager.BONE)
			cursor_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)
		else:
			var f_layers: int = _keyboard_deck.get_frozen_layers(ch) if _keyboard_deck != null else 0
			var is_current: bool = (i == _cursor_index)
			if f_layers > 0:
				block.hollow_frame = false
				block.frost_layers = f_layers
				block.accent_highlight = is_current
				lbl.add_theme_color_override("font_color", PaletteManager.BONE)
			else:
				block.hollow_frame = true
				block.frost_layers = 0
				block.accent_highlight = is_current
				block.rim_width = 2 if is_current else 1
				lbl.add_theme_color_override("font_color", PaletteManager.BONE if is_current else PaletteManager.BEVEL)
			if not is_current:
				block.pulse_glow = 0.0
				cursor_bar.modulate = Color(1.0, 1.0, 1.0, 0.0)
		block.queue_redraw()


func _apply_round_palette_and_bust() -> void:
	var cfg: Dictionary = _get_round_config(_current_round)
	var foe_name: String = str(cfg.get("name", "RIME IMP"))
	var prefix: String = "BOSS" if _current_round >= 4 else ("R%d" % _current_round)
	header_title.text = "%s · %s" % [prefix, foe_name]
	header_title.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round) if _current_round >= 3 else PaletteManager.BEVEL)

	var border_col: Color = PaletteManager.frame_border_color(_current_round)
	var inner_col: Color = PaletteManager.frame_inner_color(_current_round)
	status_plaque.outer_border_color = border_col
	status_plaque.inner_rule_color = inner_col
	status_plaque.queue_redraw()
	stick_zone.outer_border_color = border_col
	stick_zone.inner_rule_color = inner_col
	stick_zone.queue_redraw()

	_enemy_tex_normal = WoodcutArt.create_enemy_bust(_current_round, false)
	_enemy_tex_inverted = WoodcutArt.create_enemy_bust(_current_round, true)
	imp_portrait.texture = _enemy_tex_normal
	imp_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imp_portrait.position = Vector2.ZERO

	if _keyboard_deck != null:
		_keyboard_deck.set_palette_round(_current_round)
	round_palette_changed.emit(_current_round)


func _refresh_spell_chips() -> void:
	if _run_state == null:
		return
	for sp in SpellSystem.SPELLS:
		if not _spell_chips.has(sp):
			continue
		var chip: CarvedBlock = _spell_chips[sp] as CarvedBlock
		if chip == null:
			continue
		var charges: int = _run_state.get_spell_charges(sp)
		var ready: bool = charges > 0
		var lbl: Label = chip.get_node_or_null("Label") as Label
		chip.palette_round = _current_round
		chip.accent_highlight = ready
		chip.gild_active = ready and _current_round >= 3
		chip.rim_width = 2 if ready else 1
		chip.rim_color = PaletteManager.relic_color(_current_round) if ready else PaletteManager.BEVEL
		chip.lip_color = PaletteManager.BEVEL if ready else PaletteManager.SLATE
		chip.show_corner_glint = ready
		if lbl != null:
			lbl.text = "%s · %d" % [sp, charges]
			lbl.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round) if (ready and _current_round >= 3) else (PaletteManager.BONE if ready else PaletteManager.BEVEL))
		chip.queue_redraw()
	_refresh_word_index_label()


func _on_spell_chip_gui_input(event: InputEvent, spell_id: String) -> void:
	if _phase != ArenaPhase.ACTIVE or _run_state == null or _round_transitioning:
		return
	var triggered: bool = false
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			triggered = true
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device < 0:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			triggered = true

	if not triggered:
		return
	if _spell_chips.has(spell_id):
		var chip: CarvedBlock = _spell_chips[spell_id] as CarvedBlock
		if chip != null:
			chip.accept_event()
	_cast_spell(spell_id)


func _slam_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _slot_blocks.size():
		return
	var block: CarvedBlock = _slot_blocks[slot_idx]
	if not is_instance_valid(block):
		return
	block.pivot_offset = _slot_size * 0.5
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


func _find_first_crackable_frozen_key() -> String:
	if _keyboard_deck == null:
		return ""
	for i in range(_cursor_index, _current_word.length()):
		var ch: String = _current_word.substr(i, 1)
		if _keyboard_deck.get_frozen_layers(ch) > 0:
			return ch
	if _cursor_index >= _current_word.length():
		var leftovers: Array[String] = _keyboard_deck.get_all_frozen_letters()
		if not leftovers.is_empty():
			return leftovers[0]
	return ""


func _update_deck_cues() -> void:
	if _keyboard_deck == null or _phase != ArenaPhase.ACTIVE:
		return
	var cues: Array[String] = []
	if _spell_system.is_branching():
		_keyboard_deck.pulse_space_hint(false)
		if _spell_system.can_cast_branch():
			cues.append("SPACE")
		else:
			cues.append(_spell_system.active_spell.substr(_spell_system.typed_prefix.length(), 1))
		_keyboard_deck.set_highlighted_keys(cues)
		return

	var frozen_key: String = _find_first_crackable_frozen_key()
	if frozen_key != "":
		_keyboard_deck.pulse_space_hint(true)
	else:
		_keyboard_deck.pulse_space_hint(false)
		if _cursor_index >= _current_word.length():
			cues.append("SPACE")
	_keyboard_deck.set_highlighted_keys(cues)


func _refresh_hint_line() -> void:
	if _spell_system.can_cast_branch():
		hint_label.text = "CAST %s: SPACE" % _spell_system.active_spell
		hint_label.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round))
		return
	if _spell_system.is_branching():
		hint_label.text = "SPELL: %s (BACK CANCEL)" % _spell_system.active_spell
		hint_label.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round))
		return

	var frozen_key: String = _find_first_crackable_frozen_key()
	if frozen_key != "" and _keyboard_deck != null:
		var layers: int = _keyboard_deck.get_frozen_layers(frozen_key)
		hint_label.text = "SHATTER: SPACE (%d)" % layers
		hint_label.add_theme_color_override("font_color", PaletteManager.BONE)
	elif _cursor_index >= _current_word.length() and not _current_word.is_empty():
		hint_label.text = "SEAL: SPACE"
		hint_label.add_theme_color_override("font_color", PaletteManager.BONE)
	elif _next_letter_doubled:
		hint_label.text = "BLOT READY: NEXT x2 INK"
		hint_label.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round))
	elif _overkill:
		hint_label.text = "OVERKILL! FARM SCORE OR NEXT ->"
		hint_label.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round))
	elif _run_state != null and _run_state.babel_active:
		hint_label.text = "BABEL (%dW) · POSITIONAL REMAP" % _run_state.babel_words_left
		hint_label.add_theme_color_override("font_color", PaletteManager.danger_color(_current_round))
	elif _run_state != null and _run_state.current_streak >= 2:
		hint_label.text = "STREAK x%d" % _run_state.current_streak
		hint_label.add_theme_color_override("font_color", PaletteManager.BEVEL)
	else:
		hint_label.text = ""


func _refresh_hud() -> void:
	_update_timer_label()
	if _run_state == null:
		return
	score_label.text = ScoreEngine.format_commas(_run_state.total_score)
	streak_label.text = "x%d" % _run_state.current_streak
	streak_label.add_theme_color_override("font_color", PaletteManager.BONE if _run_state.current_streak > 0 else PaletteManager.BEVEL)

	var elapsed_min: float = maxf(0.05, _run_state.elapsed_sec / 60.0)
	var wpm: int = int(round((float(_run_state.correct_keys) / 5.0) / elapsed_min)) if _run_state.elapsed_sec > 0.25 else 0
	var acc: int = _compute_accuracy_pct()
	stats_label.text = "%dW %d%%" % [wpm, acc]
	_refresh_word_index_label()
	_refresh_meters()


func _refresh_word_index_label() -> void:
	if _run_state == null:
		word_index_label.text = "WORD %02d" % _word_number
		return
	var text_val: String = "WORD %02d · CHG %d/%d" % [
		_word_number,
		_run_state.spell_charge_progress,
		SpellSystem.CHARGE_THRESHOLD,
	]
	if _run_state.gild_words_left > 0:
		text_val += " · GILD (%d)" % _run_state.gild_words_left
		word_index_label.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round))
	else:
		word_index_label.add_theme_color_override("font_color", PaletteManager.BEVEL)
	word_index_label.text = text_val


func _refresh_meters() -> void:
	if _run_state == null:
		return
	var enemy_ratio: float = 0.0 if _overkill else (float(_enemy_hp) / float(maxi(1, _enemy_max_hp)))
	enemy_hp_bar.ratio = 1.0 if _overkill else enemy_ratio
	enemy_hp_bar.fill_color = PaletteManager.enemy_hp_color(_current_round, _overkill)
	enemy_hp_value.text = "OVER!" if _overkill else ScoreEngine.format_compact(_enemy_hp)
	enemy_hp_value.add_theme_color_override("font_color", PaletteManager.enemy_hp_color(_current_round, _overkill))

	var fuse_ratio: float = 0.0 if _overkill else clampf(_fuse_elapsed / maxf(0.1, _fuse_duration), 0.0, 1.0)
	attack_fuse_bar.ratio = fuse_ratio
	attack_fuse_bar.fill_color = PaletteManager.fuse_color(_current_round, fuse_ratio >= 0.72)

	var hp_ratio: float = float(_run_state.player_hp) / float(RunState.MAX_HP)
	player_hp_bar.ratio = hp_ratio
	player_hp_bar.fill_color = PaletteManager.player_hp_color(_current_round, _run_state.player_hp <= 30)
	player_hp_value.text = "%d" % _run_state.player_hp
	player_hp_value.add_theme_color_override("font_color", PaletteManager.player_hp_color(_current_round, _run_state.player_hp <= 30))


func _update_timer_label() -> void:
	var secs_total: int = maxi(0, int(ceil(_time_remaining)))
	var mins: int = int(secs_total / 60)
	var secs: int = secs_total % 60
	timer_label.text = "%02d:%02d" % [mins, secs]
	if _overkill:
		timer_label.add_theme_color_override("font_color", PaletteManager.relic_color(_current_round))
	elif _time_remaining <= 10.0:
		timer_label.add_theme_color_override("font_color", PaletteManager.danger_color(_current_round))
	else:
		timer_label.add_theme_color_override("font_color", PaletteManager.BONE)


func _compute_accuracy_pct() -> int:
	if _run_state == null:
		return 100
	var total_typed: int = _run_state.correct_keys + _run_state.error_keys
	if total_typed <= 0:
		return 100
	return int(round((float(_run_state.correct_keys) / float(total_typed)) * 100.0))


func _get_round_config(round_idx: int) -> Dictionary:
	var idx: int = clampi(round_idx - 1, 0, ROUND_CONFIGS.size() - 1)
	return ROUND_CONFIGS[idx]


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
	_beat_tag_tween.tween_interval(0.65)
	_beat_tag_tween.tween_callback(_reset_beat_tag)


func _reset_beat_tag() -> void:
	beat_tag_label.text = "100 BPM"
	beat_tag_label.add_theme_color_override("font_color", PaletteManager.BEVEL)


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
	imp_portrait.position = Vector2(dx, dy)
	_imp_tween = create_tween()
	_imp_tween.tween_property(imp_portrait, "position", Vector2(-dx * 0.5, 1.0), 0.04)
	_imp_tween.tween_property(imp_portrait, "position", Vector2.ZERO, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if heavy and _enemy_tex_inverted != null:
		imp_portrait.texture = _enemy_tex_inverted
		_imp_flash_tween = create_tween()
		_imp_flash_tween.tween_interval(0.075)
		_imp_flash_tween.tween_callback(_restore_imp_texture)


func _restore_imp_texture() -> void:
	if _enemy_tex_normal != null:
		imp_portrait.texture = _enemy_tex_normal


func _flash_shatter_preview(on_beat: bool) -> void:
	if _cascade_tween != null and _cascade_tween.is_valid():
		_cascade_tween.kill()
	var bonus: int = ScoreEngine.SHATTER_FLAT_INK + (ScoreEngine.SHATTER_ON_BEAT_BONUS_INK if on_beat else 0)
	if _run_state != null and _run_state.has_upgrade("siege_mallet"):
		bonus += ScoreEngine.SIEGE_MALLET_CRACK_INK
	cascade_formula_label.text = "SHATTER! +%d" % bonus
	cascade_tags_label.text = "ON BEAT" if on_beat else ""
	cascade_tags_label.add_theme_color_override("font_color", PaletteManager.mult_tag_color(_current_round))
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
		detail_parts.append("+%d" % payout.flat_ink)
	var combo_str: String = "COMBO %d" % payout.combo
	if payout.cadence > 0:
		combo_str += "+%d" % payout.cadence
	detail_parts.append(combo_str)
	if payout.mult_x100 > 100:
		detail_parts.append(ScoreEngine.format_mult_x100(payout.mult_x100))
	var detail_line: String = "  ".join(detail_parts)

	var base_formula: String = "%d x %d" % [payout.total_ink, payout.total_combo]
	if payout.mult_x100 > 100:
		base_formula += " %s" % ScoreEngine.format_mult_x100(payout.mult_x100)
	var final_formula: String = "%s = %s" % [base_formula, ScoreEngine.format_compact(payout.final_score)]

	var leap_targets: Array[String] = []
	for lk in payout.leap_keys:
		leap_targets.append(lk)
	if leap_targets.is_empty() and payout.shattered_count > 0 and not payout.word.is_empty():
		leap_targets.append(payout.word.substr(payout.word.length() - 1, 1))

	cascade_formula_label.text = "INK %d" % payout.total_ink
	cascade_tags_label.text = ""
	cascade_tags_label.add_theme_color_override("font_color", PaletteManager.mult_tag_color(_current_round) if payout.mult_x100 >= 200 else PaletteManager.BONE)
	cascade_detail_label.text = payout.word
	_sound_forge.play_cascade_ping(0)

	var has_bonus: bool = (payout.mult_x100 > 100 or payout.shattered_count > 0 or not leap_targets.is_empty())
	_cascade_tween = create_tween()
	_cascade_tween.tween_interval(0.085)
	_cascade_tween.tween_callback(_cascade_step_combo.bind(base_formula, detail_line, 1))
	_cascade_tween.tween_interval(0.085)
	if has_bonus:
		_cascade_tween.tween_callback(_cascade_step_bonus.bind(base_formula, tag_line, leap_targets, 2))
		_cascade_tween.tween_interval(0.090)
	_cascade_tween.tween_callback(_cascade_step_final.bind(final_formula, tag_line, detail_line, 3 if has_bonus else 2))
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
	_bucket_boss.clear()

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
				_copy_word_bucket(data, "boss_8_9", _bucket_boss)
				if not _bucket_short.is_empty() and not _bucket_mid.is_empty():
					loaded_ok = true

	if not loaded_ok:
		_bucket_short = FALLBACK_SHORT.duplicate()
		_bucket_mid = FALLBACK_MID.duplicate()
		_bucket_long = FALLBACK_LONG.duplicate()
		_bucket_rare = FALLBACK_RARE.duplicate()
		_bucket_boss = FALLBACK_BOSS.duplicate()
	else:
		if _bucket_long.is_empty():
			_bucket_long = FALLBACK_LONG.duplicate()
		if _bucket_rare.is_empty():
			_bucket_rare = FALLBACK_RARE.duplicate()
		if _bucket_boss.is_empty():
			_bucket_boss = FALLBACK_BOSS.duplicate()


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
			if word_str.length() >= 3 and word_str.length() <= 9:
				target.append(word_str)


func _on_exit_pressed() -> void:
	if _sound_forge != null:
		_sound_forge.play_ui_confirm(0.92)
	if _phase == ArenaPhase.ACTIVE or _phase == ArenaPhase.PAUSED:
		sync_state_for_save()
	exit_to_title_requested.emit()


func _on_resume_pressed() -> void:
	resume_run()


func _on_retry_pressed() -> void:
	if not _summary_ready:
		return
	if _sound_forge != null:
		_sound_forge.play_ui_confirm(1.08)
	start_run()
