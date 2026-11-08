extends Node2D

@export_group("terrain")
@export var terrain_width := 1400.0 #pixels!
@export var ground_y := 420.0
@export var terrain_height := 100.0
@export var sample_spacing := 12.0
@export var world_offset := 0.0 #offset for chunks
@export var terrain_depth := 2000.0

@export_group("seed")
@export var world_seed : int = 12345:
	set(value):
		world_seed = value
		rebuild_terrain()

@export_group("large hills")
@export var large_amplitude := 80.0
@export var large_frequency := 0.0015

@export_group("medium hills")
@export var medium_amplitude := 25.0
@export var medium_frequency := 0.006

@export_group("fine details")
@export var fine_amplitude := 6.0
@export var fine_frequency := 0.02

@export_group("appearance")
@export var ground_color: Color = Color.BLACK
@export var outline_color : Color = Color.WHITE
@export var outline_width: float = 3.0

@onready var collision_shape : CollisionPolygon2D = $StaticBody2D/CollisionPolygon2D

# noises for the 3 types
var large_noise := FastNoiseLite.new()
var medium_noise := FastNoiseLite.new()
var fine_noise := FastNoiseLite.new()

# "vertices" of the surface
var surface_points : PackedVector2Array = []


func _ready() -> void:
	rebuild_terrain()


func configure_noise() -> void:
	large_noise.seed = world_seed
	large_noise.frequency = large_frequency
	large_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	medium_noise.seed = world_seed + 2137
	medium_noise.frequency = medium_frequency
	medium_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	fine_noise.seed = world_seed + 1234
	fine_noise.frequency = fine_frequency
	fine_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH


func get_height(x : float) -> float:
	var large := large_noise.get_noise_1d(x) * large_amplitude
	var medium := medium_noise.get_noise_1d(x) * medium_amplitude
	var fine := fine_noise.get_noise_1d(x) * fine_amplitude
	
	return large + medium + fine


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
