@tool
extends Control
class_name Crosshair

## Simple dot crosshair drawn at screen center.

@export var crosshair_color: Color = Color.WHITE:
	set(value):
		crosshair_color = value
		queue_redraw()

@export var crosshair_radius: float = 2.0:
	set(value):
		crosshair_radius = value
		queue_redraw()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, crosshair_radius, crosshair_color)
