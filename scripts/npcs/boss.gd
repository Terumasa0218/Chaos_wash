extends NpcBase


func _init() -> void:
	kind = &"boss"
	display_name = "👨‍🍳 店長「サボるな！」"
	body_color = Color(0.85, 0.85, 0.85)
	duration = 10.0


func _ready() -> void:
	super._ready()
	GameState.break_speed_window = duration
	AudioManager.play(AudioManager.Fx.ALARM)


func exit_scene() -> void:
	GameState.break_speed_window = 0.0
	# Survival bonus
	GameState.add_score(400)
	GameState.register_synergy(&"boss_survived", "店長を生き延びた", 150)
	super.exit_scene()
