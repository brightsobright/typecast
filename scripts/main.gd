extends Control

## Typecast — Milestone 2 Main Menu, ForgeScreen, & 4-Round Trial Arena host.
## Wires the reusable tactile KeyboardDeck (strict single-consumer routing),
## pre-baked SoundForge WAV pool, persistent SettingsStore, RunState save/LOAD,
## RecordsStore Top 10 tab inside TOME, ForgeScreen, and evolving ambient palette.

const MAX_TOME_WIDTH: float = 360.0
const MOBILE_SIDE_PADDING: int = 10
const DESKTOP_SIDE_PADDING: int = 10
const VERTICAL_PADDING: int = 8

const CASTLE_ART_W: int = 332
const CASTLE_ART_H: int = 116
const BACKDROP_TILE_SIZE: int = 64
const DIVIDER_W: int = 332
const DIVIDER_H: int = 8

const MAX_WORD_LEN: int = 6
const BLOCK_SIZE: Vector2 = Vector2(36.0, 40.0)
const BLOCK_FONT_SIZE: int = 16
const HITSTOP_SEC: float = 0.03
const QUIT_DELAY_SEC: float = 0.12

const DEFAULT_SUBTITLE_MENU: String = "TYPE A SPELL + SPACE"
const DEFAULT_SUBTITLE_OVERLAY: String = "TYPE BACK + SPACE TO RETURN"
const MENU_SPELLS: Array[String] = ["PLAY", "LOAD", "DIAL", "TOME", "QUIT"]

enum OverlayState {
	NONE,
	TRIAL_ARENA,
	FORGE,
	DIAL,
	TOME,
}

@onready var sound_forge: SoundForge = $SoundForge
@onready var backdrop_pattern: TextureRect = $BackdropPattern
@onready var safe_area_margin: MarginContainer = $SafeAreaMargin
@onready var tome_column: VBoxContainer = $SafeAreaMargin/TomeColumn
@onready var top_zone: VBoxContainer = $SafeAreaMargin/TomeColumn/TopZone
@onready var dust_motes: CPUParticles2D = $AmbientLayer/DustMotes
@onready var candle_vignette: ColorRect = $AmbientLayer/CandleVignette
@onready var castle_art: TextureRect = $SafeAreaMargin/TomeColumn/TopZone/HeaderCluster/CastleFrame/CastleArtMargin/CastleArt
@onready var title_plaque: PanelContainer = $SafeAreaMargin/TomeColumn/TopZone/HeaderCluster/TitlePlaque
@onready var divider_top: TextureRect = $SafeAreaMargin/TomeColumn/MasonryDividerTop
@onready var composing_stick_zone: PanelContainer = $SafeAreaMargin/TomeColumn/ComposingStickZone
@onready var divider_bottom: TextureRect = $SafeAreaMargin/TomeColumn/MasonryDividerBottom
@onready var type_block_row: HBoxContainer = $SafeAreaMargin/TomeColumn/ComposingStickZone/StickMargin/StickContent/ComposingTrough/TroughMargin/TypeBlockRow
@onready var stick_cursor: ColorRect = $SafeAreaMargin/TomeColumn/ComposingStickZone/StickMargin/StickContent/ComposingTrough/TroughMargin/TypeBlockRow/StickCursor
@onready var stick_subtitle: Label = $SafeAreaMargin/TomeColumn/ComposingStickZone/StickMargin/StickContent/StickSubtitle
@onready var keyboard_deck: KeyboardDeck = $SafeAreaMargin/TomeColumn/KeyboardDeck

@onready var badge_play: CarvedBlock = $SafeAreaMargin/TomeColumn/TopZone/MenuBadgeRow/BadgePlay
@onready var badge_load: CarvedBlock = $SafeAreaMargin/TomeColumn/TopZone/MenuBadgeRow/BadgeLoad
@onready var badge_dial: CarvedBlock = $SafeAreaMargin/TomeColumn/TopZone/MenuBadgeRow/BadgeDial
@onready var badge_tome: CarvedBlock = $SafeAreaMargin/TomeColumn/TopZone/MenuBadgeRow/BadgeTome
@onready var badge_quit: CarvedBlock = $SafeAreaMargin/TomeColumn/TopZone/MenuBadgeRow/BadgeQuit

@onready var trial_arena: TrialArena = $SafeAreaMargin/TomeColumn/TrialArena
@onready var forge_screen: ForgeScreen = $SafeAreaMargin/TomeColumn/ForgeScreen

@onready var dial_panel: PanelContainer = $SafeAreaMargin/TomeColumn/DialPanel
@onready var dial_back_btn: Button = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/HeaderRow/DialBackBtn
@onready var sfx_value_label: Label = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/SfxBox/SfxHeader/SfxValueLabel
@onready var sfx_slider: WoodcutSlider = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/SfxBox/SfxSlider
@onready var haptics_toggle_btn: Button = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/HapticsRow/HapticsToggleBtn
@onready var shake_toggle_btn: Button = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/ShakeRow/ShakeToggleBtn
@onready var beat_value_label: Label = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/BeatBox/BeatHeader/BeatValueLabel
@onready var beat_minus_btn: Button = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/BeatBox/BeatControlRow/BeatMinusBtn
@onready var beat_slider: WoodcutSlider = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/BeatBox/BeatControlRow/BeatSlider
@onready var beat_plus_btn: Button = $SafeAreaMargin/TomeColumn/DialPanel/DialMargin/DialVBox/BeatBox/BeatControlRow/BeatPlusBtn

@onready var tome_panel: PanelContainer = $SafeAreaMargin/TomeColumn/TomePanel
@onready var tome_back_btn: Button = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/HeaderRow/TomeBackBtn
@onready var tome_header_title: Label = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/HeaderRow/HeaderTitle
@onready var grimoire_tab_btn: Button = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/TabRow/GrimoireTabBtn
@onready var records_tab_btn: Button = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/TabRow/RecordsTabBtn
@onready var tome_grimoire_body: VBoxContainer = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/Body
@onready var tome_records_body: VBoxContainer = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/RecordsBody
@onready var tome_records_list: VBoxContainer = $SafeAreaMargin/TomeColumn/TomePanel/TomeMargin/TomeVBox/RecordsBody/RecordsList

var settings_store: SettingsStore = SettingsStore.new()
var records_store: RecordsStore = RecordsStore.new()
var active_run_state: RunState = null

var _badge_map: Dictionary = {}
var _block_style: StyleBoxEmpty = null

var _typed_word: String = ""
var _typed_blocks: Array[CarvedBlock] = []
var _active_tweens: Array[Tween] = []

var _overlay_state: int = OverlayState.NONE
var _has_valid_save: bool = false
var _tome_showing_records: bool = false
var _has_interacted: bool = false
var _is_stamping: bool = false
var _is_quitting: bool = false

var _flicker_tween: Tween = null
var _crest_tween: Tween = null
var _cursor_tween: Tween = null
var _shake_tween: Tween = null
var _flash_timer_tween: Tween = null
var _play_pulse_time: float = 0.0
var _margin_left_base: int = MOBILE_SIDE_PADDING
var _margin_right_base: int = MOBILE_SIDE_PADDING


func _ready() -> void:
	_block_style = StyleBoxEmpty.new()
	_block_style.content_margin_bottom = 4.0

	_badge_map = {
		"PLAY": badge_play,
		"LOAD": badge_load,
		"DIAL": badge_dial,
		"TOME": badge_tome,
		"QUIT": badge_quit,
	}

	settings_store.load_settings()
	records_store.load_records()
	_apply_settings_to_systems()
	_sync_dial_controls()

	trial_arena.setup(keyboard_deck, sound_forge, settings_store, records_store)
	forge_screen.setup(sound_forge)

	_apply_woodcut_art()
	_update_layout_framing()
	_setup_ambient_motion()
	_apply_ambient_palette(1)
	_connect_signals()
	_route_deck_input_to("MENU")
	_refresh_load_badge_state()
	_set_tome_tab(false)
	_update_visual_cues()

	get_viewport().size_changed.connect(_update_layout_framing)


func _process(delta: float) -> void:
	if _overlay_state != OverlayState.NONE or _has_interacted:
		badge_play.pulse_glow = 0.0
		return
	_play_pulse_time += delta
	badge_play.pulse_glow = 0.5 + 0.5 * sin(_play_pulse_time * 4.2)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _overlay_state == OverlayState.TRIAL_ARENA and is_instance_valid(trial_arena):
			trial_arena.pause_run()
		elif _overlay_state == OverlayState.FORGE and active_run_state != null:
			active_run_state.save_to_disk()
		elif _overlay_state == OverlayState.DIAL:
			settings_store.save_settings()
		if is_instance_valid(keyboard_deck):
			keyboard_deck.release_all_keys()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _overlay_state == OverlayState.TRIAL_ARENA:
			if trial_arena.is_active():
				trial_arena.pause_run()
			elif trial_arena.is_paused() or trial_arena.is_summary_ready():
				_exit_to_title()
		elif _overlay_state == OverlayState.FORGE:
			_exit_to_title()
		elif _overlay_state != OverlayState.NONE and not _is_stamping:
			_close_overlay_with_feedback()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
		if _overlay_state == OverlayState.TRIAL_ARENA:
			if trial_arena.is_active():
				trial_arena.pause_run()
			elif trial_arena.is_paused():
				trial_arena.resume_run()
			elif trial_arena.is_summary_ready():
				_exit_to_title()
			get_viewport().set_input_as_handled()
		elif _overlay_state == OverlayState.FORGE:
			_exit_to_title()
			get_viewport().set_input_as_handled()
		elif _overlay_state != OverlayState.NONE and not _is_stamping:
			_close_overlay_with_feedback()
			get_viewport().set_input_as_handled()


func _connect_signals() -> void:
	badge_play.gui_input.connect(_on_badge_gui_input.bind("PLAY"))
	badge_load.gui_input.connect(_on_badge_gui_input.bind("LOAD"))
	badge_dial.gui_input.connect(_on_badge_gui_input.bind("DIAL"))
	badge_tome.gui_input.connect(_on_badge_gui_input.bind("TOME"))
	badge_quit.gui_input.connect(_on_badge_gui_input.bind("QUIT"))

	trial_arena.exit_to_title_requested.connect(_exit_to_title)
	trial_arena.shake_requested.connect(_trigger_desk_shake)
	trial_arena.forge_requested.connect(_enter_forge_screen)
	trial_arena.round_palette_changed.connect(_apply_ambient_palette)

	forge_screen.upgrade_chosen.connect(_on_forge_upgrade_chosen)
	forge_screen.exit_to_title_requested.connect(_exit_to_title)
	forge_screen.shake_requested.connect(_trigger_desk_shake)

	dial_back_btn.pressed.connect(_on_back_button_pressed)
	tome_back_btn.pressed.connect(_on_back_button_pressed)
	grimoire_tab_btn.pressed.connect(_on_grimoire_tab_pressed)
	records_tab_btn.pressed.connect(_on_records_tab_pressed)

	haptics_toggle_btn.pressed.connect(_on_haptics_toggle_pressed)
	shake_toggle_btn.pressed.connect(_on_shake_toggle_pressed)
	beat_minus_btn.pressed.connect(_on_beat_step_pressed.bind(-10))
	beat_plus_btn.pressed.connect(_on_beat_step_pressed.bind(10))

	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	sfx_slider.drag_ended.connect(_on_sfx_slider_drag_ended)
	beat_slider.value_changed.connect(_on_beat_slider_changed)
	beat_slider.drag_ended.connect(_on_beat_slider_drag_ended)


func _route_deck_input_to(target: String) -> void:
	# Strictly disconnect ALL consumers first so two screens can never read one keystroke.
	if keyboard_deck.key_pressed.is_connected(_on_deck_key_pressed):
		keyboard_deck.key_pressed.disconnect(_on_deck_key_pressed)
	if keyboard_deck.key_pressed.is_connected(trial_arena.handle_key_pressed):
		keyboard_deck.key_pressed.disconnect(trial_arena.handle_key_pressed)
	if keyboard_deck.key_pressed.is_connected(forge_screen.handle_key_pressed):
		keyboard_deck.key_pressed.disconnect(forge_screen.handle_key_pressed)

	if target == "ARENA":
		keyboard_deck.key_pressed.connect(trial_arena.handle_key_pressed)
	elif target == "FORGE":
		keyboard_deck.key_pressed.connect(forge_screen.handle_key_pressed)
	else:
		keyboard_deck.key_pressed.connect(_on_deck_key_pressed)


func _apply_settings_to_systems() -> void:
	sound_forge.set_sfx_volume(settings_store.get_sfx_volume())
	keyboard_deck.set_haptics_enabled(settings_store.is_haptics_enabled())


func _sync_dial_controls() -> void:
	var vol: float = settings_store.get_sfx_volume()
	sfx_slider.set_value_no_signal(vol)
	sfx_value_label.text = "%d%%" % int(round(vol * 100.0))

	haptics_toggle_btn.text = "ON" if settings_store.is_haptics_enabled() else "OFF"
	shake_toggle_btn.text = "ON" if settings_store.is_screen_shake_enabled() else "OFF"

	var beat_ms: int = settings_store.get_beat_offset_ms()
	beat_slider.set_value_no_signal(float(beat_ms))
	var sign_str: String = "+" if beat_ms >= 0 else ""
	beat_value_label.text = "%s%d MS" % [sign_str, beat_ms]


func _apply_woodcut_art() -> void:
	var backdrop_tex: ImageTexture = WoodcutArt.create_backdrop_tile(BACKDROP_TILE_SIZE)
	backdrop_pattern.texture = backdrop_tex
	backdrop_pattern.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop_pattern.stretch_mode = TextureRect.STRETCH_TILE

	var castle_tex: ImageTexture = WoodcutArt.create_castle_header(CASTLE_ART_W, CASTLE_ART_H)
	castle_art.texture = castle_tex
	castle_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	castle_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	var divider_tex: ImageTexture = WoodcutArt.create_masonry_divider(DIVIDER_W, DIVIDER_H)
	divider_top.texture = divider_tex
	divider_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	divider_top.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	divider_bottom.texture = divider_tex
	divider_bottom.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	divider_bottom.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED


func _update_layout_framing() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var inset_left: float = 0.0
	var inset_top: float = 0.0
	var inset_right: float = 0.0
	var inset_bottom: float = 0.0

	if OS.has_feature("mobile"):
		var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
		var win_size: Vector2i = DisplayServer.window_get_size()
		if win_size.x > 0 and win_size.y > 0 and safe_rect.size.x > 0 and safe_rect.size.y > 0:
			var scale_x: float = vp_size.x / float(win_size.x)
			var scale_y: float = vp_size.y / float(win_size.y)
			inset_left = maxf(0.0, float(safe_rect.position.x) * scale_x)
			inset_top = maxf(0.0, float(safe_rect.position.y) * scale_y)
			inset_right = maxf(0.0, float(win_size.x - safe_rect.end.x) * scale_x)
			inset_bottom = maxf(0.0, float(win_size.y - safe_rect.end.y) * scale_y)

	var base_side_pad: int = MOBILE_SIDE_PADDING if OS.has_feature("mobile") else DESKTOP_SIDE_PADDING
	var usable_width: float = maxf(0.0, vp_size.x - inset_left - inset_right)

	# Keep portrait tome column capped at 360px on wide desktop viewports (16:9 framing).
	var extra_desktop_side: float = maxf(0.0, (usable_width - MAX_TOME_WIDTH) * 0.5)

	_margin_left_base = int(round(inset_left + extra_desktop_side)) + base_side_pad
	_margin_right_base = int(round(inset_right + extra_desktop_side)) + base_side_pad
	var margin_top: int = int(round(inset_top)) + VERTICAL_PADDING
	var margin_bottom: int = int(round(inset_bottom)) + VERTICAL_PADDING

	_apply_margin_shake(0.0)
	safe_area_margin.add_theme_constant_override("margin_top", margin_top)
	safe_area_margin.add_theme_constant_override("margin_bottom", margin_bottom)

	# Center drifting dust motes across the full visible viewport.
	dust_motes.position = vp_size * 0.5
	dust_motes.emission_rect_extents = vp_size * 0.5


func _apply_margin_shake(offset_x: float) -> void:
	var dx: int = int(round(offset_x))
	safe_area_margin.add_theme_constant_override("margin_left", _margin_left_base + dx)
	safe_area_margin.add_theme_constant_override("margin_right", _margin_right_base - dx)


func _setup_ambient_motion() -> void:
	if _crest_tween != null and _crest_tween.is_valid():
		_crest_tween.kill()
	if _cursor_tween != null and _cursor_tween.is_valid():
		_cursor_tween.kill()

	# Gentle breathing highlight on the overlapping TYPECAST crest plaque.
	_crest_tween = create_tween()
	_crest_tween.set_loops()
	_crest_tween.tween_property(
		title_plaque,
		"modulate:a",
		0.94,
		1.9
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_crest_tween.tween_property(
		title_plaque,
		"modulate:a",
		1.0,
		2.1
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Crisp 1-bit pixel block cursor blink in the composing stick.
	stick_cursor.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_cursor_tween = create_tween()
	_cursor_tween.set_loops()
	_cursor_tween.tween_interval(0.52)
	_cursor_tween.tween_property(stick_cursor, "modulate:a", 0.0, 0.0)
	_cursor_tween.tween_interval(0.42)
	_cursor_tween.tween_property(stick_cursor, "modulate:a", 1.0, 0.0)


func _apply_ambient_palette(round_index: int) -> void:
	var r: int = clampi(round_index, 1, 4)
	dust_motes.amount = PaletteManager.dust_amount(r)
	dust_motes.color = PaletteManager.dust_color(r)

	var base_vig: Color = PaletteManager.vignette_color(r)
	var peak_alpha: float = PaletteManager.vignette_peak_alpha(r)
	candle_vignette.color = base_vig

	if _flicker_tween != null and _flicker_tween.is_valid():
		_flicker_tween.kill()
	_flicker_tween = create_tween()
	_flicker_tween.set_loops()
	_flicker_tween.tween_property(
		candle_vignette,
		"color:a",
		peak_alpha,
		1.2 if r >= 4 else 1.4
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flicker_tween.tween_property(
		candle_vignette,
		"color:a",
		base_vig.a,
		1.6 if r >= 4 else 1.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_deck_key_pressed(key_id: String) -> void:
	if _is_stamping or _is_quitting:
		return

	if not _has_interacted:
		_has_interacted = true
		badge_play.pulse_glow = 0.0

	if key_id == "BACK":
		_handle_backspace()
	elif key_id == "SPACE":
		_handle_space_stamp()
	elif key_id.length() == 1:
		_handle_letter_key(key_id)


func _on_badge_gui_input(event: InputEvent, spell_name: String) -> void:
	if _overlay_state != OverlayState.NONE or _is_stamping or _is_quitting:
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

	var badge: CarvedBlock = null
	if _badge_map.has(spell_name):
		badge = _badge_map[spell_name] as CarvedBlock
	if badge != null:
		badge.accept_event()
	else:
		accept_event()
	_has_interacted = true
	badge_play.pulse_glow = 0.0

	if badge != null:
		badge.set_visual_drop(2.0, 1.0)
		var tw: Tween = create_tween()
		tw.tween_property(badge, "press_drop_px", 0.0, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(badge, "rim_flash", 0.0, 0.14)
		_track_tween(tw)

	sound_forge.reset_word_pitch()
	_clear_composing_stick()
	if spell_name == "LOAD":
		_execute_load_run(false)
	else:
		_execute_menu_spell(spell_name, false)


func _handle_letter_key(letter: String) -> void:
	if _typed_word.length() >= MAX_WORD_LEN:
		sound_forge.play_dull_tink()
		_trigger_desk_shake(2.0, 0.09)
		_flash_subtitle("MAX 6 LETTERS")
		return

	_typed_word += letter
	sound_forge.play_type_click(_typed_word.length() - 1)
	_spawn_type_block(letter)
	_trigger_desk_shake(1.5, 0.06)
	_update_visual_cues()


func _handle_backspace() -> void:
	if _typed_word.is_empty():
		sound_forge.play_dull_tink()
		return

	_typed_word = _typed_word.substr(0, _typed_word.length() - 1)
	if not _typed_blocks.is_empty():
		var removed: CarvedBlock = _typed_blocks.pop_back()
		if is_instance_valid(removed):
			removed.queue_free()

	sound_forge.play_backspace_tick()
	sound_forge.reset_word_pitch()
	_update_visual_cues()


func _handle_space_stamp() -> void:
	var word: String = _typed_word
	sound_forge.reset_word_pitch()

	if word.is_empty():
		sound_forge.play_dull_tink()
		_trigger_desk_shake(1.8, 0.08)
		_flash_subtitle(DEFAULT_SUBTITLE_OVERLAY if _overlay_state != OverlayState.NONE else "TYPE A SPELL FIRST")
		return

	if _overlay_state != OverlayState.NONE:
		if word == "BACK":
			_stamp_and_run_overlay_back()
		else:
			sound_forge.play_dull_tink()
			_trigger_desk_shake(2.5, 0.11)
			_flash_subtitle("TYPE BACK + SPACE")
			_clear_composing_stick()
			_update_visual_cues()
		return

	if word == "LOAD":
		_execute_load_run(true)
		return

	if MENU_SPELLS.has(word):
		_execute_menu_spell(word, true)
	else:
		sound_forge.play_dull_tink()
		_trigger_desk_shake(2.8, 0.12)
		_flash_subtitle("UNKNOWN SPELL")
		_clear_composing_stick()
		_update_visual_cues()


func _execute_load_run(from_stick: bool) -> void:
	var loaded: RunState = RunState.new()
	if not loaded.load_from_disk():
		_has_valid_save = false
		_clear_composing_stick()
		sound_forge.play_dull_tink()
		_trigger_desk_shake(2.2, 0.10)
		_flash_subtitle("NO SAVED RUN")
		_update_visual_cues()
		return

	_is_stamping = true
	if from_stick:
		_flash_typed_blocks()
	sound_forge.play_space_thock()
	sound_forge.play_seal_chord()
	_trigger_desk_shake(4.0, 0.14)
	await _run_hitstop(HITSTOP_SEC)
	_clear_composing_stick()

	active_run_state = loaded
	if loaded.phase == "FORGE":
		_enter_forge_screen()
	else:
		_enter_trial_arena(true)


func _execute_menu_spell(spell: String, from_stick: bool) -> void:
	_is_stamping = true
	if from_stick:
		_flash_typed_blocks()
	sound_forge.play_space_thock()
	if spell != "QUIT":
		sound_forge.play_seal_chord()
	_trigger_desk_shake(4.0, 0.14)

	await _run_hitstop(HITSTOP_SEC)

	if spell == "QUIT":
		_is_quitting = true
		await get_tree().create_timer(QUIT_DELAY_SEC).timeout
		get_tree().quit()
		return

	_clear_composing_stick()
	if spell == "PLAY":
		var fresh: RunState = RunState.new()
		fresh.init_new_run(-1, keyboard_deck.get_last_input_type())
		active_run_state = fresh
		_enter_trial_arena(false)
		return
	elif spell == "DIAL":
		_sync_dial_controls()
		_set_overlay_state(OverlayState.DIAL)
	elif spell == "TOME":
		records_store.load_records()
		_populate_records_list()
		_set_tome_tab(_tome_showing_records)
		_set_overlay_state(OverlayState.TOME)

	_is_stamping = false
	_update_visual_cues()


func _enter_trial_arena(resuming: bool) -> void:
	if active_run_state == null:
		active_run_state = RunState.new()
		active_run_state.init_new_run(-1, keyboard_deck.get_last_input_type())
	_route_deck_input_to("ARENA")
	_clear_composing_stick()
	_set_overlay_state(OverlayState.TRIAL_ARENA)
	_is_stamping = false
	trial_arena.start_round(active_run_state, resuming)


func _enter_forge_screen() -> void:
	var arena_state: RunState = trial_arena.get_run_state()
	if arena_state != null:
		active_run_state = arena_state
	if active_run_state == null:
		_exit_to_title()
		return
	_route_deck_input_to("FORGE")
	_clear_composing_stick()
	keyboard_deck.clear_all_frozen_keys()
	keyboard_deck.clear_all_thorns()
	keyboard_deck.clear_babel(false)
	keyboard_deck.set_highlighted_keys([])
	keyboard_deck.pulse_space_hint(false)
	keyboard_deck.set_palette_round(active_run_state.current_round)
	_apply_ambient_palette(active_run_state.current_round)
	_set_overlay_state(OverlayState.FORGE)
	_is_stamping = false
	forge_screen.open_forge(active_run_state, active_run_state.last_forge_healed)


func _on_forge_upgrade_chosen(_upgrade_id: String) -> void:
	if active_run_state == null:
		_exit_to_title()
		return
	_enter_trial_arena(false)


func _exit_to_title() -> void:
	if _overlay_state == OverlayState.TRIAL_ARENA:
		var arena_state: RunState = trial_arena.get_run_state()
		if arena_state != null:
			active_run_state = arena_state
		if trial_arena.is_active() or trial_arena.is_paused():
			trial_arena.sync_state_for_save()
		trial_arena.stop_run()
	elif _overlay_state == OverlayState.FORGE and active_run_state != null:
		active_run_state.phase = "FORGE"
		active_run_state.save_to_disk()

	_route_deck_input_to("MENU")
	keyboard_deck.reset_all_visuals()
	_apply_ambient_palette(1)
	_clear_composing_stick()
	_refresh_load_badge_state()
	records_store.load_records()
	_set_overlay_state(OverlayState.NONE)
	_is_stamping = false
	_update_visual_cues()


func _refresh_load_badge_state() -> void:
	_has_valid_save = RunState.has_valid_save()


func _set_tome_tab(show_records: bool) -> void:
	_tome_showing_records = show_records
	tome_grimoire_body.visible = not show_records
	tome_records_body.visible = show_records
	tome_header_title.text = "TOME — RECORDS" if show_records else "TOME — GRIMOIRE"
	grimoire_tab_btn.disabled = not show_records
	records_tab_btn.disabled = show_records
	if show_records:
		_populate_records_list()


func _populate_records_list() -> void:
	for child in tome_records_list.get_children():
		child.queue_free()

	var runs: Array[Dictionary] = records_store.get_top_runs()
	if runs.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 8)
		empty_lbl.add_theme_color_override("font_color", PaletteManager.BEVEL)
		empty_lbl.text = "NO TRIALS RECORDED YET"
		tome_records_list.add_child(empty_lbl)
		return

	for i in range(runs.size()):
		var r: Dictionary = runs[i]
		var score_val: int = int(r.get("total_score", 0))
		var victory: bool = bool(r.get("victory", false))
		var rnd: int = int(r.get("round_reached", 1))
		var wpm: int = int(round(float(r.get("avg_wpm", 0.0))))
		var input_str: String = str(r.get("input_type", "KB"))
		var tag_str: String = "WIN" if victory else ("R%d" % rnd)

		var row_lbl: Label = Label.new()
		row_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_lbl.add_theme_font_size_override("font_size", 8)
		var row_col: Color = PaletteManager.relic_color(3) if (i == 0 and victory) else (PaletteManager.BONE if i < 3 else PaletteManager.BEVEL)
		row_lbl.add_theme_color_override("font_color", row_col)
		row_lbl.text = "#%d %s  %s  %dW  %s" % [
			i + 1,
			ScoreEngine.format_compact(score_val),
			tag_str,
			wpm,
			input_str,
		]
		tome_records_list.add_child(row_lbl)


func _stamp_and_run_overlay_back() -> void:
	_is_stamping = true
	_flash_typed_blocks()
	sound_forge.play_space_thock()
	sound_forge.play_seal_chord()
	_trigger_desk_shake(3.5, 0.12)
	await _run_hitstop(HITSTOP_SEC)
	_clear_composing_stick()
	_close_overlay_immediate()
	_is_stamping = false
	_update_visual_cues()


func _close_overlay_with_feedback() -> void:
	sound_forge.play_ui_confirm(0.92)
	_clear_composing_stick()
	_close_overlay_immediate()
	_update_visual_cues()


func _close_overlay_immediate() -> void:
	if _overlay_state == OverlayState.DIAL:
		settings_store.save_settings()
	_set_overlay_state(OverlayState.NONE)


func _set_overlay_state(next_state: int) -> void:
	_overlay_state = next_state
	var in_arena: bool = (next_state == OverlayState.TRIAL_ARENA)
	var in_forge: bool = (next_state == OverlayState.FORGE)
	top_zone.visible = (next_state == OverlayState.NONE)
	divider_top.visible = (not in_arena) and (not in_forge)
	composing_stick_zone.visible = (not in_arena) and (not in_forge)
	trial_arena.visible = in_arena
	forge_screen.visible = in_forge
	dial_panel.visible = (next_state == OverlayState.DIAL)
	tome_panel.visible = (next_state == OverlayState.TOME)
	if not in_arena and not in_forge:
		_reset_subtitle_default()


func _spawn_type_block(letter: String) -> void:
	var block: CarvedBlock = CarvedBlock.new()
	block.custom_minimum_size = BLOCK_SIZE
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.rim_width = 2
	block.bottom_lip_height = 4
	block.rim_flash = 0.85
	block.pivot_offset = BLOCK_SIZE * 0.5
	block.scale = Vector2(1.35, 1.35)
	block.add_theme_stylebox_override("panel", _block_style)

	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = letter
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", PaletteManager.BONE)
	lbl.add_theme_font_size_override("font_size", BLOCK_FONT_SIZE)
	block.add_child(lbl)

	type_block_row.add_child(block)
	type_block_row.move_child(stick_cursor, type_block_row.get_child_count() - 1)
	_typed_blocks.append(block)

	var slam_tw: Tween = create_tween()
	slam_tw.tween_property(block, "scale", Vector2.ONE, 0.095).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slam_tw.parallel().tween_property(block, "rim_flash", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_track_tween(slam_tw)


func _flash_typed_blocks() -> void:
	for block in _typed_blocks:
		if is_instance_valid(block):
			block.rim_flash = 1.0
			block.press_drop_px = 2.0


func _clear_composing_stick() -> void:
	_typed_word = ""
	for block in _typed_blocks:
		if is_instance_valid(block):
			block.queue_free()
	_typed_blocks.clear()


func _update_visual_cues() -> void:
	if _overlay_state == OverlayState.TRIAL_ARENA or _overlay_state == OverlayState.FORGE:
		return
	var next_keys: Array[String] = []

	if _overlay_state != OverlayState.NONE:
		var back_word: String = "BACK"
		if _typed_word == "":
			next_keys.append("B")
		elif _typed_word == back_word:
			next_keys.append("SPACE")
		elif back_word.begins_with(_typed_word):
			next_keys.append(back_word.substr(_typed_word.length(), 1))
		keyboard_deck.set_highlighted_keys(next_keys)
		return

	# Main menu badge highlighting and next-letter hint.
	var matched_spell: String = ""
	if _typed_word.is_empty():
		for sp in MENU_SPELLS:
			_style_menu_badge(sp, (not _has_interacted and sp == "PLAY"), false)
		if not _has_interacted:
			next_keys.append("P")
	else:
		for sp in MENU_SPELLS:
			if sp.begins_with(_typed_word):
				matched_spell = sp
				break
		for sp in MENU_SPELLS:
			var is_match: bool = (sp == matched_spell)
			var is_load_ack: bool = (is_match and sp == "LOAD" and not _has_valid_save)
			_style_menu_badge(sp, is_match, is_load_ack)

		if matched_spell != "":
			if _typed_word == matched_spell:
				next_keys.append("SPACE")
			else:
				next_keys.append(matched_spell.substr(_typed_word.length(), 1))

	keyboard_deck.set_highlighted_keys(next_keys)


func _style_menu_badge(spell: String, highlighted: bool, is_dim_ack: bool) -> void:
	if not _badge_map.has(spell):
		return
	var badge: CarvedBlock = _badge_map[spell] as CarvedBlock
	if badge == null:
		return
	var lbl: Label = badge.get_node_or_null("Label") as Label

	if spell == "LOAD" and not _has_valid_save:
		if is_dim_ack:
			badge.accent_highlight = true
			badge.rim_width = 2
			badge.rim_color = PaletteManager.BEVEL
			badge.lip_color = PaletteManager.BEVEL
			badge.show_corner_glint = false
			if lbl != null:
				lbl.add_theme_color_override("font_color", PaletteManager.BEVEL)
		else:
			badge.accent_highlight = false
			badge.rim_width = 1
			badge.rim_color = PaletteManager.BEVEL
			badge.lip_color = PaletteManager.SLATE
			badge.show_corner_glint = false
			if lbl != null:
				lbl.add_theme_color_override("font_color", PaletteManager.BEVEL)
	elif highlighted:
		badge.accent_highlight = true
		badge.rim_width = 2
		badge.rim_color = PaletteManager.BONE
		badge.lip_color = PaletteManager.BONE
		badge.show_corner_glint = true
		if lbl != null:
			lbl.add_theme_color_override("font_color", PaletteManager.BONE)
	else:
		badge.accent_highlight = false
		badge.rim_width = 2
		badge.rim_color = PaletteManager.BONE
		badge.lip_color = PaletteManager.BEVEL
		badge.show_corner_glint = true
		if lbl != null:
			lbl.add_theme_color_override("font_color", PaletteManager.BONE)

	badge.queue_redraw()


func _flash_subtitle(msg: String) -> void:
	if _flash_timer_tween != null and _flash_timer_tween.is_valid():
		_flash_timer_tween.kill()
	stick_subtitle.text = msg
	stick_subtitle.add_theme_color_override("font_color", PaletteManager.BONE)
	_flash_timer_tween = create_tween()
	_flash_timer_tween.tween_interval(1.1)
	_flash_timer_tween.tween_callback(_reset_subtitle_default)


func _reset_subtitle_default() -> void:
	stick_subtitle.text = DEFAULT_SUBTITLE_OVERLAY if _overlay_state != OverlayState.NONE else DEFAULT_SUBTITLE_MENU
	stick_subtitle.add_theme_color_override("font_color", PaletteManager.BEVEL)


func _trigger_desk_shake(strength_px: float, duration_sec: float) -> void:
	if not settings_store.is_screen_shake_enabled():
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	var step_t: float = duration_sec / 4.0
	_shake_tween = create_tween()
	_shake_tween.tween_method(_apply_margin_shake, -strength_px, strength_px * 0.75, step_t)
	_shake_tween.tween_method(_apply_margin_shake, strength_px * 0.75, -strength_px * 0.4, step_t)
	_shake_tween.tween_method(_apply_margin_shake, -strength_px * 0.4, strength_px * 0.2, step_t)
	_shake_tween.tween_method(_apply_margin_shake, strength_px * 0.2, 0.0, step_t)


func _run_hitstop(duration_sec: float) -> void:
	_set_hitstop_paused(true)
	await get_tree().create_timer(duration_sec).timeout
	_set_hitstop_paused(false)


func _set_hitstop_paused(paused: bool) -> void:
	var kept: Array[Tween] = []
	for tw in _active_tweens:
		if tw != null and tw.is_valid():
			if paused:
				tw.pause()
			else:
				tw.play()
			kept.append(tw)
	_active_tweens = kept

	if _flicker_tween != null and _flicker_tween.is_valid():
		if paused:
			_flicker_tween.pause()
		else:
			_flicker_tween.play()
	if _crest_tween != null and _crest_tween.is_valid():
		if paused:
			_crest_tween.pause()
		else:
			_crest_tween.play()


func _track_tween(tw: Tween) -> void:
	var kept: Array[Tween] = []
	for old_tw in _active_tweens:
		if old_tw != null and old_tw.is_valid():
			kept.append(old_tw)
	kept.append(tw)
	_active_tweens = kept


func _on_back_button_pressed() -> void:
	if _is_stamping:
		return
	_close_overlay_with_feedback()


func _on_grimoire_tab_pressed() -> void:
	sound_forge.play_ui_confirm(0.96)
	_set_tome_tab(false)


func _on_records_tab_pressed() -> void:
	sound_forge.play_ui_confirm(1.06)
	records_store.load_records()
	_set_tome_tab(true)


func _on_haptics_toggle_pressed() -> void:
	var next_val: bool = not settings_store.is_haptics_enabled()
	settings_store.set_haptics_enabled(next_val)
	keyboard_deck.set_haptics_enabled(next_val)
	settings_store.save_settings()
	_sync_dial_controls()
	sound_forge.play_ui_confirm(1.08 if next_val else 0.88)


func _on_shake_toggle_pressed() -> void:
	var next_val: bool = not settings_store.is_screen_shake_enabled()
	settings_store.set_screen_shake_enabled(next_val)
	settings_store.save_settings()
	_sync_dial_controls()
	sound_forge.play_ui_confirm(1.08 if next_val else 0.88)
	if next_val:
		_trigger_desk_shake(2.0, 0.08)


func _on_beat_step_pressed(delta_ms: int) -> void:
	var next_ms: int = settings_store.get_beat_offset_ms() + delta_ms
	settings_store.set_beat_offset_ms(next_ms)
	settings_store.save_settings()
	_sync_dial_controls()
	sound_forge.play_ui_confirm(1.0)


func _on_sfx_slider_changed(new_val: float) -> void:
	settings_store.set_sfx_volume(new_val)
	sound_forge.set_sfx_volume(new_val)
	sfx_value_label.text = "%d%%" % int(round(settings_store.get_sfx_volume() * 100.0))


func _on_sfx_slider_drag_ended(_final_val: float) -> void:
	settings_store.save_settings()
	sound_forge.play_ui_confirm(1.0)


func _on_beat_slider_changed(new_val: float) -> void:
	var beat_ms: int = int(round(new_val))
	settings_store.set_beat_offset_ms(beat_ms)
	var clamped_ms: int = settings_store.get_beat_offset_ms()
	var sign_str: String = "+" if clamped_ms >= 0 else ""
	beat_value_label.text = "%s%d MS" % [sign_str, clamped_ms]


func _on_beat_slider_drag_ended(_final_val: float) -> void:
	settings_store.save_settings()
	sound_forge.play_ui_confirm(1.0)
