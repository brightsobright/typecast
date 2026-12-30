@tool
extends PanelContainer

## Procedural 1-bit woodcut frame overlay for PanelContainer.
## Draws integer-snapped double-ruled borders, corner rivets, and optional
## horizontal border hatching using the cold-stark Round 1 palette.
## Strictly gl_compatibility-safe (CanvasItem draw_rect/draw_line only).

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

@export var recessed: bool = false:
	set(value):
		recessed = value
		queue_redraw()

@export var inner_rule_inset: int = 3:
	set(value):
		inner_rule_inset = maxi(2, value)
		queue_redraw()

@export var outer_border_color: Color = COLOR_BEVEL:
	set(value):
		outer_border_color = value
		queue_redraw()

@export var inner_rule_color: Color = COLOR_BONE:
	set(value):
		inner_rule_color = value
		queue_redraw()

@export var hatch_color: Color = Color(0.427451, 0.482353, 0.462745, 0.35):
	set(value):
		hatch_color = value
		queue_redraw()


func _ready() -> void:
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 12 or h < 12:
		return

	# Subtle recessed or raised slate fill inside the carved rules.
	var fill_color: Color = COLOR_ABYSS if recessed else COLOR_SLATE
	draw_rect(Rect2(Vector2(1.0, 1.0), Vector2(float(w - 2), float(h - 2))), fill_color, true)

	# Outer woodcut rule (1px crisp border).
	draw_rect(Rect2(Vector2(0.0, 0.0), Vector2(float(w), float(h))), outer_border_color, false, 1.0)

	# Inner woodcut double-rule hairline.
	var inset: int = mini(inner_rule_inset, mini(w / 4, h / 4))
	var inner_w: int = w - inset * 2
	var inner_h: int = h - inset * 2
	if inner_w > 4 and inner_h > 4:
		var rule_alpha: float = 0.45 if recessed else 0.72
		var rule_col: Color = Color(inner_rule_color.r, inner_rule_color.g, inner_rule_color.b, rule_alpha)
		draw_rect(
			Rect2(Vector2(float(inset), float(inset)), Vector2(float(inner_w), float(inner_h))),
			rule_col,
			false,
			1.0
		)

	# Optional crisp horizontal woodcut border hatching along top and bottom bands.
	if show_hatching and w > 24 and h > 20:
		var hatch_y_top: float = float(inset + 2)
		var hatch_y_bot: float = float(h - inset - 3)
		var x_pos: int = inset + 4
		var x_end: int = w - inset - 4
		while x_pos + 3 <= x_end:
			draw_line(
				Vector2(float(x_pos), hatch_y_top),
				Vector2(float(x_pos + 2), hatch_y_top),
				hatch_color,
				1.0
			)
			draw_line(
				Vector2(float(x_pos), hatch_y_bot),
				Vector2(float(x_pos + 2), hatch_y_bot),
				hatch_color,
				1.0
			)
			x_pos += 5

	# Four 2x2 pixel corner rivets framed by a 1px abyss shadow dot.
	if show_rivets and w >= 18 and h >= 18:
		var r_off: int = maxi(2, inset + 2)
		var rivet_positions: Array[Vector2] = [
			Vector2(float(r_off), float(r_off)),
			Vector2(float(w - r_off - 2), float(r_off)),
			Vector2(float(r_off), float(h - r_off - 2)),
			Vector2(float(w - r_off - 2), float(h - r_off - 2)),
		]
		for pos in rivet_positions:
			# Recessed shadow behind rivet.
			draw_rect(Rect2(pos + Vector2(1.0, 1.0), Vector2(2.0, 2.0)), COLOR_ABYSS, true)
			# Iron-bone rivet head.
			draw_rect(Rect2(pos, Vector2(2.0, 2.0)), COLOR_BONE, true)
