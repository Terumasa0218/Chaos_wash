extends CharacterBody3D
class_name Cockroach
## Small skittering roach. Dies when hit by a thrown dish or stomped (LMB on it).

@export var speed: float = 1.6
var _dir: Vector3 = Vector3.FORWARD
var _turn_timer: float = 0.0
var _alive: bool = true


func _ready() -> void:
	add_to_group(&"roach")
	collision_layer = 16
	collision_mask = 1
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.08, 0.05, 0.14)
	col.shape = bs
	col.transform.origin = Vector3(0, 0.03, 0)
	add_child(col)
	var ps: PackedScene = load("res://assets/meshes/cockroach.glb") as PackedScene
	if ps:
		var inst := ps.instantiate()
		add_child(inst)
		inst.scale = Vector3(0.6, 0.6, 0.6)
	else:
		var mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.03, 0.14)
		mesh.mesh = bm
		add_child(mesh)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_turn_timer -= delta
	if _turn_timer <= 0.0:
		_turn_timer = randf_range(0.5, 1.4)
		_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	velocity = _dir * speed
	move_and_slide()


func kill_with(dish: Dish = null) -> void:
	if not _alive:
		return
	_alive = false
	if dish and dish.is_knife:
		GameState.register_synergy(&"knife_vs_roach", "ナイフ皿×ゴキブリ討伐", 300)
	Scoring.award_roach_kill()
	AudioManager.play(AudioManager.Fx.SPARK)
	queue_free()
