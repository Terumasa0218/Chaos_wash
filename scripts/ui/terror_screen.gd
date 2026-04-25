extends CanvasLayer
class_name TerrorScreen

@onready var _bg: ColorRect = $Root/BG
@onready var _phone: Label = $Root/Phone
@onready var _news_bar: ColorRect = $Root/NewsBar
@onready var _news_label: Label = $Root/NewsBar/NewsLabel
@onready var _boss_face: Label = $Root/BossFace
@onready var _heiten: Label = $Root/Heiten

@export var results_layer_path: NodePath


func _ready() -> void:
	hide_all()


func hide_all() -> void:
	$Root.visible = false
	_phone.visible = false
	_news_bar.visible = false
	_boss_face.visible = false
	_heiten.visible = false


func play_sequence() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	$Root.visible = true
	_bg.color = Color(0, 0, 0, 0)
	_phone.visible = false
	_news_bar.visible = false
	_boss_face.visible = false
	_heiten.visible = false

	var tw := create_tween()
	tw.tween_property(_bg, "color:a", 1.0, 0.3)
	tw.tween_callback(func():
		AudioManager.play(AudioManager.Fx.PHONE_BUZZ, 1.0, 0.0)
		_phone.visible = true
	)
	tw.tween_interval(1.0)
	tw.tween_callback(func():
		_news_bar.visible = true
		_news_label.text = "【速報】バイト先での不適切動画が拡散されています"
		AudioManager.play(AudioManager.Fx.NEWS)
	)
	tw.tween_interval(1.2)
	tw.tween_callback(func():
		_boss_face.visible = true
		AudioManager.play(AudioManager.Fx.ALARM, 0.4)
	)
	tw.tween_interval(1.0)
	tw.tween_callback(func():
		_heiten.visible = true
		AudioManager.play(AudioManager.Fx.ALARM, 0.3, 0.0)
	)
	tw.tween_interval(2.0)
	tw.tween_callback(func():
		GameState.end_game("lick")
		_goto_results()
	)


func _goto_results() -> void:
	var r := get_node_or_null(results_layer_path)
	if r and r.has_method("show_results"):
		r.show_results()
	$Root.visible = false
