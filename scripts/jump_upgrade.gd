extends Area2D

@export var jump_increase : float = 100

func _ready() -> void:
	var tween = create_tween().set_loops().set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position:y", 10.0, 1.0).as_relative()
	tween.tween_property(self, "position:y", -10.0, 1.0).as_relative()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("jump_upgrade"):
		body.jump_upgrade(jump_increase)
		queue_free()
