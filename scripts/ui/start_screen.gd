extends CanvasLayer
class_name StartScreen

@onready var _panel: PanelContainer = $Root/Panel
@onready var _start_btn: Button = $Root/Panel/Margin/VBox/StartButton
@onready var _hi_label: Label = $Root/Panel/Margin/VBox/HiScoreLabel

@export var director_path: NodePath
var _director: Node


func _ready() -> void:
	_director = get_node_or_null(director_path)
	_start_btn.pressed.connect(_on_start)
	_hi_label.text = "ハイスコア: %d" % _load_hi_score()
	hide_start()


func show_start() -> void:
	$Root.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func hide_start() -> void:
	$Root.visible = false


func _on_start() -> void:
	hide_start()
	if _director and _director.has_method("start_shift"):
		_director.start_shift()


func _load_hi_score() -> int:
	var path := "user://hi_score.json"
	if not FileAccess.file_exists(path):
		return 0
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return 0
	var txt := f.get_as_text()
	var data: Variant = JSON.parse_string(txt)
	if typeof(data) == TYPE_DICTIONARY:
		return int(data.get("score", 0))
	return 0
