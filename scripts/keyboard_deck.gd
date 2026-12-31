class_name KeyboardDeck
extends Control

## Reusable ultra-tactile unified keyboard deck component for Typecast.
## Routes Android multi-touch (press-down with event.index), PC mouse clicks
## (ignoring emulated mouse-from-touch device < 0), and physical/BT keyboards
## through one unified press_key_slot(slot_id) handler.

signal key_pressed(key_id: String)

const COLOR_BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)         # #DCE6E0
const COLOR_BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)        # #6D7B76

const ALPHABET: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const HAPTIC_COOLDOWN_MS: int = 22
const HAPTIC_LETTER_MS: int = 10
const HAPTIC_SPACE_MS: int = 24
const SPARK_POOL_SIZE: int = 6

const PRESS_DROP_PX: float = 3.0
const NEIGHBOR_DIP_PX: float = 1.6
const NEIGHBOR_DIP_DOWN_SEC: float = 0.025
const NEIGHBOR_DIP_UP_SEC: float = 0.075
const FLASH_FADE_SEC: float = 0.11
const RELEASE_BOUNCE_SEC: float = 0.095

const ROW_1_KEYS: Array[String] = ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"]
const ROW_2_KEYS: Array[String] = ["A", "S", "D", "F", "G", "H", "J", "K", "L"]
const ROW_3_KEYS: Array[String] = ["Z", "X", "C", "V", "B", "N", "M", "BACK"]
const SPACE_NEIGHBORS: Array[String] = ["C", "V", "B", "N"]

@onready var tray_row_1: HBoxContainer = $TrayFrame/TrayMargin/TrayContent/TrayRow1
@onready var tray_row_2: HBoxContainer = $TrayFrame/TrayMargin/TrayContent/TrayRow2
@onready var tray_row_3: HBoxContainer = $TrayFrame/TrayMargin/TrayContent/TrayRow3
@onready var space_row: HBoxContainer = $TrayFrame/TrayMargin/TrayContent/SpaceRow
@onready var spark_layer: Control = $SparkLayer

var _key_blocks: Dictionary = {}
var _row_neighbors: Dictionary = {}
var _drop_tweens: Dictionary = {}
var _flash_tweens: Dictionary = {}
var _neighbor_tweens: Dictionary = {}
var _hold_counts: Dictionary = {}

var _touch_slots: Dictionary = {}
var _mouse_slot: String = ""
var _kb_slots: Dictionary = {}

var _spark_pool: Array[CPUParticles2D] = []
var _next_spark_idx: int = 0

var _highlighted_keys: Dictionary = {}
var _frozen_keys: Dictionary = {}
var _reject_tweens: Dictionary = {}
var _leap_tweens: Dictionary = {}
var _space_hint_active: bool = false
var _last_input_type: String = "TOUCH" if OS.has_feature("mobile") else "KB"
var _pulse_time: float = 0.0

var _input_enabled: bool = true
var _haptics_enabled: bool = true
var _last_haptic_ms: int = -1000


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	_enforce_ignore_children(self)
	_register_key_nodes()
	_build_neighbor_map()
	_build_spark_pool()
	set_process(false)


func _process(delta: float) -> void:
	if _highlighted_keys.is_empty() and not _space_hint_active:
		set_process(false)
		return
	_pulse_time += delta
	var wave: float = 0.5 + 0.5 * sin(_pulse_time * 4.2)
	for slot_key in _highlighted_keys.keys():
		var slot_id: String = str(slot_key)
		if _key_blocks.has(slot_id):
			var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
			if block != null:
				block.pulse_glow = wave
	if _space_hint_active and not _highlighted_keys.has("SPACE") and _key_blocks.has("SPACE"):
		var space_block: CarvedBlock = _key_blocks["SPACE"] as CarvedBlock
		if space_block != null:
			space_block.pulse_glow = 0.5 + 0.5 * sin(_pulse_time * 7.8)


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		release_all_keys()


func set_haptics_enabled(enabled: bool) -> void:
	_haptics_enabled = enabled


func get_last_input_type() -> String:
	return _last_input_type


func set_frozen_key(key_id: String, layers: int) -> void:
	var upper: String = key_id.to_upper()
	if upper.length() != 1 or not ALPHABET.contains(upper):
		return
	if not _key_blocks.has(upper):
		return
	var clamped: int = clampi(layers, 0, 3)
	var block: CarvedBlock = _key_blocks[upper] as CarvedBlock
	if block == null:
		return
	if clamped <= 0:
		_frozen_keys.erase(upper)
		block.frost_layers = 0
	else:
		_frozen_keys[upper] = clamped
		block.frost_layers = clamped
		block.press_drop_px = 0.0
	block.queue_redraw()


func get_frozen_layers(key_id: String) -> int:
	var upper: String = key_id.to_upper()
	return int(_frozen_keys.get(upper, 0))


func clear_all_frozen_keys() -> void:
	_frozen_keys.clear()

	for slot_key in _key_blocks.keys():
		var slot_id: String = str(slot_key)
		_kill_tween_in(_reject_tweens, slot_id)
		_kill_tween_in(_leap_tweens, slot_id)
		var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
		if block != null:
			block.frost_layers = 0
			block.jitter_x_px = 0.0
			block.leap_y_px = 0.0
			block.queue_redraw()

	pulse_space_hint(false)


func play_frozen_reject(key_id: String) -> void:
	var upper: String = key_id.to_upper()
	if not _key_blocks.has(upper):
		return
	var block: CarvedBlock = _key_blocks[upper] as CarvedBlock
	if block == null:
		return
	_kill_tween_in(_drop_tweens, upper)
	_kill_tween_in(_reject_tweens, upper)
	_kill_tween_in(_flash_tweens, upper)
	block.press_drop_px = 0.0
	block.rim_flash = 0.55

	var rattle_tw: Tween = create_tween()
	rattle_tw.tween_property(block, "jitter_x_px", -2.5, 0.022)
	rattle_tw.tween_property(block, "jitter_x_px", 2.5, 0.026)
	rattle_tw.tween_property(block, "jitter_x_px", -1.5, 0.024)
	rattle_tw.tween_property(block, "jitter_x_px", 1.0, 0.024)
	rattle_tw.tween_property(block, "jitter_x_px", 0.0, 0.024)
	_reject_tweens[upper] = rattle_tw

	var flash_tw: Tween = create_tween()
	flash_tw.tween_property(block, "rim_flash", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tweens[upper] = flash_tw


func play_frost_crack(key_id: String, remaining_layers: int, is_shatter: bool) -> void:
	var upper: String = key_id.to_upper()
	if not _key_blocks.has(upper):
		return
	var block: CarvedBlock = _key_blocks[upper] as CarvedBlock
	if block == null:
		return

	set_frozen_key(upper, 0 if is_shatter else remaining_layers)
	_kill_tween_in(_reject_tweens, upper)
	_kill_tween_in(_flash_tweens, upper)
	block.rim_flash = 1.0

	var recoil_tw: Tween = create_tween()
	if is_shatter:
		_kill_tween_in(_leap_tweens, upper)
		recoil_tw.tween_property(block, "jitter_x_px", -3.0, 0.020)
		recoil_tw.tween_property(block, "jitter_x_px", 3.0, 0.025)
		recoil_tw.tween_property(block, "jitter_x_px", 0.0, 0.035)
		_reject_tweens[upper] = recoil_tw
		var pop_tw: Tween = create_tween()
		pop_tw.tween_property(block, "leap_y_px", -5.0, 0.045).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pop_tw.tween_property(block, "leap_y_px", 0.0, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_leap_tweens[upper] = pop_tw
	else:
		recoil_tw.tween_property(block, "jitter_x_px", -2.0, 0.020)
		recoil_tw.tween_property(block, "jitter_x_px", 2.0, 0.024)
		recoil_tw.tween_property(block, "jitter_x_px", 0.0, 0.030)
		_reject_tweens[upper] = recoil_tw

	var flash_tw: Tween = create_tween()
	flash_tw.tween_property(block, "rim_flash", 0.0, 0.18 if is_shatter else 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tweens[upper] = flash_tw

	if not _spark_pool.is_empty():
		var deck_inv: Transform2D = get_global_transform().affine_inverse()
		var rect: Rect2 = _get_block_local_rect(block, deck_inv)
		_fire_spark_at(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 4.0), is_shatter)
		if is_shatter:
			_fire_spark_at(Vector2(rect.position.x + rect.size.x * 0.3, rect.position.y + 8.0), true)


func pulse_space_hint(active: bool) -> void:
	_space_hint_active = active
	if active:
		_apply_highlight_visual("SPACE", true)
		set_process(true)
	else:
		if not _highlighted_keys.has("SPACE"):
			_apply_highlight_visual("SPACE", false)
		if _highlighted_keys.is_empty():
			_pulse_time = 0.0
			set_process(false)


func play_key_leap(key_id: String) -> void:
	var upper: String = key_id.to_upper()
	if not _key_blocks.has(upper):
		return
	var block: CarvedBlock = _key_blocks[upper] as CarvedBlock
	if block == null:
		return
	_kill_tween_in(_leap_tweens, upper)
	_kill_tween_in(_flash_tweens, upper)
	block.rim_flash = 0.85

	var leap_tw: Tween = create_tween()
	leap_tw.tween_property(block, "leap_y_px", -6.0, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	leap_tw.tween_property(block, "leap_y_px", 0.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_leap_tweens[upper] = leap_tw

	var flash_tw: Tween = create_tween()
	flash_tw.tween_property(block, "rim_flash", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tweens[upper] = flash_tw


func set_highlighted_keys(keys: Array[String]) -> void:
	var next_map: Dictionary = {}
	for k in keys:
		var upper: String = k.to_upper()
		if _key_blocks.has(upper):
			next_map[upper] = true

	# Restore previously highlighted keys that are no longer active.
	for old_key in _highlighted_keys.keys():
		var old_id: String = str(old_key)
		if not next_map.has(old_id) and not (old_id == "SPACE" and _space_hint_active):
			_apply_highlight_visual(old_id, false)

	_highlighted_keys = next_map
	for new_key in _highlighted_keys.keys():
		var new_id: String = str(new_key)
		_apply_highlight_visual(new_id, true)
	if _space_hint_active:
		_apply_highlight_visual("SPACE", true)

	if _highlighted_keys.is_empty() and not _space_hint_active:
		_pulse_time = 0.0
		set_process(false)
	else:
		set_process(true)


func release_all_keys() -> void:
	_touch_slots.clear()
	_mouse_slot = ""
	_kb_slots.clear()

	var active_slots: Array[String] = []
	for slot_key in _hold_counts.keys():
		active_slots.append(str(slot_key))
	_hold_counts.clear()

	for slot_id in active_slots:
		release_key_slot(slot_id)


func press_key_slot(slot_id: String) -> void:
	if not _key_blocks.has(slot_id):
		return
	var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
	if block == null:
		return

	if get_frozen_layers(slot_id) > 0:
		_trigger_haptic(false)
		key_pressed.emit(slot_id)
		return

	_kill_tween_in(_drop_tweens, slot_id)
	_kill_tween_in(_flash_tweens, slot_id)
	_kill_tween_in(_neighbor_tweens, slot_id)

	# Instant 3px vertical drop + bright #DCE6E0 rim flash.
	block.set_visual_drop(PRESS_DROP_PX, 1.0)

	var flash_tw: Tween = create_tween()
	flash_tw.tween_property(block, "rim_flash", 0.0, FLASH_FADE_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tweens[slot_id] = flash_tw

	_trigger_neighbor_dip(slot_id)
	_emit_sparks_for_slot(slot_id, block)
	_trigger_haptic(slot_id == "SPACE")
	key_pressed.emit(slot_id)


func release_key_slot(slot_id: String) -> void:
	if not _key_blocks.has(slot_id):
		return
	if get_frozen_layers(slot_id) > 0:
		return
	var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
	if block == null:
		return

	_kill_tween_in(_drop_tweens, slot_id)
	var recoil_tw: Tween = create_tween()
	recoil_tw.tween_property(block, "press_drop_px", 0.0, RELEASE_BOUNCE_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_drop_tweens[slot_id] = recoil_tw


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if not _input_enabled:
				return
			_last_input_type = "TOUCH"
			var slot_id: String = _hit_test_slot(touch.position)
			if slot_id != "":
				if _touch_slots.has(touch.index):
					_release_touch_index(touch.index)
				_touch_slots[touch.index] = slot_id
				_begin_hold(slot_id)
				accept_event()
		else:
			if _touch_slots.has(touch.index):
				_release_touch_index(touch.index)
				accept_event()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		# Ignore emulated mouse-from-touch events so Android never double-fires.
		if mb.device < 0:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if not _input_enabled:
					return
				var slot_id: String = _hit_test_slot(mb.position)
				if slot_id != "":
					if _mouse_slot != "":
						_end_hold(_mouse_slot)
					_mouse_slot = slot_id
					_begin_hold(slot_id)
					accept_event()
			else:
				if _mouse_slot != "":
					var released: String = _mouse_slot
					_mouse_slot = ""
					_end_hold(released)
					accept_event()


func _input(event: InputEvent) -> void:
	# Release guard for touches/clicks lifted outside the deck bounds or canceled.
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if (not touch.pressed or touch.canceled) and _touch_slots.has(touch.index):
			_release_touch_index(touch.index)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device >= 0 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _mouse_slot != "":
			var released: String = _mouse_slot
			_mouse_slot = ""
			_end_hold(released)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed:
		return

	var slot_id: String = _keycode_to_slot(ke.keycode)
	if slot_id == "":
		return

	if ke.pressed:
		if ke.echo or not _input_enabled or not is_visible_in_tree():
			return
		_last_input_type = "KB"
		if not _kb_slots.has(ke.keycode):
			_kb_slots[ke.keycode] = slot_id
			_begin_hold(slot_id)
		get_viewport().set_input_as_handled()
	else:
		if _kb_slots.has(ke.keycode):
			var held_slot: String = str(_kb_slots[ke.keycode])
			_kb_slots.erase(ke.keycode)
			_end_hold(held_slot)


func _begin_hold(slot_id: String) -> void:
	var prev_count: int = int(_hold_counts.get(slot_id, 0))
	_hold_counts[slot_id] = prev_count + 1
	press_key_slot(slot_id)


func _end_hold(slot_id: String) -> void:
	if not _hold_counts.has(slot_id):
		return
	var next_count: int = int(_hold_counts[slot_id]) - 1
	if next_count <= 0:
		_hold_counts.erase(slot_id)
		release_key_slot(slot_id)
	else:
		_hold_counts[slot_id] = next_count


func _release_touch_index(touch_idx: int) -> void:
	if not _touch_slots.has(touch_idx):
		return
	var held_slot: String = str(_touch_slots[touch_idx])
	_touch_slots.erase(touch_idx)
	_end_hold(held_slot)


func _keycode_to_slot(keycode: Key) -> String:
	if keycode >= KEY_A and keycode <= KEY_Z:
		var offset: int = int(keycode) - int(KEY_A)
		return ALPHABET.substr(offset, 1)
	if keycode == KEY_SPACE:
		return "SPACE"
	if keycode == KEY_BACKSPACE:
		return "BACK"
	return ""


func _hit_test_slot(local_pos: Vector2) -> String:
	var deck_inv: Transform2D = get_global_transform().affine_inverse()

	# Pass 1: exact carved keycap bounds.
	for slot_key in _key_blocks.keys():
		var slot_id: String = str(slot_key)
		var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
		if block == null or not block.visible:
			continue
		var base_rect: Rect2 = _get_block_local_rect(block, deck_inv)
		if base_rect.has_point(local_pos):
			return slot_id

	# Pass 2: forgiving trench margins between keys (closest center wins, zero overlap ambiguity).
	var best_slot: String = ""
	var best_dist_sq: float = INF
	for slot_key in _key_blocks.keys():
		var slot_id: String = str(slot_key)
		var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
		if block == null or not block.visible:
			continue
		var base_rect: Rect2 = _get_block_local_rect(block, deck_inv)
		var pad_x: float = 6.0 if slot_id == "SPACE" else 1.5
		var pad_y: float = 4.0 if slot_id == "SPACE" else 3.5
		var expanded: Rect2 = Rect2(
			base_rect.position - Vector2(pad_x, pad_y),
			base_rect.size + Vector2(pad_x * 2.0, pad_y * 2.0)
		)
		if expanded.has_point(local_pos):
			var dist_sq: float = base_rect.get_center().distance_squared_to(local_pos)
			if dist_sq < best_dist_sq:
				best_dist_sq = dist_sq
				best_slot = slot_id

	return best_slot


func _get_block_local_rect(block: CarvedBlock, deck_inv: Transform2D) -> Rect2:
	var local_xform: Transform2D = deck_inv * block.get_global_transform()
	var p0: Vector2 = local_xform * Vector2.ZERO
	var p1: Vector2 = local_xform * Vector2(block.size.x, 0.0)
	var p2: Vector2 = local_xform * Vector2(0.0, block.size.y)
	var p3: Vector2 = local_xform * block.size
	var min_x: float = minf(minf(p0.x, p1.x), minf(p2.x, p3.x))
	var min_y: float = minf(minf(p0.y, p1.y), minf(p2.y, p3.y))
	var max_x: float = maxf(maxf(p0.x, p1.x), maxf(p2.x, p3.x))
	var max_y: float = maxf(maxf(p0.y, p1.y), maxf(p2.y, p3.y))
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


func _trigger_neighbor_dip(slot_id: String) -> void:
	if not _row_neighbors.has(slot_id):
		return
	var neighbors: Array = _row_neighbors[slot_id] as Array
	for item in neighbors:
		var nb_id: String = str(item)
		if int(_hold_counts.get(nb_id, 0)) > 0:
			continue
		if not _key_blocks.has(nb_id):
			continue
		var nb_block: CarvedBlock = _key_blocks[nb_id] as CarvedBlock
		if nb_block == null:
			continue
		_kill_tween_in(_neighbor_tweens, nb_id)
		var tw: Tween = create_tween()
		tw.tween_property(nb_block, "press_drop_px", NEIGHBOR_DIP_PX, NEIGHBOR_DIP_DOWN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(nb_block, "press_drop_px", 0.0, NEIGHBOR_DIP_UP_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_neighbor_tweens[nb_id] = tw


func _emit_sparks_for_slot(slot_id: String, block: CarvedBlock) -> void:
	if _spark_pool.is_empty():
		return
	var deck_inv: Transform2D = get_global_transform().affine_inverse()
	var rect: Rect2 = _get_block_local_rect(block, deck_inv)
	if slot_id == "SPACE":
		_fire_spark_at(Vector2(rect.position.x + rect.size.x * 0.25, rect.position.y + 4.0))
		_fire_spark_at(Vector2(rect.position.x + rect.size.x * 0.75, rect.position.y + 4.0))
	else:
		_fire_spark_at(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 3.0))


func _fire_spark_at(local_pos: Vector2, is_shatter_burst: bool = false) -> void:
	var burst: CPUParticles2D = _spark_pool[_next_spark_idx]
	_next_spark_idx = (_next_spark_idx + 1) % _spark_pool.size()
	burst.position = local_pos
	burst.amount = 10 if is_shatter_burst else 6
	burst.lifetime = 0.34 if is_shatter_burst else 0.26
	burst.spread = 115.0 if is_shatter_burst else 68.0
	burst.initial_velocity_min = 68.0 if is_shatter_burst else 42.0
	burst.initial_velocity_max = 148.0 if is_shatter_burst else 95.0
	burst.scale_amount_min = 1.5 if is_shatter_burst else 1.0
	burst.scale_amount_max = 3.0 if is_shatter_burst else 2.0
	burst.emitting = false
	burst.restart()
	burst.emitting = true


func _trigger_haptic(is_priority: bool) -> void:
	if OS.has_feature("mobile") and _haptics_enabled:
		var now_ms: int = Time.get_ticks_msec()
		if not is_priority and (now_ms - _last_haptic_ms) < HAPTIC_COOLDOWN_MS:
			return
		_last_haptic_ms = now_ms
		var duration_ms: int = HAPTIC_SPACE_MS if is_priority else HAPTIC_LETTER_MS
		Input.vibrate_handheld(duration_ms)


func _apply_highlight_visual(slot_id: String, active: bool) -> void:
	if not _key_blocks.has(slot_id):
		return
	var block: CarvedBlock = _key_blocks[slot_id] as CarvedBlock
	if block == null:
		return
	if active:
		block.accent_highlight = true
		block.rim_width = 2
		block.lip_color = COLOR_BONE
		block.pulse_glow = 0.75
	else:
		block.accent_highlight = false
		block.rim_width = 2 if slot_id == "SPACE" else 1
		block.lip_color = COLOR_BEVEL
		block.pulse_glow = 0.0
	block.queue_redraw()


func _register_key_nodes() -> void:
	_key_blocks.clear()
	_register_row_container(tray_row_1)
	_register_row_container(tray_row_2)
	_register_row_container(tray_row_3)
	_register_row_container(space_row)


func _register_row_container(container: Node) -> void:
	for child in container.get_children():
		if child is CarvedBlock:
			var block: CarvedBlock = child as CarvedBlock
			var slot_id: String = _node_name_to_slot(block.name)
			if slot_id != "":
				_key_blocks[slot_id] = block


func _node_name_to_slot(node_name: String) -> String:
	if node_name == "KeySpace":
		return "SPACE"
	if node_name == "KeyBackspace":
		return "BACK"
	if node_name.begins_with("Key") and node_name.length() == 4:
		return node_name.substr(3, 1).to_upper()
	return ""


func _build_neighbor_map() -> void:
	_row_neighbors.clear()
	_add_linear_neighbors(ROW_1_KEYS)
	_add_linear_neighbors(ROW_2_KEYS)
	_add_linear_neighbors(ROW_3_KEYS)
	var space_nb: Array[String] = []
	for s in SPACE_NEIGHBORS:
		space_nb.append(s)
	_row_neighbors["SPACE"] = space_nb


func _add_linear_neighbors(row: Array[String]) -> void:
	var count: int = row.size()
	for i in range(count):
		var slot_id: String = row[i]
		var nbs: Array[String] = []
		if i > 0:
			nbs.append(row[i - 1])
		if i + 1 < count:
			nbs.append(row[i + 1])
		_row_neighbors[slot_id] = nbs


func _build_spark_pool() -> void:
	_spark_pool.clear()
	for i in range(SPARK_POOL_SIZE):
		var burst: CPUParticles2D = CPUParticles2D.new()
		burst.name = "SparkBurst_%d" % i
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.amount = 6
		burst.lifetime = 0.26
		burst.direction = Vector2(0.0, -1.0)
		burst.spread = 68.0
		burst.gravity = Vector2(0.0, 260.0)
		burst.initial_velocity_min = 42.0
		burst.initial_velocity_max = 95.0
		burst.scale_amount_min = 1.0
		burst.scale_amount_max = 2.0
		burst.color = COLOR_BONE
		spark_layer.add_child(burst)
		_spark_pool.append(burst)


func _enforce_ignore_children(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			var ctrl: Control = child as Control
			ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_enforce_ignore_children(child)


func _kill_tween_in(table: Dictionary, key: String) -> void:
	if table.has(key):
		var existing: Tween = table[key] as Tween
		if existing != null and existing.is_valid():
			existing.kill()
		table.erase(key)
