extends Node2D

@export_group("terrain")
@export var terrain_width := 1400.0 #pixels!
@export var ground_y := 420.0
@export var sample_spacing := 12.0
@export var world_offset := 0.0 #offset for chunks
@export var terrain_depth := 2000.0

@export_group("seed")
@export var world_seed : int = 12345:
	set(value):
		world_seed = value
		rebuild_terrain()

@export_group("biome noise")
@export var biome_frequency := 0.0003

@export_group("plains")
@export var plains_big := 15.0
@export var plains_medium := 5.0
@export var plains_small := 2.0
@export var fine_frequency := 0.02

@export_group("hills")
@export var hills_big := 70.0
@export var hills_medium := 20.0
@export var hills_small := 5.0
@export var medium_frequency := 0.006

@export_group("mountains")
@export var mountains_big := 150.0
@export var mountains_medium := 45.0
@export var mountains_small := 12.0
@export var large_frequency := 0.0015


@export_group("appearance")
@export var ground_color: Color = Color.BLACK

@onready var collision_shape : CollisionPolygon2D = $StaticBody2D/CollisionPolygon2D

# noises for the 3 types
var large_noise := FastNoiseLite.new()
var medium_noise := FastNoiseLite.new()
var fine_noise := FastNoiseLite.new()
var biome_noise := FastNoiseLite.new()

# "vertices" of the surface
var surface_points : PackedVector2Array = []


func _ready() -> void:
	rebuild_terrain()


func configure_noise() -> void:
	biome_noise.seed = world_seed + 9876
	biome_noise.frequency = biome_frequency
	biome_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	large_noise.seed = world_seed
	large_noise.frequency = large_frequency
	large_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	medium_noise.seed = world_seed + 2137
	medium_noise.frequency = medium_frequency
	medium_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	fine_noise.seed = world_seed + 1234
	fine_noise.frequency = fine_frequency
	fine_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH


func smooth_value(val: float) -> float:
	var t := clampf(val, 0.0, 1.0)
	return t*t*(3.0 - 2*t)


func get_biome(world_x : float) -> String:
	var biome_value := (biome_noise.get_noise_1d(world_x) + 1.0) * 0.5
	if biome_value < 0.5:
		return "plains"
	elif biome_value > 0.75:
		return "mountains" 
	else:
		return "hills"


func get_height(x : float) -> float:
	var biome_value := (biome_noise.get_noise_1d(x) + 1.0) * 0.5
	
	var big_amp: float
	var medium_amp : float
	var small_amp: float
	
	#blending between biomes:
	#plains & hills
	if biome_value < 0.5:
		var blend := smooth_value(biome_value * 2)
		big_amp = lerpf(plains_big, hills_big, blend)
		medium_amp = lerpf(plains_medium, hills_medium, blend)
		small_amp = lerpf(plains_small, hills_small, blend)
	#hills & mountains
	else:
		var blend := smooth_value((biome_value - 0.5) * 2)
		big_amp = lerpf(hills_big, mountains_big, blend)
		medium_amp = lerpf(hills_medium, mountains_medium, blend)
		small_amp = lerpf(hills_small, mountains_small, blend)
	
	var big := large_noise.get_noise_1d(x) * big_amp
	var medium := medium_noise.get_noise_1d(x) * medium_amp
	var small := fine_noise.get_noise_1d(x) * small_amp
	return big + medium + small
	#var large := large_noise.get_noise_1d(x) * large_amplitude
	#var medium := medium_noise.get_noise_1d(x) * medium_amplitude
	#var fine := fine_noise.get_noise_1d(x) * fine_amplitude
	#
	#return large + medium + fine


func get_surface_y(world_x: float) -> float:
	return ground_y - get_height(world_x)


func rebuild_terrain() -> void:
	if not is_node_ready():
		return
	
	configure_noise()
	
	surface_points.clear()
	
	var count := int(ceil(terrain_width / sample_spacing))
	
	for i in range(count + 1):
		var x: float = minf(i * sample_spacing, terrain_width)
		var world_x := world_offset + x
		var y := ground_y - get_height(world_x)
		surface_points.append(Vector2(x, y))
	
	#collision
	var collision_points := surface_points.duplicate()
	collision_points.append(Vector2(terrain_width, terrain_depth))
	collision_points.append(Vector2(0.0, terrain_depth))
	collision_shape.polygon = collision_points
	
	queue_redraw()


func _draw() -> void:
	if surface_points.size() < 2:
		return
	
	# closing surface beneath the screen
	var polygon := surface_points.duplicate()
	polygon[0].x -= 1.0
	polygon[polygon.size() - 1].x += 1.0
	polygon.append(Vector2(terrain_width + 1.0, terrain_depth))
	polygon.append(Vector2(-1.0, terrain_depth))
	
	draw_colored_polygon(polygon, ground_color)
	
	#outline
	#draw_polyline(surface_points, outline_color, outline_width, true)
