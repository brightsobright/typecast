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
		_apply_child_offsets()
		queue_redraw()

@export var rim_flash: float = 0.0:
	set(value):
		rim_flash = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var pulse_glow: float = 0.0:
	set(value):
		pulse_glow = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var frost_layers: int = 0:
	set(value):
		frost_layers = clampi(value, 0, 3)
		queue_redraw()

@export var jitter_x_px: float = 0.0:
	set(value):
		jitter_x_px = value
		_apply_child_offsets()
		queue_redraw()

@export var leap_y_px: float = 0.0:
	set(value):
		leap_y_px = value
		_apply_child_offsets()
		queue_redraw()

@export var hollow_frame: bool = false:
	set(value):
		hollow_frame = value
		queue_redraw()

@export var palette_round: int = 1:
	set(value):
		palette_round = clampi(value, 1, 4)
		queue_redraw()

@export var thorn_active: bool = false:
	set(value):
		thorn_active = value
		queue_redraw()

@export var thorn_flash: float = 0.0:
	set(value):
		thorn_flash = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var brand_active: bool = false:
	set(value):
		brand_active = value
		queue_redraw()

@export var blotted_mode: bool = false:
	set(value):
		blotted_mode = value
		queue_redraw()

@export var gild_active: bool = false:
	set(value):
		gild_active = value
		queue_redraw()

@export var spell_ghost_mode: bool = false:
	set(value):
		spell_ghost_mode = value
		queue_redraw()

var _rest_child_pos: Dictionary = {}
var _draw_ox: int = 0
var _draw_oy: int = 0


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
	_apply_child_offsets()
	queue_redraw()


func _capture_rest_child_offsets() -> void:
	if not is_inside_tree():
		return
	var current_children: Dictionary = {}
	var cur_drop: float = float(clampi(int(round(press_drop_px)), -1, maxi(0, bottom_lip_height - 1)))
	var cur_offset: Vector2 = Vector2(float(int(round(jitter_x_px))), cur_drop + float(int(round(leap_y_px))))
	for child in get_children():
		if child is Control:
			var ctrl: Control = child as Control
			var iid: int = ctrl.get_instance_id()
			current_children[iid] = true
			if not _rest_child_pos.has(iid):
				_rest_child_pos[iid] = ctrl.position
			else:
				var base_pos: Vector2 = _rest_child_pos[iid]
				if ctrl.position.distance_to(base_pos + cur_offset) > 0.5:
					_rest_child_pos[iid] = ctrl.position
	var stale_keys: Array[int] = []
	for key in _rest_child_pos.keys():
		var k_id: int = int(key)
		if not current_children.has(k_id):
			stale_keys.append(k_id)
	for stale_id in stale_keys:
		_rest_child_pos.erase(stale_id)
	_apply_child_offsets()


func _apply_child_offsets() -> void:
	var h: int = int(floor(size.y))
	var max_drop: int = maxi(0, mini(bottom_lip_height, maxi(1, h / 3)) - 1)
	var drop_int: int = clampi(int(round(press_drop_px)), -1, max_drop)
	var jx_int: int = int(round(jitter_x_px))
	var ly_int: int = int(round(leap_y_px))
	for child in get_children():
		if child is Control:
			var ctrl: Control = child as Control
			var iid: int = ctrl.get_instance_id()
			if _rest_child_pos.has(iid):
				var base_pos: Vector2 = _rest_child_pos[iid]
				ctrl.position = Vector2(base_pos.x + float(jx_int), base_pos.y + float(drop_int + ly_int))


func _draw() -> void:
	var w: int = int(floor(size.x))
	var h: int = int(floor(size.y))
	if w < 10 or h < 10:
		return

	_draw_ox = int(round(jitter_x_px))
	_draw_oy = int(round(leap_y_px))

	var lip_h: int = mini(bottom_lip_height, maxi(1, h / 3))
	var face_h: int = h - lip_h
	if face_h < 6:
		return

	var drop: int = clampi(int(round(press_drop_px)), -1, maxi(0, lip_h - 1))
	var face_y: int = drop
	var ped_y: int = face_y + face_h
	var vis_lip_h: int = maxi(1, h - ped_y)
	var rw: int = mini(rim_width, mini(w / 5, face_h / 5))

	if spell_ghost_mode and frost_layers == 0:
		var ghost_col: Color = PaletteManager.relic_color(palette_round)
		_fill_px(1, ped_y, w - 2, vis_lip_h, COLOR_ABYSS)
		_fill_px(0, face_y, w, face_h, COLOR_SLATE)
		_fill_px(0, face_y, w, 2, ghost_col)
		_fill_px(0, face_y + face_h - 2, w, 2, ghost_col)
		_fill_px(0, face_y, 2, face_h, ghost_col)
		_fill_px(w - 2, face_y, 2, face_h, ghost_col)
		return

	if hollow_frame and frost_layers == 0:
		_fill_px(1, ped_y, w - 2, vis_lip_h, COLOR_ABYSS)
		_fill_px(1, ped_y, w - 2, 1, COLOR_SLATE)
		_fill_px(0, face_y, w, face_h, COLOR_ABYSS)
		var h_rim: Color = COLOR_BONE if rim_flash > 0.15 else (COLOR_BEVEL.lerp(COLOR_BONE, pulse_glow) if accent_highlight else COLOR_BEVEL)
		if gild_active:
			h_rim = PaletteManager.relic_color(palette_round)
		_fill_px(0, face_y, w, 1, h_rim)
		_fill_px(0, face_y + face_h - 1, w, 1, h_rim)
		_fill_px(0, face_y, 1, face_h, h_rim)
		_fill_px(w - 1, face_y, 1, face_h, h_rim)
		if notched_corners and w >= 12 and face_h >= 10:
			_fill_px(0, face_y, 1, 1, COLOR_ABYSS)
			_fill_px(w - 1, face_y, 1, 1, COLOR_ABYSS)
			_fill_px(0, face_y + face_h - 1, 1, 1, COLOR_ABYSS)
			_fill_px(w - 1, face_y + face_h - 1, 1, 1, COLOR_ABYSS)
		if blotted_mode:
			_draw_ink_blot(w, face_y, face_h)
		return

	var effective_lip: Color = lip_color
	if frost_layers > 0:
		effective_lip = COLOR_BONE
	elif gild_active:
		effective_lip = PaletteManager.relic_color(palette_round)
	elif accent_highlight and pulse_glow > 0.01:
		effective_lip = COLOR_BEVEL.lerp(COLOR_BONE, pulse_glow)
	if thorn_flash > 0.15:
		effective_lip = PaletteManager.thorn_color(palette_round)
	elif rim_flash > 0.25:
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

	# Dark carved keycap / lead-type face.
	var face_bg: Color = block_bg_color
	if frost_layers > 0 or accent_highlight or rim_flash > 0.35 or thorn_flash > 0.35:
		face_bg = COLOR_SLATE
	_fill_px(0, face_y, w, face_h, face_bg)

	if frost_layers > 0:
		_draw_frost_overlay(w, face_y, face_h)
		if brand_active:
			_draw_brand_dot(face_y)
		return

	# Crisp integer-snapped rim strips with bright #DCE6E0 rim flash on press/stamp.
	var active_rim: Color = COLOR_BONE if rim_flash > 0.05 else rim_color
	if gild_active and rim_flash <= 0.05:
		active_rim = PaletteManager.relic_color(palette_round)
	if thorn_flash > 0.05:
		active_rim = PaletteManager.thorn_color(palette_round)
	_fill_px(0, face_y, w, rw, active_rim)
	_fill_px(0, face_y + face_h - rw, w, rw, active_rim)
	_fill_px(0, face_y, rw, face_h, active_rim)
	_fill_px(w - rw, face_y, rw, face_h, active_rim)

	# Bright thickened inner bone catch-light on press flash.
	if (rim_flash > 0.05 or thorn_flash > 0.05) and w > rw * 2 + 2 and face_h > rw * 2 + 2:
		var inner_flash_col: Color = PaletteManager.thorn_color(palette_round) if thorn_flash > 0.05 else COLOR_BONE
		_fill_px(rw, face_y + rw, w - rw * 2, 1, inner_flash_col)
		_fill_px(rw, face_y + rw, 1, face_h - rw * 2, inner_flash_col)
		_fill_px(w - rw - 1, face_y + rw, 1, face_h - rw * 2, inner_flash_col)
		if rim_flash > 0.45 or thorn_flash > 0.45:
			_fill_px(rw, face_y + face_h - rw - 1, w - rw * 2, 1, inner_flash_col)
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
	if show_corner_glint and not brand_active and w >= 14 and face_h >= 12:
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

	# Forbidden Thorn spiked woodcut barbs around the keycap rim (Bone in R1, Crimson Wax in R2+).
	if thorn_active:
		_draw_thorn_overlay(w, face_y, face_h)

	# Key Brand crisp top-left 3x3 corner pip (Gold in R3+, Bone in R1-2).
	if brand_active:
		_draw_brand_dot(face_y)

	# Blotting Stone ink-blot splat across sacrificed composing-stick letters.
	if blotted_mode:
		_draw_ink_blot(w, face_y, face_h)


func _draw_frost_overlay(w: int, face_y: int, face_h: int) -> void:
	# Sharp 2px inverted bone-frost outer rim.
	_fill_px(0, face_y, w, 2, COLOR_BONE)
	_fill_px(0, face_y + face_h - 2, w, 2, COLOR_BONE)
	_fill_px(0, face_y, 2, face_h, COLOR_BONE)
	_fill_px(w - 2, face_y, 2, face_h, COLOR_BONE)

	# Crisp 1px Abyss moat immediately inside the icy rim.
	if w > 6 and face_h > 6:
		_fill_px(2, face_y + 2, w - 4, 1, COLOR_ABYSS)
		_fill_px(2, face_y + face_h - 3, w - 4, 1, COLOR_ABYSS)
		_fill_px(2, face_y + 2, 1, face_h - 4, COLOR_ABYSS)
		_fill_px(w - 3, face_y + 2, 1, face_h - 4, COLOR_ABYSS)

	# Subtle 1px inner bevel glint along top & left edges.
	if w > 10 and face_h > 10:
		_fill_px(3, face_y + 3, w - 6, 1, COLOR_BEVEL)
		_fill_px(3, face_y + 3, 1, face_h - 6, COLOR_BEVEL)

	# Diagonal 1-bit pixel frost fracture lines scaled by layer count (1..3).
	var frac_col: Color = COLOR_BONE if rim_flash > 0.25 else COLOR_BEVEL
	# Layer 1: corner fracture ticks (keeps glyph readable).
	for i in range(6):
		_fill_px(4 + i, face_y + 5 + i, 1, 1, frac_col)
	for i in range(5):
		_fill_px(w - 9 + i, face_y + face_h - 6 - i, 1, 1, frac_col)

	if frost_layers >= 2:
		# Layer 2: opposing frost veins framing the letter face.
		for i in range(7):
			_fill_px(4 + i, face_y + face_h - 5 - i, 1, 1, frac_col)
		for i in range(6):
			_fill_px(w - 5 - i, face_y + 9 + i, 1, 1, frac_col)
		_fill_px(8, face_y + 9, 2, 1, COLOR_BEVEL)
		_fill_px(w - 11, face_y + face_h - 9, 2, 1, COLOR_BEVEL)

	if frost_layers >= 3:
		# Layer 3: heavy rime crystalline teeth & bright bone fracture glints.
		_fill_px(5, face_y + 6, 2, 1, COLOR_BONE)
		_fill_px(w - 8, face_y + face_h - 7, 2, 1, COLOR_BONE)
		_fill_px(4, face_y + face_h - 6, 2, 1, COLOR_BONE)
		_fill_px(w - 6, face_y + 10, 1, 2, COLOR_BONE)
		var tooth_x: int = 5
		while tooth_x < w - 5:
			_fill_px(tooth_x, face_y + face_h - 4, 2, 1, COLOR_BEVEL)
			tooth_x += 5

	# Tiny 3x3 crack-pip notches at top-right corner showing remaining ice layers (1..3).
	for pip_idx in range(frost_layers):
		var px: int = w - 6 - pip_idx * 4
		var py: int = face_y + 3
		if px >= 3:
			_fill_px(px, py, 3, 3, COLOR_ABYSS)
			_fill_px(px, py, 2, 2, COLOR_BONE)


func _draw_thorn_overlay(w: int, face_y: int, face_h: int) -> void:
	var thorn_col: Color = PaletteManager.thorn_color(palette_round)
	# Sharp outer rim framing + jutting corner & midpoint barbs.
	_fill_px(0, face_y, w, 2, thorn_col)
	_fill_px(0, face_y + face_h - 2, w, 2, thorn_col)
	_fill_px(0, face_y, 2, face_h, thorn_col)
	_fill_px(w - 2, face_y, 2, face_h, thorn_col)

	# Four inward diagonal corner spikes.
	_fill_px(2, face_y + 2, 2, 1, thorn_col)
	_fill_px(2, face_y + 3, 1, 2, thorn_col)
	_fill_px(w - 4, face_y + 2, 2, 1, thorn_col)
	_fill_px(w - 3, face_y + 3, 1, 2, thorn_col)
	_fill_px(2, face_y + face_h - 3, 2, 1, thorn_col)
	_fill_px(2, face_y + face_h - 5, 1, 2, thorn_col)
	_fill_px(w - 4, face_y + face_h - 3, 2, 1, thorn_col)
	_fill_px(w - 3, face_y + face_h - 5, 1, 2, thorn_col)

	# Mid-edge inward woodcut barb teeth (keeps glyph center clear).
	var mid_x: int = int(w / 2)
	var mid_y: int = face_y + int(face_h / 2)
	_fill_px(mid_x - 1, face_y + 2, 3, 1, thorn_col)
	_fill_px(mid_x, face_y + 3, 1, 2, thorn_col)
	_fill_px(mid_x - 1, face_y + face_h - 3, 3, 1, thorn_col)
	_fill_px(mid_x, face_y + face_h - 5, 1, 2, thorn_col)
	_fill_px(2, mid_y - 1, 1, 3, thorn_col)
	_fill_px(3, mid_y, 2, 1, thorn_col)
	_fill_px(w - 3, mid_y - 1, 1, 3, thorn_col)
	_fill_px(w - 5, mid_y, 2, 1, thorn_col)


func _draw_brand_dot(face_y: int) -> void:
	var brand_col: Color = PaletteManager.brand_color(palette_round)
	# Crisp 3x3 top-left inner corner marker with 1px Abyss backing.
	_fill_px(2, face_y + 2, 5, 5, COLOR_ABYSS)
	_fill_px(3, face_y + 3, 3, 3, brand_col)
	_fill_px(4, face_y + 4, 1, 1, COLOR_BONE)


func _draw_ink_blot(w: int, face_y: int, face_h: int) -> void:
	var cx: int = int(w / 2)
	var cy: int = face_y + int(face_h / 2)
	# Bold woodcut diagonal ink slash & blot droplets.
	_fill_px(cx - 8, cy - 8, 16, 16, COLOR_ABYSS)
	for i in range(-7, 8):
		_fill_px(cx + i, cy + i, 2, 2, COLOR_BEVEL)
		_fill_px(cx + i, cy - i, 2, 2, COLOR_BEVEL)
	_fill_px(cx - 3, cy - 3, 6, 6, COLOR_SLATE)
	_fill_px(cx - 2, cy - 2, 4, 4, COLOR_ABYSS)
	_fill_px(cx - 10, cy + 5, 2, 2, COLOR_BEVEL)
	_fill_px(cx + 8, cy - 6, 2, 2, COLOR_BEVEL)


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
	draw_rect(Rect2(Vector2(float(x + _draw_ox), float(y + _draw_oy)), Vector2(float(rw), float(rh))), col, true)
