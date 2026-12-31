class_name ForgeScreen
extends Control

## Untimed woodcut Forge upgrade break screen between Rounds 1->2, 2->3, and 3->4.
## Supports direct single-tap selection on any card, desktop 1/2/3 shortcuts,
## and safe BACK + SPACE / <- exit (auto-saved at phase="FORGE").

signal upgrade_chosen(upgrade_id: String)
signal exit_to_title_requested
signal shake_requested(strength_px: float, duration_sec: float)

const CONFIRM_DELAY_SEC: float = 0.20

@onready var forge_frame: WoodcutPanel = $ForgeFrame
@onready var back_btn: Button = $ForgeFrame/ForgeMargin/ForgeVBox/HeaderRow/BackBtn
@onready var header_title: Label = $ForgeFrame/ForgeMargin/ForgeVBox/HeaderRow/HeaderTitle
@onready var next_badge: Label = $ForgeFrame/ForgeMargin/ForgeVBox/HeaderRow/NextBadge
@onready var hp_label: Label = $ForgeFrame/ForgeMargin/ForgeVBox/StatsRow/HpLabel
@onready var score_label: Label = $ForgeFrame/ForgeMargin/ForgeVBox/StatsRow/ScoreLabel
@onready var owned_label: Label = $ForgeFrame/ForgeMargin/ForgeVBox/OwnedLabel
@onready var prompt_label: Label = $ForgeFrame/ForgeMargin/ForgeVBox/PromptLabel
@onready var cards_vbox: VBoxContainer = $ForgeFrame/ForgeMargin/ForgeVBox/CardsVBox
@onready var card_0: CarvedBlock = $ForgeFrame/ForgeMargin/ForgeVBox/CardsVBox/Card0
@onready var card_1: CarvedBlock = $ForgeFrame/ForgeMargin/ForgeVBox/CardsVBox/Card1
@onready var card_2: CarvedBlock = $ForgeFrame/ForgeMargin/ForgeVBox/CardsVBox/Card2
@onready var fallback_continue_btn: Button = $ForgeFrame/ForgeMargin/ForgeVBox/FallbackContinueBtn
@onready var footer_hint: Label = $ForgeFrame/ForgeMargin/ForgeVBox/FooterHint

var _sound_forge: SoundForge = null
var _run_state: RunState = null
var _cards: Array[CarvedBlock] = []
var _offers: Array[Dictionary] = []
var _selecting: bool = false
var _typed_back: String = ""


func _ready() -> void:
	_cards = [card_0, card_1, card_2]
	back_btn.pressed.connect(_on_back_pressed)
	fallback_continue_btn.pressed.connect(_on_fallback_continue_pressed)
	for idx in range(_cards.size()):
		var card: CarvedBlock = _cards[idx]
		card.gui_input.connect(_on_card_gui_input.bind(idx))


func setup(forge: SoundForge) -> void:
	_sound_forge = forge


func open_forge(state: RunState, healed_amount: int) -> void:
	_run_state = state
	_selecting = false
	_typed_back = ""

	if state == null:
		return

	var next_round: int = clampi(state.current_round, 2, 4)
	var cleared_round: int = maxi(1, next_round - 1)
	var accent_col: Color = PaletteManager.relic_color(next_round)

	forge_frame.outer_border_color = PaletteManager.frame_border_color(next_round)
	forge_frame.inner_rule_color = PaletteManager.frame_inner_color(next_round)
	forge_frame.queue_redraw()

	header_title.text = "THE FORGE"
	header_title.add_theme_color_override("font_color", PaletteManager.BONE)
	next_badge.text = "NEXT: BOSS" if next_round >= 4 else ("NEXT: R%d" % next_round)
	next_badge.add_theme_color_override("font_color", accent_col)

	if healed_amount > 0:
		hp_label.text = "HP %d/%d (+%d)" % [state.player_hp, RunState.MAX_HP, healed_amount]
	else:
		hp_label.text = "HP %d/%d" % [state.player_hp, RunState.MAX_HP]
	score_label.text = "SCORE %s" % ScoreEngine.format_commas(state.total_score)

	if state.owned_upgrades.is_empty():
		owned_label.text = "FORGED: NONE"
	else:
		var names: Array[String] = []
		for uid in state.owned_upgrades:
			names.append(UpgradeCatalog.get_short_name(uid))
		owned_label.text = "FORGED: %s" % " · ".join(names)

	# Keep previously rolled offers on LOAD resume so players cannot save-scum rerolls.
	if state.forge_offers.is_empty():
		state.forge_offers = UpgradeCatalog.pick_offers(state.forge_rng, state.owned_upgrades, state.key_brands, 3)
	state.phase = "FORGE"
	state.save_to_disk()

	_offers = state.forge_offers
	_render_cards(next_round, cleared_round)
	footer_hint.text = "AUTO-SAVED · TAP CARD OR BACK + SPACE"


func _render_cards(next_round: int, cleared_round: int) -> void:
	var accent_col: Color = PaletteManager.relic_color(next_round)
	if _offers.is_empty():
		cards_vbox.visible = false
		fallback_continue_btn.visible = true
		prompt_label.text = "ROUND %d CLEARED · ALL FORGED" % cleared_round
		return

	cards_vbox.visible = true
	fallback_continue_btn.visible = false
	prompt_label.text = "ROUND %d CLEARED · TAP AN UPGRADE" % cleared_round

	for idx in range(_cards.size()):
		var card: CarvedBlock = _cards[idx]
		if idx >= _offers.size():
			card.visible = false
			continue
		var offer: Dictionary = _offers[idx]
		card.visible = true
		card.palette_round = next_round
		card.gild_active = false
		card.rim_flash = 0.0
		card.press_drop_px = 0.0
		card.rim_color = PaletteManager.BONE
		card.lip_color = PaletteManager.BEVEL
		card.queue_redraw()

		var title_lbl: Label = card.get_node_or_null("VBox/TopRow/TitleLabel") as Label
		var tag_lbl: Label = card.get_node_or_null("VBox/TopRow/TagLabel") as Label
		var desc_lbl: Label = card.get_node_or_null("VBox/DescLabel") as Label

		var title_str: String = str(offer.get("title", "UPGRADE"))
		var kind_str: String = str(offer.get("kind", "DECREE"))
		var bind_ch: String = str(offer.get("bind_letter", ""))
		var desc_str: String = str(offer.get("desc", ""))

		if title_lbl != null:
			title_lbl.text = "%d. %s" % [idx + 1, title_str]
			title_lbl.add_theme_color_override("font_color", PaletteManager.BONE)
		if tag_lbl != null:
			if bind_ch != "":
				tag_lbl.text = "[KEY: %s]" % bind_ch
			else:
				tag_lbl.text = "[%s]" % kind_str
			tag_lbl.add_theme_color_override("font_color", accent_col if next_round >= 3 else PaletteManager.BEVEL)
		if desc_lbl != null:
			desc_lbl.text = desc_str
			desc_lbl.add_theme_color_override("font_color", PaletteManager.BEVEL)


func handle_key_pressed(key_id: String) -> void:
	if not visible or _selecting:
		return

	if key_id == "BACK":
		if not _typed_back.is_empty():
			_typed_back = _typed_back.substr(0, _typed_back.length() - 1)
			if _sound_forge != null:
				_sound_forge.play_backspace_tick()
		else:
			if _sound_forge != null:
				_sound_forge.play_dull_tink()
		_refresh_back_hint()
		return

	if key_id == "SPACE":
		if _typed_back == "BACK":
			if _sound_forge != null:
				_sound_forge.play_space_thock()
				_sound_forge.play_seal_chord()
			_typed_back = ""
			exit_to_title_requested.emit()
		else:
			if _sound_forge != null:
				_sound_forge.play_dull_tink()
			_typed_back = ""
			_refresh_back_hint()
		return

	if key_id.length() == 1 and _typed_back.length() < 4:
		var candidate: String = _typed_back + key_id
		if "BACK".begins_with(candidate):
			_typed_back = candidate
			if _sound_forge != null:
				_sound_forge.play_type_click(_typed_back.length() - 1)
		else:
			_typed_back = ""
			if _sound_forge != null:
				_sound_forge.play_dull_tink()
		_refresh_back_hint()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or _selecting:
		return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo or ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed:
		return
	var chosen_idx: int = -1
	if ke.keycode == KEY_1:
		chosen_idx = 0
	elif ke.keycode == KEY_2:
		chosen_idx = 1
	elif ke.keycode == KEY_3:
		chosen_idx = 2
	if chosen_idx >= 0 and chosen_idx < _offers.size():
		get_viewport().set_input_as_handled()
		_select_offer(chosen_idx)


func _on_card_gui_input(event: InputEvent, card_idx: int) -> void:
	if not visible or _selecting or card_idx >= _offers.size():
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

	var card: CarvedBlock = _cards[card_idx]
	card.accept_event()
	_select_offer(card_idx)


func _select_offer(card_idx: int) -> void:
	if _selecting or _run_state == null or card_idx < 0 or card_idx >= _offers.size():
		return
	_selecting = true

	var chosen: Dictionary = _offers[card_idx]
	var chosen_id: String = str(chosen.get("id", ""))
	var card: CarvedBlock = _cards[card_idx]
	card.set_visual_drop(3.0, 1.0)
	card.gild_active = true
	card.queue_redraw()

	if _sound_forge != null:
		_sound_forge.play_forge_anvil()
	shake_requested.emit(4.2, 0.16)

	UpgradeCatalog.apply_offer(_run_state, chosen)
	_run_state.phase = "ROUND"
	_run_state.forge_offers.clear()
	_run_state.reset_mid_round_fields()
	_run_state.save_to_disk()

	var tw: Tween = create_tween()
	tw.tween_property(card, "press_drop_px", 0.0, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "rim_flash", 0.0, 0.18)
	await get_tree().create_timer(CONFIRM_DELAY_SEC).timeout
	if not is_inside_tree():
		return
	upgrade_chosen.emit(chosen_id)


func _on_fallback_continue_pressed() -> void:
	if _selecting or _run_state == null:
		return
	_selecting = true
	if _sound_forge != null:
		_sound_forge.play_forge_anvil()
	_run_state.phase = "ROUND"
	_run_state.forge_offers.clear()
	_run_state.reset_mid_round_fields()
	_run_state.save_to_disk()
	upgrade_chosen.emit("")


func _on_back_pressed() -> void:
	if _selecting:
		return
	if _sound_forge != null:
		_sound_forge.play_ui_confirm(0.92)
	exit_to_title_requested.emit()


func _refresh_back_hint() -> void:
	if _typed_back == "BACK":
		footer_hint.text = "PRESS SPACE TO RETURN TO TITLE"
	elif _typed_back != "":
		footer_hint.text = "EXIT: %s..." % _typed_back
	else:
		footer_hint.text = "AUTO-SAVED · TAP CARD OR BACK + SPACE"
