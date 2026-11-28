extends Area2D

@export var fuel_amount := 25.0


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("refuel"):
		body.refuel(fuel_amount)
		queue_free()

func _ready() -> void:
	var tween = create_tween().set_loops().set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position:y", 10.0, 1.0).as_relative()
	tween.tween_property(self, "position:y", -10.0, 1.0).as_relative()
