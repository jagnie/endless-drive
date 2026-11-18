extends Area2D

@export var fuel_amount := 15.0



func _on_body_entered(body: Node2D) -> void:
	if body.has_method("increase_fuel"):
		body.increase_fuel(fuel_amount)
		queue_free()
