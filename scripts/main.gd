extends Control

## Typecast — Milestone 1 PR #1.5 1-Bit Woodcut Title Card.
## Purely visual portrait bookplate, procedural woodcut artwork, safe-area
## framing, and ambient motion. Input router, audio, and haptics arrive in PR #2.

const MAX_TOME_WIDTH: float = 360.0
const MOBILE_SIDE_PADDING: int = 10
const DESKTOP_SIDE_PADDING: int = 10
const VERTICAL_PADDING: int = 8

const CASTLE_ART_W: int = 332
const CASTLE_ART_H: int = 116
const BACKDROP_TILE_SIZE: int = 64
const DIVIDER_W: int = 332
const DIVIDER_H: int = 8

const VIGNETTE_BASE_ALPHA: float = 0.03
const VIGNETTE_PEAK_ALPHA: float = 0.10

@onready var backdrop_pattern: TextureRect = $BackdropPattern
@onready var safe_area_margin: MarginContainer = $SafeAreaMargin
@onready var dust_motes: CPUParticles2D = $AmbientLayer/DustMotes
@onready var candle_vignette: ColorRect = $AmbientLayer/CandleVignette
@onready var castle_art: TextureRect = $SafeAreaMargin/TomeColumn/TopZone/HeaderCluster/CastleFrame/CastleArtMargin/CastleArt
@onready var title_plaque: PanelContainer = $SafeAreaMargin/TomeColumn/TopZone/HeaderCluster/TitlePlaque
@onready var divider_top: TextureRect = $SafeAreaMargin/TomeColumn/MasonryDividerTop
@onready var divider_bottom: TextureRect = $SafeAreaMargin/TomeColumn/MasonryDividerBottom
@onready var stick_cursor: ColorRect = $SafeAreaMargin/TomeColumn/ComposingStickZone/StickMargin/StickContent/ComposingTrough/TroughMargin/TypeBlockRow/StickCursor

var _flicker_tween: Tween = null
var _crest_tween: Tween = null
var _cursor_tween: Tween = null


func _ready() -> void:
	_apply_woodcut_art()
	_update_layout_framing()
	_setup_ambient_motion()
	get_viewport().size_changed.connect(_update_layout_framing)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Interrupt safety stub: future sandglass timer and beat clock will auto-pause here.
		pass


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


func _setup_ambient_motion() -> void:
	if _flicker_tween != null and _flicker_tween.is_valid():
		_flicker_tween.kill()
	if _crest_tween != null and _crest_tween.is_valid():
		_crest_tween.kill()
	if _cursor_tween != null and _cursor_tween.is_valid():
		_cursor_tween.kill()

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

	# Crisp 1-bit pixel block cursor blink beside E in the composing stick.
	stick_cursor.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_cursor_tween = create_tween()
	_cursor_tween.set_loops()
	_cursor_tween.tween_interval(0.52)
	_cursor_tween.tween_property(stick_cursor, "modulate:a", 0.0, 0.0)
	_cursor_tween.tween_interval(0.42)
	_cursor_tween.tween_property(stick_cursor, "modulate:a", 1.0, 0.0)
