extends Node
class_name GameDirector
## Top-level orchestrator. Installed in main.tscn.

const CLAMER = preload("res://scripts/npcs/clamer.gd")
const BOSS = preload("res://scripts/npcs/boss.gd")
const DRUNK = preload("res://scripts/npcs/drunk.gd")
const YOUTUBER = preload("res://scripts/npcs/youtuber.gd")
const CAT = preload("res://scripts/npcs/cat.gd")
const MOTHER = preload("res://scripts/npcs/mother.gd")
const COCKROACH = preload("res://scripts/cockroach.gd")
const POWER_OUTAGE = preload("res://scripts/events/power_outage.gd")
const EARTHQUAKE = preload("res://scripts/events/earthquake.gd")
const ROACH_SWARM = preload("res://scripts/events/cockroach_swarm.gd")
const FAUCET_RAMPAGE = preload("res://scripts/events/faucet_rampage.gd")

@export var dish_spawner_path: NodePath
@export var kitchen_scene_path: NodePath
@export var player_path: NodePath
@export var head_path: NodePath
@export var hud_path: NodePath
@export var terror_layer_path: NodePath
@export var results_layer_path: NodePath
@export var start_layer_path: NodePath

var _spawner: DishSpawner
var _kitchen_root: Node3D
var _player: CharacterBody3D
var _head: Node3D
var _hud: HUD
var _terror: CanvasLayer
var _results: CanvasLayer
var _start_layer: CanvasLayer

var _event_cooldown: float = 18.0
var _npc_cooldown: float = 14.0
var _active_event: Node = null
var _spawn_points_shelf: Array[Vector3] = []
var _npc_positions: Array[Vector3] = []
var _spawner_origin: Vector3 = Vector3.ZERO
var _boss_spawned: bool = false

var _synergy_recent: Dictionary = {}


func _ready() -> void:
	_spawner = get_node_or_null(dish_spawner_path) as DishSpawner
	_kitchen_root = get_node_or_null(kitchen_scene_path) as Node3D
	_player = get_node_or_null(player_path) as CharacterBody3D
	_head = get_node_or_null(head_path) as Node3D
	_hud = get_node_or_null(hud_path) as HUD
	_terror = get_node_or_null(terror_layer_path) as CanvasLayer
	_results = get_node_or_null(results_layer_path) as CanvasLayer
	_start_layer = get_node_or_null(start_layer_path) as CanvasLayer

	if _hud and _player:
		var interactor := _player.find_child("DishInteractor", true, false)
		if interactor and interactor.has_method("set_hud_hint_cb"):
			interactor.set_hud_hint_cb(Callable(_hud, "set_crosshair_hint"))

	if _spawner:
		_spawner_origin = _spawner.global_transform.origin
	_build_spawn_points()

	EventBus.dish_washed.connect(_on_dish_washed)
	EventBus.dish_broken.connect(_on_dish_broken)
	EventBus.dish_thrown.connect(_on_dish_thrown)
	EventBus.lick_triggered.connect(_on_lick)
	EventBus.npc_hit_by_dish.connect(_on_npc_hit)
	GameState.game_ended.connect(_on_game_ended)

	# Start on start screen.
	_show_start_screen()


func _process(delta: float) -> void:
	GameState.tick(delta)
	if not GameState.game_running:
		return
	_event_cooldown -= delta
	_npc_cooldown -= delta
	if _active_event:
		if _active_event.tick(delta):
			_active_event.queue_free()
			_active_event = null
	else:
		if _event_cooldown <= 0.0 and GameState.phase != GameState.Phase.PEACEFUL:
			_start_random_event()
			_event_cooldown = randf_range(14.0, 22.0)
	if _npc_cooldown <= 0.0:
		_spawn_random_npc()
		_npc_cooldown = _next_npc_cooldown()

	# Passive YouTuber -> flame-out consequence.
	if GameState.is_flaming_out() and not _synergy_recent.get("flame", false):
		_synergy_recent["flame"] = true
		_hud.show_banner("炎上!", Color(1, 0.3, 0.1))


func _next_npc_cooldown() -> float:
	match GameState.phase:
		GameState.Phase.PEACEFUL: return randf_range(16.0, 24.0)
		GameState.Phase.CHAOS: return randf_range(10.0, 16.0)
		GameState.Phase.HELL: return randf_range(6.0, 11.0)
	return 20.0


func _build_spawn_points() -> void:
	# Default geometry around the sink/counter. The scene lives at world origin; player at +Z looking -Z toward sink.
	var base: Vector3 = _spawner_origin
	_spawn_points_shelf = [
		base + Vector3(-1.5, 1.3, -1.2),
		base + Vector3( 0.0, 1.3, -1.6),
		base + Vector3( 1.5, 1.3, -1.2),
		base + Vector3( 0.8, 1.3, -0.8),
	]
	_npc_positions = [
		base + Vector3(-2.4, 0.0, -2.8),
		base + Vector3( 0.0, 0.0, -3.2),
		base + Vector3( 2.4, 0.0, -2.8),
	]


func kitchen_scene() -> Node3D:
	return _kitchen_root if _kitchen_root else get_tree().current_scene


func dish_spawner() -> DishSpawner:
	return _spawner


func player_head() -> Node3D:
	return _head


func spawner_position() -> Vector3:
	return _spawner_origin


func random_shelf_spawn() -> Vector3:
	return _spawn_points_shelf.pick_random()


func spawn_cockroach() -> void:
	if _spawner == null:
		return
	var roach := COCKROACH.new()
	get_tree().current_scene.add_child(roach)
	var p := _spawner_origin + Vector3(randf_range(-1.5, 1.5), 0.98, randf_range(-0.6, 0.6))
	roach.global_transform.origin = p
	EventBus.cockroach_spawned.emit(roach)


func _spawn_random_npc() -> void:
	if GameState.phase == GameState.Phase.PEACEFUL:
		if randf() < 0.4:
			_spawn_cat()
		return
	var roll := randf()
	if GameState.phase == GameState.Phase.CHAOS:
		if roll < 0.35: _spawn_clamer()
		elif roll < 0.55: _spawn_cat()
		elif roll < 0.75: _spawn_drunk()
		elif roll < 0.9 and not _boss_spawned: _spawn_boss()
		else: _spawn_mother()
	else:
		if roll < 0.3: _spawn_clamer()
		elif roll < 0.5: _spawn_youtuber()
		elif roll < 0.65: _spawn_drunk()
		elif roll < 0.8: _spawn_cat()
		elif roll < 0.9 and not _boss_spawned: _spawn_boss()
		else: _spawn_mother()


func _spawn_cat() -> void:
	var cat := CAT.new()
	get_tree().current_scene.add_child(cat)
	var path: Array[Vector3] = [
		_spawner_origin + Vector3(-2.5, 0.98, 0.3),
		_spawner_origin + Vector3(0.0, 0.98, 0.3),
		_spawner_origin + Vector3(2.5, 0.98, 0.3),
	]
	cat.configure_path(path)
	EventBus.npc_spawned.emit(cat)


func _spawn_clamer() -> void:
	_spawn_basic_npc(CLAMER)


func _spawn_boss() -> void:
	_boss_spawned = true
	_spawn_basic_npc(BOSS)
	var t := get_tree().create_timer(14.0)
	t.timeout.connect(func(): _boss_spawned = false)


func _spawn_drunk() -> void:
	_spawn_basic_npc(DRUNK)


func _spawn_youtuber() -> void:
	_spawn_basic_npc(YOUTUBER)


func _spawn_mother() -> void:
	_spawn_basic_npc(MOTHER)


func _spawn_basic_npc(Script) -> void:
	var npc: NpcBase = Script.new()
	get_tree().current_scene.add_child(npc)
	npc.global_transform.origin = _npc_positions.pick_random()
	npc.look_at(_spawner_origin + Vector3(0, 1.0, 0), Vector3.UP)
	EventBus.npc_spawned.emit(npc)


func _start_random_event() -> void:
	var choices: Array[Callable] = []
	if GameState.phase == GameState.Phase.CHAOS:
		choices = [_start_earthquake, _start_cockroach_swarm]
	else:
		choices = [_start_earthquake, _start_cockroach_swarm, _start_power_outage, _start_faucet_rampage]
	choices.pick_random().call()


func _start_power_outage() -> void:
	var e := POWER_OUTAGE.new()
	add_child(e)
	e.setup(self)
	e.start()
	_active_event = e


func _start_earthquake() -> void:
	var e := EARTHQUAKE.new()
	add_child(e)
	e.setup(self)
	e.start()
	_active_event = e


func _start_cockroach_swarm() -> void:
	var e := ROACH_SWARM.new()
	add_child(e)
	e.setup(self)
	e.start()
	_active_event = e


func _start_faucet_rampage() -> void:
	var e := FAUCET_RAMPAGE.new()
	add_child(e)
	e.setup(self)
	e.start()
	_active_event = e


func _on_dish_washed(dish: Dish) -> void:
	GameState.dishes_washed += 1
	Scoring.award_wash(dish)
	if dish.is_gold and dish.get_dirt() < 0.05 and _hud:
		_hud.show_banner("黄金ボーナス!", Color(1.0, 0.9, 0.2))


func _on_dish_broken(dish: Dish, by_player: bool) -> void:
	GameState.dishes_broken += 1
	if by_player:
		Scoring.award_break(dish, true)


func _on_dish_thrown(dish: Dish, _v: Vector3) -> void:
	AudioManager.play(AudioManager.Fx.THROW)


func _on_npc_hit(npc, dish) -> void:
	if dish.is_knife:
		_hud.show_banner("ナイフ皿 クリーンヒット!", Color(0.6, 1.0, 1.0))


func _on_lick() -> void:
	if not GameState.game_running:
		return
	_terror_sequence()


func _terror_sequence() -> void:
	if _terror == null:
		GameState.end_game("lick")
		return
	if _terror.has_method("play_sequence"):
		_terror.play_sequence()


func _show_start_screen() -> void:
	if _start_layer and _start_layer.has_method("show_start"):
		_start_layer.show_start()


func start_shift() -> void:
	GameState.start_shift()
	_event_cooldown = 25.0
	_npc_cooldown = 12.0
	_active_event = null
	_boss_spawned = false
	_synergy_recent.clear()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_game_ended(reason: String) -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if reason == "lick":
		# terror already plays the scene; wait for it to show results
		return
	if _results and _results.has_method("show_results"):
		_results.show_results()
