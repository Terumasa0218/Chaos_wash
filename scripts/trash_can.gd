extends Area3D
## Trash sensor. Any dish body that enters gets processed as trashed.


func _ready() -> void:
	add_to_group(&"trash")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body is Dish:
		var d: Dish = body
		if d.state == d.State.HELD:
			return
		Scoring.award_trash(d)
		d.trash_drop()
