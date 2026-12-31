@tool
class_name WoodcutMeter
extends Control

## Lightweight 1-bit pixel progress meter for Enemy HP, Attack Fuse, and Player HP.
## Replaces default Godot ProgressBar so zero default grey UI ever appears.

@export var ratio: float = 1.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var fill_color: Color = Color(0.862745, 0.901961, 0.878431, 1.0):
	set(value):
		fill_color = value
		queue_redraw()

@export var border_color: Color = Color(0.427451, 0.482353, 0.462745, 1.0):
	set(value):
		border_color = value
		queue_redraw()

@export var bg_color: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0):
	set(value):
		bg_color = value
		queue_redraw()

@export var segment_count: int = 0:
	set(value):
		segment_count = maxi(0, value)
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 8 or h < 4:
		return

	# Recessed abyss bed + 1px carved frame.
	_fill_px(0, 0, w, h, bg_color)
	_fill_px(0, 0, w, 1, border_color)
	_fill_px(0, h - 1, w, 1, border_color)
	_fill_px(0, 0, 1, h, border_color)
	_fill_px(w - 1, 0, 1, h, border_color)

	var inner_x: int = 2
	var inner_y: int = 2
	var inner_w: int = w - 4
	var inner_h: int = h - 4
	if inner_w <= 0 or inner_h <= 0:
		return

	var fill_w: int = int(round(float(inner_w) * clampf(ratio, 0.0, 1.0)))
	if fill_w > 0:
		_fill_px(inner_x, inner_y, fill_w, inner_h, fill_color)
		# Crisp 1px top catch-light when bar is tall enough.
		if inner_h >= 4:
			var glint_col: Color = Color(
				minf(1.0, fill_color.r + 0.14),
				minf(1.0, fill_color.g + 0.14),
				minf(1.0, fill_color.b + 0.14),
				fill_color.a
			)
			_fill_px(inner_x, inner_y, fill_w, 1, glint_col)

	# Optional engraved vertical divider ticks across the bar.
	if segment_count > 1:
		for s in range(1, segment_count):
			var tx: int = inner_x + int(round((float(inner_w) * float(s)) / float(segment_count)))
			if tx > inner_x and tx < inner_x + inner_w:
				_fill_px(tx, inner_y, 1, inner_h, bg_color)


func _fill_px(x: int, y: int, rw: int, rh: int, col: Color) -> void:
	if rw <= 0 or rh <= 0:
		return
	draw_rect(Rect2(Vector2(float(x), float(y)), Vector2(float(rw), float(rh))), col, true)
