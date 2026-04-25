extends Node
class_name CockroachSwarmEvent

signal finished

@export var duration: float = 6.0
@export var amount: int = 7
var _director: Node
var _time: float = 0.0


func setup(director: Node) -> void:
	_director = director


func start() -> void:
	EventBus.event_started.emit(&"cockroach_swarm")
	AudioManager.play(AudioManager.Fx.CHIRP, 0.6)
	for i in range(amount):
		_director.spawn_cockroach()


func tick(delta: float) -> bool:
	_time += delta
	if _time >= duration:
		EventBus.event_ended.emit(&"cockroach_swarm")
		finished.emit()
		return true
	return false
