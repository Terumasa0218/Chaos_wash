extends CanvasLayer
class_name ResultsScreen

@onready var _title_label: Label = $Root/Panel/Margin/VBox/TitleLabel
@onready var _reason_label: Label = $Root/Panel/Margin/VBox/ReasonLabel
@onready var _stats_label: Label = $Root/Panel/Margin/VBox/StatsLabel
@onready var _synergy_label: Label = $Root/Panel/Margin/VBox/SynergyLabel
@onready var _retry_button: Button = $Root/Panel/Margin/VBox/RetryButton

@export var director_path: NodePath


func _ready() -> void:
	$Root.visible = false
	_retry_button.pressed.connect(_on_retry)


func show_results() -> void:
	$Root.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_title_label.text = "称号: %s" % GameState.rank_title()
	match GameState.game_over_reason:
		"lick":
			_reason_label.text = "💀 バイトテロで閉店 💀"
			_reason_label.modulate = Color(1, 0.3, 0.3)
		"time_up":
			_reason_label.text = "🕒 3分シフト終了！"
			_reason_label.modulate = Color(0.8, 1.0, 0.8)
		_:
			_reason_label.text = "シフト結果"
			_reason_label.modulate = Color.WHITE
	_stats_label.text = "総得点: %d
洗った皿: %d枚   壊した皿: %d枚   ゴミ箱: %d枚
NPC撃退: %d人   最大コンボ: %d" % [
		GameState.score,
		GameState.dishes_washed,
		GameState.dishes_broken,
		GameState.dishes_trashed,
		GameState.npcs_hit,
		GameState.max_combo,
	]
	if GameState.synergies_found.is_empty():
		_synergy_label.text = "シナジー: 未発見"
	else:
		_synergy_label.text = "発見シナジー: %d 個
- %s" % [GameState.synergies_found.size(), String("\n- ").join(_synergy_names())]
	_save_hi_score()


func _synergy_names() -> Array:
	var names := []
	for id in GameState.synergies_found:
		names.append(String(id))
	return names


func _save_hi_score() -> void:
	var path := "user://hi_score.json"
	var hi := 0
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var txt := f.get_as_text()
			var v: Variant = JSON.parse_string(txt)
			if typeof(v) == TYPE_DICTIONARY:
				hi = int(v.get("score", 0))
	if GameState.score > hi:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"score": GameState.score}))


func _on_retry() -> void:
	$Root.visible = false
	get_tree().reload_current_scene()
