@tool
class_name WoodcutSlider
extends Control

## Custom 1-bit carved woodcut slider strictly in the Round 1 cold-stark palette.
## Supports Android multi-touch (press/drag/release with touch index tracking) and
## PC mouse clicks while ignoring emulated mouse-from-touch duplicates (device < 0).

signal value_changed(new_value: float)
signal drag_ended(final_value: float)

const COLOR_ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)      # #0A0D0C
const COLOR_SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)       # #191F1D
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76
const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0

const TRACK_PAD_X: int = 6
const TRACK_H: int = 8
const THUMB_W: int = 12
const THUMB_H: int = 18

@export var min_value: float = 0.0:
	set(val):
		min_value = val
		value = _snap_clamp(value)
		queue_redraw()

@export var max_value: float = 1.0:
	set(val):
		max_value = val
		value = _snap_clamp(value)
		queue_redraw()

@export var step: float = 0.05:
	set(val):
		step = maxf(0.001, val)
		value = _snap_clamp(value)
		queue_redraw()

@export var value: float = 0.85:
	set(val):
		value = _snap_clamp(val)
		queue_redraw()

@export var show_center_notch: bool = false:
	set(val):
		show_center_notch = val
		queue_redraw()

var _is_dragging: bool = false
var _active_touch_idx: int = -1
var _mouse_dragging: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func set_value_no_signal(new_val: float) -> void:
	value = _snap_clamp(new_val)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if not _is_dragging:
				_is_dragging = true
				_active_touch_idx = touch.index
				_update_from_local_x(touch.position.x)
				queue_redraw()
			accept_event()
		elif _is_dragging and touch.index == _active_touch_idx:
			_is_dragging = false
			_active_touch_idx = -1
			drag_ended.emit(value)
			queue_redraw()
			accept_event()
		return

	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if _is_dragging and drag.index == _active_touch_idx:
			_update_from_local_x(drag.position.x)
			accept_event()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device < 0:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_dragging = true
				_mouse_dragging = true
				_update_from_local_x(mb.position.x)
				queue_redraw()
			elif _mouse_dragging:
				_is_dragging = false
				_mouse_dragging = false
				drag_ended.emit(value)
				queue_redraw()
			accept_event()
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.device < 0:
			return
		if _mouse_dragging:
			_update_from_local_x(mm.position.x)
			accept_event()


func _input(event: InputEvent) -> void:
	# Release guard if finger/mouse leaves control bounds before lifting.
	if not _is_dragging:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if (not touch.pressed or touch.canceled) and touch.index == _active_touch_idx:
			_is_dragging = false
			_active_touch_idx = -1
			drag_ended.emit(value)
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device >= 0 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _mouse_dragging:
			_is_dragging = false
			_mouse_dragging = false
			drag_ended.emit(value)
			queue_redraw()


func _update_from_local_x(local_x: float) -> void:
	var w: float = maxf(1.0, size.x)
	var track_left: float = float(TRACK_PAD_X)
	var track_w: float = maxf(1.0, w - float(TRACK_PAD_X * 2))
	var t: float = clampf((local_x - track_left) / track_w, 0.0, 1.0)
	var raw_val: float = lerpf(min_value, max_value, t)
	var next_val: float = _snap_clamp(raw_val)
	if absf(next_val - value) > 0.0001:
		value = next_val
		value_changed.emit(value)
		queue_redraw()


func _snap_clamp(raw_val: float) -> float:
	var lo: float = minf(min_value, max_value)
	var hi: float = maxf(min_value, max_value)
	var clamped: float = clampf(raw_val, lo, hi)
	if step > 0.0:
		var steps: float = round((clamped - lo) / step)
		clamped = clampf(lo + steps * step, lo, hi)
	return clamped


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < TRACK_PAD_X * 2 + 8 or h < THUMB_H:
		return

	var track_x: int = TRACK_PAD_X
	var track_w: int = w - TRACK_PAD_X * 2
	var track_y: int = int((h - TRACK_H) / 2)

	# Recessed woodcut trough outline and abyss bed.
	_fill_px(track_x, track_y, track_w, TRACK_H, COLOR_ABYSS)
	_fill_px(track_x, track_y, track_w, 1, COLOR_BEVEL)
	_fill_px(track_x, track_y + TRACK_H - 1, track_w, 1, COLOR_BEVEL)
	_fill_px(track_x, track_y, 1, TRACK_H, COLOR_BEVEL)
	_fill_px(track_x + track_w - 1, track_y, 1, TRACK_H, COLOR_BEVEL)

	var span: float = maxf(0.0001, max_value - min_value)
	var ratio: float = clampf((value - min_value) / span, 0.0, 1.0)
	var thumb_cx: int = track_x + int(round(ratio * float(track_w - 1)))

	# Active bone-frost bar fill.
	var fill_y: int = track_y + 2
	var fill_h: int = TRACK_H - 4
	if show_center_notch:
		var center_x: int = track_x + int(round(0.5 * float(track_w - 1)))
		var fx0: int = mini(center_x, thumb_cx)
		var fx1: int = maxi(center_x, thumb_cx)
		if fx1 > fx0:
			_fill_px(fx0, fill_y, fx1 - fx0, fill_h, COLOR_BONE)
		# Carved 2px center zero notch above and below track.
		_fill_px(center_x - 1, track_y - 3, 2, TRACK_H + 6, COLOR_BEVEL)
		_fill_px(center_x - 1, track_y - 2, 2, 2, COLOR_BONE)
		_fill_px(center_x - 1, track_y + TRACK_H, 2, 2, COLOR_BONE)
	else:
		var fill_w: int = maxi(0, thumb_cx - (track_x + 2))
		if fill_w > 0:
			_fill_px(track_x + 2, fill_y, fill_w, fill_h, COLOR_BONE)
			var tx: int = track_x + 10
			while tx < track_x + 2 + fill_w - 1:
				_fill_px(tx, fill_y, 1, fill_h, COLOR_SLATE)
				tx += 8

	# Carved lead-type thumb handle.
	var th_x: int = clampi(thumb_cx - int(THUMB_W / 2), 0, w - THUMB_W)
	var th_y: int = int((h - THUMB_H) / 2)

	# Drop shadow beneath thumb.
	_fill_px(th_x + 1, th_y + 2, THUMB_W, THUMB_H - 1, COLOR_ABYSS)
	# Solid abyss core with thick 2px bone rim.
	_fill_px(th_x, th_y, THUMB_W, THUMB_H, COLOR_ABYSS)
	_fill_px(th_x, th_y, THUMB_W, 2, COLOR_BONE)
	_fill_px(th_x, th_y + THUMB_H - 2, THUMB_W, 2, COLOR_BONE)
	_fill_px(th_x, th_y, 2, THUMB_H, COLOR_BONE)
	_fill_px(th_x + THUMB_W - 2, th_y, 2, THUMB_H, COLOR_BONE)
	# Pedestal lower bevel line on thumb.
	_fill_px(th_x + 2, th_y + THUMB_H - 3, THUMB_W - 4, 1, COLOR_BEVEL)

	# Center tactile pip (bright bone while actively dragging).
	var pip_col: Color = COLOR_BONE if _is_dragging else COLOR_BEVEL
	_fill_px(th_x + 4, th_y + 7, 4, 4, pip_col)


func _fill_px(x: int, y: int, rw: int, rh: int, col: Color) -> void:
	if rw <= 0 or rh <= 0:
		return
	draw_rect(Rect2(Vector2(float(x), float(y)), Vector2(float(rw), float(rh))), col, true)
