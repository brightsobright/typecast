@tool
class_name CarvedBlock
extends PanelContainer

## Heavy dark carved 1-bit lead-type block, keycap, or stone menu chip.
## Draws integer-snapped pixel bevels, notched corners, corner glint, and
## thick pedestal drop-shadow strictly in the cold-stark Round 1 palette.

const COLOR_ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)      # #0A0D0C
const COLOR_SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)       # #191F1D
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76
const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0

@export var block_bg_color: Color = COLOR_ABYSS:
	set(value):
		block_bg_color = value
		queue_redraw()

@export var rim_color: Color = COLOR_BONE:
	set(value):
		rim_color = value
		queue_redraw()

@export var lip_color: Color = COLOR_BEVEL:
	set(value):
		lip_color = value
		queue_redraw()

@export var rim_width: int = 1:
	set(value):
		rim_width = maxi(1, value)
		queue_redraw()

@export var bottom_lip_height: int = 4:
	set(value):
		bottom_lip_height = maxi(1, value)
		queue_redraw()

@export var show_corner_glint: bool = true:
	set(value):
		show_corner_glint = value
		queue_redraw()

@export var notched_corners: bool = true:
	set(value):
		notched_corners = value
		queue_redraw()

@export var accent_highlight: bool = false:
	set(value):
		accent_highlight = value
		queue_redraw()

@export var space_ornaments: bool = false:
	set(value):
		space_ornaments = value
		queue_redraw()


func _ready() -> void:
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 10 or h < 10:
		return

	var lip_h: int = mini(bottom_lip_height, maxi(1, h / 3))
	var face_h: int = h - lip_h
	if face_h < 6:
		return

	var rw: int = mini(rim_width, mini(w / 5, face_h / 5))

	# Heavy carved pedestal & drop-shadow beneath the block face.
	_fill_px(1, face_h, w - 2, lip_h, COLOR_ABYSS)
	_fill_px(1, face_h, w - 2, 1, lip_color)
	if lip_h >= 3:
		_fill_px(2, face_h + 1, w - 4, 1, COLOR_SLATE)
	if lip_h >= 4:
		_fill_px(2, face_h + 2, w - 4, lip_h - 2, COLOR_ABYSS)
	# Frame side edges of the pedestal cleanly against the recessed tray bed.
	_fill_px(0, face_h, 1, lip_h, COLOR_ABYSS)
	_fill_px(w - 1, face_h, 1, lip_h, COLOR_ABYSS)

	# Dark carved keycap / lead-type face.
	var face_bg: Color = COLOR_SLATE if accent_highlight else block_bg_color
	_fill_px(0, 0, w, face_h, face_bg)

	# Crisp integer-snapped rim strips.
	_fill_px(0, 0, w, rw, rim_color)
	_fill_px(0, face_h - rw, w, rw, rim_color)
	_fill_px(0, 0, rw, face_h, rim_color)
	_fill_px(w - rw, 0, rw, face_h, rim_color)

	# Optional inner top bevel highlight for highlighted cues (PLAY badge, P keycap).
	if accent_highlight and w > rw * 2 + 4 and face_h > rw * 2 + 2:
		_fill_px(rw + 1, rw, w - rw * 2 - 2, 1, COLOR_BONE)

	# Subtle 1px notched corners for authentic hand-cut lead type.
	if notched_corners and w >= 12 and face_h >= 10:
		_fill_px(0, 0, 1, 1, COLOR_ABYSS)
		_fill_px(w - 1, 0, 1, 1, COLOR_ABYSS)
		_fill_px(0, face_h - 1, 1, 1, COLOR_ABYSS)
		_fill_px(w - 1, face_h - 1, 1, 1, COLOR_ABYSS)

	# Subtle top-left bevel glint pixel.
	if show_corner_glint and w >= 14 and face_h >= 12:
		var glint_col: Color = COLOR_BONE if (accent_highlight or rw >= 2) else COLOR_BEVEL
		var gx: int = rw + 1
		var gy: int = rw + (1 if not accent_highlight else 2)
		_fill_px(gx, gy, 2, 1, glint_col)
		_fill_px(gx, gy + 1, 1, 1, glint_col)

	# Symmetrical wax-seal diamond pips flanking the wide SPACE bar.
	if space_ornaments and w >= 96 and face_h >= 18:
		var mid_y: int = int(face_h / 2)
		_draw_diamond_pip(14, mid_y)
		_draw_diamond_pip(w - 15, mid_y)


func _draw_diamond_pip(cx: int, cy: int) -> void:
	_fill_px(cx - 1, cy - 1, 3, 3, COLOR_ABYSS)
	_fill_px(cx, cy - 2, 1, 1, COLOR_BONE)
	_fill_px(cx, cy + 2, 1, 1, COLOR_BONE)
	_fill_px(cx - 2, cy, 1, 1, COLOR_BONE)
	_fill_px(cx + 2, cy, 1, 1, COLOR_BONE)
	_fill_px(cx, cy, 1, 1, COLOR_BONE)
	_fill_px(cx - 5, cy, 2, 1, COLOR_BEVEL)
	_fill_px(cx + 4, cy, 2, 1, COLOR_BEVEL)


func _fill_px(x: int, y: int, rw: int, rh: int, col: Color) -> void:
	if rw <= 0 or rh <= 0:
		return
	draw_rect(Rect2(Vector2(float(x), float(y)), Vector2(float(rw), float(rh))), col, true)
