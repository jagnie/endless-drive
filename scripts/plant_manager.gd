extends Node2D

@export var terrain_manager: Node2D
@export var plant_scene: Array[PackedScene]

@export_group("spawning")
@export var spacing := 200.0
@export var random_offset := 50.0
@export var seed_offset := 100
@export_range(0.0, 1.0) var flip_chance := 0.4

var plant_chunks: Dictionary = {}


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
	if plant_scene.is_empty():
		return
	var terrain_chunk = terrain_manager.chunks[chunk_idx]
	var container := Node2D.new()
	var chunk_offset : float = float(chunk_idx) * terrain_manager.chunk_width
	container.position.x = chunk_offset
	add_child(container)
	#new random sqeuence for every chunk
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain_manager.world_seed + chunk_idx * 123 + seed_offset
	var x := rng.randf_range(0.0, spacing)
	while x < terrain_manager.chunk_width:
		var world_x := chunk_offset + x
		var surface_y : float = terrain_chunk.get_surface_y(world_x)
		var scene_index := rng.randi_range(0, plant_scene.size() -1)
		var plant = plant_scene[scene_index].instantiate()
		plant.position = Vector2(x, surface_y)
		
		#losowy flip sprite'a
		if rng.randf() < flip_chance:
			plant.scale.x *= -1
		container.add_child(plant)
		
		x += spacing + rng.randf_range(-random_offset, + random_offset)
	plant_chunks[chunk_idx] = container
