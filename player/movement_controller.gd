extends CharacterBody3D
class_name MovementController

@export_group("Camera")
@export var enable_camera_relative: bool = true

@export_group("Movement")
@export var move_speed: float = 3.6
@export var sprint_speed: float = 10.5
@export var acceleration: float = 70.0
@export var deceleration: float = 70.0
@export var air_acceleration: float = 4.0
@export var jump_velocity: float = 7.0
@export var gravity: float = 28.0
@export var max_fall_speed: float = 54.0


func _physics_process(delta: float) -> void:
	var move_axis: Vector2 = _read_move_axis()
	var input_direction: Vector3 = _get_input_direction(move_axis)
	var is_sprinting: bool = _is_sprinting()

	if is_on_floor():
		_handle_jump_request()

	velocity = _compute_velocity(velocity, input_direction, is_sprinting, delta)
	move_and_slide()


func _get_input_direction(move_axis: Vector2) -> Vector3:
	var raw: Vector3 = Vector3(move_axis.x, 0.0, move_axis.y)
	if enable_camera_relative:
		return _get_camera_relative_direction(raw).normalized()
	return raw.normalized()


func _read_move_axis() -> Vector2:
	var axis: Vector2 = Vector2.ZERO
	if Input.is_action_pressed(&"move_left"):
		axis.x -= 1.0
	if Input.is_action_pressed(&"move_right"):
		axis.x += 1.0
	if Input.is_action_pressed(&"move_forward"):
		axis.y -= 1.0
	if Input.is_action_pressed(&"move_back"):
		axis.y += 1.0
	return axis.limit_length(1.0)


func _is_sprinting() -> bool:
	return InputMap.has_action(&"sprint") and Input.is_action_pressed(&"sprint")


func _handle_jump_request() -> void:
	if not InputMap.has_action(&"jump"):
		return
	if Input.is_action_just_pressed(&"jump") and is_on_floor():
		velocity.y = jump_velocity


func _compute_velocity(
	current_velocity: Vector3,
	input_direction: Vector3,
	is_sprinting: bool,
	delta: float
) -> Vector3:
	var v: Vector3 = current_velocity
	v = _apply_horizontal_movement(v, input_direction, is_sprinting, delta)
	v = _apply_gravity(v, delta)
	return v


func _apply_horizontal_movement(
	v: Vector3,
	input_direction: Vector3,
	is_sprinting: bool,
	delta: float
) -> Vector3:
	var base_speed: float = sprint_speed if is_sprinting else move_speed
	var base_accel: float = acceleration if is_on_floor() else air_acceleration
	var on_ground: bool = is_on_floor()

	var current_horizontal: Vector3 = Vector3(v.x, 0.0, v.z)
	var current_speed: float = current_horizontal.length()

	if input_direction.length_squared() < 0.01:
		var decel: float = deceleration if on_ground else air_acceleration
		# Preserve sprint speed when airborne and holding sprint
		var min_speed: float = 0.0
		if not on_ground and is_sprinting and current_speed >= sprint_speed * 0.9:
			min_speed = sprint_speed
		var decel_speed: float = move_toward(current_speed, min_speed, decel * delta)
		if current_speed > 0.01:
			var dir: Vector3 = current_horizontal.normalized()
			v.x = dir.x * decel_speed
			v.z = dir.z * decel_speed
		else:
			v.x = 0.0
			v.z = 0.0
		return v

	# Preserve momentum when airborne and sprinting
	var target_speed: float = base_speed
	if not on_ground and is_sprinting and current_speed >= sprint_speed * 0.9:
		target_speed = maxf(target_speed, current_speed)

	var target_velocity: Vector3 = input_direction * target_speed
	v.x = move_toward(v.x, target_velocity.x, base_accel * delta)
	v.z = move_toward(v.z, target_velocity.z, base_accel * delta)

	return v


func _apply_gravity(v: Vector3, delta: float) -> Vector3:
	if is_on_floor():
		return v
	v.y = clamp(v.y - gravity * delta, -max_fall_speed, max_fall_speed)
	return v


func _get_camera_relative_direction(raw_input: Vector3) -> Vector3:
	var viewport: Viewport = get_viewport()
	if not viewport:
		return raw_input

	var camera: Camera3D = viewport.get_camera_3d()
	if not camera:
		return raw_input

	var cam_basis: Basis = camera.global_transform.basis
	var forward: Vector3 = -cam_basis.z
	var right: Vector3 = cam_basis.x

	forward.y = 0.0
	right.y = 0.0

	forward = forward.normalized()
	right = right.normalized()

	return (forward * -raw_input.z) + (right * raw_input.x)
