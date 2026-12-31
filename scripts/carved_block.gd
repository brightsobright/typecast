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

@export var press_drop_px: float = 0.0:
	set(value):
		press_drop_px = value
		_apply_child_drop_offset()
		queue_redraw()

@export var rim_flash: float = 0.0:
	set(value):
		rim_flash = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var pulse_glow: float = 0.0:
	set(value):
		pulse_glow = clampf(value, 0.0, 1.0)
		queue_redraw()

var _rest_child_y: Dictionary = {}


func _ready() -> void:
	call_deferred("_capture_rest_child_offsets")
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_SORT_CHILDREN:
		call_deferred("_capture_rest_child_offsets")
		queue_redraw()


func set_visual_drop(drop_px: float, flash: float) -> void:
	press_drop_px = drop_px
	rim_flash = clampf(flash, 0.0, 1.0)
	_apply_child_drop_offset()
	queue_redraw()


func _capture_rest_child_offsets() -> void:
	if not is_inside_tree():
		return
	var current_children: Dictionary = {}
	for child in get_children():
		if child is Control:
			var ctrl: Control = child as Control
			var iid: int = ctrl.get_instance_id()
			current_children[iid] = true
			# Record PanelContainer's true rest Y after layout sort.
			var cur_drop: float = float(clampi(int(round(press_drop_px)), -1, maxi(0, bottom_lip_height - 1)))
			if not _rest_child_y.has(iid):
				_rest_child_y[iid] = ctrl.position.y
			else:
				var expected_y: float = float(_rest_child_y[iid]) + cur_drop
				if absf(ctrl.position.y - expected_y) > 0.5:
					_rest_child_y[iid] = ctrl.position.y
	var stale_keys: Array[int] = []
	for key in _rest_child_y.keys():
		var k_id: int = int(key)
		if not current_children.has(k_id):
			stale_keys.append(k_id)
	for stale_id in stale_keys:
		_rest_child_y.erase(stale_id)
	_apply_child_drop_offset()


func _apply_child_drop_offset() -> void:
	var h: int = int(floor(size.y))
	var max_drop: int = maxi(0, mini(bottom_lip_height, maxi(1, h / 3)) - 1)
	var drop_int: int = clampi(int(round(press_drop_px)), -1, max_drop)
	for child in get_children():
		if child is Control:
			var ctrl: Control = child as Control
			var iid: int = ctrl.get_instance_id()
			if _rest_child_y.has(iid):
				var base_y: float = float(_rest_child_y[iid])
				ctrl.position.y = base_y + float(drop_int)


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 10 or h < 10:
		return

	var lip_h: int = mini(bottom_lip_height, maxi(1, h / 3))
	var face_h: int = h - lip_h
	if face_h < 6:
		return

	var drop: int = clampi(int(round(press_drop_px)), -1, maxi(0, lip_h - 1))
	var face_y: int = drop
	var ped_y: int = face_y + face_h
	var vis_lip_h: int = maxi(1, h - ped_y)
	var rw: int = mini(rim_width, mini(w / 5, face_h / 5))

	var effective_lip: Color = lip_color
	if accent_highlight and pulse_glow > 0.01:
		effective_lip = COLOR_BEVEL.lerp(COLOR_BONE, pulse_glow)
	if rim_flash > 0.25:
		effective_lip = COLOR_BONE

	# Heavy carved pedestal & drop-shadow beneath the block face (collapses on press).
	_fill_px(1, ped_y, w - 2, vis_lip_h, COLOR_ABYSS)
	_fill_px(1, ped_y, w - 2, 1, effective_lip)
	if vis_lip_h >= 3:
		_fill_px(2, ped_y + 1, w - 4, 1, COLOR_SLATE)
	if vis_lip_h >= 4:
		_fill_px(2, ped_y + 2, w - 4, vis_lip_h - 2, COLOR_ABYSS)
	# Frame side edges of the pedestal cleanly against the recessed tray bed.
	_fill_px(0, ped_y, 1, vis_lip_h, COLOR_ABYSS)
	_fill_px(w - 1, ped_y, 1, vis_lip_h, COLOR_ABYSS)

	# Dark carved keycap / lead-type face (stays strictly in Round 1 palette).
	var face_bg: Color = block_bg_color
	if accent_highlight or rim_flash > 0.35:
		face_bg = COLOR_SLATE
	_fill_px(0, face_y, w, face_h, face_bg)

	# Crisp integer-snapped rim strips with bright #DCE6E0 rim flash on press/stamp.
	var active_rim: Color = COLOR_BONE if rim_flash > 0.05 else rim_color
	_fill_px(0, face_y, w, rw, active_rim)
	_fill_px(0, face_y + face_h - rw, w, rw, active_rim)
	_fill_px(0, face_y, rw, face_h, active_rim)
	_fill_px(w - rw, face_y, rw, face_h, active_rim)

	# Bright thickened inner bone catch-light on press flash.
	if rim_flash > 0.05 and w > rw * 2 + 2 and face_h > rw * 2 + 2:
		_fill_px(rw, face_y + rw, w - rw * 2, 1, COLOR_BONE)
		_fill_px(rw, face_y + rw, 1, face_h - rw * 2, COLOR_BONE)
		_fill_px(w - rw - 1, face_y + rw, 1, face_h - rw * 2, COLOR_BONE)
		if rim_flash > 0.45:
			_fill_px(rw, face_y + face_h - rw - 1, w - rw * 2, 1, COLOR_BONE)
	elif accent_highlight and w > rw * 2 + 4 and face_h > rw * 2 + 2:
		# Optional inner top bevel highlight for highlighted cues (PLAY badge, P keycap).
		var top_bevel: Color = COLOR_BEVEL.lerp(COLOR_BONE, maxf(0.35, pulse_glow))
		_fill_px(rw + 1, face_y + rw, w - rw * 2 - 2, 1, top_bevel)

	# Subtle 1px notched corners for authentic hand-cut lead type.
	if notched_corners and w >= 12 and face_h >= 10:
		_fill_px(0, face_y, 1, 1, COLOR_ABYSS)
		_fill_px(w - 1, face_y, 1, 1, COLOR_ABYSS)
		_fill_px(0, face_y + face_h - 1, 1, 1, COLOR_ABYSS)
		_fill_px(w - 1, face_y + face_h - 1, 1, 1, COLOR_ABYSS)

	# Subtle top-left bevel glint pixel.
	if show_corner_glint and w >= 14 and face_h >= 12:
		var glint_col: Color = COLOR_BONE if (accent_highlight or rw >= 2 or rim_flash > 0.05) else COLOR_BEVEL
		var gx: int = rw + 1
		var gy: int = face_y + rw + (1 if not accent_highlight else 2)
		_fill_px(gx, gy, 2, 1, glint_col)
		_fill_px(gx, gy + 1, 1, 1, glint_col)

	# Symmetrical wax-seal diamond pips flanking the wide SPACE bar.
	if space_ornaments and w >= 96 and face_h >= 18:
		var mid_y: int = face_y + int(face_h / 2)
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
