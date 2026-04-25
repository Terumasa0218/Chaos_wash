extends Node3D
class_name DishInteractor
## Player-controlled interactor. Lives under Head (child of Camera3D via Head node).
## Handles raycast detection, pickup/drop, washing, throwing, and trashing.

@export var interact_range: float = 2.8
@export var hold_distance: float = 0.9
@export var min_throw: float = 6.0
@export var max_throw: float = 18.0
@export var charge_time: float = 1.2
@export var trash_group: StringName = &"trash"
@export var faucet_group: StringName = &"faucet"
@export var tool_manager_path: NodePath
@export var hold_anchor_path: NodePath

var held: Dish = null
var _charge: float = 0.0
var _charging: bool = false
var _hover: Node = null
var _tool_manager: ToolManager = null
var _hold_anchor: Node3D = null
var _hud: Control = null
var _hint_cb: Callable


func _ready() -> void:
	if tool_manager_path != NodePath() and has_node(tool_manager_path):
		_tool_manager = get_node(tool_manager_path) as ToolManager
	if hold_anchor_path != NodePath() and has_node(hold_anchor_path):
		_hold_anchor = get_node(hold_anchor_path) as Node3D


func set_hud_hint_cb(cb: Callable) -> void:
	_hint_cb = cb


func _physics_process(delta: float) -> void:
	if not GameState.game_running:
		return
	_hover = _raycast_target()
	_update_hint()
	if _charging:
		_charge = minf(_charge + delta, charge_time)
	if Input.is_action_pressed(&"primary_action") and held:
		_wash_or_use(delta)
	elif Input.is_action_pressed(&"primary_action") and _hover is Dish:
		# allow washing dish without grabbing (LMB-on-target)
		_wash_target(_hover, delta)


func _input(event: InputEvent) -> void:
	if not GameState.game_running:
		return
	# 1..5 switch tool
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		var s := -1
		if key == KEY_1: s = 0
		elif key == KEY_2: s = 1
		elif key == KEY_3: s = 2
		elif key == KEY_4: s = 3
		elif key == KEY_5: s = 4
		if s >= 0 and _tool_manager:
			_tool_manager.select(s)
			return
		if key == KEY_E:
			_interact_pickup_or_drop()
			return
		if key == KEY_G or key == KEY_T:
			if held:
				_trash_held()
			return
		if key == KEY_L:
			EventBus.lick_triggered.emit()
			return
		if key == KEY_F:
			_maybe_toggle_faucet()
			return

	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_RIGHT:
			if m.pressed and held:
				_charging = true
				_charge = 0.0
			elif not m.pressed and held and _charging:
				_throw_held()
				_charging = false


func _raycast_target() -> Node:
	var space := get_world_3d().direct_space_state
	var origin := global_transform.origin
	var fwd := -global_transform.basis.z
	var params := PhysicsRayQueryParameters3D.new()
	params.from = origin
	params.to = origin + fwd * interact_range
	params.collide_with_bodies = true
	params.collide_with_areas = true
	if held:
		params.exclude = [held.get_rid()]
	var r := space.intersect_ray(params)
	if r.is_empty():
		return null
	return r.collider


func _interact_pickup_or_drop() -> void:
	if held:
		_drop_held()
		return
	if _hover is Dish:
		var d := _hover as Dish
		if d.state == d.State.BROKEN:
			return
		held = d
		d.set_held(_hold_anchor if _hold_anchor else self)
		AudioManager.play(AudioManager.Fx.PICKUP)


func _drop_held() -> void:
	if held == null:
		return
	var d := held
	held = null
	d.release_held()
	AudioManager.play(AudioManager.Fx.DROP)


func _throw_held() -> void:
	if held == null:
		return
	var d := held
	held = null
	var power := lerpf(min_throw, max_throw, clampf(_charge / charge_time, 0.0, 1.0))
	var dir: Vector3 = -global_transform.basis.z
	dir += global_transform.basis.y * 0.15
	d.throw_with(dir.normalized() * power)


func _trash_held() -> void:
	if held == null:
		return
	var d := held
	held = null
	d.release_held()
	Scoring.award_trash(d)
	d.trash_drop()
	AudioManager.play(AudioManager.Fx.TRASH)


func _wash_or_use(delta: float) -> void:
	if held == null or _tool_manager == null:
		return
	_tool_manager.handle_lmb_on_dish(held, delta)
	# Golden detection on wash complete handled by Scoring via signal.
	# Cool hot dishes if held near faucet stream (approximate: if under sink zone y)
	if held.is_hot and held.global_transform.origin.y < 1.1:
		held.cool_with_water(delta)


func _wash_target(target: Dish, delta: float) -> void:
	if _tool_manager == null:
		return
	_tool_manager.handle_lmb_on_dish(target, delta)


func _maybe_toggle_faucet() -> void:
	# Simple cooling: if an event has raised the faucet rampage, pressing F wins score.
	EventBus.event_ended.emit(&"faucet_calm_attempt")


func _update_hint() -> void:
	if not _hint_cb.is_valid():
		return
	if held:
		var tool_name := _tool_manager.active_name() if _tool_manager else ""
		_hint_cb.call("LMB: %s / RMB: 投げる / E: 離す / G: ゴミ箱" % tool_name)
		return
	if _hover is Dish:
		_hint_cb.call("E: 持つ / LMB: 洗う")
		return
	_hint_cb.call("")
