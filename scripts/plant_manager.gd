extends Node2D

@export var terrain_manager: Node2D

@export var palette_material: ShaderMaterial

@export var plants: PlantFamily
@export var sunlight_manager: Node

@export_group("spawning")
@export var spacing := 200.0
@export var random_offset := 50.0
@export var seed_offset := 100
@export_range(0.0, 1.0) var flip_chance := 0.4

@export_group("day colors")
@export var day_color_1: Color
@export var day_color_2: Color
@export var day_color_3: Color 

@export_group("transition colors")
@export var mid_color_1: Color
@export var mid_color_2: Color
@export var mid_color_3: Color

@export_group("night colors")
@export var night_color_1: Color
@export var night_color_2: Color
@export var night_color_3: Color 

@export_group("color modulation")
@export_range(0.0, 1.0) var mod_min := 0.7
@export_range(0.0, 1.5) var mod_max := 1.0

var plant_chunks: Dictionary = {}


func _ready() -> void:
	if palette_material:
		palette_material = palette_material.duplicate(true) as ShaderMaterial
	update_palette(day_color_1, day_color_2, day_color_3, "palette")
	update_palette(mid_color_1, mid_color_2, mid_color_3, "transition_palette")
	update_palette(night_color_1, night_color_2, night_color_3, "night_palette")
	
	terrain_manager.seed_changed.connect(regenerate_plants)
	sunlight_manager.time_changed.connect(update_daylight)


func update_daylight(val: float) -> void:
	if palette_material:
		palette_material.set_shader_parameter("time_of_day", val)


func update_palette(c1: Color, c2: Color, c3: Color, param_name: String) -> void:
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([c1, c2, c3])
	
	var gradient_texture = GradientTexture1D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 256
	#var mat := material as ShaderMaterial
	if palette_material:
		palette_material.set_shader_parameter(param_name, gradient_texture)



func _process(delta: float) -> void:
	if terrain_manager == null:
		return
	update_plants()


func update_plants() -> void:
	#making the plants for the terrain chunks
	for chunk_idx in terrain_manager.chunks.keys():
		if not plant_chunks.has(chunk_idx):
			create_plant_chunk(chunk_idx)
	#removing plants when the chunk is unloaded
	for chunk_idx in plant_chunks.keys():
		if not terrain_manager.chunks.has(chunk_idx):
			plant_chunks[chunk_idx].queue_free()
			plant_chunks.erase(chunk_idx)


func create_plant_chunk(chunk_idx: int) -> void:
	if plants == null or plants.plant_sets.is_empty():
		return
	if not terrain_manager.chunks.has(chunk_idx):
		return
	var start_time := Time.get_ticks_usec()
	var terrain_chunk = terrain_manager.chunks[chunk_idx]
	var container := Node2D.new()
	var chunk_offset : float = float(chunk_idx) * terrain_manager.chunk_width
	container.position.x = chunk_offset
	add_child(container)
	#new random sqeuence for every chunk
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(terrain_manager.world_seed, chunk_idx))
	
	for plant_set in plants.plant_sets:
		if plant_set.plant_scenes.is_empty():
			continue
		
		var x := rng.randf_range(0.0, plant_set.spacing)
		while x < terrain_manager.chunk_width:
			var world_x := chunk_offset + x
			var terrain_type: String = terrain_chunk.get_biome(world_x)
			var moisture_type: String = terrain_chunk.moisture_type(world_x)
			var density := plant_set.get_density(terrain_type, moisture_type)
			
			if density > 0.0 and rng.randf() < minf(density, 1.0):
				var surface_y: float = terrain_chunk.get_surface_y(world_x)
				
				var scene_idx := rng.randi_range(0, plant_set.plant_scenes.size() - 1)
				var plant = plant_set.plant_scenes[scene_idx].instantiate()
				
				var modulation := rng.randf_range(mod_min, mod_max)
				#plant.set_instance_shader_parameter("modulation", modulation)
				plant.modulate = Color(modulation, modulation, modulation, 1.0)
				
				if palette_material:
					plant.material = palette_material
				plant.position = Vector2(x, surface_y)
				
				if rng.randf() < plant_set.flip_chance:
					plant.scale.x *= -1
				container.add_child(plant)
			var actual_spacing := plant_set.spacing / maxf(density, 0.001)
			if density <= 0.0:
				actual_spacing = plant_set.spacing
			x += maxf(1.0, actual_spacing + rng.randf_range(-plant_set.random_offset, plant_set.random_offset))
	
	plant_chunks[chunk_idx] = container
	var time := Time.get_ticks_usec() - start_time
	#print("plant chunk ", chunk_idx, ": ", time/1000.0, " ms")


func regenerate_plants() -> void:
	for chunk_idx in plant_chunks.keys():
		plant_chunks[chunk_idx].queue_free()
	plant_chunks.clear()
	update_plants()
