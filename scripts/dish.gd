extends RigidBody3D
class_name Dish
## A single dish instance. Handles state, dirt/wash, breaking, throwing, dissolving, awakening.

enum State { IDLE, HELD, THROWN, BROKEN, DISSOLVING, AWAKENED }

const GRAV_SCALE_HELD := 0.0
const GRAV_SCALE_DEFAULT := 1.0

@export var variant: StringName = &"plate"

var state: State = State.IDLE
var dirt: float = 1.0
var temperature: float = 0.0  # 0 cold, 1 hot
var glued_to: Dish = null
var scored_for_hit: bool = false

var _base_score: int = 100
var _mat: ShaderMaterial
var _mesh_node: Node3D
var _awake_timer: float = 0.0
var _wash_repeat_timer: float = 0.0
var _hot_cool_timer: float = 0.0
var _living_dir: Vector3 = Vector3.ZERO
var _living_think: float = 0.0
var _hold_anchor: Node3D = null
var _hold_strength: float = 18.0
var _hold_rot: Vector3 = Vector3.ZERO
var _sticky_tries: int = 0

var is_natto: bool = false
var is_hot: bool = false
var is_matryoshka: bool = false
var is_gold: bool = false
var is_cursed: bool = false
var is_living: bool = false
var is_knife: bool = false

const SHARD_SCENE_SIZE := 12


func _ready() -> void:
	add_to_group(&"dish")
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	var cfg := DishConfig.config_for(variant)
	_base_score = int(cfg.get("base_score", 100))
	mass = float(cfg.get("mass", 0.5))
	is_natto = bool(cfg.get("sticky", false))
	is_hot = bool(cfg.get("hot", false))
	is_matryoshka = bool(cfg.get("matryoshka", false))
	is_gold = bool(cfg.get("golden", false))
	is_cursed = bool(cfg.get("cursed", false))
	is_living = bool(cfg.get("living", false))
	_apply_mesh_and_material()
	if is_hot:
		temperature = 1.0
	if is_living:
		_living_think = 0.8


func _apply_mesh_and_material() -> void:
	_mesh_node = find_child("Visual", true, false)
	if _mesh_node == null:
		return
	var tint := DishConfig.tint(variant)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/dirt/dirt_overlay.gdshader")
	_mat.set_shader_parameter("base_color", tint)
	_mat.set_shader_parameter("dirt_color", Color(0.3, 0.18, 0.08, 1.0))
	_mat.set_shader_parameter("dirt", dirt)
	_mat.set_shader_parameter("metallic", 0.9 if is_gold else 0.05)
	_mat.set_shader_parameter("emission_strength", 0.0)
	if is_gold:
		_mat.set_shader_parameter("emission_color", Color(1.0, 0.8, 0.1))
		_mat.set_shader_parameter("emission_strength", 1.5)
	if is_cursed:
		_mat.set_shader_parameter("emission_color", Color(0.8, 0.2, 1.0))
		_mat.set_shader_parameter("emission_strength", 2.4)
	if is_hot:
		_mat.set_shader_parameter("emission_color", Color(1.2, 0.4, 0.1))
		_mat.set_shader_parameter("emission_strength", 2.0)
	if is_living:
		_mat.set_shader_parameter("emission_color", Color(0.3, 1.0, 0.4))
		_mat.set_shader_parameter("emission_strength", 0.8)
	_apply_material_recursive(_mesh_node)


func _apply_material_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var surf := mi.mesh.get_surface_count() if mi.mesh else 0
		for i in range(surf):
			mi.set_surface_override_material(i, _mat)
	for c in node.get_children():
		_apply_material_recursive(c)


func _physics_process(delta: float) -> void:
	# Held: chase the anchor.
	if state == State.HELD and _hold_anchor and is_instance_valid(_hold_anchor):
		var target: Vector3 = _hold_anchor.global_transform.origin
		var delta_pos: Vector3 = target - global_transform.origin
		linear_velocity = delta_pos * _hold_strength
		# Spin lightly based on the anchor basis
		angular_velocity = angular_velocity.lerp(Vector3.ZERO, clamp(delta * 8.0, 0.0, 1.0))
		var basis := _hold_anchor.global_transform.basis
		global_transform.basis = global_transform.basis.slerp(basis, clamp(delta * 10.0, 0.0, 1.0))

	# Cursed regenerates dirt.
	if is_cursed and state != State.BROKEN and state != State.DISSOLVING:
		dirt = clampf(dirt + delta * 0.15, 0.0, 1.0)
		_push_dirt()

	# Hot cools under water (handled externally) — we just expose temperature.
	_hot_cool_timer = maxf(0.0, _hot_cool_timer - delta)

	# Living dish wanders when idle.
	if is_living and state == State.IDLE and not sleeping:
		_living_think -= delta
		if _living_think <= 0.0:
			_living_think = randf_range(0.6, 1.2)
			_living_dir = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
		apply_central_force(_living_dir * 2.5)

	# Awakened flight.
	if state == State.AWAKENED:
		_awake_timer -= delta
		if _awake_timer <= 0.0:
			state = State.IDLE


func _on_body_entered(body: Node) -> void:
	if state != State.THROWN:
		return
	if body is Dish:
		return
	var impact := linear_velocity.length()
	if impact < 4.0:
		return
	if body.is_in_group(&"npc"):
		if body.has_method("take_dish_hit"):
			body.take_dish_hit(self)
		EventBus.npc_hit_by_dish.emit(body, self)
		return
	if body.is_in_group(&"wall") or body is StaticBody3D or body is RigidBody3D:
		break_shatter(true)


func set_held(anchor: Node3D) -> void:
	_hold_anchor = anchor
	state = State.HELD
	gravity_scale = GRAV_SCALE_HELD
	sleeping = false
	freeze = false
	EventBus.dish_picked_up.emit(self)


func release_held() -> void:
	_hold_anchor = null
	gravity_scale = GRAV_SCALE_DEFAULT
	if state == State.HELD:
		state = State.IDLE
		EventBus.dish_dropped.emit(self)


func throw_with(velocity: Vector3) -> void:
	release_held()
	state = State.THROWN
	gravity_scale = GRAV_SCALE_DEFAULT
	linear_velocity = velocity
	angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	scored_for_hit = false
	EventBus.dish_thrown.emit(self, velocity)
	AudioManager.play(AudioManager.Fx.THROW, 1.0 + randf_range(-0.1, 0.1))


func wash_tick(amount: float, tool_id: StringName) -> void:
	if state == State.BROKEN or state == State.DISSOLVING:
		return
	# Hot dishes need cooling first
	if is_hot and temperature > 0.5 and tool_id != &"pressure":
		return
	# Some tools have side effects
	_wash_repeat_timer += amount
	dirt = clampf(dirt - amount, 0.0, 1.0)
	_push_dirt()
	AudioManager.play(AudioManager.Fx.WASH_TICK, randf_range(0.9, 1.1), -12.0)
	if dirt <= 0.001:
		_on_washed()


func cool_with_water(delta: float) -> void:
	if temperature > 0.0:
		temperature = maxf(0.0, temperature - delta * 0.7)
		if temperature < 0.2 and is_hot:
			_mat.set_shader_parameter("emission_strength", 0.2)


func turn_into_knife() -> void:
	if is_knife:
		return
	is_knife = true
	_mat.set_shader_parameter("emission_color", Color(0.8, 0.9, 1.0))
	_mat.set_shader_parameter("emission_strength", 1.2)


func awaken() -> void:
	if state == State.AWAKENED or state == State.BROKEN:
		return
	state = State.AWAKENED
	_awake_timer = 6.0
	apply_central_impulse(Vector3.UP * 4.0)
	AudioManager.play(AudioManager.Fx.COMBO, 0.7)
	EventBus.dish_awakened.emit(self)


func dissolve() -> void:
	if state == State.DISSOLVING or state == State.BROKEN:
		return
	state = State.DISSOLVING
	freeze = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 1.4)
	tw.tween_callback(func():
		EventBus.dish_dissolved.emit(self)
		queue_free()
	)


func break_shatter(by_player: bool) -> void:
	if state == State.BROKEN:
		return
	state = State.BROKEN
	_spawn_shards()
	AudioManager.play(AudioManager.Fx.BREAK, randf_range(0.8, 1.3))
	EventBus.dish_broken.emit(self, by_player)
	# Hide and delay queue_free to give fragments time.
	if _mesh_node:
		_mesh_node.visible = false
	var t := get_tree().create_timer(4.0)
	t.timeout.connect(queue_free)


func trash_drop() -> void:
	EventBus.dish_trashed.emit(self)
	queue_free()


func _on_washed() -> void:
	EventBus.dish_washed.emit(self)
	AudioManager.play(AudioManager.Fx.WASH_DONE, 1.0 + randf_range(-0.1, 0.1))
	# Matryoshka spawns 3 child dishes on completion.
	if is_matryoshka:
		_spawn_matryoshka_children()
	# Golden perfect-wash handled by scoring.gd by inspecting dirt at wash signal.


func base_score() -> int:
	return _base_score


func get_dirt() -> float:
	return dirt


func _push_dirt() -> void:
	if _mat:
		_mat.set_shader_parameter("dirt", dirt)


func _spawn_shards() -> void:
	for i in range(SHARD_SCENE_SIZE):
		var shard := RigidBody3D.new()
		shard.mass = 0.08
		shard.gravity_scale = 1.5
		shard.collision_layer = collision_layer
		shard.collision_mask = collision_mask
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.05, 0.015, 0.05)
		col.shape = bs
		shard.add_child(col)
		var mesh := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.05, 0.015, 0.05)
		mesh.mesh = m
		var shard_mat := StandardMaterial3D.new()
		shard_mat.albedo_color = DishConfig.tint(variant)
		shard_mat.metallic = 0.3 if is_gold else 0.0
		shard_mat.emission_enabled = is_gold or is_cursed
		shard_mat.emission = DishConfig.tint(variant)
		shard_mat.emission_energy_multiplier = 0.8
		mesh.material_override = shard_mat
		shard.add_child(mesh)
		get_parent().add_child(shard)
		shard.global_transform.origin = global_transform.origin + Vector3(randf_range(-0.05, 0.05), randf_range(0, 0.1), randf_range(-0.05, 0.05))
		var imp := Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 3.5), randf_range(-1.5, 1.5))
		shard.linear_velocity = imp * 2.5
		shard.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		var t := get_tree().create_timer(3.0)
		t.timeout.connect(func():
			if is_instance_valid(shard):
				shard.queue_free()
		)


func _spawn_matryoshka_children() -> void:
	var spawner := get_tree().current_scene.find_child("DishSpawner", true, false)
	if spawner and spawner.has_method("spawn_at"):
		for i in range(3):
			var pos := global_transform.origin + Vector3(randf_range(-0.2, 0.2), 0.25, randf_range(-0.2, 0.2))
			spawner.spawn_at(pos, &"plate")
