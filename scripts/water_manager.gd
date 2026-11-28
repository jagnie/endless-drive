extends Node2D

@export var water_chunk: PackedScene
@export var player: Node2D

@export var chunks_ahead := 2
@export var chunks_behind := 1

@export_group("water")
@export var water_level := 0.0
@export var chunk_width := 1400.0
@export var water_depth := 2500.0

var chunks: Dictionary = {}

func _process(delta: float) -> void:
	if player == null:
		return
	update_chunks()


func update_chunks() -> void:
	var current_chunk := int(floor(player.global_position.x / chunk_width))
	var first_chunk := current_chunk - chunks_behind
	var last_chunk := current_chunk + chunks_ahead
	
	#making the needed chunks
	for chunk_idx in range(first_chunk, last_chunk + 1):
		if not chunks.has(chunk_idx):
			create_chunk(chunk_idx)
	#removing unnecessary chunks that are too far
	for chunk_idx in chunks.keys():
		if chunk_idx < first_chunk or chunk_idx > last_chunk:
			chunks[chunk_idx].queue_free()
			chunks.erase(chunk_idx)
	update_neighbors()


func create_chunk(chunk_idx: int) -> void:
	var start_time := Time.get_ticks_usec()
	var chunk = water_chunk.instantiate()
	var offset := float(chunk_idx) * chunk_width
	chunk.position = Vector2(offset, 0.0)
	add_child(chunk)
	
	chunk.setup(chunk_width, -water_level, water_depth)
	chunks[chunk_idx] = chunk
	var time := Time.get_ticks_usec() - start_time
	#print("water chunk ", chunk_idx, ": ", time/1000.0, " ms")

func update_neighbors() -> void:
	for chunk_idx in chunks:
		var left = chunks.get(chunk_idx-1)
		var right = chunks.get(chunk_idx+1)
		chunks[chunk_idx].set_neighbors(left, right)
