class_name FootPositioner extends Node2D

#those are public
@export var character_object: Node2D
@export var ik_target: Node2D #current foot
@export var other_foot: FootPositioner #other foot
@export var is_balanced: bool

@export var lerp: float
@export var start_pos: Vector2
@export var end_pos: Vector2
@export var overshoot_factor := 0.8
@export var step_speed := 3.0
@export var foot_displacement_x := 30.0
@export var step_height := 20.0

var ground_raycast: RayCast2D


func _ready() -> void:
	if ik_target:
		start_pos = ik_target.global_position
		end_pos = ik_target.global_position
	ground_raycast = RayCast2D.new()
	ground_raycast.target_position = Vector2(0, 100)
	ground_raycast.enabled = true
	add_child(ground_raycast)


func _process(delta: float) -> void:
	update_balance();
	
	if lerp < 1.0:
		lerp += delta * step_speed
		lerp = min(lerp, 1.0)
		
		var current_pos = start_pos.lerp(end_pos, lerp)
		
		current_pos.y -= sin(lerp*PI)*step_height
		if ik_target:
			ik_target.global_position = current_pos
	if not is_balanced and lerp >= 1.0 and (other_foot == null or other_foot.lerp >= 1.0):
		calculate_new_step()


func update_balance() -> void:
	var center_of_mass: float = character_object.global_position.x
	is_balanced = is_in_range(center_of_mass, ik_target.global_position.x, other_foot.ik_target.global_position.x)


func is_in_range(value: float, bound1: float, bound2: float) -> bool:
	var min_value: float = minf(bound1, bound2)
	var max_val: float = maxf(bound1, bound2)
	return value > min_value and value < max_val


func calculate_new_step() -> void:
	if not ik_target or not character_object:
		return
	start_pos = ik_target.global_position
	lerp = 0.0
	#getting movement direction based on where the character is vs the foot
	var move_dir = sign(character_object.global_position.x - ik_target.global_position.x)
	if move_dir == 0:
		move_dir = 1.0
	#predicting target position
	var target_x = character_object.global_position.x + foot_displacement_x * move_dir
	
	if ground_raycast:
		ground_raycast.global_position = Vector2(target_x, character_object.global_position.y - 50.0)
		ground_raycast.force_raycast_update()
		
		if ground_raycast.is_colliding():
			end_pos = ground_raycast.get_collision_point()
		else: 
			end_pos = Vector2(target_x, character_object.global_position.y + 50.0)
	else:
		end_pos = Vector2(target_x, character_object.global_position.y + 50.0)
