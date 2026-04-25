@tool
extends MeshInstance3D
## Floor with configurable grid overlay for graybox development.
## Uses perspective-independent line thickness like Godot's editor grid.

@export var grid_color: Color = Color(0.4, 0.4, 0.4):
	set(value):
		grid_color = value
		_update_shader_params()

@export var base_color: Color = Color(0.15, 0.15, 0.15):
	set(value):
		base_color = value
		_update_shader_params()

@export_group("Grid Size")

@export var grid_size: float = 10.0:
	set(value):
		grid_size = maxf(0.1, value)
		_update_shader_params()

@export_range(1, 20) var subdivisions: int = 10:
	set(value):
		subdivisions = clampi(value, 1, 20)
		_update_shader_params()

@export_group("Line Appearance")

@export_range(0.5, 5.0) var major_line_thickness: float = 1.5:
	set(value):
		major_line_thickness = clampf(value, 0.5, 5.0)
		_update_shader_params()

@export_range(0.5, 5.0) var minor_line_thickness: float = 1.0:
	set(value):
		minor_line_thickness = clampf(value, 0.5, 5.0)
		_update_shader_params()

@export_range(0.0, 1.0) var minor_line_alpha: float = 0.3:
	set(value):
		minor_line_alpha = clampf(value, 0.0, 1.0)
		_update_shader_params()

@export_group("Fade")

@export_range(10.0, 500.0) var fade_distance: float = 100.0:
	set(value):
		fade_distance = clampf(value, 10.0, 500.0)
		_update_shader_params()

var _material: ShaderMaterial


func _ready() -> void:
	_setup_material()


func _setup_material() -> void:
	if mesh and mesh.material is ShaderMaterial:
		_material = mesh.material
	else:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/floor/floor_grid.gdshader")
		if mesh:
			mesh.material = _material
	
	_update_shader_params()


func _update_shader_params() -> void:
	if not _material:
		return
	
	_material.set_shader_parameter("grid_color", Vector3(grid_color.r, grid_color.g, grid_color.b))
	_material.set_shader_parameter("base_color", Vector3(base_color.r, base_color.g, base_color.b))
	_material.set_shader_parameter("grid_size", grid_size)
	_material.set_shader_parameter("subdivisions", subdivisions)
	_material.set_shader_parameter("major_line_thickness", major_line_thickness)
	_material.set_shader_parameter("minor_line_thickness", minor_line_thickness)
	_material.set_shader_parameter("minor_line_alpha", minor_line_alpha)
	_material.set_shader_parameter("fade_distance", fade_distance)
