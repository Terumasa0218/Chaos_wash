extends NpcBase


func _init() -> void:
	kind = &"mother"
	display_name = "👩 母ちゃん『割ったらダメでしょ！』"
	body_color = Color(0.95, 0.6, 0.7)
	duration = 15.0


func _ready() -> void:
	super._ready()
	GameState.no_break_active = true


func exit_scene() -> void:
	GameState.no_break_active = false
	# Mother + clamer synergy check
	for n in get_tree().get_nodes_in_group(&"npc"):
		if n.has_method("get") and "kind" in n and n.kind == &"clamer":
			GameState.register_synergy(&"mother_vs_clamer", "母ちゃん×クレーマー共闘", 500)
			break
	super.exit_scene()
