extends NpcBase

var _shout_timer: float = 0.0


func _init() -> void:
	kind = &"clamer"
	display_name = "😡 クレーマー"
	body_color = Color(0.3, 0.35, 0.6)
	duration = 14.0


func _behavior(delta: float) -> void:
	_shout_timer -= delta
	if _shout_timer <= 0.0:
		_shout_timer = 1.3
		var msgs := ["おい！この皿汚いぞ！", "店長呼べ！", "これ、洗ってないだろ！？", "詫びろ！"]
		set_label_text(msgs[randi() % msgs.size()])
		AudioManager.play(AudioManager.Fx.ALARM, 0.85)


func exit_scene() -> void:
	if not _defeated and _time >= duration:
		GameState.add_score(-300)
		GameState.reset_combo()
	super.exit_scene()
