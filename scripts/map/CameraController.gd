class_name CameraController
extends Camera2D
## Camera2D 드래그/터치 이동(Pan), 휠/핀치 확대·축소(Zoom),
## [내 영토로 이동] 포커싱 및 축소(Macro) / 확대(Micro) LOD 시그널 제어

signal lod_changed(is_micro_detail: bool, zoom_level: float)

const MIN_ZOOM: float = 0.42
const MAX_ZOOM: float = 2.40
const ZOOM_STEP: float = 0.14
const MICRO_LOD_THRESHOLD: float = 0.85  ## 0.85 이상 확대 시 건물·주민·유닛 디테일 표시

var world_bounds: Rect2 = Rect2(0, 0, 2560, 1600)
var is_micro_lod: bool = true
var _is_dragging: bool = false
var _left_pressed: bool = false
var _left_press_pos: Vector2 = Vector2.ZERO
var _target_zoom: float = 0.95
var _target_position: Vector2 = Vector2(1280, 800)
var _shake_strength: float = 0.0
var _touch_points: Dictionary = {}
var _last_pinch_distance: float = 0.0


func _ready() -> void:
	limit_left = int(world_bounds.position.x)
	limit_top = int(world_bounds.position.y)
	limit_right = int(world_bounds.end.x)
	limit_bottom = int(world_bounds.end.y)
	_target_zoom = clampf(_target_zoom, _get_effective_min_zoom(), MAX_ZOOM)
	_target_position = _clamp_to_bounds(_target_position, _target_zoom)
	position = _target_position
	zoom = Vector2(_target_zoom, _target_zoom)
	_update_lod_state(true)


func focus_on_world_point(world_pos: Vector2, desired_zoom: float = 1.25) -> void:
	_target_zoom = clampf(desired_zoom, _get_effective_min_zoom(), MAX_ZOOM)
	_target_position = _clamp_to_bounds(world_pos, _target_zoom)


func snap_to_world_point(world_pos: Vector2, desired_zoom: float = 1.15) -> void:
	_target_zoom = clampf(desired_zoom, _get_effective_min_zoom(), MAX_ZOOM)
	_target_position = _clamp_to_bounds(world_pos, _target_zoom)
	position = _target_position
	zoom = Vector2(_target_zoom, _target_zoom)
	_update_lod_state(true)


func zoom_in_step() -> void:
	_set_zoom_level(_target_zoom + ZOOM_STEP * 1.5)


func zoom_out_step() -> void:
	_set_zoom_level(_target_zoom - ZOOM_STEP * 1.5)


func trigger_camera_shake(intensity: float = 10.0) -> void:
	_shake_strength = maxf(_shake_strength, intensity)


func _unhandled_input(event: InputEvent) -> void:
	# 마우스 드래그 Pan (우/중클릭 즉시 드래그 + 좌클릭 6px 이상 이동 시 드래그)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_left_pressed = mb.pressed
			if mb.pressed:
				_left_press_pos = mb.position
			else:
				_is_dragging = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_zoom_level(_target_zoom + ZOOM_STEP)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_zoom_level(_target_zoom - ZOOM_STEP)

	elif event is InputEventMouseMotion:
		if not _touch_points.is_empty():
			return
		var mm := event as InputEventMouseMotion
		if _left_pressed and not _is_dragging:
			if mm.position.distance_to(_left_press_pos) > 6.0:
				_is_dragging = true
		if _is_dragging:
			_target_position = _clamp_to_bounds(_target_position - mm.relative / zoom.x, _target_zoom)

	# 터치 및 핀치 Zoom / Pan 대응
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_points[st.index] = st.position
		else:
			_touch_points.erase(st.index)
		if _touch_points.size() < 2:
			_last_pinch_distance = 0.0

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touch_points[sd.index] = sd.position
		if _touch_points.size() == 1:
			_target_position = _clamp_to_bounds(_target_position - sd.relative / zoom.x, _target_zoom)
		elif _touch_points.size() >= 2:
			var keys := _touch_points.keys()
			var p1: Vector2 = _touch_points[keys[0]]
			var p2: Vector2 = _touch_points[keys[1]]
			var dist := p1.distance_to(p2)
			if _last_pinch_distance > 10.0:
				var ratio := dist / _last_pinch_distance
				_set_zoom_level(_target_zoom * ratio)
			_last_pinch_distance = dist


func _process(delta: float) -> void:
	# 키보드 WASD / 방향키 카메라 이동 지원
	var move_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_dir.y += 1.0
	if move_dir != Vector2.ZERO:
		_target_position = _clamp_to_bounds(_target_position + move_dir.normalized() * (650.0 / zoom.x) * delta, _target_zoom)

	_target_zoom = clampf(_target_zoom, _get_effective_min_zoom(), MAX_ZOOM)
	_target_position = _clamp_to_bounds(_target_position, _target_zoom)

	var current_z := lerpf(zoom.x, _target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	zoom = Vector2(current_z, current_z)
	position = _clamp_to_bounds(position.lerp(_target_position, clampf(delta * 10.0, 0.0, 1.0)), current_z)

	if _shake_strength > 0.1:
		offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = lerpf(_shake_strength, 0.0, delta * 8.0)
	else:
		offset = Vector2.ZERO

	_update_lod_state(false)


func _set_zoom_level(new_zoom: float) -> void:
	_target_zoom = clampf(new_zoom, _get_effective_min_zoom(), MAX_ZOOM)
	_target_position = _clamp_to_bounds(_target_position, _target_zoom)


func _get_effective_min_zoom() -> float:
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return MIN_ZOOM
	var min_x := vp_size.x / maxf(1.0, world_bounds.size.x)
	var min_y := vp_size.y / maxf(1.0, world_bounds.size.y)
	return clampf(maxf(MIN_ZOOM, maxf(min_x, min_y)), MIN_ZOOM, MAX_ZOOM)


func _update_lod_state(force_emit: bool) -> void:
	var new_micro := zoom.x >= MICRO_LOD_THRESHOLD
	if force_emit or new_micro != is_micro_lod:
		is_micro_lod = new_micro
		lod_changed.emit(is_micro_lod, zoom.x)


func _clamp_to_bounds(pos: Vector2, zoom_val: float = -1.0) -> Vector2:
	var z := zoom_val if zoom_val > 0.0 else zoom.x
	z = maxf(0.01, z)
	var vp_size := get_viewport_rect().size
	var half_view := (vp_size * 0.5) / z
	var min_x := world_bounds.position.x + half_view.x
	var max_x := world_bounds.end.x - half_view.x
	var min_y := world_bounds.position.y + half_view.y
	var max_y := world_bounds.end.y - half_view.y

	var clamped_x := (world_bounds.position.x + world_bounds.end.x) * 0.5 if min_x >= max_x else clampf(pos.x, min_x, max_x)
	var clamped_y := (world_bounds.position.y + world_bounds.end.y) * 0.5 if min_y >= max_y else clampf(pos.y, min_y, max_y)
	return Vector2(clamped_x, clamped_y)
