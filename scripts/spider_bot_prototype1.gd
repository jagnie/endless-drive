extends CharacterBody2D

@export_group("movement")
@export var move_speed := 150.0
@export var acceleration := 900.0
@export var gravity := 900.0
@export var jump_speed := 300.0
@export var climb_speed := 110.0
@export var surface_snap_speed := 120.0

@export_group("animation")
@export var upper_leg_length := 19.0
@export var lower_leg_length := 21.0
@export var step_threshold := 15.0
@export var step_duration := 0.16 #s
@export var step_height := 9.0

@export_group("temp drawing")
@export var body_color := Color.BLACK
@export var leg_color := Color.WHITE

#movement vars
var facing := 1.0
var surface_normal := Vector2.UP
var is_climbing := false
var was_on_florr := false
var jump_time := 0.0 

#the "spider" bot has 4 legs. every leg has info about the hip offset,
#whether the foot is planted, and step state
var legs: Array[Dictionary] = []

const LEG_OFFSETS : Array[Vector2]= [Vector2(10.0, 3.0), Vector2(-10.0, 3.0), Vector2(10.0, 3.0), Vector2(-10.0, 3.0)]
const LEG_GROUPS := [0, 1, 1, 0]


func _ready() -> void:
	for i in range(4):
		var hip := to_global(LEG_OFFSETS[i])
		var foot := hip + Vector2(0.0, 28.0)
		
		legs.append({
			"foot": foot,
			"start": foot,
			"target": foot,
			"step_t": 1.0,
			"group": LEG_GROUPS[i]
		})
	queue_redraw()


func _physics_process(delta: float) -> void:
	var input_x := Input.get_axis("left", "right")
	var input_y := Input.get_axis("up", "down")
	if absf(input_x) > 0.01:
		facing = signf(input_x)
	
	if is_climbing:
		update_climbing(delta, input_x, input_y)
	else:
		update_walking(delta, input_x)
	
	move_and_slide()
	
	#"climb"
	if Input.is_action_pressed("up"):
		attach_to_surface()
	
	if is_climbing and Input.is_action_just_pressed( "jump"):
		velocity = surface_normal * jump_speed
		is_climbing= false
		surface_normal= Vector2.UP
	elif not is_climbing and is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = -jump_speed
	update_legs(delta)
	queue_redraw()


func update_walking(delta: float, input_x: float) -> void:
	velocity.x = move_toward(velocity.x, input_x * move_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = maxf(velocity.y, 0.0)


func update_climbing(delta: float, input_x: float, input_y: float) -> void:
	#tangent to surface
	var tangent := Vector2(-surface_normal.y, surface_normal.x)
	#horizontal input = movement along surface
	#vertical = toward or away from it
	var desired := (tangent * input_x + (-surface_normal) * input_y).normalized()
	velocity = desired * climb_speed
	
	#keeping character close to surface
	var hit := ray_surface(-surface_normal, 30.0)
	
	if hit.is_empty():
		is_climbing = false
		surface_normal = Vector2.UP
		return
	
	surface_normal = hit["normal"].normalized()


func attach_to_surface() -> void:
	if is_climbing: 
		return
	var directions := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
	var best_hit : Dictionary = {}
	var best_distance := INF
	
	for dir in directions:
		var hit := ray_surface(dir, 25.0)
		
		if not hit.is_empty():
			var distance : float = global_position.distance_to(hit["position"])
			if distance < best_distance:
				best_distance = distance
				best_hit = hit
	
	if not best_hit.is_empty():
		var normal: Vector2 = best_hit["normal"].normalized()
		
		#prototype only latches onto approx. vertical/ horizontal surfaces
		var cardinal_alignment := maxf(absf(normal.x), absf(normal.y))
		
		if cardinal_alignment > 0.7:
			is_climbing = true
			surface_normal = normal
			velocity = Vector2.ZERO


func ray_surface(dir: Vector2, dist: float) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + dir.normalized() * dist)
	
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	
	return get_world_2d().direct_space_state.intersect_ray(query)


func find_floor_foot(desired_foot : Vector2) -> Vector2:
	var from := desired_foot + Vector2.UP * 24.0
	var to := desired_foot + Vector2.DOWN * 45.0
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	
	if not hit.is_empty():
		var normal : Vector2 = hit["normal"]
		return hit["position"] + normal * 2.0
	return desired_foot
	


#stepping
func update_legs(delta: float) -> void:
	var support_normal := surface_normal if is_climbing else Vector2.UP
	var tangent := Vector2(-support_normal.y, support_normal.x)
	
	for i in range(legs.size()):
		var leg: Dictionary = legs[i]
		
		#offset dependant on leg number and the way the character's facing
		var side_offset := 18.0 if i%2 == 0 else -18.0
		var hip_world := to_global(LEG_OFFSETS[i])
		
		var desired_foot := (hip_world + tangent * side_offset * facing - support_normal * 28.0)
		
		if not is_climbing:
			desired_foot = find_floor_foot(desired_foot)
		
		var step_t : float = leg["step_t"]
		
		if step_t < 1.0:
			step_t = minf(step_t + delta / maxf(step_duration, 0.01), 1.0)
			var start_pos: Vector2 = leg["start"]
			var target_pos: Vector2 = leg["target"]
			
			var foot_pos := start_pos.lerp(target_pos, step_t)
			
			#lifting foot away from surface when swinging
			foot_pos += (-support_normal * sin(step_t*PI)*step_height)
			
			leg["foot"] = foot_pos
			leg["step_t"] = step_t
		else:
			var foot: Vector2 = leg["foot"]
			if foot.distance_to(desired_foot) > step_threshold:
				#alternating the diagonal groups
				var allowed := true
				for j in range(legs.size()):
					if j == i:
						continue
					
					var other: Dictionary = legs[j]
					
					if other["group"] == leg["group"] and float(other["step_t"]) < 1.0:
						allowed = false
						break
					
					if allowed:
						leg["start"] = foot
						leg["target"] = desired_foot
						leg["step_t"] = 0.0
		legs[i] = leg


#two bone ik
func solve_knee(hip: Vector2, foot: Vector2, bend_side: float) -> Vector2:
	var to_foot := foot - hip
	var distance := to_foot.length()
	if distance < 0.001:
		return hip + Vector2(0.0, upper_leg_length)
	
	var max_reach := upper_leg_length + lower_leg_length - 0.1
	var min_reach := absf(upper_leg_length-lower_leg_length) + 0.1
	
	var d := clampf(distance, min_reach, max_reach)
	var direction := to_foot/distance
	
	var along := ((upper_leg_length * upper_leg_length - lower_leg_length * lower_leg_length + d*d)/(2.0*d))
	var height := sqrt(maxf(upper_leg_length*upper_leg_length - along*along, 0.0))
	
	var perpendicular := Vector2(-direction.y, direction.x)
	
	return (hip + direction * along + perpendicular * height * bend_side)


#drawing silhouette
func _draw() -> void:
	var support_normal := surface_normal if is_climbing else Vector2.UP
	
	#far legs first
	for i in range(legs.size()):
		draw_leg(i, -1.0)
	# abdomen
	draw_circle(Vector2(0.0, 0.0), 20, body_color )
	for i in range(legs.size()):
		draw_leg(i, 1.0)


func draw_leg(id: int, bend_side: float) -> void:
	var leg: Dictionary = legs[id]
	var hip := LEG_OFFSETS[id]
	var foot_world : Vector2 = leg["foot"]
	var foot := to_local(foot_world)
	
	var knee := solve_knee(hip, foot, bend_side)
	draw_line(hip, knee, leg_color, 4.0)
	draw_line(knee, foot, leg_color, 3.0)
	
	draw_circle(hip, 2.5, leg_color)
	draw_circle(knee, 2.0, leg_color)
	draw_circle(foot, 2.5, leg_color)
	
