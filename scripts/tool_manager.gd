extends Node3D
class_name ToolManager
## Lives under the first-person Head. Holds a pool of tool visuals and exposes active tool.

const TOOLS := [
	{"id": &"sponge",     "name": "スポンジ",    "mesh": "res://assets/meshes/tool_sponge.glb",    "wash_rate": 1.0, "color": Color(1, 1, 0.3), "bbox": Vector3(0.10, 0.04, 0.07)},
	{"id": &"steel",      "name": "スチールタワシ", "mesh": "res://assets/meshes/tool_steel_wool.glb", "wash_rate": 2.0, "color": Color(0.8, 0.8, 0.9), "bbox": Vector3(0.08, 0.06, 0.08)},
	{"id": &"detergent",  "name": "洗剤",       "mesh": "res://assets/meshes/tool_detergent.glb", "wash_rate": 3.0, "color": Color(0.3, 0.6, 1.0), "bbox": Vector3(0.07, 0.2, 0.07)},
	{"id": &"pressure",   "name": "高圧洗浄",    "mesh": "res://assets/meshes/tool_pressure.glb",  "wash_rate": 5.0, "color": Color(0.6, 0.6, 0.6), "bbox": Vector3(0.12, 0.22, 0.4)},
	{"id": &"acid",       "name": "硫酸",       "mesh": "res://assets/meshes/tool_acid.glb",      "wash_rate": 0.0, "color": Color(0.3, 1.0, 0.3), "bbox": Vector3(0.12, 0.2, 0.12)},
]

var current_slot: int = 0
var _visuals: Array[Node3D] = []
var _overdrive_counter: Dictionary = {}
var _last_dish_id: int = 0
var _last_wash_time: float = 0.0


func _ready() -> void:
	for t in TOOLS:
		var holder := Node3D.new()
		holder.name = String(t.id)
		add_child(holder)
		var ps: PackedScene = load(t.mesh) as PackedScene
		if ps:
			var inst := ps.instantiate()
			holder.add_child(inst)
			inst.rotation = Vector3(0, PI, 0)
			inst.scale = Vector3.ONE
		holder.visible = false
		_visuals.append(holder)
	select(0)


func select(slot: int) -> void:
	slot = clampi(slot, 0, TOOLS.size() - 1)
	current_slot = slot
	for i in range(_visuals.size()):
		_visuals[i].visible = (i == slot)
	EventBus.tool_changed.emit(slot, active_id())


func active_id() -> StringName:
	return TOOLS[current_slot].id


func active_name() -> String:
	return String(TOOLS[current_slot].name)


func wash_rate() -> float:
	return float(TOOLS[current_slot].wash_rate)


func wash_tool() -> bool:
	return active_id() != &"acid"


func handle_lmb_on_dish(dish: Dish, delta: float) -> void:
	if dish == null:
		return
	var id := active_id()
	if id == &"acid":
		dish.dissolve()
		return
	if id == &"pressure":
		# Pressure washer knocks the dish away.
		dish.apply_central_impulse(-global_transform.basis.z * 3.0)
	var rate := wash_rate()
	# Overdrive tracking for steel & detergent.
	var key := String(id) + ":" + str(dish.get_instance_id())
	_overdrive_counter[key] = float(_overdrive_counter.get(key, 0.0)) + delta
	var od := float(_overdrive_counter[key])
	if id == &"steel" and od > 2.0 and not dish.is_knife:
		dish.turn_into_knife()
		EventBus.tool_overdrive.emit(&"steel")
		AudioManager.play(AudioManager.Fx.SPARK)
	elif id == &"sponge" and od > 5.0:
		# Sponge goes rogue, smears dirt back
		dish.dirt = clampf(dish.dirt + delta * 0.8, 0.0, 1.0)
		EventBus.tool_overdrive.emit(&"sponge")
		return
	# Re-washing awakens after sustained sponge/steel on same dish.
	if dish.get_instance_id() == _last_dish_id:
		_last_wash_time += delta
		if _last_wash_time > 6.0 and dish.state != dish.State.AWAKENED:
			dish.awaken()
			_last_wash_time = 0.0
	else:
		_last_dish_id = dish.get_instance_id()
		_last_wash_time = 0.0
	dish.wash_tick(rate * delta, id)


func notify_idle_dish(_dish: Dish) -> void:
	_overdrive_counter.clear()
