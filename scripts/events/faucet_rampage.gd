extends Node
class_name FaucetRampageEvent

signal finished

@export var duration: float = 8.0
var _director: Node
var _time: float = 0.0
var _calm_attempt: bool = false


func setup(director: Node) -> void:
	_director = director


func start() -> void:
	EventBus.event_started.emit(&"faucet_rampage")
	EventBus.event_ended.connect(_on_event_ended)
	AudioManager.play(AudioManager.Fx.ALARM, 0.55)


func _on_event_ended(id: StringName) -> void:
	if id == &"faucet_calm_attempt":
		_calm_attempt = true


func tick(delta: float) -> bool:
	_time += delta
	# Push dishes toward spawner (sink drain direction).
	var drain: Vector3 = _director.spawner_position()
	for d in _director.get_tree().get_nodes_in_group(&"dish"):
		if d is RigidBody3D and (d as Dish).state != (d as Dish).State.HELD:
			var dir: Vector3 = drain - (d as Node3D).global_transform.origin
			dir.y = 0.0
			if dir.length() > 0.05:
				(d as RigidBody3D).apply_central_force(dir.normalized() * 1.5)
	if _calm_attempt or _time >= duration:
		if _calm_attempt:
			GameState.add_score(500)
		if EventBus.event_ended.is_connected(_on_event_ended):
			EventBus.event_ended.disconnect(_on_event_ended)
		EventBus.event_ended.emit(&"faucet_rampage")
		finished.emit()
		return true
	return false
