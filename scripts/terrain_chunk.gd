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

#og "biome" is really just the elevation, to be paired with moisture
@export_group("elevation noise")
@export var biome_frequency := 0.005
@export_range(0.5, 1.0) var mountain_start := 0.6

@export_group("noise parameters")
@export var basic_frequency := 0.02
@export var mountains_frequency := 0.005
@export var erosion_frequency := 0.005

@export_group("moisture")
@export var moisture_frequency := 0.002
@export_range(0.0, 1.0) var dry_threshold := 0.35
@export_range(0.0, 1.0) var wet_threshold := 0.65

#AMPLIFIERS FOR DIFFERENT "BIOMES"
@export_group("plains")
@export var plains_basic := 20
@export var plains_mountains := 20
@export var plains_erosion := 15

@export_group("hills")
@export var hills_basic := 60
@export var hills_mountains := 300
@export var hills_erosion := 50

@export_group("mountains")
@export var mtn_basic := 50
@export var mtn_mountains := 2000
@export var mtn_erosion := 100

#@export_group("appearance")
#@export var day_color: Color
#@export var mid_color: Color
#@export var night_color: Color

@onready var collision_shape : CollisionPolygon2D = $StaticBody2D/CollisionPolygon2D
@onready var ground_polygon: Polygon2D = $GroundPolygon
@export var ground_material: ShaderMaterial

# noise
var biome_noise := FastNoiseLite.new()
var noise_basic := FastNoiseLite.new()
var noise_mountains := FastNoiseLite.new()
var noise_erosion := FastNoiseLite.new()
var moisture_noise := FastNoiseLite.new()

# "vertices" of the surface
var surface_points : PackedVector2Array = []


var current_ground_color: Color
var time_of_day:= 0.5

func _ready() -> void:
	ground_polygon.material = ground_material
	rebuild_terrain()


func configure_noise() -> void:
	biome_noise.seed = world_seed + 9876
	biome_noise.frequency = biome_frequency/sample_spacing
	biome_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	moisture_noise.seed = world_seed + 1234
	moisture_noise.frequency = moisture_frequency/sample_spacing
	moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	noise_basic.seed = world_seed
	noise_basic.frequency = basic_frequency/sample_spacing
	noise_basic.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	noise_mountains.seed = world_seed * 2 + 1
	noise_mountains.frequency = mountains_frequency/sample_spacing
	noise_mountains.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	
	noise_erosion.seed = world_seed + 2
	noise_erosion.frequency = erosion_frequency/sample_spacing
	noise_erosion.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH


func smooth_value(val: float) -> float:
	var t := clampf(val, 0.0, 1.0)
	return t*t*(3.0- 2.0*t)


func get_biome(world_x : float) -> String:
	var biome_value := (biome_noise.get_noise_1d(world_x) + 1.0) * 0.5
	#0.0 - 0.5 - plains
	#0.5 - x - hills
	# x - 1.0 - mtn
	if biome_value < 0.5:
		return "plains"
	elif biome_value < mountain_start:
		return "hills" 
	else:
		return "mountains"


func get_moisture(world_x: float) -> float:
	return (moisture_noise.get_noise_1d(world_x) + 1.0) * 0.5


func moisture_type(world_x: float) -> String:
	var moist := get_moisture(world_x)
	
	if moist < dry_threshold:
		return "dry"
	elif moist < wet_threshold:
		return "temperate"
	else:
		return "wet"


func get_height(x : float) -> float:
	var biome_value := (biome_noise.get_noise_1d(x) + 1.0) * 0.5
	
	var basic_amp: float
	var mountain_amp: float
	var erosion_amp: float
	
	#przejścia między biomami
	if biome_value < mountain_start:
		var blend := smooth_value(biome_value * 2.0)
		
		basic_amp = lerpf(plains_basic, hills_basic, blend)
		mountain_amp = lerpf(plains_mountains, hills_mountains, blend)
		erosion_amp = lerpf(plains_erosion, hills_erosion, blend)
	else:
		var blend := smooth_value((biome_value - mountain_start) / (1.0 - mountain_start))
		
		basic_amp = lerpf(hills_basic, mtn_basic, blend)
		mountain_amp = lerpf(hills_mountains, mtn_mountains, blend)
		erosion_amp = lerpf(hills_erosion, mtn_erosion, blend)
		
	var base := noise_basic.get_noise_1d(x) * basic_amp
	var mountain : float = abs(noise_mountains.get_noise_1d(x)) * mountain_amp
	var erosion : float= abs(noise_erosion.get_noise_1d(x)) * erosion_amp
	#return  - base + mountain - erosion
	return mountain - base - erosion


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
	
	#draw_colored_polygon(polygon, current_ground_color)
	ground_polygon.polygon = polygon


#func update_ground_color(time: float) -> void:
	#time_of_day = time
	#if time < 0.2083:
		#current_ground_color = night_color
	#elif time < 0.25:
		#var t := smooth_value((time - 0.2083)/(0.25-0.2083))
		#current_ground_color = night_color.lerp(mid_color, t)
	#elif time < 0.2917:
		#var t := smooth_value((time - 0.25)/(0.2927-0.25))
		#current_ground_color = mid_color.lerp(day_color, t)
	#elif time < 0.7083:
		#current_ground_color = day_color
	#elif time < 0.75:
		#var t := smooth_value((time - 0.7083)/(0.75-0.7083))
		#current_ground_color = day_color.lerp(mid_color, t)
	#elif time < 0.7917:
		#var t := smooth_value((time - 0.75)/(0.7917-0.75))
		#current_ground_color = mid_color.lerp(night_color, t)
	#else:
		#current_ground_color = night_color
	#queue_redraw()
