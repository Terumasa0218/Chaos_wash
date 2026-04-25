extends Node3D
class_name PlayerCameraController

## Controls the first-person camera with mouse look.
## Attach this script to the Head node.

@export_group("Mouse")
@export var capture_mouse_on_start: bool = true
@export var toggle_mouse_on_ui_cancel: bool = true
@export var mouse_sensitivity: float = 0.003
@export var invert_y: bool = false

@export_group("Pitch Limits")
@export_range(-89.0, 0.0) var pitch_min_degrees: float = -60.0
@export_range(0.0, 89.0) var pitch_max_degrees: float = 30.0

@export_group("Smoothing")
@export var use_rotation_smoothing: bool = false
@export var rotation_smoothing: float = 15.0

var _yaw: float = 0.0
var _pitch: float = 0.0
var _target_yaw: float = 0.0
var _target_pitch: float = 0.0
var _is_web: bool = false


func _ready() -> void:
	_is_web = OS.get_name() == "Web"
	
	# Initialize pitch to current rotation
	_pitch = rotation.x
	_target_pitch = _pitch
	
	# Only auto-capture on native platforms (web requires user click)
	if capture_mouse_on_start and not _is_web:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	# Toggle mouse capture with Escape
	if toggle_mouse_on_ui_cancel and event.is_action_pressed(&"ui_cancel"):
		var next: Input.MouseMode = Input.MOUSE_MODE_VISIBLE if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		Input.set_mouse_mode(next)
		return


func _input(event: InputEvent) -> void:
	# Click to capture mouse (must be in _input for web - _unhandled_input may miss clicks)
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.pressed and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_target_yaw -= motion.relative.x * mouse_sensitivity

		var pitch_direction: float = 1.0 if invert_y else -1.0
		_target_pitch += motion.relative.y * mouse_sensitivity * pitch_direction
		_target_pitch = clamp(_target_pitch, deg_to_rad(pitch_min_degrees), deg_to_rad(pitch_max_degrees))


func _physics_process(delta: float) -> void:
	if use_rotation_smoothing and rotation_smoothing > 0.0:
		_yaw = lerp_angle(_yaw, _target_yaw, rotation_smoothing * delta)
		_pitch = lerp(_pitch, _target_pitch, rotation_smoothing * delta)
	else:
		_yaw = _target_yaw
		_pitch = _target_pitch
	
	# Apply yaw and pitch directly to this node (Head)
	rotation.y = _yaw
	rotation.x = _pitch
