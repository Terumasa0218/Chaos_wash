extends Node
class_name Scoring
## Scoring singleton-like helper. Connected to EventBus signals by GameDirector.

const MULT_WASH := 1.5
const MULT_BREAK := 1.0
const MULT_TRASH := 0.3
const MULT_NPC_HIT := 3.0


static func award_wash(dish) -> int:
	var base: int = dish.base_score() if dish and dish.has_method("base_score") else 100
	# Perfect golden wash bonus.
	var mult: float = MULT_WASH
	if dish and dish.is_gold and dish.get_dirt() < 0.05:
		mult = 5.0
	return _finalize(base, mult, true)


static func award_break(dish, by_player: bool) -> int:
	var base: int = dish.base_score() if dish and dish.has_method("base_score") else 100
	var mult: float = MULT_BREAK
	if dish and dish.is_gold:
		mult = -3.0
	if not by_player:
		mult *= 0.5
	# No-break debuff (mother / inspector)
	if by_player and GameState.no_break_active:
		GameState.add_score(-200)
		AudioManager.play(AudioManager.Fx.ERROR)
	return _finalize(base, mult, mult > 0)


static func award_trash(dish) -> int:
	var base: int = dish.base_score() if dish and dish.has_method("base_score") else 100
	return _finalize(base, MULT_TRASH, false)


static func award_npc_hit(dish, npc_kind: StringName = &"clamer") -> int:
	var points: int = 300
	if dish and dish.has_method("base_score"):
		points = int(dish.base_score() * MULT_NPC_HIT)
	if npc_kind == &"clamer":
		points *= 2
	if dish and dish.is_knife:
		points *= 2
	GameState.add_combo()
	var final_points := int(points * GameState.combo_multiplier())
	GameState.add_score(final_points)
	AudioManager.play(AudioManager.Fx.SCORE_UP, 1.2)
	return final_points


static func award_dissolve(dish) -> int:
	var base: int = dish.base_score() if dish and dish.has_method("base_score") else 100
	return _finalize(base, 0.4, false)


static func award_roach_kill() -> int:
	var pts := int(80 * GameState.combo_multiplier())
	GameState.add_score(pts)
	GameState.add_combo()
	return pts


static func _finalize(base: int, mult: float, combo_tick: bool) -> int:
	if combo_tick:
		GameState.add_combo()
	var points := int(float(base) * mult * GameState.combo_multiplier())
	GameState.add_score(points)
	return points
