class_name BeatPulseBar
extends Control

## Subtle 100 BPM soft-sync visual pulse rail across the Trial Arena status plaque.
## Two cold bone-frost ticks march inward toward a central notch every beat cycle.

const COLOR_ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)      # #0A0D0C
const COLOR_SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)       # #191F1D
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76
const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0

var _phase: float = 0.0
var _active: bool = false
var _hit_flash: float = 0.0
var _flash_on_beat: bool = false
var _flash_tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func set_beat_phase(phase: float, active: bool) -> void:
	_phase = clampf(phase, 0.0, 1.0)
	_active = active
	queue_redraw()


func trigger_hit_flash(on_beat: bool) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_on_beat = on_beat
	_hit_flash = 1.0 if on_beat else 0.45
	queue_redraw()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_hit_flash, _hit_flash, 0.0, 0.18 if on_beat else 0.10)


func _set_hit_flash(value: float) -> void:
	_hit_flash = value
	queue_redraw()


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 32 or h < 8:
		return

	var rail_h: int = mini(8, h - 4)
	var rail_y: int = int((h - rail_h) / 2)
	var cx: int = int(w / 2)

	# Recessed 1-bit track bed.
	_fill_px(0, rail_y, w, rail_h, COLOR_ABYSS)
	_fill_px(0, rail_y, w, 1, COLOR_BEVEL)
	_fill_px(0, rail_y + rail_h - 1, w, 1, COLOR_BEVEL)
	_fill_px(0, rail_y, 1, rail_h, COLOR_BEVEL)
	_fill_px(w - 1, rail_y, 1, rail_h, COLOR_BEVEL)

	# Beat-window guide zone around the central notch.
	var half_span: int = maxi(8, cx - 4)
	var window_half_w: int = int(round(float(half_span) * 0.22))
	var near_beat: bool = _active and (_phase < 0.14 or _phase > 0.86)
	var zone_col: Color = COLOR_SLATE
	if _hit_flash > 0.25 and _flash_on_beat:
		zone_col = COLOR_BEVEL
	_fill_px(cx - window_half_w, rail_y + 2, window_half_w * 2, rail_h - 4, zone_col)

	# Subtle tick marks flanking center.
	_fill_px(cx - window_half_w, rail_y + 1, 1, rail_h - 2, COLOR_BEVEL)
	_fill_px(cx + window_half_w, rail_y + 1, 1, rail_h - 2, COLOR_BEVEL)

	# Marching inward 3x8 cold bone-frost beat ticks.
	if _active:
		var travel: float = _phase
		var dist_from_center: int = int(round((1.0 - travel) * float(half_span - 2)))
		var tick_h: int = maxi(6, rail_h)
		var tick_y: int = int((h - tick_h) / 2)
		var tick_col: Color = COLOR_BONE if travel > 0.45 else COLOR_BEVEL
		if near_beat:
			tick_col = COLOR_BONE

		var lx: int = cx - dist_from_center - 1
		var rx: int = cx + dist_from_center - 1
		_fill_px(lx, tick_y, 3, tick_h, tick_col)
		_fill_px(rx, tick_y, 3, tick_h, tick_col)

	# Central carved notch / diamond gate.
	var notch_bright: bool = near_beat or (_hit_flash > 0.20 and _flash_on_beat)
	var notch_col: Color = COLOR_BONE if notch_bright else COLOR_BEVEL
	var notch_w: int = 6 if notch_bright else 4
	var notch_x: int = cx - int(notch_w / 2)
	_fill_px(notch_x, 0, notch_w, h, COLOR_ABYSS)
	_fill_px(notch_x + 1, 0, notch_w - 2, h, notch_col)
	if notch_bright:
		_fill_px(cx - 4, int(h / 2) - 1, 8, 2, COLOR_BONE)
	else:
		_fill_px(cx - 1, 2, 2, h - 4, COLOR_BONE)


func _fill_px(x: int, y: int, rw: int, rh: int, col: Color) -> void:
	if rw <= 0 or rh <= 0:
		return
	draw_rect(Rect2(Vector2(float(x), float(y)), Vector2(float(rw), float(rh))), col, true)
