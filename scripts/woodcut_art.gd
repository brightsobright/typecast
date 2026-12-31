class_name WoodcutArt
extends RefCounted

## Deterministic procedural 1-bit woodcut texture generator for Typecast.
## Uses strictly the cold stark Round 1 palette and gl_compatibility-safe
## Image / ImageTexture buffers (Nearest-neighbor crisp pixel art, zero PNG deps).

const COLOR_ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)      # #0A0D0C
const COLOR_SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)       # #191F1D
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76
const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0

const BAYER_4X4: PackedInt32Array = [
	0, 8, 2, 10,
	12, 4, 14, 6,
	3, 11, 1, 9,
	15, 7, 13, 5,
]


static func create_castle_header(width: int = 332, height: int = 116) -> ImageTexture:
	var w: int = maxi(64, width)
	var h: int = maxi(48, height)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(COLOR_BONE)

	# 1. Sky horizon 4x4 Bayer transition into pitch-black ground.
	var horizon_start: int = 58
	var ground_y: int = 84
	for y in range(horizon_start, h):
		if y >= ground_y:
			_fill_rect(img, 0, y, w, 1, COLOR_ABYSS)
		else:
			var t: float = float(y - horizon_start) / float(maxi(1, ground_y - horizon_start))
			# Slightly nonlinear ramp keeps upper horizon crisp bone-white.
			var density: float = t * t * 0.92
			for x in range(w):
				if density > _bayer_threshold(x, y):
					img.set_pixel(x, y, COLOR_ABYSS)

	# 2. Billowing pitch-black night clouds parting around the turret peak and moon.
	_draw_night_clouds(img, w)

	# 3. Crisp hollow moon ring in the open right sky pocket.
	_draw_hollow_moon(img, 236, 26)

	# 4. Distant dark crag silhouettes peeking outside the bastion walls.
	_draw_distant_crags(img, w)

	# 5. Ruined castle masonry (hand-offset brick courses, mortar seams, breaches).
	# Left curtain wall (behind bastion/keep edges).
	_draw_brick_wall(img, 76, 48, 126, 92, 115, 101, 94, 109, 56)
	_draw_battlements(img, 76, 125, 48, 6, 4, 6, 201, 93, 110)

	# Right curtain wall (low crumbled stretch beneath the moon).
	_draw_brick_wall(img, 206, 52, 268, 92, 253, 102, 224, 242, 59)
	_draw_battlements(img, 206, 267, 52, 6, 4, 6, 202, 222, 244)

	# Left ruined bastion tower.
	_draw_brick_wall(img, 16, 32, 76, 92, 60, 103, 22, 34, 38)
	_draw_battlements(img, 16, 75, 32, 7, 4, 7, 203, 21, 35)
	_draw_wall_buttress(img, 14, 52, 19, 92, false)
	_draw_wall_buttress(img, 73, 56, 78, 92, true)
	_draw_arrow_slit(img, 42, 47, 61, 2)
	_draw_arrow_slit(img, 28, 43, 50, 1)

	# Right ruined watchtower.
	_draw_brick_wall(img, 268, 36, 316, 92, 301, 104, 296, 308, 42)
	_draw_battlements(img, 268, 315, 36, 7, 4, 7, 204, 295, 309)
	_draw_wall_buttress(img, 266, 56, 270, 92, false)
	_draw_wall_buttress(img, 314, 54, 318, 92, true)
	_draw_pointed_arch(img, 286, 48, 69, 5, true, false)

	# Central keep and flanking battlements.
	_draw_brick_wall(img, 126, 38, 206, 90, 188, 105, -1, -1, 38)
	_draw_battlements(img, 126, 143, 38, 5, 3, 6, 205, -1, -1)
	_draw_battlements(img, 189, 205, 38, 5, 3, 6, 206, -1, -1)
	_draw_wall_buttress(img, 123, 48, 129, 90, false)
	_draw_wall_buttress(img, 203, 48, 209, 90, true)

	# Upper central turret + steep gabled roof + fluttering pennant.
	_draw_brick_wall(img, 144, 26, 188, 43, 176, 106, -1, -1, 26)
	_draw_cornice_band(img, 142, 190, 26)
	_draw_gabled_roof(img, 166, 12, 26, 26)
	_draw_pennant(img, 166, 12)

	# Keep lancet windows and prominent Gothic pointed arch gate.
	_draw_pointed_arch(img, 166, 31, 40, 3, false, false)
	_draw_pointed_arch(img, 139, 46, 60, 3, true, false)
	_draw_pointed_arch(img, 193, 46, 60, 3, true, false)
	_draw_pointed_arch(img, 166, 54, 85, 12, true, true)

	# Subtle wall base plinth separating masonry from foreground dark earth.
	_fill_rect(img, 16, 82, 300, 2, COLOR_ABYSS)
	for x in range(18, 314, 12):
		if x >= 152 and x <= 180:
			continue
		_set_px(img, x, 81, COLOR_BEVEL)
		_set_px(img, x + 1, 81, COLOR_BEVEL)

	# 6. Jagged foreground ruins / rocky banks; keep lower-center calm pitch-black behind TYPECAST.
	_draw_foreground_ground(img, w, h, ground_y)

	# 7. Crisp 1px Abyss Black bookplate perimeter rule.
	_fill_rect(img, 0, 0, w, 1, COLOR_ABYSS)
	_fill_rect(img, 0, h - 1, w, 1, COLOR_ABYSS)
	_fill_rect(img, 0, 0, 1, h, COLOR_ABYSS)
	_fill_rect(img, w - 1, 0, 1, h, COLOR_ABYSS)

	return ImageTexture.create_from_image(img)


static func create_backdrop_tile(tile_size: int = 64) -> ImageTexture:
	var s: int = maxi(16, tile_size)
	var img: Image = Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	img.fill(COLOR_ABYSS)

	# Low-contrast woodcut ashlar stone seams & subtle Bayer ink stipple.
	var course_h: int = 16
	var brick_w: int = 32
	for y in range(s):
		var course: int = int(y / course_h)
		var local_y: int = y % course_h
		var offset_x: int = 16 if (course % 2 == 1) else 0
		for x in range(s):
			var local_x: int = (x + offset_x) % brick_w
			var shade: int = _hash_int(x, y, 409) % 16
			var on_seam: bool = (local_y == 0) or (local_x == 0)
			if on_seam:
				if ((x + y) % 3) != 0:
					img.set_pixel(x, y, COLOR_SLATE)
			elif local_y == 1 and local_x > 1 and local_x < brick_w - 2:
				if (x % 2) == 0:
					img.set_pixel(x, y, COLOR_SLATE)
			else:
				# Diagonal sparse engraving hatch (~18% Slate coverage overall).
				var hatch: bool = ((x + y) % 8 == 0) and (shade < 11)
				var dither: bool = (BAYER_4X4[(y & 3) * 4 + (x & 3)] == 0) and (shade < 9)
				if hatch or dither:
					img.set_pixel(x, y, COLOR_SLATE)

	return ImageTexture.create_from_image(img)


static func create_masonry_divider(width: int = 332, height: int = 8) -> ImageTexture:
	var w: int = maxi(48, width)
	var h: int = maxi(8, height)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(COLOR_ABYSS)

	# Stepped stone masonry course with notched dark mortar breaks.
	var seg_w: int = 18
	var mid_x: int = int(w / 2)
	for x in range(2, w - 2):
		var dist_mid: int = absi(x - mid_x)
		if dist_mid <= 12:
			continue
		var local_x: int = (x - 2) % seg_w
		# Mortar break gap between carved blocks.
		if local_x == 0 or local_x == 1:
			_set_px(img, x, 3, COLOR_SLATE)
			_set_px(img, x, 4, COLOR_SLATE)
			continue
		# Bold stepped bone-frost upper lip.
		if local_x >= 3 and local_x <= seg_w - 3:
			_set_px(img, x, 1, COLOR_BONE)
			_set_px(img, x, 2, COLOR_BONE)
		else:
			_set_px(img, x, 2, COLOR_BONE)
		# Recessed slate stone body and lower chisel bevel.
		_set_px(img, x, 3, COLOR_SLATE)
		_set_px(img, x, 4, COLOR_BEVEL)
		if (local_x % 4) != 0:
			_set_px(img, x, 5, COLOR_SLATE)

	# End cap bevel teeth.
	_fill_rect(img, 0, 2, 2, 4, COLOR_BEVEL)
	_fill_rect(img, w - 2, 2, 2, 4, COLOR_BEVEL)

	# Centered carved diamond keystone emblem.
	_fill_rect(img, mid_x - 10, 3, 21, 2, COLOR_BEVEL)
	_fill_rect(img, mid_x - 7, 2, 15, 4, COLOR_ABYSS)
	for dy in range(-3, 4):
		var span: int = 3 - absi(dy)
		for dx in range(-span, span + 1):
			var px: int = mid_x + dx
			var py: int = 3 + dy
			if py < 0 or py >= h:
				continue
			if absi(dx) == span or dy == -3 or dy == 3:
				_set_px(img, px, py, COLOR_BONE)
			elif dx == 0 and dy == 0:
				_set_px(img, px, py, COLOR_BONE)
			else:
				_set_px(img, px, py, COLOR_SLATE)

	return ImageTexture.create_from_image(img)


static func create_rime_imp_bust(width: int = 48, height: int = 40, inverted: bool = false) -> ImageTexture:
	var w: int = maxi(32, width)
	var h: int = maxi(28, height)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var c_abyss: Color = COLOR_BONE if inverted else COLOR_ABYSS
	var c_slate: Color = COLOR_BEVEL if inverted else COLOR_SLATE
	var c_bevel: Color = COLOR_SLATE if inverted else COLOR_BEVEL
	var c_bone: Color = COLOR_ABYSS if inverted else COLOR_BONE

	img.fill(c_abyss)

	# Subtle engraved diagonal hatching in the outer bookplate field.
	for y in range(2, h - 2):
		for x in range(2, w - 2):
			if ((x + y) % 7 == 0) and (x < 11 or x > w - 12 or y < 8):
				if ((x * 3 + y * 5) % 4) != 0:
					_set_px(img, x, y, c_slate)

	var sx: int = int((w - 48) / 2)
	var sy: int = int((h - 40) / 2)

	# 1. Symmetrical curved ribbed gargoyle horns arching upward & outward.
	var horn_spine: Array[Vector2i] = [
		Vector2i(16, 12),
		Vector2i(14, 10),
		Vector2i(12, 8),
		Vector2i(10, 6),
		Vector2i(8, 4),
		Vector2i(9, 3),
	]
	for idx in range(horn_spine.size()):
		var pt: Vector2i = horn_spine[idx]
		var thick: int = 3 if idx < 2 else (2 if idx < 4 else 1)
		var rib_col: Color = c_bevel if (idx % 2 == 1) else c_bone
		for side in range(2):
			var base_x: int = pt.x if side == 0 else (47 - pt.x)
			for dy in range(thick):
				for dx in range(thick):
					var px: int = sx + base_x + (dx if side == 0 else -dx)
					var py: int = sy + pt.y + dy
					var col: Color = c_bone if dy == 0 else (rib_col if dy == 1 else c_slate)
					_set_px(img, px, py, col)
			# Crisp horn silhouette tip and inner edge notch.
			var tip_x: int = sx + base_x
			_set_px(img, tip_x, sy + pt.y - 1, c_bone if idx >= 4 else c_bevel)

	# Sharp bone horn tips framing top-left and top-right brow peaks.
	_fill_rect(img, sx + 7, sy + 3, 2, 2, c_bone)
	_fill_rect(img, sx + 39, sy + 3, 2, 2, c_bone)
	_set_px(img, sx + 6, sy + 4, c_bevel)
	_set_px(img, sx + 41, sy + 4, c_bevel)

	# 2. Pointed bat-like stone ears jutting outward from temple.
	for ear_row in range(8):
		var span: int = maxi(1, 7 - int(ear_row * 0.75))
		var ey: int = sy + 13 + ear_row
		for dx in range(span):
			var lx: int = sx + 13 - dx
			var rx: int = sx + 34 + dx
			var col_l: Color = c_bone if (ear_row == 0 or dx == span - 1) else (c_bevel if ear_row < 4 else c_slate)
			var col_r: Color = c_bevel if (ear_row == 0 or dx == span - 1) else c_slate
			_set_px(img, lx, ey, col_l)
			_set_px(img, rx, ey, col_r)
		# Dark inner ear recess.
		if ear_row >= 2 and ear_row <= 5:
			_fill_rect(img, sx + 9, ey, 3, 1, c_abyss)
			_fill_rect(img, sx + 36, ey, 3, 1, c_abyss)

	# 3. Angular carved stone cranium (x=13..34, y=10..28).
	for y in range(10, 29):
		var half_w: int = 8
		if y == 10:
			half_w = 6
		elif y == 11 or y == 12:
			half_w = 8
		elif y <= 15:
			half_w = 9
		elif y <= 21:
			half_w = 10
		elif y <= 23:
			half_w = 9
		elif y <= 25:
			half_w = 7
		elif y == 26:
			half_w = 6
		elif y == 27:
			half_w = 5
		else:
			half_w = 4
		for dx in range(-half_w, half_w + 1):
			var cx: int = 23 + dx + (1 if dx > 0 else 0)
			if dx == 0:
				cx = 23
			var px: int = sx + cx
			var py: int = sy + y
			var col: Color = c_bone
			if dx == -half_w or dx == half_w or y == 10 or y == 28:
				col = c_bone if (dx <= 0 and y < 27) else c_bevel
			elif dx >= 3:
				# Right-side woodcut vertical hatching matching castle masonry style.
				col = c_bevel if ((cx + y) % 2 == 0) else c_slate
			elif y >= 25 and dx >= 1:
				col = c_bevel
			elif (cx % 3 == 0 and y % 5 == 0):
				col = c_bevel
			_set_px(img, px, py, col)
		# Fill seam at x=24 consistently.
		var mid_col: Color = c_bone if (y > 10 and y < 28) else c_bevel
		if y == 10 or y == 28:
			mid_col = c_bone if y == 10 else c_bevel
		_set_px(img, sx + 24, sy + y, mid_col)

	# Heavy furrowed V-shaped gargoyle brow ridge.
	_fill_rect(img, sx + 15, sy + 13, 18, 1, c_bone)
	_fill_rect(img, sx + 15, sy + 14, 7, 1, c_bone)
	_fill_rect(img, sx + 26, sy + 14, 7, 1, c_bevel)
	_fill_rect(img, sx + 16, sy + 15, 6, 1, c_abyss)
	_fill_rect(img, sx + 26, sy + 15, 6, 1, c_abyss)
	_fill_rect(img, sx + 21, sy + 15, 2, 1, c_bone)
	_fill_rect(img, sx + 25, sy + 15, 2, 1, c_bevel)
	_fill_rect(img, sx + 22, sy + 16, 4, 1, c_abyss)

	# Deep hollow eye sockets + stark 2x2 bone pupil slits.
	_fill_rect(img, sx + 15, sy + 16, 6, 5, c_abyss)
	_fill_rect(img, sx + 27, sy + 16, 6, 5, c_abyss)
	_fill_rect(img, sx + 17, sy + 17, 2, 2, c_bone)
	_fill_rect(img, sx + 29, sy + 17, 2, 2, c_bone)
	_set_px(img, sx + 16, sy + 18, c_bevel)
	_set_px(img, sx + 31, sy + 18, c_bevel)

	# Chiseled bone nasal bridge & nostril notches.
	_fill_rect(img, sx + 23, sy + 16, 2, 5, c_bone)
	_set_px(img, sx + 22, sy + 21, c_abyss)
	_set_px(img, sx + 25, sy + 21, c_abyss)
	_fill_rect(img, sx + 21, sy + 22, 6, 1, c_bevel)

	# Wide snarling mouth slit with crisp 1-bit fangs.
	_fill_rect(img, sx + 17, sy + 23, 14, 3, c_abyss)
	_fill_rect(img, sx + 18, sy + 23, 1, 2, c_bone)
	_fill_rect(img, sx + 21, sy + 23, 1, 1, c_bone)
	_fill_rect(img, sx + 23, sy + 23, 2, 1, c_bone)
	_fill_rect(img, sx + 26, sy + 23, 1, 1, c_bone)
	_fill_rect(img, sx + 29, sy + 23, 1, 2, c_bone)
	_set_px(img, sx + 20, sy + 25, c_bone)
	_set_px(img, sx + 27, sy + 25, c_bone)
	# Sharp chin bevel line.
	_fill_rect(img, sx + 20, sy + 27, 8, 1, c_bevel)
	_fill_rect(img, sx + 22, sy + 26, 4, 1, c_bone)

	# 4. Stepped notched stone collar & hunched gargoyle shoulders (y=29..38).
	_fill_rect(img, sx + 6, sy + 30, 36, 8, c_abyss)
	for row_y in range(29, 38):
		var inset_x: int = maxi(5, 13 - (row_y - 29) * 2)
		var x_start: int = sx + inset_x
		var x_end: int = sx + (47 - inset_x)
		for px in range(x_start, x_end + 1):
			var lx: int = px - sx
			if row_y == 29 or row_y == 30:
				# Alternating bone crenellated collar teeth.
				if ((lx + 1) % 4 == 0) or ((lx + 1) % 4 == 1):
					_set_px(img, px, sy + row_y, c_bone if lx <= 28 else c_bevel)
				else:
					_set_px(img, px, sy + row_y, c_abyss)
			elif row_y == 31:
				_set_px(img, px, sy + row_y, c_bevel if (lx % 5 != 0) else c_abyss)
			else:
				if px == x_start or px == x_end:
					_set_px(img, px, sy + row_y, c_bone if px == x_start else c_bevel)
				elif lx >= 26:
					var sh_col: Color = c_bevel if ((lx + row_y) % 3 == 0) else c_slate
					_set_px(img, px, sy + row_y, sh_col)
				elif (row_y == 33 and lx % 6 == 0):
					_set_px(img, px, sy + row_y, c_abyss)
				elif (row_y == 34 or row_y == 35) and lx < 22:
					_set_px(img, px, sy + row_y, c_bone if ((lx + row_y) % 3 != 0) else c_bevel)
				else:
					_set_px(img, px, sy + row_y, c_bevel if (row_y % 2 == 0) else c_slate)

	# Centered diamond clasp emblem on collar.
	_fill_rect(img, sx + 22, sy + 30, 4, 5, c_abyss)
	_fill_rect(img, sx + 23, sy + 30, 2, 1, c_bone)
	_fill_rect(img, sx + 22, sy + 31, 4, 2, c_bone)
	_fill_rect(img, sx + 23, sy + 33, 2, 1, c_bone)
	_set_px(img, sx + 23, sy + 32, c_abyss)

	# Tiny 1-bit icicle drips hanging off cheekbones & collar notches.
	_fill_rect(img, sx + 14, sy + 21, 1, 3, c_bone)
	_set_px(img, sx + 14, sy + 24, c_bevel)
	_fill_rect(img, sx + 33, sy + 21, 1, 2, c_bone)
	_set_px(img, sx + 33, sy + 23, c_bevel)
	_fill_rect(img, sx + 10, sy + 32, 1, 3, c_bone)
	_fill_rect(img, sx + 37, sy + 32, 1, 3, c_bevel)

	# 5. Crisp 1px inner bevel rule & outer abyss border matching bookplate style.
	_fill_rect(img, 1, 1, w - 2, 1, c_bevel)
	_fill_rect(img, 1, h - 2, w - 2, 1, c_bevel)
	_fill_rect(img, 1, 1, 1, h - 2, c_bevel)
	_fill_rect(img, w - 2, 1, 1, h - 2, c_bevel)

	_fill_rect(img, 0, 0, w, 1, c_abyss)
	_fill_rect(img, 0, h - 1, w, 1, c_abyss)
	_fill_rect(img, 0, 0, 1, h, c_abyss)
	_fill_rect(img, w - 1, 0, 1, h, c_abyss)

	return ImageTexture.create_from_image(img)


static func create_enemy_bust(round_index: int, inverted: bool = false) -> ImageTexture:
	if round_index >= 4:
		return create_arch_lector_bust(60, 44, inverted)
	if round_index == 3:
		return create_warden_wax_bust(48, 40, inverted, true, true)
	if round_index == 2:
		return create_baffle_jester_bust(48, 40, inverted, true)
	return create_rime_imp_bust(48, 40, inverted)


static func create_baffle_jester_bust(
	width: int = 48,
	height: int = 40,
	inverted: bool = false,
	use_crimson: bool = true
) -> ImageTexture:
	var w: int = maxi(32, width)
	var h: int = maxi(28, height)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var c_abyss: Color = PaletteManager.BONE if inverted else PaletteManager.ABYSS
	var c_slate: Color = PaletteManager.BEVEL if inverted else PaletteManager.SLATE
	var c_bevel: Color = PaletteManager.SLATE if inverted else PaletteManager.BEVEL
	var c_bone: Color = PaletteManager.ABYSS if inverted else PaletteManager.BONE
	var c_crimson: Color = PaletteManager.BONE if inverted else (PaletteManager.CRIMSON if use_crimson else PaletteManager.BONE)

	img.fill(c_abyss)

	# Crossed diamond harlequin background hatch.
	for y in range(2, h - 2):
		for x in range(2, w - 2):
			if ((x + y) % 8 == 0 or (x - y + 64) % 8 == 0) and (x < 10 or x > w - 11):
				_set_px(img, x, y, c_slate)

	var sx: int = int((w - 48) / 2)
	var sy: int = int((h - 40) / 2)

	# 1. Twin sweeping jester fool's cap horns with dangling bells.
	var horn_l: Array[Vector2i] = [
		Vector2i(18, 12), Vector2i(15, 9), Vector2i(12, 7), Vector2i(9, 6), Vector2i(7, 8), Vector2i(6, 11)
	]
	for idx in range(horn_l.size()):
		var pt: Vector2i = horn_l[idx]
		var thick: int = 4 if idx < 2 else (3 if idx < 4 else 2)
		var fill_c: Color = c_crimson if (idx % 2 == 0) else c_bone
		_fill_rect(img, sx + pt.x, sy + pt.y, thick, thick, fill_c)
		_set_px(img, sx + pt.x, sy + pt.y, c_bone if fill_c == c_crimson else c_bevel)
		var rx: int = 47 - pt.x - thick + 1
		var rfill: Color = c_bone if (idx % 2 == 0) else c_crimson
		_fill_rect(img, sx + rx, sy + pt.y, thick, thick, rfill)

	# Dangling iron bells at cap tips.
	_fill_rect(img, sx + 5, sy + 13, 3, 3, c_bone)
	_set_px(img, sx + 6, sy + 15, c_abyss)
	_fill_rect(img, sx + 40, sy + 13, 3, 3, c_bone)
	_set_px(img, sx + 41, sy + 15, c_abyss)

	# Central short peak crest.
	_fill_rect(img, sx + 22, sy + 6, 4, 5, c_crimson)
	_fill_rect(img, sx + 23, sy + 4, 2, 2, c_bone)
	_fill_rect(img, sx + 21, sy + 10, 6, 2, c_bone)

	# 2. Pale woodcut masked face (x=15..32, y=12..27).
	for y in range(12, 28):
		var hw: int = 7 if y < 14 else (8 if y < 22 else (7 if y < 25 else 5))
		for dx in range(-hw, hw + 1):
			var px: int = sx + 23 + dx + (1 if dx > 0 else 0)
			if dx == 0:
				px = sx + 23
			var col: Color = c_bone
			if dx == -hw or dx == hw:
				col = c_bone if dx < 0 else c_bevel
			elif dx >= 4:
				col = c_bevel if ((px + y) % 2 == 0) else c_slate
			_set_px(img, px, sy + y, col)
		_set_px(img, sx + 24, sy + y, c_bone if y < 26 else c_bevel)

	# Asymmetrical hollow diamond eyes (baffling stare).
	_fill_rect(img, sx + 16, sy + 16, 5, 4, c_abyss)
	_fill_rect(img, sx + 18, sy + 17, 2, 2, c_crimson)
	_fill_rect(img, sx + 27, sy + 15, 5, 5, c_abyss)
	_fill_rect(img, sx + 29, sy + 16, 2, 2, c_bone)
	_set_px(img, sx + 29, sy + 18, c_crimson)

	# Sharp slanted smirk & pointed nose.
	_fill_rect(img, sx + 23, sy + 17, 2, 4, c_bevel)
	_set_px(img, sx + 22, sy + 21, c_abyss)
	_fill_rect(img, sx + 17, sy + 23, 13, 1, c_abyss)
	_fill_rect(img, sx + 18, sy + 24, 11, 2, c_abyss)
	_set_px(img, sx + 16, sy + 22, c_abyss)
	_set_px(img, sx + 30, sy + 22, c_abyss)
	# Crooked teeth notches.
	_set_px(img, sx + 19, sy + 24, c_bone)
	_set_px(img, sx + 22, sy + 24, c_bone)
	_set_px(img, sx + 25, sy + 24, c_bone)
	_set_px(img, sx + 28, sy + 24, c_bone)
	_fill_rect(img, sx + 21, sy + 26, 6, 1, c_crimson)

	# 3. Jagged scalloped fool's collar.
	_fill_rect(img, sx + 6, sy + 29, 36, 9, c_abyss)
	for row_y in range(29, 38):
		var inset_x: int = maxi(4, 12 - (row_y - 29) * 2)
		for px in range(sx + inset_x, sx + 48 - inset_x):
			var lx: int = px - sx
			if row_y <= 32:
				var tooth: int = (lx + row_y) % 6
				if tooth < 3:
					_set_px(img, px, sy + row_y, c_crimson if (int(lx / 6) % 2 == 0) else c_bone)
				else:
					_set_px(img, px, sy + row_y, c_abyss)
			else:
				var body_col: Color = c_slate if (lx >= 25) else c_bevel
				if (lx % 6 == 0):
					body_col = c_abyss
				_set_px(img, px, sy + row_y, body_col)
	_fill_rect(img, sx + 22, sy + 32, 4, 3, c_crimson)
	_set_px(img, sx + 23, sy + 33, c_bone)

	# Border rule.
	_draw_bust_border(img, w, h, c_bevel, c_abyss)
	return ImageTexture.create_from_image(img)


static func create_warden_wax_bust(
	width: int = 48,
	height: int = 40,
	inverted: bool = false,
	use_crimson: bool = true,
	use_gold: bool = true
) -> ImageTexture:
	var w: int = maxi(32, width)
	var h: int = maxi(28, height)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var c_abyss: Color = PaletteManager.BONE if inverted else PaletteManager.ABYSS
	var c_slate: Color = PaletteManager.BEVEL if inverted else PaletteManager.SLATE
	var c_bevel: Color = PaletteManager.SLATE if inverted else PaletteManager.BEVEL
	var c_bone: Color = PaletteManager.ABYSS if inverted else PaletteManager.BONE
	var c_crimson: Color = PaletteManager.BONE if inverted else (PaletteManager.CRIMSON if use_crimson else PaletteManager.BONE)
	var c_gold: Color = PaletteManager.ABYSS if inverted else (PaletteManager.GOLD if use_gold else PaletteManager.BONE)

	img.fill(c_abyss)

	for y in range(2, h - 2):
		for x in range(2, w - 2):
			if (y % 4 == 0) and (x < 9 or x > w - 10):
				_set_px(img, x, y, c_slate)

	var sx: int = int((w - 48) / 2)
	var sy: int = int((h - 40) / 2)

	# 1. Tall Gothic iron hood / cowled helm.
	for y in range(4, 28):
		var hw: int = mini(15, 2 + int(float(y - 4) * 0.72))
		if y > 18:
			hw = 13
		if y > 24:
			hw = 14
		for dx in range(-hw, hw + 1):
			var px: int = sx + 23 + dx + (1 if dx > 0 else 0)
			if dx == 0:
				px = sx + 23
			var col: Color = c_slate
			if dx == -hw or dx == -hw + 1:
				col = c_bone
			elif dx == hw or dx == hw - 1:
				col = c_bevel
			elif y == 4 or y == 5:
				col = c_gold
			elif dx >= 4:
				col = c_abyss if ((px + y) % 3 == 0) else c_slate
			else:
				col = c_bevel if ((px + y) % 4 == 0) else c_slate
			_set_px(img, px, sy + y, col)
		_set_px(img, sx + 24, sy + y, c_bevel if y > 7 else c_gold)

	# 2. Recessed iron greathelm visor plate inside hood.
	_fill_rect(img, sx + 15, sy + 12, 18, 15, c_abyss)
	_fill_rect(img, sx + 16, sy + 13, 16, 13, c_bevel)
	_fill_rect(img, sx + 24, sy + 13, 8, 13, c_slate)
	_fill_rect(img, sx + 16, sy + 13, 16, 1, c_gold)
	_fill_rect(img, sx + 23, sy + 13, 2, 13, c_bone)
	# Narrow glowing visor slit.
	_fill_rect(img, sx + 17, sy + 17, 14, 2, c_abyss)
	_fill_rect(img, sx + 19, sy + 17, 3, 1, c_gold)
	_fill_rect(img, sx + 26, sy + 17, 3, 1, c_gold)
	# Vertical breathing bars.
	for bx in [18, 20, 26, 28]:
		_fill_rect(img, sx + bx, sy + 21, 1, 4, c_abyss)

	# 3. Heavy broad mantle shoulders.
	for row_y in range(28, 38):
		var inset_x: int = maxi(4, 11 - (row_y - 28) * 2)
		for px in range(sx + inset_x, sx + 48 - inset_x):
			var lx: int = px - sx
			if row_y == 28:
				_set_px(img, px, sy + row_y, c_gold if (lx % 2 == 0) else c_abyss)
			elif px == sx + inset_x or px == sx + 47 - inset_x:
				_set_px(img, px, sy + row_y, c_bone if lx < 24 else c_bevel)
			else:
				_set_px(img, px, sy + row_y, c_slate if ((lx + row_y) % 2 == 0) else c_abyss)

	# 4. Prominent Crimson Wax seal medallion rimmed in Relic Gold.
	_fill_rect(img, sx + 19, sy + 29, 10, 8, c_gold)
	_fill_rect(img, sx + 20, sy + 30, 8, 6, c_crimson)
	_fill_rect(img, sx + 21, sy + 28, 6, 1, c_gold)
	_fill_rect(img, sx + 21, sy + 37, 6, 1, c_gold)
	_fill_rect(img, sx + 23, sy + 31, 2, 4, c_gold)
	_fill_rect(img, sx + 22, sy + 32, 4, 2, c_gold)
	_set_px(img, sx + 23, sy + 32, c_crimson)
	# Wax drip tails beneath seal.
	_fill_rect(img, sx + 21, sy + 37, 1, 2, c_crimson)
	_fill_rect(img, sx + 26, sy + 37, 1, 2, c_crimson)

	_draw_bust_border(img, w, h, c_gold, c_abyss)
	return ImageTexture.create_from_image(img)


static func create_arch_lector_bust(
	width: int = 60,
	height: int = 44,
	inverted: bool = false
) -> ImageTexture:
	var w: int = maxi(48, width)
	var h: int = maxi(40, height)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var c_abyss: Color = PaletteManager.BONE if inverted else PaletteManager.ABYSS
	var c_slate: Color = PaletteManager.BEVEL if inverted else PaletteManager.SLATE
	var c_bevel: Color = PaletteManager.SLATE if inverted else PaletteManager.BEVEL
	var c_bone: Color = PaletteManager.ABYSS if inverted else PaletteManager.BONE
	var c_crimson: Color = PaletteManager.BONE if inverted else PaletteManager.CRIMSON
	var c_gold: Color = PaletteManager.ABYSS if inverted else PaletteManager.GOLD

	img.fill(c_abyss)

	# Radiating gilded halo beams behind the Boss mitre.
	var cx: int = int(w / 2)
	for ray_x in [cx - 22, cx - 15, cx - 8, cx + 8, cx + 15, cx + 22]:
		for y in range(2, 18):
			if (y % 2 == 0):
				_set_px(img, ray_x, y, c_slate)

	var sx: int = int((w - 60) / 2)
	var sy: int = int((h - 44) / 2)

	# 1. Floating fractured lead-type runes flanking the Arch-Lector.
	# Left floating rune tablet.
	_fill_rect(img, sx + 4, sy + 10, 7, 9, c_gold)
	_fill_rect(img, sx + 5, sy + 11, 5, 7, c_abyss)
	_fill_rect(img, sx + 6, sy + 12, 3, 1, c_bone)
	_fill_rect(img, sx + 7, sy + 13, 1, 4, c_bone)
	# Right floating rune tablet.
	_fill_rect(img, sx + 49, sy + 12, 7, 9, c_gold)
	_fill_rect(img, sx + 50, sy + 13, 5, 7, c_abyss)
	_fill_rect(img, sx + 51, sy + 14, 3, 1, c_crimson)
	_fill_rect(img, sx + 52, sy + 15, 1, 3, c_crimson)
	_fill_rect(img, sx + 51, sy + 18, 3, 1, c_bone)
	# Small drifting rune fragments.
	_fill_rect(img, sx + 8, sy + 24, 3, 3, c_bone)
	_set_px(img, sx + 9, sy + 25, c_abyss)
	_fill_rect(img, sx + 48, sy + 6, 3, 3, c_gold)
	_set_px(img, sx + 49, sy + 7, c_abyss)

	# 2. Towering split Babel mitre / crown (y=2..14).
	for y in range(2, 15):
		var hw: int = mini(12, 2 + (y - 2))
		for dx in range(-hw, hw + 1):
			var px: int = sx + 30 + dx
			if y < 6 and absi(dx) <= 1:
				continue
			if absi(dx) == hw or y == 14:
				_set_px(img, px, sy + y, c_gold)
			elif y == 12 or y == 13:
				_set_px(img, px, sy + y, c_crimson if (dx % 3 != 0) else c_gold)
			elif absi(dx) == 0 or (y % 3 == 0 and absi(dx) < hw - 1):
				_set_px(img, px, sy + y, c_gold)
			else:
				_set_px(img, px, sy + y, c_bone if dx < 0 else c_bevel)

	# Crown finial spikes.
	_fill_rect(img, sx + 29, sy + 1, 2, 2, c_gold)
	_fill_rect(img, sx + 20, sy + 7, 2, 3, c_gold)
	_fill_rect(img, sx + 38, sy + 7, 2, 3, c_gold)

	# 3. Gaunt hollow skull-like visage under the mitre (x=20..39, y=15..30).
	for y in range(15, 31):
		var hw: int = 9 if y < 24 else (7 if y < 28 else 5)
		for dx in range(-hw, hw + 1):
			var px: int = sx + 30 + dx
			var col: Color = c_bone if dx < 2 else c_bevel
			if absi(dx) == hw:
				col = c_bone if dx < 0 else c_gold
			elif dx > 4:
				col = c_slate if ((px + y) % 2 == 0) else c_bevel
			_set_px(img, px, sy + y, col)

	# Burning Crimson Wax eyes in deep sockets.
	_fill_rect(img, sx + 23, sy + 18, 5, 4, c_abyss)
	_fill_rect(img, sx + 32, sy + 18, 5, 4, c_abyss)
	_fill_rect(img, sx + 25, sy + 19, 2, 2, c_crimson)
	_fill_rect(img, sx + 33, sy + 19, 2, 2, c_crimson)
	_set_px(img, sx + 25, sy + 19, c_gold)
	_set_px(img, sx + 33, sy + 19, c_gold)

	# Hollow nose bridge and chanting rune-slit jaw.
	_fill_rect(img, sx + 29, sy + 20, 2, 4, c_abyss)
	_fill_rect(img, sx + 25, sy + 26, 10, 3, c_abyss)
	for tx in [26, 28, 30, 32, 34]:
		_set_px(img, sx + tx, sy + 26, c_bone)
	_fill_rect(img, sx + 27, sy + 29, 6, 1, c_gold)

	# 4. Ornate gilded vestments & Crimson stole (y=31..42).
	for row_y in range(31, 42):
		var inset_x: int = maxi(4, 18 - (row_y - 31) * 2)
		for px in range(sx + inset_x, sx + 60 - inset_x):
			var lx: int = px - sx
			if row_y == 31 or row_y == 32:
				_set_px(img, px, sy + row_y, c_gold if (lx % 2 == 0) else c_abyss)
			elif absi(lx - 30) <= 3:
				_set_px(img, px, sy + row_y, c_crimson)
				if lx == 27 or lx == 33:
					_set_px(img, px, sy + row_y, c_gold)
			elif px == sx + inset_x or px == sx + 59 - inset_x:
				_set_px(img, px, sy + row_y, c_gold)
			else:
				_set_px(img, px, sy + row_y, c_slate if ((lx + row_y) % 2 == 0) else c_abyss)

	# Centered golden diamond relic clasp on stole.
	_fill_rect(img, sx + 28, sy + 35, 4, 4, c_gold)
	_fill_rect(img, sx + 29, sy + 36, 2, 2, c_crimson)

	_draw_bust_border(img, w, h, c_gold, c_abyss)
	return ImageTexture.create_from_image(img)


static func _draw_bust_border(img: Image, w: int, h: int, inner_col: Color, outer_col: Color) -> void:
	_fill_rect(img, 1, 1, w - 2, 1, inner_col)
	_fill_rect(img, 1, h - 2, w - 2, 1, inner_col)
	_fill_rect(img, 1, 1, 1, h - 2, inner_col)
	_fill_rect(img, w - 2, 1, 1, h - 2, inner_col)

	_fill_rect(img, 0, 0, w, 1, outer_col)
	_fill_rect(img, 0, h - 1, w, 1, outer_col)
	_fill_rect(img, 0, 0, 1, h, outer_col)
	_fill_rect(img, w - 1, 0, 1, h, outer_col)


static func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


static func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var sx: int = maxi(0, x0)
	var sy: int = maxi(0, y0)
	var ex: int = mini(w, x0 + rw)
	var ey: int = mini(h, y0 + rh)
	for y in range(sy, ey):
		for x in range(sx, ex):
			img.set_pixel(x, y, col)


static func _bayer_threshold(x: int, y: int) -> float:
	var idx: int = (y & 3) * 4 + (x & 3)
	return (float(BAYER_4X4[idx]) + 0.5) / 16.0


static func _hash_int(x: int, y: int, seed_val: int) -> int:
	var n: int = x * 374761393 + y * 668265263 + seed_val * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return n & 0x7FFFFFFF


static func _draw_night_clouds(img: Image, w: int) -> void:
	# Scalloped cloud lobes: [cx, cy, rx, ry] — parted cleanly around turret (144..190) and moon (218..256).
	var lobes: Array[Vector4] = [
		Vector4(16.0, 12.0, 32.0, 20.0),
		Vector4(48.0, 8.0, 28.0, 18.0),
		Vector4(78.0, 16.0, 26.0, 16.0),
		Vector4(106.0, 10.0, 26.0, 15.0),
		Vector4(126.0, 4.0, 20.0, 12.0),
		Vector4(206.0, 4.0, 16.0, 10.0),
		Vector4(278.0, 10.0, 26.0, 17.0),
		Vector4(306.0, 15.0, 30.0, 19.0),
		Vector4(328.0, 8.0, 24.0, 18.0),
	]

	for y in range(0, 42):
		for x in range(w):
			# Keep upper center around spire and moon window crisp bone-white.
			var min_dist_sq: float = 99.0
			for lobe in lobes:
				var dx: float = (float(x) - lobe.x) / lobe.z
				var dy: float = (float(y) - lobe.y) / lobe.w
				var d2: float = dx * dx + dy * dy
				if d2 < min_dist_sq:
					min_dist_sq = d2
			# Subtle horizontal ink cloud ceiling on very top edges.
			var solid_cloud: bool = min_dist_sq <= 1.0
			var edge_band: bool = (not solid_cloud) and (min_dist_sq <= 1.24)
			if y <= 2 and (x < 142 or x > 192) and (x < 224 or x > 248):
				solid_cloud = true
			if solid_cloud:
				img.set_pixel(x, y, COLOR_ABYSS)
			elif edge_band:
				var fringe: float = (1.24 - min_dist_sq) / 0.24
				if fringe * 0.85 > _bayer_threshold(x, y):
					img.set_pixel(x, y, COLOR_ABYSS)

	# Sparse 1-bit floating ink cloud wisps.
	_fill_rect(img, 84, 34, 24, 1, COLOR_ABYSS)
	_fill_rect(img, 90, 35, 14, 1, COLOR_ABYSS)
	_fill_rect(img, 204, 21, 12, 1, COLOR_ABYSS)
	_fill_rect(img, 256, 33, 20, 1, COLOR_ABYSS)
	_fill_rect(img, 260, 34, 10, 1, COLOR_ABYSS)

	# Sparse woodcut stars embedded high in the pitch-black cloud canopy.
	var stars: Array[Vector2i] = [
		Vector2i(14, 8),
		Vector2i(36, 15),
		Vector2i(58, 6),
		Vector2i(92, 10),
		Vector2i(118, 7),
		Vector2i(284, 9),
		Vector2i(308, 13),
		Vector2i(321, 6),
	]
	for idx in range(stars.size()):
		var st: Vector2i = stars[idx]
		if st.x >= 0 and st.x < w and st.y >= 0 and st.y < 36:
			img.set_pixel(st.x, st.y, COLOR_BONE)
			if idx == 1 or idx == 5:
				_set_px(img, st.x - 1, st.y, COLOR_BEVEL)
				_set_px(img, st.x + 1, st.y, COLOR_BEVEL)
				_set_px(img, st.x, st.y - 1, COLOR_BEVEL)
				_set_px(img, st.x, st.y + 1, COLOR_BEVEL)


static func _draw_hollow_moon(img: Image, cx: int, cy: int) -> void:
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			var dist: float = sqrt(float(dx * dx + dy * dy))
			var px: int = cx + dx
			var py: int = cy + dy
			if dist >= 8.1 and dist <= 10.6:
				_set_px(img, px, py, COLOR_ABYSS)
			elif dist < 8.1:
				_set_px(img, px, py, COLOR_BONE)
				# Engraved woodcut crescent shadow arc on lower-right inner edge.
				var inner_dx: float = float(dx - 2)
				var inner_dy: float = float(dy - 1)
				var inner_d: float = sqrt(inner_dx * inner_dx + inner_dy * inner_dy)
				if inner_d > 7.4 and dx > 0:
					if 0.52 > _bayer_threshold(px, py):
						_set_px(img, px, py, COLOR_ABYSS)

	# Four crisp cardinal 1-bit ray ticks.
	_fill_rect(img, cx, cy - 14, 1, 2, COLOR_ABYSS)
	_fill_rect(img, cx, cy + 13, 1, 2, COLOR_ABYSS)
	_fill_rect(img, cx - 14, cy, 2, 1, COLOR_ABYSS)
	_fill_rect(img, cx + 13, cy, 2, 1, COLOR_ABYSS)


static func _draw_distant_crags(img: Image, w: int) -> void:
	var left_heights: PackedInt32Array = [
		58, 56, 57, 54, 53, 55, 58, 61, 60, 62, 65, 67, 68, 70, 72, 74, 76, 78,
	]
	for i in range(left_heights.size()):
		var top_y: int = left_heights[i]
		_fill_rect(img, i, top_y, 1, 90 - top_y, COLOR_ABYSS)
		if i % 2 == 0:
			_set_px(img, i, top_y, COLOR_BEVEL)

	var right_heights: PackedInt32Array = [
		78, 76, 73, 71, 68, 66, 63, 60, 58, 56, 57, 54, 52, 53, 56, 58, 59, 60,
	]
	var start_x: int = w - right_heights.size()
	for i in range(right_heights.size()):
		var top_y: int = right_heights[i]
		var px: int = start_x + i
		_fill_rect(img, px, top_y, 1, 90 - top_y, COLOR_ABYSS)
		if i % 2 == 1:
			_set_px(img, px, top_y, COLOR_BEVEL)


static func _draw_brick_wall(
	img: Image,
	x0: int,
	y0: int,
	x1: int,
	y1: int,
	shadow_x_start: int,
	seed_val: int,
	breach_x0: int,
	breach_x1: int,
	breach_depth_y: int
) -> void:
	var brick_h: int = 5
	var brick_w: int = 10
	var breach_mid: int = int((breach_x0 + breach_x1) / 2)
	var breach_half: int = maxi(1, int((breach_x1 - breach_x0) / 2))

	for y in range(y0, y1):
		var rel_y: int = y - y0
		var row: int = int(rel_y / brick_h)
		var local_y: int = rel_y % brick_h
		var row_jitter: int = (_hash_int(row, seed_val, 17) % 3) - 1
		var row_offset: int = (5 if (row % 2 == 1) else 0) + row_jitter

		for x in range(x0, x1):
			# Carve optional jagged V-breach into upper ruined masonry.
			if breach_x0 >= 0 and x >= breach_x0 and x <= breach_x1:
				var dist_mid: int = absi(x - breach_mid)
				var notch_drop: int = int(float(breach_depth_y - y0) * float(breach_half - dist_mid) / float(breach_half))
				var jag: int = _hash_int(x, seed_val, 31) % 3
				if y < y0 + notch_drop - jag:
					continue

			# Strong outer ink silhouette edges.
			if x == x0 or x == x1 - 1 or y == y1 - 1:
				_set_px(img, x, y, COLOR_ABYSS)
				continue

			# Crisp 1px top lip outline on intact or breached masonry edge.
			var above_open: bool = (y == y0)
			if not above_open and breach_x0 >= 0 and x >= breach_x0 and x <= breach_x1:
				var dist_m2: int = absi(x - breach_mid)
				var drop2: int = int(float(breach_depth_y - y0) * float(breach_half - dist_m2) / float(breach_half))
				var jag2: int = _hash_int(x, seed_val, 31) % 3
				if y - 1 < y0 + drop2 - jag2:
					above_open = true
			if above_open:
				_set_px(img, x, y, COLOR_ABYSS)
				continue

			# Hand-offset horizontal & vertical mortar seams.
			var shifted_x: int = x - x0 + row_offset + brick_w * 2
			var local_x: int = shifted_x % brick_w
			var brick_id: int = int(shifted_x / brick_w)
			var is_mortar: bool = (local_y == 0) or (local_x == 0)
			if is_mortar:
				_set_px(img, x, y, COLOR_ABYSS)
				continue

			# Right-side shadow flank with crisp engraved vertical woodcut hatching.
			if x >= shadow_x_start:
				var hatch_col: Color = COLOR_BEVEL
				if ((x + row) % 3 == 0) or ((x + y) % 5 == 0 and local_y >= 2):
					hatch_col = COLOR_ABYSS
				_set_px(img, x, y, hatch_col)
				continue

			# Lit bone-frost stone face with subtle weathered cracks and bevel specks.
			var h_val: int = _hash_int(brick_id, row, seed_val) % 29
			if h_val == 0 and local_x >= 3 and local_x <= 6 and local_y == 2:
				_set_px(img, x, y, COLOR_ABYSS)
			elif h_val == 1 and local_x >= 4 and local_x <= 5 and local_y == 3:
				_set_px(img, x, y, COLOR_ABYSS)
			elif local_y == brick_h - 1 and ((x + brick_id) % 5 == 0):
				_set_px(img, x, y, COLOR_BEVEL)
			elif (_hash_int(x, y, seed_val + 9) % 41) == 0:
				_set_px(img, x, y, COLOR_BEVEL)
			else:
				_set_px(img, x, y, COLOR_BONE)


static func _draw_battlements(
	img: Image,
	x0: int,
	x1: int,
	base_y: int,
	merlon_w: int,
	gap_w: int,
	merlon_h: int,
	seed_val: int,
	breach_x0: int,
	breach_x1: int
) -> void:
	var stride: int = merlon_w + gap_w
	var cur_x: int = x0
	while cur_x <= x1:
		var m_end: int = mini(x1, cur_x + merlon_w - 1)
		var m_mid: int = int((cur_x + m_end) / 2)
		if breach_x0 >= 0 and m_mid >= breach_x0 and m_mid <= breach_x1:
			# Crumbled broken stub teeth inside breach.
			var stub_h: int = 1 + (_hash_int(cur_x, seed_val, 53) % 3)
			_fill_rect(img, cur_x, base_y - stub_h, maxi(1, m_end - cur_x), stub_h, COLOR_ABYSS)
			if m_end - cur_x >= 3 and stub_h >= 2:
				_fill_rect(img, cur_x + 1, base_y - stub_h + 1, m_end - cur_x - 2, stub_h - 1, COLOR_BONE)
		else:
			var mh: int = merlon_h
			if (_hash_int(cur_x, seed_val, 71) % 7) == 0:
				mh = maxi(3, merlon_h - 2)
			var top_y: int = base_y - mh
			for y in range(top_y, base_y):
				for x in range(cur_x, m_end + 1):
					if y == top_y or x == cur_x or x == m_end:
						_set_px(img, x, y, COLOR_ABYSS)
					elif x == m_end - 1 and y > top_y + 1:
						_set_px(img, x, y, COLOR_BEVEL)
					else:
						_set_px(img, x, y, COLOR_BONE)
		cur_x += stride


static func _draw_wall_buttress(img: Image, x0: int, y0: int, x1: int, y1: int, shaded: bool) -> void:
	var face_col: Color = COLOR_BEVEL if shaded else COLOR_BONE
	for y in range(y0, y1):
		for x in range(x0, x1):
			if y == y0 or x == x0 or x == x1 - 1:
				_set_px(img, x, y, COLOR_ABYSS)
			elif shaded and ((x + y) % 2 == 0):
				_set_px(img, x, y, COLOR_ABYSS)
			elif y % 8 == 0:
				_set_px(img, x, y, COLOR_ABYSS)
			else:
				_set_px(img, x, y, face_col)


static func _draw_cornice_band(img: Image, x0: int, x1: int, y: int) -> void:
	_fill_rect(img, x0, y - 1, x1 - x0 + 1, 1, COLOR_ABYSS)
	_fill_rect(img, x0, y, x1 - x0 + 1, 1, COLOR_BONE)
	_fill_rect(img, x0, y + 1, x1 - x0 + 1, 1, COLOR_ABYSS)
	for x in range(x0 + 1, x1, 4):
		_set_px(img, x, y + 2, COLOR_ABYSS)
		_set_px(img, x + 1, y + 2, COLOR_ABYSS)


static func _draw_gabled_roof(img: Image, cx: int, peak_y: int, eave_y: int, half_w: int) -> void:
	var roof_h: int = maxi(1, eave_y - peak_y)
	for y in range(peak_y, eave_y + 1):
		var t: float = float(y - peak_y) / float(roof_h)
		var span: int = int(round(t * float(half_w)))
		for dx in range(-span, span + 1):
			var px: int = cx + dx
			if dx == -span:
				_set_px(img, px, y, COLOR_ABYSS)
			elif dx == -span + 1 and y > peak_y:
				_set_px(img, px, y, COLOR_BONE)
			elif dx == span:
				_set_px(img, px, y, COLOR_ABYSS)
			elif y == eave_y:
				_set_px(img, px, y, COLOR_ABYSS)
			elif dx < 0 and (y % 4 == 0) and absi(dx) < span - 1:
				_set_px(img, px, y, COLOR_BEVEL)
			elif dx > 0 and ((dx + y) % 4 == 0):
				_set_px(img, px, y, COLOR_SLATE)
			else:
				_set_px(img, px, y, COLOR_ABYSS)

	# Crisp bone eave highlight underneath lit roof edge.
	_fill_rect(img, cx - half_w, eave_y + 1, half_w * 2 + 1, 1, COLOR_BONE)
	_fill_rect(img, cx - half_w + 1, eave_y + 2, half_w * 2 - 1, 1, COLOR_ABYSS)


static func _draw_pennant(img: Image, mast_x: int, roof_peak_y: int) -> void:
	# Spire finial & vertical mast.
	_fill_rect(img, mast_x, roof_peak_y - 9, 1, 10, COLOR_ABYSS)
	_set_px(img, mast_x - 1, roof_peak_y - 1, COLOR_ABYSS)
	_set_px(img, mast_x + 1, roof_peak_y - 1, COLOR_ABYSS)

	# Forked fluttering pennant streaming rightward.
	_fill_rect(img, mast_x + 1, roof_peak_y - 8, 12, 1, COLOR_ABYSS)
	_fill_rect(img, mast_x + 1, roof_peak_y - 7, 15, 1, COLOR_ABYSS)
	_fill_rect(img, mast_x + 1, roof_peak_y - 6, 11, 1, COLOR_ABYSS)
	_fill_rect(img, mast_x + 1, roof_peak_y - 5, 15, 1, COLOR_ABYSS)
	_fill_rect(img, mast_x + 1, roof_peak_y - 4, 9, 1, COLOR_ABYSS)
	# Crisp 1px bone-frost inner stripe for stark contrast against sky.
	_fill_rect(img, mast_x + 2, roof_peak_y - 6, 8, 1, COLOR_BONE)


static func _draw_arrow_slit(img: Image, cx: int, top_y: int, bottom_y: int, half_w: int) -> void:
	_fill_rect(img, cx - half_w, top_y, half_w * 2 + 1, bottom_y - top_y + 1, COLOR_ABYSS)
	_fill_rect(img, cx - half_w - 1, bottom_y + 1, half_w * 2 + 3, 1, COLOR_BONE)
	_fill_rect(img, cx - half_w - 1, bottom_y + 2, half_w * 2 + 3, 1, COLOR_ABYSS)


static func _draw_pointed_arch(
	img: Image,
	cx: int,
	top_y: int,
	bottom_y: int,
	half_w: int,
	draw_voussoirs: bool,
	is_main_gate: bool
) -> void:
	var arch_h: int = maxi(half_w, int(float(half_w) * 1.15))
	var spring_y: int = top_y + arch_h

	# Outer carved stone voussoir ring for dramatic Gothic relief.
	if draw_voussoirs:
		var ring_pad: int = 3 if is_main_gate else 2
		for y in range(top_y - ring_pad, bottom_y + 1):
			var outer_hw: int = half_w + ring_pad
			if y < spring_y:
				var rt: float = float(y - (top_y - ring_pad)) / float(maxi(1, arch_h + ring_pad))
				if rt < 0.0:
					continue
				outer_hw = int(round(sqrt(rt) * float(half_w + ring_pad)))
			for dx in range(-outer_hw, outer_hw + 1):
				var px: int = cx + dx
				if absi(dx) == outer_hw or y == top_y - ring_pad:
					_set_px(img, px, y, COLOR_ABYSS)
				elif is_main_gate and y < spring_y and ((absi(dx) + y) % 5 == 0):
					_set_px(img, px, y, COLOR_ABYSS)
				elif is_main_gate and y >= spring_y and (y % 5 == 0):
					_set_px(img, px, y, COLOR_ABYSS)
				else:
					_set_px(img, px, y, COLOR_BONE)

	# Pitch-black pointed Gothic arch opening.
	for y in range(top_y, bottom_y + 1):
		var inner_hw: int = half_w
		if y < spring_y:
			var t: float = float(y - top_y) / float(maxi(1, arch_h))
			inner_hw = int(round(sqrt(t) * float(half_w)))
		for dx in range(-inner_hw, inner_hw + 1):
			var px: int = cx + dx
			var col: Color = COLOR_ABYSS
			if is_main_gate and y > top_y + 4 and y < bottom_y - 1:
				# Subtle recessed portcullis grid inside main gatehouse arch.
				var on_bar_v: bool = (absi(dx) == 0) or (absi(dx) == 4) or (absi(dx) == 8)
				var on_bar_h: bool = (y == spring_y) or (y == spring_y + 7) or (y == spring_y + 14)
				if (on_bar_v or on_bar_h) and y < spring_y + 16:
					col = COLOR_SLATE
			_set_px(img, px, y, col)

	if is_main_gate:
		_fill_rect(img, cx - half_w - 3, bottom_y, half_w * 2 + 7, 2, COLOR_ABYSS)


static func _draw_foreground_ground(img: Image, w: int, h: int, ground_y: int) -> void:
	# Calm pitch-black base under central TYPECAST crest so display lettering reads violently crisp.
	_fill_rect(img, 0, ground_y, w, h - ground_y, COLOR_ABYSS)

	# Subtle 3px Bayer feather along the calm central horizon.
	for y in range(ground_y - 3, ground_y):
		var density: float = float(y - (ground_y - 3) + 1) / 4.0
		for x in range(56, w - 56):
			if density * 0.72 > _bayer_threshold(x, y):
				img.set_pixel(x, y, COLOR_ABYSS)

	# Jagged left foreground rocky ridge and fallen rubble.
	for x in range(0, 68):
		var rise: int = int(round(float(68 - x) * 0.16))
		var jag: int = (_hash_int(x, 7, 307) % 4) - 1
		var top_y: int = ground_y - rise + jag
		_fill_rect(img, x, top_y, 1, h - top_y, COLOR_ABYSS)
		if x % 3 != 0 and x < 58:
			_set_px(img, x, top_y, COLOR_BONE)
		elif x < 62:
			_set_px(img, x, top_y, COLOR_BEVEL)

	# Jagged right foreground rocky ridge and fallen rubble.
	for x in range(w - 68, w):
		var rise: int = int(round(float(x - (w - 68)) * 0.15))
		var jag: int = (_hash_int(x, 9, 311) % 4) - 1
		var top_y: int = ground_y - rise + jag
		_fill_rect(img, x, top_y, 1, h - top_y, COLOR_ABYSS)
		if x % 3 != 1 and x > w - 58:
			_set_px(img, x, top_y, COLOR_BONE)
		elif x > w - 62:
			_set_px(img, x, top_y, COLOR_BEVEL)

	# Tumbled ruin stone blocks on outer foreground flanks (leaving center 52..280 calm).
	_draw_rubble_stone(img, 18, 88, 9, 5)
	_draw_rubble_stone(img, 36, 94, 7, 4)
	_draw_rubble_stone(img, 300, 89, 10, 5)
	_draw_rubble_stone(img, 286, 96, 6, 4)


static func _draw_rubble_stone(img: Image, x0: int, y0: int, rw: int, rh: int) -> void:
	_fill_rect(img, x0, y0, rw, rh, COLOR_SLATE)
	_fill_rect(img, x0, y0, rw - 1, 1, COLOR_BEVEL)
	_fill_rect(img, x0, y0, 1, rh - 1, COLOR_BEVEL)
