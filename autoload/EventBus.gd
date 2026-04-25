extends Node
## Global signal bus for cross-system events.

signal dish_spawned(dish)
signal dish_picked_up(dish)
signal dish_dropped(dish)
signal dish_washed(dish)          # fully cleaned
signal dish_broken(dish, by_player: bool)
signal dish_trashed(dish)
signal dish_dissolved(dish)
signal dish_thrown(dish, velocity: Vector3)
signal dish_awakened(dish)

signal npc_spawned(npc)
signal npc_removed(npc)
signal npc_hit_by_dish(npc, dish)

signal event_started(id: StringName)
signal event_ended(id: StringName)
signal power_outage_started
signal power_outage_ended
signal earthquake_started(duration: float)
signal cockroach_spawned(roach)

signal tool_changed(slot: int, tool_id: StringName)
signal tool_overdrive(tool_id: StringName)

signal lick_triggered
signal shift_started
signal shift_ended(reason: String)

signal synergy_check(id: StringName, label: String, bonus: int)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
