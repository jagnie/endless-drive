extends Node2D

var is_dragging := false
var drag_offset := Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if global_position.distance_to(get_global_mouse_position()) < 50.0:
				is_dragging = true
				drag_offset = global_position - get_global_mouse_position()
		else:
			is_dragging = false
	
	if is_dragging and event is InputEventMouseMotion:
		global_position = get_global_mouse_position() + drag_offset
