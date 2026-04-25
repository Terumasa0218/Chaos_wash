extends CharacterBody3D
## A cat that walks across the counter and knocks off a dish.

var _path: Array[Vector3] = []
var _idx: int = 0
var _speed: float = 2.4
var _kicked: bool = false


func _init() -> void:
	add_to_group(&"npc")


func _ready() -> void:
	# Orange fluffy cat capsule
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.15
	cs.height = 0.4
	col.shape = cs
	col.transform.origin = Vector3(0, 0.15, 0)
	col.rotation = Vector3(PI/2, 0, 0)
	add_child(col)
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.12
	cm.height = 0.45
	body.mesh = cm
	body.transform.origin = Vector3(0, 0.18, 0)
	body.rotation = Vector3(PI/2, 0, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.55, 0.2)
	body.material_override = mat
	add_child(body)
	# Head
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.25
	head.mesh = sm
	head.transform.origin = Vector3(0, 0.25, 0.18)
	head.material_override = mat
	add_child(head)
	var label := Label3D.new()
	label.text = "🐈 ニャー"
	label.pixel_size = 0.003
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.transform.origin = Vector3(0, 0.6, 0)
	add_child(label)


func configure_path(path: Array[Vector3]) -> void:
	_path = path.duplicate()
	_idx = 0
	if _path.size() > 0:
		global_transform.origin = _path[0]


func _physics_process(delta: float) -> void:
	if _idx >= _path.size():
		queue_free()
		return
	var target: Vector3 = _path[_idx]
	var dir: Vector3 = target - global_transform.origin
	dir.y = 0.0
	if dir.length() < 0.1:
		_idx += 1
		if _idx == _path.size() / 2 and not _kicked:
			_knock_dish()
			_kicked = true
		return
	dir = dir.normalized()
	look_at(global_transform.origin + dir, Vector3.UP)
	velocity = dir * _speed
	move_and_slide()


func _knock_dish() -> void:
	for d in get_tree().get_nodes_in_group(&"dish"):
		if d is Dish and d.state == d.State.IDLE:
			var impulse := Vector3(randf_range(-3, 3), 4.0, randf_range(-3, 3))
			d.apply_central_impulse(impulse)
			AudioManager.play(AudioManager.Fx.BREAK, 0.5, -8.0)
			break
