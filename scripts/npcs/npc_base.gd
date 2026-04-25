extends CharacterBody3D
class_name NpcBase
## Stylized capsule NPC. Appears at a rail point, shows a face/name billboard, performs behavior,
## then leaves. Hitting with a thrown dish triggers a reaction and reward.

@export var kind: StringName = &"npc"
@export var display_name: String = "NPC"
@export var body_color: Color = Color(0.8, 0.5, 0.5)
@export var duration: float = 8.0
@export var hp: int = 1

var _time: float = 0.0
var _defeated: bool = false
var _label: Label3D
var _body_mesh: MeshInstance3D
var _on_exit_cb: Callable


func _ready() -> void:
	add_to_group(&"npc")
	# Capsule body
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.4
	cs.height = 1.7
	col.shape = cs
	col.transform.origin = Vector3(0, 0.85, 0)
	add_child(col)

	_body_mesh = MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.7
	_body_mesh.mesh = cm
	_body_mesh.transform.origin = Vector3(0, 0.85, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_color
	_body_mesh.material_override = mat
	add_child(_body_mesh)

	# Head ball
	var head_mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.27
	sm.height = 0.55
	head_mesh.mesh = sm
	head_mesh.transform.origin = Vector3(0, 1.85, 0)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.85, 0.75)
	head_mesh.material_override = head_mat
	add_child(head_mesh)

	# Name / mood label
	_label = Label3D.new()
	_label.text = display_name
	_label.pixel_size = 0.004
	_label.no_depth_test = true
	_label.modulate = Color(1, 1, 1)
	_label.outline_modulate = Color(0, 0, 0)
	_label.outline_size = 8
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.transform.origin = Vector3(0, 2.4, 0)
	add_child(_label)
	collision_layer = 8
	collision_mask = 1
	set_label_text(display_name)


func set_on_exit_cb(cb: Callable) -> void:
	_on_exit_cb = cb


func set_label_text(t: String) -> void:
	if _label:
		_label.text = t


func _physics_process(delta: float) -> void:
	_time += delta
	_behavior(delta)
	if _time >= duration and not _defeated:
		exit_scene()


func _behavior(_delta: float) -> void:
	pass


func take_dish_hit(dish: Dish) -> void:
	if _defeated:
		return
	hp -= 1
	var body_mat := _body_mesh.material_override as StandardMaterial3D
	if body_mat:
		body_mat.emission_enabled = true
		body_mat.emission = Color(1.0, 0.2, 0.2)
		body_mat.emission_energy_multiplier = 2.0
	Scoring.award_npc_hit(dish, kind)
	if hp <= 0:
		_defeated = true
		exit_scene()


func exit_scene() -> void:
	EventBus.npc_removed.emit(self)
	if _on_exit_cb.is_valid():
		_on_exit_cb.call(self)
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 2.0, 0.6)
	tw.tween_callback(queue_free)
