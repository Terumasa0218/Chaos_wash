extends Node
## Global game state singleton.
## Tracks score, combo, timer, phase, game-over flag, and run statistics.

signal score_changed(score: int)
signal combo_changed(combo: int, multiplier: float)
signal timer_changed(seconds_left: float)
signal phase_changed(phase: int, phase_name: String)
signal game_ended(reason: String)  # "time_up" / "lick" / "reset"
signal synergy_discovered(id: StringName, label: String)
signal flame_changed(value: float)

enum Phase { MENU, PEACEFUL, CHAOS, HELL, ENDED }

const SHIFT_SECONDS: float = 180.0
const COMBO_TIMEOUT: float = 3.0

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var dishes_washed: int = 0
var dishes_broken: int = 0
var dishes_trashed: int = 0
var npcs_hit: int = 0
var synergies_found: Array[StringName] = []

var seconds_left: float = SHIFT_SECONDS
var phase: Phase = Phase.MENU
var game_running: bool = false
var game_over_reason: String = ""
var flame_gauge: float = 0.0  # 0..1; maxed when YouTuber is active too long
var no_break_active: bool = false  # mother / inspector debuff
var break_speed_window: float = 0.0  # when > 0, spawn-rate scaled (boss)

var _combo_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS


func start_shift() -> void:
	score = 0
	combo = 0
	max_combo = 0
	dishes_washed = 0
	dishes_broken = 0
	dishes_trashed = 0
	npcs_hit = 0
	seconds_left = SHIFT_SECONDS
	flame_gauge = 0.0
	no_break_active = false
	break_speed_window = 0.0
	_combo_timer = 0.0
	game_over_reason = ""
	game_running = true
	_set_phase(Phase.PEACEFUL)
	score_changed.emit(score)
	combo_changed.emit(combo, combo_multiplier())
	timer_changed.emit(seconds_left)
	flame_changed.emit(flame_gauge)


func tick(delta: float) -> void:
	if not game_running:
		return
	seconds_left = maxf(0.0, seconds_left - delta)
	timer_changed.emit(seconds_left)

	# Phase transitions
	var elapsed := SHIFT_SECONDS - seconds_left
	if phase == Phase.PEACEFUL and elapsed >= 60.0:
		_set_phase(Phase.CHAOS)
	elif phase == Phase.CHAOS and elapsed >= 120.0:
		_set_phase(Phase.HELL)

	# Combo decay
	if combo > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo = 0
			combo_changed.emit(combo, combo_multiplier())

	# Flame gauge passive drain
	if flame_gauge > 0.0:
		flame_gauge = maxf(0.0, flame_gauge - delta * 0.02)
		flame_changed.emit(flame_gauge)

	# Boss speed-up window
	if break_speed_window > 0.0:
		break_speed_window = maxf(0.0, break_speed_window - delta)

	if seconds_left <= 0.0:
		end_game("time_up")


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func add_combo() -> void:
	combo += 1
	max_combo = maxi(max_combo, combo)
	_combo_timer = COMBO_TIMEOUT
	combo_changed.emit(combo, combo_multiplier())


func reset_combo() -> void:
	combo = 0
	_combo_timer = 0.0
	combo_changed.emit(combo, combo_multiplier())


func combo_multiplier() -> float:
	if combo >= 20: return 3.0
	if combo >= 10: return 2.0
	if combo >= 5:  return 1.5
	return 1.0


func add_flame(amount: float) -> void:
	flame_gauge = clampf(flame_gauge + amount, 0.0, 1.0)
	flame_changed.emit(flame_gauge)


func is_flaming_out() -> bool:
	return flame_gauge >= 1.0


func register_synergy(id: StringName, label: String, bonus: int = 200) -> void:
	if id in synergies_found:
		return
	synergies_found.append(id)
	add_score(bonus)
	synergy_discovered.emit(id, label)


func end_game(reason: String) -> void:
	if not game_running:
		return
	game_running = false
	game_over_reason = reason
	if reason == "lick":
		score = 0
		score_changed.emit(score)
	_set_phase(Phase.ENDED)
	game_ended.emit(reason)


func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p, phase_name())


func phase_name() -> String:
	match phase:
		Phase.MENU: return "MENU"
		Phase.PEACEFUL: return "序盤: 日常"
		Phase.CHAOS: return "中盤: カオス開始"
		Phase.HELL: return "終盤: 地獄"
		Phase.ENDED: return "勤務終了"
	return ""


func rank_title() -> String:
	if game_over_reason == "lick":
		return "バイトテロリスト"
	if dishes_broken > dishes_washed and dishes_broken >= 10:
		return "破壊王"
	if score >= 8000:
		return "皿洗いマスター"
	if score >= 3500:
		return "一人前"
	return "見習い"


func rng() -> RandomNumberGenerator:
	return _rng
