extends CanvasLayer
class_name HUD
## All in-game UI (timer, score, combo, phase, tool bar, LICK button, crosshair hints, banners).

@onready var _timer_label: Label = $Root/TopLeft/TimerLabel
@onready var _phase_label: Label = $Root/TopLeft/PhaseLabel
@onready var _score_label: Label = $Root/TopRight/ScoreLabel
@onready var _combo_label: Label = $Root/TopRight/ComboLabel
@onready var _tool_box: HBoxContainer = $Root/ToolBar/ToolBox
@onready var _lick_button: Button = $Root/BottomRight/LickButton
@onready var _flame_bar: ProgressBar = $Root/BottomLeft/FlameBar
@onready var _banner_label: Label = $Root/Banner
@onready var _crosshair_label: Label = $Root/CrosshairHint
@onready var _synergy_toast: Label = $Root/SynergyToast

var _tool_labels: Array[Label] = []


func _ready() -> void:
	_timer_label.text = _format_time(GameState.SHIFT_SECONDS)
	_phase_label.text = ""
	_score_label.text = "スコア: 0"
	_combo_label.text = "コンボ: 0"
	_banner_label.visible = false
	_synergy_toast.visible = false
	_flame_bar.value = 0.0

	GameState.score_changed.connect(_on_score)
	GameState.combo_changed.connect(_on_combo)
	GameState.timer_changed.connect(_on_timer)
	GameState.phase_changed.connect(_on_phase)
	GameState.synergy_discovered.connect(_on_synergy)
	GameState.flame_changed.connect(_on_flame)
	EventBus.tool_changed.connect(_on_tool_changed)

	_build_tool_icons()
	_lick_button.pressed.connect(_on_lick_pressed)


func _build_tool_icons() -> void:
	for child in _tool_box.get_children():
		child.queue_free()
	_tool_labels.clear()
	for i in range(ToolManager.TOOLS.size()):
		var cfg: Dictionary = ToolManager.TOOLS[i]
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(110, 54)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.6)
		sb.border_width_left = 2
		sb.border_width_right = 2
		sb.border_width_top = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(1, 1, 1, 0.4)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		panel.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.text = "%d. %s" % [i + 1, String(cfg.name)]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(1, 1, 1))
		panel.add_child(lbl)
		_tool_box.add_child(panel)
		_tool_labels.append(lbl)
	_highlight_tool(0)


func set_crosshair_hint(t: String) -> void:
	_crosshair_label.text = t


func _on_score(s: int) -> void:
	_score_label.text = "スコア: %d" % s


func _on_combo(c: int, mult: float) -> void:
	if c <= 0:
		_combo_label.text = "コンボ: 0"
	else:
		_combo_label.text = "コンボ %d ×%.1f" % [c, mult]
	if c == 20:
		show_banner("🔥 FEVER!! 🔥", Color(1.0, 0.4, 0.1))
		AudioManager.play(AudioManager.Fx.FEVER)


func _on_timer(t: float) -> void:
	_timer_label.text = _format_time(t)
	if t <= 10.0:
		_timer_label.modulate = Color(1.0, 0.3, 0.3)
	else:
		_timer_label.modulate = Color(1, 1, 1)


func _on_phase(_p: int, name: String) -> void:
	_phase_label.text = name
	show_banner(name, Color(0.9, 0.9, 0.2))
	AudioManager.play(AudioManager.Fx.PHASE)


func _on_flame(v: float) -> void:
	_flame_bar.value = v * 100.0
	_flame_bar.visible = v > 0.01


func _on_synergy(_id: StringName, label: String) -> void:
	_synergy_toast.text = "✨ シナジー発見: %s" % label
	_synergy_toast.visible = true
	_synergy_toast.modulate = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(_synergy_toast, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func(): _synergy_toast.visible = false)


func _on_tool_changed(slot: int, _id: StringName) -> void:
	_highlight_tool(slot)


func _highlight_tool(slot: int) -> void:
	for i in range(_tool_labels.size()):
		var panel := _tool_labels[i].get_parent() as PanelContainer
		var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if i == slot:
			sb.bg_color = Color(1.0, 0.85, 0.2, 0.85)
			sb.border_color = Color(1, 1, 1, 1)
			_tool_labels[i].add_theme_color_override("font_color", Color(0.1, 0.05, 0.05))
		else:
			sb.bg_color = Color(0.0, 0.0, 0.0, 0.6)
			sb.border_color = Color(1, 1, 1, 0.4)
			_tool_labels[i].add_theme_color_override("font_color", Color(1, 1, 1))


func show_banner(text: String, color: Color = Color.WHITE) -> void:
	_banner_label.text = text
	_banner_label.modulate = color
	_banner_label.visible = true
	_banner_label.scale = Vector2(0.7, 0.7)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_banner_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner_label, "modulate:a", 1.0, 0.1)
	tw.chain().tween_interval(1.5)
	tw.chain().tween_property(_banner_label, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(func(): _banner_label.visible = false)


func _on_lick_pressed() -> void:
	EventBus.lick_triggered.emit()


func _format_time(seconds: float) -> String:
	var total := int(ceil(seconds))
	var m := total / 60
	var s := total % 60
	return "%02d:%02d" % [m, s]
