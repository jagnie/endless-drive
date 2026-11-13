extends Label

@export var sunlight_manager: Node

func _process(delta: float) -> void:
	text = sunlight_manager.get_time()
