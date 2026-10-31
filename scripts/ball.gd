extends RigidBody2D

var is_dragging := false
var drag_offset := Vector2.ZERO

func _input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			is_dragging = true
			gravity_scale = 0.0
			linear_velocity = Vector2.ZERO
			angular_velocity = 0.0
			drag_offset = global_position - get_global_mouse_position()
		else:
			release_body()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed and is_dragging:
			release_body()

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if is_dragging:
		var target_position = get_global_mouse_position() + drag_offset
		state.linear_velocity = (target_position - global_position) * 20.0
		state.angular_velocity = 0.0

func release_body() -> void:
	is_dragging = false
	gravity_scale = 1.0
