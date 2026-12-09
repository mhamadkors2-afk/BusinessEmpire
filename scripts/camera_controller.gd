extends Node3D
class_name BusinessCameraController

@export var movement_speed: float = 18.0
@export var zoom_step: float = 2.0
@export var min_distance: float = 9.0
@export var max_distance: float = 42.0
@export var drag_sensitivity: float = 0.006

var target: Vector3 = Vector3.ZERO
var yaw: float = 0.0
var pitch: float = -0.58
var distance: float = 27.0
var camera: Camera3D
var touch_positions: Dictionary = {}

func _ready() -> void:
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		push_error("BusinessCameraController requires a Camera3D child.")
		return
	_update_camera()

func _process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	input_vector.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_vector.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	if input_vector.length_squared() > 0.0:
		_move_target(input_vector.normalized(), delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_positions[event.index] = event.position
		else:
			touch_positions.erase(event.index)
	elif event is InputEventScreenDrag:
		if touch_positions.size() >= 2:
			var previous_distance := _touch_distance(event.index, event.position, true)
			var previous_midpoint := _touch_midpoint(event.index, event.position, true)
			touch_positions[event.index] = event.position
			var current_distance := _touch_distance(event.index, event.position, false)
			var current_midpoint := _touch_midpoint(event.index, event.position, false)
			if previous_distance > 0.0 and current_distance > 0.0:
				zoom((previous_distance - current_distance) * 0.035)
			var midpoint_delta := current_midpoint - previous_midpoint
			var right := Vector3(cos(yaw), 0.0, -sin(yaw))
			var forward := Vector3(sin(yaw), 0.0, cos(yaw))
			target += (-right * midpoint_delta.x + forward * midpoint_delta.y) * distance * 0.0018
			_update_camera()
		else:
			touch_positions[event.index] = event.position
			yaw -= event.relative.x * drag_sensitivity
			pitch = clampf(pitch - event.relative.y * drag_sensitivity, -1.15, -0.18)
			_update_camera()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x * drag_sensitivity
		pitch = clampf(pitch - event.relative.y * drag_sensitivity, -1.15, -0.18)
		_update_camera()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var forward := Vector3(sin(yaw), 0.0, cos(yaw))
		target += (-right * event.relative.x + forward * event.relative.y) * distance * 0.002
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(-zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(zoom_step)

func _touch_distance(changed_index: int, changed_position: Vector2, use_previous: bool) -> float:
	var positions: Array[Vector2] = []
	for key in touch_positions:
		if int(key) == changed_index:
			positions.append(touch_positions[key] if use_previous else changed_position)
		else:
			positions.append(touch_positions[key])
	if positions.size() < 2:
		return 0.0
	return positions[0].distance_to(positions[1])

func _touch_midpoint(changed_index: int, changed_position: Vector2, use_previous: bool) -> Vector2:
	var positions: Array[Vector2] = []
	for key in touch_positions:
		if int(key) == changed_index:
			positions.append(touch_positions[key] if use_previous else changed_position)
		else:
			positions.append(touch_positions[key])
	if positions.size() < 2:
		return Vector2.ZERO
	return (positions[0] + positions[1]) * 0.5

func move_direction(direction: Vector2, delta: float = 0.25) -> void:
	if direction.length_squared() > 0.0:
		_move_target(direction.normalized(), delta)

func _move_target(direction: Vector2, delta: float) -> void:
	var forward := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := Vector3(forward.z, 0.0, -forward.x)
	target += (right * direction.x + forward * direction.y) * movement_speed * delta
	_update_camera()

func zoom(amount: float) -> void:
	distance = clampf(distance + amount, min_distance, max_distance)
	_update_camera()

func travel_to(world_position: Vector3) -> void:
	target = world_position
	_update_camera()

func _update_camera() -> void:
	if camera == null:
		return
	var horizontal := cos(pitch) * distance
	camera.position = target + Vector3(
		sin(yaw) * horizontal,
		-sin(pitch) * distance,
		cos(yaw) * horizontal
	)
	camera.look_at(target, Vector3.UP)
