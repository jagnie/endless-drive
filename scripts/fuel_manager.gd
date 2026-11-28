extends Node2D

@export var fuel_scene: PackedScene
@export var fuel_upgrade_scene: PackedScene
@export var jump_upgrade_scene: PackedScene
@export var fuel_chance := 0.15
@export var fuel_upgrade_chance := 0.05
@export var jump_upgrade_chance := 0.08
@export var height := 50

#obecnie widoczne chunki
var spawned_chunks: Dictionary = {}
#juz odwiedzone chunki
var generated_chunks: Dictionary = {}


func spawn(chunk_idx: int, chunk: Node2D, seed: int) -> void:
	if generated_chunks.has(chunk_idx):
		return
	
	generated_chunks[chunk_idx] = true
	
	var container := Node2D.new()
	container.global_position = Vector2(chunk.world_offset, 0.0)
	add_child(container)
	spawned_chunks[chunk_idx] = container
	
	var rng :=RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(seed, chunk_idx))
	
	var outcome := rng.randf()
	var pickup : PackedScene
	
	if outcome < fuel_upgrade_chance:
		pickup = fuel_upgrade_scene
	elif outcome < fuel_chance + fuel_upgrade_chance:
		pickup = fuel_scene
	elif outcome < fuel_upgrade_chance + fuel_chance + jump_upgrade_chance:
		pickup = jump_upgrade_scene
	else: return
	
	var local_x := rng.randf_range(100.0, chunk.terrain_width - 100.0)
	var world_x : float = chunk.world_offset + local_x
	var world_y : float = chunk.get_surface_y(world_x)
	var fuel := pickup.instantiate() as Node2D
	container.add_child(fuel)
	fuel.position = Vector2(local_x, world_y - height)


func remove_chunk(chunk_idx: int) -> void:
	if not spawned_chunks.has(chunk_idx):
		return
	spawned_chunks[chunk_idx].queue_free()
	spawned_chunks.erase(chunk_idx)


func reset_spawns() -> void:
	for container in spawned_chunks.values():
		container.queue_free()
	spawned_chunks.clear()
	generated_chunks.clear()
