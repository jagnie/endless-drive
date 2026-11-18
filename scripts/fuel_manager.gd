extends Node2D

@export var fuel_scene: PackedScene
@export var fuel_upgrade_scene: PackedScene
@export var jump_upgrade_scene: PackedScene
@export var upgrade_chance := 0.15
@export var fuel_upgrade_chance := 0.05
@export var jump_upgrade_chance := 0.08
@export var height := 50

var spawned_chunks: Dictionary = {}

func spawn(chunk_idx: int, chunk: Node2D, seed: int) -> void:
	if spawned_chunks.has(chunk_idx):
		return
	spawned_chunks[chunk_idx] = true
	
	var rng :=RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(seed, chunk_idx))
	
	var outcome := rng.randf()
	var pickup : PackedScene
	
	if outcome < fuel_upgrade_chance:
		pickup = fuel_upgrade_scene
	elif outcome < upgrade_chance + fuel_upgrade_chance:
		pickup = fuel_scene
	elif outcome < fuel_upgrade_chance + upgrade_chance + jump_upgrade_chance:
		pickup = jump_upgrade_scene
	else: return
	
	var local_x := rng.randf_range(100.0, chunk.terrain_width - 100.0)
	var world_x : float = chunk.world_offset + local_x
	var world_y : float = chunk.get_surface_y(world_x)
	print("pickup: ", pickup.resource_path)
	var fuel := pickup.instantiate() as Node2D
	add_child(fuel)
	fuel.global_position = Vector2(world_x, world_y - height)
	
func reset_spawns() -> void:
	spawned_chunks.clear()
	for child in get_children():
		child.queue_free()
