extends ColorRect

@export var sunlight_manager: Node

func _ready() -> void:
	if sunlight_manager:
		sunlight_manager.time_changed.connect(update_sky)
		
		update_sky(sunlight_manager.get_time_of_day())


func update_sky(time: float) -> void:
	var shader_material := material as ShaderMaterial
	if shader_material:
		shader_material.set_shader_parameter("time_of_day", time)
