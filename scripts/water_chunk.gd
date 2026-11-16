extends Node2D

@onready var polygon: Polygon2D = $Polygon2D
@onready var water_area: Area2D = $Area2D
@onready var collision: CollisionShape2D = $Area2D/CollisionShape2D

@export_group("wave")
@export var points := 140
@export var spring_strength := 12.0
@export var spread := 18.0
@export var damping := 2.5
@export var move_splash_strength := 0.7
@export var move_minimum := 50.0
@export var splash_radius := 5

@export_group("opory")
@export var buoyancy := 0.7
@export var water_drag := 1.5

var water_width: float
var water_level: float
var water_depth: float
var point_spacing: float

var left_chunk : Variant
var right_chunk : Variant

var heights := PackedFloat32Array()
var velocities := PackedFloat32Array()

var prev_body_pos: Dictionary = {}

func _ready() -> void:
	water_area.body_entered.connect(_on_body_entered)


func set_neighbors(left: Variant, right: Variant) -> void:
	left_chunk = left
	right_chunk = right


func affect_bodies() -> void:
	for body in water_area.get_overlapping_bodies():
		if body is RigidBody2D:
			body.apply_central_force(Vector2.UP * body.mass * 980 * buoyancy)
			body.apply_central_force(-body.linear_velocity*water_drag*body.mass)


func sync_edges() -> void:
	if left_chunk != null:
		var shared_h = (heights[0] + left_chunk.heights[points-1])/2.0
		var shared_vel = (velocities[0] + left_chunk.velocities[points-1])/2.0
		heights[0] = shared_h
		left_chunk.heights[points-1] = shared_h
		velocities[0] = shared_vel
		left_chunk.velocities[points - 1] = shared_vel
	if right_chunk != null:
		var shared_h = (heights[points-1] + right_chunk.heights[0])/2.0
		var shared_vel = (velocities[points-1] + right_chunk.velocities[0])/2.0
		heights[points-1] = shared_h
		right_chunk.heights[0] = shared_h
		velocities[points-1] = shared_vel
		right_chunk.velocities[0] = shared_vel

func setup(width:float, level:float, depth:float) -> void:
	water_width = width
	water_level = level
	water_depth = depth
	
	point_spacing = width/float(points-1)
	heights.resize(points)
	velocities.resize(points)
	
	for i in range(points):
		heights[i] = 0.0
		velocities[i] = 0.0
	
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, depth-level)
	
	collision.shape = rect
	collision.position = Vector2(width/2, (level+depth)/2)
	update_surface()


func _physics_process(delta: float) -> void:
	affect_bodies()
	body_detector(delta)
	waves(delta)
	update_surface()


func waves(delta: float) -> void:
	sync_edges()
	var new_velocities := PackedFloat32Array()
	new_velocities.resize(points)
	for i in range(points):
		var left := heights[maxi(i-1, 0)]
		var right := heights[mini(i+1, points-1)]
		
		if i==0 and left_chunk != null:
			left = left_chunk.heights[points-2]
		if i == points-1 and right_chunk != null:
			right=right_chunk.heights[1]
		
		var spring_force := -heights[i] * spring_strength
		var spread_force := (left + right - 2*heights[i]) * spread
		var acceleration := spring_force + spread_force
		new_velocities[i] = velocities[i] + acceleration*delta
		new_velocities[i] *= exp(-damping*delta)
	for i in range(points):
		velocities[i] = new_velocities[i]
		heights[i] += velocities[i] * delta


func update_surface() -> void:
	var polygon_pts := PackedVector2Array()
	for i in range(points):
		var x := i*point_spacing
		polygon_pts.append(Vector2(x, water_level + heights[i]))
	polygon_pts.append(Vector2(water_width, water_depth))
	polygon_pts.append(Vector2(0.0, water_depth))
	polygon.polygon = polygon_pts


func _on_body_entered(body: Node2D) -> void:
	if body is RigidBody2D:
		var strength := clampf(absf(body.linear_velocity.y) * 0.4, 80.0, 400.0)
		splash(body.global_position.x, strength)


func splash(world_x: float, strength: float) -> void:
	var local_x := world_x - global_position.x
	if local_x < 0.0 or local_x > water_width:
		return
	var center := roundi(local_x/point_spacing)
	for i in range(-splash_radius, splash_radius+1):
		var idx := center + i
		if idx <0 or idx>=points:
			continue
		var influence:= 1.0 - absf(float(i)/float(splash_radius + 1))
		velocities[idx] -= strength*influence


func body_detector(delta:float) -> void:
	var bodies := water_area.get_overlapping_bodies()
	for body in bodies:
		if not body is RigidBody2D:
			continue
		var body_id := body.get_instance_id()
		var current_pos := body.global_position
		if not prev_body_pos.has(body_id):
			prev_body_pos[body_id] = current_pos
			continue
		var prev_pos: Vector2 = prev_body_pos[body_id]
		var movement := current_pos - prev_pos
		var speed := movement.length()/delta
		if speed > move_minimum:
			var x_speed := absf(movement.x)/delta
			var y_speed := absf(movement.y)/delta
			var strength := (x_speed*0.25 + y_speed * 0.75)*move_splash_strength*delta
			if body.is_in_group("wheel"):
				strength *= 1.5
			splash(current_pos.x, strength)
		prev_body_pos[body_id] = current_pos
	for body_id in prev_body_pos.keys():
		var is_inside := false
		for body in bodies:
			if body.get_instance_id() == body_id:
				is_inside = true
				break
		if not is_inside:
			prev_body_pos.erase(body_id)
