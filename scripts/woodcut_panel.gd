@tool
class_name WoodcutPanel
extends PanelContainer

## Procedural 1-bit carved woodcut bookplate & trough frame for PanelContainer.
## Uses strictly integer-snapped filled draw_rect() strips in the cold-stark
## Round 1 palette. Fully gl_compatibility-safe.

const COLOR_ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)      # #0A0D0C
const COLOR_SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)       # #191F1D
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76
const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0

@export var show_rivets: bool = true:
	set(value):
		show_rivets = value
		queue_redraw()

@export var show_hatching: bool = false:
	set(value):
		show_hatching = value
		queue_redraw()

@export var show_corner_brackets: bool = true:
	set(value):
		show_corner_brackets = value
		queue_redraw()

@export var show_notched_corners: bool = true:
	set(value):
		show_notched_corners = value
		queue_redraw()

@export var recessed: bool = false:
	set(value):
		recessed = value
		queue_redraw()

@export var trough_mode: bool = false:
	set(value):
		trough_mode = value
		queue_redraw()

@export var outer_border_width: int = 2:
	set(value):
		outer_border_width = maxi(1, value)
		queue_redraw()

@export var bottom_drop_height: int = 3:
	set(value):
		bottom_drop_height = maxi(0, value)
		queue_redraw()

@export var inner_rule_inset: int = 4:
	set(value):
		inner_rule_inset = maxi(2, value)
		queue_redraw()

@export var outer_border_color: Color = COLOR_BONE:
	set(value):
		outer_border_color = value
		queue_redraw()

@export var inner_rule_color: Color = COLOR_BEVEL:
	set(value):
		inner_rule_color = value
		queue_redraw()

@export var hatch_color: Color = Color(0.427451, 0.482353, 0.462745, 0.42):
	set(value):
		hatch_color = value
		queue_redraw()

@export var fill_override_enabled: bool = false:
	set(value):
		fill_override_enabled = value
		queue_redraw()

@export var fill_override_color: Color = COLOR_ABYSS:
	set(value):
		fill_override_color = value
		queue_redraw()


func _ready() -> void:
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 14 or h < 14:
		return

	if trough_mode:
		_draw_composing_trough(w, h)
		return

	var drop_h: int = mini(bottom_drop_height, maxi(0, h / 6))
	var body_h: int = h - drop_h
	var bw: int = mini(outer_border_width, mini(w / 6, body_h / 6))

	# Heavy Abyss Black drop gutter grounding the bookplate.
	if drop_h > 0:
		_fill_px(0, body_h, w, drop_h, COLOR_ABYSS)

	# Interior slate or abyss fill.
	var fill_col: Color = COLOR_ABYSS if recessed else COLOR_SLATE
	if fill_override_enabled:
		fill_col = fill_override_color
	_fill_px(0, 0, w, body_h, fill_col)

	# Bold integer-snapped outer woodcut frame strips.
	_fill_px(0, 0, w, bw, outer_border_color)
	_fill_px(0, body_h - bw, w, bw, outer_border_color)
	_fill_px(0, 0, bw, body_h, outer_border_color)
	_fill_px(w - bw, 0, bw, body_h, outer_border_color)

	# Optional 2x2 notched stone outer corners with stepped inner miters.
	if show_notched_corners and w >= 20 and body_h >= 20:
		_fill_px(0, 0, 2, 2, COLOR_ABYSS)
		_fill_px(w - 2, 0, 2, 2, COLOR_ABYSS)
		_fill_px(0, body_h - 2, 2, 2, COLOR_ABYSS)
		_fill_px(w - 2, body_h - 2, 2, 2, COLOR_ABYSS)
		_fill_px(bw, bw, 1, 1, outer_border_color)
		_fill_px(w - bw - 1, bw, 1, 1, outer_border_color)
		_fill_px(bw, body_h - bw - 1, 1, 1, outer_border_color)
		_fill_px(w - bw - 1, body_h - bw - 1, 1, 1, outer_border_color)

	# Dark moat & crisp inner double-rule frame.
	var inset: int = mini(maxi(bw + 2, inner_rule_inset), mini(w / 4, body_h / 4))
	var inner_w: int = w - inset * 2
	var inner_h: int = body_h - inset * 2
	if inner_w > 6 and inner_h > 6:
		# Crisp 1px Abyss moat immediately inside outer frame when room allows.
		if inset > bw:
			_fill_px(bw, bw, w - bw * 2, 1, COLOR_ABYSS)
			_fill_px(bw, body_h - bw - 1, w - bw * 2, 1, COLOR_ABYSS)
			_fill_px(bw, bw, 1, body_h - bw * 2, COLOR_ABYSS)
			_fill_px(w - bw - 1, bw, 1, body_h - bw * 2, COLOR_ABYSS)
		_fill_px(inset, inset, inner_w, 1, inner_rule_color)
		_fill_px(inset, body_h - inset - 1, inner_w, 1, inner_rule_color)
		_fill_px(inset, inset, 1, inner_h, inner_rule_color)
		_fill_px(w - inset - 1, inset, 1, inner_h, inner_rule_color)

	# Subtle horizontal woodcut shadow hatching along inner top and bottom bands.
	if show_hatching and w > 34 and body_h > 28:
		var hatch_pad: int = inset + (9 if show_corner_brackets else 6)
		var x_end: int = w - hatch_pad
		var top_y1: int = inset + 2
		var top_y2: int = inset + 4
		var bot_y1: int = body_h - inset - 3
		var bot_y2: int = body_h - inset - 5
		var hx: int = hatch_pad
		while hx + 3 <= x_end:
			_fill_px(hx, top_y1, 3, 1, hatch_color)
			_fill_px(hx + 2, top_y2, 2, 1, Color(hatch_color.r, hatch_color.g, hatch_color.b, hatch_color.a * 0.65))
			_fill_px(hx, bot_y1, 3, 1, hatch_color)
			_fill_px(hx + 2, bot_y2, 2, 1, Color(hatch_color.r, hatch_color.g, hatch_color.b, hatch_color.a * 0.65))
			hx += 6

	# Carved 7px L-shaped corner brackets.
	if show_corner_brackets and w >= 28 and body_h >= 28:
		var blen: int = 7
		var bo: int = inset
		# Top-left
		_fill_px(bo + 1, bo + 1, blen, 2, COLOR_ABYSS)
		_fill_px(bo + 1, bo + 1, 2, blen, COLOR_ABYSS)
		_fill_px(bo, bo, blen, 2, COLOR_BONE)
		_fill_px(bo, bo, 2, blen, COLOR_BONE)
		# Top-right
		_fill_px(w - bo - blen - 1, bo + 1, blen, 2, COLOR_ABYSS)
		_fill_px(w - bo - 3, bo + 1, 2, blen, COLOR_ABYSS)
		_fill_px(w - bo - blen, bo, blen, 2, COLOR_BONE)
		_fill_px(w - bo - 2, bo, 2, blen, COLOR_BONE)
		# Bottom-left
		_fill_px(bo + 1, body_h - bo - 2, blen, 2, COLOR_ABYSS)
		_fill_px(bo + 1, body_h - bo - blen, 2, blen, COLOR_ABYSS)
		_fill_px(bo, body_h - bo - 2, blen, 2, COLOR_BONE)
		_fill_px(bo, body_h - bo - blen, 2, blen, COLOR_BONE)
		# Bottom-right
		_fill_px(w - bo - blen - 1, body_h - bo - 2, blen, 2, COLOR_ABYSS)
		_fill_px(w - bo - 3, body_h - bo - blen, 2, blen, COLOR_ABYSS)
		_fill_px(w - bo - blen, body_h - bo - 2, blen, 2, COLOR_BONE)
		_fill_px(w - bo - 2, body_h - bo - blen, 2, blen, COLOR_BONE)

	# Carved 3x3 stone corner rivets with Abyss shadow backing.
	if show_rivets and w >= 24 and body_h >= 24:
		var r_off: int = inset + (3 if show_corner_brackets else 2)
		var rivet_coords: Array[Vector2i] = [
			Vector2i(r_off, r_off),
			Vector2i(w - r_off - 3, r_off),
			Vector2i(r_off, body_h - r_off - 3),
			Vector2i(w - r_off - 3, body_h - r_off - 3),
		]
		for rc in rivet_coords:
			_fill_px(rc.x + 1, rc.y + 1, 2, 2, COLOR_ABYSS)
			_fill_px(rc.x, rc.y, 2, 2, COLOR_BONE)
			_fill_px(rc.x + 2, rc.y + 2, 1, 1, COLOR_BEVEL)


func _draw_composing_trough(w: int, h: int) -> void:
	# Recessed lead-type channel bed.
	var bed_col: Color = fill_override_color if fill_override_enabled else COLOR_SLATE
	_fill_px(0, 0, w, h, bed_col)

	# Subtle horizontal woodcut ink hatching across the channel bed.
	if show_hatching:
		var hy: int = 6
		while hy < h - 5:
			var hx: int = 8
			while hx + 5 < w - 7:
				_fill_px(hx, hy, 5, 1, Color(COLOR_ABYSS.r, COLOR_ABYSS.g, COLOR_ABYSS.b, 0.55))
				hx += 9
			hy += 4

	# Bold top & bottom bone rails with inner carved cast shadow and catch-light.
	_fill_px(0, 0, w, 2, COLOR_BONE)
	_fill_px(2, 2, w - 4, 2, COLOR_ABYSS)
	_fill_px(2, h - 3, w - 4, 1, COLOR_BEVEL)
	_fill_px(0, h - 2, w, 2, COLOR_BONE)

	# Heavy left and right composing-stick end-stops.
	_fill_px(0, 0, 2, h, COLOR_BONE)
	_fill_px(2, 2, 2, h - 4, COLOR_ABYSS)
	_fill_px(4, 3, 1, h - 6, COLOR_BEVEL)

	_fill_px(w - 2, 0, 2, h, COLOR_BONE)
	_fill_px(w - 4, 2, 2, h - 4, COLOR_ABYSS)
	_fill_px(w - 5, 3, 1, h - 6, COLOR_BEVEL)


func _fill_px(x: int, y: int, rw: int, rh: int, col: Color) -> void:
	if rw <= 0 or rh <= 0:
		return
	draw_rect(Rect2(Vector2(float(x), float(y)), Vector2(float(rw), float(rh))), col, true)
