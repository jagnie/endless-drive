extends Area2D

@export var jump_increase : float = 100


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("jump_upgrade"):
		body.jump_upgrade(jump_increase)
		queue_free()
