extends Node2D

@export var sunlight_manager: Node
@export var bg_chunk: PackedScene
var terrain_manager: Node2D

var chunk_width : float
var sample_spacing : float
var terrain_width : float
var terrain_depth :float
var world_seed : int

@export var bg_frequency := 0.001

@export var far_amplitude := 100.0
@export var far_y := 180.0
@export_range(0.0, 1.0) var far_parallax := 0.15

@export var near_amplitude := 220.0
@export var near_y := 360.0
@export_range(0.0, 1.0) var near_parallax := 0.65

@export var chunks_behind := 2
@export var chunks_ahead := 3

@export_group("materials")
@export var far_material: ShaderMaterial
@export var near_material: ShaderMaterial

@export_subgroup("far")
@export var far_day: Color
@export var far_mid: Color
@export var far_night: Color

@export_subgroup("near")
@export var near_day: Color
@export var near_mid: Color
@export var near_night: Color

var camera: Camera2D
var far_chunks: Dictionary = {}
var near_chunks: Dictionary = {}

func _ready() -> void:
	camera = get_tree().get_first_node_in_group("camera") as Camera2D
	terrain_manager = get_tree().get_first_node_in_group("terrain_manager") as Node2D
	
	chunk_width = terrain_manager.chunk_width
	world_seed = terrain_manager.world_seed
	
	var temp = terrain_manager.chunk_scene.instantiate()
	sample_spacing = temp.sample_spacing
	terrain_width = temp.terrain_width
	terrain_depth = temp.terrain_depth
	temp.free()
	
	terrain_manager.seed_changed.connect(update_world_seed)
	
	far_material = far_material.duplicate() as ShaderMaterial
	near_material = near_material.duplicate() as ShaderMaterial
	setup_layer_material(far_material, far_day, far_mid, far_night)
	setup_layer_material(near_material, near_day, near_mid, near_night)
	
	if sunlight_manager:
		sunlight_manager.time_changed.connect(update_background_time)
		update_background_time(sunlight_manager.get_time_of_day())


func update_world_seed() -> void:
	world_seed = terrain_manager.world_seed
	for chunk in far_chunks.values():
		chunk.queue_free()
	
	for chunk in near_chunks.values():
		chunk.queue_free()
	
	far_chunks.clear()
	near_chunks.clear()


func _process(delta: float) -> void:
	if camera == null:
		return
	var camera_x := camera.global_position.x
	update_layer(far_chunks, camera_x, far_parallax, far_y, far_amplitude, 20, far_material)
	update_layer(near_chunks, camera_x, near_parallax, near_y, near_amplitude, 30, near_material)


func update_layer(chunks: Dictionary, camera_x: float, parallax: float, base_y: float, amplitude: float, seed_offset: int, material: ShaderMaterial) -> void:
	var center_chunk := int(floor(camera_x * parallax / chunk_width))
	var first_chunk := center_chunk - chunks_behind
	var last_chunk := center_chunk + chunks_ahead
	
	for chunk_idx in range(first_chunk, last_chunk + 1):
		if not chunks.has(chunk_idx):
			create_bg_chunk(chunks, chunk_idx, base_y, amplitude, seed_offset, material)
	
	for chunk_idx in chunks.keys():
		if chunk_idx < first_chunk or chunk_idx > last_chunk:
			chunks[chunk_idx].queue_free()
			chunks.erase(chunk_idx)
	
	#paralaksa
	for chunk_idx in chunks.keys():
		var chunk: Node2D = chunks[chunk_idx]
		var offset : float = float(chunk_idx) * chunk_width
		chunk.position.x = offset + camera_x * (1.0 - parallax)


func create_bg_chunk(chunks: Dictionary, chunk_idx: int, base_y: float, amplitude: float, seed_offset: int, material: ShaderMaterial) -> void:
	var start_time := Time.get_ticks_usec()
	var chunk := bg_chunk.instantiate()
	var offset: float = float(chunk_idx) * chunk_width
	add_child(chunk)
	
	chunk.get_node("Polygon2D").material = material
	chunk.setup(world_seed, offset, chunk_width, sample_spacing, terrain_depth, base_y, amplitude, bg_frequency, seed_offset)
	chunks[chunk_idx] = chunk
	var time := Time.get_ticks_usec() - start_time
	#print("bg chunk ", chunk_idx, ": ", time/1000.0, " ms")


func setup_layer_material(material: ShaderMaterial, day: Color, mid: Color, night: Color) -> void:
	material.set_shader_parameter("day_color", day)
	material.set_shader_parameter("mid_color", mid)
	material.set_shader_parameter("night_color", night)

func update_background_time(time: float) -> void:
	far_material.set_shader_parameter("time_of_day", time)
	near_material.set_shader_parameter("time_of_day", time)
