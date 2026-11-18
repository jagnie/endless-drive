extends Area2D

@export var fuel_amount := 25.0



func _on_body_entered(body: Node2D) -> void:
	if body.has_method("refuel"):
		body.refuel(fuel_amount)
		queue_free()
