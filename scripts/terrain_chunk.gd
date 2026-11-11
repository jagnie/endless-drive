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

@export_group("noise parameters")
@export var basic_amplifier : int = 100
@export var mountain_amplifier : int = 1000
@export var erosion_amplifier : int = 50
@export var basic_frequency := 0.02
@export var mountains_frequency := 0.003
@export var erosion_frequency := 0.005

@export_group("appearance")
@export var ground_color: Color = Color.BLACK

@onready var collision_shape : CollisionPolygon2D = $StaticBody2D/CollisionPolygon2D

# noise
var biome_noise := FastNoiseLite.new()
var noise_basic := FastNoiseLite.new()
var noise_mountains := FastNoiseLite.new()
var noise_erosion := FastNoiseLite.new()

# "vertices" of the surface
var surface_points : PackedVector2Array = []


func _ready() -> void:
	rebuild_terrain()


func configure_noise() -> void:
	biome_noise.seed = world_seed + 9876
	biome_noise.frequency = biome_frequency/sample_spacing
	biome_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	noise_basic.seed = world_seed
	noise_basic.frequency = basic_frequency/sample_spacing
	noise_basic.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	noise_mountains.seed = world_seed * 2 + 1
	noise_mountains.frequency = mountains_frequency/sample_spacing
	noise_mountains.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	noise_erosion.seed = world_seed + 2
	noise_erosion.frequency = erosion_frequency
	noise_erosion.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH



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
	
	var base := noise_basic.get_noise_1d(x) * basic_amplifier
	var mountain : float = abs(noise_mountains.get_noise_1d(x)) * mountain_amplifier
	var erosion : float= abs(noise_erosion.get_noise_1d(x)) * erosion_amplifier
	return base + mountain - erosion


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
