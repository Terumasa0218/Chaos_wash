extends Node
class_name EarthquakeEvent

signal finished

@export var duration: float = 4.0
var _director: Node
var _time: float = 0.0
var _head: Node3D


func setup(director: Node) -> void:
	_director = director


func start() -> void:
	EventBus.event_started.emit(&"earthquake")
	EventBus.earthquake_started.emit(duration)
	_head = _director.player_head()
	AudioManager.play(AudioManager.Fx.ALARM, 0.4)
	for i in range(6):
		var pos: Vector3 = _director.random_shelf_spawn()
		_director.dish_spawner().spawn_at(pos, DishConfig.pick_variant_for_phase(3, GameState.rng()))


func tick(delta: float) -> bool:
	_time += delta
	if _head:
		var offset := Vector3(randf_range(-0.04, 0.04), randf_range(-0.02, 0.02), 0)
		_head.position += offset * 0.1
		_head.position = _head.position.lerp(Vector3(0, 1.8, 0), 0.4)
	if _time >= duration:
		if _head:
			_head.position = Vector3(0, 1.8, 0)
		EventBus.event_ended.emit(&"earthquake")
		finished.emit()
		return true
	return false
