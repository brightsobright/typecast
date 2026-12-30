extends Control

## Typecast — Milestone 1 PR #1 Carved Boot Screen.
## Purely visual portrait frame, safe-area wrapper, and ambient layers.
## Typing, multi-touch input router, audio, and haptics arrive in PR #2.

const MAX_TOME_WIDTH: float = 360.0
const MOBILE_SIDE_PADDING: int = 10
const DESKTOP_SIDE_PADDING: int = 8
const VERTICAL_PADDING: int = 10

const VIGNETTE_BASE_ALPHA: float = 0.04
const VIGNETTE_PEAK_ALPHA: float = 0.14

@onready var safe_area_margin: MarginContainer = $SafeAreaMargin
@onready var dust_motes: CPUParticles2D = $AmbientLayer/DustMotes
@onready var candle_vignette: ColorRect = $AmbientLayer/CandleVignette
@onready var top_crest_plaque: PanelContainer = $SafeAreaMargin/TomeColumn/TopCrestPlaque

var _flicker_tween: Tween = null


func _ready() -> void:
	_update_layout_framing()
	_setup_candle_flicker()
	get_viewport().size_changed.connect(_update_layout_framing)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Interrupt safety stub: future sandglass timer and beat clock will auto-pause here.
		pass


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

	var margin_left: int = int(round(inset_left + extra_desktop_side)) + base_side_pad
	var margin_right: int = int(round(inset_right + extra_desktop_side)) + base_side_pad
	var margin_top: int = int(round(inset_top)) + VERTICAL_PADDING
	var margin_bottom: int = int(round(inset_bottom)) + VERTICAL_PADDING

	safe_area_margin.add_theme_constant_override("margin_left", margin_left)
	safe_area_margin.add_theme_constant_override("margin_right", margin_right)
	safe_area_margin.add_theme_constant_override("margin_top", margin_top)
	safe_area_margin.add_theme_constant_override("margin_bottom", margin_bottom)

	# Center drifting bone-dust motes across the full visible viewport.
	dust_motes.position = vp_size * 0.5
	dust_motes.emission_rect_extents = vp_size * 0.5


func _setup_candle_flicker() -> void:
	if _flicker_tween != null and _flicker_tween.is_valid():
		_flicker_tween.kill()

	var base_col: Color = candle_vignette.color
	candle_vignette.color = Color(base_col.r, base_col.g, base_col.b, VIGNETTE_BASE_ALPHA)

	_flicker_tween = create_tween()
	_flicker_tween.set_loops()
	_flicker_tween.tween_property(
		candle_vignette,
		"color:a",
		VIGNETTE_PEAK_ALPHA,
		1.4
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flicker_tween.tween_property(
		candle_vignette,
		"color:a",
		VIGNETTE_BASE_ALPHA,
		1.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Gentle breathing highlight on the top crest plaque border tint.
	var crest_tween: Tween = create_tween()
	crest_tween.set_loops()
	crest_tween.tween_property(
		top_crest_plaque,
		"modulate:a",
		0.94,
		1.9
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	crest_tween.tween_property(
		top_crest_plaque,
		"modulate:a",
		1.0,
		2.1
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
