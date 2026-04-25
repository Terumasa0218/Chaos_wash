extends NpcBase

var _wobble: float = 0.0
var _stole_timer: float = 0.0


func _init() -> void:
	kind = &"drunk"
	display_name = "🍶 酔っ払い"
	body_color = Color(0.8, 0.4, 0.2)
	duration = 11.0


func _behavior(delta: float) -> void:
	_wobble += delta
	rotation.y = sin(_wobble * 4.0) * 0.4
	_stole_timer -= delta
	if _stole_timer <= 0.0:
		_stole_timer = 3.0
		_dirty_a_washed_dish()


func _dirty_a_washed_dish() -> void:
	var dishes := get_tree().get_nodes_in_group(&"dish")
	for d in dishes:
		if d is Dish and d.state == d.State.IDLE and d.get_dirt() < 0.2 and not d.is_cursed:
			d.dirt = 1.0
			d._push_dirt()
			AudioManager.play(AudioManager.Fx.ERROR, 0.8)
			break
