extends CharacterBody2D

#get the sensors
@onready var high_mid_check := $HighMidCheck
@onready var low_mid_check := $LowMidCheck
#where the legs want to go
@onready var front_rays : Array[Node] = $FrontRays.get_children()
@onready var back_rays : Array[Node] = $BackRays.get_children()

#get the legs
@onready var front_legs : Array[Node] = $FrontLegs.get_children()
@onready var back_legs : Array[Node] = $BackLegs.get_children()

@export_group("movement")
@export var x_speed := 150.0
@export var y_speed := 100.0
@export var y_acceleration := 100.0
@export var y_drag := 60.0
@export var step_rate := 0.6
@export var height_offset := 110.0
@export var height_tracking_speed := 3.0

@export_group("player controls")
@export var acceleration := 100.0
@export var deceleration := 150.0

var horizontal_velocity := 0.0
var vertical_velocity := 0.0


var time_since_last_step := 0.0
#current front leg id:
var cur_f_leg : int = 0
#current back leg id:
var cur_b_leg : int = 0
#whether to use back or front:
var use_front := false


func _ready() -> void:
	for ray in front_rays:
		if ray is RayCast2D: ray.force_raycast_update()
	for ray in back_rays:
		if ray is RayCast2D: ray.force_raycast_update()
	
	for i in range(front_legs.size() + back_legs.size()):
		stepping()


func _physics_process(delta: float) -> void:
	#character movement
	var input_x := Input.get_axis("left", "right")
	var target_x_speed := input_x * x_speed
	
	var rate := acceleration if input_x != 0.0 else deceleration
	
	horizontal_velocity = move_toward(horizontal_velocity, target_x_speed, rate * delta)
	
	#up/down based on foot position
	var legs : Array[Node] = front_legs + back_legs
	if not legs.is_empty():
		var total_foot_y := 0.0
		for leg in legs:
			total_foot_y += leg.hand.global_position.y
		var avg := total_foot_y / legs.size()
		var target_body_y := avg - height_offset
		var diff = target_body_y - global_position.y
		vertical_velocity = diff * height_tracking_speed
	else:
		vertical_velocity = move_toward(vertical_velocity, 0.0, y_drag * delta)
	
	#moving up and down automatically
	#var target_y_speed := 0.0
	#
	#if high_mid_check.is_colliding(): #if we're too low
		#target_y_speed = -y_speed
	#elif !low_mid_check.is_colliding(): #if we're too high
		#target_y_speed = y_speed
	#
	##gradually accelerate to the speed we want
	#var acceleration := y_acceleration
	#if target_y_speed == 0.0:
		#acceleration = y_drag
	#
	#vertical_velocity = move_toward(vertical_velocity, target_y_speed, acceleration * delta)
	var move_vec := Vector2(horizontal_velocity, vertical_velocity)
	move_and_collide(move_vec * delta)


func _process(delta: float) -> void:
	#calculate how fast the legs should move
	var speed_ratio := absf(horizontal_velocity) / maxf(x_speed, 1.0)
	
	if speed_ratio < 0.1:
		return
	
	time_since_last_step += delta
	var current_step_rate := lerpf(step_rate * 2.0, step_rate * 0.5, clampf(speed_ratio, 0.0, 1.0))
	if time_since_last_step >= current_step_rate:
		time_since_last_step = 0.0
		stepping()

func stepping() -> void:
	var leg : Node = null
	var sensor : RayCast2D = null
	if use_front:
		leg = front_legs[cur_f_leg]
		#cur_f_leg += 1
		#cur_f_leg %= front_legs.size()
		sensor = front_rays[cur_f_leg] as RayCast2D
		cur_f_leg = (cur_f_leg+1) % front_legs.size()
	else:
		leg = back_legs[cur_b_leg]
		#cur_b_leg += 1
		#cur_b_leg %= back_legs.size()
		sensor = back_rays[cur_b_leg] as RayCast2D
		cur_b_leg = (cur_b_leg + 1) % back_legs.size()
	use_front = !use_front
	
	var target : Vector2 = sensor.get_collision_point()
	
	var speed_ratio := absf(horizontal_velocity) / maxf(x_speed, 1.0)
	
	var prediction_offset := horizontal_velocity * 0.35
	target += Vector2(prediction_offset, 0.0)
	var step_rate := lerpf(0.35, 0.12, clampf(speed_ratio, 0.0, 1.0))
	leg.step(target, step_rate)
