extends NpcBase

var _t: float = 0.0


func _init() -> void:
	kind = &"youtuber"
	display_name = "📹 RTA配信中！"
	body_color = Color(0.2, 0.7, 0.9)
	duration = 12.0


func _behavior(delta: float) -> void:
	_t += delta
	GameState.add_flame(delta * 0.06)
	if _t > 1.2:
		_t = 0.0
		var msgs := ["炎上させるぞwww", "皿洗いRTAスタート！", "視聴者待たせんな！"]
		set_label_text(msgs[randi() % msgs.size()])


func exit_scene() -> void:
	if not GameState.is_flaming_out():
		GameState.add_score(250)
	super.exit_scene()
