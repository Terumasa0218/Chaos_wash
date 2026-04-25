extends Node3D
class_name DishSpawner
## Spawns dishes onto the sink counter at a paced rate.

@export var spawn_interval_peaceful: float = 3.4
@export var spawn_interval_chaos: float = 2.4
@export var spawn_interval_hell: float = 1.7
@export var max_alive: int = 16
@export var spawn_point: NodePath  # optional marker

var _dish_scene: PackedScene
var _timer: float = 0.0
var _alive: int = 0


func _ready() -> void:
	_dish_scene = load("res://prefabs/Dish.tscn") as PackedScene
	EventBus.dish_broken.connect(func(_d, _b): _alive = maxi(0, _alive - 1))
	EventBus.dish_trashed.connect(func(_d): _alive = maxi(0, _alive - 1))
	EventBus.dish_dissolved.connect(func(_d): _alive = maxi(0, _alive - 1))


func _physics_process(delta: float) -> void:
	if not GameState.game_running:
		return
	_timer -= delta
	if _timer <= 0.0 and _alive < max_alive:
		_timer = _current_interval()
		var variant := _pick_variant()
		spawn(variant)


func _current_interval() -> float:
	var interval := spawn_interval_peaceful
	match GameState.phase:
		GameState.Phase.PEACEFUL: interval = spawn_interval_peaceful
		GameState.Phase.CHAOS:    interval = spawn_interval_chaos
		GameState.Phase.HELL:     interval = spawn_interval_hell
	if GameState.break_speed_window > 0.0:
		interval *= 0.45
	return interval


func _pick_variant() -> StringName:
	var phase_index := 1
	match GameState.phase:
		GameState.Phase.PEACEFUL: phase_index = 1
		GameState.Phase.CHAOS:    phase_index = 2
		GameState.Phase.HELL:     phase_index = 3
	return DishConfig.pick_variant_for_phase(phase_index, GameState.rng())


func spawn(variant: StringName) -> Dish:
	var origin := _spawn_origin()
	return spawn_at(origin, variant)


func spawn_at(pos: Vector3, variant: StringName) -> Dish:
	var dish := _build_dish(variant)
	get_tree().current_scene.add_child(dish)
	dish.global_transform.origin = pos + Vector3(randf_range(-0.05, 0.05), 0.1, randf_range(-0.05, 0.05))
	dish.linear_velocity = Vector3(randf_range(-0.8, -0.2), 0, randf_range(-0.2, 0.2))
	_alive += 1
	EventBus.dish_spawned.emit(dish)
	return dish


func _spawn_origin() -> Vector3:
	if spawn_point != NodePath() and has_node(spawn_point):
		return (get_node(spawn_point) as Node3D).global_transform.origin
	return global_transform.origin


func _build_dish(variant: StringName) -> Dish:
	var dish := _dish_scene.instantiate() as Dish
	dish.variant = variant
	# Swap in the variant-specific mesh under Visual.
	var visual := dish.get_node_or_null("Visual") as Node3D
	if visual:
		for c in visual.get_children():
			c.queue_free()
		var mesh_scene_path := DishConfig.mesh_path(variant)
		var ps: PackedScene = load(mesh_scene_path) as PackedScene
		if ps:
			var inst := ps.instantiate()
			visual.add_child(inst)
	return dish
