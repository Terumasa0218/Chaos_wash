extends Node
class_name PowerOutageEvent

signal finished

@export var duration: float = 8.0
var _director: Node
var _prev_energy: float = 0.7
var _light: DirectionalLight3D
var _world_env: WorldEnvironment
var _prev_ambient: float = 0.3
var _time: float = 0.0


func setup(director: Node) -> void:
	_director = director


func start() -> void:
	_light = _director.kitchen_scene().find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	_world_env = _director.kitchen_scene().find_child("WorldEnvironment", true, false) as WorldEnvironment
	if _light:
		_prev_energy = _light.light_energy
		_light.light_energy = 0.05
	if _world_env and _world_env.environment:
		_prev_ambient = _world_env.environment.ambient_light_energy
		_world_env.environment.ambient_light_energy = 0.08
	AudioManager.play(AudioManager.Fx.ALARM, 0.6)
	EventBus.event_started.emit(&"power_outage")
	EventBus.power_outage_started.emit()
	# Hook steel-wool spark synergy
	EventBus.tool_overdrive.connect(_on_tool_overdrive)
	# Spawn cockroaches as bonus
	for i in range(4):
		_director.spawn_cockroach()


func _on_tool_overdrive(id: StringName) -> void:
	if id == &"steel" and _light:
		var tw := _light.create_tween()
		tw.tween_property(_light, "light_energy", 0.9, 0.1)
		tw.tween_property(_light, "light_energy", 0.05, 0.25)
		GameState.register_synergy(&"steel_in_outage", "停電×スチールタワシ火花", 350)


func tick(delta: float) -> bool:
	_time += delta
	if _time >= duration:
		_end()
		return true
	return false


func _end() -> void:
	if _light:
		_light.light_energy = _prev_energy
	if _world_env and _world_env.environment:
		_world_env.environment.ambient_light_energy = _prev_ambient
	if EventBus.tool_overdrive.is_connected(_on_tool_overdrive):
		EventBus.tool_overdrive.disconnect(_on_tool_overdrive)
	EventBus.event_ended.emit(&"power_outage")
	EventBus.power_outage_ended.emit()
	finished.emit()
