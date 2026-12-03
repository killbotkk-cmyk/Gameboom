extends Node3D
class_name TouchCamera

@export var target: Node3D
@export var yaw: float = 90.0
@export var pitch: float = 22.0
@export var radius: float = 82.0
@export var min_radius: float = 28.0
@export var max_radius: float = 260.0
@export var swipe_sensitivity: float = 0.3
@export var pinch_sensitivity: float = 0.24
@export var follow_speed: float = 8.0

var top_bar: Control
var bottom_bar: Control
var _pointers: Dictionary = {}
var _pinch_distance: float = 0.0

func set_top_bar(bar: Control) -> void:
	top_bar = bar

func set_bottom_bar(bar: Control) -> void:
	bottom_bar = bar

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if not _is_ui_point(touch.position):
				_pointers[touch.index] = touch.position
				if _pointers.size() == 2:
					_pinch_distance = _current_pinch_distance()
		else:
			_pointers.erase(touch.index)
			if _pointers.size() < 2:
				_pinch_distance = 0.0
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if not _pointers.has(drag.index):
			return
		var pointer_count: int = _pointers.size()
		_pointers[drag.index] = drag.position
		if pointer_count == 1:
			yaw -= drag.relative.x * swipe_sensitivity
			pitch = clampf(pitch + drag.relative.y * swipe_sensitivity, -6.0, 82.0)
		elif pointer_count >= 2:
			var distance := _current_pinch_distance()
			if _pinch_distance > 0.0:
				radius = clampf(radius - (distance - _pinch_distance) * pinch_sensitivity, min_radius, max_radius)
			_pinch_distance = distance

func _is_ui_point(point: Vector2) -> bool:
	if top_bar != null and top_bar.get_global_rect().grow(14.0).has_point(point):
		return true
	if bottom_bar != null and bottom_bar.get_global_rect().grow(14.0).has_point(point):
		return true
	return false

func _current_pinch_distance() -> float:
	var keys: Array = _pointers.keys()
	if keys.size() < 2:
		return 0.0
	var a: Vector2 = _pointers[keys[0]]
	var b: Vector2 = _pointers[keys[1]]
	return a.distance_to(b)

func _process(delta: float) -> void:
	if target == null:
		return
	var focus: Vector3 = target.global_position + Vector3(0.0, 6.0, 0.0)
	var horizontal := cos(deg_to_rad(pitch))
	var offset := Vector3(
		horizontal * cos(deg_to_rad(yaw)),
		sin(deg_to_rad(pitch)),
		horizontal * sin(deg_to_rad(yaw))
	) * radius
	var desired: Vector3 = focus + offset
	global_position = global_position.lerp(desired, clampf(delta * follow_speed, 0.0, 1.0))
	look_at(focus, Vector3.UP)
