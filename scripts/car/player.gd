extends RigidBody2D


var wheels: Array[Node] = []

@export var sunlight_manager: Node
@export var palette_material: ShaderMaterial
@export var wheel_material: ShaderMaterial

@export_group("fuel")
@export var max_fuel := 100.0
@export var fuel_consumption := 1.0
var fuel := max_fuel

@export_group("car controls")
@export var speed := 1200.0
@export var max_speed := 50.0 #angular velocity
@export var air_rotation := 500.0
@export var jump_force := 500.0
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.12

@export_group("colors")
@export_subgroup("day colors")
@export var day_color_1: Color
@export var day_color_2: Color
@export var day_color_3: Color 

@export_subgroup("transition colors")
@export var mid_color_1: Color
@export var mid_color_2: Color
@export var mid_color_3: Color

@export_subgroup("night colors")
@export var night_color_1: Color
@export var night_color_2: Color
@export var night_color_3: Color 

@export_group("wheel colors")
@export_subgroup("day colors")
@export var w_day_color_1: Color
@export var w_day_color_2: Color
@export var w_day_color_3: Color 

@export_subgroup("transition colors")
@export var w_mid_color_1: Color
@export var w_mid_color_2: Color
@export var w_mid_color_3: Color

@export_subgroup("night colors")
@export var w_night_color_1: Color
@export var w_night_color_2: Color
@export var w_night_color_3: Color 

var jump_available := true
var has_left_ground := false
var coyote_timer := 0.0
var jump_buffer := 0.0


func _ready() -> void:
	wheels = get_tree().get_nodes_in_group("wheel")
	
	palette_material = palette_material.duplicate() as ShaderMaterial
	wheel_material = wheel_material.duplicate() as ShaderMaterial
	
	update_palette(day_color_1, day_color_2, day_color_3, "palette", palette_material)
	update_palette(mid_color_1, mid_color_2, mid_color_3, "transition_palette", palette_material)
	update_palette(night_color_1, night_color_2, night_color_3, "night_palette", palette_material)
	
	#wheel colors:
	update_palette(w_day_color_1, w_day_color_2, w_day_color_3, "palette", wheel_material)
	update_palette(w_mid_color_1, w_mid_color_2, w_mid_color_3, "transition_palette", wheel_material)
	update_palette(w_night_color_1, w_night_color_2, w_night_color_3, "night_palette", wheel_material)
	
	apply_material(self)
	sunlight_manager.time_changed.connect(update_daylight)


func apply_material(node: Node) -> void:
	if node is Sprite2D:
		if node.is_in_group("wheel_sprite"):
			node.material = wheel_material
		else:
			node.material = palette_material
	for child in node.get_children():
		apply_material(child)

func update_daylight(val: float) -> void:
		palette_material.set_shader_parameter("time_of_day", val)
		wheel_material.set_shader_parameter("time_of_day", val)


func update_palette(c1: Color, c2: Color, c3: Color, param_name: String, mat:ShaderMaterial) -> void:
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([c1, c2, c3])
	
	var gradient_texture = GradientTexture1D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 256
	mat.set_shader_parameter(param_name, gradient_texture)



func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("left", "right")
	
	var grounded := false
	if get_contact_count() > 0:
		grounded = true
	for wheel in wheels:
		if wheel.get_contact_count() > 0:
			grounded = true
			break
	if not grounded:
		has_left_ground = true
	elif has_left_ground:
		jump_available = true
		has_left_ground = false
	
	if grounded:
		coyote_timer = coyote_time
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	
	if Input.is_action_just_pressed("jump"):
		jump_buffer = jump_buffer_time
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	
	if jump_available and coyote_timer > 0.0 and jump_buffer > 0.0:
		apply_central_impulse(Vector2.UP * jump_force)
		jump_available = false
		coyote_timer = 0.0
		jump_buffer = 0.0
	
	for wheel in wheels:
		if absf(direction) > 0.01 and fuel:
			fuel -= fuel_consumption * delta
			if direction > 0 and wheel.angular_velocity < max_speed:
				wheel.apply_torque_impulse(speed*delta*60)
			elif direction < 0 and wheel.angular_velocity > -max_speed:
				wheel.apply_torque_impulse(-speed*delta*60)
	fuel = clampf(fuel, 0.0, max_fuel)
	#print(fuel)
	#air rotaiton
	if not grounded:
		apply_torque_impulse(-direction * air_rotation * delta * 60)


func refuel(amount: float) -> void:
	fuel = minf(fuel + amount, max_fuel)
	print("refueled + ", amount)


func increase_fuel(amount: float) -> void:
	max_fuel += amount
	fuel += amount
	print("maximum upgraded + ", amount)


func jump_upgrade(amount: float) -> void:
	if jump_force < 1500.0:
		jump_force = clampf(jump_force + amount, 500.0, 1500.0)
		print("jump force: ", jump_force)
	else:
		fuel = minf(fuel + 5.0, max_fuel)
		print(fuel)
